import 'package:sqflite/sqflite.dart';

class FocusGoalRepository {
  FocusGoalRepository(this._db);

  final Database _db;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<Map<String, int>> getAll() async {
    final rows = await _db.query(
      'foc_focus_goals',
      where: 'deleted_at IS NULL',
    );
    final map = <String, int>{};
    for (final row in rows) {
      final period = row['period'] as String;
      map[period] = row['target_minutes'] as int? ?? 0;
    }
    return map;
  }

  Future<void> set(String period, int targetMinutes) async {
    final now = _now();
    final changed = await _db.update(
      'foc_focus_goals',
      {'target_minutes': targetMinutes, 'updated_at': now, 'deleted_at': null},
      where: 'period = ?',
      whereArgs: <Object?>[period],
    );
    if (changed == 0) {
      await _db.insert('foc_focus_goals', <String, Object?>{
        'period': period,
        'target_minutes': targetMinutes,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  /// Keeps a tombstone so the reset reaches the other devices.
  Future<void> deleteAll() async {
    final now = _now();
    await _db.update(
      'foc_focus_goals',
      {'deleted_at': now, 'updated_at': now},
      where: 'deleted_at IS NULL',
    );
  }
}
