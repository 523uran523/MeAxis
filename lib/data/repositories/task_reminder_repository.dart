import 'package:sqflite/sqflite.dart';

import '../models/task_reminder.dart';

class TaskReminderRepository {
  TaskReminderRepository(this._db);

  final Database _db;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<List<TaskReminder>> getAll() async {
    final rows = await _db.query(
      'foc_task_reminders',
      where: 'deleted_at IS NULL',
      orderBy: 'trigger_at ASC',
    );
    return rows.map(TaskReminder.fromMap).toList();
  }

  Future<List<TaskReminder>> forTask(String taskId) async {
    final rows = await _db.query(
      'foc_task_reminders',
      where: 'task_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[taskId],
      orderBy: 'trigger_at ASC',
    );
    return rows.map(TaskReminder.fromMap).toList();
  }

  Future<void> save(TaskReminder reminder) async {
    final values = <String, Object?>{
      ...reminder.toMap(),
      'updated_at': _now(),
    };
    final changed = await _db.update(
      'foc_task_reminders',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[reminder.id],
    );
    if (changed == 0) {
      await _db.insert(
        'foc_task_reminders',
        values,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  /// Keeps a tombstone so the delete reaches the other devices.
  Future<void> delete(String id) async {
    final now = _now();
    await _db.update(
      'foc_task_reminders',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> deleteForTask(String taskId) async {
    final now = _now();
    await _db.update(
      'foc_task_reminders',
      {'deleted_at': now, 'updated_at': now},
      where: 'task_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[taskId],
    );
  }

  Future<void> deleteAll() async {
    final now = _now();
    await _db.update(
      'foc_task_reminders',
      {'deleted_at': now, 'updated_at': now},
      where: 'deleted_at IS NULL',
    );
  }
}
