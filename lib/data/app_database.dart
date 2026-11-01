import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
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

  static Future<AppDatabase> open() async {
    final directory = await getApplicationSupportDirectory();
    final path = p.join(directory.path, 'finance.db');

    final database = await openDatabase(
      path,
      version: 8,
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

    await LegacyFocusImporter.importIfPresent(database, directory.path);
    return AppDatabase._(database);
  }

  static Future<void> _createSchema(Database db, int version) async {
    await createFinanceSchema(db);
    await createFocusSchema(db);
    await createSharedSchema(db);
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
  }

  /// Idempotent repair used on every open.
  static Future<void> repairLegacyTableNames(Database db) async {
    await migrateFinanceV6ToMeAxisV7(db);
    await migrateFocusV3ToMeAxisV7(db);
    await createSharedSchema(db);
  }

  static Future<void> createSchemaForTest(
    Database db, [
    int version = 8,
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
