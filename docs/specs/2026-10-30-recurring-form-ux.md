# Регулярные платежи: UX формы

## Задача

Улучшить UX формы регулярного платежа (`lib/features/recurring/recurring_form_screen.dart`):
- заголовок экрана всегда `Регулярные платежи` (без различия «новый/редактирование»);
- подпись даты `Дата следующего списания`;
- переключатель активности переименован в «Оплата включена»;
- тексты напоминания и состояние активности сохранены как есть.

## Изменения

1. В `lib/features/recurring/recurring_form_screen.dart`:
   - `CupertinoNavigationBar.middle` теперь `const Text('Регулярные платежи')`;
   - кнопка выбора даты подписана `Дата следующего списания`;
   - переключатель `Активен` переименован в `Оплата включена`;
   - подправлен порядок аргументов `CupertinoButton` (lint `sort_child_properties_last`).

## Затронутые файлы

- `lib/features/recurring/recurring_form_screen.dart`
- `docs/specs/2026-10-30-recurring-form-ux.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub` (для изменённого файла нет замечаний)
- `flutter test` (все тесты пройдены)