# MeAxis — Screenshot Capture Plan (T4.4)

Target: 5-8 screenshots per locale (RU + EN) for RuStore / Google Play.
Aspect: phone portrait 1080×1920 preferred (16 × 9 or 9 × 19.5).

## Shot list (with replication notes)

1. **Home / Today** (`MeAxisDashboardScreen`)
   - Show `canSpendPerDay` large in the green card
   - Below: accounts strip + today tasks + focus minutes
   - Title: "Главная — всё под рукой"
2. **QuickEntry bottom sheet** (T2.3)
   - "Тратить в день" top + category/account chips + amount input
   - Title: "Быстрый ввод за ≤3 тапа"
3. **Tasks — Today view** (T2.6)
   - filters chip row (Все/Сегодня/Завтра/…) + list
   - Title: "Задачи: Today-режим + фильтры"
4. **Finances / payment calendar** (T3.3)
   - month grid with icons + balance forecast
   - Title: "Календарь платежей с прогнозом"
5. **Insights / Health card** (T3.1)
   - Three indicators with colour
   - Title: "Финансовое здоровье в одном взгляде"
6. **Survival mode** (T3.2) — optional (dark red banner)
   - Title: "Режим выживания: скрывает необязательное"
7. **Onboarding** (T4.1)
   - Step 1/4 page (tasks/focus)
8. **1×1 widget** (T3.4) — home screenshot showing widget on desktop
   - Title: "Виджет «Тратить в день» — ежедневный якорь"

## Mobile vs tablet
- 5-8 shots for phone portrait
- Optional tablet 7"+ landscape/wide layout

## Naming convention
`MeAxis-v0.4.52-{loc}-{n}-{screen}.png` where loc = ru/en, n = 01..08

## Capture process
- Run debug APK on emulator (TECNO 1080×2040)
- For the widget shot, install release APK then add widget (need OneUI)
- Crop to 1080×1920 with consistent status-bar height
- Add locale-specific text overlays ONLY if the original Russian strings are
  visible in-app; never fake data.

## Store-required assets
- Icon 512×512 (already in mipmap)
- Feature graphic 1024×500 (banner with short title)
- Phone screenshots × minimum 2 (recommend 8)
- Privacy policy URL for Google Play (host docs/privacy_policy.md on a public static host)