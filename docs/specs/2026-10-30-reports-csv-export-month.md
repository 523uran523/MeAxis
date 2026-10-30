# ТЗ: экспорт CSV за месяц в Отчётах

## Цель
Добавить кнопку «Экспорт CSV (месяц)» в навигацию экрана Отчёты.

## Реализация
- Файл: `lib/features/reports/reports_screen.dart`.
- Кнопка в `CupertinoNavigationBar.trailing`.
- Фильтрация `store.transactions` по `_month` (year/month).
- Вызов `BackupService.saveTransactionsCsv(filtered, accounts: store.accounts, categories: store.categories)`.
- try/catch + `showAppAlert` для success/error.

## Критерии приёмки
- `flutter analyze --no-pub` без новых ошибок.
- Кнопка отображается в навигации.
