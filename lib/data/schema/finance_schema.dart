import 'package:sqflite/sqflite.dart';

import 'schema_utils.dart';

/// Legacy Finance table name -> MeAxis v7 namespace.
const Map<String, String> financeTableRenames = <String, String>{
  'accounts': 'fin_accounts',
  'categories': 'fin_categories',
  'transactions': 'fin_transactions',
  'budgets': 'fin_budgets',
  'recurring_payments': 'fin_recurring_payments',
  'plan_items': 'fin_plan_items',
  'members': 'fin_members',
  'loans': 'fin_loans',
  'loan_payments': 'fin_loan_payments',
  'debts': 'fin_debts',
  'goals': 'fin_goals',
};

Future<void> createFinanceSchema(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_accounts (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      type TEXT NOT NULL DEFAULT 'cash',
      currency TEXT NOT NULL DEFAULT 'RUB',
      balance_minor INTEGER NOT NULL DEFAULT 0,
      color INTEGER NOT NULL DEFAULT 4278255359,
      icon INTEGER NOT NULL DEFAULT 0,
      is_archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_categories (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      type TEXT NOT NULL DEFAULT 'expense',
      color INTEGER NOT NULL DEFAULT 4294901760,
      icon INTEGER NOT NULL DEFAULT 0,
      is_default INTEGER NOT NULL DEFAULT 0,
      is_archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_transactions (
      id TEXT PRIMARY KEY,
      type TEXT NOT NULL,
      amount_minor INTEGER NOT NULL,
      account_id TEXT NOT NULL REFERENCES fin_accounts(id),
      to_account_id TEXT REFERENCES fin_accounts(id),
      category_id TEXT REFERENCES fin_categories(id),
      member_id TEXT,
      date INTEGER NOT NULL,
      note TEXT,
      tags TEXT,
      receipt_path TEXT,
      import_batch_id TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_transactions_account '
    'ON fin_transactions(account_id)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_transactions_date '
    'ON fin_transactions(date)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_transactions_category '
    'ON fin_transactions(category_id)',
  );

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_budgets (
      id TEXT PRIMARY KEY,
      category_id TEXT REFERENCES fin_categories(id),
      period TEXT NOT NULL DEFAULT 'month',
      period_key TEXT NOT NULL,
      limit_minor INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_recurring_payments (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      amount_minor INTEGER NOT NULL,
      account_id TEXT NOT NULL REFERENCES fin_accounts(id),
      category_id TEXT REFERENCES fin_categories(id),
      type TEXT NOT NULL DEFAULT 'expense',
      frequency TEXT NOT NULL DEFAULT 'monthly',
      next_due_date INTEGER NOT NULL,
      auto_post INTEGER NOT NULL DEFAULT 0,
      remind INTEGER NOT NULL DEFAULT 1,
      is_active INTEGER NOT NULL DEFAULT 1,
      note TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_members (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'adult',
      color INTEGER,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_plan_items (
      id TEXT PRIMARY KEY,
      month_key TEXT NOT NULL,
      kind TEXT NOT NULL,
      category_id TEXT REFERENCES fin_categories(id),
      member_id TEXT REFERENCES fin_members(id),
      planned_minor INTEGER NOT NULL DEFAULT 0,
      actual_minor INTEGER,
      title TEXT,
      note TEXT,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_plan_items_month '
    'ON fin_plan_items(month_key)',
  );

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_loans (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      principal_minor INTEGER NOT NULL,
      annual_rate REAL NOT NULL DEFAULT 0,
      term_months INTEGER NOT NULL,
      loan_type TEXT NOT NULL DEFAULT 'annuity',
      start_date INTEGER NOT NULL,
      account_id TEXT REFERENCES fin_accounts(id),
      remaining_minor INTEGER NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_loan_payments (
      id TEXT PRIMARY KEY,
      loan_id TEXT NOT NULL REFERENCES fin_loans(id) ON DELETE CASCADE,
      payment_date INTEGER NOT NULL,
      amount_minor INTEGER NOT NULL,
      principal_minor INTEGER NOT NULL,
      interest_minor INTEGER NOT NULL,
      remaining_minor INTEGER NOT NULL,
      note TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_debts (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      counterparty TEXT NOT NULL,
      type TEXT NOT NULL DEFAULT 'iOwe',
      amount_minor INTEGER NOT NULL,
      remaining_minor INTEGER NOT NULL,
      due_date INTEGER,
      account_id TEXT REFERENCES fin_accounts(id),
      is_closed INTEGER NOT NULL DEFAULT 0,
      note TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_goals (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      target_minor INTEGER NOT NULL,
      current_minor INTEGER NOT NULL DEFAULT 0,
      monthly_contribution_minor INTEGER NOT NULL DEFAULT 0,
      account_id TEXT REFERENCES fin_accounts(id),
      due_date INTEGER,
      note TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT,
      is_paused INTEGER NOT NULL DEFAULT 0
    )
  ''');
}

/// Upgrades an old Finance database (v1-v5) to the v6 layout.
///
/// Kept separate from the namespace rename so the v6 -> v7 migration can stay
/// focused and testable.
Future<void> upgradeLegacyFinanceToV6(DatabaseExecutor db) async {
  await db.execute(
    "CREATE TABLE IF NOT EXISTS accounts ("
    "id TEXT PRIMARY KEY, name TEXT NOT NULL, "
    "type TEXT NOT NULL DEFAULT 'cash', "
    "currency TEXT NOT NULL DEFAULT 'RUB', "
    "balance_minor INTEGER NOT NULL DEFAULT 0, "
    "color INTEGER NOT NULL DEFAULT 4278255359, "
    "icon INTEGER NOT NULL DEFAULT 0, "
    "is_archived INTEGER NOT NULL DEFAULT 0, "
    "created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS categories ("
    "id TEXT PRIMARY KEY, name TEXT NOT NULL, "
    "type TEXT NOT NULL DEFAULT 'expense', "
    "color INTEGER NOT NULL DEFAULT 4294901760, "
    "icon INTEGER NOT NULL DEFAULT 0, "
    "is_default INTEGER NOT NULL DEFAULT 0, "
    "is_archived INTEGER NOT NULL DEFAULT 0, "
    "created_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS transactions ("
    "id TEXT PRIMARY KEY, type TEXT NOT NULL, "
    "amount_minor INTEGER NOT NULL, "
    "account_id TEXT NOT NULL, to_account_id TEXT, category_id TEXT, "
    "date INTEGER NOT NULL, note TEXT, tags TEXT, "
    "created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS budgets ("
    "id TEXT PRIMARY KEY, category_id TEXT, "
    "period TEXT NOT NULL DEFAULT 'month', period_key TEXT NOT NULL, "
    "limit_minor INTEGER NOT NULL DEFAULT 0, "
    "created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS recurring_payments ("
    "id TEXT PRIMARY KEY, title TEXT NOT NULL, "
    "amount_minor INTEGER NOT NULL, account_id TEXT NOT NULL, category_id TEXT, "
    "frequency TEXT NOT NULL DEFAULT 'monthly', "
    "next_due_date INTEGER NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, "
    "note TEXT, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await addColumnIfMissing(
    db,
    'recurring_payments',
    'type',
    "TEXT NOT NULL DEFAULT 'expense'",
  );
  await addColumnIfMissing(
    db,
    'recurring_payments',
    'auto_post',
    'INTEGER NOT NULL DEFAULT 0',
  );
  await addColumnIfMissing(
    db,
    'recurring_payments',
    'remind',
    'INTEGER NOT NULL DEFAULT 1',
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS plan_items ("
    "id TEXT PRIMARY KEY, month_key TEXT NOT NULL, kind TEXT NOT NULL, "
    "category_id TEXT, member_id TEXT, "
    "planned_minor INTEGER NOT NULL DEFAULT 0, actual_minor INTEGER, "
    "title TEXT, note TEXT, sort_order INTEGER NOT NULL DEFAULT 0, "
    "created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS members ("
    "id TEXT PRIMARY KEY, name TEXT NOT NULL, "
    "role TEXT NOT NULL DEFAULT 'adult', color INTEGER, "
    "created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS loans ("
    "id TEXT PRIMARY KEY, title TEXT NOT NULL, "
    "principal_minor INTEGER NOT NULL, annual_rate REAL NOT NULL DEFAULT 0, "
    "term_months INTEGER NOT NULL, "
    "loan_type TEXT NOT NULL DEFAULT 'annuity', "
    "start_date INTEGER NOT NULL, account_id TEXT, "
    "remaining_minor INTEGER NOT NULL, "
    "created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS loan_payments ("
    "id TEXT PRIMARY KEY, loan_id TEXT NOT NULL, "
    "payment_date INTEGER NOT NULL, amount_minor INTEGER NOT NULL, "
    "principal_minor INTEGER NOT NULL, interest_minor INTEGER NOT NULL, "
    "remaining_minor INTEGER NOT NULL, note TEXT, "
    "created_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS debts ("
    "id TEXT PRIMARY KEY, title TEXT NOT NULL, counterparty TEXT NOT NULL, "
    "type TEXT NOT NULL DEFAULT 'iOwe', amount_minor INTEGER NOT NULL, "
    "remaining_minor INTEGER NOT NULL, due_date INTEGER, account_id TEXT, "
    "is_closed INTEGER NOT NULL DEFAULT 0, note TEXT, "
    "created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await db.execute(
    "CREATE TABLE IF NOT EXISTS goals ("
    "id TEXT PRIMARY KEY, title TEXT NOT NULL, "
    "target_minor INTEGER NOT NULL, current_minor INTEGER NOT NULL DEFAULT 0, "
    "monthly_contribution_minor INTEGER NOT NULL DEFAULT 0, "
    "account_id TEXT, due_date INTEGER, note TEXT, "
    "created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)",
  );

  await _ensureSyncColumns(db);
}

Future<void> _ensureSyncColumns(DatabaseExecutor db) async {
  await addColumnIfMissing(db, 'fin_goals', 'is_paused', 'INTEGER NOT NULL DEFAULT 0');

  const syncColumns = <String, List<List<String>>>{
    'accounts': [
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'categories': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'transactions': [
      ['member_id', 'TEXT'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'budgets': [
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'recurring_payments': [
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'plan_items': [
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'members': [
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'loans': [
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'loan_payments': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'debts': [
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'goals': [
      ['device_id', 'TEXT'],
    ],
  };

  for (final entry in syncColumns.entries) {
    for (final column in entry.value) {
      await addColumnIfMissing(db, entry.key, column[0], column[1]);
    }
  }
}

/// Finance v6 -> MeAxis v7.
///
/// Renames every legacy table into the `fin_` namespace and makes sure the
/// unified sync columns exist. Safe to call more than once.
Future<void> migrateFinanceV6ToV7(DatabaseExecutor db) async {
  for (final entry in financeTableRenames.entries) {
    // `goals` is shared with the legacy Focus schema. Rename it only when it
    // really is the Finance savings-goals table.
    if (entry.key == 'goals' && await tableExists(db, 'goals')) {
      final columns = await tableColumns(db, 'goals');
      if (!columns.contains('target_minor')) continue;
    }
    await renameTableIfNeeded(db, entry.key, entry.value);
  }

  await addColumnIfMissing(db, 'fin_transactions', 'receipt_path', 'TEXT');
addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');
  await _ensureSyncColumnsV7(db);
  await createFinanceSchema(db);
}

Future<void> _ensureSyncColumnsV7(DatabaseExecutor db) async {
  const columns = <String, List<List<String>>>{
    'fin_accounts': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_categories': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_transactions': [
      ['member_id', 'TEXT'],
      ['receipt_path', 'TEXT'],
      ['import_batch_id', 'TEXT'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_budgets': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_recurring_payments': [
      ['type', "TEXT NOT NULL DEFAULT 'expense'"],
      ['auto_post', 'INTEGER NOT NULL DEFAULT 0'],
      ['remind', 'INTEGER NOT NULL DEFAULT 1'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_plan_items': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_members': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_loans': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_loan_payments': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_debts': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'fin_goals': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
  };

  for (final entry in columns.entries) {
    for (final column in entry.value) {
      await addColumnIfMissing(db, entry.key, column[0], column[1]);
    }
  }
}
