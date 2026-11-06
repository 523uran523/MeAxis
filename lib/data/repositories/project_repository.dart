import 'package:sqflite/sqflite.dart';

import '../models/project.dart';

class ProjectRepository {
  ProjectRepository(this._db);
  final Database _db;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<List<Project>> getAll() async {
    final rows = await _db.query(
      'foc_projects',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(Project.fromMap).toList();
  }

  Future<Project> upsert(Project project) async {
    final values = <String, Object?>{...project.toMap(), 'updated_at': _now()};
    final changed = await _db.update(
      'foc_projects',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[project.id],
    );
    if (changed == 0) {
      await _db.insert(
        'foc_projects',
        values,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    return project;
  }

  Future<void> archive(String id, bool value) async {
    await _db.update(
      'foc_projects',
      {'archived': value ? 1 : 0, 'updated_at': _now()},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> rename(String id, String name) async {
    await _db.update(
      'foc_projects',
      {'name': name.trim(), 'updated_at': _now()},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> update(
    String id, {
    required String name,
    String? colorHex,
  }) async {
    final values = <String, Object?>{'name': name.trim(), 'updated_at': _now()};
    if (colorHex != null && colorHex.trim().isNotEmpty) {
      values['color'] = colorHex.trim();
    }
    await _db.update(
      'foc_projects',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  /// Keeps a tombstone so the delete reaches the other devices.
  Future<void> delete(String id) async {
    final now = _now();
    await _db.update(
      'foc_projects',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}
