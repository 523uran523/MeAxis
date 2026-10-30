# Recurring Collapsible Frequency Sections

## Задача

Сгруппировать регулярные платежи на экране `RecurringScreen`
(`lib/features/recurring/recurring_screen.dart`) по частоте `PaymentFrequency`
в сворачиваемые секции для читаемости.

## Изменения

- `_filtered` остаётся источником данных: поиск по title/note/категории/счёту и
  фильтр типа сохранены.
- Результат группируется по `PaymentFrequency` в порядке enum
  (`daily`, `weekly`, `monthly`, `yearly`); пустые группы не отображаются.
- Каждая группа — `_FrequencySection` с заголовком частоты, счётчиком и
  chevron-индикатором; тап по заголовку переключает раскрытие.
- Секции раскрыты по умолчанию.
- Каждая операция сохраняет поведение: swipe-to-delete (`Dismissible` +
  `store.deleteRecurring`), pay (`store.payRecurring` + alert), edit
  (tap -> `RecurringFormScreen`).
- Пустые состояния `EmptyState` для пустого хранилища и пустого результата
  поиска/фильтра сохранены.

## Затронутые файлы

- `lib/features/recurring/recurring_screen.dart`
- `docs/specs/2026-11-16-recurring-collapsible-frequency.md`

## Проверки

- `dart format`
- `flutter analyze --no-pub`
- `flutter test`
