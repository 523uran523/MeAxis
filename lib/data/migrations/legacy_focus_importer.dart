import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../schema/focus_schema.dart';

/// One-time import of a standalone Focus database into the unified MeAxis DB.
///
/// The old app stored its data in `focus.db` next to the Finance database.
/// On first launch MeAxis copies every known Focus table into `foc_*` and
/// records a marker so the import never runs twice.
class LegacyFocusImporter {
  static const String markerKey = 'focus_import_done';
  static const String legacyFileName = 'focus.db';

  static Future<Map<String, int>?> importIfPresent(
    Database target,
    String directoryPath,
  ) async {
    final sourcePath = p.join(directoryPath, legacyFileName);
    return importFromFile(target, sourcePath);
  }

  static Future<Map<String, int>?> importFromFile(
    Database target,
    String sourcePath,
  ) async {
    try {
      final marker = await target.query(
        'sync_state',
        columns: ['key'],
        where: 'key = ?',
        whereArgs: <Object?>[markerKey],
        limit: 1,
      );
      if (marker.isNotEmpty) return null;
    } catch (_) {
      // sync_state is guaranteed by the unified schema; if it is missing we
      // simply skip the import instead of blocking app start.
      return null;
    }

    if (!await File(sourcePath).exists()) return null;

    Database? source;
    try {
      source = await databaseFactory.openDatabase(
        sourcePath,
        options: OpenDatabaseOptions(
          readOnly: true,
          singleInstance: false,
        ),
      );

      final counts = await importLegacyFocusDatabase(target, source);
      await target.insert(
        'sync_state',
        <String, Object?>{
          'key': markerKey,
          'value': jsonEncode(counts),
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return counts;
    } catch (_) {
      // A corrupt or partially written legacy DB must not prevent MeAxis from
      // starting. The import can be retried on the next launch.
      return null;
    } finally {
      await source?.close();
    }
  }
}
