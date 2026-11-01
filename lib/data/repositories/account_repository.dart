import 'package:sqflite/sqflite.dart';

import '../models/account.dart';

class AccountRepository {
  AccountRepository(this._db);
  final Database _db;

  Future<List<Account>> getAll() async {
    final rows = await _db.query('fin_accounts', orderBy: 'created_at ASC');
    return rows.map(Account.fromMap).toList();
  }

  Future<void> save(Account account) async {
    await _db.insert(
      'fin_accounts',
      account.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('fin_accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async => _db.delete('fin_accounts');
}
