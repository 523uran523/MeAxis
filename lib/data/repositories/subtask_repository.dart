import 'package:sqflite/sqflite.dart';

import '../models/subtask.dart';

class SubtaskRepository {
  SubtaskRepository(this._db);
  final Database _db;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<List<Subtask>> forTask(String taskId) async {
    final rows = await _db.query(
      'foc_subtasks',
      where: 'task_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[taskId],
      orderBy: 'sort_order ASC',
    );
    return rows.map(Subtask.fromMap).toList();
  }

  Future<List<Subtask>> getAll() async {
    final rows = await _db.query(
      'foc_subtasks',
      where: 'deleted_at IS NULL',
      orderBy: 'task_id, sort_order ASC',
    );
    return rows.map(Subtask.fromMap).toList();
  }

  Future<void> save(Subtask subtask) async {
    final values = <String, Object?>{
      ...subtask.toMap(),
      'updated_at': _now(),
    };
    final changed = await _db.update(
      'foc_subtasks',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[subtask.id],
    );
    if (changed == 0) {
      await _db.insert(
        'foc_subtasks',
        values,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  /// Keeps a tombstone so the delete reaches the other devices.
  Future<void> delete(String id) async {
    final now = _now();
    await _db.update(
      'foc_subtasks',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> deleteForTask(String taskId) async {
    final now = _now();
    await _db.update(
      'foc_subtasks',
      {'deleted_at': now, 'updated_at': now},
      where: 'task_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[taskId],
    );
  }
}
