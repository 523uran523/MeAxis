# MeAxis — ТЗ на доработку: сценарии «соло» и «семья»

**Статус:** аналитика + техническое задание. Код не изменялся.
**Версия приложения на момент анализа:** 0.4.33+48, схема БД v8.
**Основание:** `docs/scenarios_and_gaps.md` (банк идей), чтение `lib/`
(схемы, модели, сторы, экраны), внешний бенчмарк (Cozi / FamilyWall / Homsy,
Monarch / Honeydue, Splitwise / Settle Up, Greenlight / BusyKid, YNAB / Actual,
habit-трекеры с недельными целями, Quicken recurring).

Документ заменяет предыдущую редакцию плана и является **рабочим ТЗ**:
по нему можно нарезать задачи и проверять приёмку.

---

## 1. Цель и границы

### 1.1. Продуктовая цель

MeAxis должен одинаково хорошо закрывать два сценария:

- **Соло** — один человек ведёт свои дела, привычки, деньги; ему нужны
  скорость ввода, «сколько можно тратить», разбор месяца.
- **Семья** — 2–5 человек с общими делами и деньгами, при этом у каждого
  могут быть личные задачи и личные деньги.

### 1.2. Что считаем успехом

1. Новый пользователь получает рабочий режим за **3 вопроса онбординга**
   и **1 нажатие «применить шаблон»**, а не за 20 экранов настройки.
2. Семья из двух взрослых может вести **общий котёл и личные деньги
   одновременно**, не заводя второй аккаунт и не видя чужих личных трат.
3. Ни одна новая сущность не требует второго приложения, второго экрана
   вкладки или отдельного облака.

### 1.3. Вне объёма (сознательно)

| Не делаем | Почему |
|---|---|
| Банковские интеграции, парсинг СМС | нет стабильного API в РФ/СНГ; CSV остаётся |
| Голосовой ввод (ASR) | вес модели, офлайн; сначала текстовый парсер |
| IFTTT-конструктор правил | взрыв комбинаций; заменён 3 жёсткими правилами (§6.4) |
| Per-feature матрица прав | для 2–5 человек оверинжиниринг; заменена 3 уровнями видимости |
| Asset / Insurance / HealthcareVisit / MoodEntry | закрывается списками и задачами |
| Визуальный конструктор шаблонов | отдельный продукт |
| Push/SSE в реальном времени | требует изменений сервера — отдельная волна (§9.8) |
| Мультивалютный пересчёт | либо доделываем отдельно, либо убираем поле из UI |

---

## 2. Принципы «минимум переделок»

Это обязательные правила реализации. Нарушение = переделка.

1. **Не добавлять вкладок.** В `RootShell` остаются 5 вкладок. Всё новое
   живёт внутри существующих экранов секциями или открывается пушем.
2. **Не переписывать существующие экраны целиком.** Только аддитивные
   изменения: новая `AppSection`, новый пункт в action sheet, новое поле
   в форме. Если экран требует >40% правок — выносим новую часть в
   отдельный файл, а в старом оставляем вход.
3. **Все новые колонки — nullable с безопасным дефолтом в модели.**
   Старые записи читаются без миграции данных; миграция только добавляет
   колонки (`addColumnIfMissing` уже есть и идемпотентен).
4. **Новые таблицы — через `CREATE TABLE IF NOT EXISTS` в
   `createSharedSchema`** (как `financial_task`), чтобы они появлялись и на
   старых БД в `onOpen`, без бампа версии ради одной таблицы.
5. **Один источник UI-примитивов.** Только `lib/app/ui.dart`
   (`AppSection`, `AppListTile`, `AppCard`, `AppChip`, `AppChipBar`,
   `AppSegmented`, `AppDropdown`, `AppPickerTile`, `AppField`,
   `PrimaryButton`, `SecondaryButton`, `EmptyState`, `Pill`, `ProgressBar`,
   `IconBadge`, `showAppActionSheet`, `showAppConfirm`,
   `showAppTextInput`, `showAppDatePicker`) и токены
   `AppSpacing` / `AppRadius` / `AppText` / `AppColors`.
   Никаких новых «своих» карточек и цветов.
6. **Идентификаторы — детерминированные там, где возможны дубли**
   (`newDeterministicId` из `core/utils/app_utils.dart`), как уже сделано
   для авто-платежей и `SmartReminder`.
7. **Каждая новая таблица сразу попадает в синк** (`sync_tables.dart` +
   `softDeleteSyncTables` + `compositeSyncKeys` при составном ключе).
   Иначе фича «работает», но не доезжает до второго телефона.
8. **Ничего не удаляем.** Только `archived` / `deleted_at`. Откат фичи =
   скрыть вход, а не дропнуть данные.
9. **Деньги — только `*_minor` (int).** Даты — как принято в модуле
   (Finance — epoch ms, Focus — civil UTC epoch).
10. **Локализация — русский, как сейчас.** Тексты сразу пишем финальные,
    без `TODO`.

---

## 3. Режимы работы

Режим — это **набор дефолтных фильтров и видимости блоков**, а не права
доступа. Хранится в `SettingsController` (`app_mode`), локально.

| Режим | Кому | Что по умолчанию | Что скрыто |
|---|---|---|---|
| `solo` | один человек | всё, без блока «Участники» | фильтры «Моё/Общее», карманные |
| `familyShared` | семья, общий котёл | все счета и траты, разбивка по людям | личные кошельки (если есть) |
| `familySplit` | пара/семья с раздельными деньгами | «Моё» + «Общее», личное свёрнуто | чужие личные операции, чужие личные счета |

Правила:
- Переключение режима **не меняет данные** и **не удаляет** ничего.
- В `solo` все новые поля (`owner_member_id`, `visibility`) остаются `NULL`
  и UI их не показывает → соло-пользователь не видит усложнения.
- Режим можно сменить в любой момент: «Ещё → Настройки → Режим работы».

---

## 4. Примитивы (что добавляем в данные)

Порядок = порядок реализации. P1–P3 обязательны для всех шаблонов,
P4–P8 — по спринтам.

### P1. Профиль «я на этом устройстве»

**Зачем:** без этого «мои задачи», «мои траты», автор запроса и адресат
одобрения не существуют. Сейчас `Member` — просто справочник.

**Данные:** ничего в БД. Только настройка.

```dart
// lib/state/settings_controller.dart
static const _activeMemberKey = 'active_member_id';
static const _appModeKey = 'app_mode';

String? get activeMemberId => _prefs.getString(_activeMemberKey);
Future<void> setActiveMember(String? id) async { ... }   // null = сброс
AppMode get appMode => ...;                              // enum в новом файле
Future<void> setAppMode(AppMode mode) async { ... }
```

`AppMode { solo, familyShared, familySplit }` — в
`lib/core/app_mode.dart` с extension `label`.

**Связь с сервером:** `sync_user_id` (уже есть) остаётся логином, а
`activeMemberId` — «кто я в семье». Сопоставление хранится локально,
таблица `meaxis_space_members` появится в волне сервера (§9.8).

**Правила:**
- `activeMemberId == null` → приложение ведёт себя как `solo`.
- Если `activeMemberId` указывает на удалённого участника → сброс в `null`
  при `FinanceStore.load()`.
- Значение **не синхронизируется** (у каждого устройства своё).

**UI:** онбординг (шаг 4, см. §5.2) + «Ещё → Настройки → Кто я» +
переключатель быстрым тапом по аватару в шапке «Главной» (только если
участников ≥2).

---

### P2. Владение и видимость денег

**Зачем:** «карманные», «общий котёл», «личное» — сейчас невыразимы.

**Ключевое различие, которое нельзя смешивать:**
- `fin_transactions.member_id` — **кто потратил** (уже есть).
- `fin_*.owner_member_id` — **чей это кошелёк/лимит/долг** (добавляем).

**Схема (v9), единый набор колонок:**

| Таблица | Новые колонки |
|---|---|
| `fin_accounts` | `owner_member_id TEXT`, `visibility TEXT DEFAULT 'shared'` |
| `fin_budgets` | `owner_member_id TEXT`, `visibility TEXT DEFAULT 'shared'`, `rollover INTEGER DEFAULT 0` |
| `fin_recurring_payments` | `owner_member_id TEXT`, `visibility TEXT DEFAULT 'shared'` |
| `fin_goals` | `owner_member_id TEXT`, `visibility TEXT DEFAULT 'shared'` |
| `fin_debts` | `owner_member_id TEXT`, `counterparty_member_id TEXT`, `visibility TEXT DEFAULT 'shared'` |
| `fin_loans` | `owner_member_id TEXT`, `visibility TEXT DEFAULT 'shared'`, `share_percent INTEGER DEFAULT 100` |
| `fin_plan_items` | `visibility TEXT DEFAULT 'shared'` (`member_id` уже есть) |

`visibility`: `shared` (видно всем в семье) | `personal` (моё, в семейные
агрегаты не входит) | `hidden` (моё, скрыто даже от партнёра в отчётах —
для подарков).

**Модели:** в каждый класс добавляется

```dart
this.ownerMemberId,
this.visibility = 'shared',
```

с `copyWith` по существующему образцу (`Object? ... = _unset`) и
`toMap/fromMap`. Для `Loan` — ещё `sharePercent` (int, 1..100).

**Расчёты (важно, иначе суммы не сойдутся):**

```dart
// lib/core/calculators/money_scope.dart  (новый файл)
enum MoneyScope { all, shared, personal }

class MoneyScopeFilter {
  static bool matches({required String? ownerMemberId,
                       required String visibility,
                       required MoneyScope scope,
                       required String? activeMemberId});
}
```

- `FinanceStore.totalBalanceMinor` остаётся «весь баланс» (не меняем
  поведение — на нём висят тесты).
- Добавляются: `totalBalanceMinorFor(MoneyScope)`,
  `monthTotalsFor(MoneyScope)`, `spentForBudget` учитывает видимость.
- `FreeBalanceCalculator.calculateFreeBalance` получает новый
  **необязательный** параметр `scope` (по умолчанию `all`) — сигнатура
  обратно совместима.
- `DashboardAggregator.build` получает `scope` (по умолчанию
  `MoneyScope.all`) и `activeMemberId` — тоже опционально.

**Инвариант (тест):** `totalBalanceMinorFor(all) ==
totalBalanceMinorFor(shared) + totalBalanceMinorFor(personal)` при
`activeMemberId != null`. Для `hidden` — входит в `personal`.

---

### P3. Список — одна сущность вместо четырёх

**Зачем:** «продукты», «корзина регулярного платежа», «собери сумку»,
«не забыть», «хочу купить» — это одна таблица с разными `kind`.

**Схема (новая, в `createSharedSchema`):**

```sql
CREATE TABLE IF NOT EXISTS foc_lists (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  kind TEXT NOT NULL DEFAULT 'shopping',   -- shopping|packing|checklist|wishlist
  owner_member_id TEXT,
  visibility TEXT NOT NULL DEFAULT 'shared',
  archived INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);

CREATE TABLE IF NOT EXISTS foc_list_items (
  id TEXT PRIMARY KEY,
  list_id TEXT NOT NULL REFERENCES foc_lists(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  qty TEXT,                    -- '2', '1 кг' — строкой, чтобы не терять 'шт'
  amount_minor INTEGER,        -- цена позиции, если известна
  category_id TEXT,
  is_done INTEGER NOT NULL DEFAULT 0,
  done_by_member_id TEXT,
  done_at INTEGER,
  note TEXT,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

Индексы: `idx_list_items_list(list_id, sort_order)`,
`idx_lists_kind(kind)`.

**Синк:** обе таблицы в `focusSyncTables` + `softDeleteSyncTables`
(и `foc_list_items`, и `foc_lists`).

**Стор:** `lib/state/lists_store.dart` (новый `ChangeNotifier`),
подключается в `main.dart` рядом с `FinanceStore`/`FocusStore` через
`MultiProvider`. В `FinanceStore`/`FocusStore` **не лезем**.

API стора (минимум):

```dart
List<TaskList> get lists;
List<TaskListItem> itemsOf(String listId);
Future<TaskList> createList({required String title, String kind = 'shopping', ...});
Future<void> renameList(String id, String title);
Future<void> archiveList(String id, bool value);
Future<void> addItem(String listId, {required String title, String? qty, int? amountMinor, String? categoryId});
Future<void> toggleItem(String itemId, {String? byMemberId});
Future<void> reorderItem(String itemId, int index);
Future<void> deleteItem(String itemId);
Future<int> convertDoneToTransaction({required String listId,
    required String accountId, required String categoryId, DateTime? date});
```

`convertDoneToTransaction` — **главная кнопка фичи**: берёт позиции
`is_done=1`, суммирует `amount_minor`, создаёт **одну**
`FinanceTransaction` с `note = 'Список: <title>'`, `tags: ['list']`,
`memberId = activeMemberId`, помечает позиции `done_at` (или удаляет —
решается в UI, по умолчанию оставляет и снимает `is_done`).

**UI:** см. §5.5.

---

### P4. Событие в календаре (без новой сущности)

**Зачем:** «забрать ребёнка из школы», «день рождения», «визит врача» —
это не задача (не должно попадать в канбан и в счётчик «закрыто»).

**Схема (v9):**

```sql
ALTER TABLE foc_tasks ADD COLUMN kind TEXT NOT NULL DEFAULT 'task'; -- task|event

CREATE TABLE IF NOT EXISTS foc_task_members (
  task_id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  updated_at INTEGER,
  deleted_at INTEGER,
  device_id TEXT,
  PRIMARY KEY (task_id, member_id)
);
```

`foc_task_members` — по образцу `foc_task_tags`; сразу в
`compositeSyncKeys: {'foc_task_members': ['task_id','member_id']}` и в
`softDeleteSyncTables`.

**Модель:** `Task.kind` (`TaskKind { task, event }`), дефолт `task`;
`Task.memberIds` — не в модели, а через `FocusStore.taskMemberIds(taskId)`
(как уже сделано для тегов).

**Правила:**
- `kind == event` → задача **не** показывается в канбане, в «Просрочено»
  и в статистике «задач закрыто», но показывается в календаре (вид
  календаря в `tasks_screen.dart` уже есть) и в `FinanceCalendarScreen`.
- Событие может быть без `deadline_at`, но с `start_at` + `duration_minutes`
  (поля уже есть).
- Напоминания работают как есть (`foc_task_reminders`).

**UI:** см. §5.6.

---

### P5. Привычка с квантом

**Зачем:** «3 раза в неделю» и «20 минут в день» — сейчас невозможны, а
ежедневный стрик на недельной цели превращает план в ежедневный провал.

**Схема (v9):**

```sql
ALTER TABLE foc_habits ADD COLUMN target_count INTEGER NOT NULL DEFAULT 1;
ALTER TABLE foc_habits ADD COLUMN period TEXT NOT NULL DEFAULT 'day';      -- day|week|month
ALTER TABLE foc_habits ADD COLUMN unit TEXT NOT NULL DEFAULT 'times';      -- times|minutes
ALTER TABLE foc_habits ADD COLUMN fixed_weekdays TEXT;                     -- '1,3,5' или NULL
ALTER TABLE foc_habits ADD COLUMN min_per_week INTEGER;                    -- «плохая неделя»
ALTER TABLE foc_habits ADD COLUMN member_id TEXT;
```

`foc_habit_checkins.value` уже существует — писать туда количество
(минуты/повторы), а не `0/1`.

**Счёт серии — по периодам, не по дням:**
- `period == day` → серия дней, как сейчас (совместимо).
- `period == week` → серия **недель**, где `sum(value) >= target_count`.
  «Плохая неделя» (`min_per_week`) серию не рвёт, но помечается.
- `period == month` → серия месяцев.

**Модель:** `Habit` получает 6 полей + `copyWith`. `Habit.toMap()` пишет
`'color'`, а схема объявляет `color_hex` — **это баг**, исправляется в
спринте S0 (см. §8).

**Стор:** `FocusStore.toggleHabitCheckin(habitId, day, {int? value})` —
перегрузка с `value`; старый вызов без `value` работает как раньше.
Добавить `int habitProgress(Habit, DateTime from, DateTime to)` и
`int habitStreak(Habit)`.

**UI:** см. §5.7.

---

### P6. Запрос-одобрение (локально, без push)

**Зачем:** «мама, можно купить?» — ключевой сценарий ребёнка/подростка,
и единственный способ дать ребёнку телефон с приложением.

**Схема (новая, в `createSharedSchema`):**

```sql
CREATE TABLE IF NOT EXISTS fin_spending_requests (
  id TEXT PRIMARY KEY,
  requested_by_member_id TEXT NOT NULL,
  decided_by_member_id TEXT,
  amount_minor INTEGER NOT NULL,
  category_id TEXT,
  account_id TEXT,
  title TEXT NOT NULL,
  note TEXT,
  status TEXT NOT NULL DEFAULT 'pending',   -- pending|approved|declined|cancelled
  transaction_id TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT
);
```

Синк: `financeSyncTables` + `softDeleteSyncTables`.

**Правила:**
- Создавать может участник с `role == child` **или** любой, кому включили
  флаг «спрашивать разрешение» (поле в `Member` — не добавляем; в v1
  правило простое: ребёнок спрашивает, взрослый решает).
- `approved` → создаётся `FinanceTransaction` (id пишется в
  `transaction_id`), счёт списывается штатно.
- `declined` → остаётся запись с `decided_by` и `updated_at`.
- Никаких push: решение доезжает через `pull` при следующем открытии
  приложения. В UI — честная подпись «Решение придёт при синхронизации».

**Стор:** `lib/state/requests_store.dart` (новый `ChangeNotifier`) либо
расширение `FinanceStore` — выбираем **отдельный стор** (не трогаем
`FinanceStore`, он уже 1900 строк).

**UI:** см. §5.8.

---

### P7. Сверка счёта (реконсиляция)

**Зачем:** расхождение «в приложении 12 340, на карте 12 100» — самая
частая причина бросить учёт.

**Без новой таблицы.** Поток:

1. «Счёт → Сверить остаток» → ввод фактической суммы.
2. Если разница ≠ 0 → создаётся **одна** `FinanceTransaction`:
   `type` = `income`/`expense` по знаку разницы, `category_id = null`,
   `tags: ['reconcile']`, `note: 'Сверка'`,
   `id = newDeterministicId('reconcile', '$accountId:$dayKey')`.
3. В `sync_state` пишется `reconcile:$accountId = dayKey` (локально,
   для подписи «сверено 05.11»).

**UI:** пункт в action sheet счёта + строка «Сверено: 05.11.2026» в
`AccountsScreen`. Форму счёта не переписываем.

---

### P8. Подписки и сроки

**Зачем:** «через 3 дня списание 2 990, отменить до 12.11» — сильная
механика, которой нет у локальных трекеров.

**Схема (v9, расширяем существующую таблицу):**

```sql
ALTER TABLE fin_recurring_payments ADD COLUMN kind TEXT NOT NULL DEFAULT 'bill'; -- bill|subscription|income
ALTER TABLE fin_recurring_payments ADD COLUMN trial_ends_at INTEGER;
ALTER TABLE fin_recurring_payments ADD COLUMN cancel_before_days INTEGER;
ALTER TABLE fin_recurring_payments ADD COLUMN vendor_url TEXT;
ALTER TABLE fin_recurring_payments ADD COLUMN auto_renew INTEGER NOT NULL DEFAULT 1;
```

**Правила:**
- `kind == subscription` → в списке показывается бейдж «Подписка»,
  а за `cancel_before_days` дней создаётся задача
  `«Отменить: <title>»` (через `SmartReminderService`, идемпотентно по
  маркеру, как уже сделано для платежей).
- `vendor_url` → кнопка «Открыть сайт» (`url_launcher` уже есть).

**UI:** §5.9.

---

## 5. UI-спецификация

Все экраны — `CupertinoPageScaffold` + `CupertinoNavigationBar`, ширина
контента ≤700 (`ConstrainedBox`, как в `MembersScreen`). Отступы —
`AppSpacing`, радиусы — `AppRadius`, шрифты — `AppText`. Списки — `AppSection`
+ `AppListTile`. Пустые состояния — `EmptyState` с CTA и `tip`.
Подтверждения — `showAppConfirm`, выбор — `showAppActionSheet`,
ввод — `showAppTextInput`.

### 5.1. Карта изменений (ни одной новой вкладки)

| Экран | Что меняется | Тип |
|---|---|---|
| `onboarding_sheet.dart` | + шаг «Кто вы» и «Кто я» | расширение |
| `meaxis_dashboard_screen.dart` | + карточка «Котёл / Личное» (только семейные режимы), + бейдж «Запросы», + чип ритуала дня | расширение |
| `focus/today/today_screen.dart` | + секция «Списки на сегодня» (свёрнутая), + секция «Привычки» (полоска недели) | расширение |
| `finance/home/finance_home_screen.dart` | + пункты «Списки», «Запросы», «Подписки» в существующие секции | расширение |
| `meaxis/meaxis_more_screen.dart` | + секция «Дом» (Списки, Ритуалы, Шаблоны) | расширение |
| `transactions/transactions_screen.dart` | + фильтр «Моё / Общее», + метка владельца в строке | расширение |
| `accounts/accounts_screen.dart` | + владелец и «Сверить остаток» в action sheet | расширение |
| `budgets/budgets_screen.dart` | + фильтр «Все / Общие / Личные», + бейдж владельца | расширение |
| `members/members_screen.dart` | тап → новый `MemberDetailScreen` | точка входа |
| `focus/management/management_screen.dart` | + «квант» в редактор привычки | расширение |
| `focus/tasks/task_detail_screen.dart` | + переключатель «Задача / Событие», + «участники события» | расширение |
| `meaxis/finance_calendar_screen.dart` | + события (`kind == event`) | расширение |
| **новые** | `ListsScreen`, `ListDetailScreen`, `RequestsScreen`, `RitualsScreen`, `TemplatesScreen`, `MemberDetailScreen`, `ReconcileSheet` (bottom sheet), `RequestSheet` (bottom sheet) | 6 экранов + 2 шита |

Итого: 0 новых вкладок, 6 новых экранов, 12 аддитивных правок.
Подписки — не новый экран, а фильтр в существующем `RecurringScreen`.

### 5.2. Онбординг (расширение `onboarding_sheet.dart`)

Существующие 3 информационные страницы оставляем, добавляем 2 шага
**после** них (не вместо).

```
┌────────────────────────────────────┐
│  Шаг 4 · Как вы ведёте дела?       │
│                                    │
│  ┌──────────────────────────────┐  │
│  │ ○ Только я                  │  │  ← solo
│  │   Задачи, привычки, деньги   │  │
│  └──────────────────────────────┘  │
│  ┌──────────────────────────────┐  │
│  │ ○ Семья, общий бюджет       │  │  ← familyShared
│  │   Всё общее, видно всем      │  │
│  └──────────────────────────────┘  │
│  ┌──────────────────────────────┐  │
│  │ ○ Семья, раздельные деньги  │  │  ← familySplit
│  │   Общее + личное у каждого   │  │
│  └──────────────────────────────┘  │
│                                    │
│  [ Продолжить ]                    │
└────────────────────────────────────┘
```

```
┌────────────────────────────────────┐
│  Шаг 5 · Кто вы в семье?           │
│                                    │
│  [Мама]  [Папа]  [Ребёнок]  [+ ]   │  ← AppChipBar
│                                    │
│  Имя: [ Мама________________ ]     │  ← AppField
│                                    │
│  [ Готово ]     [ Настрою позже ]  │
└────────────────────────────────────┘
```

Поведение:
- `solo` → шаг 5 пропускается, `activeMemberId = null`.
- `family*` → создаётся `Member` (если список пуст) и пишется
  `activeMemberId`.
- После «Готово» → предложение применить шаблон (§6.3) одним bottom sheet
  с 3 рекомендованными под выбранный режим.
- Всё это **одна модалка**, как сейчас; никаких новых route.

### 5.3. Главная: «Котёл / Личное»

Показывается только в `familyShared` / `familySplit`, вставляется
**после** `_FreeBalanceCard`. Существующую карточку не меняем.

```
┌─────────────────────────────────────────┐
│ Общее                12 400 ₽    ⌄      │  ← тап = раскрыть
│ ───────────────────────────────────────  │
│ Моё (Мама)            3 200 ₽            │
│ Папа                  1 800 ₽            │
│ ───────────────────────────────────────  │
│ Свободно до 30.11     9 100 ₽ · 12 дн.  │
└─────────────────────────────────────────┘
```

Реализация: `AppCard` + `AppStatRow` (уже есть) + `ProgressBar` не нужен.
Тап по строке участника → `MemberDetailScreen`.

Бейдж запросов — `AppChip` в `_UrgentActionsHub` (он уже собирает чипы
«Оплатить / Просрочено»): `«Запросы (2)»`, цвет `colors.orange`.

Чип ритуала дня — рядом: `«Ритуал дня»` / `«✓ Ритуал дня»` (см. §6.2).

### 5.4. Финансы: три новых пункта в существующих секциях

В `finance_home_screen.dart`:

- секция **«Деньги»** (после «Операции»): `Списки` (иконка
  `CupertinoIcons.list_bullet`, subtitle «N активных»);
- секция **«Планы»**: `Запросы` (subtitle «N ждут решения», `info` = бейдж
  оранжевый) — показывается только в семейных режимах;
- секция **«Обязательства»**: `Подписки` — открывает существующий
  `RecurringScreen` с предустановленным фильтром `kind == subscription`
  (новый экран не создаём), subtitle «N активных, ближайшее 12.11».

Никаких новых секций — только строки `AppListTile` в существующих.

### 5.5. Списки: `ListsScreen` + `ListDetailScreen`

**`ListsScreen`** (пуш из «Финансы → Деньги → Списки» и из «Сегодня»):

```
┌──────────────────────────────────────────┐
│ ‹ Финансы      Списки            +       │
├──────────────────────────────────────────┤
│  Активные                                │
│  ┌────────────────────────────────────┐  │
│  │ 🛒 Продукты на неделю         5/12 │  │
│  │    Кухня · Мама                    │  │
│  ├────────────────────────────────────┤  │
│  │ 🎒 Собрать в школу             3/6 │  │
│  │    Ребёнок                         │  │
│  ├────────────────────────────────────┤  │
│  │ 🎁 Хочу купить                 2/9 │  │
│  │    На день рождения                │  │
│  └────────────────────────────────────┘  │
│                                          │
│  Архив (2)                               │  ← SecondaryButton
└──────────────────────────────────────────┘
```

Пусто: `EmptyState(title: 'Нет списков', message: 'Продукты, сборы,
покупки — в одном месте.', actions: [PrimaryButton('Создать список')])`.

**`ListDetailScreen`**:

```
┌──────────────────────────────────────────┐
│ ‹ Списки      Продукты на неделю    ⋯    │
├──────────────────────────────────────────┤
│ [ + Добавить позицию ]                   │  ← AppField, autofocus
├──────────────────────────────────────────┤
│ ✓ Молоко            2 шт     420 ₽       │  ← зачёркнуто
│ ✓ Хлеб              1 шт     120 ₽       │
│ ○ Яйца              10 шт    180 ₽       │
│ ○ Сыр               300 г    540 ₽       │
│ ○ Салат             1 шт      —          │
├──────────────────────────────────────────┤
│ Выбрано 2 · 540 ₽                        │
│ [ В расход: 540 ₽ ]  [ Очистить ]        │  ← PrimaryButton
└──────────────────────────────────────────┘
```

Детали:
- Позиция — `AppListTile` с `leading` = кружок-чекбокс (`IconBadge`
  с `checkmark` при `is_done`), `title`, `info` = `qty + amount`.
- Свайп влево (`Dismissible`) — удалить (с undo через snackbar-аналог
  `showAppConfirm` не нужен; undo делаем отложенным `deleteItem`).
- Долгий тап — `showAppActionSheet`: «Изменить», «Удалить»,
  «Переместить вверх/вниз».
- «В расход» открывает `ReconcileSheet`-подобный `RequestSheet`:
  выбор счёта и категории, сумма подставлена, можно изменить.
- Пусто: `EmptyState(title: 'Список пуст', message: 'Добавьте первую
  позицию.', tip: 'Позиции можно отмечать прямо в магазине.')`.
- Меню `⋯`: «Переименовать», «Вид списка» (shopping/packing/checklist/
  wishlist), «В архив».

### 5.6. События: `task_detail_screen` + календарь

В `task_detail_screen.dart` — в существующую `AppSection('Параметры')`
добавляется `AppSegmented<TaskKind>` «Задача / Событие».

При «Событие»:
- скрываются «Статус», «Приоритет», «Проект» (они бессмысленны);
- показываются «Начало» (`start_at`), «Длительность», «Участники»
  (`AppPickerTile` с мультивыбором через `showAppActionSheet` + чипы);
- «Напоминания» остаются.

В календаре (`tasks_screen.dart`, вид календаря; и в
`FinanceCalendarScreen`) событие рисуется **другим цветом** (`colors.purple`)
и без чекбокса. В `_CalendarTaskChip` добавляется флаг.

Список задач: события не попадают в `queue/inProgress/review` колонки —
фильтр в `_filteredTasks`: `if (t.kind == TaskKind.event && applyStatus)
continue;` для канбана.

### 5.7. Привычки: полоска недели + квант

`management_screen.dart` → вкладка «Привычки»:

```
┌──────────────────────────────────────────┐
│ 🔥 Спорт                    3/3 · 4 нед. │  ← было: серия дней
│ пн  вт  ср  чт  пт  сб  вс              │
│ ●   ○   ●   ○   ●   ○   ○                │  ← точки = value>0
├──────────────────────────────────────────┤
│ 🔥 Чтение                 120/140 мин    │  ← period=day, unit=minutes
│ ▓▓▓ ▓▓▓ ▓▓▓ ▓▓▓ ░░░ ░░░ ░░░              │
└──────────────────────────────────────────┘
```

- `target_count`/`period`/`unit` редактируются в существующем
  `_showNameColorSheet` → расширяем его до `_showHabitSheet` (имя, цвет,
  «Сколько раз / минут», «За день / неделю / месяц», «Дни» (гибко/пн-ср-пт)).
- Для `unit == minutes` тап по дню открывает `showAppTextInput`
  «Сколько минут?» (числовой ввод), а не бинарный чек.
- Серия: `4 нед.` вместо `N дн.` при `period == week`.
- При `min_per_week` неделя с «минимумом» помечается `Pill('минимум')`.

### 5.8. Запросы: `RequestsScreen` + `RequestSheet`

**Для ребёнка** (`activeMemberId` → `Member.isChild`), в
`QuickEntrySheet` вместо «Сохранить» появляется «Попросить разрешение»:

```
┌──────────────────────────────────────────┐
│ Расход · 1 200 ₽                         │
│ Категория: Игры                          │
│ Счёт: Карта мамы                         │
│ [ Попросить разрешение ]                 │  ← PrimaryButton
│ Подпись: мама увидит при синхронизации   │
└──────────────────────────────────────────┘
```

**`RequestsScreen`** (пуш из «Финансы → Планы → Запросы» и по бейджу):

```
┌──────────────────────────────────────────┐
│ ‹ Финансы      Запросы                   │
├──────────────────────────────────────────┤
│ Ждут решения (2)                         │
│ ┌──────────────────────────────────────┐ │
│ │ 🧒 Саша · Игры                       │ │
│ │ 1 200 ₽ · 05.11                      │ │
│ │ [ Одобрить ]  [ Отклонить ]          │ │  ← SecondaryButton
│ └──────────────────────────────────────┘ │
│ Решённые                                 │
│ ✓ Одобрено · 800 ₽ · Игры · 04.11        │
└──────────────────────────────────────────┘
```

Правила: «Одобрить» → `showAppConfirm` («Списать 1 200 ₽ со счёта
«Карта мамы»?») → создаётся операция. «Отклонить» — без подтверждения.

### 5.9. Подписки: правки в `recurring_screen` / `recurring_form_screen`

Форма (аддитивно, после «Тип»):

- `AppSegmented<RecurringKind>` «Платёж / Подписка / Доход».
- при «Подписка»: «Пробный период до» (`showAppDatePicker`),
  «Предупредить за N дней» (`AppDropdown` 1/3/7/14), «Сайт для отмены»
  (`AppField`).
- В списке — `Pill('Подписка', color: colors.purple)` и subtitle
  «Отменить до 12.11».

### 5.10. Ритуалы: `RitualsScreen`

Вход: «Ещё → Дом → Ритуалы» + чип на главной.

```
┌──────────────────────────────────────────┐
│ ‹ Ещё          Ритуалы                   │
├──────────────────────────────────────────┤
│ ┌──────────────────────────────────────┐ │
│ │ ☀️ Утро · 30 секунд                  │ │
│ │ 3 задачи · 700 ₽/день · 2 привычки   │ │
│ │ [ Начать ]                           │ │
│ └──────────────────────────────────────┘ │
│ ┌──────────────────────────────────────┐ │
│ │ 🌙 Вечер · 1 минута     ✓ пройден    │ │
│ └──────────────────────────────────────┘ │
│ ┌──────────────────────────────────────┐ │
│ │ 📅 Неделя · 5 минут     пройден 02.11│ │
│ └──────────────────────────────────────┘ │
│ ┌──────────────────────────────────────┐ │
│ │ 🗓 Месяц · 10 минут     не пройден   │ │
│ └──────────────────────────────────────┘ │
│ ┌──────────────────────────────────────┐ │
│ │ 🎯 Год · 20 минут                    │ │
│ └──────────────────────────────────────┘ │
└──────────────────────────────────────────┘
```

Каждый ритуал — **шаговый шит**, а не новый экран: 3–6 карточек
`AppSection` + `PrimaryButton('Готово')`. Факт прохождения пишется в
`sync_state` (локально): `ritual:day:2026-11-05 = 1`.

### 5.11. Шаблоны: `TemplatesScreen`

```
┌──────────────────────────────────────────┐
│ ‹ Ещё          Шаблоны                   │
├──────────────────────────────────────────┤
│ Рекомендуем для «Семья, общий бюджет»    │
│ ┌──────────────────────────────────────┐ │
│ │ Семейный котёл                       │ │
│ │ 2 счёта · общий бюджет · карманы     │ │
│ │ [ Применить ]                        │ │
│ └──────────────────────────────────────┘ │
│ ...                                      │
│ Все шаблоны                              │
│ [Соло] [Семья] [Дом и сроки]             │  ← AppChipBar
│ ┌──────────────────────────────────────┐ │
│ │ Продукты на неделю                   │ │
│ │ Еженедельный платёж + список         │ │
│ │ [ Применить ]                        │ │
│ └──────────────────────────────────────┘ │
└──────────────────────────────────────────┘
```

Применение: `showAppConfirm` с перечнем создаваемого → прогресс
(`ProgressBar` при >3 сущностях) → итог «Создано: 2 счёта, 1 бюджет,
3 задачи» + «Отменить» (soft-delete по записанным id из
`sync_state['template_applied:<key>']`).

---

## 6. Шаблоны и ритуалы

### 6.1. Движок шаблонов

`lib/core/templates/` (новый модуль, ничего существующего не трогает):

```
template_models.dart      // TemplateSpec, TemplateStep, TemplateResult
template_registry.dart    // const список шаблонов
template_applier.dart     // apply(TemplateSpec, stores) -> TemplateResult
```

`TemplateSpec` описывается **на Dart** (не JSON) — компилятор проверяет
корректность, рефакторинг безопасен:

```dart
class TemplateSpec {
  final String key;              // 'family_pot'
  final String title;            // 'Семейный котёл'
  final String subtitle;
  final Set<AppMode> modes;      // где рекомендуется
  final List<TemplateStep> steps;
}

sealed class TemplateStep {}
class AddAccount extends TemplateStep { ... }
class AddBudget extends TemplateStep { ... }
class AddRecurring extends TemplateStep { ... }
class AddList extends TemplateStep { ... }
class AddHabit extends TemplateStep { ... }
class AddTask extends TemplateStep { ... }
class AddGoal extends TemplateStep { ... }
class AddPlanItems extends TemplateStep { ... }
```

Идемпотентность: каждый шаг получает id через
`newDeterministicId('template', '$key:$stepIndex:$localKey')`.
Повторное применение **не создаёт дублей** — существующий id
перезаписывается теми же значениями.

`TemplateResult { createdIds, skipped, errors }`; `createdIds` пишется в
`sync_state['template_applied:<key>']` для отмены.

### 6.2. Ритуалы

| Ритуал | Ключ в `sync_state` | Состав (шит) |
|---|---|---|
| Утро | `ritual:day:YYYY-MM-DD` | 3 задачи на сегодня; свободно/день; привычки на сегодня |
| Вечер | `ritual:day:YYYY-MM-DD:pm` | что закрыто; 3 переноса; «что мешало» (одна строка) |
| Неделя | `ritual:week:YYYY-Www` | просрочки; недельный бюджет; дела по людям; ротация |
| Месяц | `ritual:month:YYYY-MM` | план/факт; аномалии; бюджеты на след. месяц; цели |
| Год | `ritual:year:YYYY` | сравнение с прошлым годом; подписки; сроки; цели |

`sync_state` **не синхронизируется** (его нет в `syncTables`) — это
правильно: ритуал персональный, у каждого свой.

### 6.3. Каталог шаблонов

Только то, что проходит фильтр §2 (2+ критерия) и не требует сервера.

| Ключ | Название | Режим | Создаёт | Спринт |
|---|---|---|---|---|
| `solo_day_rhythm` | Мой ритм дня | solo | 2 списка (утро/вечер) + 3 привычки с квантом | S4 |
| `solo_salary` | Зарплата и обязательства | solo | 2 дохода recurring + аренда + кредит + подписка + план месяца | S4 |
| `solo_groceries` | Продукты на неделю | solo | weekly recurring + список + бюджет категории | S4 |
| `solo_month_review` | Разбор месяца | solo | ритуал месяца + перенос бюджетов | S4 |
| `family_pot` | Семейный котёл | familyShared | 2 общих счёта + общий бюджет + карманы | S4 |
| `family_chores` | Домашние дела | family* | 6 задач с повтором + распределение по людям | S4 |
| `family_shopping` | Список покупок семьи | family* | общий список + бюджет | S4 |
| `family_goal` | Общая цель | family* | цель + 2 взноса + ETA | S4 |
| `family_kid_pocket` | Карманные ребёнку | family* | карманный бюджет + 3 дела + правило начисления | S5 |
| `family_settle` | Кто кому должен | familySplit | долг между участниками + settle-up | S5 |
| `home_birthday` | День рождения | оба | ежегодное событие + 3 задачи + бюджет подарка + wishlist | S5 |
| `home_trip` | Поездка | оба | бюджет + packing list + 4 задачи | S5 |
| `home_subscriptions` | Подписки и сроки | оба | recurring с `cancel_before` + задачи + список «документы» | S6 |
| `home_loan` | Кредит/рассрочка | оба | кредит + график + автоплатёж + задача | S6 |

14 шаблонов — предел. Дальше — по запросу, не «на всякий случай».

### 6.4. Три жёстких правила вместо IFTTT

1. «Пришёл доход → N% в цель» — поле `percent` в шаблоне
   `solo_salary`/`family_goal`, выполняется при `addTransaction(income)`.
2. «Потрачено > 80% лимита → предупреждение» — расширение
   `SmartReminderService._weeklyBudgetReminder` (добавить проверку
   остатка по каждой категории).
3. «Через 3 дня платёж, а на счёте не хватает → критично» — новый метод
   в `SmartReminderService` (данные уже есть: `recurringPayments` +
   `accounts`).

---

## 7. Схема данных: сводка изменений v8 → v9

### 7.1. ALTER (через `addColumnIfMissing`, идемпотентно)

`fin_accounts`, `fin_budgets`, `fin_recurring_payments`, `fin_goals`,
`fin_debts`, `fin_loans`, `fin_plan_items` — колонки из §4/P2;
`fin_recurring_payments` — ещё из §4/P8; `foc_tasks.kind`;
`foc_habits` — 6 колонок из §4/P5.

### 7.2. Новые таблицы (в `createSharedSchema`)

`foc_lists`, `foc_list_items`, `foc_task_members`,
`fin_spending_requests`.

### 7.3. Синк (обязательно в том же коммите, что и таблица)

```dart
// lib/data/schema/sync_tables.dart
focusSyncTables:   + 'lists': 'foc_lists', 'list_items': 'foc_list_items',
                     'task_members': 'foc_task_members'
financeSyncTables: + 'spending_requests': 'fin_spending_requests'
                     + 'financial_tasks': 'financial_task'      // BUGFIX
                     + 'unified_goals': 'unified_goal'          // BUGFIX
softDeleteSyncTables: + foc_lists, foc_list_items, foc_task_members,
                        fin_spending_requests
compositeSyncKeys:    + 'foc_task_members': ['task_id','member_id']
```

### 7.4. Бэкап

`FinanceStore.backupData()` получает `spendingRequests`;
`ListsStore.backupData()` — новый, подключается в
`lib/core/backup_service.dart` и `auto_backup_service.dart`.
`schemaVersion` бэкапа: 3 → 4 (обратная совместимость: старые файлы
читаются, новые ключи опциональны).

### 7.5. Миграция

- `AppDatabase.version` → 9.
- Перед `onUpgrade` — теневая копия БД (`.bak`) — как требует §8.4
  старого аудита; реализуется в `AppDatabase.open()` до `openDatabase`.
- `upgradeSchemaForTest` получает тест «v8 → v9 на копии реальной БД,
  повторное открытие идемпотентно».

### 7.6. Поля, добавляемые позже (внутри v9, без бампа версии)

Чтобы не плодить версии, эти колонки добавляются тем же
`addColumnIfMissing` в спринтах, где они нужны:

| Колонка | Спринт | Зачем |
|---|---|---|
| `fin_recurring_payments.list_id TEXT` | S2 | «корзина» регулярного платежа = список |
| `fin_budgets.rollover INTEGER DEFAULT 0` | S6 | перенос остатка (YNAB-стиль) |
| `foc_tasks.rotation_member_ids TEXT` | S5 | ротация исполнителя по неделям (JSON-массив id) |

`RepeatRule.rotation` читается из `foc_tasks.rotation_member_ids`
при спавне повторения; схема `repeat_rule` (JSON в `foc_tasks`) не
меняется.

---

## 8. Спринт S0: обязательная стабилизация (до новых фич)

Без этого новые шаблоны будут писать битые данные.

| # | Задача | Файлы | DoD |
|---|---|---|---|
| 0.1 | `Habit` пишет `color`, схема ждёт `color_hex` | `models/habit.dart`, `schema/focus_schema.dart` | создать привычку на чистой БД; тест |
| 0.2 | `financial_task` и `unified_goal` не в синке | `schema/sync_tables.dart` | smoke: строка доезжает до второго устройства |
| 0.3 | `memberId` не пишется в быстром вводе | `finance/quick_entry/quick_entry_screen.dart` | операция получает `activeMemberId` (если задан) |
| 0.4 | `PlanItem.memberId` есть в схеме, нет в UI | `monthly_plan/*` | выбор участника в форме + фильтр |
| 0.5 | Удаление/архив там, где стор умеет, а UI нет | `accounts`, `categories`, `goals` | пункт в action sheet |
| 0.6 | Дубли «Пересчитать балансы» | `settings/settings_screen.dart` | один пункт |
| 0.7 | Теневой бэкап перед миграцией | `data/app_database.dart` | `.bak` появляется, тест |

Оценка: **4–5 дней**. Приёмка: `flutter analyze --no-pub` — 0 ошибок,
`flutter test` — зелёный, ручной smoke 5 вкладок.

---

## 9. Последовательность разработки

Оценки — человеко-дни одного разработчика без ревью/сборки.
Каждый спринт заканчивается: analyze + test + smoke + запись в
`docs/specs/<дата>-<тема>.md` (по текущей практике проекта).

### 9.1. S0 — стабилизация (4–5 дн)

См. §8. **Блокирует всё остальное.**

### 9.2. S1 — «Кто я» и владение деньгами (8–10 дн)

| Шаг | Работа | Файлы |
|---|---|---|
| 1.1 | `AppMode`, настройки `active_member_id`, `app_mode` | `core/app_mode.dart` (new), `state/settings_controller.dart` |
| 1.2 | Онбординг: шаги 4–5 | `features/onboarding/onboarding_sheet.dart` |
| 1.3 | v9: колонки владельца/видимости + миграция + бэкап | `schema/*`, `data/app_database.dart`, модели 7 классов |
| 1.4 | `MoneyScope` + расчёты, не ломая `totalBalanceMinor` | `core/calculators/money_scope.dart` (new), `finance_store*.dart`, `free_balance_calculator.dart`, `dashboard_aggregator.dart` |
| 1.5 | UI: «Котёл / Личное» на главной | `meaxis_dashboard_screen.dart` (аддитивно) |
| 1.6 | UI: владелец в форме счёта/бюджета; фильтр «Моё/Общее» в операциях и бюджетах | `account_form_screen.dart`, `budget_form_screen.dart`, `transactions_screen.dart`, `budgets_screen.dart` |
| 1.7 | `MemberDetailScreen` (карман, траты, задачи) | `features/members/member_detail_screen.dart` (new) |
| 1.8 | Настройки: «Кто я», «Режим работы» | `settings_screen.dart` (аддитивно) |

**DoD:** соло-режим не изменился визуально; в `familySplit` личные
операции не видны в «Общем»; тест инварианта сумм; старые записи
(`owner = NULL`) считаются «общими».

### 9.3. S2 — Списки (6–7 дн)

| Шаг | Работа |
|---|---|
| 2.1 | `TaskList`, `TaskListItem` модели + репозиторий + `ListsStore` |
| 2.2 | Таблицы + синк + бэкап |
| 2.3 | `ListsScreen`, `ListDetailScreen` |
| 2.4 | `convertDoneToTransaction` + шит выбора счёта/категории |
| 2.5 | Входы: «Финансы → Деньги → Списки», «Сегодня → Списки на сегодня» |
| 2.6 | Корзина регулярного платежа: `RecurringPayment` может ссылаться на `list_id` (nullable) — в форме платежа пункт «Список покупок» |

**DoD:** список создаётся, отмечается, превращается в одну операцию;
список доезжает до второго устройства; `flutter test` покрывает
`convertDoneToTransaction` (3 кейса: пусто, частично, всё).

### 9.4. S3 — События и привычки-кванты (7–8 дн)

| Шаг | Работа |
|---|---|
| 3.1 | `foc_tasks.kind`, `foc_task_members` + синк |
| 3.2 | `task_detail_screen`: сегмент «Задача/Событие», участники |
| 3.3 | Календарь: события в `tasks_screen` и `finance_calendar_screen` |
| 3.4 | Исключение событий из канбана/статистики |
| 3.5 | `foc_habits` квант + `toggleHabitCheckin(value)` + серии по периодам |
| 3.6 | `_showHabitSheet` (имя, цвет, квант, дни) + отрисовка недели |
| 3.7 | Тесты: серия «3/нед × 4 недели», «плохая неделя» |

**DoD:** событие не попадает в «задач закрыто»; привычка «3×/нед»
не рвёт серию в дни отдыха.

### 9.5. S4 — Ритуалы и движок шаблонов (8–10 дн)

| Шаг | Работа |
|---|---|
| 4.1 | `RitualsScreen` + 5 шаговых шитов + маркеры в `sync_state` |
| 4.2 | Чип ритуала дня на главной |
| 4.3 | `core/templates/*`: модели, реестр, апплаер, отмена |
| 4.4 | `TemplatesScreen` + входы («Ещё → Дом», после онбординга) |
| 4.5 | 8 шаблонов соло/семья (`solo_*`, `family_pot`, `family_chores`, `family_shopping`, `family_goal`) |
| 4.6 | Правила §6.4 (п.2 и п.3 в `SmartReminderService`) |
| 4.7 | Тесты: двойное применение не создаёт дублей; отмена удаляет ровно созданное |

**DoD:** онбординг → 3 вопроса → шаблон → на главной есть данные;
повторное применение — 0 новых строк.

### 9.6. S5 — Семейные деньги (10–12 дн)

| Шаг | Работа |
|---|---|
| 5.1 | `fin_spending_requests` + `RequestsStore` + синк |
| 5.2 | `RequestSheet` (ребёнок) + `RequestsScreen` (взрослый) + бейдж |
| 5.3 | Одобрение → операция; отказ → статус; уведомление после pull |
| 5.4 | Карманные: бюджет с `owner_member_id` + начисление по делам |
| 5.5 | «Кто кому должен»: `Debt.counterparty_member_id` + settle-up |
| 5.6 | Ротация дел: `RepeatRule.rotation: [memberId]` (JSON, без схемы), выбор исполнителя при спавне |
| 5.7 | Шаблоны `family_kid_pocket`, `family_settle`, `home_birthday`, `home_trip` |
| 5.8 | Тесты: approval-цикл, settle-up создаёт ровно одну операцию |

**DoD:** ребёнок отправляет запрос → взрослый одобряет → операция и
баланс сходятся; без сети запрос ждёт и не теряется.

### 9.7. S6 — Контроль и предсказуемость (7–9 дн)

| Шаг | Работа |
|---|---|
| 6.1 | `ReconcileSheet` + пункт в action sheet счёта + «Сверено: дата» |
| 6.2 | Подписки: колонки, форма, бейдж, задача «Отменить» |
| 6.3 | Отчёт недели по людям (расширение `reports_screen`) |
| 6.4 | Аномалия: категория > среднего за 3 мес × 1.4 |
| 6.5 | Шаблоны `home_subscriptions`, `home_loan` |
| 6.6 | `month_closing_screen`: перенос остатков (`Budget.rollover`) |

**DoD:** сверка создаёт одну корректировку; подписка даёт задачу
«Отменить» за N дней; отчёт недели показывает людей.

### 9.8. S7 — Серверная волна (отдельно, после S6)

Не входит в текущий объём, но закладывается архитектурно:

- `meaxis_space_members` (сопоставление `sync_user_id ↔ member_id`);
- push/SSE для approval и «добавили дело»;
- серверные уведомления вместо «узнаешь при синхронизации».

**Итого до S6: 43–51 человеко-день** ≈ 9–11 недель.

### 9.9. Граф зависимостей

```
S0 ──► S1 ──┬──► S2 ──► S3 ──► S4 ──► S5 ──► S6
            └──────────────────────────┘
S1 обязателен для S2 (активный участник в списках),
S3 независим от S2 (можно параллелить 2 разработчиками),
S4 требует S2+S3 (шаблоны создают списки, события, привычки),
S5 требует S1+S2 (карманные = бюджет + списки),
S6 требует S1+S3+S5.
```

---

## 10. Тест-план

### 10.1. Юнит-тесты (обязательные)

| Файл | Что проверяет |
|---|---|
| `test/money_scope_test.dart` (new) | инвариант `all = shared + personal`; `hidden` в `personal`; старые записи → `shared` |
| `test/lists_convert_test.dart` (new) | `convertDoneToTransaction`: пусто / частично / всё; сумма; тег `list`; повторный вызов не дублирует |
| `test/habit_quant_test.dart` (new) | серия по неделям; `min_per_week` не рвёт; `period=day` совместим со старым поведением |
| `test/template_applier_test.dart` (new) | двойное применение = 0 новых; отмена удаляет только созданное; id детерминированы |
| `test/requests_test.dart` (new) | approve → одна операция; decline → без операции; повторный approve не дублирует |
| `test/migrations_test.dart` (расширить) | v8→v9 на копии реальной БД; идемпотентность; новые таблицы есть; старые данные целы |
| `test/finance_free_balance_test.dart` (расширить) | `scope` по умолчанию = прежнее поведение |
| `test/smart_reminder_dashboard_test.dart` (расширить) | правило «не хватает на платёж»; «80% лимита» |

### 10.2. Ручной smoke (каждый спринт)

1. Чистая установка → онбординг → шаблон → данные на главной.
2. Обновление с v8 (реальная БД с 3 месяцами данных) → ничего не
   потеряно, суммы совпадают с прежними.
3. Соло-режим: ни одного нового блока, кроме чипа ритуала.
4. Два устройства: список, событие, привычка, запрос — доезжают.
5. Тёмная тема + крупный шрифт: новые экраны не ломаются.

### 10.3. Критерии «не сломали»

- `flutter analyze --no-pub` — 0 ошибок.
- `flutter test` — всё зелёное.
- Суммы на главной и в отчётах до/после апгрейда БД **идентичны**
  (сравнение скриншотом/числами).
- Ни один существующий экран не потерял функцию.

---

## 11. Риски и откаты

| Риск | Признак | Мера |
|---|---|---|
| Семья без push | «партнёр не узнал сразу» | честная подпись в UI + локальное уведомление после pull; push — S7 |
| Смешение «кто потратил» и «чей счёт» | суммы в отчётах не сходятся | два разных поля, в UI подписи «Счёт» и «Кто»; тест инварианта |
| `hidden` ломает агрегаты | баланс не сходится | `hidden` входит в `personal`, исключается из `shared`; тест |
| Шаблоны создают мусор | пользователь применил 5 шаблонов | детерминированные id + «Отменить» |
| Рост таблиц в синке | +4 таблицы | одна волна, единый `sync_tables.dart`, smoke на 2 устройствах |
| Сложный онбординг | «час настройки» | 3 вопроса, «Настрою позже», шаблон по умолчанию |
| Событие ломает канбан | события в колонках | явный фильтр `kind` + тест |

**Откат фичи:** скрыть вход (флаг в `SettingsController`), данные
остаются. **Откат миграции:** `.bak`-копия создаётся до апгрейда.

---

## 12. Метрики приёмки

| Метрика | Цель 3 мес | Как мерить |
|---|---|---|
| Первая операция < 60 сек от установки | ≥60% | локальный счётчик в `sync_state` |
| Применён ≥1 шаблон | ≥40% | `sync_state['template_applied:*']` |
| Пространство с 2+ устройствами | ≥25% | `spaceStats` |
| Ритуал «неделя» 2 недели подряд | ≥30% | маркеры ритуалов |
| Позиций списка отмечено / создано | ≥50% | `foc_list_items` |
| Доля операций с `memberId` в семейном режиме | ≥90% | `fin_transactions` |

---

## 13. Открытые вопросы (нужны ответы до S1)

1. Семья в реальности — одно устройство или у каждого своё? (влияет на
   приоритет S7)
2. «Общий котёл» — общие **счета** или общие **бюджеты** при раздельных
   картах?
3. Ребёнок: отдельное устройство или «взрослый вводит за него»?
4. Конверты с переносом остатка (YNAB-стиль) — нужны или хватает лимитов
   на период?
5. Мультивалютность: доделывать или убрать поле из UI?
6. Готовы ли к миграции v9 с теневым бэкапом в ближайший месяц?
7. Основной режим первых пользователей: соло или семья? Что полируем
   первым.

---

## 14. Чек-лист «не сломать» (для каждого PR)

- [ ] Нет новых вкладок в `RootShell`.
- [ ] Все новые виджеты — из `lib/app/ui.dart`.
- [ ] Все новые колонки nullable, с дефолтом в `fromMap`.
- [ ] Новая таблица добавлена в `sync_tables.dart` (+ softDelete/composite).
- [ ] Новая сущность попадает в бэкап (JSON) и восстанавливается.
- [ ] Соло-режим не показывает новых блоков.
- [ ] `flutter analyze` = 0 ошибок, `flutter test` зелёный.
- [ ] Обновление с v8 проверено на реальной БД.
- [ ] Спека в `docs/specs/` добавлена.
