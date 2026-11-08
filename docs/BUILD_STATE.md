# MeAxis — состояние сборки

Состояние на 9 ноября 2026 (релиз 0.4.52+67).

## Версия
- `pubspec.yaml`: `0.4.52+67`
- package: `com.meaxis.app`
- targetSdk 36 / minSdk 24

## Проверки
- `flutter analyze --no-pub` → **0 errors, только info-уровень (deprecated withOpacity, print в тестах)**
- `flutter test` → **53/53 all passed**
  - из них golden `task_phrase_parser_test`: 31/31

## APK release
- путь: `build/app/outputs/flutter-apk/app-release.apk`
- размер: 74 150 465 байт (70.7 MB)
- sha256: `f2d43eb09f2813aeb145df111893a4bd792bc180d1bacec0af1b21ea01837117`
- копия: `C:\Users\523ur\Documents\MyPro\MeAxis-v0.4.52+67.apk`

## Сервер обновлений (VPS)
- URL check: `https://kzvk.212-19-134-251.sslip.io:8443/api/updates/check?app_id=com.meaxis.app&version_code=...`
- опубликовано: version_code 67, name `0.4.52+67`
- apk_url: `https://kzvk.212-19-134-251.sslip.io:8443/apk/meaxis-v0.4.52.apk`
- sha256 так же как локально (матч)

## Завершённые задачи (этой сессией)
- T3.4 1×1 виджет «одна цифра»
- T3.5 Шифрованный снапшот для пар (AES)
- T3.5b SyncTransport + Bluetooth (BLE) sync
- T3.5c LAN/Wi-Fi sync (UDP discovery + TCP)
- T3.5d AutoSyncService + настройки
- T3.6 Экран проверки разрешений + BatteryOptimizationService
- T4.2 Экспорт диагностического лога
- T4.3 Базовая локализация RU/EN (ARB + switch)
- T4.1 частично, T4.4/T4.5 — внесено как бэклог публикации

## Ограничения
- Массовая миграция ~1000 hard-coded строк на `AppLocalizations.of(context)` — продолжение T4.3.
- T4.4 (скриншоты, store listing, privacy policy) — артефакты публикации.
- Bluetooth native peripheral-advertising и iOS — post-release.