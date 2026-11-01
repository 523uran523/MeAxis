import 'package:sqflite/sqflite.dart';

import '../models/debt.dart';

class DebtRepository {
  DebtRepository(this._db);
  final Database _db;

  Future<List<Debt>> getAll() async {
    final rows = await _db.query('fin_debts', orderBy: 'created_at ASC');
    return rows.map(Debt.fromMap).toList();
  }

  Future<void> save(Debt debt) async {
    await _db.insert(
      'fin_debts',
      debt.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('fin_debts', where: 'id = ?', whereArgs: [id]);
  }
}
