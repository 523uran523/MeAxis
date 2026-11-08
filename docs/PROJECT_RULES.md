# MeAxis — Project Rules

> Canonical engineering & product rules. Overrides ad-hoc decisions. Updated: 2026-11-09 (v0.4.53+68).

## 1. Product positioning
- **Offline-first personal finance + tasks/time app** for Android (iOS later, data-driven).
- USP: «Buyout. Offline. Ваши данные остаются у вас.» — no subscriptions, no ads, no telemetry, one-time purchase.
- Target users: busy RU/EN speakers managing money + tasks separately from bank sync.
- Differentiators vs YNAB/Monarch/Copilot: survival mode, payment calendar w/ forecast, financial health card.

## 2. Stack & architecture
- Flutter/Dart + Provider (ChangeNotifier), Cupertino UI only (no Material widgets).
- SQLite via sqflite_common_ffi (single `AppDatabase`, tables `fin_*`/`foc_*`).
- Local-first: nothing leaves device except explicit backup/sync.
- License: Ed25519 keys, buyout model, 30-day demo trial, remote update feed via VPS.
- Money: integers in minor units only (₽1 = 100 minor). Display via `formatMoney`/`formatBalance`.
- No `double` for money; no `String` for amounts.

## 3. Code conventions
- **Cupertino only** (Material may be imported for Cupertino-icons-relevant usage).
- Russian UI primary. Use `context.l10n.xxx` for migratable strings (T4.3 in progress).
- `flutter analyze` / `flutter test` only at task checkpoints (not every edit).
- Money field names end `*Minor`. Timestamps: epoch ms (Finance), UTC epoch ms (Focus). Money-only-as-integer.
- Soft-delete everywhere (`deleted_at`). Timestamps on every row. FTS5 for search. Minimal comments.

## 4. Git cadence
- After each T-task: checkbox in `docs/ROADMAP_PLAN_V1.md`, bump `pubspec.yaml` + `CHANGELOG.md`, commit + push to `origin/master`.
- No rollback of committed data in production.
- Version naming: `0.x.yy+zz` (zz = build number, increments each task).
- Commit messages: `Txx.y: <short summary>` + bullet body. Working tree clean after each push.

## 5. Quality gates
- Baseline: **53 tests** (52 + golden `task_phrase_parser_test.dart` 31 cases).
- Must not drop below baseline between tasks.
- `flutter analyze --no-pub`: only info-level acceptable (`withOpacity`, print in tests). No warnings/errors.
- Golden tests: `test/fixtures/task_phrase_golden.json` (31 cases).
- Manual smoke on real device after UI language change.

## 6. Permissions (Android 13+/12+)
- POST_NOTIFICATIONS, SCHEDULE_EXACT_ALARM, USE_EXACT_ALARM, RECEIVE_BOOT_COMPLETED
- WAKE_LOCK, VIBRATE, INTERNET
- REQUEST_INSTALL_PACKAGES (updates)
- BLUETOOTH_CONNECT, BLUETOOTH_SCAN (neverForLocation), BLUETOOTH_ADVERTISE (sync)
- REQUEST_IGNORE_BATTERY_OPTIMIZATIONS (optional; reliable reminders)
- All statuses in `PermissionHealthScreen`.

## 7. Platform targets
- Android: minSdk 24, targetSdk 36, compileSdk 36. Package id `com.meaxis.app`.
- Widths: mobile + ≥700px sidebar.
- iOS/Desktop: not this cycle.

## 8. Data / sync rules
- Sync outbox stamped with `device_id`. Methods call `store.load()` before mutating.
- Backup: 3 weekly (auto) + emergency in `FocusBackups`.
- Encrypted snapshot: AES-256 via `YandexCrypto`, passphrase ≥ 4 chars, never stored.
- Self-hosted sync (`~/MeWeb`): login + sync spaces; `pushAlways` defaults false.
- Yandex.Disk sync module present but disabled (tile "В разработке").

## 9. Money / UI rules
- No floating currency. Format: `1 234,56 ₽`.
- Use `Icons.attach_money` (Material) — `CupertinoIcons.attach_money` doesn't exist.
- Empty states mandatory on every list (T2.4).
- File names: kebab-case.md, PascalCase classes.

## 10. Security / secrets
- `private.key` never in repo; `license_service.dart` has only public key (Ed25519).
- `key.properties` for release signing not committed.
- Diagnostics log local-only; "Export diagnostic log" requires explicit user action.
- No telemetry, crash SDKs, analytics endpoints.

## 11. Release pipeline
- Build: `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`
- Copy to `C:\Users\523ur\Documents\MyPro\MeAxis-vX.Y.Z.apk` (per `BUILD_ARTIFACT_RULE.md`).
- Update `docs/BUILD_STATE.md` (size + sha256).
- Publish: `python3 /opt/vpn-updates/apk-updates.py --publish` on VPS `kzvk.212-19-134-251.sslip.io:8443`.
- Check endpoint: `GET /api/updates/check?app_id=com.meaxis.app&version_code=NN`.
- `minSdk` toggle via `--min-supported`. SBOM via CI (deferred).

## 12. What NOT to do this cycle
- iOS, AI-категоризация, инвестиционный трекер, full A11y, телеметрия, advertising.
- Don't remove buyout features for currency; no upsell gates beyond license.
- Don't add server-side state beyond self-hosted sync.