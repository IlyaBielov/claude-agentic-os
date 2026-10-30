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
The wizard store's `updateTargetArea` SHALL, for a subscription that is `active: true` OR paused with a resume date (`autorestart` set), refuse a states/counties change that would leave the program without a usable target area: no update request is sent, the stored subscription keeps its previous geo, and the step error reads "Select at least one state or ZIP code — this program is active and can't receive leads without a target area." for an active program or "Select at least one state or ZIP code — this program is scheduled to resume and can't receive leads without a target area." for a paused one (the backend's own wordings). For a subscription that is neither (a draft, or paused with no resume date) it SHALL save as before. A later change that restores a usable geo SHALL clear the error and save.
_Was: the guard applied to `active: true` only; a paused program with a resume date saved an empty geo like a draft (and the resume cron would switch it on without a target area)._
#### Scenario: Deselecting the last county of an active program is blocked
- Given a loaded subscription `active: true, states: ['AL'], counties: [c1], zips: [], top_cities: null` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then `subscriptionsService.update` is not called, `currentStepErrorMessage()` equals the active wording, `subscription().states` is still `['AL']`, and the method returns false
#### Scenario: Deselecting the last county of a paused program with a resume date is blocked
- Given the same subscription with `active: false, autorestart: <future epoch ms>` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then `update` is not called, `currentStepErrorMessage()` equals the scheduled-to-resume wording (not the active one), `subscription().states` is still `['AL']`, and the method returns false
#### Scenario: Paused program without a resume date saves as a draft
- Given the same subscription with `active: false, autorestart: null` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then `update` is called once with `[{key:'states', value: []}, {key:'counties', value: []}]`, no step error is set, and the method returns true
#### Scenario: Draft saves the empty selection as today
- Given the same subscription with `active: false` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then `update` is called once with `[{key:'states', value: []}, {key:'counties', value: []}]`, no step error is set, and the method returns true
#### Scenario: Selecting again clears the error and saves
- Given the blocked state from the first scenario · When `updateTargetArea({ states: ['AL'], countyIds: ['c1'] })` is called · Then `currentStepErrorMessage()` is null and `update` is called with states `['AL']` and counties `['c1']`
#### Scenario: Another usable rule keeps the save allowed
- Given an active subscription with `states: ['AL']` and `top_cities: 50` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then the save is sent (the program still matches by top cities) and no error is set
#### Scenario: Another usable rule keeps the save allowed on a paused program
- Given a paused subscription (`active: false, autorestart: <future>`) with `states: ['AL']` and `zips: ['85001']` · When `updateTargetArea({ states: [], countyIds: [] })` is called · Then the save is sent and no error is set
#### Scenario: Browser: last county unchecked on an active program
- Given `ilya-wholesaler@`'s active program "AutoMatch #6" (AL, one county) opened via Edit, Target Area step · When the user opens AL and unchecks its only county · Then no `PATCH /api/subscriptions/<id>` request is sent, the step error with the exact text is visible under the picker, and a `stl-dev` read-back shows `states: ['AL']` with the county intact; re-checking the county sends the update and the error disappears
#### Scenario: Browser: last county unchecked on a paused program with a resume date
- Given a fresh test user's own program (AL, one county) paused with `autorestart` one week ahead, opened at `/auto-match/<id>?step=target-area&edit=true` · When the user opens AL and unchecks its only county · Then no `PATCH /api/subscriptions/<id>` is sent, `[data-testid=automatch-step-error]` reads the scheduled-to-resume wording, the county checkbox is checked again, and `GET /api/subscriptions/id/<id>` still returns `states: ['AL']` with the county
#### Scenario: Browser: draft keeps today's autosave
- Given the inactive draft "AutoMatch #3" (AZ, 15 counties) on the Target Area step · When the user clicks the counties "unselect all" for AZ · Then a `PATCH` with `states: []` is sent and no step error appears; "select all" restores the 15 counties
#### Scenario: Refused change puts the picker back to the stored selection
- Given the active program "AutoMatch #6" (AL, Autauga) on the Target Area step · When the user unchecks Autauga and the save is refused · Then the picker shows AL with Autauga checked again, and a following selection in another state is saved together with AL
#### Scenario: Step error is announced
- Given the blocked state in the browser · When the error renders · Then the error container carries `role="alert"` and the accessibility tree exposes the message

_Provenance:_ ISTL-7793 · `auto-match-subscription.store.spec.ts` · unit; ISTL-7793 · `auto-match-subscription-states-counties.component.spec.ts` · unit; ISTL-7793 · `ISTL-7793.spec.ts` · e2e; ISTL-7793 · `UI-AUTOMATCH-FLOW-01` · e2e; ISTL-7793 · e2e-todo · /auto-match/<id>?step=target-area&edit=true (paused, resume date); ISTL-7793 · verify · a11y tree (role=alert)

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

### Requirement: ZIP field snaps back to the stored list when the save is refused
The ZIP-codes field SHALL show the usable entries of the subscription's stored ZIP list again when the save it dispatched fails (the store's `error` is set) — never a blank chip, SHALL keep the user's edited list while the request is in flight and when the error is merely cleared at the start of a retry, and SHALL show the saved list after an accepted save; the stored subscription SHALL stay as it was before a refused request; the field SHALL NOT refuse locally — the backend's `target_area_required` is the guard.

_Was: the field showed the subscription's stored ZIP list again as stored (its scenarios used lists without blank entries, so a blank entry would have come back as an empty chip)._

#### Scenario: Refused removal of the last ZIP puts the chip back
- Given a loaded ZIP-mode subscription `_id: 'sub_1', active: true, active_zips: true, zips: ['85001']` rendered in the ZIP field · When the user removes the `85001` chip and the update request fails with `{ status: 400, error: { message: 'Select at least one state or ZIP code — this program is active and can't receive leads without a target area.', type: 'target_area_required' } }` · Then `subscriptionsService.update` was called once with `[{ key: 'zips', value: [] }]` and `'sub_1'`, the field renders exactly one chip `85001` again, `subscription().zips` is still `['85001']`, and `error()` equals the message

#### Scenario: Accepted save keeps the new list
- Given the same subscription · When the user removes the chip and the update succeeds with a subscription whose `zips` is `[]` · Then the field renders no chips, `subscription().zips` is `[]`, and `error()` is null

#### Scenario: A retry after a refusal keeps the typed value while in flight
- Given the refused state of the first scenario (field back on `85001`, `error()` set) · When the user adds `85002` so the field dispatches `['85001', '85002']` and the request is still pending (the store cleared `error` to null) · Then the field still renders `85001` and `85002` (not reset to the stored `['85001']`), and after the request succeeds with `zips: ['85001', '85002']` it still renders both

#### Scenario: Browser: refused ZIP save restores the field
- Given a fresh test user's own ZIP-mode program (`zips: ['85001']`) opened at `/auto-match/<id>?step=target-area&edit=true`, with `PATCH /api/subscriptions/<id>` answered `400 { message, type: 'target_area_required' }` through `page.route` (no DB write) · When the user removes the only ZIP chip · Then exactly one `PATCH` with body `{ "zips": [] }` was sent, the chip `85001` is visible again in `[data-testid=automatch-zips]`, and `GET /api/subscriptions/id/<id>` still returns `zips: ['85001']`

#### Scenario: Відхилене видалення єдиного придатного ZIP поруч із пробільним повертає лише придатний чип
- Given завантажена ZIP-програма `active: true, active_zips: true, zips: ['90001', '  ']` у полі ZIP (один чип `90001`) · When користувач видаляє чип `90001` · Then `update` викликано один раз з `[{ key: 'zips', value: [] }]` і `'sub_1'` (без локальної відмови); When запит падає `400 { message, type: 'target_area_required' }` · Then поле знову показує рівно один чип `90001` (порожнього чипа нема), `subscription().zips` і далі `['90001', '  ']`, `error()` дорівнює повідомленню

_Provenance:_ ISTL-7793 · `auto-match-subscription-zips.component.spec.ts` · unit; ISTL-7793 · e2e-todo · /auto-match/<id>?step=target-area&edit=true (ZIP field, refused save) · ISTL-7793 · `auto-match-subscription-zips.component.spec.ts` · unit · ISTL-7793 · e2e-todo · `tests/ISTL/UI/Auto-Match/auto-match-target-area.spec.ts`

### Requirement: Geo analytics fire only for an accepted save
The wizard SHALL report `geoSaved` (event `geo_settings_states_saved`) exactly once per accepted save that carries a `states` or `counties` key — after the backend's success response, with the saved subscription as payload (for a guest draft, after the local merge) — and SHALL NOT report it when the backend refuses the save, when a save carries no geo key, or from any component before the response.
#### Scenario: Refused geo save reports nothing
- Given a loaded subscription `active: true, states: ['AL', 'AZ']` with one county in each · When `updateSubscription({ data: [{ key: 'states', value: ['AZ'] }, { key: 'counties', value: ['c2'] }] })` is called and the service errors with `{ status: 400, error: { message: '…', type: 'target_area_required' } }` · Then `analytics.geoSaved` was not called, `error()` equals the message, and `subscription().states` is still `['AL', 'AZ']`
#### Scenario: Accepted geo save reports once with the saved subscription
- Given the same subscription · When the same update succeeds with a response `res` carrying `states: ['AZ']` and the populated county `{ _id: 'c2', name: 'Cochise', state_id: 'AZ' }` · Then `analytics.geoSaved` was called exactly once, with `res` (so the event carries `states: ['AZ']`, `counties: ['Cochise']`, `is_active: true`), and only after the response — not at dispatch
#### Scenario: A save without a geo key is not a geo event
- Given the same subscription · When `updateSubscription({ data: [{ key: 'zips', value: ['85001'] }] })` succeeds · Then `analytics.geoSaved` was not called
#### Scenario: Guest draft still reports its local geo save
- Given the store in guest mode (`setIsGuest(true)`) with the guest draft loaded · When `updateSubscription({ data: [{ key: 'states', value: ['AL'] }, { key: 'counties', value: ['c1'] }] })` is called · Then no request is sent, the draft holds the merged geo, and `analytics.geoSaved` was called once with the merged draft
#### Scenario: Summary sheet Remove sends the payload and reports only on success
- Given the summary-geo component mounted on a loaded subscription with counties `c1` (AL) and `c2` (AZ) · When the user clicks Remove on the AL group · Then `update` was called once with `[{ key: 'states', value: ['AZ'] }, { key: 'counties', value: ['c2'] }]`; and When that request fails with a 400 · Then `geoSaved` was not called; and When instead it succeeds · Then `geoSaved` was called exactly once (never twice)
#### Scenario: Summary sheet county × behaves the same
- Given the same component · When the user clicks × on county `c2` (the last of AZ) · Then `update` was called once with `[{ key: 'states', value: ['AL'] }, { key: 'counties', value: ['c1'] }]`, `geoSaved` not called on a 400, called exactly once on success
#### Scenario: Browser: refused Remove leaves no analytics event, accepted Remove leaves one
- Given a fresh test user's own program with two states (AL, AZ, one county each) opened in the editor with the summary sheet showing both groups, `window.dataLayer` present, and `PATCH /api/subscriptions/<id>` answered `400 { message, type: 'target_area_required' }` through `page.route` · When the user clicks `[data-testid=summary-geo-remove-state]` of AZ · Then one `PATCH` was sent and `window.dataLayer` holds no entry with `event_name: 'geo_settings_states_saved'`; and When the route mock is lifted and the user clicks Remove on AZ again · Then the `PATCH` returns 200, exactly one `geo_settings_states_saved` entry exists and its `event_properties.states` equals `['AL']`

_Provenance:_ ISTL-7793 · `auto-match-subscription.store.spec.ts` · unit; ISTL-7793 · `auto-match-subscription-summary-geo.component.spec.ts` · unit; ISTL-7793 · e2e-todo · /auto-match/<id> summary sheet Remove (dataLayer)

### Requirement: ZIP field and summary show only usable ZIP entries
The ZIP-codes field and the summary sheet's ZIP group SHALL render only the usable entries of the stored `zips` list (the shared `usableGeoValues` rule: non-blank, not whitespace-padded); the stored subscription SHALL stay as loaded; a save the field dispatches SHALL carry only the entries the field shows plus the user's change, so a blank entry never travels back. The Target Area step SHALL NOT continue in ZIP mode while no usable ZIP is stored (the `enterZip` step error, as for an empty list). The summary sheet SHALL NOT open its geo section for a list of blank ZIP entries only.

#### Scenario: Пробільний ZIP не стає чипом
- Given завантажена ZIP-програма `_id: 'sub_1', active: true, active_zips: true, zips: ['90001', '  ']` у полі ZIP · When поле відрендерилось · Then у ньому рівно один чип `90001` (кнопка «Remove 90001», порожнього чипа нема), а `subscription().zips` і далі `['90001', '  ']`

#### Scenario: Наступне збереження не несе пробільний ZIP
- Given стан попереднього сценарію · When користувач додає `85002` · Then `update` викликано один раз з `[{ key: 'zips', value: ['90001', '85002'] }]` і `'sub_1'`; після відповіді з `zips: ['90001', '85002']` поле показує обидва чипи

#### Scenario: Зведення рахує лише придатні ZIP
- Given компонент зведення geo на тій самій програмі (`active_zips: true, zips: ['90001', '  ']`) · When він рендериться · Then лічильник групи «ZIP codes» читається «1» і в групі один чип `90001`

#### Scenario: Continue без придатного ZIP показує помилку кроку
- Given крок Target Area у ZIP-режимі з `subscription()` = `active_zips: true, zips: ['  ']` · When користувач тисне Continue · Then `setCurrentStepError` викликано з «Enter at least one ZIP code», `goToNextStep` не викликано; Given `zips: ['90001', '  ']` · When Continue · Then `setCurrentStepError(null)` і `goToNextStep` викликано один раз

#### Scenario: Секція geo у зведенні ховається при лише пробільних ZIP
- Given зведення редактора для програми `active_zips: true, zips: ['  '], states: [], counties: []` · When воно рендериться · Then секції 02 (geo) немає; Given `zips: ['90001', '  ']` · Then секція 02 є

#### Scenario: Браузер, пробільний ZIP не показується в редакторі
- Given свіжий користувач e2e зі своєю чернеткою, `GET /api/subscriptions/id/<id>` підмінений `active_zips: true, zips: ['90001', '  '], states: [], counties: []`, `PATCH /api/subscriptions/<id>` перехоплений і підтверджений 200 з тілом запиту · When користувач відкриває `/auto-match/<id>?step=target-area&edit=true` · Then у `[data-testid=automatch-zips]` рівно один чип `90001` і жодного порожнього; When він додає `85002` · Then рівно один PATCH з тілом `{ "zips": ["90001", "85002"] }`

_Provenance:_ ISTL-7793 · `auto-match-subscription-summary-geo.component.spec.ts` · unit · ISTL-7793 · `auto-match-subscription-summary.component.spec.ts` · unit · ISTL-7793 · `auto-match-subscription-target-area.component.spec.ts` · unit · ISTL-7793 · `auto-match-subscription-zips.component.spec.ts` · unit · ISTL-7793 · `UI-AUTOMATCH-UPDATE-04` · e2e

### Requirement: Program view shows only usable geo
The program view page (`app-subscription2-view`, `/auto-match/<id>` without edit and `/subscription2`) SHALL count and list only usable states and ZIP codes (the shared `usableGeoValues` rule) and SHALL show counties only next to at least one usable state.

#### Scenario: Перегляд не рахує порожні штати
- Given програма `states: [''], counties: ['c1'], zips: []` у сторінці перегляду · When блок Geo відкрито · Then рядка «States (Counties)» немає; Given `states: ['AZ', ''], counties: ['c1']` · Then рядок читається «1 (1)»

#### Scenario: Перегляд не показує пробільний ZIP
- Given програма `zips: ['90001', '  ']` · When блок Geo відкрито · Then рядок читається «Zips: 90001» (без коми й порожнього значення); Given `zips: ['  ']` · Then рядка Zips немає

_Provenance:_ ISTL-7793 · `subscription2-view.component.spec.ts` · unit

### Requirement: Locked lead price for a custom-price program
The Price & Budget step SHALL, for a program with `use_custom_price: true` and `custom_price > 0`, show `custom_price` in a disabled Lead price input with a lock icon, title "Lead price" without the "(min. $…)" part and the helper "Your lead price is a custom rate set by our team, so it can't be changed here. Contact us if you have questions."; it SHALL apply no minimum, maximum or integer validation to that price, SHALL never autosave it, SHALL keep showing `custom_price` after any store update that carries a different `final_lead_price`; for a program without a custom price (`use_custom_price` false, or `custom_price` 0 / null) it SHALL behave as today.

#### Scenario: Поле заблоковане на кастомній ціні
- Given крок змонтовано на програмі `use_custom_price: true, custom_price: 100, base_lead_price: 150, budget: 1500` · When крок відрендерився · Then `[data-testid=automatch-lead-price-input]` має значення `100` і атрибут `disabled`, іконка замка в полі є, `store.userLeadPrice()` не змінено на 150 (підтягування до мінімуму не спрацювало)

#### Scenario: Підпис і підказка для кастомної ціни
- Given та сама програма · When крок відрендерився · Then `[data-testid=automatch-lead-price-title]` читається рівно «Lead price», тексту «min. $» на кроці немає, `[data-testid=automatch-lead-price-hint]` читається «Your lead price is a custom rate set by our team, so it can't be changed here. Contact us if you have questions.», а «Higher price = higher priority» на кроці відсутнє

#### Scenario: Звичайна програма лишається як є
- Given програма `use_custom_price: false, custom_price: 0, base_lead_price: 150, final_lead_price: 175` · When крок відрендерився · Then поле має значення `175` без `disabled` і без замка, title «Lead price (min. $150)», підказка «Higher price = higher priority on incoming leads. Applies across all selected counties.»; When користувач стирає поле і вводить посимвольно `1`, `2`, `0` та йде з поля · Then помилка «Minimum $150» і `updateSubscription` з `final_lead_price` не викликано

#### Scenario: Мінімум не застосовується до заблокованої ціни
- Given програма `use_custom_price: true, custom_price: 75, base_lead_price: 150, budget: 1500` · When крок відрендерився і `store.requestNextStep()` спрацював для кроку · Then помилки «Minimum $150» немає, `setCurrentStepError(null)` і `goToNextStep` викликано, `stepValidity['price-budget']` = true

#### Scenario: Кастомна ціна рівно на мінімумі теж заблокована
- Given програма `use_custom_price: true, custom_price: 150, base_lead_price: 150` · When крок відрендерився · Then поле `150` з `disabled` і замком, title «Lead price» без «(min.», `hasCustomPrice()` = true

#### Scenario: Кастомна ціна понад максимум показується без помилки
- Given програма `use_custom_price: true, custom_price: 100000, base_lead_price: 150, budget: 200000` · When крок відрендерився і `store.requestNextStep()` спрацював · Then поле показує `100000`, помилки «Maximum $99999» немає, `goToNextStep` викликано

#### Scenario: Дробова кастомна ціна показується як є
- Given програма `use_custom_price: true, custom_price: 123.23` · When крок відрендерився · Then поле показує `123.23`, помилки «Only whole numbers are allowed» немає, `displayPrice()` = 123.23

#### Scenario: Нульова, null або вимкнена кастомна ціна не блокує
- Given програма `use_custom_price: true, custom_price: 0` · When крок відрендерився · Then поле редаговане, title з мінімумом (`hasCustomPrice()` = false, як на картці ISTL-6977); Given `use_custom_price: true, custom_price: null` · Then те саме; Given `use_custom_price: false, custom_price: 100` · Then те саме, `lockedLeadPrice()` = null

#### Scenario: Після збереження бюджету ціна й пріоритет лишаються кастомними
- Given крок на locked-програмі `custom_price: 100, final_lead_price: 175` · When `updateSubscription` повертає програму з `final_lead_price: 175` і стор пише `userLeadPrice: 175` (`store.ts:381-387`) · Then поле має `100` і `disabled`, `currentLeadPrice()` = 100, `app-auto-match-subscription-priority` отримав `price` = 100, `store.displayPrice()` = 100

#### Scenario: Браузер, заблоковане поле для програми з кастомною ціною
- Given свіжий e2e-користувач із власною чернеткою (AL, Autauga), якій адмін-клієнт виставив `use_custom_price: true, custom_price: 100` · When користувач відкриває `/auto-match/<id>?step=budget&edit=true` · Then поле Lead price показує `100`, воно `disabled`, замок видно, title «Lead price» без «min.», підказка про custom rate видна, у Setup Summary Lead price читається «$100»

#### Scenario: Вигляд за мокапом
- Given той самий екран на десктопі · When порівняти з `attachments/34242_image-20261022-070040.png` · Then сіре поле з «$ 100» і замком праворуч, підказка двома рядками під title, поле й блок Priority на одній лінії, висота поля як у редагованого (сусідній стан того самого слоту)

_Provenance:_ ISTL-7858 · `auto-match-subscription-price-budget.component.spec.ts` · unit · ISTL-7858 · `with-pricing.feature.spec.ts` · unit · ISTL-7858 · `UI-AUTOMATCH-READ-01` · e2e · ISTL-7858 · verify · running app `/auto-match/<id>?step=budget&edit=true` @ `attachments/34242_image-20261022-070040.png`

### Requirement: Priority next to the locked price
The priority block next to the locked Lead price SHALL be computed from `custom_price` with the same thresholds as for an editable price (≤ `fpm_priority_low` → low, ≤ `fpm_priority_high` → medium, else high); for a locked price below the program's `base_lead_price` it SHALL show Low, not none. The block SHALL render no «?» icon and no tooltip for any user (custom price or not): only the «Priority» label, the three boxes and the level. Without both thresholds the block SHALL not render at all.

_Was: its tooltip SHALL read «Your priority level depends on your lead price compared to other buyers in the same target areas. A higher price gives you higher priority on incoming leads.» for every user — the «Raise your lead price…» sentence is removed; scenario «Тултіп пріоритету без поради підняти ціну» — gone: comment 37340 «Remove tooltip entirely» (Natalia Dirieieva, 2026-10-23) and comment 37468 (2026-10-28), QA FAIL TC-2.3._

#### Scenario: Пороги пріоритету як у звичайного користувача
- Given `AutoMatchSubscriptionPriorityComponent` зі стором `minLeadPrice 50, lowPriorityPrice 200, highPriorityPrice 302` · When `price` = 100 · Then `value()` = `low`, елемент `role="status"` має `aria-label` «Priority level: low»; When `price` = 200 · Then `low`; When 201 · Then `medium`; When 302 · Then `medium`; When 303 · Then `high`

#### Scenario: Звичайна ціна нижче мінімуму далі дає none
- Given той самий компонент, стор без кастомної ціни (`hasCustomPrice()` = false), `minLeadPrice 150` · When `price` = 100 · Then `value()` = `none`

#### Scenario: Заблокована ціна нижче мінімуму показує Low
- Given стор із locked-програмою (`hasCustomPrice()` = true, `minLeadPrice 150`, `lowPriorityPrice 200`) · When `price` = 75 · Then `value()` = `low`, `aria-label` «Priority level: low»; When `price` = 100 · Then `low`

#### Scenario: Блок пріоритету без іконки «?» і тултіпа
- Given `AutoMatchSubscriptionPriorityComponent` зі стором `hasCustomPrice()` = true, `minLeadPrice 150`, `lowPriorityPrice 200`, `highPriorityPrice 302`, `price` = 100 · When компонент відрендерився · Then елемент `role="status"` з `aria-label` «Priority level: low» є, а всередині компонента немає `.priority__info`, жодного `<i>` / `<app-icon>` і жодного елемента з `aria-describedby` (головний асерт); When курсор наведено по черзі на кожен нащадок блоку (`[role="status"]` і всі його `*`, бо тултіп слухає `pointerenter` лише на власному хості) і минуло понад 1 мс · Then у документі немає `[role="tooltip"]` і тексту «Your priority level depends»; Given стор `hasCustomPrice()` = false, `minLeadPrice 50`, ті самі пороги, `price` = 155 · When компонент відрендерився і наведено на кожен нащадок · Then те саме: рівень «low» є, іконки й тултіпа немає; Given стор без порогів (`lowPriorityPrice` або `highPriorityPrice` = 0) · When компонент відрендерився · Then у ньому немає ні `[role="status"]`, ні іконки, ні тултіпа — гілка `@if (lowPrice() && highPrice())` нічого не рендерить (контроль, зелений і на поточному коді)

#### Scenario: Крок передає кастомну ціну в пріоритет
- Given крок на програмі `custom_price: 100, final_lead_price: 175` · When крок відрендерився · Then `currentLeadPrice()` = 100 і `app-auto-match-subscription-priority` отримав `price` = 100 (не 175)

#### Scenario: Браузер, Low поруч із заблокованими $100
- Given програма з браузерного сценарію AC1 на dev (`fpm_priority_low 200`), якій адмін-клієнт виставив `use_custom_price: true, custom_price: 100` · When крок відкрито · Then блок Priority поруч із полем читається «Low» і має `aria-label` «Priority level: low» (`custom_price` виставляється рівним `base_lead_price` з `getSubscriptionById`, очікування рахується з нього і порогів); у блоці немає іконки «?» (`i`, `app-icon`, `[aria-describedby]`); наведення по черзі на кожен нащадок блоку (не лише на `status` — його центр припадає на `priority__value`) не створює `role="tooltip"`

#### Scenario: Браузер, звичайний користувач без іконки «?» біля Priority
- Given свіжий e2e-користувач без кастомної ціни проходить майстер до кроку 03 (шлях `UI-AUTOMATCH-FLOW-01`: `startSetup`, `selectStateAndFirstCounty`, `continueFromTargetArea`, `continueFromLeadParameters`) · When крок Price & Budget відкрито · Then title читається «Lead price (min. $…)», блок Priority показує рівень (`role="status"` видимий), у ньому немає іконки «?» (`i`, `app-icon`, `[aria-describedby]`), наведення по черзі на кожен нащадок блоку не створює `role="tooltip"`

_Provenance:_ ISTL-7858 · `auto-match-subscription-price-budget.component.spec.ts` · unit · ISTL-7858 · `auto-match-subscription-priority.component.spec.ts` · unit · ISTL-7858 · `UI-AUTOMATCH-READ-02` · e2e · ISTL-7858 · e2e-todo · `UI-AUTOMATCH-READ-02` (planned) · ISTL-7858 · e2e-todo · `UI-AUTOMATCH-READ-03` (planned)

### Requirement: Locked price does not block the setup
The step SHALL keep Monthly budget and Weekend lead delivery editable on a custom-price program, SHALL compare the budget against `custom_price` (not the minimum) for the "exceeds monthly budget" rule, SHALL let Continue pass with the locked price, SHALL send no lead price (`user_lead_price`), `custom_price` or `use_custom_price` from the step before Continue, SHALL send the launch PATCH with the seller's saved price (`user_lead_price`) and no custom-price keys, and the Setup Summary SHALL show the same price with Leads/month = trunc(budget / custom_price).

#### Scenario: Continue з заблокованою ціною проходить
- Given крок на програмі `custom_price: 100, budget: 1500` · When `store.requestNextStep()` спрацював для кроку · Then `setCurrentStepError(null)` і `goToNextStep()` викликано один раз, `currentStepErrorMessage()` null

#### Scenario: Бюджет вводиться посимвольно і зберігається, ціна не надсилається
- Given той самий крок, `minBudget 100` · When користувач стирає поле бюджету і вводить посимвольно `2`, `0`, `0`, `0` (кожна цифра — `inputChange`) і минає debounce 400 мс · Then `updateSubscription` викликано рівно один раз з `data: [{ key: 'budget', value: 2000 }]` без `recalculatePrice`, жоден виклик не містить ключів `final_lead_price`, `custom_price`, `use_custom_price`; When стор отримав програму з `budget: 2000` · Then `totalLeadsPerMonth()` = 20

#### Scenario: Тогл вихідних редагований на locked-програмі
- Given той самий крок, `isWeekend()` = false, `accept_leads_on_weekend: false` · When користувач вмикає тогл Weekend lead delivery · Then тогл не `disabled`, `updateSubscription` викликано з `[{ key: 'accept_leads_on_weekend', value: true }]`, поле Lead price далі `100` і `disabled`

#### Scenario: Зведення показує ту саму ціну і Leads/month
- Given стор із `subscription: { use_custom_price: true, custom_price: 100, budget: 1500, final_lead_price: 175 }` і `finalLeadPrice: 175` · When читаємо computed · Then `displayPrice()` = 100, `totalLeadsPerMonth()` = 15, `hasCustomPrice()` = true, `lockedLeadPrice()` = 100; Given `use_custom_price: false` · Then `displayPrice()` = 175, `lockedLeadPrice()` = null

#### Scenario: Бюджет порівнюється з кастомною ціною, а не з мінімумом
- Given крок на програмі `custom_price: 100, base_lead_price: 150, budget: 120, minBudget 100` · When `store.requestNextStep()` · Then `goToNextStep` викликано (120 ≥ 100; порівняння з мінімумом 150 заблокувало б); Given `budget: 100` · Then проходить (рівно ціна); Given `budget: 90` · Then `setCurrentStepError` з «Lead price exceeds monthly budget. Set a lower price or a higher budget to start getting leads.», `goToNextStep` не викликано; Given `budget: 99` · Then помилка бюджету «Minimum $100», `goToNextStep` не викликано

#### Scenario: Кастомна ціна вище бюджету й далі блокує
- Given крок на програмі `custom_price: 2000, budget: 1500` · When `store.requestNextStep()` · Then `setCurrentStepError` з «Lead price exceeds monthly budget…», `goToNextStep` не викликано

#### Scenario: Запуск із заблокованою ціною шле збережену ціну продавця без кастомних ключів
- Given `AutoMatchSubscriptionSaveButtonComponent` зі стором `subscription: { use_custom_price: true, custom_price: 100, final_lead_price: 175 }`, `userLeadPriceForApi()` = 175, `displayPrice()` = 100 · When confirm-діалог закрито підтверджено для картки `card_1` · Then діалог отримав `leadPrice: 100`, `activateSubscription` викликано один раз з `{ key: 'user_lead_price', value: 175 }`, `stripe_card`, `active: true`, `reset: true` і без ключів `custom_price` / `use_custom_price`

#### Scenario: Браузер, зміна бюджету, вихідні, Continue, запуск, картка $100
- Given програма з кастомною ціною $100 з браузерного сценарію AC1, користувач на кроці Price & Budget · When стирає Monthly budget і вводить посимвольно `1`, `5`, `0`, `0`, вмикає Weekend lead delivery, тисне Continue, вводить тестову картку, підтверджує запуск · Then серед PATCH-ів до кліку Continue є тіла з `budget: 1500` і `accept_leads_on_weekend: true`, і жоден із них не містить `final_lead_price` / `custom_price` / `use_custom_price`; PATCH запуску (тіло з `active: true`) не містить `custom_price` / `use_custom_price`; Leads/month у зведенні «15», confirm-діалог показує «$100», після запуску активна картка програми показує Lead price «$100»; `GET /api/subscriptions/id/<id>` повертає `custom_price: 100, use_custom_price: true, budget: 1500, accept_leads_on_weekend: true`

_Provenance:_ ISTL-7858 · `auto-match-subscription-price-budget.component.spec.ts` · unit · ISTL-7858 · `auto-match-subscription-save-button.component.spec.ts` · unit · ISTL-7858 · `with-pricing.feature.spec.ts` · unit · ISTL-7858 · `UI-AUTOMATCH-FLOW-02` · e2e

### Requirement: Admin change of the custom price shows on the next open
When the loaded program carries a different `custom_price`, the step SHALL show the new value locked; when it no longer carries a custom price, the step SHALL show the editable Lead price input with the "(min. $<minLeadPrice>)" title, the regular helper, the minimum validator and the pull-up to the minimum.

#### Scenario: Змінена адміном кастомна ціна показується заблокованою
- Given крок змонтовано на locked-програмі (`custom_price: 100, budget: 1500`) · When стор отримує ту саму програму з `custom_price: 120` · Then поле має `120` і `disabled`, замок є, `currentLeadPrice()` = 120, пріоритет отримав `price` = 120, `totalLeadsPerMonth()` = 12

#### Scenario: Після зняття кастомної ціни поле редаговане з мінімумом
- Given крок змонтовано на locked-програмі (`custom_price: 100, base_lead_price: 150, final_lead_price: 175`) · When стор отримує ту саму програму з `use_custom_price: false` · Then поле без `disabled` і без замка, значення `175`, title «Lead price (min. $150)», підказка «Higher price = higher priority…»; When користувач стирає поле і вводить посимвольно `1`, `2`, `0` та йде з поля · Then помилка «Minimum $150»

#### Scenario: Браузер, після зміни і зняття адміном
- Given програма з браузерного сценарію AC1, якій адмін-клієнт виставив `custom_price: 120` · When користувач знову відкриває `/auto-match/<id>?step=budget&edit=true` · Then поле показує `120`, `disabled`, замок видно; Given адмін-клієнт виставив `use_custom_price: false` · When користувач знову відкриває той самий URL · Then поле Lead price редаговане (без `disabled`, без замка), title містить «(min. $» з `base_lead_price` програми, підказка «Higher price = higher priority» видна, тексту «custom rate» немає

_Provenance:_ ISTL-7858 · `auto-match-subscription-price-budget.component.spec.ts` · unit · ISTL-7858 · `UI-AUTOMATCH-UPDATE-06` · e2e
