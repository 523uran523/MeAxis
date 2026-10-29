import 'package:sqflite/sqflite.dart';

import 'schema/focus_schema.dart';

/// Kept for backwards compatibility with existing imports.
Future<void> ensureFocusTables(Database db) => createFocusSchema(db);
