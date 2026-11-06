import 'package:sqflite/sqflite.dart';

/// Участники задачи (кто вместе делает дело или идёт на событие).
///
/// Таблица `foc_task_members` — связь многие-ко-многим с составным ключом,
/// поэтому строки пишутся напрямую, без отдельной модели.
class TaskMemberRepository {
  TaskMemberRepository(this._db);

  final Database _db;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<Map<String, List<String>>> allMembers() async {
    final rows = await _db.query(
      'foc_task_members',
      where: 'deleted_at IS NULL',
    );
    final result = <String, List<String>>{};
    for (final row in rows) {
      final taskId = row['task_id'] as String?;
      final memberId = row['member_id'] as String?;
      if (taskId == null || memberId == null) continue;
      result.putIfAbsent(taskId, () => <String>[]).add(memberId);
    }
    return result;
  }

  Future<List<String>> memberIdsForTask(String taskId) async {
    final rows = await _db.query(
      'foc_task_members',
      columns: <String>['member_id'],
      where: 'task_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[taskId],
    );
    return rows.map((row) => row['member_id'] as String).toList();
  }

  /// Полная замена состава: недостающие связи помечаются удалёнными, а не
  /// стираются, иначе удаление не доедет до второго устройства.
  Future<void> setMembersForTask(String taskId, List<String> memberIds) async {
    final now = _now();
    await _db.transaction((txn) async {
      await txn.update(
        'foc_task_members',
        <String, Object?>{'deleted_at': now, 'updated_at': now},
        where: 'task_id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[taskId],
      );
      for (final memberId in memberIds) {
        final updated = await txn.update(
          'foc_task_members',
          <String, Object?>{'deleted_at': null, 'updated_at': now},
          where: 'task_id = ? AND member_id = ?',
          whereArgs: <Object?>[taskId, memberId],
        );
        if (updated == 0) {
          await txn.insert('foc_task_members', <String, Object?>{
            'task_id': taskId,
            'member_id': memberId,
            'updated_at': now,
            'deleted_at': null,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    });
  }

  Future<void> deleteForTask(String taskId) async {
    final now = _now();
    await _db.update(
      'foc_task_members',
      <String, Object?>{'deleted_at': now, 'updated_at': now},
      where: 'task_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[taskId],
    );
  }
}
