import 'package:sqflite/sqflite.dart';
import '../models/project.dart';

class ProjectRepository {
  ProjectRepository(this._db);
  final Database _db;

  Future<List<Project>> getAll() async {
    final rows =
        await _db.query('projects', orderBy: 'created_at ASC');
    return rows.map(Project.fromMap).toList();
  }

  Future<Project> upsert(Project project) async {
    await _db.insert('projects', project.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    return project;
  }

  Future<void> archive(String id, bool value) async {
    await _db.update('projects', {'archived': value ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> rename(String id, String name) async {
    await _db.update('projects', {'name': name.trim()},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(String id) async {
    await _db.delete('projects', where: 'id = ?', whereArgs: [id]);
  }
}