# MeAxis — Release Checklist

См. также правило copy-артефактов: `docs/BUILD_ARTIFACT_RULE.md` (alta жёстко: каждая сборка копируется в `C:\Users\523ur\Documents\MyPro` с понятным именем).

## Pre-release

- [ ] Bump `version` in `pubspec.yaml` (currently `0.1.0+1`).
- [ ] Generate a fresh production license key pair:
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
  flutter test      # all passing
  ```
- [ ] Verify platform artifacts:
  - Android working build: `flutter build apk --release --split-per-abi`.
  - Android final release build: `flutter build apk --release` (universal APK).
  - Copy the **release** artifact to `C:\\\\Users\\\\523ur\\\\Documents\\\\MyPro` with a friendly name (e.g. `MeAxis-vX.Y.Z.apk`) immediately after building.
  - Web: `flutter build web --release` (serve `build/web`).
  - Windows (optional, where VS is installed): `flutter build windows --release`.
- [ ] Test licensing end-to-end on a fresh install (demo countdown, expiry
  gate, activation, premium status refresh).
- [ ] Test sync with a real Yandex OAuth app (passphrase, backups).
- [ ] Smoke-check the 5 tabs, Today timer, Task Finance linkage, and Lock
  screen on a real device.

## Publishing

- [ ] Android: sign the APK/AAB with a release keystore and upload to your
  store or distribute directly.
- [ ] Web: deploy `build/web` to your static hosting.
- [ ] Attach signed licenses to customer orders privately.
- [ ] Keep the `private.key` off any machine that pushes code.

## Maintenance

- [ ] Watch GitHub Actions (`CI` workflow) for red builds.
- [ ] Add crash collection only after a privacy review (app is local-first).
