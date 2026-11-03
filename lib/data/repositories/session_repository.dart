import 'package:sqflite/sqflite.dart';

import '../models/focus_session.dart';

class SessionRepository {
  SessionRepository(this._db);

  final Database _db;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<List<FocusSession>> getAll() async {
    final rows = await _db.query(
      'foc_sessions',
      where: 'deleted_at IS NULL',
      orderBy: 'started_at DESC',
    );
    return rows.map(FocusSession.fromMap).toList();
  }

  Future<void> save(FocusSession session) async {
    final values = <String, Object?>{
      ...session.toMap(),
      'updated_at': _now(),
    };
    final changed = await _db.update(
      'foc_sessions',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[session.id],
    );
    if (changed == 0) {
      await _db.insert(
        'foc_sessions',
        values,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  /// Keeps a tombstone so the delete reaches the other devices.
  Future<void> delete(String id) async {
    final now = _now();
    await _db.update(
      'foc_sessions',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> deleteAll() async {
    final now = _now();
    await _db.update(
      'foc_sessions',
      {'deleted_at': now, 'updated_at': now},
      where: 'deleted_at IS NULL',
    );
  }
}
