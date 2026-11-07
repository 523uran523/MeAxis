# MeAxis — промпт для продолжения T1.1 (платёжный канал)

Скопируй в новый чат первым сообщением.

---

## Контекст

Repo: `C:\Users\523ur\Documents\MyProjects\MeAxis` → `origin/master`
Глобальный план: `docs/ROADMAP_PLAN_V1.md` (единственный источник приоритетов).
Стартовая точка релиза 0.5 — **T1.1** (платёжный канал и выдача лицензий).
Мы уже закрыли примерно половину T1.1: **кодовая часть дошла до середины.**

Текущая версия: `0.4.34+49`, HEAD `87e2bfa` (docs: full app docs).

## Что уже сделано (НЕ переделывай)

### В репозитории, но не закоммичено (untracked)
1. **`web/buy/index.html`** + **`web/buy/success.html`** — статическая страница покупки.
   - Цена: `3 900 ₽ / $39`, разовая, без подписки.
   - Каналы: ЮKassa (РФ), Stripe (мир), крипто (опционально).
   - Paywall-screen ссылка уже есть: `PaywallScreen.purchaseUrl = 'https://meaxis.app/buy'`, кнопка `Купить Premium на сайте` → `launchUrl(..., externalApplication)`.
   - Кнопки оплаты сейчас — `mailto:` fallback (manuel), пока `CONFIG.rfUrl/worldUrl/cryptoUrl` не заполнены. Заполняются после заведения договоров.
   - success.html показывает «Оплата принята», поля для email, ссылка `mailto:support@meaxis.app`.

2. **`server/license_webhook.mjs`** (~350 строк, node 0-check OK, без внешних зависимостей).
   - Эндпоинты:
     - `GET /health` — флаги (ykassa/license/smtp/ledger).
     - `POST /webhook` — ЮKassa уведомление.
   - `processNotification(body)`:
     - проверяет `body.event === "payment.succeeded"`.
     - **не доверяет телу** — повторно запрашивает платёж у ЮKassa API (`api.cloud.yandex.ru/v1/payment/payments/:id`, Basic auth) → в продакшене endpoint ЮKassa = `api.yookassa.ru` (здесь TODO-комментарий нужен).
     - при `payment.status !== "succeeded"` — игнорирует.
     - `email` из `payment.metadata.email` (нижний регистр, trim).
     - антидубль: если для email уже есть ключ — повторная отправка тем же ключом.
     - монтирует ключ: Ed25519-подпись 32-byte seed (из `LICENSE_PRIVATE_KEY`), payload `{"v":1,"id":...,"name":"MeAxis Premium","email":...,"plan":"premium","type":"lifetime","issued":ISO}` — **формат совпадает с `tool/license_tool.dart sign`** (base64url без padding, раунд-трип через `base64Url.encode`).
     - дописывает строку в ledger `licenses_ledger.jsonl` (email, payment id, сумма, license id, key_hash = sha256(key)).
     - **в ledger также пишет сам ключ открытой строкой** (`key`) — нужно для повторной выдачи; путь должен быть вне git.
     - доставка: SMTP (если задан) через встроенный мини-SMTP-клиент EHLO/STARTTLS/AUTH LOGIN, иначе — запись в `manual_queue.txt`.
   - ledger healing при старте (бросает повреждённые строки).

## Что осталось (шаги 3–6 плана)

3. **README сервера** (`server/README.md`):
   - переменные окружения (PORT=3000, YKASSA_SHOP_ID, YKASSA_SECRET_KEY,
     LICENSE_PRIVATE_KEY, LEDGER_PATH, SMTP_HOST, SMTP_PORT, SMTP_USER,
     SMTP_PASS, MAIL_FROM), а также `SUPPORT_EMAIL`.
   - инструкция по получению 32-byte seed из `tool/license_tool.dart generate` → положить в `LICENSE_PRIVATE_KEY`.
   - способ запуска: `node server/license_webhook.mjs`.
   - TODO: endpoint ЮKassa — `api.yookassa.ru/v3/payments/:id` (сейчас в коде `api.cloud.yandex.ru` — погрешность, поправить при интеграции).
   - заметка про хранение ledger вне git (gitignore).
   - «ручной fallback» (сервер не обязателен) для первых 10 продаж.

4. **Цена в PaywallScreen** и в документации:
   - добавить на экран `PaywallScreen` строку цены `3 900 ₽ · $39, разово` над кнопкой «Купить Premium на сайте» (сейчас нет).
   - в `web/buy/index.html` уже цена есть.

5. **gitignore ledger**: добавить в `.gitignore` строки:
   - `server/*_ledger.jsonl`, `server/*_queue.txt`, `server/*.key`, `.env*` на уровне репо (уже есть `*.env`).
   - убедиться, что ledger `server/licenses_ledger.jsonl` не попадёт в git.

6. ** Bump версии `0.4.35+50` (по плану работы после каждого T-пункта)**:
   - `pubspec.yaml`: `version: 0.4.35+50`.
   - добавить секцию в `CHANGELOG.md`.
   - tick чекбокс `[ ] T1.1 DoD` в `docs/ROADMAP_PLAN_V1.md` (найди строку
     `### T1.1 — Платёжный канал...`, под DoD чекбоксы — прочитай файл).
   - обновить даты в `docs/CONTINUE_PROMPT.md` при необходимости.

7. **Проверка качества**: `flutter analyze --no-pub` → 0 issues, `flutter test` (ожидаем 52 passed + новые, если добавили).
8. **Коммит + пуш**: `git add` всего, `git commit -m "feat: T1.1 payment channel ..."` и `git push origin master`.

## Бэклог (не чинить сейчас, запиши при необходимости)

См. `docs/CONTINUE_PROMPT.md` «Бэклог находок».

## Соглашения (соблюдать, как в референсах)

- Только Cupertino; UI на русском.
- Деньги целые копейки.
- Минимум комментариев («зачем»).
- После каждого изменения — не больше 3 строк прозы (режим CLI).
- Коммит сных данных: НЕ откатывай (правило из AGENTS.md).
- Проверки: запускай analyze/test после закрытия группы T-пунктов, не после каждой правки.

## Известные погрешности сервера, которые следует поправить (не блокируют кодовую часть)

1. Endpoint верификации ЮKassa в коде `api.cloud.yandex.ru/v1/payment/payments/:id` → в продакшене `api.yookassa.ru/v3/payments/:id` + Basic auth `shopId:secret`. Документация говорит «не доверять телу вебхука, перезапрашивать платёж». Исправление: правильный URL в `fetchYkassaPayment`.
2. SMTP — мини-имплементация. В продакшене можно заменить на nodemailer (аккуратно: на сервере node, не собирать в приложении).
3. `key` лежит открыто в jsonl — нужен readonly file mode на сервере (chmod 600).
4. Порт/хостинг — TBD (VPS, gh-pages для web/buy, ngrok для локальной отладки).

## «Сделать руками» — список для пользователя (в конце использовать в README/примечании release notes)

- ИП / самозанятость.
- Договор с ЮKassa → кладем `YKASSA_SHOP_ID` и `YKASSA_SECRET_KEY`.
- Stripe Payment Link (опционально).
- Запуск `dart run tool/license_tool.dart generate` → seed (32 байта base64) — в `LICENSE_PRIVATE_KEY`; public key уже зашит в приложении (`LicenseService.defaultPublicKeyBase64` = `Ss7LbA5uqYhgikpEHZFsyEsDxszRGAf3Sl/5wwrBVWY=`) → не менять без перекомпиляции.
- хостинг: gh-pages для `web/buy`, VPS для `server/license_webhook.mjs`.
- DNS `meaxis.app` → gh-pages + /buy.
- SMTP-учётка (Яндекс.Почта для бизнеса / SendGrid).
- Первые 10 продаж можно вручную (mail queue).

## Проверка модуля: end-to-end smoke-test

1. `LICENSE_PRIVATE_KEY=$(dart run …)` — не запускай, ключ уже есть у пользователя (вне repo).
2. Node сервер: `cd server && PORT=3000 LICENSE_PRIVATE_KEY=<seed> node license_webhook.mjs`.
3. Проверка: `curl http://localhost:3000/health`.
4. Симуляция уведомления (без реальной верификации ЮKassa — для прода заменить на результат GET-запроса): не тестировать просто; поведение верификации описано в коде.

Обрати внимание: вебхук **не верифицирует подпись** ЮKassa на body, а перезапрашивает платёж у ЮKassa (как описано в документации ЮKassa). Если в проекте позже нужно тестировать локально — под stub YKassa endpoint.

---

## Режим работы (обязателен, как предыдущий чат)

1. Пакетные правки.
2. flutter analyze --no-pub и flutter test — только когда закрыта задача, не после каждой правки.
3. После T1.1: tick чекбокс в ROADMAP, bump версии, коммит + пуш.
4. Не расширять скоуп.

Начни с чтения: `docs/CONTINUE_PROMPT.md`, `docs/ROADMAP_PLAN_V1.md` (секции 0–1, T1.1).
Затем выполнить оставшиеся шаги 3→8, завершить T1.1 и перейти к T1.3 (разрешения на Android 13+) по плану промпта.

Общий кач-во: на каждом изменении запускай `node --check server/license_webhook.mjs`, финально — `flutter analyze --no-pub` + `flutter test`.
