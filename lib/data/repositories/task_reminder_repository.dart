import 'package:sqflite/sqflite.dart';

import '../models/task_reminder.dart';

class TaskReminderRepository {
  TaskReminderRepository(this._db);
  final Database _db;

  Future<List<TaskReminder>> getAll() async {
    final rows = await _db.query(
      'foc_task_reminders',
      orderBy: 'trigger_at ASC',
    );
    return rows.map(TaskReminder.fromMap).toList();
  }

  Future<List<TaskReminder>> forTask(String taskId) async {
    final rows = await _db.query(
      'foc_task_reminders',
      where: 'task_id = ?',
      whereArgs: [taskId],
      orderBy: 'trigger_at ASC',
    );
    return rows.map(TaskReminder.fromMap).toList();
  }

  Future<void> save(TaskReminder reminder) async {
    await _db.insert(
      'foc_task_reminders',
      reminder.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('foc_task_reminders', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteForTask(String taskId) async {
    await _db.delete(
      'foc_task_reminders',
      where: 'task_id = ?',
      whereArgs: [taskId],
    );
  }

  Future<void> deleteAll() async {
    await _db.delete('foc_task_reminders');
  }
}
