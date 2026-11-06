# S5 — Settle-up между участниками и карманные деньги

## Цель

Два семейных сценария, которых не хватало: «кто кому должен» с одной кнопкой
закрытия встречных долгов, и личный бюджет ребёнка (карманные) с начислением.

## Settle-up

1. `lib/core/calculators/settle_up_calculator.dart` — чистые вычисления без БД:
   - `netBalances(...)` — сальдо каждого участника по внутренним долгам;
   - `minimalTransfers(...)` — минимальный набор переводов для расчёта;
   - `pairwiseSettle(...)` — сальдо одной пары;
   - `SettleUpTransfer(fromMemberId, toMemberId, amountMinor)`.
2. `FinanceStore.settleUp(fromMemberId, toMemberId)`:
   - `diff = открытые долги (owner=from, counterparty=to) − обратные`;
   - создаёт пару транзакций: `income` у `from` и `expense` у `to`;
   - теги `['settle', 'settle:<from>:<to>']`, заметка «Settle-up: {from} → {to}»;
   - закрывает все открытые внутренние долги обоих направлений
     (`_closeDebtSilently`, без лиш notify-шторма).
   - `memberById(id)` — публичный геттер рядом с `accountById`.
3. UI (`lib/features/loans/debts_screen.dart`): кнопка «Кто кому должен»
   (`arrow_left_right`, оранжевая) → `showAppActionSheet` по парам активных
   участников → подтверждение с суммой → `store.settleUp` → `showAppAlert`.
4. `debt_form_screen.dart`: поле контрагента внутри семьи (`_counterpartyMemberId`).
   При выборе ребёнка тип автоматически ставится «Мне должны», `counterparty`
   заполняется именем участника — долг становится машиночитаемым для settle-up.

## Карманные деньги

`member_detail_screen.dart`, секция «Карманные» (`_PocketCard`):

- личный бюджет ребёнка: `Budget(ownerMemberId: ребёнок, visibility: personal)`
  с периодом месяц/неделя;
- прогресс считается через `store.expensesForMember(from, to, memberId)`;
- начисление — транзакция `income` с тегом `['pocket']` на выбранный счёт
  (`_pickAccountId`, по умолчанию личный счёт родителя);
- карточка показывает лимит, потрачено, остаток и кнопку начисления.

## Шаблоны

В `template_registry.dart` добавлены `family_kid_pocket`, `family_settle`,
`home_birthday`, `home_trip` (всего 16 до этапа S6.5).

Расширения модели шаблона: `TemplateStep.ownerSlot` (чьим будет элемент),
новый `TemplateStepKind.debt`. Апплаер научился `_resolveSlots(activeMemberId)`
по таблице `fin_members` (слоты `self`/`partner`/`child`), `_slot(name)` и
`_memberNames` для подписи контрагента долга.

## Проверка

- `flutter analyze --no-pub` — без замечаний.
- `flutter test test/settle_up_test.dart` — 8/8 passed.
