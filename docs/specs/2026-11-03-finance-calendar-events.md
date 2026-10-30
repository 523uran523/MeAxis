# Finance Calendar Events: debts and goals

## Цель

Дополнить финансовый календарь событиями по долгам и целям накоплений, а также сделать их тапабельными.

## Входит

1. Импорты `../loans/debts_screen.dart`, `../goals/goals_screen.dart`.
2. Поля `debtId`, `goalId` в `_CalendarEvent`.
3. События долгов: долг с `remainingMinor > 0` и `dueDate != null`, иконка `money_dollar`, цвет `red`, `debtId`.
4. События целей: цель с `dueDate != null`, иконка `flag`, цвет `accent`, `goalId`.
5. `onTap`: `debtId` -> `DebtsScreen`, `goalId` -> `GoalsScreen`.
6. Патч выполняется скриптом `tool/patch_calendar.py` (assert-ы, одна запись файла).

## Не входит

- Бюджеты и другие типы событий.
- Новые зависимости.

## Архитектура

- Загрузка событий в `build` из `FinanceStore.debts/goals`.
- Долги показывают `formatMoney(remainingMinor)` как subtitle и money event.
- Цели показывают subtitle `Цель`, `amountMinor = 0`, non-money event.
- Навигация открывает списки долгов/целей.

## Список файлов

- lib/features/meaxis/finance_calendar_screen.dart
- tool/patch_calendar.py

## Критерии приёмки

- `flutter analyze --no-pub` — 0 errors.
- `flutter test` проходит.
- Скрипт идемпотентно? Нет; он корректно применяется на исходный файл.

## План тестов

- `flutter analyze --no-pub`.
- `flutter test`.

## Риски

- Скрипт зависит от точного текста оригинала; после форматирования нужно откатить файл перед повторным запуском.
