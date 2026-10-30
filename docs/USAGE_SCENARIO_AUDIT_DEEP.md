# MeAxis — глубокий аудит интерфейса и полноты данных (по коду)

Аудит по инициативе пользователя. Все пути указаны относительно `C:\Users\523ur\Documents\MyProjects\MeAxis`.

## Краткая сводка
- Обнаружены gaps, где модель поддерживает операцию, но UI не даёт к ней доступа.
- Ключевые проблемы: неполные CRUD, отсутствующие фильтры/поиск, несогласованность lifecycle (project/tag/habit/subtask), неполные формы, отсутствие undo/export, Yandex sync только finance.

## Основные находки (группы)
### Accounts
- `AccountsScreen` пустое состояние без CTA.
- `AccountFormScreen`: цвет/иконка не редактируются; архив только в одну сторону, архивированные не группируются.
- `FinanceStore`/`AccountRepository` поддерживают удаление, UI не даёт.

### Categories
- `CategoryFormScreen` не сохраняет `icon`, `isArchived`, `updatedAt`.
- Нет списка архивных категорий/восстановления и удаления (store delete absent).
- Нет поиска/фильтров.

### Members
- Постоянное удаление без soft-delete/restore UI.
- Поля только имя/роль/цвет.

### Transactions
- `FinanceTransaction.tags` всегда `[]` при edit; нет tag input.
- Фильтры: нет member/tag/type/date range/amount/receipt.
- `undoLastTransactionDelete` реализован в store, но не связан с UI.
- Пустое состояние без CTA.

### Budgets
- `BudgetFormScreen` жёстко month/current month; period/month не выбираются.
- Screen показывает только текущий месяц, нет навигации.
- `spentForBudget` только expense categories; копирование бюджета нет.

### Recurring
- `payRecurring` есть в store, но UI не даёт оплатить.
- Список без фильтров/поиска.
- Форма не поддерживает transfer recurring.

### Loans
- `LoanDetailScreen`: нет edit/delete despite store methods.
- Loan payments без edit/delete, early payment без влияния на баланс? UI.
- Repository soft-delete, UI без archive grouping.

### Debts
- `DebtsScreen`: строки не открываются на редактирование; только pay.
- `DebtFormScreen`: нет `accountId` и `note`, редактирование перезаписывает remainingMinor.
- Undo delete реализован, но не выведен.

### Goals (finance)
- `GoalFormScreen` не поддерживает accountId/note; contributions ручные.
- `Undo goal delete` не выведен.
- Нет archive/trash UI.

### Unified goals
- Создание только title/target; большинство полей не редактируются.
- Нет edit/delete/update progress and task linkage.

### Monthly plan
- `PlanItemFormScreen` не поддерживает memberId/actualMinor, сбрасывает sortOrder.
- Нет delete в UI despite store.

### Financial tasks
- Нет edit after creation.
- `_focusTasks` берётся один раз.

### Projects/tags/habits
- Project color не редактируется; tag color fixed; habit lifecycle неполный (нет rename/archive/delete).
- Subtasks: нет rename/reorder.

### Tasks/focus
- Duration/all-day/startAt/pinned/assignee не редактируются.
- Status review не показан в process view.
- Нет вложений/assignee.

### Reports/insights
- Reports только current month; нет selector/drill-down/export.
- Insights period ok, но no cross-link.

### Finance calendar
- Only recurring + deadlines, нет budgets/debts/savings events; tap пустой.

### Settings/backup/csv/sync
- finance JSON backup не включает loan payments (`[]`).
- focus has no CSV import.
- finance CSV import weak type inference/account fallback.
- Yandex sync only finance; focus data not included.
- Duplicate “Пересчитать балансы”.
- clearAll only sessions; no clear transactions only.

### Onboarding/tips/empty states
- 4 статических onboarding-страницы; нет contextual tips on empty screens.
- Accounts/transactions/categories/etc. missing CTA.

### Undo lifecycle summary
- Transactions/debts/goals undo реализованы store-level, но UI не выводит.
- Accounts/categories have no delete at all.
