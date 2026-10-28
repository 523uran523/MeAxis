import 'package:sqflite/sqflite.dart';

import '../models/category.dart';

class CategoryRepository {
  CategoryRepository(this._db);
  final Database _db;

  Future<List<Category>> getAll() async {
    final rows = await _db.query('categories', orderBy: 'created_at ASC');
    return rows.map(Category.fromMap).toList();
  }

  Future<void> save(Category category) async {
    await _db.insert('categories', category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    await _db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async => _db.delete('categories');
}
