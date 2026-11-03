# MeAxis — состояние сборки

Состояние на 3 ноября 2026 (релиз 0.4.31+46).

## Версия
- `pubspec.yaml`: `0.4.31+46`
- package: `com.meaxis.app`
- targetSdk 36 / minSdk 24

## Проверки
- `flutter analyze --no-pub` → **No issues found**
- `flutter test` → **37/37 all passed**

## APK
- `build/app/outputs/flutter-apk/app-release.apk`: 68 926 792 байт
- sha256: `7a3f3667e325edfb94e7370fc4384282ce809f8c31e659d17c4a8f563482a64e`
- Копия: `C:\Users\523ur\Documents\MyPro\MeAxis-v0.4.31-release.apk`

## Устройство (TECNO AD11)
- Серийный: 1054325396000818 / Wi-Fi 192.168.1.112:5555
- Установлено: versionCode 46, versionName 0.4.31 (re-install ok)
- Без крашей; главная/задачи/финансы/итоги/ещё открываются на пустых данных.

## Sync / автообновление
- Телефонный сервер `http://192.168.1.112:8080`: health ok, sync spaces 5, users 10.
- `update.json` отдаёт v46 с тем же sha256 (старые данные в update-feed replaced).
- Автообновление имеет смысл проверять только с v47+.

## Известные ограничения
- LWW тай-брейк по `device_id` и pull `since` не проверены на 2 реальных устройствах.
- `FocusSyncTables` шлют полный снапшот на каждую запись.
- `_quickAdd` (TaskPhraseParser → duration/repeat/tags) требует ручной проверки.
- 15-минутный кеш проверки обновлений.

## Документация по релизу
- `docs/UI_AUDIT_2026-11-03.md`
- `docs/UX_REFACTOR_PLAN.md`
- `CHANGELOG.md` (секция 0.4.31+46)
