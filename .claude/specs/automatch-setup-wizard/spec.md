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
