# ISTL-7895 — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-04** · PR [#983](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/983) → `dev` (follow-up to [#978](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/978) and [#977](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/977)) · branch `feature/ISTL-7895-warm-transfer-v1-ai-calls` · commit `50e3c8bb5`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Warm transfer v1 on the FE: when an AutoMatch program has warm transfer on, the backend charges the buyer a total price for the lead, has an AI agent call the seller and, if the seller agrees, connects the seller live to the buyer's receiving phone. This ticket adds every screen around that flow:

- **Admin settings** — a global `Price` (warm-transfer total) in `/settings` → FPM; `0` turns warm transfer off for all programs.
- **Provider** — a `Warm transfer friendly` toggle on `/provider/:id` (`warm_transfer_enabled`); only leads from such providers are eligible.
- **Program (admin)** — warm transfer on/off, receiving phone (US, prefilled from the owner's phone), `Top-up only`, the owner's calling hours, the terms with a worked price example, and the call-recording notice.
- **Program card (buyer)** — a read-only warm-transfer block with price, terms and the buyer's calling hours; the buyer cannot change warm-transfer settings in the block.
- **Order** — a `Warm transfer` tab in Lead details: outcome badge, price split (lead price + fee, fee held / kept / returned to Top-Up) and «What the call returned» (call summary + analysis). Admins additionally get the call attempts table, the buyer's calling hours at the time of the call, fee sources and a `Resolve` action for orders in `needs_review`.
- **Admin orders list** — a single-select `Warm transfer` filter (in progress, each outcome, skipped, each of the 12 skip reasons) with chips and deep links; the admin dashboard Income «Today» / «Yesterday» cards show `Warm-transfer fees: $N`.

Orders and programs without warm transfer look and behave as before. The FE reads only the real BE contract (istl-monorepo #114 and #119, ispeedtolead-be #958 and #968, all on `dev`); there are no runtime mocks.

**Calling hours = the buyer's AutoConnect hours** (agreed with Sergey Maystrenko on 2026-11-01). There is no global calling window. ISTL-7896 AC 22 / 23, which describe a global calling window in `/settings`, are outdated on this point — test against the buyer's AutoConnect hours.

**Update 2026-11-01, round 2 (QA return on ISTL-7896, AC 9 / 20 / 22 / 23)** — merged to `dev` in #977:
- **Phone while warm transfer is off (AC 20)** — the phone is always sent, so a number changed while off is saved; a half-typed number while off shows an error under the phone row and blocks Save.
- **Honest save (AC 20)** — warm transfer is saved before the rest of the program; a warm-transfer refusal saves nothing and «AutoMatch updated» is not shown.
- **Buyer calling-hours line** right under «Warm transfers: on»; `/settings` keeps only `Price`. Small fixes: the Callr line is hidden when empty; the `Price` hint no longer clips.

**Update 2026-11-01, round 3 (PR #978)** — after the backend answers to BE-1…BE-5:
- **Owner phone prefill (AC 9)** — when an admin turns warm transfer on and the owner's phone arrives masked (`locked`), the FE calls `GET /api/users/sensitive/:userId?type=phone` once per dialog and prefills the receiving phone. The BE logs every such call as `sensitive_data_request`. If the call fails, the field stays empty and Save is blocked until a valid US number is entered.
- **Owner's calling hours in the admin program dialog (AC 23)** — read from `GET /api/v2/user/admin/auto-connect-preferences/:userId`; if the request fails, the line is hidden.
- **Buyer without AutoConnect hours** (admin dialog and the buyer's `/auto-match` card) — the line shows the backend default instead of «not set yet»: «Calling hours: 8:00 AM – 9:00 PM (<profile timezone>), every day — default; the seller's state rules also apply.», or «Calling hours: any time — default; …» when the profile timezone is one the BE does not use. Saved hours the BE would reject fall back to the same default.

**Update 2026-11-04, round 4 (PR #983)** — after the backend contract change of 3 Nov and a design note:
- **Admin call numbers** — the order's `warm_transfer` no longer carries `checked_at`, `callr_number`, `from_number`. The admin block on the order now reads the Callr and From numbers from `GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId` (`callr_number`, `from_number`). Before the call starts that endpoint answers 404, as before: the numbers line shows «—» and no From.
- **Admin settings dialog** (`/auto-match` → Settings) — scrolled twice (the dialog and its content). Now only the content scrolls; the ⓘ terms card next to «Enable warm transfer» stays attached to its button while scrolling.

## Why it was built this way
- **Warm transfer is saved first, the program second** — QA saw the program fields saved and the warm-transfer save refused (duplicate phone). Saving `PATCH /subscriptions/:id/warm-transfer` first means a warm-transfer refusal (400 / 409 / 502 or a network failure) saves nothing. The remaining case (warm transfer saved, program refused, e.g. `target_area_required`) is named in the error modal: «Warm transfer settings were saved, but the other program fields were not: <message>». A single all-or-nothing save is not in v1: switching warm transfer on calls Callr to assign a number, so it cannot be one database write with the program update (BE answer to BE-3, a follow-up ticket on the BE side). The earlier order (program first) was rejected because it left other fields saved after a warm-transfer refusal.
- **Only `warm_transfer` is taken from the warm-transfer response** and merged into the program response: that endpoint returns the program unpopulated (`user` is an id), so replacing the whole document would drop the owner's phone and id from the form.
- **The phone is always in the warm-transfer payload** (E.164, or `null` when empty or not a valid US number) — the BE stores the sent phone while `enabled: false`, clears it on `null`, keeps it when the phone is absent (confirmed and pinned by tests, ispeedtolead-be #968). Before, the phone was left out while off, so the form showed the new number and the database kept the old one.
- **The phone field stays disabled while off** (the agreed layout), so its error cannot use the field's own `mat-error` — a disabled Material field shows none. The off-state error is a separate alert line under the phone row. Making the field editable while off and silently restoring the stored number were both rejected.
- **The owner's phone is revealed by the FE, not unmasked by the BE** — the `locked` mask for admins with `users_list` is intentional; the BE pointed to the existing reveal route, open to the same admins and logged per call. The FE calls it only when all three hold: the admin switches warm transfer on, the phone field is empty, and `user.phone === 'locked'` — and at most once per dialog (a program with a saved phone never calls it). A number the admin typed while the reveal was in flight is not overwritten. A failed reveal is not retried automatically.
- **No global calling window** — the BE calls within the buyer's AutoConnect hours, so a separate admin setting would show hours the BE does not use. A version with two global hour settings in `/settings` was built and removed.
- **The default hours mirror the BE rule** — a buyer without AutoConnect hours is called 8:00–21:00 every day in the profile timezone, or with no buyer-side limit when there is no usable timezone (BE answer to BE-5). The BE uses the profile timezone only if Node accepts it as a time zone: of the profile values `EST`, `CST`, `MST`, `PST`, `HST` pass, `EDT`, `CDT`, `MDT`, `PDT`, `AKST`, `AKDT` do not. The FE checks the same with a fixed list, not with the browser's `Intl` — Firefox rejects `CST` / `PST`, which would show «any time» where the BE calls 8–21. Showing «not set yet» was rejected: it hid a window the BE actually applies.
- **Saved hours the BE would reject fall back to the default** — the BE ignores AutoConnect hours with an invalid timezone, empty days or end ≤ start, and uses the default; the FE applies the same check, so the card never shows hours the BE does not use.
- **«Default» only on a confirmed «no hours»** — the BE answers `null` when the buyer has no AutoConnect hours; only then is the default shown. A failed hours request is not proof of anything: the buyer card shows «Calling hours: not set yet.», the admin dialog hides the line (an admin reading «the buyer has no AutoConnect hours» on a network error would take it as a fact).
- **The profile timezone comes from data already loaded** — the buyer's from the logged-in user, the owner's from `user.timezone` in the program response; no extra request.
- **The hint «Change them / Set your own in My Profile → AutoConnect.» only with the GrowthBook `auto-connect` flag on, only for the buyer** — without the flag `/profile/autoconnect` redirects away, so the hint would point nowhere; the admin is not the one who sets these hours.
- **The admin list `/auto-match` shows no hours** — it shows many buyers' cards; the hours line lives in the program dialog only, one request per dialog.
- **The hours line is hidden while the hours request is loading** — showing the default or «not set yet» first would flash a wrong state.
- **BE errors are shown at their field** (`field: phone` under the phone, `field: enabled` under the toggle; the price error under `Price`), with the existing modal kept.
- **Price `0` means "off for all programs", an empty price is a form error** — matches the BE (`0` accepted, empty/null → 400). The buyer block stays visible at `0` and says warm transfers are off.
- **One `outcome` field drives everything** (badge, fee state, in-progress) — the contract has no separate status. `needs_review` shows to the buyer as «Calling now» with the fee «(held)».
- **No live polling of the outcome** — it refreshes when the order is reopened or the order socket refetches it; the BE emits no warm-transfer socket event.
- **Fee sources (`paid_from`) are shown by role, not by presence** — the BE returns `paid_from` to everyone with a `{0,0}` default.
- **Transcripts in the admin attempts table come inline from the attempt** — the per-attempt transcript endpoint returns 403 for another user's order.
- **The order details show `buyer_hours` captured at the call**, `0–24` + UTC as «Any time».
- **`seller_contact` labels** follow the agent's enum (`live_seller`, `other_person`, `voicemail`, `unknown`); any other string is shown as is so a changed enum is visible.
- **Two analysis rows are admin-only**; the buyer sees 8 rows. Keys the BE does not send yet render «Unknown» — the row is never hidden.
- **"Needs review" is a filter value, not a separate tab**.
- **`Resolve` refetches the order** after success instead of patching it locally — on `seller_opt_out` the BE also blacklists the phone, sells out the lead and refunds the lead price.

- **One scroller in the Admin settings dialog** — the dialog content is the only scroll container (capped at the panel's 90vh minus the 24px surface padding). Letting the dialog surface scroll instead also removed the double scroll, but the surface is not a CDK scroll container, so the ⓘ terms card stopped following its button. Trap: the 48px offset is tied to the global dialog padding in `stl-material-dialog.scss`; changing that padding brings the second scroll back.
- **Numbers only from the call details** — the order fields were removed from the type, not made optional, so nothing reads them again by accident.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

Resolved on 2026-11-01 (Oleksii Tupota's answers):
- BE-1 — `GET /api/v2/user/admin/auto-connect-preferences/:userId` done (istl-monorepo #119, on `dev`); the admin program dialog now reads it.
- BE-2 — no BE change: the `locked` mask stays; the FE reveals the phone through `GET /api/users/sensitive/:userId?type=phone`.
- BE-3 — single all-or-nothing program save not in v1 (Callr assigns the number on enable); the FE error modal names which part was saved; the BE will open a follow-up ticket.
- BE-4 — confirmed and pinned by tests (ispeedtolead-be #968): with `enabled: false` a valid phone is stored, `null` / `''` clears it, an invalid phone → 400 `warm_transfer_phone_invalid` and the stored phone stays, no phone → the stored phone stays.
- BE-5 — the default is intended (8:00–21:00 every day in the profile timezone, no buyer-side limit without one); the FE now shows it.

## Behaviour for the user
- **Calling hours line** (buyer card under «Warm transfers: on» and in ⓘ; admin program dialog and its ⓘ):
  - Saved AutoConnect hours the BE accepts → buyer: «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours); the seller's state rules also apply. Change them in My Profile → AutoConnect.» (last sentence only with the `auto-connect` flag on); admin: the same with «(the buyer's AutoConnect hours)» and no hint.
  - No AutoConnect hours, or saved hours with an invalid timezone, no days or end ≤ start → «Calling hours: 8:00 AM – 9:00 PM (<profile timezone>), every day — default; the seller's state rules also apply.»; the buyer with the flag on also gets «Set your own in My Profile → AutoConnect.». The timezone is shown by the name chosen in My Profile (e.g. `EST` → «Eastern standard time»).
  - Profile timezone `EDT`, `CDT`, `MDT`, `PDT`, `AKST`, `AKDT` or none → «Calling hours: any time — default; the seller's state rules also apply.».
  - Hours request failed → buyer: «Calling hours: not set yet.» (with the flag on, plus where to set them); admin: no hours line. While loading: no line.
  - Requests: the buyer — one `GET /api/v2/user/auto-connect-preferences` per page, only with a warm-transfer program; the admin dialog — one `GET /api/v2/user/admin/auto-connect-preferences/:userId` per dialog (not for Coupon Club, not repeated after Save); the admin `/auto-match` list — no hours request and no hours line.
- **Admin, program form**
  - Turning warm transfer on: a saved phone is used; else the owner's profile phone if it is a valid US number; else, when the owner's phone is `locked`, one `GET /api/users/sensitive/:userId?type=phone` fills the field (editable). Reveal failed → the field stays empty, Save → «Form invalid. Check the warm transfer phone number», nothing is sent. Turning off and on again sends no second request.
  - On without a valid US phone is blocked; turning off keeps the phone and puts it back when turned on.
  - The phone is sent on every warm-transfer save, also while off; a half-typed number while off shows «Enter a valid US phone number or clear the field» under the phone row and Save is blocked.
  - Save order: warm transfer first. Warm-transfer refusal → the error at its field and in the modal, nothing else saved, no «AutoMatch updated». Warm transfer saved but the program refused → modal «Warm transfer settings were saved, but the other program fields were not: <message>». Without warm-transfer changes → one request, as before.
  - The Callr line is hidden when there is no Callr number and none is being released. Coupon Club programs have no warm-transfer controls.
- **Buyer and admin, order with warm transfer** — `Warm transfer` tab with outcome («Calling now», «Connected», «Client didn't answer», «Seller not reached», «Seller declined», «Seller opted out», «Seller asked to call back», «Technical failure»), lead price + fee with its state, 8 analysis rows for the buyer; a **skipped** warm transfer looks like a normal AutoMatch order to the buyer. Admin additionally: fee sources, skip reason, attempts, buyer hours at the call, 10 analysis rows, `Resolve` for `needs_review`. Details 404 → «No warm transfer on this order»; other errors → «Call details unavailable».
- **Lead sold outside the buyer's calling hours** — the BE skips the warm transfer (status skipped, reason `outside_calling_window`) and the buyer is not notified; the order looks like a normal AutoMatch order to the buyer, the admin sees the skip reason. Accepted for v1; a buyer notification is a follow-up.
- **Admin, settings** — `Price` accepts whole numbers ≥ 0, empty blocks Save; a BE 400 shows under the field. No calling-hours settings.
- **Orders without warm transfer, non-admin filters, the AutoConnect banner, My Profile → AutoConnect** — as before.

## Visual changes
New (round 1): warm-transfer block on the AutoMatch program card and its terms popover; warm-transfer fields in the admin program dialog; `Price` in `/settings` → FPM; `Warm transfer friendly` toggle on the provider page; `Warm transfer` tab in Lead details (badge, price split, analysis, admin details table, Resolve dialog); `Warm transfer` section in admin All filters + its chips; `Warm-transfer fees` line in the dashboard Income cards.

Round 2: the buyer block has a visible calling-hours line under «Warm transfers: on», styled like the «Receiving phone» line; the admin form has an off-state phone error line under the phone row; the Callr line is hidden when empty; the `Price` hint in `/settings` no longer clips.

Round 3: the admin program dialog shows the calling-hours line (same style as on the buyer card); the default-hours text replaces «not set yet» for buyers without AutoConnect hours. No layout changes.

No Figma mockup; the screens follow the existing AutoMatch and Lead details components and the flow diagram in the ticket.

## Risk & regressions
- **Shared screens touched**: program card and admin program dialog (`/auto-match`, `/auto-match/:id`), order Lead details, admin All filters on orders, `/settings` save, provider page, admin dashboard Income cards. Each change is additive and gated on warm-transfer data or the admin role.
- **Sensitive-data access** — every owner-phone reveal is logged by the BE as `sensitive_data_request`; the FE calls it only under the three conditions above, once per dialog. A failed reveal is retried only when the admin toggles again, and each retry is logged.
- **Program save order** — warm transfer is saved before the program; the «warm transfer saved, program refused» case stays a named partial save in v1.
- **Feature flag**: the GrowthBook `auto-connect` flag decides whether the buyer's hours line carries the «My Profile → AutoConnect» hint. Warm transfer itself has no flag — it is driven by the price setting, the provider toggle and the per-program switch.
- **`/auto-match`** requests `GET /api/v2/user/auto-connect-preferences` only for a buyer with a warm-transfer program; `AutoConnectPreferencesService` is shared with the AutoConnect banner and My Profile → AutoConnect, which are unchanged (the admin route is a new, separate method).
- **`/settings` Save** requires a `Price` value; dev has `warm_transfer_total_price` seeded (`250`, public). An environment without the seed would block Save until it runs (`scripts/seedWarmTransferSettings.js`).
- **Order details** follow a refetch of the same order (after `Resolve`) through a `linkedSignal`; the transcript dialog accepts an inline transcript as well as an attempt id.

## How to verify
On `dev`. Real warm-transfer orders appear only after a lead is sold into a program with warm transfer on, from a provider with `Warm transfer friendly` on and a lead price below the total — the BE then places the call. Calling hours are the buyer's AutoConnect hours: ISTL-7896 AC 22 / 23 (a global calling window in `/settings`) are outdated — test against the buyer's AutoConnect hours.

1. **Admin** (`ilya-admin@ispeedtolead.com`) → `/settings` → FPM → `Price`: save a value, reload, it persists; empty → error, Save blocked; `0` saves and the buyer block says warm transfers are off. No calling-hours fields.
2. **Admin** → `/provider/:id` → toggle `Warm transfer friendly`, save, reload — state persists.
3. **Admin** → `/auto-match/:id` → Settings, a buyer's program **without** a saved receiving phone (owner phone shown as `locked` to this admin): turn warm transfer on → one `GET /api/users/sensitive/<userId>?type=phone`, the field is filled with the owner's phone and is editable; Save → `PATCH …/warm-transfer` with that `phone`, then the program PATCH. Off and on again → no second request. If the reveal fails (403) → the field stays empty, Save → «Form invalid. Check the warm transfer phone number», nothing is sent.
4. Same dialog, a program **with** a saved phone → turning on shows the saved number, no `sensitive` request.
5. Same dialog, warm transfer: a new number while off, save, reload → the new number; a half-typed number while off → «Enter a valid US phone number or clear the field», Save blocked; a warm-transfer refusal → error modal, no «AutoMatch updated», no program PATCH sent.
6. **Admin dialog, calling hours** — owner with AutoConnect hours → «Calling hours: 9:00 AM – 6:00 PM Central Time, Mon–Fri (the buyer's AutoConnect hours); …», one `GET /api/v2/user/admin/auto-connect-preferences/<userId>`. Owner without hours and a profile timezone → «Calling hours: 8:00 AM – 9:00 PM (<timezone>), every day — default; …». Without a timezone → «Calling hours: any time — default; …». The request fails → no hours line, the dialog still saves.
7. **Wholesaler buyer** (`ilya-wholesaler@ispeedtolead.com`) with a warm-transfer program → `/auto-match`: one `GET /api/v2/user/auto-connect-preferences` (never the admin route); with saved hours → «(your AutoConnect hours)»; without hours → «8:00 AM – 9:00 PM (<timezone>), every day — default» or «any time — default» without a timezone; the request fails → «Calling hours: not set yet.». With the `auto-connect` flag on the line also points to My Profile → AutoConnect. A buyer with warm transfer off on all programs → no block, no hours request.
8. **Saved hours the BE would reject** (invalid timezone, no days, end ≤ start) → the same default line as for no hours, never the saved values.
9. **Admin** → `/auto-match` list: warm-transfer cards show no hours line; no hours request.
10. After a warm-transfer sale: **buyer** `/my-leads` → order → `Warm transfer` tab (outcome, price split, 8 analysis rows); **admin** the same order → attempts, buyer hours at the call, 10 rows; `Resolve` for `needs_review`. As before. A lead sold outside the buyer's hours → a normal AutoMatch order for the buyer, skip reason `outside_calling_window` for the admin, no buyer notification.
11. **Admin** `/my-leads` → All filters → `Warm transfer` filter and chips; dashboard Income `Warm-transfer fees: $N`. As before.

12. **Admin** → an order with warm transfer → Lead details → `Warm transfer`: the admin line shows `Callr <number> · From <number>` from `GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId`; `from_number: null` → no From; before the call starts (404) → `Callr —`, no From, the order screen works.
13. **Admin** → `/auto-match` → Settings at 1280×720, 1440×900 and 390×844 with warm transfer on: only the dialog content scrolls, Save is reachable; open ⓘ next to «Enable warm transfer» and scroll — the card stays at its button.

Unit suite, typecheck, lint and production build: green on commit `50e3c8bb5`.

## Context for whoever picks this up next
- **Calling hours = the buyer's AutoConnect hours** (Sergey Maystrenko, 2026-11-01). ISTL-7896 AC 22 / 23 (global window) and D5 «Buyers can't narrow it in v1» are outdated on this point; «buyers have no control» means no control inside the warm-transfer block.
- **The FE copies two BE rules and must follow them if they change**: the default window (`buyerHours` in istl-monorepo `apps/auto-connect-service/.../warm-transfer/warm-transfer-window.util.ts`) and which profile timezones count (`validTimezone` in ispeedtolead-be `modules/warm_transfer/warm_transfer.sale.js`). FE side: `usableCallingHours` and `isKnownTimezone` / `BE_VALID_PROFILE_ZONES` in `warm-transfer.utils.ts`. Never check profile abbreviations with the browser's `Intl` — engines disagree.
- **`EST` on the BE is a fixed UTC-5** (Node maps it to `America/Panama`): in summer «8:00 AM – 9:00 PM (Eastern standard time)» is 9:00 AM – 10:00 PM local EDT. The copy is accurate; changing the behaviour is a BE question.
- **Calling hours have one shape**: `TCallingHoursView` — `hidden` · `shown` (usable hours) · `default` (BE said no hours; carries the profile timezone) · `unknown` (request failed). `default` is never built from a failed request.
- **Prefs without `work_days`** (possible in old documents) make `usableCallingHours` throw; the buyer card then shows «not set yet», the admin line hides. Using `work_days?.length` would turn that into the default.
- **Owner-phone reveal**: the revealed phone is kept per component instance and is not reset if the program's owner changes inside the same instance (the dialog creates a new instance per open, so this is not reachable today). Keep the three call conditions — each call is logged as sensitive-data access.
- **The admin list shows many buyers' cards** — never fetch owner hours per card.
- **Warm-transfer save order is load-bearing**: warm transfer first, then the program. The warm-transfer PATCH response is lean (unpopulated) — merge only `warm_transfer`.
- **The payload always carries `phone`** (`E.164` or `null`); dropping it while off brings back the AC 20 «form shows new number, database keeps old» bug.
- **`user.phone === 'locked'`** is a BE mask, not a phone; `toE164('locked')` is `null` by design.
- **Lead outside the calling window** → skipped `outside_calling_window`, buyer not notified — v1 by agreement; a notification is a follow-up.
- **Contract owners**: settings / program / order / provider / filters / reveal route live in `ispeedtolead-be`; call attempts, `buyer_hours`, resolve, the analysis and the calling-window check live in `istl-monorepo` `apps/auto-connect-service`; AutoConnect preferences (own and admin routes) live in `apps/user-service`.
- **Skip reasons** must match the BE `SKIP_REASONS` (`warm_transfer.enums.js`); a new reason needs a label in `warm-transfer.copy.ts`.
- **Analysis is raw Retell output** — every missing key must keep rendering «Unknown».
- **`paid_from` is sent to every role**; keep the admin gate on the FE.
- **`outcome: null` and `needs_review` both mean "in progress"** for the buyer.
- **The AutoConnect banner** endpoint excludes warm-transfer sequences on the BE; the banner must not show the warm-transfer call.
- Without warm-transfer orders on an environment, every order-level screen is empty — seed a real sale, do not reintroduce mocks.

## Entry points
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts:55` — `WarmTransferProgramFieldsComponent` (`app-warm-transfer-program-fields`)
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:73` — `Subscription2AdminComponent` (`app-subscription2-admin`) · shown on `/auto-match-signup`, `/auto-match/:id`, `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-admin-details.component.ts:46` — `WarmTransferAdminDetailsComponent` (`app-warm-transfer-admin-details`)
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-resolve-dialog/warm-transfer-resolve-dialog.component.ts:47` — `WarmTransferResolveDialogComponent` (`app-warm-transfer-resolve-dialog`)
- `src/app/shared/components/warm-transfer-terms-popover/warm-transfer-terms-popover.component.ts:35` — `WarmTransferTermsPopoverComponent` (`app-warm-transfer-terms-popover`)
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.ts:34` — `WarmTransferResultComponent` (`app-warm-transfer-result`)
- `src/app/pages/auto-match-list/auto-match-list.component.ts:56` — `AutoMatchListComponent` (`app-auto-match-list`) · shown on `/auto-match`, `/subscriptions`
- `src/app/pages/auto-match-list/components/automatch-program-card/warm-transfer-read-only-block/warm-transfer-read-only-block.component.ts:23` — `WarmTransferReadOnlyBlockComponent` (`app-warm-transfer-read-only-block`)
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts:92` — `OrderEditComponent` (`app-order-edit`) · shown on `/`
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.ts:17` — `WarmTransferSettingsComponent` (`app-warm-transfer-settings`)
- `src/app/pages/admin/settings/settings.component.ts:129` — `SettingsComponent` (`app-settings`) · shown on `/settings`
- `src/app/pages/admin/providers/provider/provider-warm-transfer/provider-warm-transfer.component.ts:13` — `ProviderWarmTransferComponent` (`app-provider-warm-transfer`)
- `src/app/pages/my-leads/order-data/order-edit/autoconnect-banner/autoconnect-transcript-dialog/autoconnect-transcript-dialog.component.ts:28` — `AutoconnectTranscriptDialogComponent` (`app-autoconnect-transcript-dialog`)
- `src/app/pages/admin/providers/provider/provider.component.ts:180` — `ProviderComponent` (`app-provider`) · shown on `/provider`, `/provider/:id`
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts:51` — `AutomatchProgramCardComponent` (`app-automatch-program-card`) · shown on `/auto-match`, `/subscriptions`
- _+26 more changed source files — see Files changed_

## Files changed
- **Added (39):** `warm-transfer.model.ts`, `warm-transfer.copy.ts`, `warm-transfer.service.spec.ts`, `warm-transfer.service.ts`, `warm-transfer.utils.spec.ts`, `warm-transfer.utils.ts`, `warm-transfer.validators.spec.ts`, `warm-transfer.validators.ts`, `provider-warm-transfer.component.html`, `provider-warm-transfer.component.scss`, `provider-warm-transfer.component.ts`, `warm-transfer-settings.component.html` _+27 more_
- **Modified (45):** `provider.model.ts`, `subscription.model.ts`, `orders.service.ts`, `settings.service.ts`, `subscriptions.service.ts`, `user.service.ts`, `auto-connect-preferences.service.ts`, `filters-more.component.html`, `filters-more.component.scss`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `search-filters-schema.constant.ts` _+33 more_

<details><summary>diffstat</summary>

```
 .../automatch-program-card.component.spec.ts       | 400 +++++++++++-
 .../automatch-program-card.component.ts            |   8 +
 .../warm-transfer-read-only-block.component.html   |  29 +
 .../warm-transfer-read-only-block.component.scss   |  50 ++
 .../warm-transfer-read-only-block.component.ts     |  43 ++
 .../auto-match-subscription.store.spec.ts          |  26 +
 .../pages/my-leads/my-leads-filters.utils.spec.ts  |  30 +
 src/app/pages/my-leads/my-leads-filters.utils.ts   |   1 +
 src/app/pages/my-leads/my-leads.component.ts       |   1 +
 ...autoconnect-transcript-dialog.component.spec.ts | 104 +++
 .../autoconnect-transcript-dialog.component.ts     |  13 +-
 .../order-edit/order-edit.component.html           |  11 +
 .../order-edit/order-edit.component.spec.ts        | 362 +++++++++++
 .../order-data/order-edit/order-edit.component.ts  |  30 +-
 .../order-data/order-edit/order-edit.module.ts     |   2 +
 .../warm-transfer-admin-details.component.html     | 126 ++++
 .../warm-transfer-admin-details.component.scss     | 117 ++++
 .../warm-transfer-admin-details.component.spec.ts  | 152 +++++
 .../warm-transfer-admin-details.component.ts       | 150 +++++
 .../warm-transfer-resolve-dialog.component.html    |  64 ++
 .../warm-transfer-resolve-dialog.component.scss    |  71 +++
 .../warm-transfer-resolve-dialog.component.spec.ts |  87 +++
 .../warm-transfer-resolve-dialog.component.ts      | 105 +++
 .../warm-transfer-result.component.html            |  87 +++
 .../warm-transfer-result.component.scss            | 179 ++++++
 .../warm-transfer-result.component.spec.ts         | 285 +++++++++
 .../warm-transfer-result.component.ts              |  89 +++
 .../subscription2-admin.component.html             |   9 +
 .../subscription2-admin.component.spec.ts          | 468 +++++++++++++-
 .../subscription2-admin.component.ts               | 191 +++++-
 .../subscription2-admin.module.ts                  |   2 +
 .../warm-transfer-program-fields.component.html    |  83 +++
 .../warm-transfer-program-fields.component.scss    |  56 ++
 .../warm-transfer-program-fields.component.spec.ts | 629 ++++++++++++++++++
 .../warm-transfer-program-fields.component.ts      | 210 ++++++
 .../warm-transfer-terms-popover.component.html     |  81 +++
 .../warm-transfer-terms-popover.component.scss     | 186 ++++++
 .../warm-transfer-terms-popover.component.ts       | 101 +++
 src/app/shared/pipes/format-transcript.pipe.ts     |  13 +-
 84 files changed, 7113 insertions(+), 155 deletions(-)
```
</details>
