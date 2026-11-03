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

/// Shared space (family) as exposed to the UI.
class SyncSpace {
  const SyncSpace({
    required this.id,
    required this.name,
    this.inviteCode = '',
    this.members = 1,
    this.ownerId = '',
  });

  final String id;
  final String name;
  final String inviteCode;
  final int members;
  final String ownerId;

  bool get hasInvite => inviteCode.isNotEmpty;
}

/// Optional capabilities for backends where several accounts share one space.
///
/// Kept separate from [SyncTransport] so transports without accounts (files,
/// local-only) do not have to implement anything.
abstract interface class SyncSpaceTransport {
  Future<List<SyncSpace>> listSpaces();

  Future<SyncSpace> createSpace(String name);

  Future<SyncSpace> joinSpace(String inviteCode);

  Future<void> leaveSpace(String spaceId);

  Future<void> selectSpace(String spaceId);

  Future<Map<String, dynamic>> spaceStats();
}

/// Backends that can report whether their server is reachable.
abstract interface class SyncServerProbe {
  /// Throws when the server cannot be reached.
  Future<void> ping();
}

/// Transport abstraction. Replace [NoopSyncTransport] with a real backend
/// adapter (Supabase/Firebase/custom API) without touching feature code.
abstract interface class SyncTransport {
  String? get currentUserId;

  bool get isSignedIn;

  /// When true the transport is snapshot-based: [push] must run even if the
  /// local outbox is empty, otherwise the first snapshot never reaches the
  /// server.
  bool get pushAlways;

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
  bool get pushAlways => false;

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
