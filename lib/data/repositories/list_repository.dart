import 'package:sqflite/sqflite.dart';

import '../models/task_list.dart';

class ListRepository {
  ListRepository(this._db);

  final Database _db;

  Future<List<TaskList>> allLists({bool includeArchived = false}) async {
    final parts = <String>['deleted_at IS NULL'];
    if (!includeArchived) parts.add('archived = 0');
    final rows = await _db.query(
      'foc_lists',
      where: parts.join(' AND '),
      orderBy: 'created_at DESC',
    );
    return rows.map(TaskList.fromMap).toList();
  }

  Future<List<TaskListItem>> allItems() async {
    final rows = await _db.query(
      'foc_list_items',
      where: 'deleted_at IS NULL',
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(TaskListItem.fromMap).toList();
  }

  Future<void> saveList(TaskList list) async {
    await _db.insert(
      'foc_lists',
      list.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Tombstone вместо удаления: иначе строка вернётся со второго устройства.
  Future<void> deleteList(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.update(
      'foc_lists',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    await _db.update(
      'foc_list_items',
      {'deleted_at': now, 'updated_at': now},
      where: 'list_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> archiveList(String id, bool value) async {
    await _db.update(
      'foc_lists',
      {
        'archived': value ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> saveItem(TaskListItem item) async {
    await _db.insert(
      'foc_list_items',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteItem(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.update(
      'foc_list_items',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}
