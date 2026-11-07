import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart'
    if (dart.library.html) 'package:meaxis/data/path_provider_stub.dart'
        show getApplicationSupportDirectory;
import 'package:sqflite/sqflite.dart';

import 'migrations/legacy_focus_importer.dart';
import 'migrations/migration_v6_to_v7.dart';
import 'migrations/migration_v3_to_v7.dart';
import 'schema/finance_schema.dart';
import 'schema/focus_schema.dart';
import 'schema/shared_schema.dart';

class AppDatabase {
  AppDatabase._(this.database);

  final Database database;

  /// Schema version of the unified database.
  ///
  /// v9 adds ownership/visibility columns, habit quanta, task events and the
  /// lists / spending-request tables. v10 adds the account reconcile date.
  static const int schemaVersion = 11;

  static Future<AppDatabase> open() async {
    String path;
    if (kIsWeb) {
      path = 'finance.db';
    } else {
      final directory = await getApplicationSupportDirectory();
      path = p.join(directory.path, 'finance.db');
      await shadowBackupBeforeUpgrade(path);
    }

    final database = await openDatabase(
      path,
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
      onOpen: (db) async {
        await repairLegacyTableNames(db);
        await createSharedSchema(db);
      },
    );

    if (!kIsWeb) {
      await LegacyFocusImporter.importIfPresent(
        database,
        await getApplicationSupportDirectory()
            .then((dir) => dir.path)
            .catchError((_) => '.'),
      );
    }
    return AppDatabase._(database);
  }

  /// Копирует БД в `<path>.bak` перед апгрейдом версии.
  ///
  /// Миграция — единственная необратимая операция в приложении, поэтому копия
  /// делается до открытия базы. Отсутствие файла (первый запуск) — норма.
  static Future<String?> shadowBackupBeforeUpgrade(String dbPath) async {
    try {
      final file = File(dbPath);
      if (!await file.exists()) return null;
      final version = await _peekUserVersion(dbPath);
      if (version == null || version >= schemaVersion) return null;
      final backup = File('$dbPath.bak');
      await file.copy(backup.path);
      return backup.path;
    } catch (_) {
      // Копия — страховка, а не условие запуска.
      return null;
    }
  }

  static Future<int?> _peekUserVersion(String dbPath) async {
    Database? probe;
    try {
      probe = await databaseFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(readOnly: true),
      );
      final rows = await probe.rawQuery('PRAGMA user_version');
      if (rows.isEmpty) return null;
      return (rows.first.values.first as num?)?.toInt();
    } catch (_) {
      return null;
    } finally {
      await probe?.close();
    }
  }

  static Future<void> _createSchema(Database db, int version) async {
    await createFinanceSchema(db);
    await createFocusSchema(db);
    await createSharedSchema(db);
    await migrateV8ToV9(db);
    await migrateV9ToV10(db);
      await migrateV10ToV11(db);
      await migrateV10ToV11(db);
  }

  static Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 7) {
      // Bring very old Finance databases to the v6 shape first, then move
      // everything into the unified v7 namespace.
      await upgradeLegacyFinanceToV6(db);
      await migrateFinanceV6ToMeAxisV7(db);
      await migrateFocusV3ToMeAxisV7(db);
    }

    // Repair path for development databases that were created at version 7
    // before the namespace split landed.
    await repairLegacyTableNames(db);
    await createSharedSchema(db);

    if (oldVersion < 8) {
      try {
        await db.execute('ALTER TABLE foc_tasks ADD COLUMN member_id TEXT');
      } catch (_) {
        // Column may already exist (idempotent repair).
      }
    }

    if (oldVersion < 9) {
      await migrateV8ToV9(db);
    }

    if (oldVersion < 10) {
      await migrateV9ToV10(db);
      await migrateV10ToV11(db);
      await migrateV10ToV11(db);
    }
  }

  /// Idempotent repair used on every open.
  static Future<void> repairLegacyTableNames(Database db) async {
    await migrateFinanceV6ToMeAxisV7(db);
    await migrateFocusV3ToMeAxisV7(db);
    await createSharedSchema(db);
  }

  static Future<void> createSchemaForTest(
    Database db, [
    int version = schemaVersion,
  ]) async {
    await _createSchema(db, version);
  }

  static Future<void> upgradeSchemaForTest(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await _upgradeSchema(db, oldVersion, newVersion);
  }

  static AppDatabase fromDatabase(Database db) => AppDatabase._(db);

  Future<void> close() => database.close();
}
