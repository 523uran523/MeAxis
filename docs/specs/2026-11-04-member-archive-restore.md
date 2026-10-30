# Member Archive / Restore

Архивирование и восстановление участников семьи через существующий soft-delete (`deleted_at`), без новой колонки схемы.

- `MemberRepository`: `restore(String id)` -> `UPDATE fin_members SET deleted_at=NULL`; `allDeleted()` -> `SELECT ... WHERE deleted_at IS NOT NULL ORDER BY created_at`.
- `FinanceStore`: `restoreMember(String id)` восстанавливает строку в БД, обновляет `members`/`archivedMembers` из репозитория, enqueue sync upsert, `notifyListeners`; `deleteMember` уже soft-deletes и обновляет списки.
- `MembersScreen`: активный список как раньше; при `archivedMembers.length > 0` кнопка переключения архива; в архивном списке строка с badge «Архив» и кнопкой «Восстановить».
- Форма участника не меняется: «Удалить» по-прежнему выполняет soft delete.