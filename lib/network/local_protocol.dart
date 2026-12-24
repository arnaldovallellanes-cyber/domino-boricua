import 'dart:convert';

const int kDefaultDominoPort = 45454;
const int kDiscoveryUdpPort = 45455;
const String kDiscoveryMagic = 'DOMINO_PR_LAN_V1';

/// Wire protocol message types shared between Android and iPhone peers.
class ProtocolMsg {
  static const String join = 'join';
  static const String welcome = 'welcome';
  static const String selectSeat = 'select_seat';
  static const String playTile = 'play_tile';
  static const String passTurn = 'pass_turn';
  static const String requestNextHand = 'request_next_hand';
  static const String stateSync = 'state_sync';
  static const String error = 'error';
  static const String hostClosed = 'host_closed';

  static String encode(String type, Map<String, dynamic> payload) =>
      jsonEncode({'type': type, 'payload': payload});

  static ({String type, Map<String, dynamic> payload}) decode(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return (
      type: map['type'] as String? ?? '',
      payload: (map['payload'] as Map<String, dynamic>?) ?? const {},
    );
  }
}

/// Represents a local table advertised over Wi-Fi / Hotspot via UDP broadcast.
class DiscoveredTable {
  DiscoveredTable({
    required this.roomCode,
    required this.hostName,
    required this.hostIp,
    required this.port,
    required this.rulesLabel,
    required this.humanCount,
    required this.targetScore,
    required this.lastSeen,
  });

  final String roomCode;
  final String hostName;
  final String hostIp;
  final int port;
  final String rulesLabel;
  final int humanCount;
  final int targetScore;
  final DateTime lastSeen;

  String get key => '$hostIp:$port';

  Map<String, dynamic> toBeaconJson() => {
        'magic': kDiscoveryMagic,
        'roomCode': roomCode,
        'hostName': hostName,
        'hostIp': hostIp,
        'port': port,
        'rulesLabel': rulesLabel,
        'humanCount': humanCount,
        'targetScore': targetScore,
      };

  static DiscoveredTable? tryFromBeaconJson(
    Map<String, dynamic> json,
    String senderIp,
  ) {
    if (json['magic'] != kDiscoveryMagic) return null;
    final ip = (json['hostIp'] as String?)?.trim();
    return DiscoveredTable(
      roomCode: json['roomCode'] as String? ?? '----',
      hostName: json['hostName'] as String? ?? 'Mesa Boricua',
      hostIp: (ip != null && ip.isNotEmpty) ? ip : senderIp,
      port: (json['port'] as num?)?.toInt() ?? kDefaultDominoPort,
      rulesLabel: json['rulesLabel'] as String? ?? 'Clásico PR (200 pts)',
      humanCount: (json['humanCount'] as num?)?.toInt() ?? 1,
      targetScore: (json['targetScore'] as num?)?.toInt() ?? 200,
      lastSeen: DateTime.now(),
    );
  }
}
