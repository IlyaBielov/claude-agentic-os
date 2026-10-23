# ISTL-7799 — RED baseline

Combined run: `fe-check.sh ISTL-7799 test <2 spec files>` → Test Files 2 failed (2) · Tests 4 failed | 8 passed (12) · 41 s. tsc clean (2 configs, per authors).

## Failed autosave surfaces the backend message as the step error
File: `src/app/pages/auto-match-subscription/auto-match-subscription.store.spec.ts` — new describe `AutoMatchSubscriptionStore — updateSubscription failure surfaces as the step error` (reuses the file's `setup` + fake service; `getById` → `states: [], counties: []`).

| Scenario | Result | Reason |
|---|---|---|
| Owner-removed PATCH shows the backend message | 🔴 RED | `AssertionError: expected null to be 'Automatch owner was removed'` on `currentStepErrorMessage()`; the `update` call-once, `'sub_1'` payload and `error()` assertions before it hold today |
| Error without a message falls back to the generic text | 🔴 RED | `AssertionError: expected null to be 'Failed to update subscription'` on `currentStepErrorMessage()` |
| Successful save sets no step error | 🟢 GREEN (control) | null step error, null `error()`, counties = response `['c1','c2']` |

The 4 pre-existing activation specs in the file stay green.

## Continue never replaces a pending save error with the target-area validation text
File: NEW `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.spec.ts` — real component + real store; typed `Mocked<Pick<…>>` fakes for SubscriptionsService / Router / analytics; picker, zips and next-button children stubbed; section-title, description and step-error real. Failed save driven by `update` → `throwError(HttpErrorResponse 422 {message:'Automatch owner was removed'})`; Continue = `store.requestNextStep()`.

| Scenario | Test | Result | Reason |
|---|---|---|---|
| Continue after a refused save keeps the backend message | should keep the backend message as the step error instead of the county validation text | 🔴 RED | `expected 'Select at least one county' to be 'Automatch owner was removed'` — today `onNextStep` overwrites the pending error |
| 〃 | should render the backend message in the step error under the picker | 🔴 RED | `[data-testid="automatch-step-error"]` absent (`undefined and string` assertion) — plan step 3 adds the hook; component mounts without setup errors |
| 〃 | should stay on the Target Area step | 🟢 GREEN | step-stays half of the scenario; valid before and after |
| Without a pending save error the county validation applies as today | should show the county validation text | 🟢 GREEN (guard) | "Select at least one county" |
| 〃 | should stay on the Target Area step | 🟢 GREEN (guard) | |

## Owed to step 6 (verify·e2e)
- Browser — county autosave refused by the backend
- Browser — Continue after the refused autosave
