---
name: domain-knowledge
description: Business rules of the lead marketplace (lead statuses, checkout, charging priority, balances, subscriptions, visibility, crons) — the expected results planner scenarios and verify verdicts are built from. Read by the planner and the verify agent.
paths:
  - "**/*lead*/**"
  - "**/*checkout*/**"
  - "**/*order*/**"
  - "**/*balance*/**"
  - "**/*premium*/**"
  - "**/*subscription*/**"
  - "**/*coupon*/**"
  - "**/*payment*/**"
---

# Domain knowledge — what the product is supposed to do

Expected results come from the AC, the code, or this file — never invented. Source: the QA team's
`/test` skill (v1.29, facts verified on stl-dev in 2026-08). The code is the final authority: when a
ticket touches one of these rules, confirm it in the BE/FE code before writing a scenario on it, and
fix this file when it has drifted.

## Lead statuses (`leads.status`)
- Lifecycle: `exclusive` → `sale` → `raw` → `soldout`. `active` and `clearance` are gone from the
  model enum (old documents may still carry `active`; assigning it is a ValidationError).
- `[Publish] → exclusive`. Exclusive bought with **Unlimited hold** → `soldout` at once.
- Crons: exclusive → sale after `sale_leads_hours` · sale → raw (exists, usually disabled) ·
  exclusive/sale → soldout after the per-category `soldout_old_leads_days`. Admin can set any status.
- **Buyout** exists ONLY for `sale`. `raw` has no buyout and no hold. `sale` and `raw` sell many times.
- Lead price $1–$1000, repriced by the BE at publish (state ratio, population, experiments) — read the
  final `price` from the DB, never from a publish response. A published lead with no price is a bug.

## Who sees a lead
- The lead feed shows only `visible: true` with `published_date` not null and within the last 30 days.
- A lead the user already bought (`orders` has `{user, lead}`) shows "View details" instead of
  "Buy lead" — pick a different lead for a purchase scenario.

## Checkout
- Two flows: **exclusive / sale** → new step-based dialog, ends on "Your order is complete";
  **raw** → old tab-based dialog, ends on an "Order confirmed" dialog with no summary and no breakdown.
- **A card on the account is required for EVERY lead type**, even when the balance covers the whole
  price; without one the pay button stays disabled.
- Exclusive hold options are labeled with ABSOLUTE totals, and **"48-hour hold" is PRE-SELECTED** —
  a base-price scenario must pick the base option explicitly. Premium users get "1 Hour" in place of
  "No hold". Sale step 1 = "Skip buyout" / "Buy out lead".
- During checkout only "Charged to card today: $X" is shown; the itemized breakdown (Money Balance /
  Bonus Balance / card •••• last4) appears on the completion screen. Lines sum to Order Total; a $0
  source is not shown.

## Charging priority (money path — assert the split, not just "paid")
| Lead type | Order | Card |
|---|---|---|
| exclusive | `balance_card` → `balance_refund` → card | yes; **bonus never used** |
| sale | `balance_bonus` → `balance_card` → `balance_refund` → card | yes |
| raw | `balance_card` → `balance_refund` | **never charged**; bonus not used |

- Known FE quirk: raw "Pay Now" enables on `balance_card` only, so `balance_refund` alone may leave it
  disabled although the BE would accept it.
- Price chain to check on a purchase: lead card → checkout → `orders` → `transactions` → Stripe.
  Buy-lead creates a legacy Stripe **Charge with `payment_intent: null`** — look at charges, not only
  intents. Stripe amounts are cents.

## Balances (`users`)
- Money balance = `balance_card` + `balance_refund`; Bonus balance = `balance_bonus` (expires at
  `date_burnout_balance_bonus`); Total = both.
- `users.stripe_card` can desync from Stripe (null in Mongo while Stripe holds a default card). Never
  conclude "no card" from Mongo alone — `GET /api/payment/cards` is authoritative.

## Premium subscription
- Monthly $89 · yearly (Pro) $599. Bonus balance is never used for subscriptions.
- Card charge OK → `active`, no trial. Card fails → `incomplete`; if `balance_card` + `balance_refund`
  cover the price the BE takes the balance, cancels the incomplete one and creates a NEW `trialing`
  subscription for one billing interval; the old one ends `incomplete_expired`.
- DealSpeed subscription access is gated by `stripe_card && active`, not by dates.

## Crons
- On dev **no cron fires on its own**: every schedule sits behind `CRONS_ENABLED === 'true'`, which dev
  does not set. The only trigger is `POST /api/crons/start {type}` by an admin holding the
  `crons_managing` credential.
- A 200 means **dispatched, not done** — prove the effect in the DB. A job registered only as
  `cron.schedule(...)` (e.g. scheduled email campaigns) has no manual trigger → its scenario is
  `🟤 SKIPPED (no manual trigger)`, not FAILED.
- Triggering a cron mutates shared data: main loop only, with the user's OK (`rules/flow-dev-db.md`).

## Severity by audience
A 500 from an **admin-only** endpoint fed a malformed payload that its own form never sends is an
observation, not a defect. The same crash on a public / user-facing / unauthenticated endpoint IS a bug.
