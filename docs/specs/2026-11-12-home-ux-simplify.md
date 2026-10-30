# Home UX Simplify (Dashboard)

## Задача

Упростить главный экран `MeAxisDashboardScreen`: убрать лишние кнопки навигации/add goal,
добавить быстрый запуск фокус-таймера, оставить goals list, добавить компактный
недельный обзор.

## Изменения

1. В `lib/features/meaxis/meaxis_dashboard_screen.dart`:
   - `_Header`: сохранена одна иконка быстрого ввода дохода/расхода
     (`CupertinoIcons.money_dollar_circle`), навигационные кнопки «Цели»/«Бюджет»
     в нижнем ряду удалены; список целей (`_GoalsCard`) оставлен.
   - `_FocusCard`: добавлена кнопка Play (`CupertinoIcons.play_fill`), которая
     запускает задачу в фокус: выбирает активную / первую задачу на сегодня /
     первую из очереди и вызывает `focus.updateTask(...)` + `setFocusTaskId(...)`.
   - Добавлен компактный блок `_WeeklyReviewCard` после `_FreeBalanceCard`
     (доходы/расходы за 7 дней и количество активных задач).
   - Добавлен метод `_startFocusTaskTimer()`.

## Затронутые файлы

- `lib/features/meaxis/meaxis_dashboard_screen.dart`
- `docs/specs/2026-11-12-home-ux-simplify.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub`
- `flutter test`
