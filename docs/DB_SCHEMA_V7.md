# MeAxis — Database Schema v7

**Файл**: `lib/data/app_database.dart`
**Версия**: 7
**Описание**: Объединённая схема Finance v6 + Focus v3 → MeAxis v7

---

## Обзор

MeAxis объединяет две БД в одну. Finance таблицы получают префикс `fin_`, Focus таблицы получают префикс `foc_`. Также добавляются общие таблицы для синхронизации и интеграций.

---

## Таблицы Finance (префикс `fin_`)

### 1. fin_accounts
```sql
CREATE TABLE fin_accounts (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  type TEXT NOT NULL,  -- cash, card, deposit, savings
  currency TEXT NOT NULL,
  balance_minor INTEGER NOT NULL,
  color TEXT,
  icon TEXT,
  is_archived INTEGER DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 2. fin_transactions
```sql
CREATE TABLE fin_transactions (
  id TEXT PRIMARY KEY,
  type TEXT NOT NULL,  -- income, expense, transfer
  amount_minor INTEGER NOT NULL,
  account_id TEXT NOT NULL REFERENCES fin_accounts(id),
  to_account_id TEXT REFERENCES fin_accounts(id),
  category_id TEXT REFERENCES fin_categories(id),
  member_id TEXT REFERENCES fin_members(id),
  date TEXT NOT NULL,
  note TEXT,
  tags TEXT,
  receipt_path TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 3. fin_categories
```sql
CREATE TABLE fin_categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  type TEXT NOT NULL,  -- income, expense
  color TEXT,
  icon TEXT,
  is_default INTEGER DEFAULT 0,
  is_archived INTEGER DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 4. fin_budgets
```sql
CREATE TABLE fin_budgets (
  id TEXT PRIMARY KEY,
  category_id TEXT REFERENCES fin_categories(id),
  period TEXT NOT NULL,  -- monthly, weekly
  period_key TEXT NOT NULL,  -- YYYY-MM, YYYY-WW
  limit_amount_minor INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 5. fin_recurring_payments
```sql
CREATE TABLE fin_recurring_payments (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  amount_minor INTEGER NOT NULL,
  account_id TEXT NOT NULL REFERENCES fin_accounts(id),
  category_id TEXT REFERENCES fin_categories(id),
  type TEXT NOT NULL,  -- income, expense
  frequency TEXT NOT NULL,  -- daily, weekly, monthly, yearly
  next_due_date TEXT NOT NULL,
  auto_post INTEGER DEFAULT 0,
  remind INTEGER DEFAULT 1,
  is_active INTEGER DEFAULT 1,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 6. fin_plan_items
```sql
CREATE TABLE fin_plan_items (
  id TEXT PRIMARY KEY,
  month_key TEXT NOT NULL,  -- YYYY-MM
  kind TEXT NOT NULL,  -- income, mandatory, categoryLimit, saving, reserve
  category_id TEXT REFERENCES fin_categories(id),
  member_id TEXT REFERENCES fin_members(id),
  planned_minor INTEGER NOT NULL,
  actual_minor INTEGER,
  sort_order INTEGER DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 7. fin_members
```sql
CREATE TABLE fin_members (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  role TEXT NOT NULL,  -- adult, child
  color TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 8. fin_loans
```sql
CREATE TABLE fin_loans (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  principal_minor INTEGER NOT NULL,
  annual_rate_percent REAL NOT NULL,
  term_months INTEGER NOT NULL,
  loan_type TEXT NOT NULL,  -- annuity, differentiated
  start_date TEXT NOT NULL,
  account_id TEXT NOT NULL REFERENCES fin_accounts(id),
  remaining_minor INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 9. fin_loan_payments
```sql
CREATE TABLE fin_loan_payments (
  id TEXT PRIMARY KEY,
  loan_id TEXT NOT NULL REFERENCES fin_loans(id),
  amount_minor INTEGER NOT NULL,
  date TEXT NOT NULL,
  note TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 10. fin_debts
```sql
CREATE TABLE fin_debts (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  amount_minor INTEGER NOT NULL,
  type TEXT NOT NULL,  -- owe, owed
  counterparty TEXT NOT NULL,
  due_date TEXT,
  is_paid INTEGER DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 11. fin_goals
```sql
CREATE TABLE fin_goals (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  target_minor INTEGER NOT NULL,
  current_minor INTEGER DEFAULT 0,
  deadline TEXT,
  account_id TEXT REFERENCES fin_accounts(id),
  auto_contribution_minor INTEGER DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 12. fin_category_rules
```sql
CREATE TABLE fin_category_rules (
  id TEXT PRIMARY KEY,
  keyword TEXT NOT NULL,
  category_id TEXT NOT NULL REFERENCES fin_categories(id),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
```

---

## Таблицы Focus (префикс `foc_`)

### 1. foc_tasks
```sql
CREATE TABLE foc_tasks (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT,
  status TEXT NOT NULL DEFAULT 'queue',  -- queue, inProgress, review, done
  priority INTEGER DEFAULT 1,  -- 0=low, 1=medium, 2=high, 3=urgent
  deadline INTEGER,  -- milliseconds UTC
  start_at INTEGER,
  all_day INTEGER DEFAULT 0,
  duration_minutes INTEGER,
  pinned INTEGER DEFAULT 0,
  archived INTEGER DEFAULT 0,
  project_id TEXT REFERENCES foc_projects(id),
  tags TEXT,
  
  -- Repeat rule
  repeat_frequency TEXT,  -- daily, weekdays, weekly, monthly, yearly, everyNDays, custom
  repeat_interval INTEGER,
  repeat_end_count INTEGER,
  repeat_end_date INTEGER,
  repeat_after_completion INTEGER DEFAULT 0,
  skip_occurrences TEXT,  -- JSON array of skipped dates
  
  -- Soft delete
  deleted_at INTEGER,
  
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  device_id TEXT
);
```

### 2. foc_subtasks
```sql
CREATE TABLE foc_subtasks (
  id TEXT PRIMARY KEY,
  task_id TEXT NOT NULL REFERENCES foc_tasks(id),
  title TEXT NOT NULL,
  is_done INTEGER DEFAULT 0,
  sort_order INTEGER DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 3. foc_projects
```sql
CREATE TABLE foc_projects (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  color_hex TEXT NOT NULL,
  icon TEXT,
  is_archived INTEGER DEFAULT 0,
  parent_id TEXT REFERENCES foc_projects(id),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 4. foc_tags
```sql
CREATE TABLE foc_tags (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  color_hex TEXT NOT NULL,
  is_archived INTEGER DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 5. foc_task_reminders
```sql
CREATE TABLE foc_task_reminders (
  id TEXT PRIMARY KEY,
  task_id TEXT NOT NULL REFERENCES foc_tasks(id),
  trigger_at INTEGER NOT NULL,  -- milliseconds UTC
  snoozed_until INTEGER,
  is_persistent INTEGER DEFAULT 0,
  kind TEXT DEFAULT 'due',  -- due, custom
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 6. foc_focus_sessions
```sql
CREATE TABLE foc_focus_sessions (
  id TEXT PRIMARY KEY,
  title TEXT,
  tag TEXT,
  duration_minutes INTEGER NOT NULL,
  break_minutes INTEGER DEFAULT 0,
  start_time INTEGER NOT NULL,  -- milliseconds UTC
  end_time INTEGER,
  note TEXT,
  task_id TEXT REFERENCES foc_tasks(id),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 7. foc_focus_goals
```sql
CREATE TABLE foc_focus_goals (
  id TEXT PRIMARY KEY,
  period TEXT NOT NULL,  -- day, week
  target_minutes INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 8. foc_habits
```sql
CREATE TABLE foc_habits (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  color_hex TEXT NOT NULL,
  is_archived INTEGER DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

---

## Общие таблицы (без префикса)

### 9. sync_state
```sql
CREATE TABLE sync_state (
  device_id TEXT PRIMARY KEY,
  cursor INTEGER DEFAULT 0,
  last_synced_at INTEGER,
  updated_at INTEGER NOT NULL
);
```

### 10. sync_outbox
```sql
CREATE TABLE sync_outbox (
  id TEXT PRIMARY KEY,
  table_name TEXT NOT NULL,
  row_id TEXT NOT NULL,
  operation TEXT NOT NULL,  -- insert, update, delete
  data TEXT NOT NULL,  -- JSON payload
  idempotency_key TEXT NOT NULL UNIQUE,
  created_at INTEGER NOT NULL,
  processed_at INTEGER
);
```

### 11. financial_task
```sql
CREATE TABLE financial_task (
  id TEXT PRIMARY KEY,
  task_id TEXT NOT NULL REFERENCES foc_tasks(id),
  amount_minor INTEGER NOT NULL,
  category_id TEXT REFERENCES fin_categories(id),
  account_id TEXT REFERENCES fin_accounts(id),
  is_paid INTEGER DEFAULT 0,
  transaction_id TEXT REFERENCES fin_transactions(id),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

### 12. unified_goal
```sql
CREATE TABLE unified_goal (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  type TEXT NOT NULL,  -- financial, task, mixed
  target_amount_minor INTEGER,
  current_amount_minor INTEGER DEFAULT 0,
  auto_contribution_minor INTEGER DEFAULT 0,
  project_id TEXT REFERENCES foc_projects(id),
  task_count_target INTEGER,
  task_count_current INTEGER DEFAULT 0,
  deadline INTEGER,  -- milliseconds UTC
  notes TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  completed_at INTEGER,
  deleted_at INTEGER,
  device_id TEXT
);
```

---

## Индексы для производительности

```sql
-- Finance
CREATE INDEX idx_fin_transactions_date ON fin_transactions(date);
CREATE INDEX idx_fin_transactions_account ON fin_transactions(account_id);
CREATE INDEX idx_fin_transactions_category ON fin_transactions(category_id);
CREATE INDEX idx_fin_budgets_period ON fin_budgets(period_key);
CREATE INDEX idx_fin_recurring_next_due ON fin_recurring_payments(next_due_date);
CREATE INDEX idx_fin_plan_month ON fin_plan_items(month_key);

-- Focus
CREATE INDEX idx_foc_tasks_deadline ON foc_tasks(deadline);
CREATE INDEX idx_foc_tasks_project ON foc_tasks(project_id);
CREATE INDEX idx_foc_subtasks_task ON foc_subtasks(task_id);
CREATE INDEX idx_foc_task_reminders_trigger ON foc_task_reminders(trigger_at);
CREATE INDEX idx_foc_focus_sessions_start ON foc_focus_sessions(start_time);

-- Integration
CREATE INDEX idx_financial_task_task ON financial_task(task_id);
CREATE INDEX idx_unified_goal_type ON unified_goal(type);
```

---

## Миграция: v6 (Finance) → v7 (MeAxis)

### Что изменилось:
1. **Переименование таблиц** (без потери данных)
   - `accounts` → `fin_accounts`
   - `transactions` → `fin_transactions`
   - ... (всего 12 таблиц)

2. **Добавлены sync-поля** (для всех таблиц, если их не было)
   - `device_id TEXT`
   - `deleted_at INTEGER`

3. **Созданы новые таблицы**
   - `financial_task`
   - `unified_goal`
   - `sync_state`
   - `sync_outbox`

### Скрипт миграции:
```dart
Future<void> migrateV6ToV7(Database db) async {
  await db.transaction((txn) async {
    // 1. Переименовать все таблицы
    await txn.execute('ALTER TABLE accounts RENAME TO fin_accounts;');
    // ... повторить для 12 таблиц
    
    // 2. Добавить sync-поля (если не было)
    await txn.execute('ALTER TABLE fin_accounts ADD COLUMN device_id TEXT;');
    await txn.execute('ALTER TABLE fin_accounts ADD COLUMN deleted_at INTEGER;');
    // ... повторить для всех
    
    // 3. Создать новые таблицы
    await txn.execute(CREATE TABLE financial_task...);
    // ...
  });
}
```

---

## Миграция: v3 (Focus) → v7 (MeAxis)

### Что изменилось:
1. **Переименование таблиц** (без потери данных)
   - `tasks` → `foc_tasks`
   - `subtasks` → `foc_subtasks`
   - ... (всего 8 таблиц)

2. **Добавлены sync-поля** (если их не было)
   - `device_id TEXT`
   - `updated_at INTEGER` (если не было)

3. **Перенос Hub в один DB** (Focus данные уже в SQLite, так что просто copy)

### Скрипт миграции:
```dart
Future<void> migrateV3ToV7(Database db) async {
  await db.transaction((txn) async {
    // 1. Переименовать таблицы
    await txn.execute('ALTER TABLE tasks RENAME TO foc_tasks;');
    // ... повторить для 8 таблиц
    
    // 2. Добавить sync-поля
    await txn.execute('ALTER TABLE foc_tasks ADD COLUMN device_id TEXT;');
    await txn.execute('ALTER TABLE foc_tasks ADD COLUMN updated_at INTEGER;');
    // ...
  });
}
```

---

## Тестирование миграций

### На реальных БД (ОБЯЗАТЕЛЬНО перед слиянием)

```dart
test('Migration v6 → v7 сохраняет все данные', () async {
  // 1. Создать старую БД (v6) с реальными данными
  final db = await openTestDatabase('finance_v6.db');
  
  // 2. Проверить кол-во записей в Finance v6
  final accountCount = (await db.query('accounts')).length;
  final transactionCount = (await db.query('transactions')).length;
  
  // 3. Запустить миграцию
  await migrateV6ToV7(db);
  
  // 4. Проверить, что данные не потерялись
  final finAccountCount = (await db.query('fin_accounts')).length;
  final finTransactionCount = (await db.query('fin_transactions')).length;
  
  expect(finAccountCount, equals(accountCount));
  expect(finTransactionCount, equals(transactionCount));
});
```

---

## Требования к новым моделям

### Все модели должны иметь:
1. **UUID v4 для новых записей** — `newId()` метод
2. **sync-поля**: `created_at`, `updated_at`, `deleted_at`, `device_id`
3. **copyWith с sentinel pattern** — для обновления полей
4. **toMap/fromMap** — для SQLite
5. **Бэкап-готовность** — легко сериализуется в JSON

Пример:
```dart
class Account {
  final String id;
  final String name;
  final String type;
  // ... поля
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? deviceId;
  
  String toJson() => jsonEncode({
    'id': id,
    'name': name,
    // ...
  });
  
  static Account fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id'] as String,
      name: json['name'] as String,
      // ...
    );
  }
}
```

---

## ВАЖНО!

### ⚠️ Критичные проверки перед слиянием:

1. [ ] Миграция v6→v7 тестирована на реальных БД Finance
2. [ ] Миграция v3→v7 тестирована на реальных БД Focus
3. [ ] Данные не теряются (SELECT COUNT перед/после)
4. [ ] Индексы созданы (performance)
5. [ ] Удаление старых таблиц и миграций после перехода на v7 (cleanup)

---

## Как использовать эту документацию

1. **Разработчик**: Читает схему, понимает структуру таблиц
2. **При изменении БД**: Соответствует этому стандарту (sync-поля, UUID и т.д.)
3. **Тестирование**: Использует тесты миграции из этого документа
4. **Аудит**: Проверяет, что все таблицы имеют правильную структуру