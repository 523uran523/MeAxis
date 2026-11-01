import 'package:sqflite/sqflite.dart';

import '../models/plan_item.dart';

class PlanItemRepository {
  PlanItemRepository(this._db);
  final Database _db;

  Future<List<PlanItem>> getForMonth(String monthKey) async {
    final rows = await _db.query(
      'fin_plan_items',
      where: 'month_key = ? AND deleted_at IS NULL',
      whereArgs: [monthKey],
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(PlanItem.fromMap).toList();
  }

  Future<void> save(PlanItem item) async {
    await _db.insert(
      'fin_plan_items',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('fin_plan_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async => _db.delete('fin_plan_items');
}
