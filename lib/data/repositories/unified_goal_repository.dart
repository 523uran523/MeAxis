import 'package:sqflite/sqflite.dart';

import '../models/unified_goal.dart';

class UnifiedGoalRepository {
  UnifiedGoalRepository(this._db);

  final Database _db;

  Future<List<UnifiedGoal>> getAll() async {
    final rows = await _db.query(
      'unified_goal',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(UnifiedGoal.fromMap).toList();
  }

  Future<void> save(UnifiedGoal goal) async {
    await _db.insert(
      'unified_goal',
      goal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> softDelete(String id) async {
    await _db.update(
      'unified_goal',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
