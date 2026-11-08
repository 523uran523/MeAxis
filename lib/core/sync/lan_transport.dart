import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'transport.dart';
import 'snapshot_crypto.dart';

/// LAN discovery port (UDP broadcast)
const int _kDiscoveryPort = 53001;

/// LAN data transfer port (TCP)
const int _kDataPort = 53002;

/// Max chunk size for TCP write
const int _kChunkSize = 4096;

/// Discovery interval
const Duration _kDiscoveryInterval = Duration(seconds: 3);

/// LAN transport: UDP broadcast for discovery + TCP socket for data transfer.
class LanTransport extends SyncTransport {
  LanTransport();

  @override
  String get id => 'lan';

  @override
  String get displayName => 'Wi-Fi (LAN)';

  @override
  SyncTransportType get type => SyncTransportType.lan;

  @override
  Future<bool> get isAvailable async => true;

  // Discovery state
  RawDatagramSocket? _udpBroadcastSocket;
  RawDatagramSocket? _udpListenSocket;
  Timer? _broadcastTimer;
  ServerSocket? _tcpServer;
  final _discoverController = StreamController<SyncPeer>.broadcast();
  final _receiveController = StreamController<({SyncPeer peer, String encryptedSnapshot, String passphrase})>.broadcast();
  final List<SyncPeer> _knownPeers = [];
  String? _deviceName;
  String? _localIp;

  @override
  Stream<SyncPeer> discover({Duration? timeout}) {
    _startDiscovery(timeout ?? const Duration(seconds: 30));
    return _discoverController.stream;
  }

  Future<void> _startDiscovery(Duration timeout) async {
    _deviceName ??= 'MeAxis-${Platform.localHostname}';
    _localIp ??= await getLocalIp();

    // Start UDP broadcaster (advertise self)
    await _startBroadcasting();

    // Start UDP listener (discover others)
    await _startListening();

    // Start TCP server for incoming connections
    await _startTcpServer();

    // Schedule stop
    await Future.delayed(timeout);
    await stopDiscovery();
  }

  Future<void> _startBroadcasting() async {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.broadcastEnabled = true;
    _udpBroadcastSocket = socket;

    _broadcastTimer = Timer.periodic(_kDiscoveryInterval, (_) {
      final msg = 'MEAXIS_HOST;$_localIp;$_kDataPort;$_deviceName';
      final data = utf8.encode(msg);
      socket.send(data, InternetAddress('255.255.255.255'), _kDiscoveryPort);
    });

    // Send initial broadcast
    final msg = 'MEAXIS_HOST;$_localIp;$_kDataPort;$_deviceName';
    socket.send(utf8.encode(msg), InternetAddress('255.255.255.255'), _kDiscoveryPort);
  }

  Future<void> _startListening() async {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, _kDiscoveryPort, reuseAddress: true);
    _udpListenSocket = socket;

    socket.listen((event) {
      if (event == RawSocketEvent.read) {
        final dg = socket.receive();
        if (dg == null) return;
        final msg = utf8.decode(dg.data);
        if (!msg.startsWith('MEAXIS_HOST;')) return;

        final parts = msg.split(';');
        if (parts.length < 4) return;

        final ip = parts[1];
        final port = int.tryParse(parts[2]) ?? _kDataPort;
        final name = parts.sublist(3).join(';');

        // Skip self
        if (ip == _localIp && _knownPeers.any((p) => p.id == ip)) return;
        // Actually check if it's us
        if (ip == _localIp) return;

        final peerId = '$ip:$port';
        if (!_knownPeers.any((p) => p.id == peerId)) {
          final peer = SyncPeer(
            id: peerId,
            name: name,
            transportType: SyncTransportType.lan,
            metadata: {'ip': ip, 'port': port},
          );
          _knownPeers.add(peer);
          _discoverController.add(peer);
        }
      }
    });
  }

  Future<void> _startTcpServer() async {
    final server = await ServerSocket.bind(InternetAddress.anyIPv4, _kDataPort, shared: true);
    _tcpServer = server;

    server.listen((client) async {
      try {
        final data = await _readFromSocket(client);
        final message = utf8.decode(data);

        // Parse incoming; expecting encrypted snapshot envelope
        // The format: "MEAXIS_SNAPSHOT_START;<passphrase_placeholder>;<envelope>"
        // For simplicity, we receive the full encrypted envelope first
        _receiveController.add((
          peer: SyncPeer(
            id: '${client.remoteAddress.address}:${client.remotePort}',
            name: 'LAN Device',
            transportType: SyncTransportType.lan,
          ),
          encryptedSnapshot: message,
          passphrase: '',
        ));
      } catch (e) {
        // ignore
      } finally {
        await client.close();
      }
    });
  }

  Future<Uint8List> _readFromSocket(Socket socket) async {
    final chunks = <List<int>>[];
    await for (final chunk in socket) {
      chunks.add(chunk);
    }
    var total = 0;
    for (final c in chunks) total += c.length;
    final result = Uint8List(total);
    var offset = 0;
    for (final c in chunks) {
      result.setRange(offset, offset + c.length, c);
      offset += c.length;
    }
    return result;
  }

  Future<String> getLocalIp() async {
    // Get first non-loopback IPv4 address
    for (final iface in await NetworkInterface.list()) {
      for (final addr in iface.addresses) {
        if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
          return addr.address;
        }
      }
    }
    return '0.0.0.0';
  }

  @override
  Future<void> stopDiscovery() async {
    _broadcastTimer?.cancel();
    _broadcastTimer = null;
    _udpBroadcastSocket?.close();
    _udpBroadcastSocket = null;
    _udpListenSocket?.close();
    _udpListenSocket = null;
    await _tcpServer?.close();
    _tcpServer = null;
  }

  @override
  Future<SyncResult> sendSnapshot({
    required SyncPeer peer,
    required Map<String, dynamic> plainSnapshot,
    required String passphrase,
  }) async {
    try {
      final ip = peer.metadata['ip'] as String?;
      final port = peer.metadata['port'] as int? ?? _kDataPort;
      if (ip == null) {
        return SyncResult.fail('Peer IP not available');
      }

      // Connect to peer TCP server
      final socket = await Socket.connect(ip, port, timeout: const Duration(seconds: 5));

      // Encrypt snapshot
      final envelope = SnapshotCrypto.encryptSnapshot(plainSnapshot, passphrase);

      // Transfer with chunked protocol
      final data = utf8.encode(envelope);

      // Header: 4-byte length + marker
      final header = BytesBuilder();
      header.add(_int32ToBytes(data.length));
      header.add([0x01]); // transferred snapshot
      await _writeAll(socket, header.toBytes());

      // Body
      await _writeAll(socket, data);

      // Trailer: 4-byte checksum
      await _writeAll(socket, _int32ToBytes(_checksum(data)));

      await socket.flush();
      await socket.close();

      return SyncResult.ok(bytes: data.length);
    } catch (e) {
      return SyncResult.fail('LAN send failed: $e');
    }
  }

  Future<void> _writeAll(Socket socket, List<int> data) async {
    var offset = 0;
    while (offset < data.length) {
      final end = (offset + _kChunkSize).clamp(0, data.length);
      final chunk = data.sublist(offset, end);
      socket.add(chunk);
      await socket.flush();
      offset = end;
    }
  }

  @override
  Stream<({SyncPeer peer, String encryptedSnapshot, String passphrase})> receive() {
    _startTcpServer();
    return _receiveController.stream;
  }

  @override
  Future<void> cancel() async {
    await stopDiscovery();
  }

  @override
  Future<void> dispose() async {
    await stopDiscovery();
    await _discoverController.close();
    await _receiveController.close();
  }

  // Helpers
  List<int> _int32ToBytes(int value) => [
    (value >> 24) & 0xFF,
    (value >> 16) & 0xFF,
    (value >> 8) & 0xFF,
    value & 0xFF,
  ];

  int _checksum(List<int> data) {
    int sum = 0;
    for (final b in data) {
      sum = (sum + b) & 0xFFFFFFFF;
    }
    return sum;
  }
}