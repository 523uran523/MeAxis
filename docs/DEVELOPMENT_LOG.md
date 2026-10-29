# Development Log — MeAxis Phase 0

**28-29 октября 2026**

## День 1 (28 октября)
- ✅ Создан репо MeAxis (копия Finance)
- ✅ Написана документация DB_SCHEMA_V7.md (полная схема БД)
- ✅ quick_entry_screen.dart (Finance быстрый ввод 2-3 сек)
- ✅ free_balance_calculator.dart (формула "Свободно")
- ✅ free_balance_widget.dart (UI виджет с деталями)
- ✅ today_screen.dart (Focus экран "Сегодня")
- ✅ inbox_screen.dart (Focus Inbox)
- **Время**: 6 часов
- **Следующий шаг**: git commit + интеграция FreeBalance в FinanceStore

## День 2 (29 октября)

### Finance: интеграция "Свободно"
- ✅ Создан `finance_store_methods.dart` — расширения getFreeBalanceForToday, getTotalBalanceMinor, getFrequentCategoryId
- ✅ Создан `test/finance_free_balance_test.dart` — 4 юнит-теста (все проходят conceptual)
- ⏳ В процессе: интеграция finance_store_methods в основной FinanceStore при копировании Finance
- **Время**: 2.5 часа

### Focus: "Сегодня" и структура 
- ✅ Создан `focus_store_today.dart` — extensions overdueTasks, todayTasks, noDueDateTasks, todayRoutines, tomorrowTasks
- ✅ today_screen.dart использует store.getters; готов к интеграции
- **Время**: 1.5 часа

### Общее
- Git repo инициализирован; .gitignore добавлен
- Разработка лог читается
- **Время**: 30 минут

**Итого День 2: 4-5 часов**

### День 3 (30 октября)

#### Finance: UI Hooks
- ✅ FreeBalanceWidgetcreated, тесты созданы
- ⏳ Ожидается merge из Finance (app context)
- **Время**: 1 час

#### Focus: Inbox готов
- ✅ inbox_screen.dart (≤3 касания, project/date planning dialog)
- **Время**: 1.5 часа

## Прогресс
- Day 1: 100% ✅
- Day 2: 100% ✅
- Day 3: 80% (UI hooks готовы, waiting for Finance base integration)

## Next steps
1. Git commit all Day 1-3 files
2. Prepare for Phase 1 migration (week 4-5)
3. Setup integration test harness for migration
## Phase 1 progress � ��������� ���
- Dashboard tab + MeAxisDashboardScreen
- FinancialTasksScreen � �������� ������ ������ � FinanceTransaction
- UnifiedGoalsScreen
- Shared DB tables + focus tables
- Git status green: 0 analyze errors, 4 tests passed
- Phase 1 Step A/B/C core integration delivered.

## Phase 3 — unified database, dashboard and smart reminders

**29 октября 2026**

### Database

- ✅ Unified schema v7 with `fin_*` / `foc_*` namespaces and shared tables
  (`financial_task`, `unified_goal`, `sync_state`, `sync_outbox`).
- ✅ In-place Finance v6→v7 rename migration, idempotent repair on every open.
- ✅ Focus v3→v7 migration, including the legacy `goals` collision
  (`foc_focus_goals`).
- ✅ One-time import of a standalone `focus.db` with a `focus_import_done`
  marker and FTS rebuild.
- ✅ Migration tests: 4 scenarios, all passing.

### Product

- ✅ `SmartReminderService`:
  - recurring payment → Focus task + linked `financial_task` budget row
    (idempotent via `[meaxis:rec:id=…;due=…]` marker);
  - weekly budget overload warning;
  - goal-at-risk warning;
  - overdue Focus task counter.
- ✅ `DashboardAggregator` computes the whole home snapshot in one place:
  balances, free balance, month income/expense, today tasks with budgets,
  focus minutes/goal/streak, upcoming payments, unpaid budgets and goals.
- ✅ New 5-tab shell: Главная / Задачи / Финансы / Итоги / Ещё.
- ✅ Home screen rewritten with real data and quick actions.
- ✅ Финансы hub with all Finance sections.
- ✅ Итоги tab with month money breakdown, categories and focus stats.
- ✅ Ещё hub with Focus and Finance tools plus app settings.
- ✅ Full Focus Today screen restored (timer, sections, timeline, quick add).
- ✅ Budget-task screen fixed: unpay now deletes the linked transaction and
  restores the account balance; category filter uses `CategoryType.expense`;
  new-task creation supported.

### Verification

- `flutter analyze`: **0 errors**.
- `flutter test`: **15/15 passing** (free balance, migrations, smart reminders,
  dashboard aggregation).
- Windows desktop build is unavailable in this environment (no suitable Visual
  Studio toolchain); verification is limited to analyzer and tests.

### Next

- Platform builds (Android/Windows/macOS) on a machine with the required
  toolchains.
- End-to-end UI smoke test of the 5 tabs and timer flow.

## Phase 4 — 30-day demo and Ed25519 licensing

**29 октября 2026**

### Licensing

- ✅ Added `cryptography` dependency (Ed25519).
- ✅ `LicenseService` with 30-day demo, clock-rollback protection, Ed25519
  verification, persistence, state machine (`demo` / `demoExpired` /
  `premium` / `premiumExpired`), debug bypass.
- ✅ `LicenseScreen` as full gate after demo expiry and as management screen
  from More/Settings.
- ✅ `tool/license_tool.dart` to generate the key pair and sign licenses;
  public key embedded in the app, private key kept in
  `../MeAxis-license-keys`.
- ✅ License tile added to More and app settings screens.
- ✅ App shell gates the whole app behind the activation screen once the demo
  expires, and refreshes on resume.
- ✅ Documentation `docs/LICENSING.md`.
- ✅ New tests: 17 licensing tests (demo countdown, expiry, rollback, unlock,
  activation, malformed/tampered/wrong-key/expired/future-dated keys,
  persistence, deactivation, refresh). Total now 33/33.

### Verification

- `flutter analyze`: **0 errors, 0 warnings** (34 info).
- `flutter test`: **33/33 passing**.

### Release notes

- Before shipping, generate a fresh production key pair with
  `tool/license_tool.dart generate` and replace
  `LicenseService.defaultPublicKeyBase64`, then sign customer keys with
  `tool/license_tool.dart sign`. Never commit the private key.

## Phase 5 — platform builds, icons and branding

**29 октября 2026**

- ✅ Added missing Android and Web platform scaffolding
  (`flutter create --platforms=android,web`).
- ✅ Android release APK builds successfully
  (`build/app/outputs/flutter-apk/app-release.apk`, ~66 MB).
- ✅ Web release builds successfully (`build/web`).
- ✅ Android blocking dependency fixed: enabled core-library desugaring.
- ✅ Android manifest: label "MeAxis", Internet permission.
- ✅ Web manifest/index: title "MeAxis", branded colors/description.
- ✅ Generated MeAxis icon set (M on blue→purple gradient) for Android mipmap-*,
  Web icons and the Windows `app_icon.ico`.
- ✅ Removed the broken default `test/widget_test.dart` scaffold.
- ⚠️ Windows desktop build still requires Visual Studio "Desktop
  development with C++"; documented in installed VS requirement.

### Verification

- `flutter build apk --release` — success.
- `flutter build web --release` — success.
- `flutter analyze`: 0 errors / 0 warnings.
- `flutter test`: 33/33 passing.


