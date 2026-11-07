# MeAxis — полная документация

**Версия:** 0.4.34+49 | **Дата:** 6 ноября 2026
**Стек:** Flutter/Dart, Provider, Cupertino UI, SQLite (sqflite_common_ffi), Ed25519 лицензии
**Пакет:** com.meaxis.app | **Min SDK:** 24 (Android 7) / **Target SDK:** 36

---

## 1. Что такое MeAxis

MeAxis — offline-first приложение для личного финансового и продуктивного планирования, объединяющее два модуля в **одной БД v10** (SQLite):

- **Focus** — задачи, проекты, теги, привычки, фокус-таймер, статистика, канбан
- **Finance** — счета, операции, бюджеты, регулярные платежи, кредиты, долги, цели, отчёты

Оба модуля связаны: задачи могут иметь финансовые привязки (бюджеты), цели могут быть смешанными (деньги + задачи). Приложение полностью локально — данные не покидают устройство, кроме явного бэкапа на Яндекс.Диск или self-hosted sync.

---

## 2. Структура проекта

```
lib/
├── main.dart                      # Точка входа, инициализация БД, stores, сервисов
├── app/
│   ├── root_shell.dart            # 5-вкладочный UI (таб-бар / сайдбар на ≥700px)
│   ├── app.dart                   # MeAxisApp, ProviderScope
│   ├── ui.dart                    # Общие виджеты (AppCard, EmptyState)
│   └── theme/app_theme.dart       # Cupertino-тема (light/dark/system)
├── core/                          # Бизнес-логика без UI
│   ├── licensing/                 # LicenseService, PlanLimits, PremiumGate, Paywall
│   ├── dashboard/                 # DashboardAggregator, SmartReminderService
│   ├── calculators/               # FreeBalanceCalculator, MoneyScope
│   ├── utils/                     # AppUtils, AppDateUtils
│   ├── budget_calculator.dart     # MonthlyPlanSummary, canSpendPerDay
│   ├── loan_calculator.dart       # Annuity/differentiated schedules
│   ├── recurring_schedule.dart    # PaymentFrequency shift (daily/weekly/monthly/yearly)
│   ├── task_phrase_parser.dart    # Hors NLP-парсер русского языка для быстрого ввода задач
│   ├── reminder_service.dart      # Ежедневное напоминание (1 раз в день)
│   ├── task_reminder_service.dart # Напоминания по задачам (deadline, snooze, repeat)
│   ├── smart_reminder_service.dart # Авто-связки: платежи→задачи, бюджеты, цели
│   ├── dnd_service.dart           # Do Not Disturb режим
│   ├── exact_alarm_service.dart   # Точные будильники (SCHEDULE_EXACT_ALARM)
│   ├── family_role.dart           # Роли семьи (admin/member)
│   ├── sync_*                     # Self-hosted sync: coordinator, transport, conflict resolver
│   ├── widget_service.dart        # Android home-виджет
│   └── auto_backup_service.dart   # Workmanager-бэкап
├── data/
│   ├── app_database.dart          # БД v10, таблицы fin_*/foc_*/, миграции
│   ├── models/                    # 27 Dart-моделей (task, transaction, loan...)
│   └── repositories/              # 17 репозиториев (CRUD + FTS)
├── state/
│   ├── focus_store.dart           # Provider-стейт Focus: задачи, сессии, привычки, наг
│   ├── finance_store.dart         # Provider-стейт Finance: счета, операции, бюджеты
│   ├── finance_store_methods.dart # getFreeBalanceForToday(), totalBalanceMinorFor()
│   └── settings_controller.dart   # Настройки (тема, интерфейс, лок, валюта, currency)
└── features/                      # Экраны по модулям
    ├── meaxis/                    # Главная, Итоги, Ещё, UnifiedGoals, FinancialTasks
    ├── focus/                     # Today, Tasks (канбан), Inbox, Review, Management, Habits
    ├── finance/                   # Home, Overview, QuickEntry, MonthlyPlan, Budgets
    ├── accounts/ budgets/ categories/ goals/ loans/ members/ monthly_plan/
    ├── recurring/ reports/ settings/ transactions/
    ├── licensing/                 # LicenseScreen, PaywallScreen, LimitGuard
    ├── lists/                     # Списки (Limits.freeLists = 10)
    ├── requests/                  # Запросы (Limits.freeRequests = 20)
    ├── lock/                      # Экран блокировки (FaceID/PIN)
    ├── quick_entry/               # Быстрый ввод (≤3 касания)
    ├── templates/                 # Пресеты задач и финансов
    ├── onboarding/                # Первичная настройка
    └── today/                     # Today-таймлайн и таймер
```

---

## 3. База данных v10

### Таблицы

| Префикс | Модуль | Таблицы |
|---------|--------|---------|
| `fin_*` | Finance | accounts, categories, transactions, budgets, recurring_payments, plan_items, members, loans, loan_payments, debts, goals, plan_items |
| `foc_*` | Focus | projects, tasks, subtasks, tags, task_tags, task_reminders, sessions, focus_goals, reminder_log, habits, habit_checkins, tasks_fts (FTS5) |
| shared | MeAxis | sync_state, sync_outbox, financial_task, unified_goal |

### Соглашения
- **Soft-delete:** все записи имеют `deleted_at` (null = активна)
- **Таймстампы:** `created_at`, `updated_at`, `deleted_at` (epoch ms)
- **device_id:** каждая запись имеет `device_id` для синхронизации
- **Деньги:** только целые числа (`minor` = копейки/центы). 1 RUB = 100 minor
- **Даты:** Finance — epoch ms; Focus — UTC epoch ms; unified_goal.deadline — ISO-8601
- **Синхронизация:** LWW (last-write-wins) по `updated_at`, при равенстве — `device_id` tie-break

### Ключевые связи

**financial_task** — связь задача Focus ↔ сумма денег:
```
id, task_id, amount_minor, category_id, account_id, is_paid, transaction_id
```

**unified_goal** — цель, отслеживающая деньги ИЛИ задачи:
```
id, title, type ('financial'|'task'|'mixed'), target_amount_minor, current_amount_minor...
```

---

## 4. Навигация — 5 вкладок

| # | Вкладка | Экран | Описание |
|---|---------|-------|----------|
| 1 | 🏠 Главная | `MeAxisDashboardScreen` | Агрегатор: баланс, задачи дня, напоминания, цели, upcoming платежи |
| 2 | ✅ Задачи | `TasksScreen` | Канбан-доска: Today, Overdue, NoDueDate, Tomorrow, Routines |
| 3 | 💰 Финансы | `FinanceHomeScreen` | Счета, свободный баланс, быстрые операции, бюджеты |
| 4 | 📊 Итоги | `InsightsScreen` | Аналитика: доходы/расходы, сравнение периодов, графики |
| 5 | ⚙️ Ещё | `MeAxisMoreScreen` | Настройки, проекты, теги, лицензии, списки, запросы, интеграции |

**Широкий экран (≥700px):** BottomTabBar заменяется на вертикальный Sidebar.

---

## 5. Экраны и их возможности

### 5.1 Главная (Dashboard)

**DashboardAggregator** собирает единый снапшот:
- **Балансы:** total, free (свободный), monthIncome, monthExpense, monthNet
- **Задачи дня:** с привязанными бюджетами (financial_task)
- **Фокус-минуты:** сегодня, сессии сегодня, streak, прогресс vs daily goal
- **Неоплаченные бюджеты:** count/sum
- **Upcoming платежи:** следующие 7 дней (recurring_payments)
- **Цели:** прогресс savings goals
- **Smart-напоминания:** 8 правил (см. §8)

### 5.2 Задачи (Tasks)

**Канбан-доска с фильтрами:**
- **Today** — задачи с deadline на сегодня
- **Overdue** — просроченные (deadline < today, status ≠ done)
- **NoDueDate** — без дедлайна
- **Tomorrow** — на завтра
- **Routines** — повторяющиеся задачи (repeatRule)

**Карточка задачи (TaskDetailScreen):**
- Название, описание, проект, приоритет (urgent/high/medium/low/none)
- Дедлайн, повторения (endAt/endCount), теги
- Подзадачи (subtasks) с reorder
- Фокус-время (сумма duration минут сессий)
- Архив, дублирование
- Привязка к бюджету (FinancialTask)

**Быстрый ввод (Inbox):**
- ≤3 касания для захвата задачи
- NLP-парсинг русского: `купить хлеб завтра 15:00 [высокий] #покупки`
- Распознавание: deadline, priority, tags, duration

**Массовые действия:** множественный выбор, bulk move/delete/tag, undo после удаления

**Приоритеты (TaskPriority):**
```dart
enum TaskPriority { none, low, medium, high, urgent }
```
Сортировка на дашборде: urgent=0, high=1, medium=2, low=3, none=4

### 5.3 Финансы (Finance Home)

**Сводка:**
- Список счетов с балансами
- Свободный баланс (с учётом обязательных расходов и плановых доходов до конца месяца)
- Последние транзакции (с учётом history limit для Free-тарифа)
- Upcoming recurring payments (следующие 7 дней)
- Расходы по участникам (family mode)

**Быстрый ввод (QuickEntry):**
- Одна операция: тип (доход/расход/перевод), сумма, категория, счёт, описание
- Правила категорий (category rules) — частые категории для быстрого выбора

**Управление:**
- Счета (CRUD, валюта, видимость)
- Категории (CRUD, цвет, иконка, правила)
- Бюджеты (лимиты по категориям, period: week/month, periodKey)
- Регулярные платежи (PaymentFrequency: daily/weekly/monthly/yearly, nextDueDate, isActive, remind)
- Участники семьи (members, роли)
- Кредиты (loan, loan_payments, annuity/differentiated)
- Долги (debts)
- Цели (goals, targetMinor, currentMinor, monthlyContributionMinor, dueDate)

### 5.4 Итоги (Insights)

**Периоды и сравнение:**
- Фильтры: день / неделя / месяц / год
- Сравнение с прошлым периодом (delta % и абсолютные значения)
- Комбинированный график: деньги + минуты фокуса

**Прогресс целей:**
- Progress bar для каждой цели
- Дашборд: сколько нужно откладывать ежемесячно

**Отчёты:**
- CSV-экспорт транзакций
- Yearly overview screen
- Drilldown: кликабельные категории

### 5.5 Ещё (More)

**Настройки приложения:**
- Тема (light/dark/system)
- Интерфейс (simple/standard/advanced)
- Блокировка (PIN, FaceID, TouchID)
- Валюта по умолчанию
- Бэкап (AutoBackupService)
- Синхронизация (self-hosted)
- Напоминания (ежедневное + точные будильники)
- Currency rates (обмен валют: RUB↔USD↔EUR через ratesToBase)
- License / Activation
- Onboarding

**Интеграции:**
- Unified Goals (mixed: деньги + задачи)
- Financial Tasks (задачи ↔ бюджеты)
- Проекты и теги (CRUD, archive, merge, icons planned)
- Списки (Lists — custom lists, limit 10 free)
- Запросы (Requests — spending requests, limit 20 free)

**Premium:**
- Экран лицензии (Ed25519 verify)
- Paywall (при упоре в лимит или день 5–7 демо)

---

## 6. Математика и расчёты

### 6.1 Свободный баланс (Free Balance)

**Формула:**
```
freeBalance = currentBalance - expectedIncomeUntilMonthEnd - mandatoryExpensesUntilMonthEnd
```

Где:
- `currentBalance` — текущий баланс всех счетов (сумма amountMinor всех транзакций, учтены все типы)
- `expectedIncomeUntilMonthEnd` — сумма плановых доходов из plan_items до конца текущего месяца
- `mandatoryExpensesUntilMonthEnd` — сумма обязательных расходов из plan_items до конца месяца

**MoneyScope:** `all` (все счета) или `shared` (только shared visibility plan_items)

**FreeBalanceCalculator.getPlanMonthData:** фильтрует plan_items по periodKey == currentMonthKey и kind (income/mandatory/categoryLimit/saving/reserve)

### 6.2 Бюджетирование (MonthlyPlanSummary)

**Структура plan_items (5 kind):**
| Kind | Описание |
|------|----------|
| `income` | Плановые доходы |
| `mandatory` | Обязательные расходы (аренда, кредиты, коммуналка) |
| `categoryLimit` | Лимиты по категориям (еда, транспорт, развлечения) |
| `saving` | Накопления (цели, инвестиции) |
| `reserve` | Резерв (подушка безопасности) |

**Расчёт MonthlyPlanSummary:**
```dart
plannedIncome = sum(planItems.where(kind == 'income'))
mandatoryPlanned = sum(planItems.where(kind == 'mandatory'))
categoryPlanned = sum(planItems.where(kind == 'categoryLimit'))
savingsPlanned = sum(planItems.where(kind == 'saving'))
reservePlanned = sum(planItems.where(kind == 'reserve'))

freeToSpend = plannedIncome - (mandatoryPlanned + categoryPlanned + savingsPlanned + reservePlanned)

remainingToSpend = plannedIncome - (mandatoryFact + categoryFact + savingsFact)
overspent = max(0, -(remainingToSpend))
```

**canSpendPerDay (рекомендация ежедневных трат):**
```dart
adjusted = remainingToSpend - upcomingMandatory
canSpendPerDay = max(0, adjusted / daysLeft).round()
```
Где `upcomingMandatory` — платежи из recurring_payments, чей nextDueDate в ближайшие daysLeft.

### 6.3 Кредиты (LoanCalculator)

**Аннуитетный платёж:**
```
r = annualRatePercent / 100 / 12
payment = principal * r / (1 - (1 + r)^(-termMonths))
```

**Дифференцированный платёж:**
```
principalPart = principal / termMonths  (равные части)
interest = remainingBalance * r
payment = principalPart + interest  (уменьшается каждый месяц)
```

**Итоговая переплата:**
```
totalOverpayment = sum(schedule.paymentMinor) - principal
```

### 6.4 Регулярные платежи (RecurringSchedule)

**PaymentFrequency:** daily, weekly, monthly, yearly

**shiftRecurringDate:**
```
daily:   d.add(Duration(days: 1))
weekly:  d.add(Duration(days: 7))
monthly: DateTime(year, month+1, day) с корректировкой на последний день месяца
         (например, 31 января → 28/29 февраля)
yearly:  DateTime(year+1, month, day) с обработкой 29 февраля
```

**nextDueDate:** вычисляется от lastPaymentDate или createdAt, проверяет endAt/endCount

### 6.5 Цели (Goals)

**GoalAtRisk:**
```
daysLeft = goal.dueDate - now
monthsLeft = daysLeft / 30 (clamp 1.0..1200.0)
remaining = goal.targetMinor - goal.currentMinor
requiredMonthly = remaining / monthsLeft
ratio = requiredMonthly / goal.monthlyContributionMinor

severity: ratio >= 2.0 → critical, ratio > 1.0 → warning
```

### 6.6 Smart-напоминания (SmartReminderService)

**8 правил генерации:**

1. **RecurringPayment → Task + FinancialTask**
   - Если `payment.remind && dueWithin(window=7d)`:
     - Создаёт задачу: "Оплатить: {title}" с priority (urgent если просрочен, high если скоро)
     - Создаёт FinancialTask-связку с marker `[meaxis:rec:id={paymentId};due={dayKey}]`
     - Idempotent: marker проверяет, не создаёт дубликаты

2. **WeeklyBudgetOverload**
   ```
   weeklyAllowance = monthlyBudget * 7 / daysInMonth
   spentThisWeek = sum(transactions where type=expense && date >= weekStart)
   ratio = spentThisWeek / weeklyAllowance
   severity: ratio >= 1.2 → critical, ratio > 1.0 → warning
   ```

3. **GoalAtRisk** (см. §6.5)

4. **OverdueTasks**
   ```
   overdueCount = tasks.where(deadline < today && status ≠ done).length
   severity: warning
   ```

5-8. (Расширяемые: goal deadline missed, low balance, etc.)

**Сортировка:** по severity (critical=0, warning=1, info=2)

### 6.7 Обмен валют (Currency)

**RatesToBase:** курсы к базовой валюте (RUB)
```dart
// 1 USD = 90 RUB → ratesToBase['USD'] = 90.0

convertMinorToBase(amountMinor, 'USD', ratesToBase)
  = (amountMinor / 100.0) * 90.0 * 100  // → RUB minor

convertMinorBetween(amountMinor, 'USD', 'EUR', ratesToBase)
  = ((amountMinor / 100.0) * (rateUSD / rateEUR)) * 100  // → EUR minor
```

### 6.8 Лимиты тарифов (PlanLimits)

| Ресурс | Free | Premium |
|--------|------|---------|
| Активные задачи | 20 | Без лимита |
| Проекты | 1 | Без лимита |
| Привычки | 1 | Без лимита |
| Счета | 2 | Без лимита |
| Регулярные платежи | 5 | Без лимита |
| Долги | 3 | Без лимита |
| Цели | 1 | Без лимита |
| Напоминания | 5 | Без лимита |
| Списки (Lists) | 10 | Без лимита |
| Запросы (Requests) | 20 | Без лимита |
| История транзакций | 30 дней | Без лимита |

**Enforcement:** `PlanLimits.enforced(license)` → `!isPremium && state != demo`

**PremiumGate:** блокирует add/update при упоре в лимит → PaywallScreen с reason

---

## 7. Лицензирование и демо

**Механизм:** Ed25519 (асимметричная криптография)
- Публичный ключ embedded в коде (`defaultPublicKeyBase64`)
- Приватный ключ хранится вне репо (`../MeAxis-license-keys`)
- Инструмент: `tool/license_tool.dart` (generate/sign/verify)

**LicenseState:**
| Состояние | Описание |
|-----------|----------|
| `demo` | Первые 30 дней с первого запуска |
| `demoExpired` | 30 дней прошли, лицензия не активирована |
| `premium` | Активная лицензия (valid Ed25519 signature) |
| `premiumExpired` | (Зарезервировано для подписок) |

**Защита:**
- **Clock rollback:** `license_last_seen_at` — если время went back, демо сбрасывается
- **Tampered license:** verify fails → demoExpired
- **Wrong key:** signature doesn't match public key → demoExpired
- **Future payload:** expiration in future but not yet seen → demoExpired until first check

**UI:**
- `LicenseScreen`: активация ключом, показ состояния
- `PaywallScreen`: reason (limitMessage), кнопки "Buy Premium", "Activate"
- `PremiumGate`: inline widget + push-based gating

---

## 8. Напоминания

### 8.1 Ежедневное напоминание (ReminderService)
- **ID:** `_dailyId = 0` (единственный ID, не cancelAll!)
- **Частота:** 1 раз в день (настраиваемое время)
- **Отмена:** при выключении переключателя → `cancel(_dailyId)`

### 8.2 Напоминания задач (TaskReminderService)
- **Реестрация:** `scheduleAll(FocusStore)` — сканирует все task_reminders, создаёт системные уведомления
- **Snooze:** 10 минут (snooze_10)
- **Repeat:** для urgent/high задач — повторное напоминание каждый час до следующего дня
- **Auto-reschedule:** `focusStore.rescheduleTaskNotifications()` вызывается после:
  - `addTaskReminder`
  - `snoozeReminder`
  - `deleteTaskReminder`

### 8.3 Разрешения Android (P0-6)
- **POST_NOTIFICATIONS** — уведомления
- **SCHEDULE_EXACT_ALARM** — точные будильники (Android 12+)
- **USE_EXACT_ALARM** — разрешение на точные alarm
- **RECEIVE_BOOT_COMPLETED** — восстановление после перезагрузки
- **WAKE_LOCK** — пробуждение для alarm
- **VIBRATE** — вибрация уведомлений

**DND-обход:** `DndService` (MethodChannel `focus/dnd`) → `Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS`

**ExactAlarm-обход:** `ExactAlarmService.requestExactAlarmPermission()` → `Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM`

---

## 9. Синхронизация

**Self-hosted sync** (не Яндекс.Диск):
- **Транспорт:** HTTP POST/GET к серверу (Go, nginx, `http://<server>:8080`)
- **Протокол:** строки с namespace, LWW conflict resolution
- **Компоненты:**
  - `SyncCoordinator` — оркестрация push/pull
  - `SyncRowApplier` — применение удалённых строк
  - `SyncConflictResolver` — LWW по `updated_at`, `device_id` tie-break
  - `SyncTransport` — HTTP-клиент с auth (account + space)

**Таблицы для синка:** `sync_state`, `sync_outbox`, все `fin_*` и `foc_*`

**Push/Pull:**
- **Push:** локальные изменения → outbox → сервер
- **Pull:** серверные изменения → apply с conflict resolution

---

## 10. Виджет рабочего стола

**home_widget:** Android AppWidget
- Показывает: баланс, свободный остаток, ближайшие задачи
- Обновление: `WidgetService.update()`
- Provider: `FinanceHomeWidgetProvider` (Kotlin)
- Layout: `res/xml/*_info.xml`, `<receiver>` в манифесте

---

## 11. Безопасность

**LockScreen:**
- PIN-код (6 цифр)
- Biometrics (FaceID/TouchID через `local_auth`)
- Настройка: `SettingsController.lockEnabled`, `lockMethod` (pin/biometric)

**Data privacy:**
- Все данные локально (SQLite)
- Яндекс.Диск опционален (отключён по умолчанию)
- Self-hosted sync опционален
- Нет telemetry/crash-reporting (по умолчанию)

---

## 12. Тесты

| Тест | Кол-во | Что проверяет |
|------|--------|---------------|
| `finance_free_balance_test.dart` | 4 | Формула free balance |
| `migrations_test.dart` | 4 | Finance v6→v8, idempotency, Focus v3→v8, Focus import + FTS |
| `smart_reminder_dashboard_test.dart` | 9 | Linkage/idempotency, budget overload, goal risk, overdue tasks |
| `license_service_test.dart` | 17 | Demo counter, expiry, clock rollback, unlock, activation, malformed/tampered |
| `premium_gate_test.dart` | 3 | Demo/premium gating widget |
| `settle_up_test.dart` | - | Расчёт mutual settlements |
| `habit_quant_test.dart` | - | Quantified habit tracking |
| **Итого** | **52** | **All passed** |

---

## 13. Миграции БД

| Миграция | Описание |
|----------|----------|
| `migrateFinanceV6ToMeAxisV7` | In-place rename 11 таблиц (finance → fin_*) |
| `migrateFocusV3ToMeAxisV7` | Rename Focus → foc_*, resolve `goals` collision → `foc_focus_goals` |
| `LegacyFocusImporter` | Один раз копирует из стороннего `focus.db`, флаг `focus_import_done` |
| `repairLegacyTableNames` | Idempotent repair при каждом open |
| **Текущая версия** | **v10** |

---

## 14. CI/CD

**GitHub Actions (`.github/workflows/ci.yml`):**
- **CI:** `flutter analyze --no-pub`, `flutter test`
- **Build:** `flutter build apk --release`
- **Artifact:** `app-release.apk` → upload
- **Deploy:** на VPS (self-hosted sync server)

**Сборка APK:**
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk (~66 MB)
```

**Подпись:** `android/key.properties` (вне репо), keystore в `android/app/`

---

## 15. Известные ограничения

1. **LWW conflict resolution** — не проверен на 2 реальных устройствах
2. **FocusSyncTables** — шлют полный снапшот на каждую запись (не дельты)
3. **_quickAdd** (TaskPhraseParser → duration/repeat/tags) — требует ручной проверки
4. **Device-test** — Android 13+ permissions, DND, exact alarms — ручное тестирование
5. **iOS** — платформа не создана (`ios/` отсутствует)
6. **Semantics/A11y** — частичный sweep, TalkBack не проверен
7. **Проекты-иконки** — planned, не реализованы
8. **Crash reporting** — отсутствует (решение после ревью приватности)

---

## 16. Roadmap (кратко)

| Приоритет | Задача | Статус |
|-----------|--------|--------|
| P0 | Paywall/оплата (внешняя) | ⚠️ Серверная часть |
| P0 | Device-test (TECNO) | ⏳ Ручной |
| P1 | Проекты-иконки | Planned |
| P1 | Accessibility + TalkBack | Partial |
| P2 | iOS платформа | Not started |
| P2 | Скриншоты/listing для стора | Not started |
| P2 | CI авто-релиз AAB | Not started |
| P2 | Оптимизация (старт <1.5с, APK size) | Planned |

---

*Документ создан на основе анализа кодовой базы v0.4.34+49, 6 ноября 2026.*
