import 'package:sqflite/sqflite.dart';

import '../models/subtask.dart';

class SubtaskRepository {
  SubtaskRepository(this._db);
  final Database _db;

  Future<List<Subtask>> forTask(String taskId) async {
    final rows = await _db.query(
      'foc_subtasks',
      where: 'task_id = ?',
      whereArgs: [taskId],
      orderBy: 'sort_order ASC',
    );
    return rows.map(Subtask.fromMap).toList();
  }

  Future<List<Subtask>> getAll() async {
    final rows = await _db.query(
      'foc_subtasks',
      orderBy: 'task_id, sort_order ASC',
    );
    return rows.map(Subtask.fromMap).toList();
  }

  Future<void> save(Subtask subtask) async {
    await _db.insert(
      'foc_subtasks',
      subtask.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('foc_subtasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteForTask(String taskId) async {
    await _db.delete('foc_subtasks', where: 'task_id = ?', whereArgs: [taskId]);
  }
}
