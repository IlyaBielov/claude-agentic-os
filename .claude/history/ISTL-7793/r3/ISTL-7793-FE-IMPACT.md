# ISTL-7793 — AutoMatch: active programs can lose their target area and look "Cancelled"

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-21** · PR [#947](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/947) → `dev` (follow-up to [#906](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/906) and [#917](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/917), merged) · branch `feature/ISTL-7793-automatch-active-programs-can-lose` · commit `650e6d22c`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.
>
> **Changed on 2026-10-21 (PR #947):** after QA on `dev`, blank and counties-only geo is no longer counted
> anywhere it is shown (card GEO column, ZIP field, editor summary, program view), the Target Area step does
> not continue without a usable state or ZIP, the admin Active zips toggle goes back after a
> `target_area_required` refusal, and a Sources checkbox click shows at once while its save is in flight.
>
> **Changed on 2026-10-14 (PR #917):** the backend now refuses an empty target area on a live program
> (BE PR #913, `400 target_area_required`), and the FE follows up on the three items from the backend
> handoff: a paused program with a resume date is guarded like an active one, the ZIP field puts the
> stored ZIP codes back after a refused save, and the geo analytics event fires only after an accepted
> save. BE-1 is done.
>
> **Changed on 2026-10-09:** the saved LeadFeed filters block is no longer part of this ticket. The
> earlier version of PR #906 re-enabled it on the Target Area step; it is now removed, together with
> its commented-out markup and the code behind it.

## What changed
An active AutoMatch program could end up with no target area: unchecking the last state or county in the editor autosaved an empty selection, the program stopped receiving leads, and the list card fell through to **Cancelled**. Production had 26 such programs, 22 of them cleared by their owners in the editor.

PR #906:
- **Editor guard.** On an active program, a Target Area change that would leave no usable states or ZIP codes is not saved. The step shows *Select at least one state or ZIP code — this program is active and can't receive leads without a target area.*, the stored geo stays as it was, and the picker snaps back to the stored selection. Drafts (inactive programs) save an empty selection as before.
- **Card status.** An active program without a usable target area now shows **Action Required**, the issue title *No target area selected*, the body *This program can't receive leads until you select states or ZIP codes.*, and an **Add target area** button that opens the editor directly on the Target Area step (`?step=target-area&edit=true`).
- The Target Area step itself has no saved LeadFeed filters block, as on `main`. The commented-out block and its unused code were deleted.

PR #917 (after the backend validation landed):
- **Paused program with a resume date.** The editor guard now also covers a program that is paused but scheduled to resume (`autorestart` set). Unchecking its last county is refused with *Select at least one state or ZIP code — this program is scheduled to resume and can't receive leads without a target area.*, the same sentence the backend returns for that case.
- **ZIP field after a refusal.** When the backend refuses a ZIP change (removing the last ZIP of a ZIP-only live program), the field puts the stored ZIP codes back instead of showing a list the backend did not save.
- **Geo analytics.** `geo_settings_states_saved` now fires once, after the backend accepted the save, and carries the saved geo. A refused save fires nothing. Before, the summary panel and the picker fired the event before the response arrived, so refused saves were counted.

PR #947 (after QA on `dev`):
- **Blank and counties-only geo on the card.** The GEO column on the program card counts only usable entries. Empty or whitespace states and ZIP codes are not counted, counties are shown only next to a usable state, and a program with nothing usable shows a dash next to the *No target area selected* banner. Before, a program with `states: [""]` read *1 State* while its banner said it had no target area.
- **Blank ZIP codes in the editor and the program view.** The ZIP field, the editor summary and the program view (`/auto-match/:id`) list only usable ZIP codes and states. The summary's geo section stays closed for a program whose only ZIP is blank.
- **Target Area step, Continue.** Continue does not move on without a usable state (states mode) or a usable ZIP (ZIP mode); a blank state next to counties gets the same *Select at least one county* error as an empty one.
- **Admin settings, Active zips toggle.** When the backend refuses the admin save with `target_area_required` (turning Active zips on or off for an active program without the matching geo), the loader disappears and the toggle goes back to the stored position. Other refusals keep everything the admin typed.
- **Sources step checkboxes.** A clicked source shows ticked at once while its save is in flight and goes back if the backend refuses. A second click during the request acts on what is on screen.

## Why it was built this way
- **One definition of a usable target area, copied from the backend.** The FE rule mirrors `AutobuyUtils.hasUsableGeoValues` / `activeGeoRule` (`ispeedtolead-be/modules/autobuy/autobuy.utils.js:77-121`): at least one non-blank state or ZIP, or `top_cities > 0`. Counties alone do not count, and blank or whitespace-padded entries do not count. If the FE had its own looser rule, a program the matcher ignores could still look healthy on the card. The same helper also replaces the inline geo check in the editor's `isSubscriptionActive`, so the card, the editor and the matcher agree.
- **The no-target-area status ranks above Budget Reached.** It sits after the payment-error and disabled reasons, but before the budget branches. A program with no geo gets no leads whatever its balance, so adding funds would not fix it. Ranking it above the budget branches also means the ISTL-7791 change to the budget branch does not have to be ordered against this one. As with any Action Required status, the admin Pause control is hidden for these programs.
- **The guard lives in the editor store (`updateTargetArea`), not in the step component.** Any control that changes the target area can call it and get the same refusal.
- **The FE guard covers the Target Area picker; the backend covers everything else.** The summary-panel remove buttons and the ZIP field still send their PATCH and rely on the backend's `400 target_area_required`. Routing them through `updateTargetArea` would save one round trip on a refusal, but the backend refusal already keeps the data safe, so it was left out.
- **A paused program with a resume date counts as live.** The guard checks `active || autorestart`, the same condition the backend uses. Such a program resumes on its own and would then receive no leads. It gets its own sentence, because *this program is active* is false for a paused program, and the local refusal should read exactly like the backend's 400 for the same case.
- **The ZIP field snaps back on the store error, with no new store state.** The field's value is a `linkedSignal` over the stored ZIP list and the store's `error`. A refusal sets the error, which puts the stored list back. A dedicated "save refused" state in the store was rejected, because nothing else in the wizard would read it. The trade-off: any failed save while the ZIP step is open (activation, card) also resets the field to the stored list. That is harmless, since the stored list is what the backend has.
- **Geo analytics moved into the store's save path.** All three component calls (summary panel, picker, ZIP) were removed, and the store fires the event in `updateSubscription` after a 200. One rule at the store boundary means no double-firing and the event carries the geo the backend actually saved. The consequence: the picker's event now fires after the response, not when the click passes the guard, and a save cancelled by a newer one fires nothing. The guest draft, which has no backend call, still fires the event from its local merge.
- **The saved LeadFeed filters code was deleted, not re-commented.** The block is not part of the Target Area step. Leaving it commented out with its loader state and click handler alive made it look like an unfinished feature, which is how it got re-enabled in the first version of PR #906. The wizard no longer requests `GET /user_filters/user`.
- **Inactive programs with blank-only geo now show as incomplete (Draft) instead of Cancelled.** This follows from using the single rule: the old inline check counted `['']` as geo.

- **The card counter, the editor and the view use the same `usableGeoValues` helper as the status.** The card status already treated blank and counties-only geo as no target area; the counter, the ZIP field, the summary and the view read the raw lists, so one card could show *1 State* under a *No target area selected* banner. Filtering in the AutoMatch components, not in the shared chip input, keeps the rule out of every other chip field in the app.
- **The admin toggle reverts only on `target_area_required`.** That refusal says the stored program kept its target-area mode, so the toggle has to show it. A `400 validation_error`, `403 name_duplicate` or `409 concurrent_update` does not say which mode the program is in now, so the form keeps the admin's edits and they can fix and save again. The loader is a signal, so it disappears under all three hosts of the admin form (the list dialog and the wizard are OnPush, the legacy page is not).
- **The Sources step shows an optimistic state while the save is in flight.** The store changes only after the PATCH answers, so with the shared checkbox resetting the native input, a click was invisible until the response. The component keeps the clicked set and shows it only while the request runs; after the response or a refusal it shows the stored sources again. Guests, whose saves are local and synchronous, always see the stored sources, so a later change from the summary (Include all) is never hidden or undone by the next click.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [x] BE-1 — `PATCH /api/subscriptions/:id` (`modules/autobuy/autobuy.controller.js`, `update`) refuses, with `400` and `type: target_area_required`, any update that leaves a live program (`active` or with `autorestart`) without usable geo per `AutobuyUtils.activeGeoRule`. Delivered in BE PR #913 (merged to `dev` 2026-10-13); the FE relies on it for the summary-panel remove buttons and the ZIP field.

## Behaviour for the user
- **Active program, Target Area step.** If you uncheck the last county or state, nothing is saved, the error appears under the picker (announced to screen readers via `role="alert"`), and the checkbox goes back to checked. If you then pick something in another state, it saves together with the existing selection, and the error clears.
- **Paused program with a resume date, Target Area step.** Same as active, with the *scheduled to resume* sentence. No request is sent.
- **Paused program without a resume date, and drafts.** Unchanged: clearing the selection saves an empty target area.
- **ZIP-only live program, removing the last ZIP.** The backend refuses, and the ZIP chip comes back. Removing a ZIP from a program that also has states is a valid save and goes through.
- **Summary panel, Remove on the last state of a live program.** The backend refuses, the state stays in the panel, and no analytics event fires.
- **Error text for the ZIP field and the summary panel.** On this branch these refusals show no message; the backend message under the step arrives with ISTL-7799, which is already on `dev`.
- **List card for an active program with no states, no ZIP codes and no top cities.** Action Required with an Add target area button. A program with counties only, or with only blank values, is treated the same way.
- **Programs with a usable target area.** The card shows Active, Budget Low, Budget Reached, Paused, Draft or Cancelled exactly as before.
- **Payment declined.** The card still shows its own title and the Fix Payment button, which opens the Payment Method step. Payment error outranks a missing target area.

- **Program card GEO column (PR #947).** Only usable entries are counted: `["", "AZ"]` reads *1 State*, `["90001", "  "]` reads *1 Zip*, counties with no usable state are not shown, and a program with nothing usable shows a dash.
- **Target Area step, Continue (PR #947).** ZIP mode with only blank ZIP codes shows *Enter at least one ZIP code*; states mode with only blank states next to counties shows *Select at least one county*. Neither moves on.
- **Admin settings (PR #947).** Refused toggle of Active zips: an info dialog with the backend message, the loader gone, the toggle back. A refusal of another kind keeps the form as typed.
- **Sources step (PR #947).** The checkbox ticks immediately; on a refusal it unticks.

## Visual changes
- **Program card, Action Required state.** New issue title and body texts, and an **Add target area** button in the same slot and style as **Fix Payment**: 32px high, red fill, right-aligned in the actions row, so there is no layout shift between the two states. There is no mockup; this reuses the existing card styles.
- **Target Area step error.** The existing step-error component shows the active or the scheduled-to-resume message.
- **Target Area step layout.** Unchanged from `main`. No saved-filters block.

## Risk & regressions
- **Analytics timing changed.** `geo_settings_states_saved` now fires after the 200 instead of at the click, and no longer fires for refused or cancelled saves. Expect fewer events than before for the same user actions; the event name and fields are unchanged.
- **Any failed save resets the ZIP field.** If an unrelated save fails while the ZIP step is open, the field shows the stored list again. Self-healing: the next accepted save re-syncs it.
- **Merge with ISTL-7799.** Both tickets edit `updateSubscription` in the editor store and its spec. The conflict is in `auto-match-subscription.store.spec.ts` and is resolved in the merge to `dev`.
- **Shared checkbox in the editor.** `auto-match-subscription-checkbox` resets the native input to the bound value on click. On the Sources step the click is now shown at once from a local optimistic state (PR #947). The Lead parameters step still flips back for the duration of its save request and then flips forward; the end state is correct.
- **A save from another control cancels a Sources save.** The editor store runs one `updateSubscription` stream with `switchMap`. A Lead parameters click while a Sources save is in flight cancels that save, as before this ticket; the optimistic tick then disappears with the response of the newer request.
- **Admin Pause is hidden for an active program with no geo, even if it is out of budget.** Before, such a program showed Budget Reached and could be paused.
- **Overlap with ISTL-7791.** ISTL-7791 changes the budget branch of `deriveAutomatchStatus()`. Merge order matters only textually: this ticket's branch is a separate check placed above the budget branches.
- **No feature flag.**

## How to verify
Use `dev` as a wholesaler with at least one active program and one draft. Keep the browser network panel open.
1. **Guard, active.** Open an active program → Edit → Target Area. Uncheck its counties until one is left, then uncheck the last one. Expected: no `PATCH /api/subscriptions/<id>` for the last one, the *this program is active* error under the picker, and the box checked again. Pick a county in another state: a PATCH is sent with both states and the error is gone.
2. **Guard, paused with a resume date.** Pause a program with the *temporarily* option (it gets a resume date), then repeat step 1. Expected: no PATCH, the *scheduled to resume* error, box checked again. Resume the program afterwards.
3. **Draft.** On a draft, click *Unselect all* for a state. Expected: a PATCH with `states: []` and no error.
4. **ZIP field.** On an active program in ZIP mode with exactly one ZIP and no states, remove the ZIP chip. Expected: one `PATCH {zips: []}` answered `400` with `type: target_area_required`, and the chip back in the field. Reload: the ZIP is still saved.
5. **Analytics.** In the console, watch `window.dataLayer` for entries with `event_name: geo_settings_states_saved`. On an active one-state program, click Remove on the state in the summary panel: `400`, the state stays, no new entry. On an active two-state program, Remove one state: `200`, exactly one new entry with the remaining state.
6. **No saved filters.** With an account that owns a saved LeadFeed filter, open any program's Target Area step. Expected: no *Saved LeadFeed filters* block and no `GET /api/user_filters/user`.
7. **Card.** An active program needs empty `states`, `zips` and `top_cities`. The backend now refuses to create one through the editor, so override the `GET /api/subscriptions/all` response in the browser. Expected: Action Required, *No target area selected*, and **Add target area**, which lands on the Target Area step. A program with `stripe_card_error: true` still shows Fix Payment.
8. **Regression.** Programs with a usable geo show the same status as before; picking counties on an active program still saves and Continue still works.

9. **Card GEO column (PR #947).** Override `GET /api/subscriptions/all` with active programs whose geo is `states: [""]`, `zips: ["  "]`, counties only, and `zips: ["90001", "  "]`. Expected: a dash and the banner for the first three, *1 Zip* and Active for the last.
10. **Blank ZIP in the editor (PR #947).** Override `GET /api/subscriptions/id/<id>` with `active_zips: true, zips: ["90001", "  "]`. Expected: one chip (90001) in the ZIP field and the summary; adding 85002 sends `zips: ["90001", "85002"]`.
11. **Admin toggle (PR #947).** As an admin, open a program's settings from the list, turn Active zips on for an active program without ZIP codes and save. Expected: one PATCH answered `400 target_area_required`, the info dialog, no loader, the toggle off again.
12. **Sources (PR #947).** Throttle the network, click an unticked source on the Lead parameters step. Expected: ticked at once; a refused PATCH unticks it.

The full unit suite passes (1175/1175). PR #947 adds unit coverage for the card counter, the ZIP field and summary with blank entries, the Target Area Continue rule, the admin form under an OnPush host, the program view and the Sources optimistic state (including the guest path).

## Context for whoever picks this up next
- **Usable-geo rule:** `src/app/shared/utils/automatch-geo.ts:19` (`hasUsableGeo`). It must stay identical to the BE `AutobuyUtils.hasUsableGeoValues`. If the backend rule changes, change this file and its spec together.
- **Status:** `src/app/shared/utils/automatch-status.ts:17` (`deriveActionRequiredReason`, order: payment-error → disabled → no-target-area) and `:26` (`deriveAutomatchStatus`). Card texts per reason are in `automatch-program-card.component.ts`.
- **Guard:** `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:764` (`updateTargetArea`, returns `false` when refused). Live = `sub.active || !!sub.autorestart` (`:768`), read from the stored subscription, not a form value. Messages: `enums/auto-match-subscription-errors.ts` (`activeProgramNeedsTargetArea`, `scheduledProgramNeedsTargetArea`), worded exactly like the backend's 400.
- **Analytics:** `auto-match-subscription.store.ts:360` (guest draft merge) and `:381` (after a 200) are the only places `geoSaved` is called. Do not add it back in a component.
- **ZIP snap-back:** `components/auto-match-subscription-zips/auto-match-subscription-zips.component.ts:23-29`. `storedZips` must stay a `computed` with a shared empty constant: an inline `?? []` is a new reference on every read and would reset the field mid-typing on programs without `zips`. The chip input re-syncs by reference, so the snap-back returns a copy of the stored list.
- **Picker resync after a refusal:** `auto-match-subscription-target-area.component.ts` calls `resyncFromStored()` on the states/counties component, which keeps optimistic local signals that only re-sync when its inputs change. A refused save never changes the inputs, so without this call the picker shows a selection the backend does not have.
- **Checkbox trap:** `auto-match-subscription-checkbox.component.ts:19-22`. A refused change leaves the bound `checked` value unchanged, so Angular never rewrites the native input the click already toggled. `onChange` therefore writes `input.checked = this.checked()` explicitly. Do not remove it.
- **Sources optimistic state:** `auto-match-subscription-sources.component.ts`. `optimisticSources` is a `linkedSignal` on `store.isLoading` (null whenever loading ends); `shownSources` reads it on every evaluation but shows it only while `isLoading()` is true. Both halves matter: without the read, the linked signal misses the end of a request and serves a stale set on the next one; without the `isLoading()` gate, a guest (no request, `isLoading` never changes) would see the click's set forever. `toggleSource` computes from `shownSources()`, not from the store. No `effect()` that writes the signal.
- **Usable-geo display:** the card counter, the ZIP field, the editor summary and the program view all read `usableGeoValues` (`automatch-geo.ts:6`). A new place that shows geo should do the same.
- **Admin form loader:** `subscription2-admin.component.ts` `formLoad` is a signal because the form is hosted under OnPush (list dialog, wizard). A plain field set in a subscription callback leaves the loader on screen.
- **Backend refusal:** `ispeedtolead-be/modules/autobuy/autobuy.controller.js` (`update`), `400 { message, type: target_area_required }`. The store shows `message` as the step error.
- **Saved LeadFeed filters:** deliberately absent from the AutoMatch wizard. Do not bring back a filters block or a `user_filters` loader in the wizard store.
- **Deep link:** `auto-match-list.component.ts:233` → `navigateToEditStep(program, 'target-area')`. The editor maps `step=target-area` in `auto-match-subscription.component.ts:152`.
- **Out of scope, still open:** routing the summary panel and the ZIP field through `updateTargetArea` (a refusal without a round trip); automatically deactivating programs that already have no geo; the mobile app's handling of the 400.

## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts:42` — `AutoMatchSubscriptionTargetAreaComponent` (`app-auto-match-subscription-target-area`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts:47` — `AutomatchProgramCardComponent` (`app-automatch-program-card`) · shown on `/auto-match`, `/subscriptions`
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-zips/auto-match-subscription-zips.component.ts:19` — `AutoMatchSubscriptionZipsComponent` (`app-auto-match-subscription-zips`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:48` — `Subscription2AdminComponent` (`app-subscription2-admin`) · shown on `/auto-match-signup`, `/auto-match/:id`, `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:23` — `AutoMatchSubscriptionSourcesComponent` (`app-auto-match-subscription-sources`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-states-counties/auto-match-subscription-states-counties.component.ts:46` — `AutoMatchSubscriptionStatesCountiesComponent` (`app-auto-match-subscription-states-counties`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary.component.ts:27` — `AutoMatchSubscriptionSummaryComponent` (`app-auto-match-subscription-summary`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-checkbox/auto-match-subscription-checkbox.component.ts:12` — `AutoMatchSubscriptionCheckboxComponent` (`app-auto-match-subscription-checkbox`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary-geo/auto-match-subscription-summary-geo.component.ts:31` — `AutoMatchSubscriptionSummaryGeoComponent` (`app-auto-match-subscription-summary-geo`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-list/auto-match-list.component.ts:62` — `AutoMatchListComponent` (`app-auto-match-list`) · shown on `/auto-match`, `/subscriptions`
- `src/app/pages/subscription2/subscription2-view/subscription2-view.component.ts:45` — `Subscription2ViewComponent` (`app-subscription2-view`) · shown on `/auto-match-signup`, `/auto-match/:id`, `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/pages/auto-match-subscription/auto-match-subscription.component.ts:77` — `AutoMatchSubscriptionComponent` (`app-auto-match-subscription`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:96` — `GUEST_DRAFT_ID`
- `src/app/pages/auto-match-list/auto-match-list.store.ts:95` — `AutoMatchListStore`
- `src/app/shared/utils/automatch-geo.ts:6` — `usableGeoValues`
- _+3 more changed source files — see Files changed_

## Files changed
- **Added (12):** `automatch-program-card.component.spec.ts`, `auto-match-subscription-sources.component.spec.ts`, `auto-match-subscription-states-counties.component.spec.ts`, `auto-match-subscription-summary-geo.component.spec.ts`, `auto-match-subscription-summary.component.spec.ts`, `auto-match-subscription-zips.component.spec.ts`, `auto-match-subscription-target-area.component.spec.ts`, `subscription2-admin.component.spec.ts`, `subscription2-view.component.spec.ts`, `automatch-geo.spec.ts`, `automatch-geo.ts`, `automatch-status.spec.ts`
- **Modified (31):** `auto-match-list.component.html`, `auto-match-list.component.ts`, `auto-match-list.store.ts`, `automatch-program-card.component.html`, `automatch-program-card.component.ts`, `auto-match-subscription.component.spec.ts`, `auto-match-subscription.component.ts`, `auto-match-subscription.store.spec.ts`, `auto-match-subscription.store.ts`, `auto-match-subscription-checkbox.component.html`, `auto-match-subscription-checkbox.component.ts`, `auto-match-subscription-sources.component.html` _+19 more_

<details><summary>diffstat</summary>

```
 .../automatch-program-card.component.spec.ts       | 310 +++++++++++++++++++++
 .../automatch-program-card.component.ts            |  49 +++-
 .../auto-match-subscription.component.spec.ts      |   9 +-
 .../auto-match-subscription.component.ts           |   2 +
 .../auto-match-subscription.store.spec.ts          | 281 ++++++++++++++++++-
 .../auto-match-subscription.store.ts               |  53 +++-
 ...auto-match-subscription-checkbox.component.html |   2 +-
 .../auto-match-subscription-checkbox.component.ts  |   7 +
 .../auto-match-subscription-sources.component.html |   4 +-
 ...to-match-subscription-sources.component.spec.ts | 214 ++++++++++++++
 .../auto-match-subscription-sources.component.ts   |  15 +-
 ...-subscription-states-counties.component.spec.ts | 100 +++++++
 ...match-subscription-states-counties.component.ts |  11 +-
 ...o-match-subscription-summary-geo.component.html |   2 +
 ...atch-subscription-summary-geo.component.spec.ts | 212 ++++++++++++++
 ...uto-match-subscription-summary-geo.component.ts |   7 +-
 .../auto-match-subscription-summary.component.html |   6 +-
 ...to-match-subscription-summary.component.spec.ts | 115 ++++++++
 .../auto-match-subscription-summary.component.ts   |  10 +
 .../auto-match-subscription-zips.component.html    |   1 +
 .../auto-match-subscription-zips.component.spec.ts | 230 +++++++++++++++
 .../auto-match-subscription-zips.component.ts      |  33 +--
 .../enums/auto-match-subscription-errors.ts        |   4 +
 .../enums/auto-match-subscription-steps.ts         |   3 +
 .../features/LEAD-PARAMS-LOGIC.md                  |   3 +-
 ...o-match-subscription-target-area.component.html |  31 +--
 ...o-match-subscription-target-area.component.scss |  43 +--
 ...atch-subscription-target-area.component.spec.ts | 127 +++++++++
 ...uto-match-subscription-target-area.component.ts |  97 +------
 .../subscription2-admin.component.html             |  17 +-
 .../subscription2-admin.component.spec.ts          | 286 +++++++++++++++++++
 .../subscription2-admin.component.ts               |  18 +-
 .../subscription2-view.component.html              |   8 +-
 .../subscription2-view.component.spec.ts           | 107 +++++++
 .../subscription2-view.component.ts                |   3 +
 src/app/shared/utils/automatch-geo.spec.ts         |  74 +++++
 src/app/shared/utils/automatch-geo.ts              |  28 ++
 src/app/shared/utils/automatch-status.spec.ts      | 114 ++++++++
 src/app/shared/utils/automatch-status.ts           |  25 +-
 43 files changed, 2453 insertions(+), 248 deletions(-)
```
</details>
