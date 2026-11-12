---
ticket: ISTL-7939
type: Task
generated: 2026-11-12T06:40:40+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7939 — Warm-transfer limit on regular AutoMatch sales for a program

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7939

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-11-02  |  **Updated:** 2026-11-11  |  **Labels:** —

## 🆕 Delta

- 📎 new attachment: `34499_ISTL-7939-FE-IMPACT.md`
- 🔗 new PR #1010 (OPEN)

## Description

#### Context

Follow-up to warm transfer v1 (not part of the v1 release).

Today a program with warm transfer on buys every matching lead. When a warm transfer can't run (provider not on the list, buyer busy, outside calling hours, budget or Top-Up short, payment failed) the program still gets the lead as a regular AutoMatch sale at the lead price. So a buyer signed up for warm transfer may get only regular leads and never experience a transfer.

Ivan asked for an admin control so a buyer signed up for warm transfer gets warm transfers first, not just regular AutoMatch.

Decision on where the setting lives — Serhii (Head of Development), 2 Nov 2026. Ivan asked for a per-buyer setting with its own admin permission. We keep it per AutoMatch program instead, next to the existing warm-transfer controls, with the existing subscriptions_update permission and no new credential. This is Serhii's call, not Ivan's; to be discussed with Ivan later.

#### How it works

Two new program settings in the admin warm-transfer block:

- "Limit regular sales" toggle (warm_transfer.regular_limit_enabled, default off).

- "Regular leads between warm transfers" (warm_transfer.regular_limit, whole number ≥ 0, default 0) — shown and required only while the toggle is on.

Toggle
Number
Result

off
—
no limit, today's behaviour

on
0
warm transfer only: the program gets no regular AutoMatch leads

on
N > 0
the program can get N regular leads; then regular leads stop until the program gets a warm transfer, and the count starts again from 0

Turning the toggle off removes the limit and keeps the number. The toggle is shown only while warm transfer is on for the program; with warm transfer off the limit is ignored.

A warm transfer counts when the seller agreed and we started calling the buyer: outcome connected or buyer_missed (the same outcomes where we keep the fee). Seller not reached, declined, opt-out, callback request, technical failure and needs_review don't count.

Timeout. New platform setting "Regular-sales limit timeout, minutes" (warm_transfer_quota_timeout_minutes), set to 4320 (3 days) on the production rollout. If the limit is used up and no warm transfer counts within this many minutes from the moment it was used up, regular leads resume and the count starts again from 0.

##### While the limit is used up

- Ranking: the program stays a candidate only when it can take a warm transfer for this lead (warmTransferSale.evaluate returned no reason). Otherwise it's dropped before ranking, and the lead goes to the next program.

- Warm-transfer sale fails after it started (sell → fallback: payment failed, Top-Up short, budget or buyer claim lost, caller ID missing): no regular sale to this program. The lead and any budget claim are released and the lead goes to the next program by price priority. The next program follows today's rules: a warm transfer at the total price if it can, otherwise a regular sale at its lead price.

- Manual sale by an admin (manually = true) and JV lookup: the program is skipped.

- fitSubscription (Quality Hub autobuy / weekend_autobuy hub types, PING/POST price): the program counts as a fit only when the lead could go as a warm transfer (the lead's provider has warm transfer on and the platform total is set). Otherwise it doesn't count, so it doesn't raise the PING bid or mark the lead as AutoMatch for a lead it can't buy.

- Every skip is recorded with the new reason warm_transfer_quota (skip reasons on the round and on the lead, like the existing ones).

#### Scope

BE (ispeedtolead-be)

- modules/autobuy/autobuy.schema.js — warm_transfer.regular_limit_enabled: Boolean (default false), warm_transfer.regular_limit: Number (integer ≥ 0, default 0).

- modules/warm_transfer/warm_transfer.program.js — PATCH /api/subscriptions/:id/warm-transfer accepts both fields (limit must be an integer ≥ 0, else 400), same admin check, written to the admin log.

- Program response for admins: limit state — regular leads since the last counted warm transfer, whether regular leads are paused and until when (timeout).

- modules/autobuy/autobuy.service.js — subscription() and fitSubscription() as described above.

- modules/warm_transfer/warm_transfer.settings.js — validation and reading of warm_transfer_quota_timeout_minutes (whole number > 0); seed 4320 in scripts/seedWarmTransferSettings.js.

- modules/warm_transfer/warm_transfer.enums.js — skip reason warm_transfer_quota.

FE (ispeedtolead-fe)

- Admin program page, subscription2-admin/warm-transfer-program-fields: the toggle and the number field. Hint under the number: "0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer or the timeout passes." Below it, read-only state: "X of N regular leads since the last warm transfer" and, when paused, "Regular leads paused until a warm transfer or <date, time>".

- Admin settings, fpm-settings/warm-transfer-settings: field "Regular-sales limit timeout, minutes".

- Label for the skip reason warm_transfer_quota wherever v1 shows warm-transfer skip reasons (warm-transfer.copy.ts).

#### Out of scope

- Per-buyer setting and a separate admin permission (see the decision above).

- Showing the limit to the buyer.

- Any change to the monorepo: the outcome is already stored on the order; the count is read from orders in the monolith.

#### Technical notes

- The outcome is settled in the monorepo (order-service). Count regular orders from the monolith side: regular AutoMatch orders of the program created after the later of (the last counted warm transfer settled, the last timeout reset, the moment the limit was turned on or changed). The warm_transfer partial index on orders already exists.

- Check autobuy_coupon_club.service.js → sellLead: if it sells to the same programs, apply the limit there too.

#### Acceptance criteria

1. Toggle off: AutoMatch behaves exactly as today (existing tests pass unchanged).

2. Toggle on, limit 0, lead from a provider without warm transfer: the program is not sold the lead, the next program gets it, skip reason warm_transfer_quota is recorded.

3. Toggle on, limit 0, lead from a warm-transfer provider, all checks pass: the program gets a warm-transfer sale as in v1.

4. Toggle on, limit 0, a check fails (buyer busy, outside the calling window, budget short, Top-Up short, opted-out seller, lead price ≥ total): the program is dropped before ranking and the lead goes to the next program.

5. Toggle on, limit 0, the warm-transfer charge is declined: no regular sale to this program, lead and budget claims released, the next program gets the lead — as a warm transfer if it can, otherwise at its lead price.

6. Toggle on, limit 2: the program gets 2 regular leads, the 3rd regular lead goes to the next program; after a warm transfer with outcome connected or buyer_missed, the program can get 2 regular leads again.

7. A warm transfer with outcome seller_not_reached, seller_declined, seller_opt_out, callback_requested, technical_failure or needs_review doesn't reset the count.

8. Timeout 4320 min (3 days): with the limit used up and no counted warm transfer for 4320 minutes, the program gets regular leads again and the count starts from 0.

9. Manual AutoMatch sale by an admin and JV lookup skip a program whose limit is used up.

10. fitSubscription doesn't return a program whose limit is used up for a lead from a provider without warm transfer: no autobuy hub type and no effect on the PING price from that program.

11. Warm transfer off on the program: the limit is ignored and the toggle is hidden.

12. Admin page: turning the toggle on shows the number field with 0; -1, 1.5, empty or text can't be saved (field error on FE, 400 on BE); turning it off keeps the number; every change is in the admin log.

13. Admin page shows the regular-lead count and, when paused, until when.

14. Admin settings show and save "Regular-sales limit timeout, minutes"; 0, negative, fractional or empty can't be saved.

15. The skip reason warm_transfer_quota has a human-readable label in the admin views.

16. Unit tests: BE for AC 1–11 (next to warmTransferAutobuyWiring.test.js / warmTransferSale.test.js), FE (Vitest) for the field validation and the settings field.

#### Dependencies

- Warm transfer v1 merged: ISTL-7896, ISTL-7897, ISTL-7899.

#### Possible conflicts

- ISTL-7894 (Code review) — both change ispeedtolead-be/modules/autobuy/autobuy.service.js: 7894 adds a buyer-lead exit at the start of subscription() and changes the rejected-lead check at the start of fitSubscription(), which this task also filters; both add fields to autobuy.schema.js. Different blocks, so a textual merge conflict is unlikely, but whichever lands second must rerun the AutoMatch tests.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
Ivan Rieka, Yuri Saiko

### Assigned BE
Oleksii Tupota

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **блокує** `ISTL-7894` — Use Estated property data instead of seller answers for lead params (matching, filters, display) *(Test on dev)*
- ✓ **пов'язаний** `ISTL-7940` — Admin fields for the warm-transfer quota and its timeout *(Canceled)*
- ✓ **пов'язаний** `ISTL-7895` — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer *(Done)*

### `ISTL-7894` — Use Estated property data instead of seller answers for lead params (matching, filters, display)

**блокує**  |  Task  |  Test on dev  |  пріоритет Medium  |  Oleksii Vasylenko

#### Background

Support case: lead 6ad8b1cda1e6a493eda0948c (6422 Osier Cv, Bartlett TN) was delivered by FPM to voldawgventures@gmail.com, whose program excludes 3000–4000 sq ft. The lead page shows 3,394 sq ft, yet the lead passed the filter.

Root cause: the seller picked Square footage = "2000 - 3000" on the form. AutoMatch matches include_lead_params against lead.form[].value (seller answer) only (modules/autobuy/autobuy.service.js:903-907), while the lead page shows premium_details[].exact_value from Estated/RealEstateAPI (

ISTL-7224
Done

). The same lead also disagrees with Estated on year (seller 1970-1980 vs Estated 2022) and bedrooms (3 vs 4). …

### `ISTL-7940` — Admin fields for the warm-transfer quota and its timeout

**пов'язаний**  |  Task  |  Canceled  |  пріоритет Medium  |  Unassigned  |  резолюція: Won't Do

#### Context

Follow-up to warm transfer v1 (not part of the v1 release). UI for the program quota "Regular leads between warm transfers" — behaviour and decisions are in ISTL-7939 (BE task). The setting lives on the AutoMatch program, next to the existing warm-transfer controls (Serhii's decision, 2 Nov 2026).

#### Scope (ispeedtolead-fe)

- Admin program page — subscription2-admin/warm-transfer-program-fields: number field "Regular leads between warm transfers", empty = no limit. Hint: "Empty — no limit. 0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer (or the timeout passes)." Shown and editable only while warm transfer …

### `ISTL-7895` — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

**пов'язаний**  |  Epic  |  Done  |  пріоритет Medium  |  Karmanov.artem0102  |  резолюція: Done

#### Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to the buyer.

A warm-transfer lead has one total price set in the AutoMatch settings (working value $300): the program's normal lead price plus the warm-transfer fee (total − lead price). If the transfer doesn't happen, the buyer keeps the lead at the lead price and the fee goes back to their Top-Up balance. …

## Development (PRs / branches — Jira dev panel)

- **#1010** `OPEN` — [ISTL-7939] feat(warm-transfer): regular-sales limit between warm transfers
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1010  ·  `feature/ISTL-7939-warm-transfer-limit-automatch` → `dev`  ·  updated 2026-11-11
- **#994** `MERGED` — [ISTL-7939] Limit regular AutoMatch sales between warm transfers per program
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/994  ·  `feature/ISTL-7939/warm-transfer-regular-limit` → `dev`  ·  updated 2026-11-10
- branch `feature/ISTL-7939-warm-transfer-limit-automatch` — iSpeedToLead/ispeedtolead-fe
- branch `feature/ISTL-7939/warm-transfer-regular-limit` — iSpeedToLead/ispeedtolead-be

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34499` ISTL-7939-FE-IMPACT.md — application/octet-stream — 10346 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-11-02)*
  - before: h2. Context

Follow-up to warm transfer v1 (not part of the v1 release).

Today a program with warm transfer on buys every matching lead. When a warm transfer can't run (provider not on the list, buyer busy, outside calling hours, budget or Top-Up short, payment failed) the program still gets the le
  - after:  h2. Context

Follow-up to warm transfer v1 (not part of the v1 release).

Today a program with warm transfer on buys every matching lead. When a warm transfer can't run (provider not on the list, buyer busy, outside calling hours, budget or Top-Up short, payment failed) the program still gets the le
- **description** edited by Sergey Maystrenko *(2026-11-02)*
  - before: h2. Context

Follow-up to warm transfer v1 (not part of the v1 release).

Today a program with warm transfer on buys every matching lead. When a warm transfer can't run (provider not on the list, buyer busy, outside calling hours, budget or Top-Up short, payment failed) the program still gets the le
  - after:  h2. Context

Follow-up to warm transfer v1 (not part of the v1 release).

Today a program with warm transfer on buys every matching lead. When a warm transfer can't run (provider not on the list, buyer busy, outside calling hours, budget or Top-Up short, payment failed) the program still gets the le
- 👤 assignee changed 2× — latest Oleksii Tupota → **Ilya Bielov** by Oleksii Tupota *(2026-11-10)*

_Status: 7 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7896`
- `ISTL-7897`
- `ISTL-7899`

## Comments (chronological, full — raw)

- **Oleksii Tupota** *(2026-11-10)*: BE merged to dev (PR #994, merge b91e15ff1).

Decision to confirm with product: limit 0 = warm transfer only, and the timeout does not apply. Regular leads stay paused until a warm transfer counts. This was the team lead's decision on 2026-11-09. AC 8 does not exclude 0, so please confirm.

Open questions:

1. Transfers that don't count (seller declined, not reached, opt-out, callback, technical failure) neither count as a regular sale nor restart the count.

2. Refunded orders still count as regular sales.

3. PING may promise a lead that the POST then refuses (budget, calling window, seller phone).

4. The limit is soft under concurrent leads: parallel leads can go one sale over.

5. Regular sales made while warm transfer is switched off platform-wide count once it is switched back on.

6. A needs_review transfer resolved days later restarts the count at the time it is resolved.

Deploy (per environment, before release): run the orders index script modules/warm_transfer/scripts/createOrdersSubscriptionIndex.mongosh.js, then node scripts/seedWarmTransferSettings.js --apply.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 2 PR(s), 2 branch(es)
- [x] Related tickets fetched — 3/3 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 25 events, 2 content edit(s), 2 assignee move(s), 0 reopen(s), 7 status toggles
- [x] Attachments listed — 1 (downloaded after the parse)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 3 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — 2 change(s) vs the previous fetch
