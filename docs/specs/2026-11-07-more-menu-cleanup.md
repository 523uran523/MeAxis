# More Menu Cleanup (Ещё)

## Цель

В экране «Ещё» (root shell more screen, `lib/features/meaxis/meaxis_more_screen.dart`)
удалить пункты меню:

- «Инбокс» (`InboxScreen`);
- «Канбан-доска» (ранее открывал `TasksScreen`).

Сами файлы экранов, route handler'ы и остальные переходы не удаляются:
убираются только элементы меню `_Tile`.

## Изменения

- `lib/features/meaxis/meaxis_more_screen.dart`:
  - удалён пункт меню «Инбокс»;
  - удалён пункт меню «Канбан-доска»;
  - удалены неиспользуемые импорты `inbox_screen.dart` и `tasks_screen.dart`.

## Проверка ссылок

Проверено: прямые ссылки на пункты «Инбокс» и «Канбан-доска» как элементы меню
присутствовали только в `meaxis_more_screen.dart`. Остальные использования
`TasksScreen` (`today_screen.dart`, `finance_home_screen.dart`, `command_palette.dart`,
dashboard) являются отдельными переходами и не являются пунктами этого меню.

## Проверка

- `dart format`
- `flutter analyze --no-pub`
- `flutter test`
