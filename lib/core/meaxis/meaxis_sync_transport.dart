import 'dart:async';

import '../../data/models/sync_outbox_item.dart';
import '../../data/repositories/sync_repository.dart';
import '../../state/settings_controller.dart';
import '../sync_transport.dart';
import 'meaxis_api.dart';

/// Table name used by the local outbox for a row type.
const Map<String, String> meAxisEntityTables = <String, String>{
  'account': 'accounts',
  'category': 'categories',
  'transaction': 'transactions',
  'budget': 'budgets',
  'recurring_payment': 'recurring_payments',
  'plan_item': 'plan_items',
  'member': 'members',
  'loan': 'loans',
  'loan_payment': 'loan_payments',
  'debt': 'debts',
  'goal': 'goals',
  'task': 'tasks',
  'project': 'projects',
  'tag': 'tags',
  'task_tag': 'task_tags',
  'subtask': 'subtasks',
  'session': 'sessions',
  'focus_goal': 'focus_goals',
  'habit': 'habits',
  'task_reminder': 'task_reminders',
  'habit_checkin': 'habit_checkins',
};

/// Row-based sync transport talking to the self-hosted MeAxis server.
///
/// The server keeps one versioned row per `(table, id)` and resolves conflicts
/// with last-write-wins on `updated_at`, so the client can simply push the full
/// local snapshot and let the server reject stale rows.
class MeAxisSyncTransport
    implements SyncTransport, SyncSpaceTransport, SyncServerProbe {
  MeAxisSyncTransport({
    required this.settings,
    required this.repository,
    MeAxisApi Function(String baseUrl)? apiFactory,
  }) : _apiFactory = apiFactory ?? ((url) => MeAxisApi(baseUrl: url));

  final SettingsController settings;
  final SyncRepository repository;
  final MeAxisApi Function(String baseUrl) _apiFactory;

  /// Local snapshot provider: rows shaped as
  /// `{table, id, updated_at, device_id, deleted, ...columns}`.
  Future<List<Map<String, Object?>>> Function()? rowsProvider;

  /// Called with server-side rows that won the conflict resolution so the
  /// stores can merge them locally.
  Future<void> Function(List<Map<String, Object?>> rows)? onServerRows;

  MeAxisApi? _api;
  String? _apiBaseUrl;

  @override
  bool get pushAlways => true;

  @override
  Future<Map<String, dynamic>> Function()? backupProvider;

  @override
  String? get currentUserId => settings.syncUserId;

  @override
  bool get isSignedIn =>
      (settings.syncToken ?? '').isNotEmpty &&
      (settings.syncSpaceId ?? '').isNotEmpty;

  MeAxisApi _client() {
    final baseUrl = settings.syncServerUrl;
    if (_api == null || _apiBaseUrl != baseUrl) {
      _api?.dispose();
      _api = _apiFactory(baseUrl);
      _apiBaseUrl = baseUrl;
    }
    return _api!;
  }

  String get _token => settings.syncToken ?? '';

  String get _spaceId => settings.syncSpaceId ?? '';

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final session = await _client().signIn(email: email, password: password);
    await _adoptSession(session);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    final session = await _client().signUp(email: email, password: password);
    await _adoptSession(session, createSpaceIfEmpty: true);
  }

  Future<void> _adoptSession(
    MeAxisSession session, {
    bool createSpaceIfEmpty = false,
  }) async {
    await settings.setSyncAccount(
      token: session.token,
      userId: session.user.id,
      email: session.user.email,
      name: session.user.name,
    );
    var spaces = await _client().spaces(session.token);
    if (spaces.isEmpty && createSpaceIfEmpty) {
      final created = await _client().createSpace(
        session.token,
        _defaultSpaceName(session.user),
      );
      spaces = <MeAxisSpace>[created];
    }
    if (spaces.isNotEmpty) {
      await settings.setSyncSpace(spaces.first.id);
      // A new space means the cursor from another space is meaningless.
      await repository.removeState('cursor');
    }
  }

  String _defaultSpaceName(MeAxisUser user) {
    final name = user.displayName;
    return name.isEmpty ? 'Моё пространство' : 'Пространство $name';
  }

  @override
  Future<void> signOut() async {
    final token = _token;
    if (token.isNotEmpty) {
      try {
        await _client().signOut(token);
      } catch (_) {
        // Local sign-out must succeed even when the server is unreachable.
      }
    }
    await settings.clearSyncAccount();
    await repository.removeState('cursor');
  }

  /// Reloads spaces for the signed-in user.
  @override
  Future<List<SyncSpace>> listSpaces() async {
    final spaces = await _client().spaces(_token);
    return spaces.map(_toSyncSpace).toList(growable: false);
  }

  SyncSpace _toSyncSpace(MeAxisSpace space) => SyncSpace(
    id: space.id,
    name: space.name,
    inviteCode: space.inviteCode,
    members: space.members,
    ownerId: space.ownerId,
  );

  @override
  Future<SyncSpace> createSpace(String name) async {
    final space = await _client().createSpace(_token, name);
    await settings.setSyncSpace(space.id);
    await repository.removeState('cursor');
    return _toSyncSpace(space);
  }

  @override
  Future<SyncSpace> joinSpace(String inviteCode) async {
    final space = await _client().joinSpace(_token, inviteCode);
    await settings.setSyncSpace(space.id);
    await repository.removeState('cursor');
    return _toSyncSpace(space);
  }

  @override
  Future<void> leaveSpace(String spaceId) async {
    await _client().leaveSpace(_token, spaceId);
    if (settings.syncSpaceId == spaceId) {
      await settings.setSyncSpace(null);
      await repository.removeState('cursor');
    }
  }

  @override
  Future<void> selectSpace(String spaceId) async {
    await settings.setSyncSpace(spaceId);
    await repository.removeState('cursor');
  }

  Future<MeAxisUser> me() async => (await _client().me(_token)).user;

  @override
  Future<Map<String, dynamic>> spaceStats() =>
      _client().spaceStats(_token, _spaceId);

  @override
  Future<void> ping() async {
    await _client().health();
  }

  @override
  Future<SyncPushResult> push(List<SyncOutboxItem> items) async {
    if (!isSignedIn) {
      return SyncPushResult(
        failed: <String, String>{
          for (final item in items) item.id: 'Аккаунт не подключён',
        },
      );
    }
    final provider = rowsProvider;
    if (provider == null) return const SyncPushResult();

    try {
      final rows = await provider();
      final tombstones = _tombstones(items);
      final payload = <Map<String, Object?>>[
        ...rows.map(_toServerRecord),
        ...tombstones,
      ];
      if (payload.isEmpty) {
        return SyncPushResult(
          acceptedIds: items.map((item) => item.id).toList(growable: false),
        );
      }
      final response = await _client().push(
        token: _token,
        spaceId: _spaceId,
        rows: payload,
      );
      if (response.conflicts.isNotEmpty && onServerRows != null) {
        await onServerRows!(response.conflicts.map(_fromServerRecord).toList());
      }
      return SyncPushResult(
        acceptedIds: items.map((item) => item.id).toList(growable: false),
      );
    } on MeAxisApiException catch (error) {
      return SyncPushResult(
        failed: <String, String>{
          for (final item in items) item.id: error.message,
        },
      );
    } catch (error) {
      return SyncPushResult(
        failed: <String, String>{
          for (final item in items) item.id: error.toString(),
        },
      );
    }
  }

  List<Map<String, Object?>> _tombstones(List<SyncOutboxItem> items) {
    final result = <Map<String, Object?>>[];
    for (final item in items) {
      if (item.operation != 'delete') continue;
      final table = meAxisEntityTables[item.entityType];
      if (table == null) continue;
      result.add(<String, Object?>{
        'table': table,
        'id': item.entityId,
        'updated_at': item.createdAt.millisecondsSinceEpoch,
        'device_id': settings.syncDeviceId ?? '',
        'deleted': true,
      });
    }
    return result;
  }

  Map<String, Object?> _toServerRecord(Map<String, Object?> row) {
    final table = (row['table'] ?? '').toString();
    final id = (row['id'] ?? '').toString();
    final data = <String, Object?>{};
    for (final entry in row.entries) {
      if (entry.key == 'table' ||
          entry.key == 'data' ||
          entry.key == 'deleted' ||
          entry.key == 'device_id') {
        continue;
      }
      data[entry.key] = entry.value;
    }
    return <String, Object?>{
      'table': table,
      'id': id,
      'data': data,
      'updated_at': (row['updated_at'] as num?)?.toInt() ?? 0,
      'device_id': (row['device_id'] ?? settings.syncDeviceId ?? '').toString(),
      'deleted': row['deleted'] == true,
    };
  }

  Map<String, Object?> _fromServerRecord(Map<String, Object?> record) {
    final result = <String, Object?>{};
    final data = record['data'];
    if (data is Map) {
      for (final entry in data.entries) {
        result[entry.key.toString()] = entry.value;
      }
    }
    result['table'] = record['table'];
    result['id'] = record['id'];
    result['updated_at'] = record['updated_at'];
    result['device_id'] = record['device_id'];
    if (record['deleted'] == true) {
      result['deleted_at'] = record['updated_at'];
    }
    return result;
  }

  @override
  Future<SyncPullResult> pull({String? cursor}) async {
    if (!isSignedIn) return const SyncPullResult();

    final since = int.tryParse(cursor ?? '') ?? 0;
    final rows = <Map<String, Object?>>[];
    var next = since;
    try {
      for (var page = 0; page < 20; page++) {
        final response = await _client().pull(
          token: _token,
          spaceId: _spaceId,
          since: next,
        );
        rows.addAll(response.rows.map(_fromServerRecord));
        if (response.next > next) next = response.next;
        if (!response.more) break;
      }
      return SyncPullResult(rows: rows, nextCursor: '$next');
    } on MeAxisApiException catch (error) {
      if (error.isOffline) rethrow;
      if (error.statusCode == 403 || error.statusCode == 401) {
        // Session expired or the space is gone: keep the cursor untouched.
        rethrow;
      }
      rethrow;
    }
  }

  @override
  void dispose() {
    _api?.dispose();
    _api = null;
  }
}
