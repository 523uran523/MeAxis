import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'focus_tables.dart';
import 'shared_tables.dart';

class AppDatabase {
  AppDatabase._(this.database);

  final Database database;

  static Future<AppDatabase> open() async {
    final directory = await getApplicationSupportDirectory();
    final path = p.join(directory.path, 'finance.db');

    final database = await openDatabase(
      path,
      version: 7,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    );

    await ensureFocusTables(database);
    await ensureSharedTables(database);
    return AppDatabase._(database);
  }

  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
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
      CREATE TABLE categories (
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
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        account_id TEXT NOT NULL REFERENCES accounts(id),
        to_account_id TEXT REFERENCES accounts(id),
        category_id TEXT REFERENCES categories(id),
        member_id TEXT,
        date INTEGER NOT NULL,
        note TEXT,
        tags TEXT,
        receipt_path TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        device_id TEXT
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_account ON transactions(account_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions(date)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON transactions(category_id)',
    );

    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        category_id TEXT REFERENCES categories(id),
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
      CREATE TABLE recurring_payments (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        account_id TEXT NOT NULL REFERENCES accounts(id),
        category_id TEXT REFERENCES categories(id),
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
      CREATE TABLE members (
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
      CREATE TABLE plan_items (
        id TEXT PRIMARY KEY,
        month_key TEXT NOT NULL,
        kind TEXT NOT NULL,
        category_id TEXT REFERENCES categories(id),
        member_id TEXT REFERENCES members(id),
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
      'CREATE INDEX idx_plan_items_month ON plan_items(month_key)',
    );

    await db.execute('''
      CREATE TABLE loans (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        principal_minor INTEGER NOT NULL,
        annual_rate REAL NOT NULL DEFAULT 0,
        term_months INTEGER NOT NULL,
        loan_type TEXT NOT NULL DEFAULT 'annuity',
        start_date INTEGER NOT NULL,
        account_id TEXT REFERENCES accounts(id),
        remaining_minor INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        device_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE loan_payments (
        id TEXT PRIMARY KEY,
        loan_id TEXT NOT NULL REFERENCES loans(id) ON DELETE CASCADE,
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
      CREATE TABLE debts (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        counterparty TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'iOwe',
        amount_minor INTEGER NOT NULL,
        remaining_minor INTEGER NOT NULL,
        due_date INTEGER,
        account_id TEXT REFERENCES accounts(id),
        is_closed INTEGER NOT NULL DEFAULT 0,
        note TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        device_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE goals (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        target_minor INTEGER NOT NULL,
        current_minor INTEGER NOT NULL DEFAULT 0,
        monthly_contribution_minor INTEGER NOT NULL DEFAULT 0,
        account_id TEXT REFERENCES accounts(id),
        due_date INTEGER,
        note TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        device_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_state (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_outbox (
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
      'CREATE INDEX idx_sync_outbox_created ON sync_outbox(created_at)',
    );
  }

  static Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
          "ALTER TABLE recurring_payments ADD COLUMN type TEXT NOT NULL DEFAULT 'expense'");
      await db.execute(
          'ALTER TABLE recurring_payments ADD COLUMN auto_post INTEGER NOT NULL DEFAULT 0');
      await db.execute(
          'ALTER TABLE recurring_payments ADD COLUMN remind INTEGER NOT NULL DEFAULT 1');
    }
    if (oldVersion < 3) {
      // accounts
      await _addColumnIfMissing(db, 'accounts', 'deleted_at', 'INTEGER');
      await _addColumnIfMissing(db, 'accounts', 'device_id', 'TEXT');
      // categories
      await _addColumnIfMissing(db, 'categories', 'updated_at', 'INTEGER');
      await _addColumnIfMissing(db, 'categories', 'deleted_at', 'INTEGER');
      await _addColumnIfMissing(db, 'categories', 'device_id', 'TEXT');
      // transactions
      await _addColumnIfMissing(db, 'transactions', 'member_id', 'TEXT');
      await _addColumnIfMissing(db, 'transactions', 'deleted_at', 'INTEGER');
      await _addColumnIfMissing(db, 'transactions', 'device_id', 'TEXT');
      // budgets
      await _addColumnIfMissing(db, 'budgets', 'deleted_at', 'INTEGER');
      await _addColumnIfMissing(db, 'budgets', 'device_id', 'TEXT');
      // recurring_payments
      await _addColumnIfMissing(db, 'recurring_payments', 'deleted_at', 'INTEGER');
      await _addColumnIfMissing(db, 'recurring_payments', 'device_id', 'TEXT');
      // plan_items
      await db.execute('''
        CREATE TABLE IF NOT EXISTS plan_items (
          id TEXT PRIMARY KEY,
          month_key TEXT NOT NULL,
          kind TEXT NOT NULL,
          category_id TEXT REFERENCES categories(id),
          member_id TEXT REFERENCES members(id),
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
          'CREATE INDEX IF NOT EXISTS idx_plan_items_month ON plan_items(month_key)');
      // members
      await db.execute('''
        CREATE TABLE IF NOT EXISTS members (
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
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS loans (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          principal_minor INTEGER NOT NULL,
          annual_rate REAL NOT NULL DEFAULT 0,
          term_months INTEGER NOT NULL,
          loan_type TEXT NOT NULL DEFAULT 'annuity',
          start_date INTEGER NOT NULL,
          account_id TEXT REFERENCES accounts(id),
          remaining_minor INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS loan_payments (
          id TEXT PRIMARY KEY,
          loan_id TEXT NOT NULL REFERENCES loans(id) ON DELETE CASCADE,
          payment_date INTEGER NOT NULL,
          amount_minor INTEGER NOT NULL,
          principal_minor INTEGER NOT NULL,
          interest_minor INTEGER NOT NULL,
          remaining_minor INTEGER NOT NULL,
          note TEXT,
          created_at INTEGER NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS debts (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          counterparty TEXT NOT NULL,
          type TEXT NOT NULL DEFAULT 'iOwe',
          amount_minor INTEGER NOT NULL,
          remaining_minor INTEGER NOT NULL,
          due_date INTEGER,
          account_id TEXT REFERENCES accounts(id),
          is_closed INTEGER NOT NULL DEFAULT 0,
          note TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS goals (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          target_minor INTEGER NOT NULL,
          current_minor INTEGER NOT NULL DEFAULT 0,
          monthly_contribution_minor INTEGER NOT NULL DEFAULT 0,
          account_id TEXT REFERENCES accounts(id),
          due_date INTEGER,
          note TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        )
      ''');
    }
    if (oldVersion < 6) {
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
          'CREATE INDEX IF NOT EXISTS idx_sync_outbox_created ON sync_outbox(created_at)');
      // Sync-ready columns for entities created before v6.
      await _addColumnIfMissing(db, 'loans', 'device_id', 'TEXT');
      await _addColumnIfMissing(db, 'loan_payments', 'updated_at', 'INTEGER');
      await _addColumnIfMissing(db, 'loan_payments', 'deleted_at', 'INTEGER');
      await _addColumnIfMissing(db, 'loan_payments', 'device_id', 'TEXT');
      await _addColumnIfMissing(db, 'debts', 'deleted_at', 'INTEGER');
      await _addColumnIfMissing(db, 'debts', 'device_id', 'TEXT');
      await _addColumnIfMissing(db, 'goals', 'device_id', 'TEXT');
    }
    if (oldVersion < 7) {
      await _addColumnIfMissing(db, 'transactions', 'receipt_path', 'TEXT');
    }
  }

  static Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String type,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    final names = columns.map((c) => c['name'] as String).toSet();
    if (!names.contains(column)) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $type');
    }
  }

  static Future<void> createSchemaForTest(Database db, [int version = 7]) async {
    await _createSchema(db, version);
  }

  static Future<void> upgradeSchemaForTest(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await _upgradeSchema(db, oldVersion, newVersion);
  }

  static AppDatabase fromDatabase(Database db) => AppDatabase._(db);

  Future<void> close() => database.close();
}


