# MeAxis — Release Checklist

См. также правило copy-артефактов: `docs/BUILD_ARTIFACT_RULE.md` (каждая
сборка копируется в `C:\Users\523ur\Documents\MyPro` с понятным именем).

Актуальная версия: **0.4.31+46** (3 ноября 2026). Предыдущий публичный
релиз — 0.2.0+1.

## Pre-release

- [ ] Bump `version` in `pubspec.yaml` (currently `0.4.31+46`).
- [ ] Generate a fresh production license key pair (только при ротации ключей):
  ```
  dart run tool/license_tool.dart generate
  ```
  Replace `LicenseService.defaultPublicKeyBase64` with the new public key.
  Keep `private.key` outside the repository.
- [ ] Sign real license keys for customers:
  ```
  dart run tool/license_tool.dart sign --private ../MeAxis-license-keys/private.key --name "…" --days 365
  ```
  Store the generated keys in a private channel.
- [ ] Run quality gates:
  ```
  flutter format .
  flutter analyze   # must be 0 errors / 0 warnings
  flutter test      # 37/37 passing on 0.4.31+46
  ```
- [ ] Verify platform artifacts:
  - Android working build: `flutter build apk --release --split-per-abi`.
  - Android final release build: `flutter build apk --release` (universal APK).
  - Copy the **release** artifact to `C:\Users\523ur\Documents\MyPro` with a
    friendly name (e.g. `MeAxis-vX.Y.Z.apk`) immediately after building.
  - Record size + sha256 in `docs/BUILD_STATE.md`.
  - Web: `flutter build web --release` (serve `build/web`).
  - Windows (optional, where VS is installed): `flutter build windows --release`.
- [ ] Install the release APK on the target device and check
  `dumpsys package` versionCode/versionName.
- [ ] Test licensing end-to-end on a fresh install (demo countdown, expiry
  gate, activation, premium status refresh).
- [ ] Test sync against the self-hosted server
  (`http://192.168.1.112:8080/api/health`): signup → create space → push →
  pull; затем повтор на втором устройстве (LWW-конфликт).
- [ ] Smoke-check the 5 tabs, Today timer, Task Finance linkage, quick task
  entry (парсинг фразы), empty-state tips and Lock screen on a real device.
- [ ] Яндекс.Диск: плитка «В разработке» — OAuth-проверка не требуется,
  пока функция не включена.

## Publishing

- [ ] Android: sign the APK/AAB with a release keystore and upload to your
  store or distribute directly.
- [ ] TECNO-secondary: обновить `update.json` (versionCode, sha256, url) в
  `~/MeWeb` и положить APK в `/apk/`.
- [ ] Web: deploy `build/web` to your static hosting.
- [ ] Attach signed licenses to customer orders privately.
- [ ] Keep the `private.key` off any machine that pushes code.
- [ ] Публикация sync-сервера на VPS — отдельное решение, этот релиз
  использует только TECNO/secondary.

## Maintenance

- [ ] Watch GitHub Actions (`CI` workflow) for red builds.
- [ ] Add crash collection only after a privacy review (app is local-first).
- [ ] Бэкап sync-сервера: `data.json` копируется вне телефона.
