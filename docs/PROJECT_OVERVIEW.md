# MeAxis — Complete Project Overview

> Offline-first personal finance + tasks/time app. Package `com.meaxis.app`, v0.4.53+68 (9 Nov 2026).

## 1. What MeAxis is
MeAxis unifies two modules in **one SQLite DB v10**:
- **Focus** — tasks (kanban), projects, tags, habits, Pomodoro timer, sessions, statistics
- **Finance** — accounts, transactions, budgets, recurring payments, loans, debts, goals, reports, monthly plan
- Linked entities: `financial_task` (Focus task ↔ amount), `unified_goal` (money + tasks mixed).

No cloud. Free tier includes core features; a **buyout buy** (one-time payment, Yandex.Kassa RU) unlocks premium gates.

## 2. Stack
- Flutter 3.47 / Dart 3.13, Cupertino UI only, Provider state
- SQLite (`sqflite_common_ffi`, v10 schema; `fin_*`/`foc_*` + shared tables; soft-delete)
- Ed25519 licensing with 30-day demo trial
- `crypto`/`encrypt` (AES-256) for snapshots
- `flutter_blue_plus`, `multicast_dns` (LAN), `web_socket_channel` for transports
- `share_plus`, `file_picker`, `home_widget` (Android widgets)
- `local_auth`, `flutter_local_notifications`, `workmanager`, `intl`, `csv`
- Quick NLP: `hors` (`TaskPhraseParser`)

## 3. Navigation (5 tabs)
| # | Tab | Key screen | Purpose |
|---|-----|------------|---------|
| 1 | Главная | `MeAxisDashboardScreen` | Aggregator: balance, today's tasks, reminders, goals, upcoming payments |
| 2 | Задачи | `TasksScreen` | Kanban: Today / Overdue / NoDue / Tomorrow / Routines |
| 3 | Финансы | `FinanceHomeScreen` | Accounts, free balance, quick ops, budgets |
| 4 | Итоги | `InsightsScreen` | Analytics: income/expense, period compare, charts |
| 5 | Ещё | `MeAxisMoreScreen` | Settings, projects, tags, lists, requests, premium |

Wide screen (≥700px) → vertical sidebar. App shell lives in `lib/app/root_shell.dart`.

## 4. Financial model (key algorithms)
- `BudgetCalculator.calculate` — MonthlyPlanSummary (income/outflow/categories/savings/reserve/free)
- `BudgetCalculator.canSpendPerDay` — daily limit based on free balance / days left
- `BudgetCalculator.isSurvivalMode` — when free < mandatory until month-end
- `FreeBalanceCalculator` — balance + expected income − mandatory to EOM
- `DashboardAggregator` — composes `DashboardSnapshot` (balance, tasks, payments, goals, reminders incl. financial)
- `SmartReminderService` — creates Focus tasks/budgets for recurring + budget-only + at-risk goals

Numeric: minor units only; formatting with thousand separators and `₽`.

## 5. Modules & screens

### Tasks
- Kanban boards, sub-tasks, projects, tags, habit tracker (daily/weekly/monthly increments), today timeline, Pomodoro timer, sessions, snooze/repeat
- Quick entry parsing («Обед 350» → transaction), ≤3 taps
- Empty states + onboarding highlights

### Finance
- Accounts (cash/card/savings, multi-currency conversion)
- Categories (default 14 + custom, types expense/income, color+icon)
- Transactions cleared; balance recomputed
- Budgets (by category, copy from last month, spent vs planned)
- Recurring payments (daily/weekly/monthly/yearly, remind, auto-post)
- Loans (annuity/differentiated) + loan payments
- Debts (debtor/interest/payment history)
- Goals (money + mixed) with monthly contribution, progress, pause
- Plan items (income/mandatory/categoryLimit/saving/reserve)
- Members (family, scope filtering)
- CSV import with column mapping + normalize
- CSV export

### Analytics (Insights)
- Period slices, income vs expense, by category, by tag, budget heatmap, goal risks

### Integrations
- Home widgets: `widget_title`, `widget_progress`, `widget_subtitle`, 1×1 `widget_1x1_amount` (canSpendPerDay)
- Notifications: daily, task deadline, recurring payment
- DND, exact alarms, permissions health screen
- Auto-backup (weekly ×3 + emergency + validate)
- Error log (local file) + "Export diagnostic log"
- License activation via key, Yandex.Kassa paywall (demo 30 days)

### Sync (multi-transport)
- `SyncTransport` interface (file, bluetooth, lan, yandexDisk)
- File snapshot (AES-256, share sheet)
- Bluetooth sync screen (BLE GATT, chunked)
- LAN sync screen (UDP discovery + TCP transfer)
- AutoSyncService: priority order (LAN → BT → Yandex → file) + UI settings
- Self-hosted sync: TECNO sync coordinator + outbox + LWW resolver

### Onboarding
- 4 info pages + app mode (solo/family/focus) + identity step + skip all
- Quick setup later

## 6. Core modules index
- `lib/core/licensing/{license_service, premium_gate, paywall}` — buyout + trials
- `lib/core/dashboard/{dashboard_aggregator, smart_reminder_service}` — home digest
- `lib/core/sync/*` — transports + orchestrator
- `lib/core/budget_calculator.dart`, `lib/core/*.dart` — loan, recurring schedule, rule helpers, task parser
- `lib/core/widget_service.dart` — Android home widget pusher
- `lib/core/auto_backup_service.dart`, `lib/core/error_log_service.dart`
- `lib/core/dnd_service.dart`, `lib/core/exact_alarm_service.dart`, `lib/core/battery_optimization_service.dart`

## 7. Localization (T4.3 in progress)
- Infrastructure: `l10n.yaml`, `lib/l10n/app_ru.arb`, `app_en.arb`, generated `AppLocalizations`
- 180+ keys in each; one real migration complete: `share_snapshot_screen.dart`
- Settings: language switch (RU/EN/System)
- Full 2000-string migration deferred until publish-stage sprint

## 8. Build state
- Latest: `0.4.53+68`, tag = `master` (commit `8ba25f0`)
- Tests: **53/53 passed** (golden 31/31)
- Analyze: 0 errors, 0 warnings, info-level only
- APK last built: 0.4.52+67, 74 150 465 B, sha256 `f2d43eb09f2813aeb145df111893a4bd792bc180d1bacec0af1b21ea01837117`
- Update server (VPS, `kzvk.212-19-134-251.sslip.io:8443`) published versionCode 67
- TECNO secondary/phone server: `http://192.168.1.112:8080`

## 9. Documentation map (consolidated)
- `docs/PROJECT_RULES.md` — engineering/product rules
- `docs/PROJECT_OVERVIEW.md` — this file
- `docs/PROJECT_BACKLOG.md` — outstanding work
- `docs/ROADMAP_PLAN_V1.md` — living roadmap (per-task status)
- `docs/CHANGELOG.md` — release notes per version
- `docs/BUILD_STATE.md` — build artifacts, hashes, device checks
- `docs/privacy_policy.md`, `store_listing_ru.md`, `store_listing_en.md`, `SCREENSHOT_PLAN.md` — publish-stage assets
- `docs/DB_SCHEMA_V8.md`, `LICENSING.md`, `RELEASE_CHECKLIST.md`, newer tasks tagged in commits

## 10. Where everything lives
- Entry point: `lib/main.dart` (Widget binding, db, stores, license, sync)
- Providers via `MultiProvider` in `lib/app/app.dart`
- Shell navigation: `lib/app/root_shell.dart`
- UI common: `lib/app/ui.dart`, `lib/app/theme/app_theme.dart`
- Screens: `lib/features/<module>/`
- Stores/models: `lib/state`, `lib/data/models`, `lib/data/repositories`
- Tests: `test/` (5 files + golden + parser `test/task_phrase_parser_test.dart`)