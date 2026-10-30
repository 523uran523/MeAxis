# Tasks Search (Popup)

## Изменения

- Нажатие на лупу открывает всплывающее окно (`CupertinoAlertDialog`) с полем ввода (`CupertinoSearchTextField`).
- Ввод фильтрует задачи сразу (live) по названию и названиям тегов.
- `Enter` (`onSubmitted`) фиксирует запрос и закрывает окно поиска.
- Ряд compact-кнопок (вид / фильтр / поиск) остаётся без статичных подписей.
- Фильтрация по запросу применяется в списках, канбане процессов и календаре.
- Поиск выполняется по `title` + tag names (без описания/заметок).

## Затронутые файлы

- `lib/features/focus/tasks/tasks_screen.dart`
- `docs/specs/2026-11-12-tasks-search-popup.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub`
- `flutter test`
