# Home Topbar Simplify (Dashboard)

## Задача

Упростить верхний action row на главной (`MeAxisDashboardScreen`): оставить только две основные кнопки,
убрать кнопку поиска/CommandPalette.

## Изменения

1. В `lib/features/meaxis/meaxis_dashboard_screen.dart`:
   - `_Header`:
     - удалён параметр `onSearch` и связанный метод `_openSearch`;
     - удалена кнопка поиска (`CommandPalette.show`);
     - кнопка быстрого ввода: иконка `CupertinoIcons.money_dollar_circle` (вместо `arrow_down_doc`),
       цвет `colors.green`;
     - кнопка добавления задачи: `+`, цвет акцента (`colors.accent`), `onTap: onAddTask` сохранён.
   - импорты `command_palette.dart` и `unified_search_screen.dart` удалены.

## Затронутые файлы

- `lib/features/meaxis/meaxis_dashboard_screen.dart`
- `docs/specs/2026-11-10-home-topbar-simplify.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub`
- `flutter test`