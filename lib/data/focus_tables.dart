import 'package:sqflite/sqflite.dart';

Future<void> ensureFocusTables(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS projects (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      color TEXT NOT NULL DEFAULT '#007AFF',
      archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS tasks (
      id TEXT PRIMARY KEY,
      project_id TEXT REFERENCES projects(id) ON DELETE SET NULL,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'queue',
      priority TEXT NOT NULL DEFAULT 'medium',
      deadline_at INTEGER,
      start_at INTEGER,
      all_day INTEGER NOT NULL DEFAULT 0,
      duration_minutes INTEGER,
      sort_order REAL NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      completed_at INTEGER,
      deleted_at INTEGER,
      pinned INTEGER NOT NULL DEFAULT 0,
      repeat_rule TEXT,
      archived INTEGER NOT NULL DEFAULT 0
    )
  ''');

  await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_status_sort ON tasks(status, sort_order)');
  await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_deadline ON tasks(deadline_at)');
  await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_project ON tasks(project_id)');
  await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_archived ON tasks(archived)');
  await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_updated_at ON tasks(updated_at)');
  await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_deleted_at ON tasks(deleted_at)');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS subtasks (
      id TEXT PRIMARY KEY,
      task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
      title TEXT NOT NULL,
      done INTEGER NOT NULL DEFAULT 0,
      sort_order REAL NOT NULL DEFAULT 0
    )
  ''');

  await db.execute('CREATE INDEX IF NOT EXISTS idx_subtasks_task ON subtasks(task_id, sort_order)');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS tags (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL UNIQUE,
      color TEXT NOT NULL DEFAULT '#007AFF'
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS task_tags (
      task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
      tag_id TEXT NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
      PRIMARY KEY (task_id, tag_id)
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS task_reminders (
      id TEXT PRIMARY KEY,
      task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
      trigger_at INTEGER NOT NULL,
      kind TEXT NOT NULL DEFAULT 'exact',
      snoozed_until INTEGER,
      created_at INTEGER NOT NULL
    )
  ''');

  await db.execute('CREATE INDEX IF NOT EXISTS idx_task_reminders_task ON task_reminders(task_id, trigger_at)');
  await db.execute('CREATE INDEX IF NOT EXISTS idx_task_reminders_trigger ON task_reminders(trigger_at)');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS sessions (
      id TEXT PRIMARY KEY,
      title TEXT,
      tag TEXT,
      started_at INTEGER NOT NULL,
      ended_at INTEGER,
      duration_minutes INTEGER NOT NULL DEFAULT 0,
      break_minutes INTEGER NOT NULL DEFAULT 0,
      completed INTEGER NOT NULL DEFAULT 1,
      note TEXT,
      task_id TEXT REFERENCES tasks(id) ON DELETE SET NULL
    )
  ''');

  await db.execute('CREATE INDEX IF NOT EXISTS idx_sessions_started ON sessions(started_at)');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS goals (
      period TEXT PRIMARY KEY,
      target_minutes INTEGER NOT NULL DEFAULT 0
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS reminder_log (
      id TEXT PRIMARY KEY,
      task_id TEXT,
      scheduled_for INTEGER,
      fired_at INTEGER,
      action TEXT
    )
  ''');

  await db.execute('CREATE INDEX IF NOT EXISTS idx_reminder_log_scheduled_for ON reminder_log(scheduled_for)');
  await db.execute('CREATE INDEX IF NOT EXISTS idx_reminder_log_task_id ON reminder_log(task_id)');

  await _createFocusHabitTables(db);
  await _createFocusFtsTable(db);
}

Future<void> _createFocusHabitTables(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS habits (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      color_hex TEXT NOT NULL,
      archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS habit_checkins (
      habit_id TEXT NOT NULL,
      day INTEGER NOT NULL,
      value INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (habit_id, day)
    )
  ''');
}

Future<void> _createFocusFtsTable(Database db) async {
  await db.execute('CREATE VIRTUAL TABLE IF NOT EXISTS task_search USING fts5(task_id UNINDEXED, content)');
}
