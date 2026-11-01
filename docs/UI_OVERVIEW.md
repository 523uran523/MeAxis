# MeAxis — обзор UI и потоков

Краткий каталог экранов и их основных элементов. Аппетирован к `APP_OVERVIEW.md`.

## 1. Навигация (root_shell.dart)
- **5 вкладок на мобильном**, боковая при ширине ≥ 700px.
- Tab 1: `MeAxisDashboardScreen`
- Tab 2: `Focus/today/today_screen.dart`
- Tab 3: `finance/home/finance_home_screen.dart`
- Tab 4: `meaxis/insights_screen.dart`
- Tab 5: `meaxis/meaxis_more_screen.dart`

## 2. Главная (Dashboard)
- _Header: заголовок `MeAxis`, дата, поиск, быстрый ввод, «+ задача».
- `_FreeBalanceCard`: свободный баланс (gradient, кликабельный — разбивка).
- `_RemindersBlock`: до 3 предупреждений (перегруз/платёж/цель).
- «Дела на сегодня»: список ≤6 с overdue counter, ▶/✓, листинг, тап → детали.
- 2 карточки (фокус / бюджет): прогресс vs day goal, неоплаченные бюджеты.
- «Платежи»: ≤4 карточек, Pay button + unpay.
- «Цели»: ≤3, прогресс.
- Row buttons: `Цели`, `Бюджет`.

## 3. Задачи (Today)
- Верх: переключатель free/portfolio? каждый экран — свой.
- Timer top: 25/45/... + старт/пауза; progress к дневной цели.
- Секции: Просрочено / Сегодня / Завтра / Без даты ( collapsible).
- Quick add ( titular).
- Timeline (`today_timeline.dart`) — drag timeline.
- Status change (in today tasks).
- Missed reminders → диагностика (ReminderDiagnosticsScreen).

## 4. Финансы (Finance home)
- Month card: Доход / Расход / Итог.
- PrimaryButton `Добавить операцию`.
- Секции «Деньги» / «Ещё»:
  - Операции, Счета, Регулярные, Бюджеты, Категории
  - Участники, Кредиты, Долги, Общие цели
  - План месяца
  - Quick entry sheet
- FreeBalanceWidget подробно.

## 5. Итоги (Insights)
- Segmented → dropdown: День / Неделя / Месяц / Год.
- Text `_rangeLabel`: текущий период + сравнение.
- Деньги за период: Доходы, Расходы, Остаток + delta %.
- Топ-5 категорий (progress).
- Динамика: bar-chart (расходы vs минуты) по бакетам.
- Продуктивность: минуты / сессии / серия / задач закрыто / активных.
- Цели: прогресс, Va tt.
- Button row: Отчёты, Статистика — упция: `PremiumGate.push` (где применимо).

## 6. Ещё (More)
- Верт. шапка MeAxis (логотип, pill-лицензия).
- Секция «Задачи и фокус»:
  - Поиск, Инбокс, Канбан
  - (advanced only) Обзор недели, История, Статистика
  - Управление, Настройки фокуса
- Секция «Финансы»:
  - Бюджет задач, Общие/Финансовые цели, Регулярные, Категории, Участники, Кредиты, Долги
- «Приложение»:
  - Настройки, Премиум-экземпляр лицензии/ paywall, Документы, О MeAxis.

## 7. Создание/редактирование сущностей
- AccountForm (cash/card/deposit), TX form (income/expense/transfer), Category form ( expense/type, color, icon)
- Budget form, Recurring form (frequency/add reminders), Loan form, Debt form.
- Goal & UnifiedGoal form.
- PlanItem form.
- Task detail: project, priority, deadline/time, estimate, tags, subtasks, remind, archive, duplicate, recurrence `RepeatRule` + endAt/endCount.
- Management screen: projects, tags, habits+checkins.

## 8. Premium & Profile screens
- Paywall screen (тарифы, Free vs Premium, кнопки "Купить"/"У меня есть ключ")
- License screen (gate/management). 
- Legal screen (Policy + terms).

## 9. Настройки (Settings)
- Themes (System/Light/Dark), interface mode (Simple/Standard/Advanced), DND, auto-backup (weekly cron), reminders, currency & rates, category rules, family passphrase, lock/PIN/biometric, Yandex OAuth & sync, CSV import/export, onboarding, license, legal.

## 10. Lock/Security
- `LockScreen` (unlock at start, lock on pause).
- Settings toggle `lockEnabled`, PIN hash (SHA256).

## 11. Widget service
- Home widget push balance + active account count + tasks today + focus minutes; Android provider `MeAxisWidgetProvider`; backgrounded on app start/resume.

## 12. Документы
- `docs/APP_OVERVIEW.md` (merge summary)
- `docs/UI_OVERVIEW.md` (этот файл)
- `docs/DB_SCHEMA_V8.md`, `docs/LICENSING.md`, `docs/RELEASE_CHECKLIST.md`, `docs/ROADMAP_REMAINING.md`, `docs/DEVELOPMENT_LOG.md`, `docs/PRIVACY.md`, `docs/TERMS.md`.

## 13. Ost Dynamics
- **Done**: Core merge, integration, licensing, insights periods, FreeBalance, limits/guards, widget scaffold, web/android build, archived OLD projects.
- **Left (P0/P1/P2)**: see `docs/ROADMAP_REMAINING.md`; verify device tests, release keystore, iOS, store materials, a11y.

*Все пути даны относительно `lib/`; `OLD/` — архив старых src для traceability, исключён из analyze.*