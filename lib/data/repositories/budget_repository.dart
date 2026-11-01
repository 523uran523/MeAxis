import 'package:sqflite/sqflite.dart';

import '../models/budget.dart';

class BudgetRepository {
  BudgetRepository(this._db);
  final Database _db;

  Future<List<Budget>> getAll() async {
    final rows = await _db.query('fin_budgets', orderBy: 'created_at ASC');
    return rows.map(Budget.fromMap).toList();
  }

  Future<void> save(Budget budget) async {
    await _db.insert(
      'fin_budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('fin_budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async => _db.delete('fin_budgets');
}
