# Transaction Tag Filter

Фильтр операций по тегам в `TransactionsScreen`, аналогичный фильтрам по счёту/категории/месяцу.

- Состояние: `String? _tagFilter; // null => all`.
- Доступные теги собираются из
  `store.transactions.map((t) => t.tags).expand((tags) => tags).where((tag) => tag.isNotEmpty).toSet()`.
- Фильтрация `filtered`: если `_tagFilter != null` и `!t.tags.contains(_tagFilter)`, операция исключается.
- Выбор: метод `_pickTagFilter(FinanceStore store)` с `CupertinoPicker`, значение `null` = «Все теги».
- UI: кнопка в `filtersAndSearch()` рядом с фильтрами счёта/категории/месяца, подпись
  `_tagFilter == null ? 'Все теги' : _tagFilter!`.