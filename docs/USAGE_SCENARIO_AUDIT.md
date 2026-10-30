# MeAxis — аудит сценариев использования (пробелы по функциям, кнопкам, фильтрам)

Дата аудита: 2026-10-30. Анализ по коду (`lib/features`, `lib/state`, `lib/core`), без изменений кода.

## 1. Навигация / недоступные экраны
- **`FinanceCalendarScreen` не вызывается нигде.**  
  Файл: `lib/features/meaxis/finance_calendar_screen.dart`. Экран реализован, но нет входа из Finance Home, Dashboard, More, Settings или командной палитры.
- **`MeAxisMoreScreen` — неполный хаб.**  
  Файл: `lib/features/meaxis/meaxis_more_screen.dart`. Импорты `CategoriesScreen`, `GoalsScreen`, `LoansScreen`, `DebtsScreen`, `MembersScreen`, `RecurringScreen`, `FinancialTasksScreen`, `UnifiedGoalsScreen`, `FinanceCalendarScreen` не используются, поэтому пункты не вынесены. Разделы доступны только через Finance Home, пути непоследовательны.
- **Dashboard: карточка фокуса не кликабельна.**  
  Файл: `lib/features/meaxis/meaxis_dashboard_screen.dart` (`_FocusCard`). В отличие от `_BudgetCard` и `_GoalsCard`, `onTap` отсутствует, переход к статистике/фокусу недоступен.

## 2. Неполные CRUD / недостающие действия
- **Счета: нет архивирования/удаления в UI.**  
  Файлы: `accounts_screen.dart`, `account_form_screen.dart`. `FinanceStore.archiveAccount` поддерживается, но UI не даёт удалить/скрыть старый счёт. Empty state без CTA.
- **Счета: валюта не выбирается.**  
  Файл: `account_form_screen.dart`. Поле `_currency` показывается как read-only, выбор валюты недоступен.
- **Категории: нет архив/удаление.**  
  Файлы: `categories_screen.dart`, `category_form_screen.dart`. `archiveCategory` есть в store, но UI не предоставляет действие.
- **Участники: удаление только в store.**  
  Файлы: `members_screen.dart`, `member_form_screen.dart`. `FinanceStore.deleteMember` есть, но в форме нет кнопки удаления.
- **Цели: удаление только в store.**  
  Файлы: `goals_screen.dart`, `goal_form_screen.dart`. `FinanceStore.deleteGoal` есть, но форма сохраняет только редактирование.
- **Привычки: создание/отметка есть, переименование/удаление нет.**  
  Файлы: `focus/management/management_screen.dart`, `state/focus_store.dart`. Нет `renameHabit`/`delete/archive`.
- **Корзина задач: дублируются кнопки окончательного удаления.**  
  Файл: `focus/management/management_screen.dart` (вкладка trash). Две иконки `purgeTask` на одной карточке.

## 3. Фильтры, объявленные, но недоступные
- **Фильтрация задач по тегам не используется.**  
  Файл: `lib/features/focus/tasks/tasks_screen.dart`. `_filterTagIds` и фильтрующая логика есть, но в `_openFilters()` нет выбора тегов, поэтому `_filterTagIds` всегда пуст.

## 4. Настройки / слабые эффекты
- **Yandex: сохранение показывает только alert, нет пошагового подключения.**  
  Файл: `settings_screen.dart`. Sync-секция не даёт быстрый переход к подключению Yandex.
- **Дублируется “Пересчитать балансы по операциям”.**  
  Файл: `settings_screen.dart` (два одинаковых tile).
- **Empty state счетов без CTA.**  
  Файл: `accounts_screen.dart`. Unlike `MembersScreen`/`GoalsScreen`/`BudgetsScreen`/`RecurringScreen`, нет кнопки создания.

## 5. Синхронизация / CSV
- **Sync зависит от Yandex login, UX общий.**  
  Файлы: `settings_screen.dart`, `sync_coordinator.dart`, `yandex_disk_transport.dart`, `yandex_oauth_service.dart`.
- **Семейная синхронизация без явного сохранения/статуса.**  
  Файл: `settings_screen.dart`.
- **CSV import: только один счёт по умолчанию при отсутствии колонки.**  
  Файл: `csv_import.dart`.
- **CSV import: тип по умолчанию expense.**  
  Файл: `csv_import.dart`; отрицательные суммы пропускаются.
- **CSV export: хранит UUID счетов/категорий.**  
  Файл: `core/backup_service.dart` (`saveTransactionsCsv`).
- **Быстрый ввод расходов только expense.**  
  Файл: `finance/quick_entry/quick_entry_screen.dart` (`TransactionType.expense`).

## 6. Задачи / проекты / фокус
- **Таймер не меняет статус задачи.**  
  Файлы: `today_screen.dart` (`_finish`), `task_detail_screen.dart`, `focus_store.dart` (`saveSession`).
- **Дублирование задачи не копирует подзадачи/теги/напоминания/оценку.**  
  Файл: `task_detail_screen.dart`.
- **Повторяемые задачи создают следующее срабатывание только при ручной смене статуса.**  
  Файл: `focus_store.dart` (`_maybeSpawnRepeat`).
- **Отложенный reminder не перепланирует OS-уведомление.**  
  Файл: `focus_store.dart` (`snoozeReminder`).
- **Две разные системы напоминаний без согласованности.**  
  Файлы: `reminder_service.dart`, `task_reminder_service.dart`.

## 7. Empty states без CTA
- `accounts_screen.dart`: `Нет счетов`
- `transactions_screen.dart`: `Нет операций` (добавление только в навбаре)
- `missed_reminders_screen.dart` / hidden states: нет прямой навигации к настройкам уведомлений
- Хорошие примеры baseline: `budgets_screen.dart`, `financial_tasks_screen.dart`.

## Высокий приоритет
1. Показать `FinanceCalendarScreen` (Finance Home / More).
2. Добавить delete/archive в формы Account/Category/Goal/Member и управление привычками.
3. Сделать выбор валюты в форме счёта и расширить список.
4. Добавить выбор тегов в advanced filter задач.
5. Поддержать income в быстром вводе.
6. Связать завершение таймера со статусом задачи, snooze — с перепланированием уведомлений.
7. CSV: опечатка/негатив, предупреждение fallback, классификация дохода.
8. Sync section с явным входом в Yandex и читаемым статусом.
