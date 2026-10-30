import 'package:sqflite/sqflite.dart';

import '../models/member.dart';

class MemberRepository {
  MemberRepository(this._db);
  final Database _db;

  Future<List<Member>> getAll() async {
    final rows = await _db.query(
      'fin_members',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(Member.fromMap).toList();
  }

  Future<void> save(Member member) async {
    await _db.insert(
      'fin_members',
      member.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.update(
      'fin_members',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> restore(String id) async {
    await _db.update(
      'fin_members',
      {'deleted_at': null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Member>> allDeleted() async {
    final rows = await _db.query(
      'fin_members',
      where: 'deleted_at IS NOT NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(Member.fromMap).toList();
  }

  Future<void> deleteAll() async => _db.delete('fin_members');
}
