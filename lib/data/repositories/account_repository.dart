import 'package:sqflite/sqflite.dart';

import '../models/account.dart';

class AccountRepository {
  AccountRepository(this._db);
  final Database _db;

  Future<List<Account>> getAll() async {
    final rows = await _db.query('accounts', orderBy: 'created_at ASC');
    return rows.map(Account.fromMap).toList();
  }

  Future<void> save(Account account) async {
    await _db.insert('accounts', account.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    await _db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async => _db.delete('accounts');
}
