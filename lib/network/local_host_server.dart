import 'dart:async';
import 'dart:io';
import 'dart:math';

import '../engine/domino_bot.dart';
import '../engine/pr_domino_engine.dart';
import '../models/domino_tile.dart';
import '../models/game_state.dart';
import '../models/pr_rules.dart';
import 'lan_discovery.dart';
import 'local_protocol.dart';

class _ConnectedPeer {
  _ConnectedPeer({
    required this.clientId,
    required this.socket,
    required this.seatIndex,
    required this.name,
  });

  final String clientId;
  final WebSocket socket;
  int seatIndex;
  String name;
}

/// Authoritative WebSocket server embedded directly in the Host phone
/// (Android or iPhone) so up to 4 players connect locally over Wi-Fi/Hotspot
/// with zero external servers or internet required.
class LocalHostServer {
  LocalHostServer({
    PRDominoEngine? engine,
    DominoBot? bot,
    this.botThinkDelay = const Duration(milliseconds: 750),
  })  : _engine = engine ?? PRDominoEngine(),
        _bot = bot ?? const DominoBot();

  final PRDominoEngine _engine;
  final DominoBot _bot;
  final Duration botThinkDelay;

  HttpServer? _httpServer;
  final LanTableBroadcaster _broadcaster = LanTableBroadcaster();
  final Map<String, _ConnectedPeer> _peers = {};
  Timer? _botTimer;
  int _clientSeq = 1;

  late DominoGameState _state;
  String _roomCode = 'PR00';
  String _hostIp = '127.0.0.1';
  int _port = kDefaultDominoPort;
  bool _running = false;

  final StreamController<DominoGameState> _hostStateController =
      StreamController<DominoGameState>.broadcast();

  Stream<DominoGameState> get hostStateStream => _hostStateController.stream;
  DominoGameState get fullState => _state;
  DominoGameState get hostViewState => _state.viewForSeat(0);
  String get roomCode => _roomCode;
  String get hostIp => _hostIp;
  int get port => _port;
  bool get isRunning => _running;

  Future<void> start({
    required String hostName,
    required PRRulesConfig rules,
    int port = kDefaultDominoPort,
    bool enableBroadcast = true,
  }) async {
    await stop();
    final rng = Random();
    _roomCode = (1000 + rng.nextInt(9000)).toString();
    _state = _engine.createLobbyState(rules: rules, hostName: hostName);

    final ips = await detectLocalIpv4Addresses();
    _hostIp = ips.isNotEmpty ? ips.first : '127.0.0.1';

    _httpServer = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _port = _httpServer!.port;
    _running = true;

    _httpServer!.listen(_handleHttpRequest);

    if (enableBroadcast) {
      await _broadcaster.start(
        payloadBuilder: () {
          final humanCount =
              _state.seats.where((s) => !s.isBot && s.isConnected).length;
          return DiscoveredTable(
            roomCode: _roomCode,
            hostName: _state.seats[0].name,
            hostIp: _hostIp,
            port: _port,
            rulesLabel: _state.rules.presetLabel,
            humanCount: humanCount,
            targetScore: _state.rules.targetScore,
            lastSeen: DateTime.now(),
          ).toBeaconJson();
        },
      );
    }

    _broadcastState();
  }

  void updateRules(PRRulesConfig rules) {
    if (!_running || _state.phase != MatchPhase.lobby) return;
    _state = _state.copyWith(rules: rules);
    _broadcastState();
  }

  void startMatch({List<DominoTile>? predeterminedDeck}) {
    if (!_running) return;
    _botTimer?.cancel();
    _state = _engine.startNewMatch(
      _state,
      predeterminedDeck: predeterminedDeck,
    );
    _broadcastState();
    _scheduleBotIfNeeded();
  }

  void dealNextHand({List<DominoTile>? predeterminedDeck}) {
    if (!_running) return;
    if (_state.phase != MatchPhase.handFinished) return;
    _botTimer?.cancel();
    _state = _engine.dealNextHand(
      _state,
      predeterminedDeck: predeterminedDeck,
    );
    _broadcastState();
    _scheduleBotIfNeeded();
  }

  void hostPlayTile(DominoTile tile, BoardEnd end) {
    _applyPlayTile(seatIndex: 0, tile: tile, end: end);
  }

  void hostPassTurn() {
    _applyPassTurn(seatIndex: 0);
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    if (request.uri.path == '/ws' &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      _attachSocket(socket);
      return;
    }

    // Simple LAN health/info endpoint for quick diagnostics.
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.json
      ..write(
        ProtocolMsg.encode('info', {
          'app': 'Dominó Boricua',
          'roomCode': _roomCode,
          'port': _port,
          'rules': _state.rules.presetLabel,
        }),
      );
    await request.response.close();
  }

  void _attachSocket(WebSocket socket) {
    final clientId = 'peer_${_clientSeq++}';
    socket.listen(
      (raw) {
        if (raw is! String) return;
        _handleClientMessage(clientId, socket, raw);
      },
      onDone: () => _handlePeerDisconnect(clientId),
      onError: (_) => _handlePeerDisconnect(clientId),
    );
  }

  void _handleClientMessage(String clientId, WebSocket socket, String raw) {
    try {
      final decoded = ProtocolMsg.decode(raw);
      switch (decoded.type) {
        case ProtocolMsg.join:
          final playerName =
              (decoded.payload['playerName'] as String?)?.trim();
          final safeName =
              (playerName == null || playerName.isEmpty) ? 'Jugador' : playerName;
          final preferredSeat =
              (decoded.payload['preferredSeat'] as num?)?.toInt();
          _handleJoin(clientId, socket, safeName, preferredSeat);
        case ProtocolMsg.selectSeat:
          final peer = _peers[clientId];
          final targetSeat = (decoded.payload['seatIndex'] as num?)?.toInt();
          if (peer != null && targetSeat != null) {
            _handleSelectSeat(peer, targetSeat);
          }
        case ProtocolMsg.playTile:
          final peer = _peers[clientId];
          if (peer == null) return;
          final tile = DominoTile.fromJson(
            decoded.payload['tile'] as Map<String, dynamic>,
          );
          final endName = decoded.payload['end'] as String? ?? BoardEnd.right.name;
          final end = BoardEnd.values.firstWhere(
            (e) => e.name == endName,
            orElse: () => BoardEnd.right,
          );
          _applyPlayTile(seatIndex: peer.seatIndex, tile: tile, end: end);
        case ProtocolMsg.passTurn:
          final peer = _peers[clientId];
          if (peer == null) return;
          _applyPassTurn(seatIndex: peer.seatIndex);
        case ProtocolMsg.requestNextHand:
          if (_state.phase == MatchPhase.handFinished) {
            dealNextHand();
          }
      }
    } catch (e) {
      _sendToSocket(socket, ProtocolMsg.error, {'message': e.toString()});
    }
  }

  void _handleJoin(
    String clientId,
    WebSocket socket,
    String playerName,
    int? preferredSeat,
  ) {
    if (_state.phase != MatchPhase.lobby) {
      _sendToSocket(socket, ProtocolMsg.error, {
        'message': 'La partida ya comenzó. Espera a la próxima mesa.',
      });
      socket.close();
      return;
    }

    // Prefer seats 1, 2, 3 that are currently bots.
    int? assigned;
    if (preferredSeat != null &&
        preferredSeat >= 1 &&
        preferredSeat <= 3 &&
        _state.seats[preferredSeat].isBot) {
      assigned = preferredSeat;
    } else {
      for (final idx in const [2, 3, 1]) {
        if (_state.seats[idx].isBot) {
          assigned = idx;
          break;
        }
      }
    }

    if (assigned == null) {
      _sendToSocket(socket, ProtocolMsg.error, {
        'message': 'La mesa ya está llena (4/4 jugadores).',
      });
      socket.close();
      return;
    }

    final peer = _ConnectedPeer(
      clientId: clientId,
      socket: socket,
      seatIndex: assigned,
      name: playerName,
    );
    _peers[clientId] = peer;

    final updatedSeats = [
      for (final s in _state.seats)
        s.seatIndex == assigned
            ? s.copyWith(
                name: playerName,
                isBot: false,
                isConnected: true,
                clientId: clientId,
              )
            : s,
    ];
    _state = _state.copyWith(seats: updatedSeats);

    _sendToSocket(socket, ProtocolMsg.welcome, {
      'clientId': clientId,
      'assignedSeat': assigned,
      'roomCode': _roomCode,
      'hostIp': _hostIp,
      'port': _port,
    });
    _broadcastState();
  }

  void _handleSelectSeat(_ConnectedPeer peer, int targetSeat) {
    if (_state.phase != MatchPhase.lobby) return;
    if (targetSeat < 1 || targetSeat > 3) return;
    if (!_state.seats[targetSeat].isBot) return;

    final oldSeat = peer.seatIndex;
    if (oldSeat == targetSeat) return;

    peer.seatIndex = targetSeat;
    final defaultBotName = switch (oldSeat) {
      1 => 'Don Cheo (Bot)',
      2 => 'Tití Mari (Bot)',
      3 => 'Papo (Bot)',
      _ => 'Bot',
    };

    final updatedSeats = [
      for (final s in _state.seats)
        if (s.seatIndex == oldSeat)
          s.copyWith(
            name: defaultBotName,
            isBot: true,
            isConnected: true,
            clearClientId: true,
          )
        else if (s.seatIndex == targetSeat)
          s.copyWith(
            name: peer.name,
            isBot: false,
            isConnected: true,
            clientId: peer.clientId,
          )
        else
          s,
    ];
    _state = _state.copyWith(seats: updatedSeats);

    _sendToSocket(peer.socket, ProtocolMsg.welcome, {
      'clientId': peer.clientId,
      'assignedSeat': targetSeat,
      'roomCode': _roomCode,
      'hostIp': _hostIp,
      'port': _port,
    });
    _broadcastState();
  }

  void _handlePeerDisconnect(String clientId) {
    final peer = _peers.remove(clientId);
    if (peer == null) return;

    final defaultBotName = switch (peer.seatIndex) {
      1 => 'Don Cheo (Bot)',
      2 => 'Tití Mari (Bot)',
      3 => 'Papo (Bot)',
      _ => 'Bot',
    };

    // Convert seat back to a bot so the match never stalls if someone drops Wi-Fi.
    final updatedSeats = [
      for (final s in _state.seats)
        s.seatIndex == peer.seatIndex
            ? s.copyWith(
                name: _state.phase == MatchPhase.lobby
                    ? defaultBotName
                    : '${peer.name} (Bot)',
                isBot: true,
                isConnected: true,
                clearClientId: true,
              )
            : s,
    ];
    _state = _state.copyWith(seats: updatedSeats);
    _broadcastState();
    _scheduleBotIfNeeded();
  }

  void _applyPlayTile({
    required int seatIndex,
    required DominoTile tile,
    required BoardEnd end,
  }) {
    _state = _engine.playTile(
      _state,
      seatIndex: seatIndex,
      tile: tile,
      end: end,
    );
    _broadcastState();
    _scheduleBotIfNeeded();
  }

  void _applyPassTurn({required int seatIndex}) {
    _state = _engine.passTurn(_state, seatIndex: seatIndex);
    _broadcastState();
    _scheduleBotIfNeeded();
  }

  void _scheduleBotIfNeeded() {
    _botTimer?.cancel();
    if (!_running || _state.phase != MatchPhase.playing) return;
    final turnSeat = _state.currentTurnSeat;
    if (!_state.seats[turnSeat].isBot) return;

    _botTimer = Timer(botThinkDelay, () {
      if (!_running || _state.phase != MatchPhase.playing) return;
      if (_state.currentTurnSeat != turnSeat) return;
      if (!_state.seats[turnSeat].isBot) return;

      final move = _bot.chooseMove(_engine, _state, turnSeat);
      if (move != null) {
        _applyPlayTile(seatIndex: turnSeat, tile: move.tile, end: move.end);
      } else {
        _applyPassTurn(seatIndex: turnSeat);
      }
    });
  }

  void _broadcastState() {
    if (!_hostStateController.isClosed) {
      _hostStateController.add(_state.viewForSeat(0));
    }
    for (final peer in _peers.values) {
      final redacted = _state.viewForSeat(peer.seatIndex);
      _sendToSocket(peer.socket, ProtocolMsg.stateSync, redacted.toJson());
    }
  }

  void _sendToSocket(
    WebSocket socket,
    String type,
    Map<String, dynamic> payload,
  ) {
    try {
      if (socket.readyState == WebSocket.open) {
        socket.add(ProtocolMsg.encode(type, payload));
      }
    } catch (_) {
      // Ignore broken socket; onDone handles cleanup.
    }
  }

  Future<void> stop() async {
    _running = false;
    _botTimer?.cancel();
    _botTimer = null;
    await _broadcaster.stop();

    for (final peer in _peers.values.toList()) {
      _sendToSocket(peer.socket, ProtocolMsg.hostClosed, {});
      try {
        await peer.socket.close();
      } catch (_) {}
    }
    _peers.clear();

    try {
      await _httpServer?.close(force: true);
    } catch (_) {}
    _httpServer = null;
  }

  Future<void> dispose() async {
    await stop();
    await _hostStateController.close();
  }
}
