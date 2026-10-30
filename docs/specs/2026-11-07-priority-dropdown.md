# Priority Dropdown (Task Detail)

## Задача

В карточке задачи (`TaskDetailScreen`) заменить `CupertinoSegmentedControl<TaskPriority>` на выпадающий список приоритетов через `CupertinoActionSheet`.

## Изменения

1. В `lib/features/focus/tasks/task_detail_screen.dart`:
   - `SectionLabel('Приоритет')` + `AppCard` содержит `GestureDetector`;
   - по нажатию открывается `showCupertinoModalPopup` с `CupertinoActionSheet`;
   - список `TaskPriority.values` (low, medium, high, urgent);
   - текущий приоритет выделен индикатором (`checkmark`) и `isDefaultAction`;
   - выбор вызывает `_changePriority(selected)`;
   - в карточке отображается текущий приоритет + chevron.

## Затронутые файлы

- `lib/features/focus/tasks/task_detail_screen.dart`
- `docs/specs/2026-11-07-priority-dropdown.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub` 0 errors
- `flutter test`
