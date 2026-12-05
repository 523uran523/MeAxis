# MeAxis — задачи, время, финансы и цели

Единый local-first органайзер. Включает задачи с канбан/календарём/списком, финансы (счета, операции, бюджеты, регулярные платежи, долги), цели, привычки, фокус-таймер и аналитику.

## Быстрый старт

### Требования
- Node.js ≥ 18
- npm
- Для Android: JDK 17+ (или 21), Android SDK, Gradle (через wrapper)

### Установка зависимостей
```bash
npm install
```

### Режим разработки
```bash
npm run dev
# открывает http://localhost:3000
```

### Продакшн-сборка
```bash
npm run build
# создаёт папку dist/
```

### Предпросмотр собранной версии
```bash
npm run preview
```

### Проверка типов
```bash
npm run lint
```

## Скрипты npm

| Команда | Описание |
|---------|----------|
| `npm run dev` | Dev-сервер Vite на :3000 |
| `npm run build` | Продакшн-сборка в `dist/` |
| `npm run preview` | ЛОкальный предпросмотр сборки |
| `npm run clean` | Удалить `dist/` и `server.js` |
| `npm run lint` | Проверка типов TypeScript |

## Структура проекта

```
meaxis_new/
├── src/
│   ├── App.tsx              # Главный роутер
│   ├── main.tsx             # Точка входа React
│   ├── components/          # Модальные окна, AppShell
│   ├── core/                # money.ts, taskParser.ts
│   ├── state/               # MeAxisContext (глобальное состояние)
│   ├── types/               # Типы
│   └── views/               # Экраны (Сегодня, Задачи, Финансы и т.д.)
├── public/
│   ├── favicon.png
│   ├── meaxis-icon.png
│   └── assets/aistudio/     # Документация (ТЗ, UI-макет)
├── android/                 # Нативный Android (Capacitor)
│   ├── app/
│   ├── capacitor-cordova-android-plugins/
│   └── gradlew              # Gradle wrapper
├── capacitor.config.json    # Конфигурация Capacitor
└── dist/                    # Выходная сборка (после npm run build)
```

## Android

Приложение упаковано в Capacitor (Web → Native Android).

### Связь веб- и Android-проектов

1. **Соберите web-часть:**
   ```bash
   npm run build
   ```

2. **Синхронизируйте с Android:**
   ```bash
   npx cap sync android
   ```

3. **Соберите APK:**
   ```bash
   cd android
   # Убедитесь что JAVA_HOME указывает на JDK 17+ (в проекте используется 21)
   .\gradlew.bat assembleDebug
   ```

   APK появится в `android/app/build/outputs/apk/debug/app-debug.apk`

4. **Установите на устройство:**
   ```bash
   adb install android/app/build/outputs/apk/debug/app-debug.apk
   ```

### Требования Android
- JDK 17+ (рекомендуется 21 для совместимости с AGP 9.x)
- Android SDK с platform android-34+
- Gradle (автозагрузка через wrapper)

### Переопределение Java-версии
В `android/variables.gradle`:
```groovy
ext {
    jvmTargetVersion = '17'  // или '21'
    ...
}
```

Эта переменная подставляется в `compileOptions` всех Gradle-файлов.

## Переменные окружения

Файл `.env.local` (не коммитится):

| Переменная | Описание |
|------------|----------|
| `GEMINI_API_KEY` | Ключ Gemini для AI-фич (если используется) |
| `APP_URL` | URL для self-referential ссылок (необязательно) |

См. `.env.example` в корне.

## Документация

В `public/assets/aistudio/` лежат:
- **MeAxis_TZ_2.0** — Техническое задание 2.0 (полное ТЗ)
- **MeAxis_UI_2.0** — Интерактивный HTML-макет

ТЗ описывает приоритеты (P0–P3), дизайн-токены, правила работы с деньгами, структуру экранов, миграции БД и критерии приёмки.

## Лицензия
Приватный проект.
