import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../audio/sfx_manager.dart';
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
/// Local Wi-Fi/Hotspot Client (Android <-> iPhone), plus real domino SFX.
class GameController extends ChangeNotifier {
  GameController({
    PRDominoEngine? engine,
    DominoBot? bot,
    SfxManager? sfx,
  })  : _engine = engine ?? PRDominoEngine(),
        _bot = bot ?? const DominoBot(),
        _sfx = sfx ?? SfxManager.instance {
    _sfx.preloadAll();
  }

  final PRDominoEngine _engine;
  final DominoBot _bot;
  final SfxManager _sfx;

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
  bool get isMuted => _sfx.muted;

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

  void toggleMute() {
    _sfx.toggleMute();
    notifyListeners();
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

  /// Applies a state update and triggers authentic Puerto Rican domino SFX
  /// for both local and LAN-synced transitions.
  void _applyState(DominoGameState next) {
    final prev = _state;
    _state = next;
    if (!isMyTurn) {
      _selectedTile = null;
    }
    _triggerSfxForTransition(prev, next);
    notifyListeners();
  }

  void _triggerSfxForTransition(DominoGameState? prev, DominoGameState next) {
    if (next.phase == MatchPhase.lobby) return;

    // Fresh hand dealt -> classic "fregar las fichas" wash sound!
    if (prev == null ||
        prev.phase == MatchPhase.lobby ||
        next.handNumber > prev.handNumber ||
        (prev.phase != MatchPhase.playing && next.phase == MatchPhase.playing)) {
      _sfx.play(DominoSfx.shuffle, volume: 0.9);
      return;
    }

    // Match won!
    if (next.phase == MatchPhase.matchFinished &&
        prev.phase != MatchPhase.matchFinished) {
      _sfx.play(DominoSfx.victory, volume: 1.0);
      return;
    }

    // Hand finished -> Capicú / Chuchazo / Tranque / Hard Slam!
    if (next.phase == MatchPhase.handFinished &&
        prev.phase != MatchPhase.handFinished) {
      final finish = next.lastHandSummary?.finishType;
      if (finish == HandFinishType.capicu || finish == HandFinishType.chuchazo) {
        _sfx.play(DominoSfx.capicuFanfare, volume: 1.0);
      } else if (finish == HandFinishType.tranque ||
          finish == HandFinishType.tranqueTie) {
        _sfx.play(DominoSfx.tranque, volume: 1.0);
      } else {
        _sfx.play(DominoSfx.tileSlam, volume: 1.0);
      }
      return;
    }

    // Pase Corrido / Primer Pase live highlight
    final eventTitle = next.lastEvent?.title ?? '';
    if (next.lastEvent?.id != prev.lastEvent?.id) {
      if (eventTitle.contains('PASE CORRIDO')) {
        _sfx.play(DominoSfx.capicuFanfare, volume: 0.95);
        return;
      }
      if (eventTitle.contains('PRIMER PASE') || eventTitle.contains('¡PASO!')) {
        _sfx.play(DominoSfx.knockPass, volume: 0.95);
        return;
      }
    }

    // New tile placed on the table
    if (next.moveCount > prev.moveCount && next.board.isNotEmpty) {
      final latestTile = next.board.reduce(
        (a, b) => a.moveIndex >= b.moveIndex ? a : b,
      );
      final isHardSlam =
          latestTile.isDouble || latestTile.playedBySeat == _mySeat;
      _sfx.play(
        isHardSlam ? DominoSfx.tileSlam : DominoSfx.tileTap,
        volume: isHardSlam ? 0.95 : 0.78,
      );
    }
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
    _applyState(_engine.startNewMatch(lobby));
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

      _hostSub = server.hostStateStream.listen(_applyState);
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

      _clientStateSub = client.stateStream.listen(_applyState);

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
      _applyState(_engine.startNewMatch(_state!));
      _scheduleSoloBotIfNeeded();
    }
  }

  void playTile(DominoTile tile, BoardEnd end) {
    if (!isMyTurn) return;
    HapticFeedback.heavyImpact();
    _selectedTile = null;

    if (_mode == SessionMode.solo && _state != null) {
      try {
        _applyState(
          _engine.playTile(
            _state!,
            seatIndex: _mySeat,
            tile: tile,
            end: end,
          ),
        );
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
    HapticFeedback.mediumImpact();
    _selectedTile = null;

    if (_mode == SessionMode.solo && _state != null) {
      _applyState(_engine.passTurn(_state!, seatIndex: _mySeat));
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
        _applyState(_engine.startNewMatch(_state!));
      } else {
        _applyState(_engine.dealNextHand(_state!));
      }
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
    if (_mode != SessionMode.solo ||
        s == null ||
        s.phase != MatchPhase.playing) {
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
        _applyState(
          _engine.playTile(
            current,
            seatIndex: turnSeat,
            tile: move.tile,
            end: move.end,
          ),
        );
      } else {
        _applyState(_engine.passTurn(current, seatIndex: turnSeat));
      }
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
