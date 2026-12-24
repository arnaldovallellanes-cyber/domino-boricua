import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../engine/domino_bot.dart';
import '../engine/pr_domino_engine.dart';
import '../models/domino_tile.dart';
import '../models/game_state.dart';
import '../models/pr_rules.dart';
import '../network/lan_discovery.dart';
import '../network/local_client.dart';
import '../network/local_host_server.dart';
import '../network/local_protocol.dart';

enum SessionMode {
  none,
  solo,
  localHost,
  localClient,
}

/// Unified controller driving Solo Offline, Local Wi-Fi/Hotspot Host, and
/// Local Wi-Fi/Hotspot Client (Android <-> iPhone).
class GameController extends ChangeNotifier {
  GameController({
    PRDominoEngine? engine,
    DominoBot? bot,
  })  : _engine = engine ?? PRDominoEngine(),
        _bot = bot ?? const DominoBot();

  final PRDominoEngine _engine;
  final DominoBot _bot;

  LocalHostServer? _hostServer;
  LocalDominoClient? _client;
  LanTableScanner? _scanner;

  StreamSubscription<DominoGameState>? _hostSub;
  StreamSubscription<ClientWelcome>? _welcomeSub;
  StreamSubscription<DominoGameState>? _clientStateSub;
  StreamSubscription<String>? _clientErrorSub;
  StreamSubscription<void>? _clientDisconnectSub;
  StreamSubscription<List<DiscoveredTable>>? _scannerSub;
  Timer? _soloBotTimer;

  SessionMode _mode = SessionMode.none;
  PRRulesConfig _rules = PRRulesConfig.clasico200();
  String _playerName = 'Jugador';
  DominoGameState? _state;
  int _mySeat = 0;
  String? _roomCode;
  String? _hostIp;
  int _hostPort = kDefaultDominoPort;
  List<DiscoveredTable> _discoveredTables = const [];
  String? _statusError;
  bool _isConnecting = false;
  DominoTile? _selectedTile;

  SessionMode get mode => _mode;
  PRRulesConfig get rules => _rules;
  String get playerName => _playerName;
  DominoGameState? get state => _state;
  int get mySeat => _mySeat;
  String? get roomCode => _roomCode;
  String? get hostIp => _hostIp;
  int get hostPort => _hostPort;
  List<DiscoveredTable> get discoveredTables => _discoveredTables;
  String? get statusError => _statusError;
  bool get isConnecting => _isConnecting;
  DominoTile? get selectedTile => _selectedTile;

  bool get isHost => _mode == SessionMode.localHost;
  bool get isClient => _mode == SessionMode.localClient;
  bool get isSolo => _mode == SessionMode.solo;

  bool get isMyTurn =>
      _state != null &&
      _state!.phase == MatchPhase.playing &&
      _state!.currentTurnSeat == _mySeat;

  List<DominoTile> get myHand {
    final s = _state;
    if (s == null || _mySeat < 0 || _mySeat >= s.seats.length) return const [];
    return s.seats[_mySeat].hand;
  }

  List<ValidMove> get myLegalMoves {
    final s = _state;
    if (s == null || !isMyTurn) return const [];
    return _engine.legalMovesForSeat(s, _mySeat);
  }

  bool isTilePlayable(DominoTile tile) =>
      myLegalMoves.any((m) => m.tile == tile);

  bool tileCanPlayBothEnds(DominoTile tile) {
    final s = _state;
    if (s == null || !isMyTurn) return false;
    return _engine.canPlayOnBothEnds(s, tile);
  }

  void setPlayerName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _playerName = trimmed;
    notifyListeners();
  }

  void setRules(PRRulesConfig rules) {
    _rules = rules;
    if (_mode == SessionMode.localHost && _hostServer != null) {
      _hostServer!.updateRules(rules);
    }
    notifyListeners();
  }

  void clearError() {
    _statusError = null;
    notifyListeners();
  }

  void selectTile(DominoTile? tile) {
    _selectedTile = tile;
    notifyListeners();
  }

  /// Starts an immediate offline 2v2 match against 3 bots.
  Future<void> startSoloMatch() async {
    await leaveSession();
    _mode = SessionMode.solo;
    _mySeat = 0;
    _selectedTile = null;
    final lobby = _engine.createLobbyState(
      rules: _rules,
      hostName: _playerName,
    );
    _state = _engine.startNewMatch(lobby);
    notifyListeners();
    _scheduleSoloBotIfNeeded();
  }

  /// Creates a local Wi-Fi/Hotspot table (Host) reachable by Android & iPhone.
  Future<void> hostLocalTable() async {
    await leaveSession();
    _mode = SessionMode.localHost;
    _mySeat = 0;
    _statusError = null;
    _isConnecting = true;
    notifyListeners();

    try {
      final server = LocalHostServer();
      await server.start(
        hostName: _playerName,
        rules: _rules,
      );
      _hostServer = server;
      _roomCode = server.roomCode;
      _hostIp = server.hostIp;
      _hostPort = server.port;
      _state = server.hostViewState;

      _hostSub = server.hostStateStream.listen((newState) {
        _state = newState;
        if (!isMyTurn) {
          _selectedTile = null;
        }
        notifyListeners();
      });
    } catch (e) {
      _statusError = 'No se pudo iniciar la mesa local: $e';
      _mode = SessionMode.none;
    } finally {
      _isConnecting = false;
      notifyListeners();
    }
  }

  /// Starts UDP LAN scanning to discover nearby tables on Wi-Fi/Hotspot.
  Future<void> startScanningTables() async {
    await stopScanningTables();
    _discoveredTables = const [];
    final scanner = LanTableScanner();
    _scanner = scanner;
    _scannerSub = scanner.tablesStream.listen((tables) {
      _discoveredTables = tables;
      notifyListeners();
    });
    await scanner.start();
    notifyListeners();
  }

  Future<void> stopScanningTables() async {
    await _scannerSub?.cancel();
    _scannerSub = null;
    await _scanner?.dispose();
    _scanner = null;
  }

  /// Joins a local Wi-Fi/Hotspot table hosted by an Android or iPhone peer.
  Future<bool> joinLocalTable({
    required String hostIp,
    int port = kDefaultDominoPort,
  }) async {
    await leaveSession();
    _mode = SessionMode.localClient;
    _statusError = null;
    _isConnecting = true;
    _hostIp = hostIp.trim();
    _hostPort = port;
    notifyListeners();

    try {
      final client = LocalDominoClient();
      _client = client;

      final welcomeCompleter = Completer<ClientWelcome>();
      _welcomeSub = client.welcomeStream.listen((welcome) {
        _mySeat = welcome.assignedSeat;
        _roomCode = welcome.roomCode;
        _hostIp = welcome.hostIp;
        _hostPort = welcome.port;
        if (!welcomeCompleter.isCompleted) {
          welcomeCompleter.complete(welcome);
        }
        notifyListeners();
      });

      _clientStateSub = client.stateStream.listen((newState) {
        _state = newState;
        if (!isMyTurn) {
          _selectedTile = null;
        }
        notifyListeners();
      });

      _clientErrorSub = client.errorStream.listen((msg) {
        _statusError = msg;
        if (!welcomeCompleter.isCompleted) {
          welcomeCompleter.completeError(msg);
        }
        notifyListeners();
      });

      _clientDisconnectSub = client.disconnectStream.listen((_) {
        if (_mode == SessionMode.localClient) {
          _statusError ??= 'Se perdió la conexión con la mesa local.';
          notifyListeners();
        }
      });

      await client.connect(
        hostIp: _hostIp!,
        port: port,
        playerName: _playerName,
      );

      await welcomeCompleter.future.timeout(const Duration(seconds: 6));
      _isConnecting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _statusError = 'No se pudo conectar a $_hostIp:$port ($e)';
      await _cleanupClient();
      _mode = SessionMode.none;
      _isConnecting = false;
      notifyListeners();
      return false;
    }
  }

  void selectLobbySeat(int seatIndex) {
    if (_mode == SessionMode.localClient) {
      _client?.selectSeat(seatIndex);
    }
  }

  void startLocalMatch() {
    if (_mode == SessionMode.localHost) {
      _hostServer?.startMatch();
    } else if (_mode == SessionMode.solo && _state != null) {
      _state = _engine.startNewMatch(_state!);
      notifyListeners();
      _scheduleSoloBotIfNeeded();
    }
  }

  void playTile(DominoTile tile, BoardEnd end) {
    if (!isMyTurn) return;
    HapticFeedback.mediumImpact();
    _selectedTile = null;

    if (_mode == SessionMode.solo && _state != null) {
      try {
        _state = _engine.playTile(
          _state!,
          seatIndex: _mySeat,
          tile: tile,
          end: end,
        );
        notifyListeners();
        _scheduleSoloBotIfNeeded();
      } catch (e) {
        _statusError = e.toString();
        notifyListeners();
      }
    } else if (_mode == SessionMode.localHost) {
      try {
        _hostServer?.hostPlayTile(tile, end);
      } catch (e) {
        _statusError = e.toString();
        notifyListeners();
      }
    } else if (_mode == SessionMode.localClient) {
      _client?.playTile(tile, end);
    }
  }

  /// Smart tap handler: plays immediately if the tile fits only one end (or
  /// board is empty); otherwise selects the tile so the player chooses left/right.
  void tapTile(DominoTile tile) {
    if (!isMyTurn) return;
    final moves = myLegalMoves.where((m) => m.tile == tile).toList();
    if (moves.isEmpty) {
      HapticFeedback.lightImpact();
      return;
    }

    final s = _state!;
    if (s.board.isEmpty || moves.length == 1 || s.leftEnd == s.rightEnd) {
      playTile(tile, moves.first.end);
      return;
    }

    // Tile matches two distinct open ends: let player choose Left vs Right!
    if (_selectedTile == tile) {
      _selectedTile = null;
    } else {
      _selectedTile = tile;
      HapticFeedback.selectionClick();
    }
    notifyListeners();
  }

  void passTurn() {
    if (!isMyTurn || myLegalMoves.isNotEmpty) return;
    HapticFeedback.lightImpact();
    _selectedTile = null;

    if (_mode == SessionMode.solo && _state != null) {
      _state = _engine.passTurn(_state!, seatIndex: _mySeat);
      notifyListeners();
      _scheduleSoloBotIfNeeded();
    } else if (_mode == SessionMode.localHost) {
      _hostServer?.hostPassTurn();
    } else if (_mode == SessionMode.localClient) {
      _client?.passTurn();
    }
  }

  void dealNextHand() {
    if (_state == null) return;
    _selectedTile = null;

    if (_mode == SessionMode.solo) {
      if (_state!.phase == MatchPhase.matchFinished) {
        _state = _engine.startNewMatch(_state!);
      } else {
        _state = _engine.dealNextHand(_state!);
      }
      notifyListeners();
      _scheduleSoloBotIfNeeded();
    } else if (_mode == SessionMode.localHost) {
      if (_state!.phase == MatchPhase.matchFinished) {
        _hostServer?.startMatch();
      } else {
        _hostServer?.dealNextHand();
      }
    } else if (_mode == SessionMode.localClient) {
      _client?.requestNextHand();
    }
  }

  void _scheduleSoloBotIfNeeded() {
    _soloBotTimer?.cancel();
    final s = _state;
    if (_mode != SessionMode.solo || s == null || s.phase != MatchPhase.playing) {
      return;
    }
    final turnSeat = s.currentTurnSeat;
    if (!s.seats[turnSeat].isBot) return;

    _soloBotTimer = Timer(const Duration(milliseconds: 700), () {
      final current = _state;
      if (_mode != SessionMode.solo ||
          current == null ||
          current.phase != MatchPhase.playing ||
          current.currentTurnSeat != turnSeat) {
        return;
      }

      final move = _bot.chooseMove(_engine, current, turnSeat);
      if (move != null) {
        _state = _engine.playTile(
          current,
          seatIndex: turnSeat,
          tile: move.tile,
          end: move.end,
        );
      } else {
        _state = _engine.passTurn(current, seatIndex: turnSeat);
      }
      notifyListeners();
      _scheduleSoloBotIfNeeded();
    });
  }

  Future<void> _cleanupClient() async {
    await _welcomeSub?.cancel();
    await _clientStateSub?.cancel();
    await _clientErrorSub?.cancel();
    await _clientDisconnectSub?.cancel();
    _welcomeSub = null;
    _clientStateSub = null;
    _clientErrorSub = null;
    _clientDisconnectSub = null;
    await _client?.dispose();
    _client = null;
  }

  Future<void> leaveSession() async {
    _soloBotTimer?.cancel();
    _soloBotTimer = null;
    await _hostSub?.cancel();
    _hostSub = null;
    await _hostServer?.dispose();
    _hostServer = null;
    await _cleanupClient();
    await stopScanningTables();

    _mode = SessionMode.none;
    _state = null;
    _roomCode = null;
    _selectedTile = null;
    _statusError = null;
    _isConnecting = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _soloBotTimer?.cancel();
    _hostSub?.cancel();
    _hostServer?.dispose();
    _cleanupClient();
    stopScanningTables();
    super.dispose();
  }
}
