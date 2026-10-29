import 'package:sqflite/sqflite.dart';

import '../schema/finance_schema.dart';
import '../schema/shared_schema.dart';

/// Finance schema v6 -> unified MeAxis schema v7.
///
/// Steps:
/// 1. Rename every legacy Finance table into the `fin_` namespace.
/// 2. Add sync-ready columns (`updated_at`, `deleted_at`, `device_id`) and
///    the v7 `receipt_path` column.
/// 3. Create the shared integration tables.
///
/// The migration is idempotent and runs inside a single transaction.
Future<void> migrateFinanceV6ToMeAxisV7(Database db) async {
  await db.transaction((txn) async {
    await migrateFinanceV6ToV7(txn);
    await createSharedSchema(txn);
  });
}
