import 'package:sqflite/sqflite.dart';

import '../models/spending_request.dart';

class SpendingRequestRepository {
  SpendingRequestRepository(this._db);

  final Database _db;

  Future<List<SpendingRequest>> getAll() async {
    final rows = await _db.query(
      'fin_spending_requests',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at DESC',
    );
    return rows.map(SpendingRequest.fromMap).toList();
  }

  Future<void> save(SpendingRequest request) async {
    await _db.insert(
      'fin_spending_requests',
      request.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.update(
      'fin_spending_requests',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}
