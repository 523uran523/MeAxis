import 'package:sqflite/sqflite.dart';

import '../models/transaction.dart';

class TransactionRepository {
  TransactionRepository(this._db);
  final Database _db;

  Future<List<FinanceTransaction>> getAll() async {
    final rows = await _db.query('fin_transactions', orderBy: 'date DESC');
    return rows.map(FinanceTransaction.fromMap).toList();
  }

  Future<void> save(FinanceTransaction tx) async {
    await _db.insert(
      'fin_transactions',
      tx.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> bulkInsert(List<FinanceTransaction> txs, {String? batchId}) async {
    if (txs.isEmpty) return;
    final batch = _db.batch();
    for (final tx in txs) {
      batch.insert(
        'fin_transactions',
        tx.copyWith(importBatchId: tx.importBatchId ?? batchId).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<FinanceTransaction>> getLastImportBatch(String batchId) async {
    final rows = await _db.query(
      'fin_transactions',
      where: 'import_batch_id = ?',
      whereArgs: [batchId],
    );
    return rows.map(FinanceTransaction.fromMap).toList();
  }

  Future<void> deleteBatch(String batchId) async {
    await _db.delete(
      'fin_transactions',
      where: 'import_batch_id = ?',
      whereArgs: [batchId],
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('fin_transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async => _db.delete('fin_transactions');
}
