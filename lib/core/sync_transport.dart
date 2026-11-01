import 'dart:async';

import '../data/models/sync_outbox_item.dart';

/// Result of pushing a batch of outbox items to a remote backend.
class SyncPushResult {
  const SyncPushResult({
    this.acceptedIds = const <String>[],
    this.failed = const <String, String>{},
  });

  final List<String> acceptedIds;
  final Map<String, String> failed;
}

/// Result of pulling remote changes since a cursor.
class SyncPullResult {
  const SyncPullResult({
    this.rows = const <Map<String, Object?>>[],
    this.nextCursor,
  });

  /// Each row must contain at least `table` and `id` and sync columns.
  final List<Map<String, Object?>> rows;
  final String? nextCursor;
}

/// Transport abstraction. Replace [NoopSyncTransport] with a real backend
/// adapter (Supabase/Firebase/custom API) without touching feature code.
abstract interface class SyncTransport {
  String? get currentUserId;

  bool get isSignedIn;

  /// Optional callback providing a full local backup for file-based transports.
  Future<Map<String, dynamic>> Function()? get backupProvider;

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({required String email, required String password});

  Future<void> signOut();

  Future<SyncPushResult> push(List<SyncOutboxItem> items);

  Future<SyncPullResult> pull({String? cursor});

  void dispose();
}

/// Default transport used until a backend is selected.
class NoopSyncTransport implements SyncTransport {
  @override
  String? get currentUserId => null;

  @override
  bool get isSignedIn => false;

  @override
  Future<Map<String, dynamic>> Function()? get backupProvider => null;

  @override
  Future<void> signIn({required String email, required String password}) async {
    throw UnimplementedError('No sync backend configured');
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    throw UnimplementedError('No sync backend configured');
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<SyncPushResult> push(List<SyncOutboxItem> items) async {
    return const SyncPushResult();
  }

  @override
  Future<SyncPullResult> pull({String? cursor}) async {
    return const SyncPullResult();
  }

  @override
  void dispose() {}
}
