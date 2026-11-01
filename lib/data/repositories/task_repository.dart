import 'package:sqflite/sqflite.dart';

import '../models/task.dart';

class TaskRepository {
  TaskRepository(this._db);
  final Database _db;

  Future<List<Task>> getAll({bool includeDeleted = false}) async {
    final where = includeDeleted ? null : 'deleted_at IS NULL';
    final rows = await _db.query(
      'foc_tasks',
      where: where,
      orderBy: 'updated_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<Task?> byId(String id, {bool includeDeleted = false}) async {
    final where = includeDeleted ? 'id = ?' : 'id = ? AND deleted_at IS NULL';
    final rows = await _db.query(
      'foc_tasks',
      where: where,
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Task.fromMap(rows.first);
  }

  Future<List<Task>> byStatus(
    TaskStatus status, {
    bool includeArchived = false,
  }) async {
    final parts = <String>['status = ?', 'deleted_at IS NULL'];
    final args = <Object>[status.dbValue];
    if (!includeArchived) {
      parts.add('archived = 0');
    }
    final rows = await _db.query(
      'foc_tasks',
      where: parts.join(' AND '),
      whereArgs: args,
      orderBy: 'sort_order ASC, updated_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<List<Task>> trash() async {
    final rows = await _db.query(
      'foc_tasks',
      where: 'deleted_at IS NOT NULL',
      orderBy: 'deleted_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<void> save(Task task) async {
    await _db.insert(
      'foc_tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.delete('foc_tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> archive(String id, bool value) async {
    await _db.update(
      'foc_tasks',
      {
        'archived': value ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> moveToTrash(String id) async {
    await _db.update(
      'foc_tasks',
      {
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> restore(String id) async {
    await _db.update(
      'foc_tasks',
      {'deleted_at': null, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> purgeTrash({
    Duration olderThan = const Duration(days: 30),
  }) async {
    final cutoff = DateTime.now().subtract(olderThan).millisecondsSinceEpoch;
    final ids = await _db.query(
      'foc_tasks',
      columns: ['id'],
      where: 'deleted_at IS NOT NULL AND deleted_at < ?',
      whereArgs: [cutoff],
    );
    final batch = _db.batch();
    for (final row in ids) {
      batch.delete('foc_tasks', where: 'id = ?', whereArgs: [row['id']]);
    }
    await batch.commit(noResult: true);
  }
}
