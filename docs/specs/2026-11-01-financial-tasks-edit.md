# Financial Tasks Edit

Добавлено редактирование `FinancialTask` (только неоплаченных).

- `_AddFinancialTaskPage` принимает `initial: FinancialTask?` и предзаполняет amount/account/category/task.
- `_FinancialTasksScreenState._editFinancialTask(task)` проверяет `isPaid`, показывает alert при оплаченной, иначе открывает форму и сохраняет изменения.
- В карточке добавлена иконка edit (CupertinoIcons.pencil) рядом с delete.
- Фин. логика переключения оплаты не изменена.