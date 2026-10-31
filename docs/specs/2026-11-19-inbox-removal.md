# Inbox Removal (пункт 28)

## Цель

Полностью удалить экран Inbox (`InboxScreen`) и связанный с ним мёртвый код фильтрации "только Inbox" в `TasksScreen`.

## Что удалено

1. `lib/features/focus/inbox/inbox_screen.dart` — весь экран `InboxScreen` (быстрый захват задач без проекта/даты, список входящих, диалог распланирования). Папка `features/focus/inbox/` удалена, так как опустела.
2. В `lib/features/focus/tasks/tasks_screen.dart`:
   - параметр конструктора `initialInboxOnly`;
   - поле `widget.initialInboxOnly`;
   - состояние `_inboxOnly` и его инициализация в `initState`;
   - ветка фильтрации `if (_inboxOnly)` в `_filteredTasks` (выбор задач без дедлайна и проекта, не завершённых).

## Почему безопасно

- `inbox_screen.dart` не импортируется ни в одном Dart-файле в `lib/` и `test/` (проверка `grep "inbox_screen"` — совпадений в коде нет; маршруты в «Ещё»/навигации уже удалены в спеке 2026-11-07 more-menu-cleanup).
- Никакой код не передаёт `initialInboxOnly: true` — флаг был мёртвым кодом (использовался только внутри `tasks_screen.dart`).
- `lib/features/focus/review/review_screen.dart` использует слово "inbox" как концепт weekly review (задачи без дедлайна/проекта) — не трояно, остаётся без изменений.
- В `test/` нет ссылок на Inbox.

## Проверка

- `flutter analyze --no-pub` — 0 ошибок в затронутых файлах.
- `flutter test` — прогон зелёный.
