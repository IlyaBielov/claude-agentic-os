# Capability: AutoMatch Setup Wizard
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Launch exit never renders the legacy FPM view
The AutoMatch setup wizard SHALL, after a successful non-guest, non-coupon-club "Save and launch",
navigate to the AutoMatch programs list without rendering the legacy FPM active view
(`subscription2-view`) at any point; while that navigation is in flight it SHALL render the wizard's
loading skeleton and SHALL NOT report a dashboard analytics view.

#### Scenario: Successful launch enters the leaving state
- Given a non-guest wizard editing a loaded, inactive subscription
- When the activation update succeeds (subscription becomes active and `justActivated` fires)
- Then `isLeavingAfterLaunch` is true, `showActiveView()` returns false and `showSkeleton()` returns
  true, even though the subscription is now fully configured and editing has been released

#### Scenario: Legacy view is absent from the DOM during the exit
- Given the same successful launch, with the router's navigation still unsettled
- When change detection runs
- Then `app-subscription2-view` is not in the DOM and the wizard skeleton is

#### Scenario: Exactly one navigation to the programs list
- Given the same successful launch
- When the `justActivated` effect settles
- Then `router.navigate(['/auto-match'])` was called exactly once

#### Scenario: No dashboard analytics during the exit
- Given the same successful launch
- When the exit window elapses before navigation settles
- Then the analytics service's dashboard-view event is never fired

#### Scenario: No legacy frame is painted at runtime
- Given step 04 (Payment Method) with a saved card selected on a dev wholesaler account
- When the user clicks "Save and launch AutoMatch"
- Then the screen goes wizard → wizard skeleton → "My AutoMatch Programs" (skeleton, then populated),
  and no frame shows the old FPM screen ("Active AutoMatch …", "Pause AutoMatch"/"Edit properties",
  budget chips)

_Provenance:_ ISTL-7520 · `auto-match-subscription.component.spec.ts` · unit; the no-legacy-frame paint also verify (ticket video `32840`, frames 73–86)

### Requirement: Failed list navigation releases the leaving state only when nothing else is navigating
If the post-launch navigation to the programs list does not complete — the router reports it
unsuccessful (the promise resolves `false`) **or** the navigation fails outright (the promise
**rejects**, e.g. a lazy-chunk load failure) — **and no other navigation is in flight**, the wizard
SHALL clear the leaving state so the page does not dead-end on the skeleton. While another navigation
IS in flight (the original was merely superseded or aborted), the wizard SHALL KEEP the leaving state,
so the legacy view is never repainted mid-transition. The release SHALL NOT be one-shot: if the
navigation that superseded ours also fails while the wizard is still mounted, the leaving state SHALL
still be cleared.

#### Scenario: Cancelled navigation restores normal view selection
- Given a successful launch whose `router.navigate` promise resolves `false`, with no other navigation in flight
- When the promise settles
- Then `isLeavingAfterLaunch` is false and the view renders per the normal `showActiveView()` rules again

#### Scenario: Rejected navigation restores normal view selection
- Given a successful launch whose `router.navigate` promise **rejects** (a lazy-chunk load failure)
- When the rejection settles
- Then `isLeavingAfterLaunch` is false, `showActiveView()` is true and `showSkeleton()` is false — the
  user is not stranded on the skeleton, and no unhandled rejection escapes

#### Scenario: Superseded navigation keeps the leaving state
- Given a successful launch whose navigation is superseded by another navigation that is still in flight
- When the original promise resolves `false`
- Then `isLeavingAfterLaunch` stays true, `showActiveView()` stays false and `app-subscription2-view`
  is still absent from the DOM

#### Scenario: A superseding navigation that also fails still releases the leaving state
- Given a launch whose navigation was superseded, and the superseding navigation then terminates
  (end, cancel or error) while the wizard is still mounted
- When that terminal router event arrives with no navigation left in flight
- Then `isLeavingAfterLaunch` is false, so the wizard cannot dead-end on a permanent skeleton

_Provenance:_ ISTL-7520 · `auto-match-subscription.component.spec.ts` · unit

### Requirement: Coupon-club launch keeps the in-place active view
The wizard SHALL, when a coupon-club subscription is launched, stay on the wizard route and show the
legacy active view in place, without navigating to the programs list.

#### Scenario: Coupon-club launch does not navigate
- Given a wizard whose legacy store reports a coupon-club subscription
- When the activation update succeeds
- Then `router.navigate` is not called, `isLeavingAfterLaunch` stays false, and `showActiveView()`
  returns true (the legacy view renders)

_Provenance:_ ISTL-7520 · `auto-match-subscription.component.spec.ts` · unit

### Requirement: Active program never autosaves an empty target area
The wizard store's `updateTargetArea` SHALL, for an `active: true` subscription, refuse a states/counties change that would leave the program without a usable target area: no update request is sent, the step error reads "Select at least one state or ZIP code — this program is active and can't receive leads without a target area.", and the stored subscription keeps its previous geo. For an inactive subscription it SHALL save as before. A later change that restores a usable geo SHALL clear the error and save.
#### Scenario: Deselecting the last county of an active program is blocked
- Given a loaded subscription `active: true, states: ['AL'], counties: [c1], zips: [], top_cities: null` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then `subscriptionsService.update` is not called, `currentStepErrorMessage()` equals the error text, `subscription().states` is still `['AL']`, and the method returns false
#### Scenario: Draft saves the empty selection as today
- Given the same subscription with `active: false` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then `update` is called once with `[{key:'states', value: []}, {key:'counties', value: []}]`, no step error is set, and the method returns true
#### Scenario: Selecting again clears the error and saves
- Given the blocked state from the first scenario · When `updateTargetArea({ states: ['AL'], countyIds: ['c1'] })` is called · Then `currentStepErrorMessage()` is null and `update` is called with states `['AL']` and counties `['c1']`
#### Scenario: Another usable rule keeps the save allowed
- Given an active subscription with `states: ['AL']` and `top_cities: 50` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then the save is sent (the program still matches by top cities) and no error is set
#### Scenario: Browser — last county unchecked on an active program
- Given `ilya-wholesaler@`'s active program "AutoMatch #6" (AL, one county) opened via Edit, Target Area step · When the user opens AL and unchecks its only county · Then no `PATCH /api/subscriptions/<id>` request is sent, the step error with the exact text is visible under the picker, and a `stl-dev` read-back shows `states: ['AL']` with the county intact; re-checking the county sends the update and the error disappears
#### Scenario: Browser — draft keeps today's autosave
- Given the inactive draft "AutoMatch #3" (AZ, 15 counties) on the Target Area step · When the user clicks the counties "unselect all" for AZ · Then a `PATCH` with `states: []` is sent and no step error appears; "select all" restores the 15 counties
#### Scenario: Refused change puts the picker back to the stored selection
- Given the active program "AutoMatch #6" (AL, Autauga) on the Target Area step · When the user unchecks Autauga and the save is refused · Then the picker shows AL with Autauga checked again, and a following selection in another state is saved together with AL
#### Scenario: Step error is announced
- Given the blocked state in the browser · When the error renders · Then the error container carries `role="alert"` and the accessibility tree exposes the message

_Provenance:_ ISTL-7793 · `auto-match-subscription.store.spec.ts` · unit; ISTL-7793 · `auto-match-subscription-states-counties.component.spec.ts` · unit; ISTL-7793 · `ISTL-7793.spec.ts` · e2e; ISTL-7793 · verify · a11y tree (role=alert)

### Requirement: Wizard treats an active program without usable geo as not fully configured
`isSubscriptionActive` SHALL use the shared usable-geo rule, so an active program with blank-only or counties-only geo opens in the wizard editing view rather than the legacy active view.
#### Scenario: Blank-only states
- Given a loaded subscription `active: true, budget: 500, stripe_card: 'card_1', states: ['']` · When `isSubscriptionActive()` is read · Then false
#### Scenario: Usable geo unchanged
- Given the same with `states: ['AZ']` · When `isSubscriptionActive()` is read · Then true; with `zips: ['85001']` and `states: []` · Then true

_Provenance:_ ISTL-7793 · `auto-match-subscription.store.spec.ts` · unit

### Requirement: Target Area step has no saved-filters block
The Target Area step SHALL NOT render a "Saved LeadFeed filters" block and the wizard SHALL NOT request the user's saved LeadFeed filters (`GET /user_filters/user`), regardless of how many saved filters the account owns.
#### Scenario: Wizard renders the Target Area step without saved filters
- Given `ilya-wholesaler@`, who owns at least one saved LeadFeed filter ("ilya-7573-tmp"), opens the Target Area step of the states-mode program "AutoMatch #6" · When the step has rendered (heading "Set your target area" and the Alabama state button visible) · Then no "Saved LeadFeed filters" text and no `[data-testid=automatch-saved-filters]` element is on the page, and no request to `/api/user_filters/user` was sent since navigation started

_Provenance:_ ISTL-7793 · `ISTL-7793.spec.ts` · e2e

### Requirement: Failed autosave surfaces the backend message as the step error
The wizard store's `updateSubscription` SHALL, when the update request fails, set the current step error to the response's `message`, or to "Failed to update subscription" when the response carries none, so the failure appears in the step's existing error slots (under the picker and in the footer bar next to Continue) instead of being swallowed; the stored subscription SHALL stay as it was before the request.
#### Scenario: Owner-removed PATCH shows the backend message
- Given a loaded subscription `_id: 'sub_1', active: false, states: [], counties: []` · When `updateSubscription({ data: [{ key: 'states', value: ['KY'] }, { key: 'counties', value: ['c1', 'c2'] }] })` is called and the service errors with `{ status: 422, error: { message: 'Automatch owner was removed' } }` · Then `update` was called once with that payload and `'sub_1'`, `currentStepErrorMessage()` and `error()` both equal "Automatch owner was removed", `isLoading()` is false, and `subscription().counties` is still `[]`
#### Scenario: Error without a message falls back to the generic text
- Given the same subscription · When the same update errors with `{ status: 500, error: {} }` · Then `currentStepErrorMessage()` and `error()` both equal "Failed to update subscription"
#### Scenario: Successful save sets no step error
- Given the same subscription · When the same update succeeds with a subscription carrying `counties: ['c1', 'c2']` · Then `currentStepErrorMessage()` is null, `error()` is null and `subscription().counties` equals the response's
#### Scenario: A later successful save clears the stale save error; a validation text survives a save
- Given a failed `updateSubscription` left "Automatch owner was removed" as the step error · When the next `updateSubscription` succeeds · Then `currentStepErrorMessage()` and `error()` are null; and Given a validation text set via `setCurrentStepError` · When an update starts · Then the validation text is unchanged
#### Scenario: Browser — county autosave refused by the backend
- Given `ilya-wholesaler@`'s draft "AutoMatch #7" on the Target Area step, with `GET /api/subscriptions/id/<id>` answered with `states: [], counties: []` and `PATCH /api/subscriptions/<id>` answered `422 {"message":"Automatch owner was removed"}` through `page.route` (no DB write) · When the user opens Alabama and checks Autauga · Then exactly one `PATCH` was sent, `[data-testid=automatch-step-error]` was absent before the click and now reads "Automatch owner was removed", and `getByRole('alert')` exposes that text

_Provenance:_ ISTL-7799 · `auto-match-subscription.store.spec.ts` · unit; ISTL-7799 · `ISTL-7799.spec.ts` · e2e

### Requirement: Continue never replaces a pending save error with the target-area validation text
The Target Area step SHALL, when Continue is requested while the stored subscription has no counties (or no ZIPs in ZIP mode) and the last save request failed, show that save's error message and stay on the step; it SHALL show "Select at least one county" / "Enter at least one ZIP code" only when no save error is pending.
#### Scenario: Continue after a refused save keeps the backend message
- Given the Target Area component mounted on a loaded subscription with `counties: []` whose last `updateSubscription` failed with `{ error: { message: 'Automatch owner was removed' } }` · When `store.requestNextStep()` fires for the Target Area step · Then `currentStepErrorMessage()` is "Automatch owner was removed" (not "Select at least one county"), `currentStep()` is still `TARGET_AREA`, and the step-error element `[data-testid=automatch-step-error]` under the picker renders that text
#### Scenario: Without a pending save error the county validation applies as today
- Given the same component on a loaded subscription with `counties: []` and no failed request · When `store.requestNextStep()` fires · Then `currentStepErrorMessage()` is "Select at least one county" and `currentStep()` is still `TARGET_AREA`
#### Scenario: Browser — Continue after the refused autosave
- Given the browser state of "Browser — county autosave refused by the backend" (same mocks) · When the user clicks Continue · Then `[data-testid=automatch-step-error]` still reads "Automatch owner was removed", the text "Select at least one county" is nowhere on the page, the heading "Set your target area" is still visible, and no further `PATCH` was sent by the click

_Provenance:_ ISTL-7799 · `auto-match-subscription-target-area.component.spec.ts` · unit; ISTL-7799 · `ISTL-7799.spec.ts` · e2e
