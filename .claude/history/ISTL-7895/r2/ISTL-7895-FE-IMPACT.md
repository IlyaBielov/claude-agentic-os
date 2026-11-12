# ISTL-7895 — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-01** · PR [#977](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/977) → `dev` · branch `feature/ISTL-7895-warm-transfer-v1-ai-calls` · commit `18ee1c083`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Warm transfer v1 on the FE: when an AutoMatch program has warm transfer on, the backend charges the buyer a total price for the lead, has an AI agent call the seller and, if the seller agrees, connects the seller live to the buyer's receiving phone. This ticket adds every screen around that flow:

- **Admin settings** — a global `Price` (warm-transfer total) in `/settings` → FPM; `0` turns warm transfer off for all programs.
- **Provider** — a `Warm transfer friendly` toggle on `/provider/:id` (`warm_transfer_enabled`); only leads from such providers are eligible.
- **Program (admin)** — warm transfer on/off, receiving phone (US, prefilled once from the owner's profile), `Top-up only`, the terms with a worked price example, and the call-recording notice.
- **Program card (buyer)** — a read-only warm-transfer block with price, terms and the buyer's own AutoConnect calling hours; the buyer cannot change warm-transfer settings in the block.
- **Order** — a `Warm transfer` tab in Lead details: outcome badge, price split (lead price + fee, fee held / kept / returned to Top-Up) and «What the call returned» (call summary + analysis). Admins additionally get the call attempts table, the buyer's calling hours at the time of the call, fee sources and a `Resolve` action for orders in `needs_review`.
- **Admin orders list** — a single-select `Warm transfer` filter (in progress, each outcome, skipped, each of the 12 skip reasons) with chips and deep links; the admin dashboard Income «Today» / «Yesterday» cards show `Warm-transfer fees: $N`.

Orders and programs without warm transfer look and behave as before. The FE reads only the real BE contract (istl-monorepo #114 and ispeedtolead-be #958, on `dev` since 2026-10-30); there are no runtime mocks.

**Update 2026-11-01 (QA return on ISTL-7896, AC 9 / 20 / 22 / 23):**
- **Calling hours (AC 22 / 23)** — there is no global calling window. Agreed with Sergey Maystrenko on 2026-11-01: the calling hours are the buyer's own AutoConnect hours, which is what the BE already uses. The buyer card now shows them as a visible line right under «Warm transfers: on» (and the same text in the ⓘ terms). The admin program dialog and the admin's list cards show no hours line until the BE gives an admin the owner's hours (BE-1); the hardcoded «8:00 AM – 9:00 PM … (AutoConnect default)» sentence is gone.
- **Phone while warm transfer is off (AC 20)** — the form now always sends the phone, so a number changed while the switch is off is saved and the stored number matches the form. A half-typed number while off shows an error under the phone row and blocks Save.
- **Honest save (AC 20)** — warm transfer is now saved before the rest of the program. If warm transfer is refused, nothing is saved and «AutoMatch updated» is not shown.
- **Phone prefill (AC 9)** — no FE change: the owner's phone arrives as `locked` for admins with `users_list`, and the FE treats `locked` as no phone (empty field, Save blocked at the field). Prefill for those admins needs BE-2.
- Small fixes: the Callr line is hidden when the program has no Callr number and none is being released; the hint under `Price` in `/settings` no longer clips.

## Why it was built this way
- **Warm transfer is saved first, the program second** — QA saw the program fields saved and the warm-transfer save refused (duplicate phone), i.e. a partial save. Saving `PATCH /subscriptions/:id/warm-transfer` first means a warm-transfer refusal (400 / 409 / 502 or a network failure) saves nothing. The remaining case (warm transfer saved, program refused, e.g. `target_area_required`) is named in the error modal: «Warm transfer settings were saved, but the other program fields were not: <message>». Full atomicity needs BE-3. The earlier order (program first) was rejected because it left «Phone Number Verified» and other fields saved after a warm-transfer refusal.
- **Only `warm_transfer` is taken from the warm-transfer response** and merged into the program response: that endpoint returns the program unpopulated (`user` is an id), so replacing the whole document would drop the owner's phone and id from the form.
- **The phone is always in the warm-transfer payload** (E.164, or `null` when empty or not a valid US number) — the BE keeps the sent phone while `enabled: false` and clears it on `null`. Before, the phone was left out while off, so the form showed the new number and the database kept the old one.
- **The phone field stays disabled while off** (the agreed layout), so its error cannot use the field's own `mat-error` — a disabled Material field shows none. The off-state error (invalid number, or a BE `field: phone` refusal) is a separate alert line under the phone row. Making the field editable while off was rejected (changes the agreed layout), and silently restoring the stored number was rejected (a silent revert is exactly what AC 20 forbids).
- **No global calling window** — agreed with Sergey Maystrenko on 2026-11-01: the BE calls within the buyer's AutoConnect hours, so a separate admin setting would show hours the BE does not use. A version with two global hour settings in `/settings` was built and removed in this round; `/settings` keeps only `Price`.
- **The hint «Change them in My Profile → AutoConnect.» stays, but only with the GrowthBook `auto-connect` flag on** — the hours line says «your AutoConnect hours», and without the hint the buyer does not know where they are set. Without the flag `/profile/autoconnect` redirects to `/profile/account`, so the hint would point nowhere; the line then has no hint and an empty state reads «Calling hours: not set yet.».
- **No saved hours → «Calling hours: not set yet …», not an invented 8–21** — showing a range the FE cannot prove would mislead the buyer; see BE-5 for what the BE does in that case.
- **The hours line is hidden while the hours request is loading**; a failed request reads as no saved hours («not set yet»). Showing «not set yet» during loading would flash a wrong state.
- **The admin sees no hours line until BE-1** — no admin route returns another user's AutoConnect hours, and the admin list shows many buyers' cards. The FE keeps one place (`ownerCallingHours` in the program dialog) that the BE route will feed; no request to a guessed URL is wired.
- **Hours request only for a buyer who has a warm-transfer program** — one `GET /api/v2/user/auto-connect-preferences` per `/auto-match` page, never for an admin.
- **BE errors are shown at their field** (`field: phone` under the phone, `field: enabled` under the toggle; the price error under `Price`), with the existing modal kept — the BE returns `{ type, field, message }` for exactly this.
- **Price `0` means "off for all programs", an empty price is a form error** — matches the BE (`0` accepted, empty/null → 400). The buyer block stays visible at `0` and says warm transfers are off.
- **One `outcome` field drives everything** (badge, fee state, in-progress) — the contract has no separate status. `needs_review` shows to the buyer as «Calling now» with the fee «(held)», same as an unfinished call.
- **No live polling of the outcome** — it refreshes when the order is reopened or the order socket refetches it; the BE emits no warm-transfer socket event.
- **Fee sources (`paid_from`) are shown by role, not by presence** — the BE returns `paid_from` to everyone with a `{0,0}` default.
- **Transcripts in the admin attempts table come inline from the attempt** — the per-attempt transcript endpoint returns 403 for another user's order.
- **The order details show `buyer_hours` captured at the call**, `0–24` + UTC as «Any time».
- **`seller_contact` labels** follow the agent's enum (`live_seller` → Yes, `other_person` → Someone else answered, `voicemail` → Voicemail, `unknown` → Unknown); any other string is shown as is so a changed enum is visible.
- **Two analysis rows are admin-only** (other buyers called in the last 30 days, what the seller said about them); the buyer sees 8 rows. Keys the BE does not send yet render «Unknown» — the row is never hidden.
- **"Needs review" is a filter value, not a separate tab** — one place for all warm-transfer states.
- **`Resolve` refetches the order** after success instead of patching it locally — on `seller_opt_out` the BE also blacklists the phone, sells out the lead and refunds the lead price, so local state would be wrong.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — `GET /api/v2/user/admin/auto-connect-preferences/:userId` (new, `user-service`) — **the dev merge of this FE waits for this item.** An admin needs the program owner's AutoConnect hours for the program dialog (AC 23); today only `GET /api/v2/user/auto-connect-preferences` exists and it reads the logged-in user only (`apps/user-service/src/modules/user-auto-connect-preference/user-auto-connect-preference.controller.ts:22-37`, `@UserId()`). Proposed: `@Roles(UserRole.ADMIN)` + `@Permission('subscriptions_update')` (as in `apps/partner-service/src/modules/referral/referral-admin.controller.ts:74-75`), body via the existing `service.getByUserId(userId)`, response `200 { timezone, work_hours_start, work_hours_end, work_days }` or `200 null` when not configured, invalid `userId` → 400; the gateway path is BE's call, the FE will follow.
- [ ] BE-2 — `GET /api/subscriptions/id/:id` and `GET /api/subscriptions/all`, `user.phone` — for an admin with `users_list` the owner's phone arrives as `locked` (`middlewear/lockUserInResponse.js:38-40`, `utils/lockSensitiveData.js:81`), so the receiving phone cannot prefill from the owner's profile (AC 9); an admin with `subscriptions_update` should get the real `user.phone` on these routes (the FE normalises it to E.164 itself).
- [ ] BE-3 — `PATCH /api/subscriptions/:id` (`modules/autobuy/autobuy.routes.js`, `autobuy.controller.js`) — accept `warm_transfer` in the main program update so one save is all-or-nothing (AC 20); until then a program refusal after a saved warm transfer is still a partial save, which the FE names in the error modal.
- [ ] BE-4 — `PATCH /api/subscriptions/:id/warm-transfer` (`modules/warm_transfer/warm_transfer.program.js`) — please confirm as a contract: with `enabled: false` the sent `phone` (E.164) is stored and `phone: null` clears it; the FE now always sends `phone`.
- [ ] BE-5 — warm-transfer eligibility (`auto-connect-service` `POST internal/warm-transfer/eligibility`, `warm-transfer-window.util.ts` `buyerHours`) — please confirm the rule for a buyer without AutoConnect preferences: the code on `dev` falls back to 8:00–21:00 every day in the buyer's profile time zone, or any time when there is no time zone, while the FE card says «Calling hours: not set yet»; if this fallback is intended, tell us and the FE will show it instead of «not set yet».

## Behaviour for the user
- **Buyer, program with warm transfer on** — the card shows the warm-transfer block: status, a visible hours line right under «Warm transfers: on», receiving phone, price per eligible lead, payment source per `Top-up only`, recording notice in the ⓘ terms; budgets count the full total.
  - With saved AutoConnect hours: «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours); the seller's state rules also apply. Change them in My Profile → AutoConnect.» (the last sentence only with the `auto-connect` flag on).
  - Without saved hours, or when the hours request fails: «Calling hours: not set yet — set your AutoConnect hours in My Profile → AutoConnect.» (flag on) / «Calling hours: not set yet.» (flag off).
  - While the hours request is loading the line is not shown. The block has no control other than the ⓘ button.
  - One `GET /api/v2/user/auto-connect-preferences` per page, only when the buyer has a program with warm transfer on.
- **Admin, `/auto-match` list and program dialog** — the warm-transfer block and terms show no hours line or hours fact; no hours request is made.
- **Admin, program form**
  - On without a valid US phone is blocked; turning off keeps the phone and puts it back when turned on.
  - The phone is sent on every warm-transfer save, also while off: a new number saved while off is the number after reload; clearing the field while off saves no phone.
  - A half-typed number while off shows «Enter a valid US phone number or clear the field» under the phone row and Save is blocked; a BE phone refusal while off appears on the same line.
  - Save order: warm transfer first. Warm-transfer refusal (invalid / duplicate phone, no Callr number, number releasing, Callr failure) → the error at its field and in the modal, nothing else saved, no «AutoMatch updated», the form keeps the entered values. Network failure → modal «Could not save warm transfer settings», nothing saved. Warm transfer saved but the program refused → modal «Warm transfer settings were saved, but the other program fields were not: <message>». Without warm-transfer changes → one request, as before.
  - Prefill: the owner's profile phone is used only when it is a valid US number; `locked` (admins with `users_list` on another user's program) leaves the field empty.
  - The Callr line is hidden when there is no Callr number and none is being released.
  - Deleting a program whose number is being released shows the BE message and reloads the list. Coupon Club programs have no warm-transfer controls.
- **Buyer and admin, order with warm transfer** — `Warm transfer` tab with outcome («Calling now», «Connected», «Client didn't answer», «Seller not reached», «Seller declined», «Seller opted out», «Seller asked to call back», «Technical failure»), lead price + fee with its state, 8 analysis rows for the buyer; a **skipped** warm transfer looks like a normal AutoMatch order to the buyer. Admin additionally: fee sources, skip reason, attempts (0–3, oldest first, a running attempt shows «In progress»), buyer hours at the call, 10 analysis rows, `Resolve` for `needs_review` (7 final outcomes; `Seller opted out` asks for confirmation). Details 404 → «No warm transfer on this order»; other errors → «Call details unavailable».
- **Admin, settings** — `Price` accepts whole numbers ≥ 0, empty blocks Save; a BE 400 shows under the field. No calling-hours settings.
- **Orders without warm transfer, non-admin filters, the AutoConnect banner, My Profile → AutoConnect** — as before.

## Visual changes
New (round 1): warm-transfer block on the AutoMatch program card and its terms popover; warm-transfer fields in the admin program dialog; `Price` in `/settings` → FPM; `Warm transfer friendly` toggle on the provider page; `Warm transfer` tab in Lead details (badge, price split, analysis, admin details table, Resolve dialog); `Warm transfer` section in admin All filters + its chips; `Warm-transfer fees` line in the dashboard Income cards.

Round 2 (2026-11-01): the buyer block has a visible calling-hours line under «Warm transfers: on», styled like the «Receiving phone» line (13px, same spacing) at 1280 and 390; the admin dialog and admin cards show no hours line; the admin form has an off-state phone error line under the phone row; the Callr line is hidden when empty; the `Price` hint in `/settings` no longer clips.

No Figma mockup; the screens follow the existing AutoMatch and Lead details components and the flow diagram in the ticket.

## Risk & regressions
- **Shared screens touched**: program card and admin program dialog (`/auto-match`, `/auto-match/:id`), order Lead details, admin All filters on orders, `/settings` save, provider page, admin dashboard Income cards. Each change is additive and gated on warm-transfer data or the admin role.
- **Program save order changed** — warm transfer is now saved before the program. Saves that do not touch warm transfer still send one request, as before. The «warm transfer saved, program refused» case is still a partial save until BE-3.
- **Feature flag**: the GrowthBook `auto-connect` flag now decides whether the buyer's hours line carries the «My Profile → AutoConnect» hint; before GrowthBook loads, the hint can appear a moment after the line. Warm transfer itself has no flag — it is driven by the price setting, the provider toggle and the per-program switch.
- **`/auto-match`** requests `GET /api/v2/user/auto-connect-preferences` only for a buyer with a warm-transfer program; `AutoConnectPreferencesService` is shared with the AutoConnect banner and My Profile → AutoConnect, which are unchanged.
- **`/settings` Save** requires a `Price` value; dev has `warm_transfer_total_price` seeded (`250`, public). An environment without the seed would block Save until it runs (`scripts/seedWarmTransferSettings.js`).
- **Order details**: the order shown in Lead details now follows a refetch of the same order (after `Resolve`) through a `linkedSignal` instead of an effect; same behaviour, other orders untouched.
- **The transcript dialog** accepts an inline transcript as well as an attempt id; the AutoConnect banner still uses the attempt id.

## How to verify
On `dev`. Real warm-transfer orders appear only after a lead is sold into a program with warm transfer on, from a provider with `Warm transfer friendly` on and a lead price below the total — the BE then places the call.

1. **Admin** (`ilya-admin@ispeedtolead.com`) → `/settings` → FPM → `Price`: save a value, reload, it persists; empty → error, Save blocked; `0` saves and the buyer block says warm transfers are off. There are no calling-hours fields.
2. **Admin** → `/provider/:id` → toggle `Warm transfer friendly`, save, reload — state persists.
3. **Admin** → `/auto-match` → a buyer's program → Admin settings dialog:
   - turn warm transfer on with a US phone and `Top-up only`, save, reload — values persist; an invalid phone shows the error under the field;
   - turn on, type a new number, turn off, save, reload — the new number is in the field (request body `{ enabled: false, phone: '+1…' }`);
   - while off, a half-typed number → «Enter a valid US phone number or clear the field» under the phone row, Save blocked;
   - a warm-transfer refusal (e.g. a phone already used by another program of the same buyer) → error modal, no «AutoMatch updated», no `PATCH /subscriptions/:id` in the network tab, reload shows the other fields unchanged;
   - the dialog shows price, example and terms, and no «Calling hours» line or hours fact.
4. **AC 9 prefill** — on another user's program as an admin with `users_list` the phone field stays empty after turning warm transfer on (owner phone arrives as `locked`) until BE-2. On a program whose owner has a valid US profile phone and the admin can see it, the field prefills with it.
5. **Wholesaler buyer** (`ilya-wholesaler@ispeedtolead.com`) with a warm-transfer program → `/auto-match`: the hours line is visible under «Warm transfers: on» with the buyer's AutoConnect hours (same text in ⓘ), one `auto-connect-preferences` request; with no saved AutoConnect hours → «Calling hours: not set yet …». With the `auto-connect` flag on the line ends with «Change them in My Profile → AutoConnect.»; with it off there is no hint. The block has no control other than ⓘ. A buyer with warm transfer off on all programs → no block, no hours request.
6. **Admin** → `/auto-match` list: warm-transfer cards show no hours line; no `auto-connect-preferences` request.
7. After a warm-transfer sale: **buyer** `/my-leads` → order → `Warm transfer` tab (outcome, price split, 8 analysis rows); **admin** the same order → attempts, buyer hours at the call, 10 rows; for a `needs_review` order → `Resolve`. As before.
8. **Admin** `/my-leads` → All filters → `Warm transfer` → pick a value → chip, `?warm_transfer=<value>` in the URL, list and footer count agree; the wholesaler has no such section. As before.
9. Admin dashboard → Income «Today» / «Yesterday» show `Warm-transfer fees: $N`. As before.

Unit suite, typecheck, lint and production build: green on commit `18ee1c083`.

## Context for whoever picks this up next
- **AC 23 «buyers have no control»** now reads as: no control inside the warm-transfer block; the calling hours are the buyer's own AutoConnect hours, edited in My Profile → AutoConnect (agreed with Sergey Maystrenko on 2026-11-01). The same applies to D5 «Buyers can't narrow it in v1».
- **Calling hours have one shape**: `TCallingHoursView` (`hidden`, or `shown` with audience `self` / `owner` and hours or `null`). `CALLING_HOURS_HIDDEN` is the default of every input. When BE-1 lands, replace `ownerCallingHours` in `subscription2-admin.component.ts` with a request to the new route and an `owner` view; the copy for `owner` («the buyer's AutoConnect hours», «the buyer has no AutoConnect hours») is already in `warm-transfer.copy.ts`.
- **The hint depends on `GrowthBookService.autoConnect()`** — keep it in step with `auto-connect-access.guard.ts`; a hint to a page the guard redirects away from is a dead link.
- **The admin list shows many buyers' cards** — never fetch owner hours per card; the admin list stays `hidden` even after BE-1.
- **Warm-transfer save order is load-bearing**: warm transfer first, then the program; never put the program first again (QA return AC 20). The warm-transfer PATCH response is lean (unpopulated) — merge only `warm_transfer`, never assign it to the program signal wholesale.
- **The payload always carries `phone`** (`E.164` or `null`); dropping it while off brings back the AC 20 «form shows new number, database keeps old» bug.
- **`user.phone === 'locked'`** is a BE mask, not a phone; `toE164('locked')` is `null` by design and a guard spec pins it.
- **Contract owners**: settings / program / order / provider / filters live in `ispeedtolead-be` (`modules/warm_transfer/*`, `models/Order.js`); call attempts, events, `buyer_hours`, resolve, the analysis and the calling-window check (`warm-transfer-window.util.ts`) live in `istl-monorepo` `apps/auto-connect-service/src/modules/auto-connect/warm-transfer/*`; AutoConnect preferences live in `apps/user-service`.
- **Skip reasons** must match the BE `SKIP_REASONS` (`warm_transfer.enums.js`); a new reason needs a label in `warm-transfer.copy.ts`, the filter and chips pick it up from there.
- **Analysis is raw Retell output** — keys come from the agent's post-call analysis config; every missing key must keep rendering «Unknown».
- **`paid_from` is sent to every role**; keep the admin gate on the FE.
- **`outcome: null` and `needs_review` both mean "in progress"** for the buyer; the fee is final only for `connected` / `buyer_missed` (kept) or any other final outcome (returned).
- **The AutoConnect banner** endpoint excludes warm-transfer sequences on the BE; the banner must not show the warm-transfer call.
- Without warm-transfer orders on an environment, every order-level screen is empty — seed a real sale, do not reintroduce mocks.

## Entry points
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts:55` — `WarmTransferProgramFieldsComponent` (`app-warm-transfer-program-fields`)
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-admin-details.component.ts:46` — `WarmTransferAdminDetailsComponent` (`app-warm-transfer-admin-details`)
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:56` — `Subscription2AdminComponent` (`app-subscription2-admin`) · shown on `/auto-match-signup`, `/auto-match/:id`, `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-resolve-dialog/warm-transfer-resolve-dialog.component.ts:47` — `WarmTransferResolveDialogComponent` (`app-warm-transfer-resolve-dialog`)
- `src/app/shared/components/warm-transfer-terms-popover/warm-transfer-terms-popover.component.ts:35` — `WarmTransferTermsPopoverComponent` (`app-warm-transfer-terms-popover`)
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.ts:34` — `WarmTransferResultComponent` (`app-warm-transfer-result`)
- `src/app/pages/auto-match-list/components/automatch-program-card/warm-transfer-read-only-block/warm-transfer-read-only-block.component.ts:23` — `WarmTransferReadOnlyBlockComponent` (`app-warm-transfer-read-only-block`)
- `src/app/pages/auto-match-list/auto-match-list.component.ts:55` — `AutoMatchListComponent` (`app-auto-match-list`) · shown on `/auto-match`, `/subscriptions`
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts:92` — `OrderEditComponent` (`app-order-edit`) · shown on `/`
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.ts:17` — `WarmTransferSettingsComponent` (`app-warm-transfer-settings`)
- `src/app/pages/admin/settings/settings.component.ts:129` — `SettingsComponent` (`app-settings`) · shown on `/settings`
- `src/app/pages/admin/providers/provider/provider-warm-transfer/provider-warm-transfer.component.ts:13` — `ProviderWarmTransferComponent` (`app-provider-warm-transfer`)
- `src/app/pages/my-leads/order-data/order-edit/autoconnect-banner/autoconnect-transcript-dialog/autoconnect-transcript-dialog.component.ts:28` — `AutoconnectTranscriptDialogComponent` (`app-autoconnect-transcript-dialog`)
- `src/app/pages/admin/providers/provider/provider.component.ts:180` — `ProviderComponent` (`app-provider`) · shown on `/provider`, `/provider/:id`
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts:51` — `AutomatchProgramCardComponent` (`app-automatch-program-card`) · shown on `/auto-match`, `/subscriptions`
- _+24 more changed source files — see Files changed_

## Files changed
- **Added (39):** `warm-transfer.model.ts`, `warm-transfer.copy.ts`, `warm-transfer.service.spec.ts`, `warm-transfer.service.ts`, `warm-transfer.utils.spec.ts`, `warm-transfer.utils.ts`, `warm-transfer.validators.spec.ts`, `warm-transfer.validators.ts`, `provider-warm-transfer.component.html`, `provider-warm-transfer.component.scss`, `provider-warm-transfer.component.ts`, `warm-transfer-settings.component.html` _+27 more_
- **Modified (42):** `provider.model.ts`, `subscription.model.ts`, `orders.service.ts`, `settings.service.ts`, `subscriptions.service.ts`, `filters-more.component.html`, `filters-more.component.scss`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `search-filters-schema.constant.ts`, `search-filters.constant.ts`, `search-filters.models.ts` _+30 more_

<details><summary>diffstat</summary>

```
 .../automatch-program-card.component.spec.ts       | 380 ++++++++++++-
 .../automatch-program-card.component.ts            |   8 +
 .../warm-transfer-read-only-block.component.html   |  29 +
 .../warm-transfer-read-only-block.component.scss   |  50 ++
 .../warm-transfer-read-only-block.component.ts     |  43 ++
 .../auto-match-subscription.store.spec.ts          |  26 +
 .../pages/my-leads/my-leads-filters.utils.spec.ts  |  30 +
 src/app/pages/my-leads/my-leads-filters.utils.ts   |   1 +
 src/app/pages/my-leads/my-leads.component.ts       |   1 +
 ...autoconnect-transcript-dialog.component.spec.ts | 104 ++++
 .../autoconnect-transcript-dialog.component.ts     |  13 +-
 .../order-edit/order-edit.component.html           |  11 +
 .../order-edit/order-edit.component.spec.ts        | 358 ++++++++++++
 .../order-data/order-edit/order-edit.component.ts  |  30 +-
 .../order-data/order-edit/order-edit.module.ts     |   2 +
 .../warm-transfer-admin-details.component.html     | 126 +++++
 .../warm-transfer-admin-details.component.scss     | 117 ++++
 .../warm-transfer-admin-details.component.spec.ts  |  85 +++
 .../warm-transfer-admin-details.component.ts       | 150 +++++
 .../warm-transfer-resolve-dialog.component.html    |  64 +++
 .../warm-transfer-resolve-dialog.component.scss    |  71 +++
 .../warm-transfer-resolve-dialog.component.spec.ts |  87 +++
 .../warm-transfer-resolve-dialog.component.ts      | 105 ++++
 .../warm-transfer-result.component.html            |  87 +++
 .../warm-transfer-result.component.scss            | 179 ++++++
 .../warm-transfer-result.component.spec.ts         | 284 ++++++++++
 .../warm-transfer-result.component.ts              |  89 +++
 .../subscription2-admin.component.html             |   8 +
 .../subscription2-admin.component.spec.ts          | 288 +++++++++-
 .../subscription2-admin.component.ts               | 120 +++-
 .../subscription2-admin.module.ts                  |   2 +
 .../warm-transfer-program-fields.component.html    |  83 +++
 .../warm-transfer-program-fields.component.scss    |  56 ++
 .../warm-transfer-program-fields.component.spec.ts | 564 +++++++++++++++++++
 .../warm-transfer-program-fields.component.ts      | 194 +++++++
 .../warm-transfer-terms-popover.component.html     |  81 +++
 .../warm-transfer-terms-popover.component.scss     | 186 +++++++
 .../warm-transfer-terms-popover.component.ts       | 101 ++++
 src/app/shared/pipes/format-transcript.pipe.ts     |  13 +-
 81 files changed, 6481 insertions(+), 148 deletions(-)
```
</details>
