# MeAxis license server — skeleton

Ручная выдача лицензий для MeAxis Premium.

## Минимальный запуск (ручное всё)

1. Сгенерируй ключевую пару (один раз):
   ```bash
   dart run tool/license_tool.dart generate
   ```
   Вне repo (`../MeAxis-license-keys`) появится `private.key` (32 байта base64-seed) и `public.key` (base64-публичный, base 64 без padding).
2. Зашила `public.key` уже в приложении `LicenseService.defaultPublicKeyBase64` (`Ss7LbA5uqYhgikpEHZFsyEsDxszRGAf3Sl/5wwrBVWY=`) → не меняй без перекомпили.
3. На сервере (VPS/Coolify) установи env и запусти:
   ```bash
   PORT=3000 \
   LICENSE_PRIVATE_KEY="$(cat ../MeAxis-license-keys/private.key)" \
   node /opt/meaxis-server/license_webhook.mjs
   ```
   Без `YKASSA_*` и SMTP сервер всё равно отвечает `GET /health` с `{"ykassa":false,...}`.
4. Используй `POST /webhook` вручную (curl) для детонации лицензии первым клиентам:
   ```bash
   curl -XPOST http://localhost:3000/webhook -d '{"event":"payment.succeeded","object":{"id":"test-1","metadata":{"email":"ivan@example.com"}}}' -H 'Content-Type: application/json'
   ```

## Автоматическая выдача (ЮKassa webhook)

Канал:
- **Клиент** `PaywallScreen.purchaseUrl` → `https://meaxis.app/buy` (`web/buy/index.html`).
- **ЮKassa** после оплаты шлёт уведомление на `POST /webhook` этого сервера.
- **Сервер** (этот файл) проверяет платёж через API ЮKassa (НЕ доверяя телу вебхука), монтирует Ed25519-ключ (договорённость о формате с `tool/license_tool.dart sign`), пишет в `licenses_ledger.jsonl` и присылает ключ на email через SMTP.

Перевод URL-а: в продакшене ЮKassa endpoint — `https://api.yookassa.ru/v3/payments/{paymentId}`. В скелете написан `https://api.cloud.yandex.ru/v1/payment/payments/{id}` — поменяй в `fetchYkassaPayment`, когда будешь подключать автоматику.

## Переменные окружения

| Var | Обяз. | Описание |
| --- | --- | --- |
| `PORT` | no | порт (default 3000) |
| `YKASSA_SHOP_ID` | yes* (автоматика) | ID шоп-а в ЮKassa |
| `YKASSA_SECRET_KEY` | yes* | секретный ключ ЮKassa |
| `LICENSE_PRIVATE_KEY` | yes | base64-32-byte seed из `tool/license_tool.dart generate` |
| `LEDGER_PATH` | no | путь к jsonl (default `server/licenses_ledger.jsonl`) |
| `SMTP_HOST` | no | без SMTP лицензии идут в `manual_queue.txt` |
| `SMTP_PORT` | no | (default 587) |
| `SMTP_USER` / `SMTP_PASS` | no | creds SMTP (AUTH LOGIN) |
| `MAIL_FROM` | no | от кого (default `MeAxis <no-reply@meaxis.app>`) |

\*без них сервер отдаёт 400 на `/webhook` (данные от ЮKassa не верифицируются), но `/health` остаётся 200.

## Ledger

Одна строка на одну выдачу лицензии (`licenses_ledger.jsonl`):
```json
{"ts":"...","email":"ivan@example.com","ykassa_payment_id":"...","amount_minor":390000,"currency":"RUB","license_id":"abc123","key_hash":"sha256(key)","key":"MEAXIS1...."}
```
Хранится вне git (`.gitignore`). В `key_hash` — sha256 ключа (чтобы сверить без на-диске ключа в UI).
Тот же `key` записан открыто (для повторной выдачи). Поставь `chmod 600` на файл на сервере.

## Ручной fallback (первые 10 продаж)

ДоCONNectа автоматики продажи можно обслужить вручную:
1. Покупатель платит БЕЗ вебхука - либо через `mailto:support@meaxis.app` на `web/buy/index.html`, либо на карту.
2. На сервере или на рабочем компьютере:
   ```bash
   dart run tool/license_tool.dart sign --name "Имя" --email "a@b.c" --days 3650
   ```
3. Отправить ключ ответственным письмом.

В `server/license_webhook.mjs` доставка без SMTP пишет в `manual_queue.txt`, что тоже допустимо.

## Предупреждение

- Не пушь `private.key` / ledger / `.env`!
- `server/*.jsonl`, `server/*_queue.txt`, `server/*.key` — gitignored.

## План автоматизации (когда юрлицо/шоп готово)

1. ИП / самозанятость.
2. Договор с ЮKassa -> `YKASSA_SHOP_ID` + `YKASSA_SECRET_KEY`.
3. Stripe Payment Link (через `CONFIG.worldUrl` в `web/buy/index.html`), хостинг gh-pages.
4. DNS `meaxis.app` -> gh-pages + `/buy`.
5. SMTP (Yandex for Business / SendGrid): `SMTP_*`.
6. Тестовая оплата ЮKassa -> проверь, что ключ приходит на email в 2 минуты и активируется в `LicenseScreen`.
7. Покрой webhook тестами (curl-скрипт в `tests/` вне репо).
