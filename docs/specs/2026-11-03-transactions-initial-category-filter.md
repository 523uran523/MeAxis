# ТЗ: фильтр операций по начальной категории (drill-down из отчётов)

## Цель
Открыть экран Операции с предустановленным фильтром по категории из карточки
топ-категории отчётов.

## Реализация
- Файл: `lib/features/transactions/transactions_screen.dart`.
  - `TransactionsScreen` принимает `initialCategoryFilter` (nullable `String`).
  - В `initState` значение помещается в `_categoryFilter`, если оно не пусто.
  - Поддержан sentinel `'uncategorized'` (ключ, используемый `FinanceStore.expenseByCategory`):
    фильтруются операции без категории.
- Файл: `lib/features/reports/reports_screen.dart`.
  - Импортирован `TransactionsScreen`.
  - Карточки топ-категорий расходов тапабельны: открывают `TransactionsScreen`
    через `CupertinoPageRoute` с `initialCategoryFilter: e.key`.
  - Неизвестные/архивные категории по-прежнему отображаются с меткой «Без категории».

## Критерии приёмки
- `flutter analyze --no-pub` без новых ошибок.
- Тап по карточке топ-категории открывает экран Операции с установленным фильтром категории.
