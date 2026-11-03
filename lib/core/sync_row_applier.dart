import 'package:sqflite/sqflite.dart';

import 'sync_conflict_resolver.dart';

/// Applies server rows straight at the storage level.
///
/// Rows are merged as raw maps (not models) so sync-only columns such as
/// `deleted_at`, `device_id` and `updated_at` survive the round trip. Models
/// silently drop those, which would resurrect deleted rows on the next push.
class SyncRowApplier {
  const SyncRowApplier({
    required this.tables,
    required this.softDeleteTables,
    required this.compositeKeys,
  });

  /// Logical table name -> physical SQLite table.
  final Map<String, String> tables;

  /// Tables that keep tombstones instead of deleting rows outright.
  final Set<String> softDeleteTables;

  /// Tables addressed by a composite key instead of a single `id`.
  final Map<String, List<String>> compositeKeys;

  static const String _idSeparator = ':';

  /// Groups raw transport rows by their logical table name.
  static Map<String, List<Map<String, Object?>>> group(
    List<Map<String, Object?>> rows,
  ) {
    final groups = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      final key =
          (row['table'] ??
                  row['entity_type'] ??
                  row['entityType'] ??
                  row['entity'])
              ?.toString();
      if (key == null || key.isEmpty) continue;
      groups.putIfAbsent(key, () => <Map<String, Object?>>[]).add(row);
    }
    return groups;
  }

  /// Builds the sync `id` of a row: the real `id` column, or a synthetic one
  /// joined from the composite key columns.
  static String? rowId(
    String physicalTable,
    Map<String, Object?> row, {
    Map<String, List<String>> compositeKeys = const <String, List<String>>{},
  }) {
    final explicit = row['id']?.toString();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final keys = compositeKeys[physicalTable];
    if (keys == null) return null;
    final parts = <String>[];
    for (final key in keys) {
      final value = row[key];
      if (value == null) return null;
      parts.add(value.toString());
    }
    return parts.join(_idSeparator);
  }

  List<String> _keyColumns(String physicalTable) =>
      compositeKeys[physicalTable] ?? const <String>['id'];

  Map<String, Object?> _keyArgs(
    String physicalTable,
    String id,
    Map<String, Object?> row,
  ) {
    final keys = _keyColumns(physicalTable);
    final args = <String, Object?>{};
    if (keys.length == 1 && keys.first == 'id') {
      args['id'] = row['id']?.toString() ?? id;
      return args;
    }
    final parts = id.split(_idSeparator);
    for (var i = 0; i < keys.length; i++) {
      final column = keys[i];
      final value = row[column] ?? (i < parts.length ? parts[i] : null);
      args[column] = value;
    }
    return args;
  }

  String _whereClause(Map<String, Object?> keyArgs) =>
      keyArgs.keys.map((column) => '$column = ?').join(' AND ');

  /// Applies [groups] (logical table -> rows) to the database.
  Future<void> applyGroups(
    DatabaseExecutor db,
    Map<String, List<Map<String, Object?>>> groups,
    Map<String, Map<String, Map<String, Object?>>> baseGroups,
  ) async {
    for (final entry in groups.entries) {
      final physical = tables[entry.key];
      if (physical == null) continue;
      await applyRows(
        db,
        physical,
        entry.value,
        baseGroups[entry.key] ?? const <String, Map<String, Object?>>{},
      );
    }
  }

  Future<void> applyRows(
    DatabaseExecutor db,
    String physical,
    List<Map<String, Object?>> rows,
    Map<String, Map<String, Object?>> baseById,
  ) async {
    final softDelete = softDeleteTables.contains(physical);
    for (final raw in rows) {
      final id = rowId(physical, raw, compositeKeys: compositeKeys);
      if (id == null || id.isEmpty) continue;
      final keyArgs = _keyArgs(physical, id, raw);
      if (keyArgs.values.any((value) => value == null)) continue;
      final where = _whereClause(keyArgs);
      final existing = await db.query(
        physical,
        where: where,
        whereArgs: keyArgs.values.toList(growable: false),
        limit: 1,
      );
      final local = existing.isEmpty
          ? <String, Object?>{}
          : Map<String, Object?>.from(existing.first);
      final merged = SyncConflictResolver.merge3Way(
        base: baseById[id],
        local: local,
        remote: raw,
      );
      if (SyncConflictResolver.isDeleted(merged) && !softDelete) {
        await db.delete(
          physical,
          where: where,
          whereArgs: keyArgs.values.toList(growable: false),
        );
        continue;
      }
      final values = <String, Object?>{...merged};
      values.remove('table');
      values.remove('deleted');
      values.addAll(keyArgs);
      await db.insert(
        physical,
        values,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }
}
