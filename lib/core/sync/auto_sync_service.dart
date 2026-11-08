import 'dart:async';

import '../sync/transport.dart';
import '../sync/snapshot_crypto.dart';

/// Auto-sync orchestrator.
///
/// Tries available transports in priority order (LAN → Bluetooth → Yandex.Disk → file)
/// when data changes or on a timer.
class AutoSyncService {
  AutoSyncService({
    required this.transports,
    required this.getPlainSnapshot,
    required this.onImportSnapshot,
  });

  /// Available transports (should include Bluetooth, LAN, etc.).
  final List<SyncTransport> transports;

  /// Callback that returns current plain snapshot data.
  final Future<Map<String, dynamic>> Function() getPlainSnapshot;

  /// Callback invoked when a snapshot is successfully received/imported.
  final Future<void> Function(Map<String, dynamic> plain, String passphrase) onImportSnapshot;

  /// Transport priority order.
  static const List<SyncTransportType> _priority = [
    SyncTransportType.lan,
    SyncTransportType.bluetooth,
    SyncTransportType.yandexDisk,
    SyncTransportType.file,
  ];

  // State
  bool _running = false;
  Timer? _periodicTimer;
  final _logController = StreamController<AutoSyncLogEntry>.broadcast();
  SyncTransportType? _lastSuccessfulTransport;
  DateTime? _lastSyncTime;
  int _consecutiveFailures = 0;

  /// Stream of sync log entries for diagnostics.
  Stream<AutoSyncLogEntry> get logStream => _logController.stream;

  /// Last successful transport type.
  SyncTransportType? get lastSuccessfulTransport => _lastSuccessfulTransport;

  /// Last sync time.
  DateTime? get lastSyncTime => _lastSyncTime;

  /// Consecutive failures count.
  int get consecutiveFailures => _consecutiveFailures;

  /// Whether auto-sync is currently running.
  bool get isRunning => _running;

  // Settings knobs (set by UI)
  bool enabled = true;
  bool wifiOnly = true;
  Duration interval = const Duration(minutes: 5);
  bool isOnWifi = true;

  /// Start auto-sync with periodic attempts.
  Future<void> start() async {
    if (_running) return;
    _running = true;
    _periodicTimer = Timer.periodic(interval, (_) => _trySyncOnce());
  }

  /// Stop auto-sync.
  Future<void> stop() async {
    _periodicTimer?.cancel();
    _periodicTimer = null;
    _running = false;
  }

  /// Trigger a single sync attempt immediately (e.g., after data change).
  Future<AutoSyncResult> syncNow({
    SyncTransportType? preferredTransport,
    String? passphrase,
  }) async {
    if (!enabled) {
      return AutoSyncResult.skipped('Auto-sync disabled');
    }
    if (wifiOnly && !isOnWifi) {
      return AutoSyncResult.skipped('Wi-Fi only mode, not on Wi-Fi');
    }

    passphrase ??= ''; // Caller should provide
    final snapshot = await getPlainSnapshot();

    // Build transport list in priority order.
    final orderedTransports = <SyncTransport>[];
    if (preferredTransport != null) {
      final t = transports.where((t) => t.type == preferredTransport).firstOrNull;
      if (t != null && await t.isAvailable) orderedTransports.add(t);
    }
    for (final type in _priority) {
      if (preferredTransport != null && type == preferredTransport) continue;
      final t = transports.where((t) => t.type == type).firstOrNull;
      if (t != null && await t.isAvailable) orderedTransports.add(t);
    }

    if (orderedTransports.isEmpty) {
      return AutoSyncResult.skipped('No transports available');
    }

    for (final transport in orderedTransports) {
      // On receive: listen for incoming
      _listenForIncoming(transport, passphrase);

      // Try send (need a peer — here we discover one)
      try {
        final peers = await _discoverPeers(transport);
        if (peers.isEmpty) {
          _log('No peers found via ${transport.displayName}');
          continue;
        }
        final peer = peers.first;
        final result = await transport.sendSnapshot(
          peer: peer,
          plainSnapshot: snapshot,
          passphrase: passphrase,
        );

        if (result.success) {
          _lastSuccessfulTransport = transport.type;
          _lastSyncTime = DateTime.now();
          _consecutiveFailures = 0;
          _log('Sync succeeded via ${transport.displayName} (${result.bytesTransferred} bytes)');
          return AutoSyncResult.success(transport: transport.displayName, bytes: result.bytesTransferred);
        } else {
          _consecutiveFailures++;
          _log('Sync failed via ${transport.displayName}: ${result.message}');
        }
      } catch (e) {
        _consecutiveFailures++;
        _log('Sync error via ${transport.displayName}: $e');
      }
    }

    return AutoSyncResult.failure('All transports failed');
  }

  Future<List<SyncPeer>> _discoverPeers(SyncTransport transport) async {
    try {
      final completer = Completer<List<SyncPeer>>();
      final peers = <SyncPeer>[];
      final sub = transport.discover(timeout: const Duration(seconds: 5)).listen(
        (p) => peers.add(p),
        onError: (_) {},
        onDone: () {
          if (!completer.isCompleted) completer.complete(peers);
        },
      );
      final discovered = await completer.future;
      // Also stop after 5 sec if not done
      await sub.cancel();
      return discovered;
    } catch (_) {
      return const [];
    }
  }

  void _listenForIncoming(SyncTransport transport, String passphrase) {
    transport.receive().listen((event) async {
      try {
        final plain = SnapshotCrypto.readSnapshot(event.encryptedSnapshot, passphrase: passphrase);
        await onImportSnapshot(plain, passphrase);
        _log('Incoming snapshot imported from ${transport.displayName}');
      } catch (e) {
        _log('Failed to import incoming snapshot: $e');
      }
    });
  }

  Future<void> _trySyncOnce() async {
    if (!enabled) return;
    if (wifiOnly && !isOnWifi) return;
    await syncNow(passphrase: ''); // Placeholder; caller should supply
  }

  void _log(String message) {
    _logController.add(AutoSyncLogEntry(
      timestamp: DateTime.now(),
      message: message,
    ));
  }

  Future<void> dispose() async {
    await stop();
    await _logController.close();
    for (final t in transports) {
      await t.dispose();
    }
  }
}

/// Result of auto-sync attempt.
class AutoSyncResult {
  const AutoSyncResult._({
    required this.success,
    required this.skipped,
    this.transportName,
    this.bytesTransferred = 0,
    this.message,
  });

  final bool success;
  final bool skipped;
  final String? transportName;
  final int bytesTransferred;
  final String? message;

  factory AutoSyncResult.success({required String transport, int bytes = 0}) =>
      AutoSyncResult._(success: true, skipped: false, transportName: transport, bytesTransferred: bytes);

  factory AutoSyncResult.failure(String message) =>
      AutoSyncResult._(success: false, skipped: false, message: message);

  factory AutoSyncResult.skipped(String message) =>
      AutoSyncResult._(success: false, skipped: true, message: message);
}

/// Log entry for sync diagnostics.
class AutoSyncLogEntry {
  const AutoSyncLogEntry({
    required this.timestamp,
    required this.message,
  });

  final DateTime timestamp;
  final String message;

  @override
  String toString() => '[${timestamp.toIso8601String()}] $message';
}
