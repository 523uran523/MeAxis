import 'package:sqflite/sqflite.dart';

import '../../core/utils/app_utils.dart';
import '../models/sync_outbox_item.dart';

/// Local persistence for sync cursors, device identity and the offline outbox.
///
/// The repository is intentionally storage-oriented: conflict resolution and
/// transport live in [SyncService] implementations.
class SyncRepository {
  SyncRepository(this._db);

  final Database _db;

  static const String stateTable = 'sync_state';
  static const String outboxTable = 'sync_outbox';

  // ---------- sync state ----------

  Future<String?> getState(String key) async {
    final rows = await _db.query(
      stateTable,
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setState(String key, String value) async {
    await _db.insert(
      stateTable,
      <String, Object?>{
        'key': key,
        'value': value,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeState(String key) async {
    await _db.delete(stateTable, where: 'key = ?', whereArgs: <Object?>[key]);
  }

  Future<String> getOrCreateDeviceId() async {
    final existing = await getState('device_id');
    if (existing != null && existing.isNotEmpty) return existing;
    final id = newId();
    await setState('device_id', id);
    return id;
  }

  Future<String?> getCursor() => getState('cursor');

  Future<void> setCursor(String cursor) => setState('cursor', cursor);

  Future<DateTime?> getLastSyncedAt() async {
    final raw = await getState('last_synced_at');
    if (raw == null) return null;
    final ms = int.tryParse(raw);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setLastSyncedAt(DateTime value) =>
      setState('last_synced_at', value.millisecondsSinceEpoch.toString());

  // ---------- outbox ----------

  Future<void> enqueue({
    required String entityType,
    required String entityId,
    required String operation,
    String? payloadJson,
    String? idempotencyKey,
  }) async {
    final key = idempotencyKey ?? '$entityType:$entityId:$operation';
    await _db.insert(
      outboxTable,
      <String, Object?>{
        'id': newId(),
        'entity_type': entityType,
        'entity_id': entityId,
        'operation': operation,
        'payload_json': payloadJson,
        'idempotency_key': key,
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'attempts': 0,
        'last_error': null,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SyncOutboxItem>> pending({int limit = 100}) async {
    final rows = await _db.query(
      outboxTable,
      where: 'attempts < ?',
      whereArgs: const <Object?>[10],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(SyncOutboxItem.fromMap).toList();
  }

  Future<int> pendingCount() async {
    final rows = await _db
        .rawQuery('SELECT COUNT(*) AS c FROM $outboxTable');
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<void> markAttempt(String id, {String? error}) async {
    await _db.rawUpdate(
      'UPDATE $outboxTable SET attempts = attempts + 1, last_error = ? '
      'WHERE id = ?',
      <Object?>[error, id],
    );
  }

  Future<void> acknowledge(String id) async {
    await _db.delete(outboxTable, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> clear() async {
    await _db.delete(outboxTable);
  }
}