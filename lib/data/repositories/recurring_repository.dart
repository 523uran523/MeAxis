import 'package:sqflite/sqflite.dart';

import '../models/recurring_payment.dart';

class RecurringRepository {
  RecurringRepository(this._db);
  final Database _db;

  Future<List<RecurringPayment>> getAll() async {
    final rows = await _db.query(
      'fin_recurring_payments',
      orderBy: 'next_due_date ASC',
    );
    return rows.map(RecurringPayment.fromMap).toList();
  }

  Future<void> save(RecurringPayment payment) async {
    await _db.insert(
      'fin_recurring_payments',
      payment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete(
      'fin_recurring_payments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAll() async => _db.delete('fin_recurring_payments');
}
