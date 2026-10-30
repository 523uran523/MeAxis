# Budget Periods: month/week/year

## Цель

Расширить бюджеты для поддержки периодов `month`, `week`, `year`.

## Входит

1. `FinanceStore.expensesForRange(from, to, {categoryId})`.
2. `spentForBudget` ветки по `b.period`.
3. `BudgetFormScreen` segmented control period + генерация periodKey.
4. `BudgetsScreen` фильтр бюджетов по выбранному месяцу.
5. Spec doc.

## Не входит

- Schema migrations.
- New dependencies.

## Файлы

- lib/state/finance_store.dart
- lib/features/budgets/budget_form_screen.dart
- lib/features/budgets/budgets_screen.dart
- docs/specs/2026-11-03-budget-periods.md

## Критерии

- flutter analyze --no-pub 0 errors.
- flutter test passes.