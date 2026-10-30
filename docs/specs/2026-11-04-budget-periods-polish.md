# Budget Periods Polish: month/week/year

## Цель

Сделать периоды бюджетов `month`, `week`, `year` полностью usable в UI и runtime:
корректная генерация `periodKey`, отсутствие сброса period selector, корректный
расчёт `spentForBudget` и релевантная фильтрация `BudgetsScreen`.

## Входит

1. `BudgetFormScreen`:
   - валидация `_period` и `_periodKey`;
   - `_normalizePeriodKey` для `YYYY-MM`, `YYYY-MM-DD` (Monday), `YYYY`;
   - `_pickMonth` не падает при невалидном месяце;
   - сохранение нормализованного `periodKey`.
2. `FinanceStore.spentForBudget`: безопасный разбор period/periodKey и расчёт за период.
3. `BudgetsScreen`: фильтрация month/week/year относительно выбранного месяца (week по пересечению с месяцем), month/year по периоду.
4. Spec doc.

## Не входит

- Schema migrations.
- Новые зависимости.
- Изменения других feature files.

## Файлы

- lib/features/budgets/budget_form_screen.dart
- lib/features/budgets/budgets_screen.dart
- lib/state/finance_store.dart
- docs/specs/2026-11-04-budget-periods-polish.md

## Критерии

- flutter analyze --no-pub 0 errors.
- flutter test passes.
- period selector сохраняет выбранное значение.
- нет invalid periodKey / defaultValue errors.
