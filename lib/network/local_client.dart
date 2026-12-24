import 'dart:async';
import 'dart:io';

import '../models/domino_tile.dart';
import '../models/game_state.dart';
import 'local_protocol.dart';

class ClientWelcome {
  const ClientWelcome({
    required this.clientId,
    required this.assignedSeat,
    required this.roomCode,
    required this.hostIp,
    required this.port,
  });

  final String clientId;
  final int assignedSeat;
  final String roomCode;
  final String hostIp;
  final int port;
}

/// WebSocket client that connects an Android or iPhone device to a local Host
/// table over Wi-Fi or Hotspot.
class LocalDominoClient {
  WebSocket? _socket;
  StreamSubscription<dynamic>? _sub;

  final StreamController<ClientWelcome> _welcomeController =
      StreamController<ClientWelcome>.broadcast();
  final StreamController<DominoGameState> _stateController =
      StreamController<DominoGameState>.broadcast();
  final StreamController<String> _errorController =
      StreamController<String>.broadcast();
  final StreamController<void> _disconnectController =
      StreamController<void>.broadcast();

  Stream<ClientWelcome> get welcomeStream => _welcomeController.stream;
  Stream<DominoGameState> get stateStream => _stateController.stream;
  Stream<String> get errorStream => _errorController.stream;
  Stream<void> get disconnectStream => _disconnectController.stream;

  bool get isConnected =>
      _socket != null && _socket!.readyState == WebSocket.open;

  Future<void> connect({
    required String hostIp,
    required String playerName,
    int port = kDefaultDominoPort,
    int? preferredSeat,
  }) async {
    await disconnect();
    final uri = 'ws://$hostIp:$port/ws';
    _socket = await WebSocket.connect(uri).timeout(
      const Duration(seconds: 6),
    );
    _socket!.pingInterval = const Duration(seconds: 10);

    _sub = _socket!.listen(
      (raw) {
        if (raw is! String) return;
        _handleMessage(raw);
      },
      onDone: () {
        if (!_disconnectController.isClosed) {
          _disconnectController.add(null);
        }
      },
      onError: (Object err) {
        if (!_errorController.isClosed) {
          _errorController.add('Error de conexión local: $err');
        }
      },
    );

    _send(ProtocolMsg.join, {
      'playerName': playerName,
      'preferredSeat': ?preferredSeat,
    });
  }

  void selectSeat(int seatIndex) {
    _send(ProtocolMsg.selectSeat, {'seatIndex': seatIndex});
  }

  void playTile(DominoTile tile, BoardEnd end) {
    _send(ProtocolMsg.playTile, {
      'tile': tile.toJson(),
      'end': end.name,
    });
  }

  void passTurn() {
    _send(ProtocolMsg.passTurn, const {});
  }

  void requestNextHand() {
    _send(ProtocolMsg.requestNextHand, const {});
  }

  void _handleMessage(String raw) {
    try {
      final decoded = ProtocolMsg.decode(raw);
      switch (decoded.type) {
        case ProtocolMsg.welcome:
          final welcome = ClientWelcome(
            clientId: decoded.payload['clientId'] as String? ?? '',
            assignedSeat:
                (decoded.payload['assignedSeat'] as num?)?.toInt() ?? 1,
            roomCode: decoded.payload['roomCode'] as String? ?? '----',
            hostIp: decoded.payload['hostIp'] as String? ?? '',
            port: (decoded.payload['port'] as num?)?.toInt() ??
                kDefaultDominoPort,
          );
          if (!_welcomeController.isClosed) {
            _welcomeController.add(welcome);
          }
        case ProtocolMsg.stateSync:
          final state = DominoGameState.fromJson(decoded.payload);
          if (!_stateController.isClosed) {
            _stateController.add(state);
          }
        case ProtocolMsg.error:
          final msg = decoded.payload['message'] as String? ?? 'Error de mesa';
          if (!_errorController.isClosed) {
            _errorController.add(msg);
          }
        case ProtocolMsg.hostClosed:
          if (!_errorController.isClosed) {
            _errorController.add('El anfitrión cerró la mesa.');
          }
          if (!_disconnectController.isClosed) {
            _disconnectController.add(null);
          }
      }
    } catch (e) {
      if (!_errorController.isClosed) {
        _errorController.add('Mensaje inválido de la mesa: $e');
      }
    }
  }

  void _send(String type, Map<String, dynamic> payload) {
    final socket = _socket;
    if (socket == null || socket.readyState != WebSocket.open) return;
    socket.add(ProtocolMsg.encode(type, payload));
  }

  Future<void> disconnect() async {
    await _sub?.cancel();
    _sub = null;
    try {
      await _socket?.close();
    } catch (_) {}
    _socket = null;
  }

  Future<void> dispose() async {
    await disconnect();
    await _welcomeController.close();
    await _stateController.close();
    await _errorController.close();
    await _disconnectController.close();
  }
}
