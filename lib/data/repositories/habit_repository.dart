import 'package:sqflite/sqflite.dart';

import '../models/habit.dart';

class HabitRepository {
  HabitRepository(this._db);

  final Database _db;

  static int _day(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day).millisecondsSinceEpoch;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<List<Habit>> all({bool includeArchived = false}) async {
    final parts = <String>['deleted_at IS NULL'];
    if (!includeArchived) parts.add('archived = 0');
    final rows = await _db.query(
      'foc_habits',
      where: parts.join(' AND '),
      orderBy: 'created_at ASC',
    );
    return rows.map(Habit.fromMap).toList();
  }

  Future<void> upsert(Habit habit) async {
    final values = <String, Object?>{...habit.toMap(), 'updated_at': _now()};
    final changed = await _db.update(
      'foc_habits',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[habit.id],
    );
    if (changed == 0) {
      await _db.insert(
        'foc_habits',
        values,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  /// Keeps a tombstone so the delete reaches the other devices.
  Future<void> delete(String id) async {
    final now = _now();
    await _db.update(
      'foc_habits',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> archive(String id, bool value) async {
    await _db.update(
      'foc_habits',
      {'archived': value ? 1 : 0, 'updated_at': _now()},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<List<Map<String, Object?>>> allCheckins() async {
    final rows = await _db.query(
      'foc_habit_checkins',
      where: 'deleted_at IS NULL',
    );
    return rows
        .map(
          (r) => <String, Object?>{
            'habit_id': r['habit_id'],
            'day': r['day'],
            'value': (r['value'] as num?)?.toInt() ?? 0,
          },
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
      where:
          'habit_id = ? AND day >= ? AND day <= ? AND deleted_at IS NULL',
      whereArgs: <Object?>[habitId, _day(from), _day(to)],
    );
    return rows.map((r) => r['day'] as int).toSet();
  }

  /// Значения по дням для квантованной привычки («3 раза», «30 минут»).
  Future<Map<int, int>> valuesFor(
    String habitId,
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db.query(
      'foc_habit_checkins',
      columns: ['day', 'value'],
      where:
          'habit_id = ? AND day >= ? AND day <= ? AND deleted_at IS NULL',
      whereArgs: <Object?>[habitId, _day(from), _day(to)],
    );
    return <int, int>{
      for (final row in rows)
        row['day'] as int: (row['value'] as num?)?.toInt() ?? 0,
    };
  }

  /// Записывает прогресс дня. `value <= 0` снимает отметку (tombstone).
  Future<void> setCheckinValue(
    String habitId,
    DateTime day,
    int value,
  ) async {
    final target = _day(day);
    final now = _now();
    if (value <= 0) {
      await _db.update(
        'foc_habit_checkins',
        <String, Object?>{'value': 0, 'deleted_at': now, 'updated_at': now},
        where: 'habit_id = ? AND day = ?',
        whereArgs: <Object?>[habitId, target],
      );
      return;
    }
    final updated = await _db.update(
      'foc_habit_checkins',
      <String, Object?>{'value': value, 'deleted_at': null, 'updated_at': now},
      where: 'habit_id = ? AND day = ?',
      whereArgs: <Object?>[habitId, target],
    );
    if (updated == 0) {
      await _db.insert('foc_habit_checkins', <String, Object?>{
        'habit_id': habitId,
        'day': target,
        'value': value,
        'updated_at': now,
        'deleted_at': null,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> toggleCheckin(String habitId, DateTime day) async {
    final target = _day(day);
    final now = _now();
    final existing = await _db.query(
      'foc_habit_checkins',
      where: 'habit_id = ? AND day = ?',
      whereArgs: <Object?>[habitId, target],
      limit: 1,
    );
    final isLive =
        existing.isNotEmpty && existing.first['deleted_at'] == null;
    if (isLive) {
      await _db.update(
        'foc_habit_checkins',
        {'deleted_at': now, 'updated_at': now},
        where: 'habit_id = ? AND day = ?',
        whereArgs: <Object?>[habitId, target],
      );
    } else {
      // The row may exist as a tombstone; revive it instead of failing on the
      // composite primary key.
      await _db.insert('foc_habit_checkins', <String, Object?>{
        'habit_id': habitId,
        'day': target,
        'value': 0,
        'updated_at': now,
        'deleted_at': null,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  /// Soft-deletes every check-in of a habit.
  Future<void> deleteCheckinsFor(String habitId) async {
    final now = _now();
    await _db.update(
      'foc_habit_checkins',
      {'deleted_at': now, 'updated_at': now},
      where: 'habit_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[habitId],
    );
  }
}
