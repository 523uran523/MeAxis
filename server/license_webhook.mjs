// MeAxis license webhook (skeleton, no external dependencies).
//
// Receives YKassa payment notifications, verifies them via the YKassa API,
// issues a lifetime Ed25519-signed license key (same format as
// tool/license_tool.dart) and records it in a local ledger.
//
// Env vars (see server/README.md):
//   PORT, YKASSA_SHOP_ID, YKASSA_SECRET_KEY, LICENSE_PRIVATE_KEY,
//   LEDGER_PATH, SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS, MAIL_FROM
//
// Run: node server/license_webhook.mjs

import { createServer } from "node:http";
import { createPrivateKey, randomBytes, sha256, sign as cryptoSign } from "node:crypto";
import { existsSync, appendFileSync, readFileSync, writeFileSync } from "node:fs";
import net from "node:net";
import tls from "node:tls";
import { fileURLToPath } from "node:url";
import path from "node:path";

const PORT = Number(process.env.PORT ?? 3000);
const SHOP_ID = process.env.YKASSA_SHOP_ID ?? "";
const YKASSA_SECRET = process.env.YKASSA_SECRET_KEY ?? "";
const LEDGER_PATH = process.env.LEDGER_PATH
  ? path.resolve(process.env.LEDGER_PATH)
  : path.join(path.dirname(fileURLToPath(import.meta.url)), "licenses_ledger.jsonl");
// 32-byte Ed25519 seed, base64 — same file that
// `dart run tool/license_tool.dart generate` writes to private.key.
const PRIVATE_KEY_B64 = process.env.LICENSE_PRIVATE_KEY ?? "";

// ---------------------------------------------------------------------------
// License issuing (must stay byte-compatible with lib/core/licensing/* and
// tool/license_tool.dart).
// ---------------------------------------------------------------------------

function newLicenseId() {
  return randomBytes(8).toString("hex");
}

function signLicenseKey({ name, email }) {
  const seed = Buffer.from(PRIVATE_KEY_B64, "base64");
  if (seed.length !== 32) {
    throw new Error("LICENSE_PRIVATE_KEY must be a base64 32-byte seed");
  }
  const privateKey = createPrivateKey({
    key: seed,
    format: "raw",
    type: "okp",
    algorithm: { name: "Ed25519" },
  });
  const payload = {
    v: 1,
    id: newLicenseId(),
    name,
    ...(email ? { email } : {}),
    plan: "premium",
    type: "lifetime",
    issued: new Date().toISOString(),
  };
  const payloadBytes = Buffer.from(JSON.stringify(payload), "utf8");
  const signature = cryptoSign(null, payloadBytes, privateKey);
  const encode = (bytes) => Buffer.from(bytes).toString("base64url");
  return {
    key: `MEAXIS1.${encode(payloadBytes)}.${encode(signature)}`,
    licenseId: payload.id,
  };
}

function keyFingerprint(key) {
  return sha256(key).toString("hex");
}

// ---------------------------------------------------------------------------
// Ledger: one JSON line per issued key, used for audit and re-issuance.
// ---------------------------------------------------------------------------

function readLedger() {
  if (!existsSync(LEDGER_PATH)) return [];
  return readFileSync(LEDGER_PATH, "utf8")
    .split("\n")
    .filter(Boolean)
    .map((line) => JSON.parse(line));
}

function appendLedger(record) {
  const line = JSON.stringify(record);
  appendFileSync(LEDGER_PATH, line + "\n", "utf8");
}

// ---------------------------------------------------------------------------
// YKassa: verify the notification via the payment API (YKassa does not sign
// webhooks; the documented safety check is "fetch the payment yourself").
// ---------------------------------------------------------------------------

async function fetchYkassaPayment(paymentId) {
  const auth = Buffer.from(`${SHOP_ID}:${YKASSA_SECRET}`).toString("base64");
  const res = await fetch(
    `https://api.yookassa.ru/v3/payments/${encodeURIComponent(paymentId)}`,
    { headers: { Authorization: `Basic ${auth}` } },
  );
  if (!res.ok) throw new Error(`YKassa API ${res.status} for payment ${paymentId}`);
  return res.json();
}

async function processNotification(body) {
  if (body.event !== "payment.succeeded" || !body.object?.id) return;
  const payment = await fetchYkassaPayment(body.object.id);
  if (payment.status !== "succeeded") return;

  const email = String(payment.metadata?.email ?? body.object.metadata?.email ?? "").toLowerCase().trim();
  const ledger = readLedger();
  const existing = ledger.find((r) => r.email === email && email !== "");
  if (existing) {
    // Re-issuance: the customer re-paid or the key was lost. Send the same
    // key again instead of minting a new one (one key per email, lifetime).
    await deliverKey(email, existing.key, existing.licenseId, payment.id, true);
    return;
  }

  const { key, licenseId } = signLicenseKey({ name: "MeAxis Premium", email });
  appendLedger({
    ts: new Date().toISOString(),
    email,
    ykassa_payment_id: payment.id,
    amount_minor: Number(payment.amount?.value ?? 0) * 100,
    currency: payment.amount?.currency ?? "RUB",
    license_id: licenseId,
    key_hash: keyFingerprint(key),
    key,
  });
  await deliverKey(email, key, licenseId, payment.id, false);
}

// ---------------------------------------------------------------------------
// Delivery: SMTP if configured, otherwise write to a manual-queue file.
// ---------------------------------------------------------------------------

const MANUAL_QUEUE = path.join(path.dirname(LEDGER_PATH), "manual_queue.txt");

async function deliverKey(email, key, licenseId, paymentId, reissue) {
  const subject = "Ваш ключ MeAxis Premium";
  const text = [
    "Спасибо за покупку MeAxis Premium!",
    "",
    "Лицензионный ключ (действует вечно):",
    "",
    key,
    "",
    "Активация: MeAxis → Premium → «У меня уже есть ключ».",
    "Проверка выполняется офлайн, интернет не нужен.",
    "",
    `Идентификатор лицензии: ${licenseId}`,
    `Платёж: ${paymentId}${reissue ? " (повторная выдача)" : ""}`,
  ].join("\n");

  if (!email) {
    appendFileSync(MANUAL_QUEUE, JSON.stringify({ licenseId, key }) + "\n");
    console.log(`[manual] payment ${paymentId} has no email — key queued in ${MANUAL_QUEUE}`);
    return;
  }

  const smtpHost = process.env.SMTP_HOST;
  if (!smtpHost) {
    appendFileSync(MANUAL_QUEUE, JSON.stringify({ email, licenseId, key }) + "\n");
    console.log(`[manual] SMTP not configured — key for ${email} queued in ${MANUAL_QUEUE}`);
    return;
  }

  await smtpSend({
    host: smtpHost,
    port: Number(process.env.SMTP_PORT ?? 587),
    user: process.env.SMTP_USER ?? "",
    pass: process.env.SMTP_PASS ?? "",
    from: process.env.MAIL_FROM ?? "MeAxis <no-reply@meaxis.app>",
    to: email,
    subject,
    text,
  });
  console.log(`[ok] license ${licenseId} delivered to ${email}`);
}

// Minimal SMTP client (EHLO → STARTTLS → AUTH LOGIN → DATA). Enough for
// Yandex.Mail-for-Business / most corporate SMTP; swap for nodemailer if
// deliverability problems appear.
async function smtpSend(opts) {
  await new Promise((resolve, reject) => {
    let socket = net.connect(opts.port, opts.host);
    let buffer = "";
    let step = 0;

    const fail = (err) => { socket.destroy(); reject(err); };
    socket.on("error", fail);

    const sendLine = (line) => socket.write(line + "\r\n");
    const expect = (code, next) => {
      step++;
      socket.once("data", onData);
      socket._next = { code, next };
    };

    socket.on("data", (chunk) => {
      buffer += chunk.toString();
      let idx;
      while ((idx = buffer.indexOf("\r\n")) !== -1) {
        const line = buffer.slice(0, idx);
        buffer = buffer.slice(idx + 2);
        const handler = socket._onLine;
        socket._onLine = undefined;
        if (handler) handler(line);
      }
    });

    const say = (line, onReply) => {
      socket._onLine = (reply) => onReply(reply);
      sendLine(line);
    };

    say("EHLO meaxis.local", (greeting) => {
      if (!greeting.startsWith("250")) return fail(new Error("EHLO failed"));
      const supportsStarttls = greeting.includes("STARTTLS");
      const onAuthed = (codeLine) => {
        if (!codeLine.startsWith("250")) return fail(new Error("AUTH failed: " + codeLine));
        say("MAIL FROM:<" + opts.from.split("<")[1]?.slice(0, -1) + ">", (r) => {
          if (!r.startsWith("250")) return fail(new Error("MAIL FROM failed"));
          say("RCPT TO:<" + opts.to + ">", (r2) => {
            if (!r2.startsWith("250") && !r2.startsWith("251")) return fail(new Error("RCPT failed"));
            say("DATA", (r3) => {
              if (!r3.startsWith("354")) return fail(new Error("DATA failed"));
              const body = [
                `From: ${opts.from}`,
                `To: ${opts.to}`,
                "Subject: " + opts.subject,
                "Content-Type: text/plain; charset=utf-8",
                "MIME-Version: 1.0",
                "",
                opts.text,
                ".",
              ].join("\r\n");
              say(body, (r4) => {
                if (!r4.startsWith("250")) return fail(new Error("message rejected"));
                say("QUIT", () => { socket.end(); resolve(); });
              });
            });
          });
        });
        if (supportsStarttls) {
          socket.removeAllListeners("data");
          const upgraded = tls.connect({ socket, servername: opts.host }, () => {
            socket = upgraded;
            buffer = "";
            say("EHLO meaxis.local", (g2) => onAuthed(g2.startsWith("250") ? "250 STARTTLS" : g2));
          });
          upgraded.on("error", fail);
          sendLine("STARTTLS");
          // Consume the 220 reply on the plain socket, then upgrade.
          socket._onLine = (reply) => {
            if (!reply.startsWith("220")) fail(new Error("STARTTLS refused: " + reply));
          };
          return;
        }
        runAuth();
      };
      const runAuth = () => {
        if (opts.user) {
          say("AUTH LOGIN", (r) => {
            if (!r.startsWith("334")) return fail(new Error("AUTH LOGIN unsupported"));
            say(Buffer.from(opts.user).toString("base64"), (r2) => {
              if (!r2.startsWith("334")) return fail(new Error("username rejected"));
              say(Buffer.from(opts.pass).toString("base64"), onAuthed);
            });
          });
        } else {
          onAuthed("250 anonymous");
        }
      };
      if (!supportsStarttls) runAuth();
    });
  });
}

// ---------------------------------------------------------------------------
// HTTP server
// ---------------------------------------------------------------------------

const server = createServer(async (req, res) => {
  if (req.method === "GET" && req.url === "/health") {
    res.writeHead(200, { "content-type": "application/json" });
    res.end(JSON.stringify({
      ok: true,
      ykassa: Boolean(SHOP_ID && YKASSA_SECRET),
      licenseKey: Boolean(PRIVATE_KEY_B64),
      smtp: Boolean(process.env.SMTP_HOST),
      ledger: LEDGER_PATH,
    }));
    return;
  }

  if (req.method === "POST" && req.url === "/webhook") {
    let raw = "";
    req.on("data", (c) => (raw += c));
    req.on("end", async () => {
      try {
        const body = JSON.parse(raw || "{}");
        await processNotification(body);
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify({ ok: true }));
      } catch (err) {
        console.error("[webhook]", err);
        res.writeHead(400, { "content-type": "application/json" });
        res.end(JSON.stringify({ ok: false, error: String(err.message ?? err) }));
      }
    });
    return;
  }

  res.writeHead(404);
  res.end("not found");
});

server.listen(PORT, () => {
  console.log(`MeAxis license webhook on :${PORT}`);
  if (!PRIVATE_KEY_B64) console.warn("LICENSE_PRIVATE_KEY not set — key signing will fail");
  if (!SHOP_ID || !YKASSA_SECRET) console.warn("YKassa credentials not set — webhook will fail verification");
});

// Prevent a half-written ledger line from being parsed after a crash:
// rewrite the file without a trailing incomplete line.
function healLedger() {
  if (!existsSync(LEDGER_PATH)) return;
  const lines = readFileSync(LEDGER_PATH, "utf8").split("\n").filter(Boolean);
  const valid = [];
  for (const line of lines) {
    try { JSON.parse(line); valid.push(line); } catch { /* drop corrupt line */ }
  }
  writeFileSync(LEDGER_PATH, valid.join("\n") + (valid.length ? "\n" : ""), "utf8");
}
healLedger();
