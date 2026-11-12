# ISTL-7939 — Warm-transfer limit on regular AutoMatch sales for a program

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-11** · PR [#1010](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1010) → `dev` · branch `feature/ISTL-7939-warm-transfer-limit-automatch` · commit `e210b5d27`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Admins can cap regular (non-warm-transfer) AutoMatch sales per program. In the program's warm transfer block there is a new toggle, Limit regular sales, with a number field, Regular leads between warm transfers (0 means warm-transfer leads only). Under the field the admin sees the current state: X of N regular leads since the last warm transfer, and, when paused, Regular leads paused until a warm transfer or <date, time>. Platform settings (AutoMatch → Warm transfer) get a new field, Regular-sales limit timeout, minutes. The skip reason warm_transfer_quota gets a readable label (Regular sales limit used up).

## Why it was built this way
- **Per program, not per buyer.** Ivan asked for a per-buyer setting with its own permission; Serhii (02.11) kept it on the AutoMatch program behind `subscriptions_update`. The FE follows the program-level contract of the backend. Not yet re-confirmed with Ivan.
- **Limit 0 and the timeout.** The description says the timeout brings regular leads back; Oleksii Tupota's comment (10.11, team lead decision 09.11) says that with limit 0 the timeout does not apply and the pause lasts until a counted warm transfer. The backend on dev works the second way, and the FE follows it: with limit 0 it shows one line, Regular leads paused until a warm transfer, with no date and no 0 of 0 counter. The date is shown only when the backend sends `paused_until`, so if product decides otherwise only the backend changes. Product confirmation was requested in that comment.
- **Save stays two requests.** Warm transfer fields (now including `regular_limit_enabled` / `regular_limit`) go first through `PATCH /api/subscriptions/:id/warm-transfer`; the rest of the program follows. A rejected limit leaves nothing saved; the limit state is taken from the warm-transfer response, because the second response does not carry it.
- **The skip reason gets only a label.** It is not added to the warm transfer filter on /orders: the backend never writes `warm_transfer_quota` on an order, so the filter would always be empty.
- **The timeout control exists only when the setting row exists.** Without the `warm_transfer_quota_timeout_minutes` row the field is hidden and never blocks saving other settings.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Warm transfer off → no toggle, no field, no state lines; the stored number is not sent.
- Toggle on → the field appears with 0; -1, 1.5, empty or text cannot be saved (field error, no request). A 400 from the backend on the limit shows its message under the field.
- Toggle off → the number stays stored and comes back when the toggle is turned on again.
- State lines: N > 0 → X of N regular leads since the last warm transfer; paused → plus Regular leads paused until a warm transfer or <date, time> (program page date format); limit 0 → only Regular leads paused until a warm transfer; no state from the backend → no lines.
- Settings: the timeout saves whole minutes above 0; 0, negative, fractional or empty show Enter a whole number of minutes above 0 and send nothing.
- Program owners (non-admin) see none of this.

## Visual changes
- `/auto-match/:id` → Admin settings → warm transfer block: the toggle, the number field with its hint, the state lines aligned with the hint. No mockup; styled like the existing warm transfer fields.
- `/settings` → AutoMatch → Warm transfer: the timeout field, on a second row under Price (the row now holds Price, Caller ID and the timeout), 20px below Price's hint. Below 992px the fields stack as before.

## Risk & regressions
- Touches the program save (two requests) and the warm transfer phone handling; both were rechecked (phone server error, owner phone prefill, phone sent when warm transfer is off are unchanged).
- The settings row change is scoped to the warm transfer settings component; the global `.form-row` style is untouched.
- Older programs without `regular_limit*` fields read as toggle off, 0. No feature flag.

## How to verify
Log in on dev as an admin with `subscriptions_update` and `settings_managing`.
1. Open any AutoMatch program with warm transfer enabled (`/auto-match/<id>`), turn on Limit regular sales: the field shows 0 with the hint. Save → one `PATCH /api/subscriptions/<id>/warm-transfer` with `regular_limit_enabled: true, regular_limit: 0` (a number).
2. Enter -1, 1.5 or clear the field → error under the field, Save sends nothing.
3. After saving with 0 → Regular leads paused until a warm transfer, no date. With N > 0 → X of N regular leads since the last warm transfer.
4. Turn the toggle off and save → the number is kept; turn it on → the number is back.
5. `/settings` → AutoMatch → Warm transfer → Regular-sales limit timeout, minutes shows 4320; save 5000 → `PATCH /api/settings/<id>` with `{ value: 5000 }`; 0 / -5 / 1.5 / empty → error, no request.
Unit suite: 314 files, 3848 tests pass; production build passes.

## Context for whoever picks this up next
- Contract: `GET /api/subscriptions/id/:id` returns `regular_limit_state: { limit, count, paused, paused_until }` (ms or null) for admins only; `null` when the limit or warm transfer is off. `PATCH …/warm-transfer` validates `regular_limit` first (whole number ≥ 0, a number not a string) even when the limit is off — so the FE sends the number only while the field is enabled.
- The state shown after Save comes from the warm-transfer response; the main program PATCH response has no `regular_limit_state`, do not overwrite it with that.
- Texts live in `warm-transfer.copy.ts`; the hint text is verbatim from the ticket.
- `WARM_TRANSFER_SKIP_REASON_LABELS` feeds the /orders filter — `warm_transfer_quota` is labelled through `skipReasonLabel` and kept out of that map on purpose.
- In the program fields SCSS the `&__limit-state` block must stay after `&__line`, or its top margin is overridden again.

## Entry points
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts:61` — `WarmTransferProgramFieldsComponent` (`app-warm-transfer-program-fields`) · shown on `/auto-match-signup`, `/auto-match/:id`, `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:78` — `Subscription2AdminComponent` (`app-subscription2-admin`) · shown on `/auto-match-signup`, `/auto-match/:id`, `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/pages/admin/settings/settings.component.ts:135` — `SettingsComponent` (`app-settings`) · shown on `/settings`
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.ts:24` — `WarmTransferSettingsComponent` (`app-warm-transfer-settings`) · shown on `/settings`
- `src/app/pages/admin/settings/fpm-settings/fpm-settings.component.ts:42` — `FpmSettingsComponent` (`app-fpm-settings`) · shown on `/settings`
- `src/app/pages/admin/settings/settings.store.ts:11` — `SettingsStore`
- `src/app/core/services/subscriptions.service.ts:65` — `SubscriptionsService`
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts:35` — `toE164`
- `src/app/core/interfaces/warm-transfer.model.ts:23` — `WARM_TRANSFER_OUTCOME`
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts:9` — `WARM_TRANSFER_COPY`
- `src/app/core/interfaces/subscription.model.ts:7` — `IIncludeParams`

## Files changed
- **Modified (22):** `subscription.model.ts`, `warm-transfer.model.ts`, `subscriptions.service.ts`, `warm-transfer.copy.ts`, `warm-transfer.utils.spec.ts`, `warm-transfer.utils.ts`, `fpm-settings.component.html`, `fpm-settings.component.ts`, `warm-transfer-settings.component.html`, `warm-transfer-settings.component.scss`, `warm-transfer-settings.component.spec.ts`, `warm-transfer-settings.component.ts` _+10 more_

<details><summary>diffstat</summary>

```
 src/app/core/interfaces/subscription.model.ts      |   4 +-
 src/app/core/interfaces/warm-transfer.model.ts     |  18 +-
 src/app/core/services/subscriptions.service.ts     |   3 +-
 .../services/warm-transfer/warm-transfer.copy.ts   |  13 ++
 .../warm-transfer/warm-transfer.utils.spec.ts      |  59 +++++++
 .../services/warm-transfer/warm-transfer.utils.ts  |  64 ++++++-
 .../fpm-settings/fpm-settings.component.html       |   6 +-
 .../fpm-settings/fpm-settings.component.ts         |   2 +
 .../warm-transfer-settings.component.html          |  28 +++-
 .../warm-transfer-settings.component.scss          |   4 +
 .../warm-transfer-settings.component.spec.ts       |  69 +++++++-
 .../warm-transfer-settings.component.ts            |   3 +
 .../pages/admin/settings/settings.component.html   |   2 +
 src/app/pages/admin/settings/settings.component.ts |  12 +-
 src/app/pages/admin/settings/settings.store.ts     |   6 +
 .../subscription2-admin.component.html             |   2 +
 .../subscription2-admin.component.spec.ts          | 110 ++++++++++++
 .../subscription2-admin.component.ts               |  46 ++++-
 .../warm-transfer-program-fields.component.html    |  42 +++++
 .../warm-transfer-program-fields.component.scss    |  13 ++
 .../warm-transfer-program-fields.component.spec.ts | 186 ++++++++++++++++++++-
 .../warm-transfer-program-fields.component.ts      |  73 ++++++--
 22 files changed, 724 insertions(+), 41 deletions(-)
```
</details>
