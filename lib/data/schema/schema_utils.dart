import 'package:sqflite/sqflite.dart';

/// Small, dependency-free helpers used by the unified schema migrations.
///
/// All helpers are idempotent so they can safely run on every database open.
Future<bool> tableExists(DatabaseExecutor db, String table) async {
  final rows = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type IN ('table', 'view') AND name = ?",
    <Object?>[table],
  );
  return rows.isNotEmpty;
}

Future<Set<String>> tableColumns(DatabaseExecutor db, String table) async {
  if (!await tableExists(db, table)) return <String>{};
  final rows = await db.rawQuery('PRAGMA table_info($table)');
  return rows.map((row) => row['name'] as String).toSet();
}

Future<void> addColumnIfMissing(
  DatabaseExecutor db,
  String table,
  String column,
  String definition,
) async {
  final columns = await tableColumns(db, table);
  if (columns.isEmpty) return;
  if (!columns.contains(column)) {
    await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
  }
}

/// Renames [from] to [to] when the source exists and the target does not.
///
/// Returns `true` when a rename happened.
Future<bool> renameTableIfNeeded(
  DatabaseExecutor db,
  String from,
  String to,
) async {
  if (from == to) return false;
  if (!await tableExists(db, from)) return false;
  if (await tableExists(db, to)) return false;
  await db.execute('ALTER TABLE $from RENAME TO $to');
  return true;
}

/// Copies the intersection of columns between two tables.
///
/// Used by the legacy Focus import: old databases can miss newer columns, so
/// only columns present on both sides are transferred.
Future<int> copyTableRows(
  DatabaseExecutor source,
  DatabaseExecutor target,
  String sourceTable,
  String targetTable, {
  ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace,
}) async {
  if (!await tableExists(source, sourceTable)) return 0;
  if (!await tableExists(target, targetTable)) return 0;

  final sourceColumns = await tableColumns(source, sourceTable);
  final targetColumns = await tableColumns(target, targetTable);
  final common = sourceColumns.intersection(targetColumns).toList()..sort();
  if (common.isEmpty) return 0;

  final rows = await source.query(sourceTable, columns: common);
  if (rows.isEmpty) return 0;

  final batch = target.batch();
  for (final row in rows) {
    batch.insert(targetTable, row, conflictAlgorithm: conflictAlgorithm);
  }
  await batch.commit(noResult: true);
  return rows.length;
}
