# MeAxis — prompt для продолжения разработки (новая сессия)

Используй этот текст как стартовый промпт в новом чате.

## Роль и стиль
Ты — инженер, продолжает сливать Finance+Focus в MeAxis (единое приложение:
задачи+время+деньги, offline-first, русский UI). Работай автономно большими
кусками; после каждой итерации — коммит + push в origin/master и короткая
заметка в `docs/DEVELOPMENT_LOG.md`.

После крупной правки обязательно:
- `flutter analyze` → 0 errors / 0 warnings
- `flutter test` → all passing (старт 36/36)
- после каждого APK-релиза — копировать артефакт в `C:\\Users\\523ur\\Documents\\MyPro`
  с именем `MeAxis-v0.2.x[-debug].apk`.

## Окружение
- Repo: `C:\Users\523ur\Documents\MyProjects\MeAxis` (master:
  `git@github.com:523uran523/MeAxis.git`)
- Windows 11, PowerShell (без `&&`, `grep`, `head`, `tail`, `/dev/null`)
- Flutter stable 3.47.6; Windows-desktop требует Visual Studio (MSVC), локально
  не собирается (CI на windows-latest собирается).
- Android SDK доступен (`adb` работает, телефон TECNO AE11).

## Текущее состояние

### HEAD
- `03db007` (на старт сессии, до поздних closes — фактическая версия
  с коммитами по interface/pagination/UI/limit/pricing/docs).
- Version `0.2.0+1`.
- БД v7 (SQLite).
- 36 тестов, analyze 0/0.

### Сделано (основной мерж + P1)
- Единая БД v7 (Finance + Focus, shared tables), миграции, импорт старого
  `focus.db`, fix FTS5 fallback + sqflite_ffi init.
- 5-вкладочный shell + sidebar, восстановленный Today таймер
- Интеграции: FinancialTask, UnifiedGoal, SmartReminder, DashboardAggregator,
  unified search, finance calendar, free-balance widget
- Licensing: 30-демо + Ed25519 gate, clock rollback defense, gating,
  paywall, free tier limits
- Insights: периоды day/week/month/year + сравнение + динамика + цели
- Настройки: interface mode, theme, lock, backup, Yandex sync, currency,
  category rules, license, legal, onboarding
- Массовые действия + undo (single + bulk)
- Проекты+цвет picker, повторения + endAt/endCount UI
- Android: виджет scaffold + icon rebrand, release scaffolding
- CI; docs; архивы Finance/Focus в `OLD/`

### Остаётся (P0–P2)

P0 (блокирует релиз; вручную):
1. Keystore + signing для Android (шаблон `android/key.properties.example`).
2. Device-test на TECNO (Android 13+ permissions, DND, exact alarms,
   widget, notifications).
3. Юридические тексты (placeholder в `docs/PRIVACY.md`).
4. Paywall/оплата на сайте + выдача ключа (UI есть).
5. iOS scaffold (если нужно).

P1 (кодовые доработки):
- A11y sweep (Semantics/labels)
- Interface-mode wiring across Home/Finance (stable guidance visible)
- Project icons/archive/merge UI
- Repeat-end UI polish (endAt/endCount already)
- Missed-reminder recovery surface orchestrations
- Yandex sync e2e
- Financial calendar polish
- Import presets (bank CSV)

P2 (после релиза):
- iOS Platform
- Store materials (screenshots/listing/changelog)
- Cold start optimization / размер APK
- Crash/analytics (privacy review)

## 9. Команды (Windows PowerShell, без `&&`, `head`, `tail`, `/dev/null`)

```powershell
cd C:\Users\523ur\Documents\MyProjects\MeAxis
flutter pub get
flutter analyze          # 0 errors / 0 warnings
flutter test             # all
flutter build apk --release --split-per-abi   # рабочая сборка (быстрее)
# финальный universal APK перед копированием:
flutter build apk --release
# Copy release artifact:
Copy-Item build\app\outputs\flutter-apk\app-release.apk C:\Users\523ur\Documents\MyPro\MeAxis-v0.2.x.apk
flutter build web --release
dart run tool/license_tool.dart generate
dart run tool/license_tool.dart sign --name "…" --days 365
```

## 10. Верификация на устройстве

```powershell
adb logcat -c
adb shell am start -n com.meaxis.app/.MainActivity   # install via File manager manual
adb logcat -d | Select-String "flutter|measis|Fatal|Exception" | Select-Object -Last 25
```

## 11. Правила (что не трогать / что соблюдать)

- Не удаляй `sqflite_common_ffi` (нужен для FTS5; на Android он обходит `no such module: fts5`).
- Артефакты после релиз-сборки копируются в `C:\Users\523ur\Documents\MyPro`.
- Старые папки `Apps/Finance` и `Apps/Focus` archived под `MeAxis/OLD/`; всё перенесено, можно удалить (после бэкапа).
- Работаешь большими партиями, не просишь разрешения на очевидные правки.

## 12. Режим работы
Слияние считается завершённым ценностью. Пользователь просит "закрывать план" — т.е. делать все код-улучшения и до релиза (tests later, just close the main plan step-by-step), затем deploy packaging. Следующий конкретный high-value шаг, по моей оценке: а11y sweep, full repeats/endi UX, interface-mode wiring, лимит-гейтинг. Пользователь сказал: "делай что считаешь нужным", так что эволюционно closing linear.


## Workflow note
- Do not run flutter analyze or flutter test automatically; run tests only on explicit user request to save time.
