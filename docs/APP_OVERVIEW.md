# MeAxis — полное описание приложения

**Репозиторий:** git@github.com:523uran523/MeAxis.git
**Version:** 0.4.25+40
**База данных:** Schema v8 (SQLite, локальная)
**Структура:** Flutter / Dart + Provider + Cupertino UI (Russian UI)

---

## 1. Что такое MeAxis

MeAxis — offline-first мобильное/десктопное приложение, объединяющее
модуль **Focus** (задачи, канбан, фокус-таймер, привычки, статистика)
и модуль **Finance** (счета, операции, бюджеты, регулярные платежи,
кредиты, долги, цели, отчёты). Оба модуля живут в **одной БД v8**
с namespace'ами: таблицы `fin_*` для финансов, `foc_*` для задач, общие
`financial_task`, `unified_goal`, `sync_state`, `sync_outbox`.

---

## 2. Технологический стек

- Flutter / Dart, Cupertino UI, Provider для состояния.
- SQLite через `sqflite_common_ffi` (FFI-бэкенд, гарантированный FTS5).
- `flutter_local_notifications` (напоминания), `workmanager` (автобэкап),
  `shared_preferences` (настройки, демо, лицензия).
- `cryptography` (Ed25519) для лицензий.
- Yandex Disk интеграция (синхронизация/бэкап).
- `home_widget` для виджета рабочего стола.
- `hors` для NLP-парсинга задач на русском языке.

---

## 3. Структура проекта (lib)

```
lib/
├── main.dart                      # Точка входа
├── app/
│   ├── app.dart                   # MeAxisApp (...'
│   ├── root_shell.dart            # 5-вкладочный шел
│   ├── ui.dart                    # Общие виджеты
│   └── theme/app_theme.dart        # Цветовая схема
├── core/
│   ├── licensing/                  # Лицензии/демо
│   ├── dashboard/                  # Агрегор главной
│   ├── calculators/                # Free balance, etc
│   ├── sync_*                      # Yandex sync
│   ├── yandex/                     # Yandex Disk
│   ├── reminder_service.dart
│   ├── task_reminder_service.dart
│   ├── smart_reminder_service.dart
│   ├── widget_service.dart
│   ├── auto_backup_service.dart, backup_service.dart
│   └── utils/, currency.dart, ...
├── data/
│   ├── app_database.dart           # Единая БД v8
│   ├── schema/                     # finance_schema, focus_schema, shared_schema
│   ├── migrations/                 # Rename/convert migrations, Focus import
│   ├── models/                     # Все модели (17+)
│   ├── repositories/                # 17 репозиториев
│   └── focus_tables, shared_tables # Adapter-compat
├── state/
│   ├── finance_store.dart          # Finance
│   ├── focus_store.dart            # Focus
│   ├── focus_store_today.dart       # Exts
│   ├── finance_store_methods.dart # Extensions
│   └── settings_controller.dart  # Настройки
└── features/
    ├── meaxis/                     # Dashboard, more, unified screens
    ├── finance/{home,overview,quick_entry,...}
    ├── focus/{today,tasks,inbox,review,management,...}
    ├── accounts/ budgets/ categories/ goals/ loans/ members/ monthly_plan/
    ├── recurring/ reports/ settings/ transactions/ lock/ ...
    └── licensing/                  # Licensing + Paywall
```

Полный список файлов (2 sắp лини) — `find lib -name *.dart`.

---

## 4. База данных Schema v8

### Namespaces
| Prefix  | Модуль | Таблицы |
|---|---|---|
| `fin_*` | Finance | accounts, categories, transactions, budgets, recurring_payments, plan_items, members, loans, loan_payments, debts, goals |
| `foc_*` | Focus | projects, tasks, subtasks, tags, task_tags, task_reminders, sessions, focus_goals, reminder_log, habits, habit_checkins, tasks_fts |
| shared | MeAxis | sync_state, sync_outbox, financial_task, unified_goal |

### Ключевые соглашения
- Все записи carry `created_at`, `updated_at`, `deleted_at`, `device_id`.
- Soft-delete по умолчанию.
- Деньги только целые (`minor` = cents/kopecks).
- Даты: Finance — epoch ms; Focus — UTC epoch ms; unified_goal.deadline — ISO-8601 string.
- Sync conflict resolution: last-write-wins по `updated_at`, при равенстве — `device_id` tie-break.

### financial_task (shared)
Связь "задача Focus ↔ сумма денег":
```
id, task_id, amount_minor, category_id, account_id,
is_paid, transaction_id, created_at, updated_at, deleted_at, device_id
```

### unified_goal (shared)
Цель, которая может отслеживать деньги ИЛИ задачи:
```
id, title, type ('financial'|'task'|'mixed'),
target_amount_minor, current_amount_minor, ...
```

### Миграции
- `migrateFinanceV6ToMeAxisV7`: in-place rename 11 таблиц.
- `migrateFocusV3ToMeAxisV7`: rename Focus → `foc_*`, разрешает коллизию `goals` → `foc_focus_goals`.
- `LegacyFocusImporter.importIfPresent`: один раз копирует данные из стороннего `focus.db`, массив `focus_import_done`.
- `repairLegacyTableNames`: repairs tables at each open (idempotent).

---

## 5. Ключевые состояния (Stores)

**`FinanceStore`** (`state/finance_store.dart`):
- Хранит: accounts, categories, transactions, budgets, recurring, members, loans, loan_payments, debts, goals, planItems.
- Методы: addTransaction, addAccount, payRecurring, addGoal, etc.
- Free balance: `int getFreeBalanceForToday()` (из `finance_store_methods.dart`)
- Настройки period (selectedMonthKey).

**`FocusStore`** (`state/focus_store.dart`):
- Хранит: sessions, goals (focus_goals), tasks, subtasks, tags, projects, taskReminders, habits, habitCheckins, taskTagIds.
- Методы: createTask, updateTask, deleteTask, restoreTask, archiveTask, moveTaskStatus, reorder, createProject, renameProject, deleteProject, createHabit, toggleHabitCheckin, addTaskReminder, etc.
- Дневные/занеделные getters: `todaysTasks`, `overdueTasks`, `noDueDateTasks`, `tomorrowTasks`, `todayRoutines`.
- `searchTasks`/`searchTasksSync`.
- Без треска: `_rebuildFtsIndex` + `_syncFtsTask` сохраняют FTS-индекс в `foc_tasks_fts`.

**`SettingsController`** (shared preferences): тема, интерфейс, лок, бэкап, синк, reminders, pending quick-add,许可.

---

## 6. Архитектура UI — 5 вкладок (root_shell.dart)

| # | Tab icon | Screen | Module |
|---|----------|--------|--------|
| 1 | house_alt | `meaxis_dashboard_screen.dart` | Unified home |
| 2 | checkmark_square | `focus/today/today_screen.dart` | Today (timer) |
| 3 | creditcard | `finance/home/finance_home_screen.dart` | Finance hub |
| 4 | chart_bar | `meaxis/insights_screen.dart` | Аналитика |
| 5 | ellipsis_circle | `meaxis/meaxis_more_screen.dart` | More |

На широком экране (≥700) — sidebar вместо tabBar.

---

## 7. Home — реальная агрегация

`core/dashboard/dashboard_aggregator.dart`:
- `DashboardSnapshot`:
  - balances: total, free, monthIncome, monthExpense, monthNet
  - today tasks + optional linked budgets (financial_task)
  - focus minutes today, sessions today, streak, progress vs daily goal
  - unpaid budgets count/sum
  - upcoming recurring payments (next 7 days)
  - goals, reminders
- SmartReminderService (8 правил): recurring → task + budget; weekly budget overload; goal at risk; overdue tasks.
  - Idempotency через markers в description (`[meaxis:rec:id=…;due=…]`)

---

## 8. Лицензирование & Premium

- **Package**: `cryptography` (Ed25519).
- **Инструмент**: `tool/license_tool.dart` (generate / sign / verify) — хранит ключи в `../MeAxis-license-keys` (вне репо).
- **Service** (`lib/core/licensing/license_service.dart`):
  - 30‑дневный демо от первого запуска
  - локальный Ed25519-verify
  - clock rollback defense (`license_last_seen_at`)
  - states: `demo`, `demoExpired`, `premium`, `premiumExpired`
  - debug bypass (`debugUnlock`)
- **UI** (`license_screen.dart`) + `PremiumGate` (inline paywall + push to buy).
- Limits Free tier в `tier_limits.dart` используют в UI-гардах.
- Публичный ключ embedded как const (`defaultPublicKeyBase64`).

---

## 9. Важные дополнительные модули

- `features/focus/today/` — таймер, TodayTimeline
- `features/focus/tasks/task_detail_screen.dart` — полная карточка (проект, приоритет, дедлайн, теги, подзадачи, повторения endAt/endCount, фокус-время, архив, дублирование)
- `features/meaxis/financial_tasks_screen.dart` — budgets linked to tasks
- `features/meaxis/unified_goals_screen.dart` — смешанные цели
- `features/focus/inbox/inbox_screen.dart` — быстрый захват ≤3 касания
- `features/reports/reports_screen.dart`, `yearly_overview_screen.dart`
- `features/focus/history/history_screen.dart`, `focus/stats/stats_screen.dart`
- `features/focus/review/review_screen.dart`
- `features/lock/lock_screen.dart`, `quick_entry/`, `monthly_plan/`

---

## 10. Настройки

- Приложение: тема, интерфейс (simple/standard/advanced), лок, бэкап, Яндекс, синк, напоминания, pending quick-add, currency, category rules, family passphrase, license, onboarding.
- Фокус: settings_screen (focus-specific) — таймер, напоминания, export CSV, clear data.
- Напоминания: `reminder_service.dart`, `task_reminder_service.dart`, `reminder_diagnostics_screen.dart`.

---

## 11. Тесты

- `finance_free_balance_test.dart` (4) — формула свободного баланса
- `migrations_test.dart` (4) — Finance v6→v8, idempotency, Focus v3→v8 + goals collision, standalone focus.db import + FTS rebuild
- `smart_reminder_dashboard_test.dart` (9) — linkage/idempotency/budget overload/goal risk/overdue tasks/dashboard/budget-only_ft
- `license_service_test.dart` (17) — демо counter, expiry, clock rollback, unlock, activation, malformed/tampered/wrong/expired/future, persist, deactivate, refresh, payload parsing
- `premium_gate_test.dart` (3) — demo/premium gating widget
- Итого: 36 тестов, all passing.

---

## 12. Что делали и куда делись старые проекты

- Полные source для Finance и Focus теперь под `MeAxis/OLD/Finance` и `MeAxis/OLD/Focus` (gitignored `OLD/`).
- Внешние репозитории GitHub (Finance/Focus) можно архивировать/удалять после того, как вы скопировали db-backups ваших пользователей.
- `docs/DB_SCHEMA_V8.md`, `docs/LICENSING.md`, `docs/RELEASE_CHECKLIST.md`, `docs/ROADMAP_REMAINING.md`.

## 13. Что **ещё остаётся** (по plan/audit)

Подраздел «ЧТО ДОЕЛОВАТЬ по планам» → см. `docs/ROADMAP_REMAINING.md`.

### P0 — блокирует релиз (вручную / не в этой среде)
1. **Подпись реального релиза** — генерация keystore, key.properties (шаблон есть), applicationId final check. (вне устройства)
2. **Android-виджет** — Kotlin+layout+manifest уже есть, но не проверен на устройстве (проверить после установки).
3. **Тест на устройстве** — Android 13+ Permissions, DND, точные alarm, workmanager, widget, timers; на TECNO AE11 (1246.. )
4. **Юридические тексты** — placeholder'ы из `docs/PRIVACY.md`; для стора нужны настоящие тексты.
5. **Paywall/оплата** — UI готов; реальные биллинг-связи нужно обеспечить через сайт.

### P1 — функциональные пробелы
1. **Массовые действия + undo** (addTag/assign) в канбане (сейчас есть `_runMassAction` partial).
2. **Полный CRUD проектов/тегов** UI: иконки, цвет, архив, merge.
3. **Повторения**: UI for `endAt`/`endCount` (парсер поддерживает, UI частично).
4. **Пропущенные напоминания**: экран восстановления (часть `reminder_diagnostics_screen.dart`).
5. **Режимы интерфейса** — enum определён, selector добавлен; UI-зависание от режима — partially implemented.
6. **Accessibility** — `Semantics`-метки, TalkBack, крупный шрифт, контраст. (almost none currently)
7. **Итоги**: комбинированные графики и сравнение—all done except deeper charts.
8. **Финансовый календарь, import выписок банков** — идеи после релиза.
9. **Cloud sync** с Yandex — есть транспорт/LWW; e2e не тестировался.

### P2 — стратегия
1. **iOS** — платформа не создана.
2. **Скриншоты, listing, changelog**.
3. **Холодный старт <1.5 с**, размер APK (уже 66/196 МБ).
4. **Crash reporting** (после ревью privacy).

## Заключение
- Слияние (merge) полностью **закрыто**.
- Код — **analyzable & tested**, APK/Web сборка готова.
- Отправка приложения клиентам: используйте APK (66 МБ release) или web (5.6 MB).
- Когда будут устройства: пройдите чек‑лист из `RELEASE_CHECKLIST.md`.

---

*Сгенерировано на основе проверок 29-30 октября 2026.*
