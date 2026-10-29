# MeAxis licensing (30-day demo + Ed25519)

MeAxis ships as a fully functional app with a **30-day full-feature demo**.
After the demo expires, the app shows the activation screen and asks for a
license key. Every feature check is performed **offline** by verifying an
Ed25519 signature with a public key embedded into the app.

## How it works

### Demo

- On the first launch a `license_demo_started_at` timestamp is written to
  `SharedPreferences`.
- The demo lasts 30 days from that moment; days left are shown in the
  license tile (More / Settings) and on the activation screen.
- The system clock is monitored: `license_last_seen_at` stores the newest wall
  clock seen. If the system date is moved backwards more than an hour, the
  effective "now" stays at the last known time, so the demo cannot be extended
  by changing the device date.
- In debug builds (or after `MEAXIS_DEV_UNLOCK` is requested via the in-app
  button) the gate can be bypassed for a single session.

### License key

- Keys look like `MEAXIS1.<payload>.<signature>`.
- The payload is a compact JSON object, base64url-encoded:
  ```json
  {
    "v": 1,
    "id": "…",
    "name": "Person name",
    "email": "optional@email",
    "plan": "premium",
    "type": "personal | lifetime | subscription",
    "issued": "2026-10-29T00:00:00Z",
    "expires": "2027-10-29T00:00:00Z"
  }
  ```
- `expires` is optional: a key without it is a **lifetime** license.
- The signature is 64 bytes Ed25519, base64url-encoded.
- On activation the app checks: signature, version (1), plan (premium),
  `issued` not in the future, `expires` not in the past. The license is then
  stored in preferences and re-validated on every launch.

### Premium gating

- An activated, non-expired license makes `LicenseService.isPremium` true.
- The app ships with the full feature set; Premium is the "unlock after
  30 days" status. While the demo runs (or the license is active) every
  feature works. After the demo expires only the activation screen is shown
  until a valid key is entered.
- Premium state is exposed as a provider (`LicenseService`) so UI code can
  react to status changes.
- Debug builds expose a one-tap session bypass on the gate.

## Tooling

All key management is done offline with `tool/license_tool.dart`:

```bash
# Generate a key pair (once, for a new product line):
dart run tool/license_tool.dart generate
#   → writes private.key + public.key into ../MeAxis-license-keys

# Sign a personal license for one year:
dart run tool/license_tool.dart sign --private ../MeAxis-license-keys/private.key \
  --name "Customer" --email "customer@example.com" --days 365

# Lifetime license:
dart run tool/license_tool.dart sign --private ../MeAxis-license-keys/private.key \
  --name "Customer" --lifetime

# Verify a key:
dart run tool/license_tool.dart verify MEAXIS1.….…
```

The matching public key (`public.key`) must be copied as the base64 string
constant `LicenseService.defaultPublicKeyBase64` in
`lib/core/licensing/license_service.dart`. The **private key must never be
committed** — it lives in `../MeAxis-license-keys` (outside the repository).

## Files

- `lib/core/licensing/license_payload.dart` — payload model & JSON.
- `lib/core/licensing/license_service.dart` — demo clock, Ed25519 verification,
  persistence, state.
- `lib/features/licensing/license_screen.dart` — gate / management UI.
- `tool/license_tool.dart` — generator & signer.
- `test/license_service_test.dart` — demo + activation tests.
- `docs/LICENSING.md` — this document.
