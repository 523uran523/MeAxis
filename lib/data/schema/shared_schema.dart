import 'package:sqflite/sqflite.dart';

import 'schema_utils.dart';

Future<void> createSharedSchema(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS sync_state (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS sync_outbox (
      id TEXT PRIMARY KEY,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      operation TEXT NOT NULL,
      payload_json TEXT,
      idempotency_key TEXT NOT NULL UNIQUE,
      created_at INTEGER NOT NULL,
      attempts INTEGER NOT NULL DEFAULT 0,
      last_error TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_sync_outbox_created '
    'ON sync_outbox(created_at)',
  );

  await db.execute('''
    CREATE TABLE IF NOT EXISTS financial_task (
      id TEXT PRIMARY KEY,
      task_id TEXT,
      amount_minor INTEGER NOT NULL DEFAULT 0,
      category_id TEXT,
      account_id TEXT,
      is_paid INTEGER NOT NULL DEFAULT 0,
      transaction_id TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS unified_goal (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      type TEXT NOT NULL,
      target_amount_minor INTEGER,
      current_amount_minor INTEGER NOT NULL DEFAULT 0,
      auto_contribution_minor INTEGER NOT NULL DEFAULT 0,
      project_id TEXT,
      task_count_target INTEGER,
      task_count_current INTEGER NOT NULL DEFAULT 0,
      deadline TEXT,
      notes TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      completed_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_financial_task_task '
    'ON financial_task(task_id)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_unified_goal_type '
    'ON unified_goal(type)',
  );

  await createListsSchema(db);
  await createSpendingRequestsSchema(db);
  await createTaskMembersSchema(db);
}

/// Одна сущность «список» вместо четырёх фич: продукты, сборы, чек-лист,
/// «хочу купить» отличаются только `kind`.
Future<void> createListsSchema(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_lists (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      kind TEXT NOT NULL DEFAULT 'shopping',
      owner_member_id TEXT,
      visibility TEXT NOT NULL DEFAULT 'shared',
      archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_list_items (
      id TEXT PRIMARY KEY,
      list_id TEXT NOT NULL REFERENCES foc_lists(id) ON DELETE CASCADE,
      title TEXT NOT NULL,
      qty TEXT,
      amount_minor INTEGER,
      category_id TEXT,
      is_done INTEGER NOT NULL DEFAULT 0,
      done_by_member_id TEXT,
      done_at INTEGER,
      note TEXT,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_list_items_list '
    'ON foc_list_items(list_id, sort_order)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_lists_kind ON foc_lists(kind)',
  );
}

/// Запрос-одобрение («мама, можно купить?»). Решение доезжает через pull,
/// push-уведомлений нет: сервер умеет только обмен строками.
Future<void> createSpendingRequestsSchema(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS fin_spending_requests (
      id TEXT PRIMARY KEY,
      requested_by_member_id TEXT NOT NULL,
      decided_by_member_id TEXT,
      amount_minor INTEGER NOT NULL,
      category_id TEXT,
      account_id TEXT,
      title TEXT NOT NULL,
      note TEXT,
      status TEXT NOT NULL DEFAULT 'pending',
      transaction_id TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_spending_requests_status '
    'ON fin_spending_requests(status, created_at)',
  );
}

/// Участники события. По образцу `foc_task_tags`: составной ключ, чтобы
/// одна и та же пара не дублировалась на двух устройствах.
Future<void> createTaskMembersSchema(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_task_members (
      task_id TEXT NOT NULL,
      member_id TEXT NOT NULL,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT,
      PRIMARY KEY (task_id, member_id)
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_task_members_task '
    'ON foc_task_members(task_id)',
  );
}

/// v8 -> v9: владение и видимость денег, квант привычки, события.
///
/// Every step is idempotent (`addColumnIfMissing`), so this function is also
/// safe on databases that were created by an older build and opened twice.
Future<void> migrateV8ToV9(DatabaseExecutor db) async {
  const ownership = <String>[
    'fin_accounts',
    'fin_budgets',
    'fin_recurring_payments',
    'fin_goals',
    'fin_debts',
    'fin_loans',
  ];
  for (final table in ownership) {
    await addColumnIfMissing(db, table, 'owner_member_id', 'TEXT');
    await addColumnIfMissing(
      db,
      table,
      'visibility',
      "TEXT NOT NULL DEFAULT 'shared'",
    );
  }

  await addColumnIfMissing(db, 'fin_debts', 'counterparty_member_id', 'TEXT');
  await addColumnIfMissing(
    db,
    'fin_loans',
    'share_percent',
    'INTEGER NOT NULL DEFAULT 100',
  );
  await addColumnIfMissing(db, 'fin_plan_items', 'visibility', 'TEXT');
  await addColumnIfMissing(
    db,
    'fin_budgets',
    'rollover',
    'INTEGER NOT NULL DEFAULT 0',
  );

  await addColumnIfMissing(
    db,
    'fin_recurring_payments',
    'kind',
    "TEXT NOT NULL DEFAULT 'bill'",
  );
  await addColumnIfMissing(db, 'fin_recurring_payments', 'trial_ends_at', 'INTEGER');
  await addColumnIfMissing(db, 'fin_recurring_payments', 'cancel_before_days', 'INTEGER');
  await addColumnIfMissing(db, 'fin_recurring_payments', 'vendor_url', 'TEXT');
  await addColumnIfMissing(
    db,
    'fin_recurring_payments',
    'auto_renew',
    'INTEGER NOT NULL DEFAULT 1',
  );
  await addColumnIfMissing(db, 'fin_recurring_payments', 'list_id', 'TEXT');

  await addColumnIfMissing(
    db,
    'foc_tasks',
    'kind',
    "TEXT NOT NULL DEFAULT 'task'",
  );
  await addColumnIfMissing(db, 'foc_tasks', 'rotation_member_ids', 'TEXT');

  await addColumnIfMissing(
    db,
    'foc_habits',
    'target_count',
    'INTEGER NOT NULL DEFAULT 1',
  );
  await addColumnIfMissing(
    db,
    'foc_habits',
    'period',
    "TEXT NOT NULL DEFAULT 'day'",
  );
  await addColumnIfMissing(
    db,
    'foc_habits',
    'unit',
    "TEXT NOT NULL DEFAULT 'times'",
  );
  await addColumnIfMissing(db, 'foc_habits', 'fixed_weekdays', 'TEXT');
  await addColumnIfMissing(db, 'foc_habits', 'min_per_week', 'INTEGER');
  await addColumnIfMissing(db, 'foc_habits', 'member_id', 'TEXT');

  // Older builds wrote the habit colour into `color`; the schema declares
  // `color_hex`. Copy the value once so both shapes read the same colour.
  final habitColumns = await tableColumns(db, 'foc_habits');
  if (habitColumns.contains('color')) {
    await addColumnIfMissing(
      db,
      'foc_habits',
      'color_hex',
      "TEXT NOT NULL DEFAULT '#007AFF'",
    );
    await db.execute(
      "UPDATE foc_habits SET color_hex = color "
      "WHERE color IS NOT NULL AND color != '' "
      "AND (color_hex IS NULL OR color_hex = '' OR color_hex = '#007AFF')",
    );
  }

  await createListsSchema(db);
  await createSpendingRequestsSchema(db);
  await createTaskMembersSchema(db);
}

/// v10: дата последней сверки счёта («Сверено: …»).
Future<void> migrateV9ToV10(DatabaseExecutor db) async {
  await addColumnIfMissing(db, 'fin_accounts', 'reconciled_at', 'INTEGER');
}

/// v10 -> v11: батч импорта транзакций.
/// v10 -> v11: батч импорта транзакций.
Future<void> migrateV10ToV11(DatabaseExecutor db) async {
  await addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');
}
