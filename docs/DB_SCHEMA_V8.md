# MeAxis DB Schema v8

Unified local-first SQLite schema for the merged Finance + Focus app.
Database version: **8** (adds `member_id` to `foc_tasks`).

Migration note: databases created before schema v8 receive
`ALTER TABLE foc_tasks ADD COLUMN member_id TEXT` on upgrade.

## Namespaces

| Prefix | Module | Tables |
| --- | --- | --- |
| `fin_*` | Finance | `fin_accounts`, `fin_categories`, `fin_transactions`, `fin_budgets`, `fin_recurring_payments`, `fin_members`, `fin_plan_items`, `fin_loans`, `fin_loan_payments`, `fin_debts`, `fin_goals` |
| `foc_*` | Focus | `foc_projects`, `foc_tasks`, `foc_subtasks`, `foc_tags`, `foc_task_tags`, `foc_task_reminders`, `foc_sessions`, `foc_focus_goals`, `foc_reminder_log`, `foc_habits`, `foc_habit_checkins`, `foc_tasks_fts` |
| shared | MeAxis | `sync_state`, `sync_outbox`, `financial_task`, `unified_goal` |

`foc_focus_goals` exists because legacy Focus used `goals` for daily/weekly
minute targets while legacy Finance used `goals` for savings goals. Finance
keeps `fin_goals`; Focus targets live in `foc_focus_goals`.

## Conventions

- All records carry `created_at`, `updated_at`, `deleted_at`, `device_id`
  where the module supports sync. Soft delete is the default.
- Money is always an integer number of minor units (kopecks/cents).
- Finance dates are epoch milliseconds.
- Focus timestamps are UTC epoch milliseconds; calendar strings are normalized
  in UTC. `unified_goal.deadline` is stored as an ISO-8601 string.
- Sync conflict resolution is last-write-wins on `updated_at`, with a
  deterministic `device_id` tie-break.
- Finance backup JSON keys and sync entity keys remain unprefixed on purpose.
  Only database table names use the `fin_*` / `foc_*` namespaces.

## Shared tables

### `financial_task`

Links a Focus task to a money amount.

```
id TEXT PRIMARY KEY
task_id TEXT                       -- foc_tasks.id (nullable: standalone budget)
amount_minor INTEGER NOT NULL
category_id TEXT
account_id TEXT
is_paid INTEGER NOT NULL DEFAULT 0
transaction_id TEXT                -- fin_transactions.id after payment
created_at INTEGER NOT NULL
updated_at INTEGER NOT NULL
deleted_at INTEGER
device_id TEXT
```

Index: `idx_financial_task_task(task_id)`.

### `unified_goal`

A goal that can track money, tasks, or both.

```
id TEXT PRIMARY KEY
title TEXT NOT NULL
type TEXT NOT NULL                 -- financial | task | mixed
target_amount_minor INTEGER
current_amount_minor INTEGER NOT NULL DEFAULT 0
auto_contribution_minor INTEGER NOT NULL DEFAULT 0
project_id TEXT
task_count_target INTEGER
task_count_current INTEGER NOT NULL DEFAULT 0
deadline TEXT
notes TEXT
created_at INTEGER NOT NULL
updated_at INTEGER NOT NULL
completed_at INTEGER
deleted_at INTEGER
device_id TEXT
```

Index: `idx_unified_goal_type(type)`.

### `sync_state`

Key/value state used by migrations and sync bookkeeping.

```
key TEXT PRIMARY KEY
value TEXT NOT NULL
updated_at INTEGER NOT NULL
```

### `sync_outbox`

Local queue of changes waiting to be pushed.

```
id TEXT PRIMARY KEY
entity_type TEXT NOT NULL
entity_id TEXT NOT NULL
operation TEXT NOT NULL
payload_json TEXT
idempotency_key TEXT NOT NULL UNIQUE
created_at INTEGER NOT NULL
attempts INTEGER NOT NULL DEFAULT 0
last_error TEXT
```

Index: `idx_sync_outbox_created(created_at)`.

## Migrations

### Finance v6 → v7

`migrateFinanceV6ToMeAxisV7` renames every legacy Finance table in place:

```
accounts            -> fin_accounts
categories          -> fin_categories
transactions        -> fin_transactions
budgets             -> fin_budgets
recurring_payments  -> fin_recurring_payments
plan_items          -> fin_plan_items
members             -> fin_members
loans               -> fin_loans
loan_payments       -> fin_loan_payments
debts               -> fin_debts
goals               -> fin_goals
```

It also adds missing v7 columns (`receipt_path`, `device_id`, etc.) and is
idempotent: running it twice is safe.

### Focus v3 → v7

`migrateFocusV3ToMeAxisV7` renames legacy Focus tables to `foc_*`, resolves the
`goals` collision into `foc_focus_goals`, rebuilds `foc_tasks_fts`, and skips
tables that are already namespaced.

### Standalone `focus.db` import

On open, `LegacyFocusImporter.importIfPresent` looks for a sibling
`focus.db` in the application support directory. If found and the
`focus_import_done` marker is absent from `sync_state`, it copies all Focus
tables into the unified database once and writes the marker. A second run is a
no-op.

### Repair on open

`AppDatabase.onOpen` always runs:

1. `repairLegacyTableNames` (both namespace migrations),
2. `createSharedSchema` (idempotent `CREATE TABLE IF NOT EXISTS`).

This repairs development databases created at version 7 before the namespace
split landed without bumping the schema version.

## Tests

- `test/migrations_test.dart` — Finance v6→v7, idempotency, co-located Focus
  migration + `goals` collision, standalone `focus.db` import + FTS rebuild.
- `test/smart_reminder_dashboard_test.dart` — recurring-payment task/budget
  linkage, idempotency, weekly budget overload, goal-at-risk, overdue tasks,
  dashboard aggregation.
- `test/finance_free_balance_test.dart` — free-balance formula and plan data.

- `foc_tasks.member_id` optionally links a Focus task to a family member.
