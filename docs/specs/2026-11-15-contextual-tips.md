# Contextual Tips for Empty States

## Задача

Улучшить UX пустых экранов, передавая контекстуальные подсказки
в `EmptyState` через параметр `tip` (только там, где пустое состояние
есть и подсказка уместна).

## Изменения

Обновлены call-sites `EmptyState` с `tip`:

- `lib/features/accounts/accounts_screen.dart` — "Добавьте первый счёт для учёта расходов."
- `lib/features/categories/categories_screen.dart` — "Категории можно архивировать и восстанавливать."
- `lib/features/transactions/transactions_screen.dart` — "Запись операции занимает пару секунд."
- `lib/features/recurring/recurring_screen.dart` — "Здесь регулярные доходы и расходы."
- `lib/features/focus/tasks/tasks_screen.dart` — "Нажмите +, чтобы создать задачу."
- `lib/features/goals/goals_screen.dart` — "Цели помогают накопить."
- `lib/features/members/members_screen.dart` — "Добавьте участников семьи."
- `lib/features/budgets/budgets_screen.dart` — "Установите лимит на месяц."

## Проверки

- `dart format`
- `flutter analyze --no-pub`
- `flutter test`