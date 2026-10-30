# Empty State Contextual Tips

## Задача

Добавить в виджет `EmptyState` (lib/app/ui.dart) необязательный параметр
`String? tip` и отрисовать подсказку (маленький текст, вторичный цвет)
 между сообщением и действиями. Обновить ключевые пустые состояния
 (счета, категории, операции, регулярные платежи, бюджеты, цели, кредиты,
 долги) контекстуальными подсказками.

## Изменения

1. В `lib/app/ui.dart`:
   - `EmptyState` получил optional `String? tip` (default null).
   - Между `message` и `actions` отрисовывается `tip` (fontSize 13,
     color secondaryLabel), если непустой.

2. Обновлены call-sites с tip:
   - accounts_screen.dart
   - categories_screen.dart
   - transactions_screen.dart
   - recurring_screen.dart
   - budgets_screen.dart
   - goals_screen.dart
   - loans_screen.dart
   - debts_screen.dart

## Затронутые файлы

- `lib/app/ui.dart`
- `lib/features/accounts/accounts_screen.dart`
- `lib/features/categories/categories_screen.dart`
- `lib/features/transactions/transactions_screen.dart`
- `lib/features/recurring/recurring_screen.dart`
- `lib/features/budgets/budgets_screen.dart`
- `lib/features/goals/goals_screen.dart`
- `lib/features/loans/loans_screen.dart`
- `lib/features/loans/debts_screen.dart`
- `docs/specs/2026-11-15-empty-state-contextual-tips.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub`
- `flutter test`