import 'package:sqflite/sqflite.dart';

import '../models/goal.dart';

class GoalRepository {
  GoalRepository(this._db);
  final Database _db;

  Future<List<Goal>> getAll() async {
    final rows = await _db.query(
      'fin_goals',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(Goal.fromMap).toList();
  }

  Future<void> save(Goal goal) async {
    await _db.insert(
      'fin_goals',
      goal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.update(
      'fin_goals',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
