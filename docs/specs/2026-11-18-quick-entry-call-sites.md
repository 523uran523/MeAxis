# Quick Entry call sites use opaque barrier

## Задача

Сделать быстрый ввод читаемым на всех местах вызова: открывать
`QuickEntrySheet` через статический `QuickEntrySheet.show(context)`,
который ставит непрозрачный `barrierColor`, вместо прямого
`showCupertinoModalPopup`.

## Изменения

- `lib/features/finance/home/finance_home_screen.dart`: `_quickEntry`
  теперь вызывает `QuickEntrySheet.show(context)`.
- `lib/features/meaxis/meaxis_dashboard_screen.dart`: `_openQuickEntry`
  уже вызывает `QuickEntrySheet.show(context)`.
- `lib/features/meaxis/command_palette.dart`: пункт «Добавить расход»
  вызывает `await QuickEntrySheet.show(ctx)`.

## Затронутые файлы

- `lib/features/finance/home/finance_home_screen.dart`
- `lib/features/meaxis/meaxis_dashboard_screen.dart`
- `lib/features/meaxis/command_palette.dart`
- `docs/specs/2026-11-18-quick-entry-call-sites.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub`
- `flutter test`