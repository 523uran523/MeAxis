import 'package:sqflite/sqflite.dart';

import '../models/tag.dart';

class TagRepository {
  TagRepository(this._db);
  final Database _db;

  Future<List<Tag>> getAll() async {
    final rows = await _db.query('foc_tags', orderBy: 'name ASC');
    return rows.map(Tag.fromMap).toList();
  }

  Future<Tag> create(Tag tag) async {
    await _db.insert(
      'foc_tags',
      tag.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    final existing = await _db.query(
      'foc_tags',
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [tag.name],
    );
    if (existing.isNotEmpty) return Tag.fromMap(existing.first);
    return tag;
  }

  Future<void> rename(String id, String name) async {
    await _db.update(
      'foc_tags',
      {'name': name.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> recolor(String id, String colorHex) async {
    await _db.update(
      'foc_tags',
      {'color': colorHex.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(String id) async {
    await _db.transaction((txn) async {
      await txn.delete('foc_task_tags', where: 'tag_id = ?', whereArgs: [id]);
      await txn.delete('foc_tags', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<String>> tagIdsForTask(String taskId) async {
    final rows = await _db.query(
      'foc_task_tags',
      columns: ['tag_id'],
      where: 'task_id = ?',
      whereArgs: [taskId],
    );
    return rows.map((r) => r['tag_id'] as String).toList();
  }

  Future<Map<String, List<String>>> tagIdsByTask() async {
    final rows = await _db.query(
      'foc_task_tags',
      columns: ['task_id', 'tag_id'],
    );
    final result = <String, List<String>>{};
    for (final row in rows) {
      final taskId = row['task_id'] as String;
      result.putIfAbsent(taskId, () => <String>[]).add(row['tag_id'] as String);
    }
    return result;
  }

  Future<void> setTagsForTask(String taskId, List<String> tagIds) async {
    await _db.transaction((txn) async {
      await txn.delete(
        'foc_task_tags',
        where: 'task_id = ?',
        whereArgs: [taskId],
      );
      for (final tagId in tagIds) {
        await txn.insert('foc_task_tags', {
          'task_id': taskId,
          'tag_id': tagId,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }
}
