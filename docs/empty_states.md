# Empty States

MeAxis EmptyState widget lives in `lib/app/ui.dart` and is used across 20+ screens. It
provides a consistent structure:

- `title` (header) + `message` (body)
- optional `art` (illustration)
- optional `actions` (SecondaryButton/PrimaryButton)
- optional `tip` (short contextual hint)

Contextual tips are documented in `docs/specs/2026-11-15-contextual-tips.md`.
Five primary states shipped: Transactions empty, Debts/Loans empty, Accounts empty,
Goals empty, Monthly plan empty. Each hides itself once data exists.

## Visual rules
- Use the existing EmptyState widget; do not build ad-hoc column layouts.
- Provide at least one actionable button (primary action / CTA to add data).
