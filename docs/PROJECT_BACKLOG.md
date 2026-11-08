# MeAxis — Backlog & Development Plan

> Remaining work, accurate to v0.4.53+68 (9 Nov 2026). Living doc; update with each task.

## Phase status

| Phase | Status | Notes |
|-------|--------|-------|
| Phase 0 (metrics, parser golden) | ✅ done | Baseline present |
| Phase 1 (monetization, LWW sync, permissions) | ✅ done | T1.1–T1.5 |
| Phase 2 (CSV import, QuickEntry, empty states, settings, tasks Today) | ✅ done | T2.1–T2.7 |
| Phase 3 (health card, survival mode, calendar, 1×1 widget, snapshot, transports) | ✅ done | T3.1–T3.6 |
| Phase 4 polish (T4.1, T4.2, T4.3, T4.5) | 🟨 partial | T4.1/T4.3 partial; T4.2+T4.5 done |
| Phase 4 publish (T4.4 artifacts) | 🟨 drafted | text docs written |
| Phase 5 (post-release) | ⏳ ongoing | T5.1–T5.2 |

## High-priority (before first publish) — T4.-queue

### T4.1 — Onboarding completion (≈ 1 day)
- Already has 4 info pages + mode selector + identity + "set up later" skip.
- Missing kit: currency/country step, "how much do you have right now" first account, 1–2 recurring payments, "import CSV?" prompt.
- Acceptance: full flow < 2 min, "skip all" visible, ends on dashboard with data.

### T4.3 — i18n migration (incremental)
- ✅ Infra: AppLocalizations, delegates, locale switch, preferredLocale
- ✅ 180+ ARB keys (shared), migrated screens: share_snapshot, bluetooth_sync, lan_sync (160+52+ new keys)
- ⏳ Full mass migration of 2000+ strings — incremental per-screen; mass script fails on interpolated `const` text. Recommend one-screen-per-turn-commit cadence.
- ⏳ EN translations for ~500 recently migrated keys pending machine polish.
- ⏳ Largest screens: settings (200+), meaxis_dashboard (56), finance (40), tasks (30), onboarding (30).
- Done: infrastructure, 180+ ARB keys (each locale), preference toggle, bottom-nav migrated, share_snapshot migrated.
- Open: ~2063 unique RU strings in ~150 screens need migration to `context.l10n.xxx`.
- Approach: mechanical per-screen conversion, keeping `const` classes by removing `const` keyword or extracting the `l10n` lookup before `const`.
- Risk: high touch; needs CI lint to detect leftover hard-coded literals (regex: Cyrillic inside single quotes).
- Incremental: one screen at a time (settings, dashboard, finance, tasks, overdue, calendar, etc.), each a separate commit.

### T4.4 — Store listing (publish-stage, ~2 days)
- Text assets drafted: `docs/store_listing_ru.md`, `docs/store_listing_en.md`, `docs/privacy_policy.md`, `docs/SCREENSHOT_PLAN.md`.
- Still needed: actual screenshots (per plan, 8 shots), 1024×500 feature graphic, icon 512×512 final polish, hosted privacy policy URL, copy pasted into RuStore / Google Play.
- Permission declaring in console (BLUETOOTH_SCAN, BACKGROUND, etc.).

## Functional enhancements (not blocking publish)

### Sync / transports
- Yandex.Disk tile — currently "В разработке"; either wire `YandexDiskTransport` into settings or keep disabled.
- Bluetooth peripheral advertising on Android (currently only scanners) to allow "receive without opening discover screen."
- Zlib/gzip compression for snapshots > ~500KB.
- Multi-device confict resolution beyond LWW (per-field merge if demand proves gaps).
- Diff/ delta sync instead of full snapshot over BT/LAN.

### Widgets
- 2×2 home widget (full dashboard).
- Widget manual refresh button + per-widget deep-link.
- iOS widget extension (post-revenue).

### Finance
- OFX/QFX import support.
- Statement reconciliation tool.
- Tax/interest reporting.
- Multi-account transfer UI enhancements.
- Goals: automatic contributions from transactions.
- Loan: early repayment, refinancing.

### Tasks
- iOS/Android contact integration (import native calendar events).
- Voice input (local) for quick task.
- E-mail → task import (offline).
- Recurring task templates (per week / per month).

## Quality / engineering hardening
- `flutter format .` clean pass.
- `flutter analyze` → 0 warnings (currently deprecated `withOpacity`).
- Migrate 5 hardcoded-item groups:
  1. Settings entries + Error dialog texts (low risk)
  2. Dashboard labels (medium)
  3. Finance screens (high)
  4. Onboarding (intermediate)
  5. Domain error messages (string literals for domain)
- Add tests:
  - `BackupService` golden for restore round-trip
  - Transport `receive()` handshake unit tests (mock sockets)
  - `AutoSyncService` retry/ordering test
  - Localization: golden for both `ru`/`en` UI smoke
- CI: GitHub Actions pipeline (`flutter analyze`, `flutter test`, build APK/AAB, `--split-debug-info`).
- ProGuard/R8 verify release build (`flutter build appbundle --release`).
- Benchmark startup/memory (`T0.1 baseline`), APK size trimming (currently 70.7 MB).
- SBOM generation.

## Post-release (Phase 5)
- Manual feedback loop for first 100 users (no telemetry — only "Отправить отзыв" button).
- Prioritize backlog by feedback.
- A11y / TalkBack sweep.
- iOS port if Android revenue confirms.
- Auto-update AAB flow.
- Improved search (FTS5 ranking by membership) — already FTS5 enabled.
- Visual answer mode for analytics (v2).

## Tracked debt
- `minSdk` 24 — incremental.
- `FlutterError.onError` only logs to file; optional telemetry when user opts in (kept out per privacy stance).
- Local sync uses full scan on each sync; LWW ties broken by `device_id` (documented).
- `_quickAdd` (TaskPhraseParser → duration/repeat/tags) needs manual verification.

## Estimates (for known P0-P1)
| Item | Days | Owner |
|------|------|-------|
| T4.1 extended onboarding | 1 | 1 dev |
| T4.3 full i18n migration | 2 | 1–2 dev |
| T4.4 screenshot capture & publish | 2 | 1 dev + reviewer |
| Transport native hardening (BT advertising) | 1.5 | 1 dev |
| CI pipeline + R8 verify | 1 | 1 dev |
| Total before store-ready | ~7 days | 1 dev |

## Known risks
- LWW data model requires per-field merge if multiple users edit same row quickly → may add +3 days.
- Onboarding skip should not block feature discovery (skip-all already implemented).
- Localization mass-migration touches ~150 files; high risk of skipped translations → incremental verification each batch.