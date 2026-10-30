# ISTL-7895 — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-30** · PR [#973](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/973) → `dev` · branch `feature/ISTL-7895-warm-transfer-v1-ai-calls` · commit `8614f5ae6`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Warm transfer v1 on the FE: when an AutoMatch program has warm transfer on, the backend charges the buyer a total price for the lead, has an AI agent call the seller and, if the seller agrees, connects the seller live to the buyer's receiving phone. This ticket adds every screen around that flow:

- **Admin settings** — a global `Price` (warm-transfer total) in `/settings` → FPM; `0` turns warm transfer off for all programs.
- **Provider** — a `Warm transfer friendly` toggle on `/provider/:id` (`warm_transfer_enabled`); only leads from such providers are eligible.
- **Program (admin)** — warm transfer on/off, receiving phone (US, prefilled once from the owner's profile), `Top-up only`, the terms with a worked price example, and the call-recording notice.
- **Program card (buyer)** — a read-only warm-transfer block with price, terms and the buyer's own calling hours; the buyer cannot change warm-transfer settings.
- **Order** — a `Warm transfer` tab in Lead details: outcome badge, price split (lead price + fee, fee held / kept / returned to Top-Up) and «What the call returned» (call summary + analysis). Admins additionally get the call attempts table, the buyer's calling hours at the time of the call, fee sources and a `Resolve` action for orders in `needs_review`.
- **Admin orders list** — a single-select `Warm transfer` filter (in progress, each outcome, skipped, each of the 12 skip reasons) with chips and deep links; the admin dashboard Income «Today» / «Yesterday» cards show `Warm-transfer fees: $N`.

Orders and programs without warm transfer look and behave as before. The FE reads only the real BE contract (istl-monorepo #114 and ispeedtolead-be #958, merged to `dev` and deployed on 2026-10-30); there are no runtime mocks.

## Why it was built this way
- **Two requests on program save** — the main program `PATCH` first, then `PATCH /subscriptions/:id/warm-transfer` only when the warm-transfer fields changed. The BE ignores `warm_transfer` in the normal update; sending warm transfer first would leave the other edits unsaved if Callr fails (502).
- **Only `warm_transfer` is taken from the warm-transfer response** and merged into the main response: that endpoint returns the program unpopulated (`user` is an id), so replacing the whole document would drop the owner's phone and id from the form.
- **BE errors are shown at their field** (`field: phone` under the phone input, `field: enabled` under the toggle; the price error under `Price`), with the existing modal kept — the BE returns `{ type, field, message }` for exactly this.
- **Price `0` means "off for all programs", an empty price is a form error** — matches the BE (`0` accepted, empty/null → 400). The buyer block stays visible at `0` and says warm transfers are off, instead of "not set yet".
- **One `outcome` field drives everything** (badge, fee state, in-progress) — the contract has no separate status. `needs_review` shows to the buyer as «Calling now» with the fee «(held)», same as an unfinished call.
- **No live polling of the outcome** — it refreshes when the order is reopened or the order socket refetches it; the BE emits no warm-transfer socket event, and polling would add requests on every open order.
- **Fee sources (`paid_from`) are shown by role, not by presence** — the BE returns `paid_from` to everyone with a `{0,0}` default.
- **Transcripts in the admin attempts table come inline from the attempt** — the per-attempt transcript endpoint returns 403 for another user's order.
- **Calling hours** — the buyer sees their own AutoConnect hours (`GET /api/v2/user/auto-connect-preferences`, requested only when the buyer has a warm-transfer program); the admin program dialog shows the general sentence (no admin read of another user's hours exists); the order details show `buyer_hours` captured at the call, `0–24` + UTC as «Any time».
- **`seller_contact` labels** follow the agent's enum (`live_seller` → Yes, `other_person` → Someone else answered, `voicemail` → Voicemail, `unknown` → Unknown); any other string is shown as is so a changed enum is visible.
- **Two analysis rows are admin-only** (other buyers called in the last 30 days, what the seller said about them); the buyer sees 8 rows.
- **Analysis keys the BE does not send yet render «Unknown»** — the row is never hidden, so nothing changes on the FE when the key starts arriving.
- **"Needs review" is a filter value, not a separate tab** — one place for all warm-transfer states.
- **`Resolve` refetches the order** after success instead of patching it locally — on `seller_opt_out` the BE also blacklists the phone, sells out the lead and refunds the lead price, so local state would be wrong.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- **Buyer, program with warm transfer on** — the card shows the warm-transfer block (price per eligible lead, payment source per `Top-up only`, budgets count the full total, recording notice, own calling hours («Change them in Profile → AutoConnect.»)). No hours request is made without a warm-transfer program.
- **Buyer, order with warm transfer** — `Warm transfer` tab with outcome («Calling now», «Connected», «Client didn't answer», «Seller not reached», «Seller declined», «Seller opted out», «Seller asked to call back», «Technical failure»), lead price + fee with its state, and 8 analysis rows. A **skipped** warm transfer looks like a normal AutoMatch order to the buyer.
- **Admin, order** — the same tab plus fee sources, the skip reason for skipped orders, attempts (0–3, oldest first; a running attempt shows «In progress»; events as «HH:MM event», empty → «—»), buyer hours at the call, 10 analysis rows, and `Resolve` for `needs_review` (7 final outcomes; `Seller opted out` asks for confirmation). Details endpoint 404 → «No warm transfer on this order»; other errors → «Call details unavailable».
- **Admin, program form** — on without a valid US phone is blocked; turning off keeps the phone and puts it back when turned on; BE refusals (invalid / duplicate phone, no Callr number, number releasing, Callr failure) appear at the field. Deleting a program whose number is being released shows the BE message and reloads the list. Coupon Club programs have no warm-transfer controls.
- **Admin, settings** — `Price` accepts whole numbers ≥ 0, empty blocks Save; a BE 400 shows under the field.
- **Orders without warm transfer, non-admin filters, the AutoConnect banner** — as before.

## Visual changes
New: warm-transfer block on the AutoMatch program card and its terms popover; warm-transfer fields in the admin program dialog; `Price` in `/settings` → FPM; `Warm transfer friendly` toggle on the provider page; `Warm transfer` tab in Lead details (badge, price split, analysis, admin details table, Resolve dialog); `Warm transfer` section in admin All filters + its chips; `Warm-transfer fees` line in the dashboard Income cards. No Figma mockup; the screens follow the existing AutoMatch and Lead details components and the flow diagram in the ticket.

## Risk & regressions
- **Shared screens touched**: program card and admin program dialog (`/auto-match`, `/auto-match/:id`), order Lead details, admin All filters on orders, `/settings` save, provider page, admin dashboard Income cards. Each change is additive and gated on warm-transfer data or the admin role.
- **`/settings` Save** now requires a `Price` value; dev has `warm_transfer_total_price` seeded (`250`, public). An environment without the seed would block Save until it runs (`scripts/seedWarmTransferSettings.js`).
- **Program save** may issue a second request; a failure there leaves the main edits saved and shows the error at the warm-transfer field.
- **The transcript dialog** now accepts an inline transcript as well as an attempt id; the AutoConnect banner still uses the attempt id.
- No feature flag — the feature is driven by the price setting, the provider toggle and the per-program switch.

## How to verify
On `dev`. Real warm-transfer orders appear only after a lead is sold into a program with warm transfer on, from a provider with `Warm transfer friendly` on and a lead price below the total — the BE then places the call. Today dev has none, so order screens need such a sale first.

1. **Admin** (`ilya-admin@ispeedtolead.com`) → `/settings` → FPM → `Price`: save a value, reload, it persists; empty → error, Save blocked; `0` saves and the buyer block says warm transfers are off.
2. **Admin** → `/provider/:id` → toggle `Warm transfer friendly`, save, reload — state persists.
3. **Admin** → `/auto-match` → a buyer's program → Admin settings dialog: turn warm transfer on with a US phone and `Top-up only`, save, reload — values persist; an invalid phone shows the error under the field; turn off — the phone stays.
4. **Wholesaler buyer** (`ilya-wholesaler@ispeedtolead.com`) → `/auto-match`: the program card shows the read-only warm-transfer block with own calling hours and the recording notice; the buyer's form has no warm-transfer controls.
5. After a warm-transfer sale: **buyer** `/my-leads` → order → `Warm transfer` tab (outcome, price split, 8 analysis rows); **admin** the same order → attempts, buyer hours at the call, 10 rows; for a `needs_review` order → `Resolve`.
6. **Admin** `/my-leads` → All filters → `Warm transfer` → pick a value → chip, `?warm_transfer=<value>` in the URL, list and footer count agree; the wholesaler has no such section. The e2e filter test's «Needs review» step needs a `needs_review` order on dev.
7. Admin dashboard → Income «Today» / «Yesterday» show `Warm-transfer fees: $N`.

Unit suite: 2706/2706 green.

## Context for whoever picks this up next
- **Contract owners**: settings / program / order / provider / filters live in `ispeedtolead-be` (`modules/warm_transfer/*`, `models/Order.js`); call attempts, events, `buyer_hours`, resolve and the analysis live in `istl-monorepo` `apps/auto-connect-service/src/modules/auto-connect/warm-transfer/*`.
- **Skip reasons** must match the BE `SKIP_REASONS` (12 today, `warm_transfer.enums.js`); a new reason needs a label in `warm-transfer.copy.ts`, the filter and chips pick it up from there.
- **Analysis is raw Retell output** — keys come from the agent's post-call analysis config, not BE code; every missing key must keep rendering «Unknown».
- **The warm-transfer PATCH response is lean** (unpopulated); never assign it to the program signal wholesale.
- **`paid_from` is sent to every role**; keep the admin gate on the FE.
- **`outcome: null` and `needs_review` both mean "in progress"** for the buyer; the fee is final only for `connected` / `buyer_missed` (kept) or any other final outcome (returned).
- **The AutoConnect banner** endpoint excludes warm-transfer sequences on the BE; the banner must not show the warm-transfer call.
- Without warm-transfer orders on an environment, every order-level screen is empty — seed a real sale, do not reintroduce mocks.

## Entry points
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts:47` — `WarmTransferProgramFieldsComponent` (`app-warm-transfer-program-fields`)
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-admin-details.component.ts:46` — `WarmTransferAdminDetailsComponent` (`app-warm-transfer-admin-details`)
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-resolve-dialog/warm-transfer-resolve-dialog.component.ts:47` — `WarmTransferResolveDialogComponent` (`app-warm-transfer-resolve-dialog`)
- `src/app/shared/components/warm-transfer-terms-popover/warm-transfer-terms-popover.component.ts:33` — `WarmTransferTermsPopoverComponent` (`app-warm-transfer-terms-popover`)
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.ts:34` — `WarmTransferResultComponent` (`app-warm-transfer-result`)
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:54` — `Subscription2AdminComponent` (`app-subscription2-admin`) · shown on `/auto-match-signup`, `/auto-match/:id`, `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/pages/auto-match-list/components/automatch-program-card/warm-transfer-read-only-block/warm-transfer-read-only-block.component.ts:18` — `WarmTransferReadOnlyBlockComponent` (`app-warm-transfer-read-only-block`)
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts:93` — `OrderEditComponent` (`app-order-edit`) · shown on `/`
- `src/app/pages/auto-match-list/auto-match-list.component.ts:54` — `AutoMatchListComponent` (`app-auto-match-list`) · shown on `/auto-match`, `/subscriptions`
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.ts:17` — `WarmTransferSettingsComponent` (`app-warm-transfer-settings`)
- `src/app/pages/admin/settings/settings.component.ts:129` — `SettingsComponent` (`app-settings`) · shown on `/settings`
- `src/app/pages/admin/providers/provider/provider-warm-transfer/provider-warm-transfer.component.ts:13` — `ProviderWarmTransferComponent` (`app-provider-warm-transfer`)
- `src/app/pages/my-leads/order-data/order-edit/autoconnect-banner/autoconnect-transcript-dialog/autoconnect-transcript-dialog.component.ts:28` — `AutoconnectTranscriptDialogComponent` (`app-autoconnect-transcript-dialog`)
- `src/app/pages/admin/providers/provider/provider.component.ts:180` — `ProviderComponent` (`app-provider`) · shown on `/provider`, `/provider/:id`
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts:51` — `AutomatchProgramCardComponent` (`app-automatch-program-card`) · shown on `/auto-match`, `/subscriptions`
- _+24 more changed source files — see Files changed_

## Files changed
- **Added (39):** `warm-transfer.model.ts`, `warm-transfer.copy.ts`, `warm-transfer.service.spec.ts`, `warm-transfer.service.ts`, `warm-transfer.utils.spec.ts`, `warm-transfer.utils.ts`, `warm-transfer.validators.spec.ts`, `warm-transfer.validators.ts`, `provider-warm-transfer.component.html`, `provider-warm-transfer.component.scss`, `provider-warm-transfer.component.ts`, `warm-transfer-settings.component.html` _+27 more_
- **Modified (40):** `provider.model.ts`, `subscription.model.ts`, `orders.service.ts`, `settings.service.ts`, `subscriptions.service.ts`, `filters-more.component.html`, `filters-more.component.scss`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `search-filters-schema.constant.ts`, `search-filters.constant.ts`, `search-filters.models.ts` _+28 more_

<details><summary>diffstat</summary>

```
 .../automatch-program-card.component.scss          |   7 +
 .../automatch-program-card.component.spec.ts       | 224 +++++++-
 .../automatch-program-card.component.ts            |   9 +
 .../warm-transfer-read-only-block.component.html   |  26 +
 .../warm-transfer-read-only-block.component.scss   |  50 ++
 .../warm-transfer-read-only-block.component.ts     |  35 ++
 .../auto-match-subscription.store.spec.ts          |  26 +
 .../pages/my-leads/my-leads-filters.utils.spec.ts  |  30 ++
 src/app/pages/my-leads/my-leads-filters.utils.ts   |   1 +
 src/app/pages/my-leads/my-leads.component.ts       |   1 +
 ...autoconnect-transcript-dialog.component.spec.ts | 104 ++++
 .../autoconnect-transcript-dialog.component.ts     |  13 +-
 .../order-edit/order-edit.component.html           |  11 +
 .../order-edit/order-edit.component.spec.ts        | 358 ++++++++++++
 .../order-data/order-edit/order-edit.component.ts  |  28 +
 .../order-data/order-edit/order-edit.module.ts     |   2 +
 .../warm-transfer-admin-details.component.html     | 126 +++++
 .../warm-transfer-admin-details.component.scss     | 117 ++++
 .../warm-transfer-admin-details.component.spec.ts  |  85 +++
 .../warm-transfer-admin-details.component.ts       | 150 ++++++
 .../warm-transfer-resolve-dialog.component.html    |  64 +++
 .../warm-transfer-resolve-dialog.component.scss    |  71 +++
 .../warm-transfer-resolve-dialog.component.spec.ts |  87 +++
 .../warm-transfer-resolve-dialog.component.ts      | 105 ++++
 .../warm-transfer-result.component.html            |  87 +++
 .../warm-transfer-result.component.scss            | 179 ++++++
 .../warm-transfer-result.component.spec.ts         | 284 ++++++++++
 .../warm-transfer-result.component.ts              |  89 +++
 .../subscription2-admin.component.html             |   7 +
 .../subscription2-admin.component.ts               |  64 ++-
 .../subscription2-admin.module.ts                  |   2 +
 .../warm-transfer-program-fields.component.html    |  69 +++
 .../warm-transfer-program-fields.component.scss    |  56 ++
 .../warm-transfer-program-fields.component.spec.ts | 304 +++++++++++
 .../warm-transfer-program-fields.component.ts      | 165 ++++++
 .../warm-transfer-terms-popover.component.html     |  81 +++
 .../warm-transfer-terms-popover.component.scss     | 186 +++++++
 .../warm-transfer-terms-popover.component.ts       | 102 ++++
 src/app/shared/pipes/format-transcript.pipe.ts     |  13 +-
 79 files changed, 5406 insertions(+), 126 deletions(-)
```
</details>
