# Recurring Filters

Экран `RecurringScreen` переведён в `StatefulWidget`. Фильтрация регулярных платежей по поисковому запросу и типу (доход/расход/все).

- Состояние: `TextEditingController _search` (dispose), `String _query`, `TransactionType? _typeFilter` (null => all), derived `List<RecurringPayment> _filtered`.
- Поиск через `CupertinoSearchTextField` над списком, поиск по title/note/категории/счёту.
- Тип фильтруется `CupertinoSlidingSegmentedControl<TransactionType?>` (Все/Доход/Расход).
- Empty state через `EmptyState`.
- Сохранены behaviours: pay (`store.payRecurring`), delete (`Dismissible` + `store.deleteRecurring`), edit (tap -> `RecurringFormScreen`).