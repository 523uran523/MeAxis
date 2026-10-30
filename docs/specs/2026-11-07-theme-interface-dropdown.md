# Theme/Interface Dropdown (Settings)

## Задача

В глобальных настройках (`lib/features/settings/settings_screen.dart`) заменить
колёсные выборщики (wheel pickers) `CupertinoPicker` для режима темы
(`AppThemeMode`) и режима интерфейса (`AppInterfaceMode`) на выпадающие списки
через `CupertinoActionSheet` по аналогии с `_pickCurrency` и dropdown приоритета
в `task_detail_screen.dart`.

## Изменения

1. В `lib/features/settings/settings_screen.dart`:
   - `_pickThemeMode`: открывает `showCupertinoModalPopup` с
     `CupertinoActionSheet`, список `AppThemeMode.values`;
   - `_pickInterfaceMode`: аналогично для `AppInterfaceMode.values`;
   - текущее значение выделено индикатором `checkmark` и `isDefaultAction`;
   - выбор вызывает `setThemeMode`/`setInterfaceMode`;
   - в тайлах отображается текущее значение + chevron.

## Затронутые файлы

- `lib/features/settings/settings_screen.dart`
- `docs/specs/2026-11-07-theme-interface-dropdown.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub` 0 errors
- `flutter test`
