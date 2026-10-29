import 'package:sqflite/sqflite.dart';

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
}
