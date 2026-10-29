import 'package:sqflite/sqflite.dart';

import '../schema/focus_schema.dart';

/// Focus schema v3 (and any later legacy Focus schema) -> MeAxis v7.
///
/// Renames Focus tables into the `foc_` namespace, adds sync-ready columns and
/// recreates the full-text index. Safe to run repeatedly.
Future<void> migrateFocusV3ToMeAxisV7(Database db) async {
  await db.transaction((txn) async {
    await migrateFocusLegacyToV7(txn);
  });
}
