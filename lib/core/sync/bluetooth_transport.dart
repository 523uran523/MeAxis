import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'transport.dart';
import 'snapshot_crypto.dart';

/// MeAxis BLE Service UUID
const String _kServiceUuid = '0000fff0-0000-1000-8000-00805f9b34fb';
/// Write characteristic (sender -> receiver)
const String _kWriteUuid = '0000fff1-0000-1000-8000-00805f9b34fb';
/// Notify characteristic (receiver -> sender)
const String _kNotifyUuid = '0000fff2-0000-1000-8000-00805f9b34fb';

/// Max chunk size for BLE write (MTU - 3, default MTU=23, negotiated up to 512)
const int _kChunkSize = 500;

/// Protocol opcodes
const int _opStart = 0x01;      // Start transfer: {op, totalLen:4, chunks:2}
const int _opChunk = 0x02;      // Data chunk: {op, chunkIndex:2, data...}
const int _opEnd = 0x03;        // End transfer: {op, checksum:32}
const int _opAck = 0x04;        // Ack: {op, chunkIndex:2}
const int _opError = 0xFF;      // Error: {op, errorCode:1, msg...}

class BluetoothTransport extends SyncTransport {
  BluetoothTransport();

  @override
  String get id => 'bluetooth';

  @override
  String get displayName => 'Bluetooth';

  @override
  SyncTransportType get type => SyncTransportType.bluetooth;

  @override
  Future<bool> get isAvailable async {
    try {
      return await FlutterBluePlus.isSupported;
    } catch (_) {
      return false;
    }
  }

  // State
  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _writeChar;
  BluetoothCharacteristic? _notifyChar;
  StreamSubscription<List<int>>? _notifySub;
  final _receiveController = StreamController<({SyncPeer peer, String encryptedSnapshot, String passphrase})>.broadcast();
  final _discoverController = StreamController<SyncPeer>.broadcast();
  StreamSubscription<List<ScanResult>>? _scanSub;
  bool _isReceiving = false;
  String? _receiveBuffer;
  int _expectedChunks = 0;
  Completer<SyncResult>? _sendCompleter;

  @override
  Stream<SyncPeer> discover({Duration? timeout}) {
    _startScan(timeout ?? const Duration(seconds: 15));
    return _discoverController.stream;
  }

  Future<void> _startScan(Duration timeout) async {
    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    }

    _scanSub = FlutterBluePlus.scanResults.listen((results) {
      for (final r in results) {
        if (r.advertisementData.serviceUuids.any((u) => u.toString().toLowerCase() == _kServiceUuid.toLowerCase())) {
          _discoverController.add(SyncPeer(
            id: r.device.remoteId.str,
            name: r.advertisementData.advName.isNotEmpty ? r.advertisementData.advName : 'MeAxis Device',
            transportType: SyncTransportType.bluetooth,
            metadata: {'rssi': r.rssi, 'device': r.device},
          ));
        }
      }
    }, onError: (_) {});

    await FlutterBluePlus.startScan(
      withServices: [Guid(_kServiceUuid)],
      timeout: timeout,
    );
  }

  @override
  Future<void> stopDiscovery() async {
    await FlutterBluePlus.stopScan();
    await _scanSub?.cancel();
  }

  @override
  Future<SyncResult> sendSnapshot({
    required SyncPeer peer,
    required Map<String, dynamic> plainSnapshot,
    required String passphrase,
  }) async {
    _sendCompleter = Completer<SyncResult>();

    try {
      // Get device from peer metadata
      final device = peer.metadata['device'] as BluetoothDevice?;
      if (device == null) {
        return SyncResult.fail('Device not found in peer metadata');
      }

      // Connect
      await device.connect(autoConnect: false, mtu: 512);
      _connectedDevice = device;

      // Discover services
      final services = await device.discoverServices();
      final service = services.firstWhere(
        (s) => s.uuid.toString().toLowerCase() == _kServiceUuid.toLowerCase(),
        orElse: () => throw Exception('MeAxis service not found'),
      );

      _writeChar = service.characteristics.firstWhere(
        (c) => c.uuid.toString().toLowerCase() == _kWriteUuid.toLowerCase(),
      );
      _notifyChar = service.characteristics.firstWhere(
        (c) => c.uuid.toString().toLowerCase() == _kNotifyUuid.toLowerCase(),
      );

      // Subscribe to notifications for ACKs
      await _notifyChar!.setNotifyValue(true);
      _notifySub = _notifyChar!.lastValueStream.listen(_handleNotify);

      // Encrypt and chunk
      final envelope = SnapshotCrypto.encryptSnapshot(plainSnapshot, passphrase);
      final data = utf8.encode(envelope);
      final totalChunks = (data.length / _kChunkSize).ceil();

      // Send START
      final startPkt = BytesBuilder();
      startPkt.add([_opStart]);
      startPkt.add(_int32ToBytes(data.length));
      startPkt.add(_int16ToBytes(totalChunks));
      await _writeChar!.write(startPkt.toBytes(), withoutResponse: false);

      // Wait for ACK 0
      await _waitForAck(0, timeout: const Duration(seconds: 5));

      // Send chunks
      for (int i = 0; i < totalChunks; i++) {
        final start = i * _kChunkSize;
        final end = (start + _kChunkSize).clamp(0, data.length);
        final chunk = data.sublist(start, end);

        final pkt = BytesBuilder();
        pkt.add([_opChunk]);
        pkt.add(_int16ToBytes(i));
        pkt.add(chunk);
        await _writeChar!.write(pkt.toBytes(), withoutResponse: false);

        // Wait for ACK
        await _waitForAck(i + 1, timeout: const Duration(seconds: 5));
      }

      // Send END with checksum
      final checksum = _checksum(data);
      final endPkt = BytesBuilder();
      endPkt.add([_opEnd]);
      endPkt.add(_int32ToBytes(checksum));
      await _writeChar!.write(endPkt.toBytes(), withoutResponse: false);

      // Wait for final ACK
      await _waitForAck(totalChunks, timeout: const Duration(seconds: 5));

      await _cleanup();
      // ignore: unawaited_return_in_try_block
      return _sendCompleter!.future;
    } catch (e) {
      await _cleanup();
      return SyncResult.fail('Send failed: $e');
    }
  }

  Future<void> _waitForAck(int expectedChunk, {required Duration timeout}) async {
    try {
      await Future.any([
        _sendCompleter!.future,
        Future.delayed(timeout).then((_) => throw TimeoutException('ACK timeout for chunk $expectedChunk')),
      ]);
    } catch (e) {
      if (e is TimeoutException) rethrow;
      // If completer completed with error, propagate
      if (!_sendCompleter!.isCompleted) rethrow;
    }
  }

  void _handleNotify(List<int> value) {
    if (value.isEmpty) return;
    final op = value[0];

    switch (op) {
      case _opAck:
        if (value.length >= 3) {
          final chunkIndex = _bytesToInt16(value.sublist(1, 3));
          if (!_sendCompleter!.isCompleted) {
            if (chunkIndex == _expectedChunks) {
              _sendCompleter!.complete(SyncResult.ok(bytes: chunkIndex * _kChunkSize));
            }
          }
        }
        break;
      case _opStart:
        // Incoming transfer
        _handleIncomingStart(value.sublist(1));
        break;
      case _opChunk:
        _handleIncomingChunk(value.sublist(1));
        break;
      case _opEnd:
        _handleIncomingEnd(value.sublist(1));
        break;
      case _opError:
        final errMsg = utf8.decode(value.sublist(2));
        if (!_sendCompleter!.isCompleted) {
          _sendCompleter!.complete(SyncResult.fail('Remote error: $errMsg'));
        }
        break;
    }
  }

  void _handleIncomingStart(List<int> data) {
    if (data.length < 6) return;
    final chunks = _bytesToInt16(data.sublist(4, 6));
    _isReceiving = true;
    _receiveBuffer = '';
    _expectedChunks = chunks;
  }

  void _handleIncomingChunk(List<int> data) {
    if (!_isReceiving || data.length < 2) return;
    final chunkIndex = _bytesToInt16(data.sublist(0, 2));
    final chunkData = data.sublist(2);
    _receiveBuffer = (_receiveBuffer ?? '') + utf8.decode(chunkData);

    // Send ACK
    final ack = BytesBuilder();
    ack.add([_opAck]);
    ack.add(_int16ToBytes(chunkIndex));
    _writeChar?.write(ack.toBytes(), withoutResponse: false);
  }

  void _handleIncomingEnd(List<int> data) {
    if (!_isReceiving || data.length < 4) return;
    final checksum = _bytesToInt32(data.sublist(0, 4));
    final computed = _checksum(utf8.encode(_receiveBuffer!));

    if (checksum == computed && _receiveBuffer != null) {
      // Emit received snapshot - passphrase must be entered by user
      // For now, we emit with empty passphrase; UI should prompt
      _receiveController.add((
        peer: SyncPeer(
          id: _connectedDevice?.remoteId.str ?? 'unknown',
          name: _connectedDevice?.platformName ?? 'MeAxis Device',
          transportType: SyncTransportType.bluetooth,
        ),
        encryptedSnapshot: _receiveBuffer!,
        passphrase: '', // User must provide
      ));
    } else {
      // Send error
      final err = BytesBuilder();
      err.add([_opError]);
      err.add([0x01]); // checksum mismatch
      err.add(utf8.encode('Checksum mismatch'));
      _writeChar?.write(err.toBytes(), withoutResponse: false);
    }
    _isReceiving = false;
  }

  @override
  Stream<({SyncPeer peer, String encryptedSnapshot, String passphrase})> receive() {
    // Start advertising/listening
    _startAdvertising();
    return _receiveController.stream;
  }

  Future<void> _startAdvertising() async {
    // Note: flutter_blue_plus doesn't support peripheral mode on Android.
    // For true peripheral mode, we'd need native code.
    // For now, we just accept connections when scanned by others.
    // The other device initiates connection and we respond via GATT.
  }

  @override
  Future<void> cancel() async {
    await _cleanup();
  }

  @override
  Future<void> dispose() async {
    await _cleanup();
    await _receiveController.close();
    await _discoverController.close();
  }

  Future<void> _cleanup() async {
    _isReceiving = false;
    await _notifySub?.cancel();
    _notifySub = null;
    if (_connectedDevice != null) {
      try {
        await _connectedDevice!.disconnect();
      } catch (_) {}
    }
    _connectedDevice = null;
    _writeChar = null;
    _notifyChar = null;
  }

  // Helpers
  List<int> _int32ToBytes(int value) => [
    (value >> 24) & 0xFF,
    (value >> 16) & 0xFF,
    (value >> 8) & 0xFF,
    value & 0xFF,
  ];

  List<int> _int16ToBytes(int value) => [
    (value >> 8) & 0xFF,
    value & 0xFF,
  ];

  int _bytesToInt32(List<int> bytes) =>
      (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3];

  int _bytesToInt16(List<int> bytes) => (bytes[0] << 8) | bytes[1];

  int _checksum(List<int> data) {
    int sum = 0;
    for (final b in data) {
      sum = (sum + b) & 0xFFFFFFFF;
    }
    return sum;
  }
}