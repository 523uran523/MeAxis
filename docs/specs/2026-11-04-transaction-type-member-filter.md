# Transaction Type and Member Filter

Фильтры операций в `TransactionsScreen` по типу операции и члену семьи, аналогично существующим фильтрам.

- Состояние: `TransactionType? _typeFilter; // null => all` и `String? _memberFilter; // null => all`.
- Фильтрация `filtered`: операция исключается, если `_typeFilter != null` и `t.type != _typeFilter`; если `_memberFilter != null` и `t.memberId != _memberFilter`.
- Выбор типа: метод `_pickTypeFilter()` с `CupertinoPicker`, значения `null` / доход / расход; подпись «Всё» / «Доход» / «Расход».
- Выбор члена семьи: метод `_pickMemberFilter(FinanceStore store)` с `CupertinoPicker`, значение `null` = «Все члены» и список `store.members`.
- UI в `filtersAndSearch`: сегмент `Всё` / `Доход` / `Расход` и кнопка «Член семьи», открывающая picker.
- Фильтры применяются к `filtered` вместе с остальными фильтрами.