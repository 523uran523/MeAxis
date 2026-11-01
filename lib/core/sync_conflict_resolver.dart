/// Last-write-wins conflict resolution helpers for row-level sync.
///
/// Rows are treated as plain maps (DB rows / JSON objects). A row is considered
/// newer by `updated_at`; ties are broken deterministically by `device_id`,
/// then `id`, so two devices converging on the same value is guaranteed.
class SyncConflictResolver {
  const SyncConflictResolver._();

  static const String updatedAtColumn = 'updated_at';
  static const String deletedAtColumn = 'deleted_at';
  static const String deviceIdColumn = 'device_id';
  static const String idColumn = 'id';

  /// Returns true when [remote] should replace [local].
  static bool shouldApplyRemote(
    Map<String, Object?> local,
    Map<String, Object?> remote,
  ) {
    final localUpdated = _epoch(local[updatedAtColumn]);
    final remoteUpdated = _epoch(remote[updatedAtColumn]);
    if (localUpdated == null && remoteUpdated == null) {
      // fall through to deterministic tie-break below
    } else if (remoteUpdated == null) {
      return false;
    } else if (localUpdated == null) {
      return true;
    } else if (remoteUpdated != localUpdated) {
      return remoteUpdated > localUpdated;
    }

    final remoteDevice = (remote[deviceIdColumn] as String?) ?? '';
    final localDevice = (local[deviceIdColumn] as String?) ?? '';
    if (remoteDevice != localDevice) {
      return remoteDevice.compareTo(localDevice) > 0;
    }

    final remoteId = (remote[idColumn] as String?) ?? '';
    final localId = (local[idColumn] as String?) ?? '';
    return remoteId.compareTo(localId) > 0;
  }

  /// Resolves two versions of the same row.
  static Map<String, Object?> resolve(
    Map<String, Object?> local,
    Map<String, Object?> remote,
  ) {
    return shouldApplyRemote(local, remote) ? remote : local;
  }

  /// Three-way field-level merge.
  ///
  /// [base] is the last row state shared by both sides. Fields changed only
  /// on one side are applied. Fields changed on both sides fall back to
  /// last-write-wins for the whole row.
  static Map<String, Object?> merge3Way({
    Map<String, Object?>? base,
    required Map<String, Object?> local,
    required Map<String, Object?> remote,
  }) {
    if (base == null) {
      return shouldApplyRemote(local, remote) ? remote : local;
    }

    final result = Map<String, Object?>.from(local);
    final keys = <String>{...base.keys, ...local.keys, ...remote.keys};
    for (final key in keys) {
      final baseValue = base[key];
      final localValue = local[key];
      final remoteValue = remote[key];
      final localChanged = !_same(localValue, baseValue);
      final remoteChanged = !_same(remoteValue, baseValue);
      if (localChanged && !remoteChanged) {
        result[key] = localValue;
      } else if (!localChanged && remoteChanged) {
        result[key] = remoteValue;
      } else if (localChanged && remoteChanged) {
        result[key] =
            shouldApplyRemote(
              <String, Object?>{...local, key: localValue},
              <String, Object?>{...remote, key: remoteValue},
            )
            ? remoteValue
            : localValue;
      } else {
        result[key] = baseValue;
      }
    }
    return result;
  }

  static bool _same(Object? a, Object? b) {
    if (a == b) return true;
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_same(a[i], b[i])) return false;
      }
      return true;
    }
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final key in a.keys) {
        if (!b.containsKey(key) || !_same(a[key], b[key])) return false;
      }
      return true;
    }
    return false;
  }

  /// Applies a remote version to a collection of rows keyed by id.
  /// Returns the merged collection.
  static List<Map<String, Object?>> mergeRows(
    List<Map<String, Object?>> local,
    List<Map<String, Object?>> remote,
  ) {
    final byId = <String, Map<String, Object?>>{};
    for (final row in local) {
      final id = row[idColumn]?.toString();
      if (id != null) byId[id] = row;
    }
    for (final row in remote) {
      final id = row[idColumn]?.toString();
      if (id == null) continue;
      final existing = byId[id];
      byId[id] = existing == null ? row : resolve(existing, row);
    }
    return byId.values.toList(growable: false);
  }

  /// Whether the resulting row should be treated as deleted.
  static bool isDeleted(Map<String, Object?> row) {
    final v = _epoch(row[deletedAtColumn]);
    return v != null && v > 0;
  }

  static int? _epoch(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
