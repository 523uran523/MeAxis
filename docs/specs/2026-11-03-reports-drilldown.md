# Reports Drill-Down by Category

Отчёт «Расходы по категориям» на `ReportsScreen` стал интерактивным: каждая категория открывает список операций, отфильтрованный по этой категории.

- `TransactionsScreen` принимает `String? initialCategoryFilter`; при наличии значения оно применяется к `_categoryFilter` в `initState` (без дублирования инициализации состояния).
- В `reports_screen.dart` импортирован `TransactionsScreen`.
- В рендеринге `topCats` карточка категории использует `AppCard.onTap` и открывает `TransactionsScreen(initialCategoryFilter: e.key)` через `CupertinoPageRoute`.
  - Поддержан sentinel `'uncategorized'`: операции без категории фильтруются отдельно, а не смешиваются с «Все категории».
- Фильтрация операций выполняется `_categoryFilter` с поддержкой sentinel для некатегоризованных расходов.