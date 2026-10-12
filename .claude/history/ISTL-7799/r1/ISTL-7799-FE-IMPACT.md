# ISTL-7799 — Wrong error message shown on Target Area step when saving subscription

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-09** · PR [#911](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/911) → `dev` · branch `feature/ISTL-7799-wrong-error-message-shown-target` · commit `dfaaa4342`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
On the AutoMatch wizard's Target Area step, a county selection that the backend refused to save was silently lost, and Continue then showed «Select at least one county» even though counties were visibly checked. The real case: a program whose owner account was removed — the backend answers the save with 422 `Automatch owner was removed`.

Now a refused save shows the backend's own message (or «Failed to update subscription» when the response carries none) in the step's existing error slot under the picker and in the footer bar next to Continue. Continue keeps that message instead of replacing it with the county validation text, and the next save clears it.

Correction to the ticket text: the failing request is not `POST /api/subscriptions`. It is the county autosave `PATCH /api/subscriptions/<id>` that fires on every county click; the owner check lives only on that handler.

## Why it was built this way
- **The fix is in the wizard store, not only in the Target Area component.** The store's `updateSubscription` used to keep the failure only in its `error` field, which no step except Payment reads. Mirroring it into the step error makes it appear both under the picker and in the footer bar next to Continue (that bar reads only the step error). A Target-Area-only fix would have shown it under the picker but not next to Continue. Side effect, intended: a refused autosave on Price & Budget, ZIPs and the other steps now shows its message too instead of failing silently.
- **The mirrored message is cleared when the next save starts — only if it is still the store's own message.** Clearing on every save start would wipe validation texts set by the steps themselves (e.g. a Price & Budget Continue validation). Comparing the step error with the store's last save error keeps those texts and drops only the stale save failure.
- **Continue prefers the save error only when the stored program has no counties (or no ZIPs in ZIP mode).** A blanket «any store error blocks Continue» would also block Continue on a program with a valid target area because of an unrelated earlier launch failure.
- **The message text is the backend's, as is.** No FE copy was added; the existing generic fallback is reused when the response has no `message`.
- **No backend change.** The backend already returns the precise reason. Deleting a user's programs together with the account was discussed and rejected (it would erase history); on dev, programs without an owner exist because records are deleted without a cascade, and on production a user can delete their own account, so the case is real there too.
- **`role="alert"` and `data-testid="automatch-step-error"` on the Target Area step error** — the same markup the step already has on `dev` from ISTL-7793, so the merge is identical on both sides and screen readers announce the error.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Target Area, program whose save is refused (e.g. owner removed): checking a county shows «Automatch owner was removed» under the picker and in the footer bar; Continue keeps the user on the step with that message; «Select at least one county» is not shown.
- A refused save with no message in the response shows «Failed to update subscription».
- Normal programs: no change — with no counties selected, Continue still shows «Select at least one county» / «Enter at least one ZIP code».
- Any wizard step: a refused autosave now shows its message; the next successful save clears it; moving to another step clears it as before.
- Known and unchanged: after a refused save the county stays visually checked in the picker although it was not saved; the message now tells the user why.

## Visual changes
None — the existing step-error component is reused; no layout or style change.

## Risk & regressions
- Blast radius: the wizard store's `updateSubscription` error and start paths (every wizard autosave) and the Target Area Continue check. No feature flag.
- New visible errors on other steps: autosave failures that used to be silent now show «Failed to update subscription» or the backend message until the next save or step change.
- If the always-mounted (hidden) Price & Budget step's default-budget save fails while the user is still on Target Area with no counties, Continue shows that save error instead of «Select at least one county»; the first county click clears it. Accepted: a save really failed.
- Merge into `dev`: `auto-match-subscription.store.spec.ts` conflicts at the end of the file with ISTL-7793 (both append a test block) — keep both blocks. The other hunks do not overlap.

## How to verify
On `dev`, as a wholesaler with an AutoMatch program:
1. Reproduce the refused save. The direct way is a program whose owner user no longer exists (not reachable from a normal login); otherwise intercept `PATCH /api/subscriptions/<id>` in DevTools (request blocking / override) to return `422 {"message":"Automatch owner was removed"}`.
2. Open the program's Target Area step on a draft with no counties, pick a state and check a county → the message appears under the picker and in the footer bar.
3. Click Continue → still on Target Area, same message, no «Select at least one county».
4. Remove the override, check the county again → the save succeeds and the message disappears; Continue proceeds.
5. Regression: a normal draft with no counties → Continue shows «Select at least one county».
Unit suite: 1081/1081 green, including the new store and Target Area component specs.

## Context for whoever picks this up next
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:327` — `updateSubscription` (`switchMap`, so a newer save cancels an in-flight one without an error); `:370-376` clears the step error at request start only when it equals `error()`; `:399` mirrors the failure into `currentStepErrorMessage`.
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts:191` — `onNextStep` is a pure client check (no request); `:197` / `:203` prefer `store.error()` over the ZIP / county validation text when the stored geo is empty. `:113` `onGeoChanged` is where a county click becomes the autosave PATCH.
- `.../auto-match-subscription-target-area.component.html:56` — the step-error host with `role="alert"`.
- Invariant: `currentStepErrorMessage` is the single slot both the in-step error and the footer bar read; step navigation (`with-step-navigation.feature.ts`) clears it.
- Backend: `ispeedtolead-be/modules/autobuy/autobuy.routes.js:881` `PATCH /:id` → `autobuy.controller.js:761-762` returns 422 `Automatch owner was removed` when the program's user is missing. The create (`POST`) handler has no such check.
- Traps: the wizard loads a draft via `GET /api/subscriptions/id/<id>` (not `/api/subscriptions/<id>`); all four step components stay mounted and are only hidden, so a hidden step's effects (e.g. the default-budget save) run while another step is shown; the county picker updates its checked state optimistically before the save answers.

## Files changed
- **Added (1):** `auto-match-subscription-target-area.component.spec.ts`
- **Modified (4):** `auto-match-subscription.store.spec.ts`, `auto-match-subscription.store.ts`, `auto-match-subscription-target-area.component.html`, `auto-match-subscription-target-area.component.ts`

<details><summary>diffstat</summary>

```
 .../auto-match-subscription.store.spec.ts          | 101 ++++++++
 .../auto-match-subscription.store.ts               |  15 +-
 ...o-match-subscription-target-area.component.html |   2 +-
 ...atch-subscription-target-area.component.spec.ts | 261 +++++++++++++++++++++
 ...uto-match-subscription-target-area.component.ts |   4 +-
 5 files changed, 378 insertions(+), 5 deletions(-)
```
</details>
