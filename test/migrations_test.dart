import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/data/app_database.dart';
import 'package:meaxis/data/migrations/legacy_focus_importer.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> _createLegacyFinanceV6(Database db) async {
  await db.execute('''
    CREATE TABLE accounts (
      id TEXT PRIMARY KEY, name TEXT NOT NULL,
      type TEXT NOT NULL DEFAULT 'cash',
      currency TEXT NOT NULL DEFAULT 'RUB',
      balance_minor INTEGER NOT NULL DEFAULT 0,
      color INTEGER NOT NULL DEFAULT 4278255359,
      icon INTEGER NOT NULL DEFAULT 0,
      is_archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE categories (
      id TEXT PRIMARY KEY, name TEXT NOT NULL,
      type TEXT NOT NULL DEFAULT 'expense',
      color INTEGER NOT NULL DEFAULT 4294901760,
      icon INTEGER NOT NULL DEFAULT 0,
      is_default INTEGER NOT NULL DEFAULT 0,
      is_archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL, updated_at INTEGER,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE transactions (
      id TEXT PRIMARY KEY, type TEXT NOT NULL,
      amount_minor INTEGER NOT NULL,
      account_id TEXT NOT NULL REFERENCES accounts(id),
      to_account_id TEXT REFERENCES accounts(id),
      category_id TEXT REFERENCES categories(id),
      member_id TEXT, date INTEGER NOT NULL, note TEXT, tags TEXT,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE budgets (
      id TEXT PRIMARY KEY, category_id TEXT REFERENCES categories(id),
      period TEXT NOT NULL DEFAULT 'month', period_key TEXT NOT NULL,
      limit_minor INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE recurring_payments (
      id TEXT PRIMARY KEY, title TEXT NOT NULL,
      amount_minor INTEGER NOT NULL,
      account_id TEXT NOT NULL REFERENCES accounts(id),
      category_id TEXT REFERENCES categories(id),
      type TEXT NOT NULL DEFAULT 'expense',
      frequency TEXT NOT NULL DEFAULT 'monthly',
      next_due_date INTEGER NOT NULL,
      auto_post INTEGER NOT NULL DEFAULT 0,
      remind INTEGER NOT NULL DEFAULT 1,
      is_active INTEGER NOT NULL DEFAULT 1,
      note TEXT, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE members (
      id TEXT PRIMARY KEY, name TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'adult', color INTEGER,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE plan_items (
      id TEXT PRIMARY KEY, month_key TEXT NOT NULL, kind TEXT NOT NULL,
      category_id TEXT, member_id TEXT,
      planned_minor INTEGER NOT NULL DEFAULT 0, actual_minor INTEGER,
      title TEXT, note TEXT, sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE loans (
      id TEXT PRIMARY KEY, title TEXT NOT NULL,
      principal_minor INTEGER NOT NULL, annual_rate REAL NOT NULL DEFAULT 0,
      term_months INTEGER NOT NULL,
      loan_type TEXT NOT NULL DEFAULT 'annuity',
      start_date INTEGER NOT NULL, account_id TEXT,
      remaining_minor INTEGER NOT NULL,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE loan_payments (
      id TEXT PRIMARY KEY, loan_id TEXT NOT NULL,
      payment_date INTEGER NOT NULL, amount_minor INTEGER NOT NULL,
      principal_minor INTEGER NOT NULL, interest_minor INTEGER NOT NULL,
      remaining_minor INTEGER NOT NULL, note TEXT,
      created_at INTEGER NOT NULL, updated_at INTEGER,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE debts (
      id TEXT PRIMARY KEY, title TEXT NOT NULL, counterparty TEXT NOT NULL,
      type TEXT NOT NULL DEFAULT 'iOwe', amount_minor INTEGER NOT NULL,
      remaining_minor INTEGER NOT NULL, due_date INTEGER, account_id TEXT,
      is_closed INTEGER NOT NULL DEFAULT 0, note TEXT,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE goals (
      id TEXT PRIMARY KEY, title TEXT NOT NULL,
      target_minor INTEGER NOT NULL, current_minor INTEGER NOT NULL DEFAULT 0,
      monthly_contribution_minor INTEGER NOT NULL DEFAULT 0,
      account_id TEXT, due_date INTEGER, note TEXT,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      deleted_at INTEGER, device_id TEXT
    )
  ''');

  final now = DateTime.now().millisecondsSinceEpoch;
  await db.insert('accounts', {
    'id': 'acc-1',
    'name': 'Наличные',
    'type': 'cash',
    'currency': 'RUB',
    'balance_minor': 100000,
    'color': 4278255359,
    'icon': 0,
    'is_archived': 0,
    'created_at': now,
    'updated_at': now,
  });
  await db.insert('categories', {
    'id': 'cat-1',
    'name': 'Продукты',
    'type': 'expense',
    'color': 4294901760,
    'icon': 0,
    'is_default': 0,
    'is_archived': 0,
    'created_at': now,
    'updated_at': now,
  });
  await db.insert('transactions', {
    'id': 'tx-1',
    'type': 'expense',
    'amount_minor': 25000,
    'account_id': 'acc-1',
    'category_id': 'cat-1',
    'date': now,
    'note': 'Покупка',
    'created_at': now,
    'updated_at': now,
  });
  await db.insert('goals', {
    'id': 'goal-1',
    'title': 'Отпуск',
    'target_minor': 5000000,
    'current_minor': 1000000,
    'monthly_contribution_minor': 100000,
    'created_at': now,
    'updated_at': now,
  });
}

Future<void> _createLegacyFocus(Database db) async {
  await db.execute('''
    CREATE TABLE projects (
      id TEXT PRIMARY KEY, name TEXT NOT NULL,
      color TEXT NOT NULL DEFAULT '#007AFF',
      archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE tasks (
      id TEXT PRIMARY KEY, project_id TEXT,
      title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'queue',
      priority TEXT NOT NULL DEFAULT 'medium',
      deadline_at INTEGER, start_at INTEGER,
      all_day INTEGER NOT NULL DEFAULT 0, duration_minutes INTEGER,
      sort_order REAL NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
      completed_at INTEGER, deleted_at INTEGER,
      pinned INTEGER NOT NULL DEFAULT 0, repeat_rule TEXT,
      archived INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await db.execute('''
    CREATE TABLE subtasks (
      id TEXT PRIMARY KEY, task_id TEXT NOT NULL,
      title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0,
      sort_order REAL NOT NULL DEFAULT 0
    )
  ''');
  await db.execute('''
    CREATE TABLE tags (
      id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE,
      color TEXT NOT NULL DEFAULT '#007AFF'
    )
  ''');
  await db.execute('''
    CREATE TABLE task_tags (
      task_id TEXT NOT NULL, tag_id TEXT NOT NULL,
      PRIMARY KEY (task_id, tag_id)
    )
  ''');
  await db.execute('''
    CREATE TABLE task_reminders (
      id TEXT PRIMARY KEY, task_id TEXT NOT NULL,
      trigger_at INTEGER NOT NULL,
      kind TEXT NOT NULL DEFAULT 'exact',
      snoozed_until INTEGER, created_at INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE sessions (
      id TEXT PRIMARY KEY, title TEXT, tag TEXT,
      started_at INTEGER NOT NULL, ended_at INTEGER,
      duration_minutes INTEGER NOT NULL DEFAULT 0,
      break_minutes INTEGER NOT NULL DEFAULT 0,
      completed INTEGER NOT NULL DEFAULT 1, note TEXT, task_id TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE goals (
      period TEXT PRIMARY KEY,
      target_minutes INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await db.execute('''
    CREATE TABLE reminder_log (
      id TEXT PRIMARY KEY, task_id TEXT,
      scheduled_for INTEGER, fired_at INTEGER, action TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE habits (
      id TEXT PRIMARY KEY, title TEXT NOT NULL,
      color_hex TEXT NOT NULL, archived INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE habit_checkins (
      habit_id TEXT NOT NULL, day INTEGER NOT NULL,
      value INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (habit_id, day)
    )
  ''');

  final now = DateTime.now().millisecondsSinceEpoch;
  await db.insert('projects', {
    'id': 'prj-1',
    'name': 'Работа',
    'color': '#007AFF',
    'archived': 0,
    'created_at': now,
  });
  await db.insert('tasks', {
    'id': 'task-1',
    'project_id': 'prj-1',
    'title': 'Написать отчёт',
    'description': 'Квартальный',
    'status': 'queue',
    'priority': 'high',
    'sort_order': 1000.0,
    'created_at': now,
    'updated_at': now,
    'all_day': 0,
    'pinned': 0,
    'archived': 0,
  });
  await db.insert('subtasks', {
    'id': 'sub-1',
    'task_id': 'task-1',
    'title': 'Собрать цифры',
    'done': 0,
    'sort_order': 0,
  });
  await db.insert('tags', {
    'id': 'tag-1',
    'name': 'работа',
    'color': '#FF9500',
  });
  await db.insert('task_tags', {'task_id': 'task-1', 'tag_id': 'tag-1'});
  await db.insert('sessions', {
    'id': 'ses-1',
    'title': 'Фокус',
    'started_at': now,
    'ended_at': now + 1500000,
    'duration_minutes': 25,
    'break_minutes': 5,
    'completed': 1,
    'task_id': 'task-1',
  });
  await db.insert('goals', {'period': '2026-10', 'target_minutes': 1200});
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Finance v6 -> MeAxis v7', () {
    late Database db;

    setUp(() async {
      db = await databaseFactory.openDatabase(inMemoryDatabasePath);
      await _createLegacyFinanceV6(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('renames tables, keeps data and adds v7 columns', () async {
      await AppDatabase.upgradeSchemaForTest(db, 6, 7);

      expect(await _tableExists(db, 'fin_accounts'), isTrue);
      expect(await _tableExists(db, 'accounts'), isFalse);
      expect(await _tableExists(db, 'fin_transactions'), isTrue);
      expect(await _tableExists(db, 'fin_goals'), isTrue);

      final account = (await db.query('fin_accounts')).single;
      expect(account['name'], 'Наличные');
      expect(account['balance_minor'], 100000);

      final transaction = (await db.query('fin_transactions')).single;
      expect(transaction['note'], 'Покупка');
      expect(transaction['receipt_path'], isNull);

      final columns = await _columns(db, 'fin_transactions');
      expect(columns, contains('receipt_path'));
      expect(columns, contains('device_id'));

      final goal = (await db.query('fin_goals')).single;
      expect(goal['title'], 'Отпуск');

      expect(await _tableExists(db, 'financial_task'), isTrue);
      expect(await _tableExists(db, 'unified_goal'), isTrue);
      expect(await _tableExists(db, 'foc_tasks'), isTrue);
    });

    test('is idempotent', () async {
      await AppDatabase.upgradeSchemaForTest(db, 6, 7);
      await AppDatabase.upgradeSchemaForTest(db, 6, 7);
      await AppDatabase.repairLegacyTableNames(db);

      expect((await db.query('fin_accounts')).length, 1);
      expect((await db.query('fin_transactions')).length, 1);
    });
  });

  group('Focus legacy tables in the same database', () {
    late Database db;

    setUp(() async {
      db = await databaseFactory.openDatabase(inMemoryDatabasePath);
      await _createLegacyFinanceV6(db);
      // Finance and legacy Focus both used a table called `goals`. A real
      // database could only contain one of them, so emulate the Focus-only
      // variant for this test.
      await db.execute('DROP TABLE goals');
      await _createLegacyFocus(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('moves Focus tables to foc_* and resolves goals collision', () async {
      await AppDatabase.upgradeSchemaForTest(db, 6, 7);

      expect(await _tableExists(db, 'foc_tasks'), isTrue);
      expect(await _tableExists(db, 'foc_projects'), isTrue);
      expect(await _tableExists(db, 'foc_focus_goals'), isTrue);
      expect(await _tableExists(db, 'fin_goals'), isTrue);
      expect(await _tableExists(db, 'foc_tasks_fts'), isTrue);

      final task = (await db.query('foc_tasks')).single;
      expect(task['title'], 'Написать отчёт');

      final focusGoal = (await db.query('foc_focus_goals')).single;
      expect(focusGoal['period'], '2026-10');
      expect(focusGoal['target_minutes'], 1200);

      expect(await db.query('fin_goals'), isEmpty);
    });
  });

  group('Legacy focus.db import', () {
    late Database target;
    late Directory tempDir;
    late String sourcePath;

    setUp(() async {
      target = await databaseFactory.openDatabase(inMemoryDatabasePath);
      await AppDatabase.createSchemaForTest(target);

      tempDir = await Directory.systemTemp.createTemp('meaxis_import_test');
      sourcePath = p.join(tempDir.path, 'focus.db');
      final source = await databaseFactory.openDatabase(sourcePath);
      await _createLegacyFocus(source);
      await source.close();
    });

    tearDown(() async {
      await target.close();
      await tempDir.delete(recursive: true);
    });

    test('copies Focus data into foc_* and rebuilds search index', () async {
      final counts = await LegacyFocusImporter.importFromFile(
        target,
        sourcePath,
      );

      expect(counts, isNotNull);
      expect(counts!['foc_tasks'], 1);
      expect(counts['foc_sessions'], 1);
      expect(counts['foc_focus_goals'], 1);

      final task = (await target.query('foc_tasks')).single;
      expect(task['title'], 'Написать отчёт');

      final search = await target.rawQuery(
        "SELECT task_id FROM foc_tasks_fts WHERE foc_tasks_fts MATCH ?",
        <Object?>['отчёт'],
      );
      expect(search, isNotEmpty);
      expect(search.first['task_id'], 'task-1');

      final marker = await target.query(
        'sync_state',
        where: 'key = ?',
        whereArgs: <Object?>[LegacyFocusImporter.markerKey],
      );
      expect(marker, hasLength(1));

      // Second run is a no-op.
      final second = await LegacyFocusImporter.importFromFile(
        target,
        sourcePath,
      );
      expect(second, isNull);
      expect((await target.query('foc_tasks')).length, 1);
    });
  });
}

Future<bool> _tableExists(Database db, String table) async {
  final rows = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type IN ('table', 'view') AND name = ?",
    <Object?>[table],
  );
  return rows.isNotEmpty;
}

Future<Set<String>> _columns(Database db, String table) async {
  final rows = await db.rawQuery('PRAGMA table_info($table)');
  return rows.map((row) => row['name'] as String).toSet();
}
