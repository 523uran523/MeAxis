import 'package:sqflite/sqflite.dart';

import '../models/tag.dart';

class TagRepository {
  TagRepository(this._db);
  final Database _db;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<List<Tag>> getAll() async {
    final rows = await _db.query(
      'foc_tags',
      where: 'deleted_at IS NULL',
      orderBy: 'name ASC',
    );
    return rows.map(Tag.fromMap).toList();
  }

  Future<Tag> create(Tag tag) async {
    final existing = await _db.query(
      'foc_tags',
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: <Object?>[tag.name],
    );
    if (existing.isNotEmpty) return Tag.fromMap(existing.first);
    await _db.insert('foc_tags', <String, Object?>{
      ...tag.toMap(),
      'created_at': _now(),
      'updated_at': _now(),
      'deleted_at': null,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    final inserted = await _db.query(
      'foc_tags',
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: <Object?>[tag.name],
    );
    if (inserted.isNotEmpty) return Tag.fromMap(inserted.first);
    return tag;
  }

  Future<void> rename(String id, String name) async {
    await _db.update(
      'foc_tags',
      {'name': name.trim(), 'updated_at': _now()},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> recolor(String id, String colorHex) async {
    await _db.update(
      'foc_tags',
      {'color': colorHex.trim(), 'updated_at': _now()},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  /// Keeps tombstones so the delete reaches the other devices.
  Future<void> delete(String id) async {
    final now = _now();
    await _db.transaction((txn) async {
      await txn.update(
        'foc_task_tags',
        {'deleted_at': now, 'updated_at': now},
        where: 'tag_id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[id],
      );
      await txn.update(
        'foc_tags',
        {'deleted_at': now, 'updated_at': now},
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    });
  }

  Future<List<String>> tagIdsForTask(String taskId) async {
    final rows = await _db.query(
      'foc_task_tags',
      columns: ['tag_id'],
      where: 'task_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[taskId],
    );
    return rows.map((r) => r['tag_id'] as String).toList();
  }

  Future<Map<String, List<String>>> tagIdsByTask() async {
    final rows = await _db.query(
      'foc_task_tags',
      columns: ['task_id', 'tag_id'],
      where: 'deleted_at IS NULL',
    );
    final result = <String, List<String>>{};
    for (final row in rows) {
      final taskId = row['task_id'] as String;
      result.putIfAbsent(taskId, () => <String>[]).add(row['tag_id'] as String);
    }
    return result;
  }

  Future<void> setTagsForTask(String taskId, List<String> tagIds) async {
    final now = _now();
    await _db.transaction((txn) async {
      await txn.update(
        'foc_task_tags',
        {'deleted_at': now, 'updated_at': now},
        where: 'task_id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[taskId],
      );
      for (final tagId in tagIds) {
        // A soft-deleted link must be revived rather than ignored, otherwise
        // re-adding a tag on one device would never reach the others.
        final updated = await txn.update(
          'foc_task_tags',
          {'deleted_at': null, 'updated_at': now},
          where: 'task_id = ? AND tag_id = ?',
          whereArgs: <Object?>[taskId, tagId],
        );
        if (updated == 0) {
          await txn.insert('foc_task_tags', <String, Object?>{
            'task_id': taskId,
            'tag_id': tagId,
            'updated_at': now,
            'deleted_at': null,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    });
  }
}
