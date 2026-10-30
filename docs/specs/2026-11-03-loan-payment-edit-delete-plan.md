# План: редактирование/удаление платежей по кредиту
## Статус
Технически API y for редактирования/удаления платежей не реализованы.

## Необходимые изменения
1. Модель `LoanPayment`: добавить `updatedAt`, `deletedAt`, `copyWith`.
2. Repository: `deletePayment(id)` (soft delete), `payments()` фильтр `deleted_at IS NULL`.
3. FinanceStore: `updateLoanPayment(payment, updatedLoan)`, `deleteLoanPayment(paymentId, updatedLoan)`, пересчёт `remainingMinor` и месяцев.
4. Sync: upsert/delete + merge.
5. Backup: учёт deleted payments.
6. UI: edit/delete в `loan_detail_screen` + confirmation.
7. Unit/integration tests.

## Feasibility
Низкоуровневый upsert возможен; целостный edit/delete — только после вышеперечисленного.