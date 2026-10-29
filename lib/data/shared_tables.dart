import 'package:sqflite/sqflite.dart';

import 'schema/shared_schema.dart';

/// Kept for backwards compatibility with existing imports.
Future<void> ensureSharedTables(Database db) => createSharedSchema(db);
