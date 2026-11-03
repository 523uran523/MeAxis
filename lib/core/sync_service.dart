import 'dart:async';

import 'sync_transport.dart';

/// High-level sync lifecycle states exposed to the UI.
enum SyncStatus { idle, syncing, success, error, offline, unauthenticated }

/// Result of a single synchronization attempt.
class SyncResult {
  const SyncResult({
    required this.success,
    this.pushed = 0,
    this.pulled = 0,
    this.conflicts = 0,
    this.cursor,
    this.error,
  });

  final bool success;
  final int pushed;
  final int pulled;
  final int conflicts;
  final String? cursor;
  final String? error;

  factory SyncResult.success({
    int pushed = 0,
    int pulled = 0,
    int conflicts = 0,
    String? cursor,
  }) => SyncResult(
    success: true,
    pushed: pushed,
    pulled: pulled,
    conflicts: conflicts,
    cursor: cursor,
  );

  factory SyncResult.failure(String error) =>
      SyncResult(success: false, error: error);
}

/// Contract for synchronizing local data with a remote backend.
///
/// Keeping this as an interface lets the app ship a local-only
/// [NoopSyncService] today and add a real backend (Supabase/Firebase/etc.)
/// later without touching feature code or repositories.
abstract interface class SyncService {
  /// Device identifier used for conflict attribution. May be null before
  /// [initialize] completes.
  String? get deviceId;

  /// Currently signed-in user id (remote), if any.
  String? get userId;

  bool get isSignedIn;

  /// Space/family management, when the current backend supports accounts.
  SyncSpaceTransport? get spaces;

  /// Server reachability check, when the backend has a server to ping.
  SyncServerProbe? get probe;

  SyncStatus get status;

  Stream<SyncStatus> get statusStream;

  DateTime? get lastSyncedAt;

  /// Prepare local sync state (device id, stored cursor, etc.).
  Future<void> initialize();

  /// Sign in with e-mail and password.
  Future<void> signIn({required String email, required String password});

  /// Create a new remote account.
  Future<void> signUp({required String email, required String password});

  Future<void> signOut();

  /// Re-reads the account state from the transport and publishes it.
  ///
  /// Needed when the account was changed outside of [signIn]/[signOut],
  /// for example by the settings screen.
  Future<void> refreshStatus();

  /// Push local changes and pull remote changes using last-write-wins per
  /// row plus soft deletes.
  Future<SyncResult> syncNow();

  /// Release resources held by this service.
  void dispose();
}

/// Default implementation used while no backend is configured.
class NoopSyncService implements SyncService {
  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();

  String? _deviceId;
  SyncStatus _status = SyncStatus.unauthenticated;

  @override
  String? get deviceId => _deviceId;

  @override
  String? get userId => null;

  @override
  bool get isSignedIn => false;

  @override
  SyncSpaceTransport? get spaces => null;

  @override
  SyncServerProbe? get probe => null;

  @override
  SyncStatus get status => _status;

  @override
  Stream<SyncStatus> get statusStream => _statusController.stream;

  @override
  DateTime? get lastSyncedAt => null;

  void _setStatus(SyncStatus next) {
    _status = next;
    if (!_statusController.isClosed) {
      _statusController.add(next);
    }
  }

  @override
  Future<void> initialize() async {
    _deviceId ??= 'local-device';
    _setStatus(SyncStatus.unauthenticated);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _setStatus(SyncStatus.unauthenticated);
    throw UnimplementedError('No sync backend configured');
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    _setStatus(SyncStatus.unauthenticated);
    throw UnimplementedError('No sync backend configured');
  }

  @override
  Future<void> signOut() async {
    _setStatus(SyncStatus.unauthenticated);
  }

  @override
  Future<void> refreshStatus() async {
    _setStatus(SyncStatus.unauthenticated);
  }

  @override
  Future<SyncResult> syncNow() async {
    _setStatus(SyncStatus.offline);
    return SyncResult.failure('No sync backend configured');
  }

  @override
  void dispose() {
    _statusController.close();
  }
}
