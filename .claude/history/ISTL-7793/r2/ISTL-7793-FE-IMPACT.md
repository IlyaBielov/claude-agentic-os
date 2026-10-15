# ISTL-7793 — AutoMatch: active programs can lose their target area and look "Cancelled"

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-14** · PR [#917](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/917) → `dev` (follow-up to [#906](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/906), merged) · branch `feature/ISTL-7793-automatch-active-programs-can-lose` · commit `5bd858865`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.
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

## Visual changes
- **Program card, Action Required state.** New issue title and body texts, and an **Add target area** button in the same slot and style as **Fix Payment**: 32px high, red fill, right-aligned in the actions row, so there is no layout shift between the two states. There is no mockup; this reuses the existing card styles.
- **Target Area step error.** The existing step-error component shows the active or the scheduled-to-resume message.
- **Target Area step layout.** Unchanged from `main`. No saved-filters block.

## Risk & regressions
- **Analytics timing changed.** `geo_settings_states_saved` now fires after the 200 instead of at the click, and no longer fires for refused or cancelled saves. Expect fewer events than before for the same user actions; the event name and fields are unchanged.
- **Any failed save resets the ZIP field.** If an unrelated save fails while the ZIP step is open, the field shows the stored list again. Self-healing: the next accepted save re-syncs it.
- **Merge with ISTL-7799.** Both tickets edit `updateSubscription` in the editor store and its spec. The conflict is in `auto-match-subscription.store.spec.ts` and is resolved in the merge to `dev`.
- **Shared checkbox in the editor.** `auto-match-subscription-checkbox` resets the native input to the bound value on click. The Sources and Lead parameters steps use it too. When you click there, the box flips back for the duration of the save request and then flips forward. The end state is correct, and a failed save leaves the box correct as well.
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

The full unit suite passes (1129/1129). New unit coverage includes the paused-program guard, the ZIP snap-back after a refusal, and the analytics firing only on an accepted save (store, summary panel and ZIP field).

## Context for whoever picks this up next
- **Usable-geo rule:** `src/app/shared/utils/automatch-geo.ts:19` (`hasUsableGeo`). It must stay identical to the BE `AutobuyUtils.hasUsableGeoValues`. If the backend rule changes, change this file and its spec together.
- **Status:** `src/app/shared/utils/automatch-status.ts:17` (`deriveActionRequiredReason`, order: payment-error → disabled → no-target-area) and `:26` (`deriveAutomatchStatus`). Card texts per reason are in `automatch-program-card.component.ts`.
- **Guard:** `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:764` (`updateTargetArea`, returns `false` when refused). Live = `sub.active || !!sub.autorestart` (`:768`), read from the stored subscription, not a form value. Messages: `enums/auto-match-subscription-errors.ts` (`activeProgramNeedsTargetArea`, `scheduledProgramNeedsTargetArea`), worded exactly like the backend's 400.
- **Analytics:** `auto-match-subscription.store.ts:360` (guest draft merge) and `:381` (after a 200) are the only places `geoSaved` is called. Do not add it back in a component.
- **ZIP snap-back:** `components/auto-match-subscription-zips/auto-match-subscription-zips.component.ts:23-29`. `storedZips` must stay a `computed` with a shared empty constant: an inline `?? []` is a new reference on every read and would reset the field mid-typing on programs without `zips`. The chip input re-syncs by reference, so the snap-back returns a copy of the stored list.
- **Picker resync after a refusal:** `auto-match-subscription-target-area.component.ts` calls `resyncFromStored()` on the states/counties component, which keeps optimistic local signals that only re-sync when its inputs change. A refused save never changes the inputs, so without this call the picker shows a selection the backend does not have.
- **Checkbox trap:** `auto-match-subscription-checkbox.component.ts:19-22`. A refused change leaves the bound `checked` value unchanged, so Angular never rewrites the native input the click already toggled. `onChange` therefore writes `input.checked = this.checked()` explicitly. Do not remove it.
- **Backend refusal:** `ispeedtolead-be/modules/autobuy/autobuy.controller.js` (`update`), `400 { message, type: target_area_required }`. The store shows `message` as the step error.
- **Saved LeadFeed filters:** deliberately absent from the AutoMatch wizard. Do not bring back a filters block or a `user_filters` loader in the wizard store.
- **Deep link:** `auto-match-list.component.ts:233` → `navigateToEditStep(program, 'target-area')`. The editor maps `step=target-area` in `auto-match-subscription.component.ts:152`.
- **Out of scope, still open:** routing the summary panel and the ZIP field through `updateTargetArea` (a refusal without a round trip); automatically deactivating programs that already have no geo; the mobile app's handling of the 400.

## Files changed
- **Added (7):** `automatch-program-card.component.spec.ts`, `auto-match-subscription-states-counties.component.spec.ts`, `auto-match-subscription-summary-geo.component.spec.ts`, `auto-match-subscription-zips.component.spec.ts`, `automatch-geo.spec.ts`, `automatch-geo.ts`, `automatch-status.spec.ts`
- **Modified (23):** `auto-match-list.component.html`, `auto-match-list.component.ts`, `auto-match-list.store.ts`, `automatch-program-card.component.html`, `automatch-program-card.component.ts`, `auto-match-subscription.component.spec.ts`, `auto-match-subscription.component.ts`, `auto-match-subscription.store.spec.ts`, `auto-match-subscription.store.ts`, `auto-match-subscription-checkbox.component.html`, `auto-match-subscription-checkbox.component.ts`, `auto-match-subscription-states-counties.component.ts` _+11 more_

<details><summary>diffstat</summary>

```
 .../auto-match-list/auto-match-list.component.html |   1 +
 .../auto-match-list/auto-match-list.component.ts   |   4 +
 .../pages/auto-match-list/auto-match-list.store.ts |   3 +-
 .../automatch-program-card.component.html          |  24 +-
 .../automatch-program-card.component.spec.ts       | 199 +++++++++++++++
 .../automatch-program-card.component.ts            |  39 ++-
 .../auto-match-subscription.component.spec.ts      |   9 +-
 .../auto-match-subscription.component.ts           |   2 +
 .../auto-match-subscription.store.spec.ts          | 281 ++++++++++++++++++++-
 .../auto-match-subscription.store.ts               |  53 +++-
 ...auto-match-subscription-checkbox.component.html |   2 +-
 .../auto-match-subscription-checkbox.component.ts  |   7 +
 ...-subscription-states-counties.component.spec.ts | 100 ++++++++
 ...match-subscription-states-counties.component.ts |  11 +-
 ...o-match-subscription-summary-geo.component.html |   2 +
 ...atch-subscription-summary-geo.component.spec.ts | 169 +++++++++++++
 ...uto-match-subscription-summary-geo.component.ts |   4 -
 .../auto-match-subscription-zips.component.html    |   1 +
 .../auto-match-subscription-zips.component.spec.ts | 146 +++++++++++
 .../auto-match-subscription-zips.component.ts      |  34 +--
 .../enums/auto-match-subscription-errors.ts        |   4 +
 .../enums/auto-match-subscription-steps.ts         |   3 +
 .../features/LEAD-PARAMS-LOGIC.md                  |   3 +-
 ...o-match-subscription-target-area.component.html |  31 +--
 ...o-match-subscription-target-area.component.scss |  43 +---
 ...uto-match-subscription-target-area.component.ts |  91 +------
 src/app/shared/utils/automatch-geo.spec.ts         |  74 ++++++
 src/app/shared/utils/automatch-geo.ts              |  28 ++
 src/app/shared/utils/automatch-status.spec.ts      | 114 +++++++++
 src/app/shared/utils/automatch-status.ts           |  25 +-
 30 files changed, 1293 insertions(+), 214 deletions(-)
```
</details>
