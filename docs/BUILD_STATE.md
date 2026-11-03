# MeAxis — Current state (3 ноября 2026, v0.4.31+46)

## Build & repo
- Version: `0.4.31+46` (`pubspec.yaml`), branch `master`
- `flutter analyze`: **No issues found**
- `flutter test`: **37 / 37 passed**
- Release APK: `build/app/outputs/flutter-apk/app-release.apk`, 68 926 792 байт
  - sha256 `7a3f3667e325edfb94e7370fc4384282ce809f8c31e659d17c4a8f563482a64e`
  - копия: `C:\Users\523ur\Documents\MyPro\MeAxis-v0.4.31-release.apk`
- Установлено на TECNO (serial `1054325396000818`): versionCode 46,
  versionName 0.4.31; приложение стартует без крашей (`topResumedActivity`
  MainActivity, в логах нет `FATAL`).

## Sync backend (secondary, TECNO)
- Go-сервер + nginx на телефоне: `http://192.168.1.112:8080`
- `GET /api/health` → `{"api":"1.0.0","ok":true,...}`
- `update.json` v46 в `~/MeWeb` → `http://192.168.1.112:8080/update.json` (200)
- `/apk/meaxis-v0.4.31.apk` на телефоне: sha256 совпадает с локальной сборкой
- Smoke API (Python urllib): signup 201, createSpace 201, me 200, stats 200
  (0 записей), push applied 1, pull 1 row (`reset: true`), push tombstone
  applied 1 — сервер отвечает корректно
- Исходники сервера: `C:\Users\523ur\Documents\MyProjects\TecnoServer`
  (`server/`, ветка `main`); бинарники и `data.json` в `.gitignore`

## What runs now
- 5 вкладок: Главная, Задачи, Финансы, Итоги, Ещё; Android-виджет и напоминания.
- Локальный первый запуск: единая SQLite (финансы + фокус), миграции, бэкапы.
- Синхронизация MeAxis: аккаунт/пространство семьи, push/pull по строкам,
  LWW по `updated_at` + `device_id`, tombstones для мягких удалений.
- UX-аудиты шага 9: быстрый ввод задачи с парсингом фразы, подсказки пустых
  состояний, поповер поиска задач, свёрнутые секции частоты, упрощённые
  верхние панели, dropdown-выбор приоритета/темы, a11y-метки навигации и
  прогресс-баров, безопасная установка PIN.

## Open risks
- LWW тай-брейк по `device_id` и `pull since` проверены только smoke-тестом
  одного клиента; сценарий двух реальных устройств ещё не прогнан.
- `FocusSyncTables` отправляют полный снапшот на каждую запись — для семейного
  объёма приемлемо, но объём трафика растёт линейно.
- `_quickAdd` в `tasks_screen.dart` (парсинг фразы → длительность/повтор/теги)
  требует ручной проверки на телефоне.
- 15-минутный кеш проверки обновлений: после установки v46 покажет
  «актуальная» версия до истечения кеша.
- Яндекс.Диск (OAuth) не подключён, плитка в настройках — «В разработке».

## Next release steps
1. Ручной прогон на TECNO: быстрый ввод задачи, подсказки, PIN, синхронизация
   двух устройств (второй телефон/эмулятор).
2. Проверить обратный pull после `reset` на пустой БД и конфликт правок
   одного поля на двух клиентах.
3. Оценить объём снапшота Focus на реальных данных; при росте — перейти на
   дельты по `updated_at`.
4. Перед публикацией на VPS: автодеплой сервера, HTTPS, бэкапы `data.json`.
5. Яндекс.Диск: решить, возвращать ли OAuth или оставить self-hosted.
