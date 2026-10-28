import 'package:sqflite/sqflite.dart';



class FocusGoalRepository {
  FocusGoalRepository(this._db);

  final Database _db;

  Future<Map<String, int>> getAll() async {
    final rows = await _db.query('goals');
    final map = <String, int>{};
    for (final row in rows) {
      final period = row['period'] as String;
      map[period] = row['target_minutes'] as int? ?? 0;
    }
    return map;
  }

  Future<void> set(String period, int targetMinutes) async {
    await _db.insert(
      'goals',
      {'period': period, 'target_minutes': targetMinutes},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteAll() async {
    await _db.delete('goals');
  }
}
