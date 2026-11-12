---
key: ISTL-7911
round: r3
title: [FE] Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B)
origin: 2026-11-10T15:09:30+02:00
archived: 2026-11-10T15:46:02+02:00
branch: feature/ISTL-7911-checkout-cart-remove-48-hour-2
pr: 1004
ships: 1
merged: 2026-11-10T13:44:05Z
dev_sha: 5ab64ced0b23
capabilities: —
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 3
files: 12
---

# ISTL-7911 · r3 — [FE] Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B)

Знімок `work/ISTL-7911/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: PR — у main і в dev
- research gate: A/B-тест — нічого не питати і не чіпати: «хай так і буде, все правильно працює — відразу перше обране» (Ilya)
- ship gate: Push + PR у main і в dev (Ilya; main — на прохання Sergey)
