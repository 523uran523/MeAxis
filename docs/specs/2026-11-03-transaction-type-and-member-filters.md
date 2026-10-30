# Transaction Type and Member Filters

Фильтрация операций в `TransactionsScreen` по типу (доход/расход/все) и члену семьи.

- Файл: `lib/features/transactions/transactions_screen.dart`.
- Состояние:
  - `TransactionType? _typeFilter; // null => all`
  - `String? _memberFilter; // null => all`
- Фильтрация `filtered`:
  - если `_typeFilter != null` и `t.type != _typeFilter`, операция исключается;
  - если `_memberFilter != null` и `t.memberId != _memberFilter`, операция исключается.
- Выбор:
  - `_pickTypeFilter()` с `CupertinoPicker`, значения `null` («Всё»), `TransactionType.income` («Доход»), `TransactionType.expense` («Расход»).
  - `_pickMemberFilter(FinanceStore store)` с `CupertinoPicker`, значение `null` = «Все члены», далее члены семьи из `store.members` (без удалённых).
- UI в `filtersAndSearch()`:
  - `CupertinoSlidingSegmentedControl<int>` с сегментами «Всё»/«Доход»/«Расход»;
  - кнопка-фильтр «Член семьи» («Все члены» при `null`), открывающая `_pickMemberFilter`.
- Критерии приёмки:
  - `flutter analyze --no-pub` без новых ошибок;
  - фильтры применяются к `filtered`.