# MeAxis — стартовый промпт для нового чата (Релиз 0.5)

Скопируй текст между линиями ниже первым сообщением в новый чат.

---

## Задача

Работай по плану `docs/ROADMAP_PLAN_V1.md` — это единственный источник приоритетов.
Начни с **Фазы 1** (блокеры релиза), задача за задачей, по ID.

Стартовая точка: **T1.1 — платёжный канал и выдача лицензий** (`PaywallScreen` → `url_launcher` на страницу покупки).
Если T1.1 требует внешних действий (ИП, ЮKassa, SMTP), которые ты не можешь выполнить из кода —
сделай всю кодовую часть (кнопка Buy → ссылка, экран «У меня есть ключ», `web/buy/index.html` в репо,
`server/license_webhook.*` скелет) и явно перечисли, что осталось сделать руками.

Дальнейший порядок: T1.3 (разрешения + экран проверки) → T1.4 (баннер «экспериментальный синк») →
T2.2 (`canSpendPerDay` на главной) → T2.3 (QuickEntry ≤3 касаний) → T2.1 (CSV-импорт) →
T2.5 (группировка «Ещё») → T3.1 (health card) → T3.2 (Survival Mode) → T4.1 (onboarding).

## Окружение

- Repo: `C:\Users\523ur\Documents\MyProjects\MeAxis` → `origin/master` (`git@github.com:523uran523/MeAxis.git`)
- HEAD на старте: `568c990`, версия `0.4.34+49`, package `com.meaxis.app`, БД **v10**
- Flutter: `/c/Users/523ur/dev/flutter`; Windows 11, bash-оболочка (в путях используй `C:/...` или кавычки — `cd C:\...` ломается на обратных слэшах)
- Стек: Dart + Provider + **только Cupertino**, UI полностью на русском
- Точка входа вкладок: `lib/app/root_shell.dart` — 5 табов (Главная / Задачи / Финансы / Итоги / Ещё), sidebar при ширине ≥700

## Режим работы (важно)

1. **Пакетные правки.** Не по одной строке, а целиком задача: модель → репозиторий → store → экран → тест.
2. **Проверки редко, на контрольных точках.** `flutter analyze --no-pub` и `flutter test` запускай только
   когда закрыл задачу или группу задач, а не после каждой правки. `flutter build apk --release` — только
   перед выкладкой артефакта (~340 с).
3. **После каждого закрытого T-пункта:** обнови чекбокс в `docs/ROADMAP_PLAN_V1.md`, поднимай версию в
   `pubspec.yaml` + `CHANGELOG.md`, коммит и **пуш в origin/master** (не оставляй локально).
4. **Комментарии в коде** — только «зачем», минимум. Не описывай изменения через комментарии.
5. **Не расширяй скоуп.** Если видишь соседний баг вне текущего T-пункта — запиши его в «Бэклог находок»
   внизу этого файла, не чини сразу.

## Артефакты сборки (обязательное правило, `docs/BUILD_ARTIFACT_RULE.md`)

- Каждый релизный APK копировать в `C:\Users\523ur\Documents\MyPro`
- Имя строго: `MeAxis-v<version>-release.apk` (например `MeAxis-v0.5.0-release.apk`)
- После копирования — `sha256sum` и запись хэша/размера в `docs/BUILD_STATE.md`
- Никаких ссылок на `build/app/outputs/...` в отчётах пользователю

## В конце работы (финальный пункт, всегда)

1. `git status` + `git log --oneline -n 5` — убедиться, что рабочее дерево чистое и ветка не в ahead
   (`## master...origin/master`, без локальных коммитов).
2. Проверить, что ни один изменённый файл не остался незакоммиченным.
3. Собрать `flutter build apk --release`, положить артефакт в `MyPro` по правилу выше, обновить
   `docs/BUILD_STATE.md`, закоммитить и запушить это тоже.

## Команды

```bash
flutter analyze --no-pub          # 0 issues
flutter test                      # сейчас 52 passed
flutter build apk --release       # ~340 с
dart run tool/license_tool.dart generate
dart run tool/license_tool.dart sign --name "Имя" --email "a@b.c" --days 3650
```

## Ключевые точки в коде (ориентиры)

- **Лимиты Free:** `lib/core/licensing/plan_limits.dart` (`enforced`, `canAdd`, `historyCutoff`, `limitMessage`)
- **Гейки вызова:** `lib/features/licensing/limit_checks.dart` (`Limits.list/request/historyCutoff`)
- **Единый вход на paywall:** `lib/features/licensing/premium_gate.dart` (`pushPaywall`, `pushForPremium`)
- **Лицензии:** `lib/core/licensing/license_service.dart` (Ed25519, demo 30 дней, clock-rollback defense)
- **Главная/агрегация:** `lib/core/dashboard/dashboard_aggregator.dart`, `lib/features/meaxis/meaxis_dashboard_screen.dart`
- **Smart-напоминания (4 правила):** `lib/core/smart_reminder_service.dart`
- **Математика:** `budget_calculator.dart` (`canSpendPerDay`), `loan_calculator.dart` (annuity/diff),
  `recurring_schedule.dart` (`shiftRecurringDate`), `calculators/free_balance_calculator.dart`
- **Напоминания/разрешения:** `reminder_service.dart` (id 0 = daily, точечный `cancel`),
  `task_reminder_service.dart` (`scheduleAll`), `exact_alarm_service.dart`, `dnd_service.dart`,
  Kotlin: `android/app/src/main/kotlin/com/meaxis/app/DndAndAlarmHandler.kt`
- **Синк:** `sync_coordinator.dart`, `sync_conflict_resolver.dart` (LWW + `device_id` tie-break),
  `sync_row_applier.dart`, `sync_outbox`
- **NLP задач:** `lib/core/task_phrase_parser.dart` (hors)

## Соглашения проекта

- Деньги — только целые копейки (`*Minor`); форматирование через `formatMoney`.
- Даты: Finance — epoch ms; Focus — UTC epoch ms; `unified_goal.deadline` — ISO-8601 строка.
- Все таблицы: `created_at`, `updated_at`, `deleted_at`, `device_id`; soft-delete по умолчанию.
- Миграции — идемпотентные, тест в `test/migrations_test.dart`.
- Не удаляй `sqflite_common_ffi` (обходит `no such module: fts5` на Android).

## Что уже сделано — не переделывать

P0-2 (лимиты + paywall-гейки + история 30 дней) · P0-6 (разрешения в манифесте, DND/exact-alarm канал,
автоперепланирование напоминаний задач) · P1-7 (сортировка напоминаний, карта расходов участников) ·
Итоги с периодами · массовые действия + undo · repeat endAt/endCount · экран пропущенных напоминаний ·
режимы интерфейса · self-hosted синк · автообновление клиента · подпись релиза · onboarding-шит.

## Бэклог находок

(сюда дописывать мелкие баги, замеченные вне текущего T-пункта)

- `freeRequests` в `plan_limits.dart` = 20; обсуждалось значение 5 — уточнить у пользователя.
- `ReminderService.cancel()` по-прежнему делает `_plugin.cancelAll()` (убивает чужие напоминания);
  вызывать осторожно, лучше перевести на точечный cancel.
- `docs/APP_OVERVIEW.md` и `docs/MEAXIS_COMPLETE_DOCS.md` частично устарели по номеру схемы/версии.
