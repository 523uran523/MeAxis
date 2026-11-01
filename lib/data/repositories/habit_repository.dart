import 'package:sqflite/sqflite.dart';

import '../models/habit.dart';

class HabitRepository {
  HabitRepository(this._db);

  final Database _db;

  static int _day(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day).millisecondsSinceEpoch;

  Future<List<Habit>> all({bool includeArchived = false}) async {
    final rows = await _db.query(
      'foc_habits',
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'created_at ASC',
    );
    return rows.map(Habit.fromMap).toList();
  }

  Future<void> upsert(Habit habit) async {
    await _db.insert(
      'foc_habits',
      habit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('foc_habits', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> archive(String id, bool value) async {
    await _db.update(
      'foc_habits',
      {'archived': value ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, Object?>>> allCheckins() async {
    final rows = await _db.query('foc_habit_checkins');
    return rows
        .map(
          (r) => <String, Object?>{'habit_id': r['habit_id'], 'day': r['day']},
        )
        .toList();
  }

  Future<Set<int>> checkinsFor(
    String habitId,
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db.query(
      'foc_habit_checkins',
      columns: ['day'],
      where: 'habit_id = ? AND day >= ? AND day <= ?',
      whereArgs: [habitId, _day(from), _day(to)],
    );
    return rows.map((r) => r['day'] as int).toSet();
  }

  Future<void> toggleCheckin(String habitId, DateTime day) async {
    final target = _day(day);
    final existing = await _db.query(
      'foc_habit_checkins',
      where: 'habit_id = ? AND day = ?',
      whereArgs: [habitId, target],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      await _db.delete(
        'foc_habit_checkins',
        where: 'habit_id = ? AND day = ?',
        whereArgs: [habitId, target],
      );
    } else {
      await _db.insert('foc_habit_checkins', {
        'habit_id': habitId,
        'day': target,
      });
    }
  }
}
