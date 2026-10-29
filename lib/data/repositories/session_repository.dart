import 'package:sqflite/sqflite.dart';

import '../models/focus_session.dart';

class SessionRepository {
  SessionRepository(this._db);

  final Database _db;

  Future<List<FocusSession>> getAll() async {
    final rows = await _db.query(
      'foc_sessions',
      orderBy: 'started_at DESC',
    );
    return rows.map(FocusSession.fromMap).toList();
  }

  Future<void> save(FocusSession session) async {
    await _db.insert(
      'foc_sessions',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('foc_sessions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    await _db.delete('foc_sessions');
  }
}