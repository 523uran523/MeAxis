import 'package:sqflite/sqflite.dart';

import '../models/loan.dart';
import '../models/loan_payment.dart';

class LoanRepository {
  LoanRepository(this._db);
  final Database _db;

  Future<List<Loan>> getAll() async {
    final rows = await _db.query(
      'fin_loans',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(Loan.fromMap).toList();
  }

  Future<Loan?> getById(String id) async {
    final rows = await _db.query(
      'fin_loans',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Loan.fromMap(rows.first);
  }

  Future<void> save(Loan loan) async {
    await _db.insert(
      'fin_loans',
      loan.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.update(
      'fin_loans',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<LoanPayment>> payments(String loanId) async {
    final rows = await _db.query(
      'fin_loan_payments',
      where: 'loan_id = ?',
      whereArgs: [loanId],
      orderBy: 'payment_date ASC',
    );
    return rows.map(LoanPayment.fromMap).toList();
  }

  Future<void> savePayment(LoanPayment p) async {
    await _db.insert(
      'fin_loan_payments',
      p.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<LoanPayment?> paymentById(String id) async {
    final rows = await _db.query(
      'fin_loan_payments',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return LoanPayment.fromMap(rows.first);
  }

  Future<void> deletePayment(String id) async {
    await _db.delete(
      'fin_loan_payments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
