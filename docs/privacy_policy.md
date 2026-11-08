# MeAxis — Privacy Policy

**Last updated:** 9 November 2026

## Summary (TL;DR)

MeAxis stores **all of your data locally on your device**. This app does not
collect personal data, does not require registration and does not track you.
The only bytes that leave your device are:

1. An anonymised update-check request: version code + SHA256 + standard
   HTTP headers to receive the latest release info.
2. Optional actions *you* initiate: sharing an encrypted snapshot, Bluetooth/
   LAN sync with another device, self-hosted sync *you* configured explicitly.

Nothing more.

## 1. Who we are (Controller)

This application is developed by the MeAxis team. Contact:
`meaxis-privacy@yourdomain.com` (replace before publication).

## 2. Data we store locally (on your device, in the app sandbox)

MeAxis uses a local SQLite database plus a few preference files. They
contain:

- Account names/types/balances in minor (sub-unit) currencies
- Transactions (date, amount, category, account, note, member)
- Budgets, goals, debts, loans, recurring payments
- Categories (default + custom), members, custom settings
- Sync state, reminder/task data
- License verification metadata (key hash — never the full key)

These files are created and readable only by the app (Android app-private
storage). They are not visible to other apps or to the operating system
except through your backups (file picker) that you explicitly initiate.

## 3. Network traffic

| Endpoint | When | What is sent | What is received |
|---|---|---|---|
| `https://kzvk.212-19-134-251.sslip.io:8443/api/updates/check` | App startup + manual check | app_id, version_code, IP, user-agent | latest version, sha256, changelog, apk_url |
| Yandex.Disk (`cloud-api.yandex.net`) | **Only** if you enabled sync with your Yandex.Disk | Encrypted/signed snapshot at a path you chose, OAuth token | Metadata confirmation |
| Your self-hosted sync server | **Only** if you entered a URL and credentials | Sync outbox rows | Remote rows from same space |
| Bluetooth/LAN (peer-to-peer) | **Only** in the BT/LAN sync screens you open | Encrypted snapshot | Encrypted snapshot |

## 4. Permissions justified

- `POST_NOTIFICATIONS` (Android 13+): task & payment reminders you configured.
- `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM`: precise reminders (Android 12+).
- `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`: prevents Doze from delaying reminders
  (optional; toggle in "Permission check").
- `BLUETOOTH_*` (Android 12+): Bluetooth sync; only while you use that screen.
- `REQUEST_INSTALL_PACKAGES`: install app updates you approved.
- `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, `VIBRATE`: workmanager + reminder delivery.

## 5. Sharing data (sending keys/files)

You can explicitly export:
- **CSV transactions** (via settings "Export transactions (CSV)").
- **Encrypted snapshot** (.json, password-protected, via messenger/email/files).

Passwords are **not** remembered anywhere in the app. If you lose the password,
the file is unreadable.

## 6. Telemetry & analytics
**None.** No crash-report SDK, no analytics, no advertising. `private key` rotation
keys are stored only in your keystore. No advertising identifiers (IDFA/AAID)
are requested or stored.

## 7. Children
MeAxis is not targeted at children under 13. Family mode lets you tag a member
as a child; financial amounts and tasks are linked to that member's profile.
No data is transmitted about minors.

## 8. Retention
Local data lives on your device until you delete the app or call the in-app
"clear transactions" actions. Backups are *your* files.

## 9. Your rights (GDPR/UK-GDPR / 152-ФЗ)
Since all data is local, "access/correct/delete" requests are trivial:
- Access: in-app data viewer & export (CSV, snapshot).
- Correct: edit in the app.
- Delete: clear transactions, clear storage, uninstall.
- Portability: snapshot file (encrypted) or CSV.
- Opt-out of processing: uninstall.

No account is required for the offline mode.

## 10. Changes to this policy
Updates posted in-app and on the store page. Material changes get a notice
in the app for 14 days before applying.

## 11. Contact
`meaxis-privacy@yourdomain.com`
GitHub issue tracker (private/public) — for technical questions.