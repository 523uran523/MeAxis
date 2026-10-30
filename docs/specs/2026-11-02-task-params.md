# Task Params Edit

Добавлено пользовательское редактирование полей `allDay`, `durationMinutes`, `pinned` в карточке задачи.

- Поля состояния: `_durationController` (TextEditingController) с dispose.
- `_toggleAllDay(bool v)` => `store.updateTask(task.copyWith(allDay: v))`.
- `_togglePinned(bool v)` => `store.updateTask(task.copyWith(pinned: v))`.
- `_editDuration()` — диалог с контроллером (текст числа), OK: parse int и `updateTask(durationMinutes: value)`, пустая строка => null.
- UI-блок `SectionLabel('Параметры')` с AppCard между блоками «Дедлайн» и «Повторение».