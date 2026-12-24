import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'local_protocol.dart';

/// Finds private local IPv4 addresses on Wi-Fi or Hotspot interfaces.
Future<List<String>> detectLocalIpv4Addresses() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    final preferred = <String>[];
    final fallback = <String>[];

    for (final iface in interfaces) {
      final name = iface.name.toLowerCase();
      final isWifiOrHotspot = name.contains('wlan') ||
          name.contains('en0') ||
          name.contains('ap') ||
          name.contains('swlan') ||
          name.contains('bridge') ||
          name.contains('eth');
      for (final addr in iface.addresses) {
        final ip = addr.address;
        if (ip.startsWith('127.') || ip.startsWith('169.254.')) continue;
        if (isWifiOrHotspot ||
            ip.startsWith('192.168.') ||
            ip.startsWith('10.') ||
            ip.startsWith('172.')) {
          preferred.add(ip);
        } else {
          fallback.add(ip);
        }
      }
    }
    return [...preferred, ...fallback];
  } catch (_) {
    return const [];
  }
}

/// Broadcasts the host's local table over UDP so Android & iPhone peers on the
/// same Wi-Fi or Hotspot discover it automatically.
class LanTableBroadcaster {
  RawDatagramSocket? _socket;
  Timer? _timer;
  Map<String, dynamic> Function()? _payloadBuilder;

  Future<void> start({
    required Map<String, dynamic> Function() payloadBuilder,
    int udpPort = kDiscoveryUdpPort,
  }) async {
    await stop();
    _payloadBuilder = payloadBuilder;
    try {
      _socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      _socket?.broadcastEnabled = true;
      _sendBeacon(udpPort);
      _timer = Timer.periodic(
        const Duration(milliseconds: 1200),
        (_) => _sendBeacon(udpPort),
      );
    } catch (_) {
      // Discovery broadcast is best-effort; direct IP connection always works.
    }
  }

  void _sendBeacon(int udpPort) {
    final socket = _socket;
    final builder = _payloadBuilder;
    if (socket == null || builder == null) return;
    try {
      final payload = builder();
      final data = utf8.encode(jsonEncode(payload));
      socket.send(data, InternetAddress('255.255.255.255'), udpPort);

      // Also broadcast on the host's /24 subnet (helps on iOS/Android hotspots).
      final hostIp = payload['hostIp'] as String?;
      if (hostIp != null) {
        final parts = hostIp.split('.');
        if (parts.length == 4) {
          final subnetBroadcast = '${parts[0]}.${parts[1]}.${parts[2]}.255';
          socket.send(data, InternetAddress(subnetBroadcast), udpPort);
        }
      }
    } catch (_) {
      // Ignore transient network send errors.
    }
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _socket?.close();
    _socket = null;
    _payloadBuilder = null;
  }
}

/// Listens for UDP beacons from hosts on the local Wi-Fi or Hotspot.
class LanTableScanner {
  RawDatagramSocket? _socket;
  Timer? _pruneTimer;
  final Map<String, DiscoveredTable> _tables = {};
  final StreamController<List<DiscoveredTable>> _controller =
      StreamController<List<DiscoveredTable>>.broadcast();

  Stream<List<DiscoveredTable>> get tablesStream => _controller.stream;
  List<DiscoveredTable> get currentTables => _tables.values.toList();

  Future<void> start({int udpPort = kDiscoveryUdpPort}) async {
    await stop();
    try {
      try {
        _socket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          udpPort,
          reuseAddress: true,
          reusePort: true,
        );
      } catch (_) {
        _socket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          udpPort,
          reuseAddress: true,
        );
      }
      _socket?.broadcastEnabled = true;
      _socket?.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = _socket?.receive();
        if (datagram == null) return;
        try {
          final decoded =
              jsonDecode(utf8.decode(datagram.data)) as Map<String, dynamic>;
          final table = DiscoveredTable.tryFromBeaconJson(
            decoded,
            datagram.address.address,
          );
          if (table != null) {
            _tables[table.key] = table;
            _emit();
          }
        } catch (_) {
          // Ignore unrelated UDP packets.
        }
      });

      _pruneTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        final cutoff = DateTime.now().subtract(const Duration(seconds: 6));
        final before = _tables.length;
        _tables.removeWhere((_, t) => t.lastSeen.isBefore(cutoff));
        if (_tables.length != before) {
          _emit();
        }
      });
    } catch (_) {
      // Scanner failed to bind UDP port; manual IP entry remains available.
    }
  }

  void _emit() {
    if (_controller.isClosed) return;
    final sorted = _tables.values.toList()
      ..sort((a, b) => b.lastSeen.compareTo(a.lastSeen));
    _controller.add(sorted);
  }

  Future<void> stop() async {
    _pruneTimer?.cancel();
    _pruneTimer = null;
    _socket?.close();
    _socket = null;
    _tables.clear();
  }

  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }
}
