# S6 — Контроль: сверка, подписки, отчёты по людям, аномалии, перенос остатков

## 1. Сверка счетов («Сверено: дата»)

- Новый `lib/features/accounts/reconcile_sheet.dart`: `showReconcileSheet(context, account)`
  на `showCupertinoModalPopup` (не `showModalBottomSheet` — только Cupertino).
  Вводит фактический баланс (`tryParseMoneyToMinor`), дату (`showAppDatePicker`);
  при расхождении создаёт одну корректирующую транзакцию с тегом `['adjustment']`
  на полдень выбранного дня, затем обновляет `Account.reconciledAt`.
- `Account.reconciledAt` (`INTEGER`, колонка `reconciled_at`), добавляется в
  `migrateV8ToV9` через `addColumnIfMissing`; `schemaVersion` поднят до 10,
  при этом `createSchemaForTest` остаётся на v9 (тесты не зависят от новой миграции).
- `accounts_screen.dart`: оба входа сверки ведут в sheet, `_accountSubtitle`
  печатает «Сверено: дд.мм.гггг», в деталях — `Pill('Сверено')`. Старая
  inline-функция `_reconcile` удалена вместе с импортом `transaction.dart`.

## 2. Подписки

- Форма (`recurring_form_screen.dart`): поле названия, сегмент вида
  `AppSegmented<RecurringKind>` (платёж / подписка / доход), секция «Подписка»
  с `trialEndsAt`, `cancelBeforeDays`, `autoRenew`; всё сохраняется в `RecurringPayment`.
- Список (`recurring_screen.dart`): бейджи `Pill('Подписка', purple)` и
  `Pill('Отменить до …', orange)` при оставшихся ≤14 днях; в actionsheet для
  подписок — «Отменить подписку» (`isActive = false`) и «Напомнить об отмене»,
  которое создаёт задачу `FocusStore.createTask` с дедлайном `cancelDeadline`
  и маркером `remind_cancel:<id>` в описании (защита от дублей).
- Плитка «Регулярные платежи» добавлена в «Ещё» → «Финансы».

## 3. Отчёт по людям и аномалии

- Новый `lib/core/calculators/anomaly_detector.dart`:
  `AnomalyCalculator.detectForMonth({transactions, month, categoryName})` —
  среднее по трём предыдущим месяцам, порог `thresholdMultiplier = 1.4`;
  категории без истории не участвуют. Есть `averageByCategoryForMember`.
- `reports_screen.dart`: секция «Аномалии» (после «Рост расходов») и секция
  «Неделя по участникам» (`_MemberReportTile`) при `store.isFamilyMode`
  и двух и более участниках — заменила прежнюю «По участников»; метод
  `_memberTotal` удалён как дублирующий.

## 4. Перенос остатков (rollover)

- `FinanceStore.rolloverBudgetsFrom(periodKey)` — идемпотентный перенос остатка
  в следующий период в стиле YNAB: новый лимит = обычный + остаток, id
  `newDeterministicId('rollover', '<budgetId>:<nextKey>')`; учитывается
  `Budget.rollover`.
- `FinanceStore.rolloverCandidates(periodKey)` — что можно перенести
  (`({Budget budget, int remainingMinor})`).
- `month_closing_screen.dart`: секция «Перенос остатков» со сводкой
  `rolloverTotal`, `pluralRu` и `_rollover(store, count)` под `_busy`.

## 5. Шаблоны S6.5

- `TemplateStep`: `annualRatePercent`, `termMonths`, `loanType`;
  `TemplateStepKind.loan` («Кредит»).
- Апплаер: `_loans = LoanRepository`, case `loan` (создаёт `Loan` на первый
  счёт, `remainingMinor = principalMinor`), `_firstAccountId` теперь заполняется
  и для кредита.
- Новые шаблоны: `home_subscriptions` (две подписки с `cancelBeforeDays` +
  две задачи контроля + список «Документы подписок») и `home_loan`
  (кредит + ежемесячный автоплатёж + задача проверки остатка).
- `SettingsController.templatesApplied` (ключ `applied_templates`) — ставится
  апплаером при непустом результате, используется в онбординге/«Ещё».

## Проверка

- `flutter analyze --no-pub` — без замечаний после всех пунктов.
- `flutter test` — полный прогон зелёный.
