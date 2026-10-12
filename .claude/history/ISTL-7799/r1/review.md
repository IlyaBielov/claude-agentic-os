## round 1 · 2026-10-09 · single reviewer · bundle FRESH (built 2026-10-09T15:48:38+03:00) · verify PASS 2/2

### Blocking (must fix)
None. No correctness defect in the bug path, no spec tamper, no delta-conformance violation.

### Non-blocking (recorded; fixed only if the gate picks it)
- 🟠 `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:386-392` — the step error stays after a later save succeeds. The failure now writes `currentStepErrorMessage`, but nothing clears it when the next `updateSubscription` succeeds; only Target Area's `onGeoChanged` clears it before each attempt. Callers that don't: price-budget `persistLeadPrice` / `persistBudget` (`price-budget.component.ts:101-116`), zips `onValueChange` (`zips.component.ts:42-47`), weekend, sources, summary-geo, summary-params. Failing input: on Price & Budget a debounced budget PATCH returns 5xx/4xx → "Failed to update subscription" under the fields and in the footer; the user edits again, PATCH 200, the error stays until Continue passes. Same issue, worse attribution: `lead-parameters.component.ts:57-66` PATCHes `include_lead_params` then calls `goToNextStep()` at once, so its failure lands on Price & Budget. Fix: at request start drop only the store's own mirrored message (`ownStepError = currentStepErrorMessage() !== null && currentStepErrorMessage() === error()` → clear it with `error`); validation texts survive. Add a store scenario: fail, then succeed → `currentStepErrorMessage()` null.
- 🟠 `…/auto-match-subscription-target-area.component.ts:197` — ZIP branch changed, no test covers it. Reverting :197 keeps all 12 unit specs green. Fix: component scenario with `active_zips: true, zips: []`, a failed update, `requestNextStep()` → backend text, not "Enter at least one ZIP code".
- 🟡 `…/auto-match-subscription-target-area.component.ts:197,203` — plan Step 2's premise ("geo empty AND error set can only mean the geo save failed") is wrong: all four step components are always mounted (`[class.hidden]`, `auto-match-subscription.component.html:50-70`), so the hidden price-budget default-budget effect (`price-budget.component.ts:186-191`) PATCHes `budget` on load of a `budget: 0` draft. Failing input: blank draft, background budget PATCH fails transiently (500) → "Failed to update subscription" under the picker; Continue without a county keeps that text instead of "Select at least one county". Low impact: a save really failed; the first county click clears it. Fix: accept + correct the wording, or make the guard geo-specific.
- 🟡 `auto-match-subscription.store.ts:386` — `const message = err.error?.message || '…'` is `any` (typescript.md). A non-string `message` would render "a,b" / "[object Object]". Fix: `typeof err.error?.message === 'string' && err.error.message ? … : 'Failed to update subscription'`.
- 🟡 `auto-match-subscription.store.spec.ts:195` — `counties: ['c1', 'c2'] as never`; use typed `ICounty` objects.
- 🟡 `auto-match-subscription-target-area.component.spec.ts:133,142,144-148` — untyped empty fakes (`{}`) instead of `Mocked<Pick<…>>` (matches the existing component spec pattern); same 12-line arrange repeated 3× (`:176-188`, `:197-209`, `:218-230`).
- 🟡 `.claude/e2e/automatch-setup-wizard/ISTL-7799.pending.spec.ts` — `:12` `allowRuntimeFailure` regex too broad (narrow to `/api/subscriptions/${id}$`); `:62` negative `toHaveLength(before)` right after the click with no settle window; `:49` `.first()` on `getByRole('alert')` hides a duplicate — assert `toHaveCount(1)`.

### Pre-existing (not caused by this diff; never blocking)
- 🟣 `price-budget.component.ts:186-191` + `updateSubscription` `switchMap` (`store.ts:329`) — a county click while the default-budget PATCH is in flight cancels it (and vice versa); cancellation emits no error, nothing reported.
- 🟣 `lead-parameters.component.ts:63-70` — `include_lead_params` PATCHed and the step moves on immediately; a failure never blocks, the wizard can finish without those params.
- 🟣 `target-area.component.ts:191-206` — Continue while the geo PATCH is in flight shows "Select at least one county"; the PATCH then succeeds and the stale text stays until the next interaction.
- 🟣 `auto-match-subscription-step-error.component.html` — decorative `<svg>` lacks `aria-hidden="true"`; the footer instance (`summary-preview.html:74`) has no `role="alert"` (plan: out of scope).

### Verified OK
- Bug path: 422 → `error` and `currentStepErrorMessage` same text, `subscription` untouched; `onNextStep` keeps the backend text, step stays TARGET_AREA, rendered in the `role="alert"` host; verify.md 2/2 with red-proof.
- Fallback `||` covers missing and empty message.
- Payment step `displayError` not doubled; `footerErrorMessage` still masks `emailAlreadyExists` on PAYMENT_METHOD.
- Navigation (`setCurrentStep`, `goToNextStep`, `goToPreviousStep`, `navigateToStepWithValidation`) clears the step error — stickiness never crosses a step change.
- Spec tamper: both spec files byte-identical to `specs.red/`; RED reasons were assertions; outbound payload pinned; unhappy path covered.
- Delta conformance: 2 ADDED, no MODIFIED/REMOVED; no undeclared regression of "Active program never autosaves an empty target area".
- Merge with dev (ISTL-7793): template hunk identical; store hunk and `onNextStep` hunk don't overlap; `auto-match-subscription.store.spec.ts` WILL conflict at EOF (both append a describe) — take-both.
- One WHY comment, no ticket key; no SCSS/form changes.

## round 2 · 2026-10-09 · fix delta only (tree 4b811b5 → ebef929) · single reviewer · bundle FRESH · verify PASS 2/2 (e2e)

### Blocking
None.

### Noted (not fix items)
- `auto-match-subscription.store.ts:370-372` — "own error" is keyed on string equality `currentStepErrorMessage() === error()`; a validation text byte-identical to a still-set server message would be cleared. No such overlap found; not reachable in practice.
- `auto-match-subscription-target-area.component.ts:197,203` — Continue copies `error()` into the step error, so it counts as "own" and the next save clears it — intended (the refusal goes away on retry); `onGeoChanged` (`:114`) already nulled it; `onFilterClick` (`:128-176`) now clears it too.
- Untested combination: stale non-null `error()` AND a different validation text → text survives. Logic correct, no spec.
- `auto-match-subscription.store.spec.ts:233-241` "should keep the validation text" passes on the round-1 tree too (guards against a naive clear only); the first new test proves the fix.

### Verified OK
- `spec:216-230` fails without the fix (step error stays 'Failed to update subscription' after the 200).
- switchMap cancellation never reaches the error handler; next start sees null, touches nothing. Guest / no-id paths return EMPTY before the clear.
- Validation texts via `setCurrentStepError` survive unless equal to `error()`; `submitGuestFlow` writes `error: null` so never matches; `activateSubscription` unaffected.
- Signal reads at request start run untracked inside switchMap.
- Scenario `scenarios.md:13` maps 1:1 to the two new tests; store spec 9/9; spec-tamper CLEAN (tests only added).
