# ISTL-7793 — AutoMatch: active programs can lose their target area and look "Cancelled"

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-09** · PR [#906](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/906) → `dev` · branch `feature/ISTL-7793-automatch-active-programs-can-lose` · commit `f247812a2`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.
>
> **Changed on 2026-10-09:** the saved LeadFeed filters block is no longer part of this ticket. The
> earlier version of this PR re-enabled it on the Target Area step; it is now removed, together with
> its commented-out markup and the code behind it. Everything else is unchanged.

## What changed
An active AutoMatch program could end up with no target area: unchecking the last state or county in the editor autosaved an empty selection, the program stopped receiving leads, and the list card fell through to **Cancelled**. Production had 26 such programs, 22 of them cleared by their owners in the editor.

Two changes:
- **Editor guard.** On an active program, a Target Area change that would leave no usable states or ZIP codes is not saved. The step shows *Select at least one state or ZIP code — this program is active and can't receive leads without a target area.*, the stored geo stays as it was, and the picker snaps back to the stored selection. Drafts (inactive programs) save an empty selection as before.
- **Card status.** An active program without a usable target area now shows **Action Required**, the issue title *No target area selected*, the body *This program can't receive leads until you select states or ZIP codes.*, and an **Add target area** button that opens the editor directly on the Target Area step (`?step=target-area&edit=true`).

The Target Area step itself has no saved LeadFeed filters block, as on `main`. The commented-out block and its unused code were deleted.

## Why it was built this way
- **One definition of a usable target area, copied from the backend.** The FE rule mirrors `AutobuyUtils.hasUsableGeoValues` / `activeGeoRule` (`ispeedtolead-be/modules/autobuy/autobuy.utils.js:77-121`): at least one non-blank state or ZIP, or `top_cities > 0`. Counties alone do not count, and blank or whitespace-padded entries do not count. If the FE had its own looser rule, a program the matcher ignores could still look healthy on the card. The same helper also replaces the inline geo check in the editor's `isSubscriptionActive`, so the card, the editor and the matcher agree.
- **The no-target-area status ranks above Budget Reached.** It sits after the payment-error and disabled reasons, but before the budget branches. A program with no geo gets no leads whatever its balance, so adding funds would not fix it. Ranking it above the budget branches also means the ISTL-7791 change to the budget branch does not have to be ordered against this one. As with any Action Required status, the admin Pause control is hidden for these programs.
- **The guard lives in the editor store (`updateTargetArea`), not in the step component.** Any control that changes the target area can call it and get the same refusal, so the summary panel and the ZIP field can be routed through it later without a second copy of the rule.
- **Only the Target Area picker is guarded.** The remove buttons in the summary panel and the ZIP-code field were deliberately left out of scope to keep the ticket to its two changes. They can still empty an active program's geo (see Risk). Routing them through `updateTargetArea` later is a small change.
- **The saved LeadFeed filters code was deleted, not re-commented.** The block is not part of the Target Area step. Leaving it commented out with its loader state and click handler alive made it look like an unfinished feature, which is how it got re-enabled in the first version of this PR. The wizard no longer requests `GET /user_filters/user`.
- **Inactive programs with blank-only geo now show as incomplete (Draft) instead of Cancelled.** This follows from using the single rule: the old inline check counted `['']` as geo.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — `PATCH /api/subscriptions/:id` (`modules/autobuy/autobuy.controller.js:746`, `update`) should refuse, with a 400 and a typed error, any update that leaves an `active: true` program without usable geo per `AutobuyUtils.activeGeoRule` (`autobuy.utils.js:116`) — i.e. the stored program merged with the body has no usable `zips`, no usable `states` and no `top_cities > 0`. Today the handler accepts it. The FE guard covers only the Target Area picker; the summary-panel remove buttons, the ZIP field and any direct API call can still empty an active program, which then receives no leads.

## Behaviour for the user
- **Active program, Target Area step.** If you uncheck the last county or state, nothing is saved, the error above appears under the picker (announced to screen readers via `role="alert"`), and the checkbox goes back to checked. If you then pick something in another state, it saves together with the existing selection, and the error clears.
- **Draft program.** Behaviour is unchanged: clearing the selection saves an empty target area.
- **List card for an active program with no states, no ZIP codes and no top cities.** The card shows Action Required with an Add target area button. A program with counties only, or with only blank values, is treated the same way.
- **Programs with a usable target area.** The card shows Active, Budget Low, Budget Reached, Paused, Draft or Cancelled exactly as before.
- **Payment declined.** The card still shows its own title and the Fix Payment button, which opens the Payment Method step. Payment error outranks a missing target area.

## Visual changes
- **Program card, Action Required state.** New issue title and body texts, and an **Add target area** button in the same slot and style as **Fix Payment**: 32px high, red fill, right-aligned in the actions row, so there is no layout shift between the two states. There is no mockup; this reuses the existing card styles.
- **Target Area step error.** The existing step-error component shows the new message.
- **Target Area step layout.** Unchanged from `main`: the heading and subtitle, then the States/Counties picker. No saved-filters block.

## Risk & regressions
- **The guard is not complete.** The summary-panel remove buttons and the ZIP-code field can still save an empty target area on an active program, and nothing on the backend refuses it yet (BE-1). Programs emptied that way will at least show Action Required now instead of Cancelled.
- **Shared checkbox in the editor.** `auto-match-subscription-checkbox` now resets the native input to the bound value on click. The Sources and Lead parameters steps use it too. When you click there, the box flips back for the duration of the save request and then flips forward. The end state is correct, and a failed save now leaves the box correct as well.
- **Admin Pause is hidden for an active program with no geo, even if it is out of budget.** Before, such a program showed Budget Reached and could be paused.
- **Overlap with ISTL-7791.** ISTL-7791 changes the budget branch of `deriveAutomatchStatus()`. Merge order matters only textually: this ticket's branch is a separate check placed above the budget branches.
- **No feature flag.**

## How to verify
Use `dev` as a wholesaler with at least one active program and one draft.
1. **Guard.** Open an active program → Edit → Target Area. Uncheck its counties until one is left, then uncheck the last one. Expected: no `PATCH /api/subscriptions/<id>` request for the last one, the error text under the picker, and the box checked again. Pick a county in another state: a PATCH is sent with both states and the error is gone. Restore the original counties afterwards.
2. **Draft.** On a draft, click *Unselect all* for a state. Expected: a PATCH with `states: []` and no error. Click *Select all* to restore it.
3. **No saved filters.** With an account that owns at least one saved LeadFeed filter, open any program's Target Area step. Expected: no *Saved LeadFeed filters* block and no `GET /api/user_filters/user` request.
4. **Card.** An active program needs empty `states`, `zips` and `top_cities`. There are none on dev, so create one with the summary-panel remove button, or override the `GET /api/subscriptions/all` response in the browser. Expected: Action Required, *No target area selected*, and **Add target area**, which lands on the Target Area step with no autosave dialog. A program with `stripe_card_error: true` still shows Fix Payment, which lands on Payment Method.
5. **Regression.** Programs with a usable geo show the same status as before.

The full unit suite passes (1113/1113). New unit coverage includes the geo rule, the status ranking, the card states, the store guard and the picker resync after a refusal.

## Context for whoever picks this up next
- **Usable-geo rule:** `src/app/shared/utils/automatch-geo.ts:19` (`hasUsableGeo`). It must stay identical to the BE `AutobuyUtils.hasUsableGeoValues`. If the backend rule changes, change this file and its spec together.
- **Status:** `src/app/shared/utils/automatch-status.ts:17` (`deriveActionRequiredReason`, order: payment-error → disabled → no-target-area) and `:26` (`deriveAutomatchStatus`). Card texts per reason are in `automatch-program-card.component.ts`.
- **Guard:** `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:756` (`updateTargetArea`, returns `false` when refused). It checks `sub.active` from the stored subscription, not a form value.
- **Picker resync after a refusal:** `auto-match-subscription-target-area.component.ts:91-96` calls `resyncFromStored()` (`auto-match-subscription-states-counties.component.ts:173`). The states/counties component keeps optimistic local signals that only re-sync when its inputs change. A refused save never changes the inputs, so without this call the picker shows a selection the backend does not have, and the next click silently drops the old state.
- **Checkbox trap:** `auto-match-subscription-checkbox.component.ts:19-22`. A refused change leaves the bound `checked` value unchanged, so Angular never rewrites the native input the click already toggled. `onChange` therefore writes `input.checked = this.checked()` explicitly. Do not remove it.
- **Saved LeadFeed filters:** deliberately absent from the AutoMatch wizard. Saving and managing filters stays on LeadFeed; do not bring back a filters block or a `user_filters` loader in the wizard store.
- **Deep link:** `auto-match-list.component.ts:233` → `navigateToEditStep(program, 'target-area')`. The editor maps `step=target-area` in `auto-match-subscription.component.ts:152`.
- **Out of scope, still open:** the summary-panel `removeState`/`removeCounty` and the ZIP field bypass the guard. Backend validation (BE-1) and automatically deactivating programs with no geo were also out of scope for this ticket.

## Files changed
- **Added (5):** `automatch-program-card.component.spec.ts`, `auto-match-subscription-states-counties.component.spec.ts`, `automatch-geo.spec.ts`, `automatch-geo.ts`, `automatch-status.spec.ts`
- **Modified (19):** `auto-match-list.component.html`, `auto-match-list.component.ts`, `auto-match-list.store.ts`, `automatch-program-card.component.html`, `automatch-program-card.component.ts`, `auto-match-subscription.component.spec.ts`, `auto-match-subscription.component.ts`, `auto-match-subscription.store.spec.ts`, `auto-match-subscription.store.ts`, `auto-match-subscription-checkbox.component.html`, `auto-match-subscription-checkbox.component.ts`, `auto-match-subscription-states-counties.component.ts` _+7 more_

<details><summary>diffstat</summary>

```
 .../auto-match-list/auto-match-list.component.html |   1 +
 .../auto-match-list/auto-match-list.component.ts   |   4 +
 .../pages/auto-match-list/auto-match-list.store.ts |   3 +-
 .../automatch-program-card.component.html          |  24 ++-
 .../automatch-program-card.component.spec.ts       | 199 +++++++++++++++++++++
 .../automatch-program-card.component.ts            |  39 +++-
 .../auto-match-subscription.component.spec.ts      |   9 +-
 .../auto-match-subscription.component.ts           |   2 +
 .../auto-match-subscription.store.spec.ts          | 111 ++++++++++++
 .../auto-match-subscription.store.ts               |  40 ++++-
 ...auto-match-subscription-checkbox.component.html |   2 +-
 .../auto-match-subscription-checkbox.component.ts  |   7 +
 ...-subscription-states-counties.component.spec.ts | 100 +++++++++++
 ...match-subscription-states-counties.component.ts |  11 +-
 .../enums/auto-match-subscription-errors.ts        |   2 +
 .../enums/auto-match-subscription-steps.ts         |   3 +
 .../features/LEAD-PARAMS-LOGIC.md                  |   3 +-
 ...o-match-subscription-target-area.component.html |  31 +---
 ...o-match-subscription-target-area.component.scss |  43 +----
 ...uto-match-subscription-target-area.component.ts |  87 +--------
 src/app/shared/utils/automatch-geo.spec.ts         |  74 ++++++++
 src/app/shared/utils/automatch-geo.ts              |  28 +++
 src/app/shared/utils/automatch-status.spec.ts      | 114 ++++++++++++
 src/app/shared/utils/automatch-status.ts           |  25 ++-
 24 files changed, 780 insertions(+), 182 deletions(-)
```
</details>
