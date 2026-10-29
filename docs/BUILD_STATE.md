# MeAxis — Current state (state of labour on 29–30 Oct 2026)

## Build & repo
- Repo HEAD: see `git log -1`, master on GitHub
- Analyze: 0 errors/warnings
- Tests: 36 / 36
- Debug APK + Web deployed (build artifacts produced locally; build outputs differ)
- `flutter build apk --release` is running (background) to refresh release artifact

## What runs now (carrier hardware & session notes)
- Android phone: TECNO AE11 (124662547C005957)
- Earlier white screen root cause: `no such module: fts5` — FIXED by fallback `CREATE TABLE foc_tasks_fts`
- App successfully stays alive (`I/flutter`: Impeller rendering backend, VM service listening)
- Remaining: proper `logcat -d` filtering to confirm `Maindart` and first screen render without error

## Yet unfixed items
- Application ID `com.meaxis.app` (differs from earlier dev `com.example.measis`) — may cause install clutter
- Permission handling for Android 13+ notifications and exact alarms not yet toggled/showcased
- Yandex OAuth end-to-end check

## Next release steps
1. Confirm latest `app-release.apk` is latest source exit codes
2. Verify 5 tabs, timer, finance entry, licensing gate
3. Sign with keystore (`android/key.properties`)
4. Create store assets + version bump + changelog
5. Publish via Google Play (AAB)
6. Test offline/disconnect behavior and Yandex sync
