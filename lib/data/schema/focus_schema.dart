import 'package:sqflite/sqflite.dart';

import 'schema_utils.dart';

/// Legacy Focus table name -> MeAxis v7 namespace.
const Map<String, String> focusTableRenames = <String, String>{
  'projects': 'foc_projects',
  'tasks': 'foc_tasks',
  'subtasks': 'foc_subtasks',
  'tags': 'foc_tags',
  'task_tags': 'foc_task_tags',
  'task_reminders': 'foc_task_reminders',
  'sessions': 'foc_sessions',
  'reminder_log': 'foc_reminder_log',
  'habits': 'foc_habits',
  'habit_checkins': 'foc_habit_checkins',
};

Future<void> createFocusSchema(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_projects (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      color TEXT NOT NULL DEFAULT '#007AFF',
      archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_tasks (
      id TEXT PRIMARY KEY,
      project_id TEXT REFERENCES foc_projects(id) ON DELETE SET NULL,
      member_id TEXT,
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
      archived INTEGER NOT NULL DEFAULT 0,
      kind TEXT NOT NULL DEFAULT 'task',
      rotation_member_ids TEXT,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_tasks_status_sort '
    'ON foc_tasks(status, sort_order)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_tasks_deadline ON foc_tasks(deadline_at)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_tasks_project ON foc_tasks(project_id)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_tasks_archived ON foc_tasks(archived)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_tasks_updated_at ON foc_tasks(updated_at)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_tasks_deleted_at ON foc_tasks(deleted_at)',
  );

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_subtasks (
      id TEXT PRIMARY KEY,
      task_id TEXT NOT NULL REFERENCES foc_tasks(id) ON DELETE CASCADE,
      title TEXT NOT NULL,
      done INTEGER NOT NULL DEFAULT 0,
      sort_order REAL NOT NULL DEFAULT 0,
      created_at INTEGER,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_subtasks_task '
    'ON foc_subtasks(task_id, sort_order)',
  );

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_tags (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL UNIQUE,
      color TEXT NOT NULL DEFAULT '#007AFF',
      created_at INTEGER,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_task_tags (
      task_id TEXT NOT NULL REFERENCES foc_tasks(id) ON DELETE CASCADE,
      tag_id TEXT NOT NULL REFERENCES foc_tags(id) ON DELETE CASCADE,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT,
      PRIMARY KEY (task_id, tag_id)
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_task_reminders (
      id TEXT PRIMARY KEY,
      task_id TEXT NOT NULL REFERENCES foc_tasks(id) ON DELETE CASCADE,
      trigger_at INTEGER NOT NULL,
      kind TEXT NOT NULL DEFAULT 'exact',
      snoozed_until INTEGER,
      created_at INTEGER NOT NULL,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_task_reminders_task '
    'ON foc_task_reminders(task_id, trigger_at)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_task_reminders_trigger '
    'ON foc_task_reminders(trigger_at)',
  );

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_sessions (
      id TEXT PRIMARY KEY,
      title TEXT,
      tag TEXT,
      started_at INTEGER NOT NULL,
      ended_at INTEGER,
      duration_minutes INTEGER NOT NULL DEFAULT 0,
      break_minutes INTEGER NOT NULL DEFAULT 0,
      completed INTEGER NOT NULL DEFAULT 1,
      note TEXT,
      task_id TEXT REFERENCES foc_tasks(id) ON DELETE SET NULL,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_sessions_started '
    'ON foc_sessions(started_at)',
  );

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_focus_goals (
      period TEXT PRIMARY KEY,
      target_minutes INTEGER NOT NULL DEFAULT 0,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_reminder_log (
      id TEXT PRIMARY KEY,
      task_id TEXT,
      scheduled_for INTEGER,
      fired_at INTEGER,
      action TEXT
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_reminder_log_scheduled_for '
    'ON foc_reminder_log(scheduled_for)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_reminder_log_task_id '
    'ON foc_reminder_log(task_id)',
  );

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_habits (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      color_hex TEXT NOT NULL,
      archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS foc_habit_checkins (
      habit_id TEXT NOT NULL,
      day INTEGER NOT NULL,
      value INTEGER NOT NULL DEFAULT 0,
      updated_at INTEGER,
      deleted_at INTEGER,
      device_id TEXT,
      PRIMARY KEY (habit_id, day)
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_habit_checkins_habit '
    'ON foc_habit_checkins(habit_id, day)',
  );

  try {
    await db.execute('''
      CREATE VIRTUAL TABLE IF NOT EXISTS foc_tasks_fts USING fts5(
        task_id UNINDEXED,
        title,
        description,
        subtasks,
        notes,
        tags
      )
    ''');
  } catch (_) {
    // FTS5 module unavailable on this device — use a regular table instead.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS foc_tasks_fts (
        task_id TEXT NOT NULL,
        title TEXT,
        description TEXT,
        subtasks TEXT,
        notes TEXT,
        tags TEXT
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_foc_tasks_fts_task_id
      ON foc_tasks_fts(task_id)
    ''');
  }
}

/// Adds sync columns to Focus tables that historically had none.
///
/// Composite-key tables (`foc_task_tags`, `foc_habit_checkins`) and the goals
/// table need `updated_at`/`device_id` so row-level sync can order versions.
Future<void> ensureFocusSyncColumns(DatabaseExecutor db) async {
  const columns = <String, List<List<String>>>{
    'foc_task_tags': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'foc_habit_checkins': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'foc_focus_goals': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'foc_projects': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'foc_subtasks': [
      ['created_at', 'INTEGER'],
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'foc_tags': [
      ['created_at', 'INTEGER'],
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'foc_task_reminders': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'foc_sessions': [
      ['updated_at', 'INTEGER'],
      ['deleted_at', 'INTEGER'],
      ['device_id', 'TEXT'],
    ],
    'foc_habits': [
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

/// Renames Focus tables that live in the unified database into `foc_`.
///
/// Safe to call repeatedly and safe on databases that never had Focus tables.
Future<void> migrateFocusLegacyToV7(DatabaseExecutor db) async {
  for (final entry in focusTableRenames.entries) {
    await renameTableIfNeeded(db, entry.key, entry.value);
  }

  // Focus goals share the historical `goals` name with Finance goals.
  // Rename only when the table actually looks like Focus goals.
  if (await tableExists(db, 'goals')) {
    final columns = await tableColumns(db, 'goals');
    final isFocusGoals =
        columns.contains('period') &&
        columns.contains('target_minutes') &&
        !columns.contains('target_minor');
    if (isFocusGoals) {
      await renameTableIfNeeded(db, 'goals', 'foc_focus_goals');
    }
  }

  await createFocusSchema(db);
  await ensureFocusSyncColumns(db);
}

/// Imports every known Focus table from a legacy `focus.db` connection.
///
/// Returns the number of copied rows per target table.
Future<Map<String, int>> importLegacyFocusDatabase(
  Database target,
  Database source,
) async {
  await createFocusSchema(target);

  final counts = <String, int>{};
  await target.transaction((txn) async {
    Future<void> copy(String sourceTable, String targetTable) async {
      final copied = await copyTableRows(source, txn, sourceTable, targetTable);
      counts[targetTable] = copied;
    }

    await copy('projects', 'foc_projects');
    await copy('tasks', 'foc_tasks');
    await copy('subtasks', 'foc_subtasks');
    await copy('tags', 'foc_tags');
    await copy('task_tags', 'foc_task_tags');
    await copy('task_reminders', 'foc_task_reminders');
    await copy('sessions', 'foc_sessions');
    await copy('goals', 'foc_focus_goals');
    await copy('reminder_log', 'foc_reminder_log');
    await copy('habits', 'foc_habits');
    await copy('habit_checkins', 'foc_habit_checkins');
  });

  await rebuildFocusFts(target);
  return counts;
}

/// Rebuilds the full-text index from the current `foc_*` tables.
Future<void> rebuildFocusFts(DatabaseExecutor db) async {
  if (!await tableExists(db, 'foc_tasks_fts')) return;
  await db.execute('DELETE FROM foc_tasks_fts');
  await db.execute('''
    INSERT INTO foc_tasks_fts(task_id, title, description, subtasks, notes, tags)
    SELECT
      t.id,
      t.title,
      t.description,
      COALESCE((
        SELECT group_concat(s.title, ' ')
        FROM foc_subtasks s
        WHERE s.task_id = t.id
      ), ''),
      COALESCE((
        SELECT group_concat(sess.note, ' ')
        FROM foc_sessions sess
        WHERE sess.task_id = t.id
      ), ''),
      COALESCE((
        SELECT group_concat(tag.name, ' ')
        FROM foc_task_tags tt
        JOIN foc_tags tag ON tag.id = tt.tag_id
        WHERE tt.task_id = t.id
      ), '')
    FROM foc_tasks t
  ''');
}
