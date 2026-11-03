import 'dart:async';
import 'dart:convert';

import 'sync_service.dart';
import 'sync_transport.dart';
import '../data/repositories/sync_repository.dart';

/// Coordinates local sync queue state with a swappable [SyncTransport].
class SyncCoordinator implements SyncService {
  SyncCoordinator({required this.repository, required this._transport});

  final SyncRepository repository;
  SyncTransport _transport;

  /// Optional handler for applying pulled remote rows to local storage.
  Future<void> Function(List<Map<String, Object?>> rows)? onRemoteRows;

  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();

  String? _deviceId;
  SyncStatus _status = SyncStatus.unauthenticated;
  DateTime? _lastSyncedAt;

  void _setStatus(SyncStatus next) {
    _status = next;
    if (!_statusController.isClosed) {
      _statusController.add(next);
    }
  }

  @override
  String? get deviceId => _deviceId;

  @override
  String? get userId => _transport.currentUserId;

  @override
  bool get isSignedIn => _transport.isSignedIn;

  @override
  SyncSpaceTransport? get spaces => switch (_transport) {
    final SyncSpaceTransport transport => transport,
    _ => null,
  };

  @override
  SyncServerProbe? get probe => switch (_transport) {
    final SyncServerProbe transport => transport,
    _ => null,
  };

  @override
  SyncStatus get status => _status;

  @override
  Stream<SyncStatus> get statusStream => _statusController.stream;

  @override
  DateTime? get lastSyncedAt => _lastSyncedAt;

  @override
  Future<void> initialize() async {
    _deviceId = await repository.getOrCreateDeviceId();
    _lastSyncedAt = await repository.getLastSyncedAt();
    _status = _transport.isSignedIn
        ? SyncStatus.idle
        : SyncStatus.unauthenticated;
    _setStatus(_status);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _transport.signIn(email: email, password: password);
    _status = SyncStatus.idle;
    _setStatus(_status);
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    await _transport.signUp(email: email, password: password);
    _status = SyncStatus.idle;
    _setStatus(_status);
  }

  @override
  Future<void> signOut() async {
    await _transport.signOut();
    _status = SyncStatus.unauthenticated;
    _setStatus(_status);
  }

  @override
  Future<void> refreshStatus() async {
    _setStatus(_transport.isSignedIn ? SyncStatus.idle : SyncStatus.unauthenticated);
  }

  @override
  Future<SyncResult> syncNow() async {
    if (!_transport.isSignedIn) {
      _setStatus(SyncStatus.unauthenticated);
      return SyncResult.failure('Account is not connected');
    }

    _setStatus(SyncStatus.syncing);
    try {
      final pending = await repository.pending();

      // Pull first so file-based sync never overwrites remote changes that
      // have not yet been merged locally.
      final pullCursor = await repository.getCursor();
      final pullResult = await _transport.pull(cursor: pullCursor);
      if (onRemoteRows != null && pullResult.rows.isNotEmpty) {
        await onRemoteRows!(pullResult.rows);
      }
      if (pullResult.nextCursor != null) {
        await repository.setCursor(pullResult.nextCursor!);
      }

      int pushed = 0;
      if (pending.isNotEmpty || _transport.pushAlways) {
        final pushResult = await _transport.push(pending);
        for (final id in pushResult.acceptedIds) {
          await repository.acknowledge(id);
          pushed++;
        }
        for (final entry in pushResult.failed.entries) {
          await repository.markAttempt(entry.key, error: entry.value);
        }
        if (pushResult.failed.isNotEmpty) {
          throw StateError(
            'Push failed for ${pushResult.failed.length} item(s)',
          );
        }
      }

      if (_transport.backupProvider != null) {
        try {
          await repository.setState(
            'base_snapshot',
            jsonEncode(await _transport.backupProvider!()),
          );
        } catch (_) {
          // Snapshot persistence is best-effort.
        }
      }

      final now = DateTime.now();
      _lastSyncedAt = now;
      await repository.setLastSyncedAt(now);

      _setStatus(SyncStatus.success);
      return SyncResult.success(
        pushed: pushed,
        pulled: pullResult.rows.length,
        cursor: pullResult.nextCursor,
      );
    } catch (error) {
      _setStatus(SyncStatus.error);
      return SyncResult.failure(error.toString());
    }
  }

  @override
  void dispose() {
    _transport.dispose();
    if (!_statusController.isClosed) {
      _statusController.close();
    }
  }

  /// Allows replacing the transport after a backend is selected.
  void useTransport(SyncTransport transport) {
    _transport = transport;
    _status = transport.isSignedIn
        ? SyncStatus.idle
        : SyncStatus.unauthenticated;
    _setStatus(_status);
  }
}
