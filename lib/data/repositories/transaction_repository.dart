import 'package:sqflite/sqflite.dart';

import '../models/transaction.dart';

class TransactionRepository {
  TransactionRepository(this._db);
  final Database _db;

  Future<List<FinanceTransaction>> getAll() async {
    final rows = await _db.query('transactions', orderBy: 'date DESC');
    return rows.map(FinanceTransaction.fromMap).toList();
  }

  Future<void> save(FinanceTransaction tx) async {
    await _db.insert('transactions', tx.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    await _db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async => _db.delete('transactions');
}
