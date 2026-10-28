import 'package:sqflite/sqflite.dart';
import '../models/financial_task.dart';
import '../models/transaction.dart';

class FinancialTaskRepository {
  FinancialTaskRepository(this._db);

  final Database _db;

  Future<List<FinancialTask>> getAll() async {
    final rows = await _db.query(
      'financial_task',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(FinancialTask.fromMap).toList();
  }

  Future<void> save(FinancialTask task) async {
    await _db.insert(
      'financial_task',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> softDelete(String id) async {
    await _db.update(
      'financial_task',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<FinancialTask?> findForTask(String taskId) async {
    final rows = await _db.query(
      'financial_task',
      where: 'task_id = ? AND deleted_at IS NULL',
      whereArgs: [taskId],
    );
    return rows.isEmpty ? null : FinancialTask.fromMap(rows.first);
  }
}
