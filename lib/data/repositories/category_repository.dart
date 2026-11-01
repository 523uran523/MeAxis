import 'package:sqflite/sqflite.dart';

import '../models/category.dart';

class CategoryRepository {
  CategoryRepository(this._db);
  final Database _db;

  Future<List<Category>> getAll() async {
    final rows = await _db.query('fin_categories', orderBy: 'created_at ASC');
    return rows.map(Category.fromMap).toList();
  }

  Future<void> save(Category category) async {
    await _db.insert(
      'fin_categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('fin_categories', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async => _db.delete('fin_categories');
}
