**Capability: automatch-pause-resume** (spec: `.claude/specs/automatch-pause-resume/spec.md`)
Already true (living spec — gate context, not re-certified): the program card's badges/affordances per derived status, admin Pause hidden for `action-required`, admin pause/resume flows (13 requirements, none e2e-tested). Nothing in it names the no-geo case; this delta ADDs only. Unchanged by the 2026-10-09 revision.

## ADDED Requirements
### Requirement: Usable target area follows the backend matching rule
The AutoMatch FE SHALL consider a program to have a usable target area only when it has at least one non-blank, untrimmed-equal state or ZIP entry, or `top_cities > 0`; counties alone and blank or whitespace-padded entries SHALL NOT count.
#### Scenario: States only
- Given a program with `states: ['AZ']`, `zips: []`, `top_cities: null` · When `hasUsableGeo` is evaluated · Then it is true
#### Scenario: ZIPs only
- Given `states: []`, `zips: ['85001']` · When evaluated · Then true
#### Scenario: Top cities only
- Given `states: []`, `zips: []`, `top_cities: 50` · When evaluated · Then true; given `top_cities: 0` or `null` instead · When evaluated · Then false
#### Scenario: Counties alone do not count
- Given `states: []`, `counties: [3 counties]`, `zips: []`, `top_cities: null` · When evaluated · Then false
#### Scenario: Blank and padded entries do not count
- Given `states: ['']` or `states: [' AZ ']` or `zips: ['   ']`, nothing else · When evaluated · Then false; given `states: ['', 'AZ']` · When evaluated · Then true
#### Scenario: Missing lists
- Given a program with `states` and `zips` undefined and `top_cities` undefined · When evaluated · Then false (no throw)

### Requirement: Active program without a usable target area derives action-required
`deriveAutomatchStatus` SHALL return `action-required` for an `active: true` program whose target area is not usable, ranked above `budget-reached` and below the payment/disabled reasons, instead of falling through to `cancelled`; `deriveActionRequiredReason` SHALL report `no-target-area` for it, after `payment-error` (`stripe_card_error`) and `disabled` (`disable_reason` on an inactive, not-paused program). As for any `action-required` status, the admin Pause control is hidden for it (so an active no-geo program with an exhausted budget, formerly `budget-reached` and pausable, no longer offers admin Pause).
#### Scenario: Active, budget, card, no geo
- Given `active: true, budget: 500, stripe_card: 'card_1', states: [], zips: [], top_cities: null, autorestart: null, low_balance: false, is_balance_exhausted: false` · When the status is derived · Then it is `action-required` (not `cancelled`) and the reason is `no-target-area`
#### Scenario: Active with counties only
- Given the same program with `counties: [3 counties]` and `states: []` · When derived · Then `action-required` / `no-target-area`
#### Scenario: Active with blank entries only
- Given the same program with `states: ['']` · When derived · Then `action-required` / `no-target-area`
#### Scenario: No target area outranks Budget Reached
- Given an active program with no usable geo and `low_balance: true, is_balance_exhausted: true` · When derived · Then the status is `action-required` with reason `no-target-area`, not `budget-reached`
#### Scenario: Payment error still wins
- Given an active program with `stripe_card_error: true` and no geo · When derived · Then `action-required` with reason `payment-error`
#### Scenario: Usable geo keeps the previous statuses
- Given active programs with `states: ['AZ']` and (a) balance above the low threshold, (b) balance at or below it, (c) `low_balance: true` · When derived · Then (a) `active`, (b) `budget-low`, (c) `budget-reached` — unchanged
#### Scenario: Inactive programs are not affected by the new branch
- Given `active: false`, no geo, `autorestart: null`, no card · When derived · Then `draft`; given `active: false` with usable geo, card and budget and `autorestart: <future>` · When derived · Then `paused`; with `autorestart: null` · When derived · Then `cancelled`
#### Scenario: Inactive program with blank-only geo is incomplete, not cancelled
- Given `active: false, states: [''], stripe_card: 'card_1', budget: 500, autorestart: null` · When derived · Then `draft` (was `cancelled` under the inline check)

### Requirement: Program card explains a missing target area
When the derived status is `action-required` because of `no-target-area`, the AutoMatch program card SHALL show the "Action Required" badge, the issue box titled "No target area selected" with body "This program can't receive leads until you select states or ZIP codes.", and an "Add target area" button in place of "Fix Payment"; the payment-error and disabled reasons SHALL keep today's title/body and the "Fix Payment" button.
#### Scenario: No-target-area card
- Given a card for an active program with budget, card and `states: []` · When it renders · Then the badge text is "Action Required", `[data-testid=automatch-issue-title]` reads "No target area selected", `[data-testid=automatch-issue-body]` reads the body text, `[data-testid=automatch-add-target-area]` is present with label "Add target area" and `[data-testid=automatch-fix-payment]` is absent
#### Scenario: Payment-error card is unchanged
- Given a card for a program with `stripe_card_error: true` (geo irrelevant) · When it renders · Then the title is "Payment declined — update your card to resume", the body is "Update your card to resume receiving leads.", `[data-testid=automatch-fix-payment]` is present and `[data-testid=automatch-add-target-area]` is absent
#### Scenario: Add target area emits the program
- Given the no-target-area card · When "Add target area" is clicked · Then `addTargetAreaClick` emits the card's program once and `fixPaymentClick` / `editClick` do not emit
#### Scenario: Add target area is disabled while busy
- Given the no-target-area card with `busy: true` · When it renders · Then the "Add target area" button is disabled
#### Scenario: Add target area matches the Fix Payment slot
- Given the no-target-area card next to a payment-error card in the running list · When the two are compared · Then both buttons share the same height (32px), padding, accent fill and position in the actions row — no layout shift between the two states

### Requirement: Add target area opens the editor on the Target Area step
Clicking "Add target area" on a program card SHALL navigate to `/auto-match/<id>?step=target-area&edit=true` without the Edit autosave dialog, and the wizard SHALL open on the Target Area step.
#### Scenario: Deep link lands on Target Area
- Given a seeded active program without a target area in `ilya-wholesaler@`'s list · When the user clicks "Add target area" · Then no autosave dialog opens, the URL is `/auto-match/<id>` with `step=target-area` and `edit=true`, and the Target Area step (states/counties picker) is the visible step
#### Scenario: Fix Payment deep link still lands on Payment Method
- Given a card with "Fix Payment" · When it is clicked · Then the URL carries `step=payment` and the Payment Method step is visible — unchanged

**Capability: automatch-setup-wizard** (spec: `.claude/specs/automatch-setup-wizard/spec.md`)
Already true (living spec — gate context, not re-certified): launch-exit behavior, failed-navigation release, coupon-club launch (3 requirements, none e2e-tested). Nothing about the Target Area step's autosave or saved filters; this delta ADDs only. Revision 2026-10-09: the requirements "Saved filter with states applies its states" and "Target Area step lists the user's saved LeadFeed filters" were ADDED by round 1 and never synced into the living spec — they are DROPPED from this delta (not REMOVED entries); one requirement is added for the absence.

## ADDED Requirements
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

### Requirement: Wizard treats an active program without usable geo as not fully configured
`isSubscriptionActive` SHALL use the shared usable-geo rule, so an active program with blank-only or counties-only geo opens in the wizard editing view rather than the legacy active view.
#### Scenario: Blank-only states
- Given a loaded subscription `active: true, budget: 500, stripe_card: 'card_1', states: ['']` · When `isSubscriptionActive()` is read · Then false
#### Scenario: Usable geo unchanged
- Given the same with `states: ['AZ']` · When `isSubscriptionActive()` is read · Then true; with `zips: ['85001']` and `states: []` · Then true

### Requirement: Target Area step has no saved-filters block
The Target Area step SHALL NOT render a "Saved LeadFeed filters" block and the wizard SHALL NOT request the user's saved LeadFeed filters (`GET /user_filters/user`), regardless of how many saved filters the account owns.
#### Scenario: Wizard renders the Target Area step without saved filters
- Given `ilya-wholesaler@`, who owns at least one saved LeadFeed filter ("ilya-7573-tmp"), opens the Target Area step of the states-mode program "AutoMatch #6" · When the step has rendered (heading "Set your target area" and the Alabama state button visible) · Then no "Saved LeadFeed filters" text and no `[data-testid=automatch-saved-filters]` element is on the page, and no request to `/api/user_filters/user` was sent since navigation started

## Spec map
| Requirement · Scenario | AC | Route | Target | Assert via |
|-------------------------|----|-------|--------|------------|
| Usable target area follows the backend matching rule · States only / ZIPs only / Top cities only / Counties alone do not count / Blank and padded entries do not count / Missing lists | AC5, AC6 | unit | `src/app/shared/utils/automatch-geo.spec.ts` (util) | return value of `hasUsableGeo` |
| Active program without a usable target area derives action-required · Active, budget, card, no geo | AC4 | unit | `src/app/shared/utils/automatch-status.spec.ts` (util) | `deriveAutomatchStatus` + `deriveActionRequiredReason` return values |
| … · Active with counties only / Active with blank entries only | AC5 | unit | `automatch-status.spec.ts` | return values |
| … · No target area outranks Budget Reached | AC4 | unit | `automatch-status.spec.ts` | `action-required` + reason `no-target-area` with both budget flags true |
| … · Payment error still wins | AC4 | unit | `automatch-status.spec.ts` | reason `payment-error` |
| … · Usable geo keeps the previous statuses | AC6 | unit | `automatch-status.spec.ts` | `active` / `budget-low` / `budget-reached` |
| … · Inactive programs are not affected by the new branch | AC6 | unit | `automatch-status.spec.ts` | `draft` / `paused` / `cancelled` |
| … · Inactive program with blank-only geo is incomplete, not cancelled | AC5 | unit | `automatch-status.spec.ts` | `draft` |
| Program card explains a missing target area · No-target-area card | AC4 | unit | `…/automatch-program-card/automatch-program-card.component.spec.ts` (component) | DOM: badge text, `[data-testid=automatch-issue-title/body]`, add button present, fix button absent |
| … · Payment-error card is unchanged | AC4 | unit | `automatch-program-card.component.spec.ts` | DOM: title/body text, fix present, add absent |
| … · Add target area emits the program | AC4 | unit | `automatch-program-card.component.spec.ts` | output captured via host template / subscribe; button presence is the RED seed (the output does not exist yet, so the emission assertion compiles only once it does) |
| … · Add target area is disabled while busy | AC4 | unit | `automatch-program-card.component.spec.ts` | `button.disabled` |
| … · Add target area matches the Fix Payment slot | AC4 | verify·manual | running app `/auto-match` (list) — no mockup; sibling-state parity per `component-patterns.md` | computed height/padding/background of both buttons equal; no layout shift |
| Add target area opens the editor on the Target Area step · Deep link lands on Target Area | AC4 | verify·e2e · Deep link lands on Target Area | `.claude/e2e/automatch-pause-resume/ISTL-7793.pending.spec.ts` as `wholesaler`, list response patched via `page.route` for "AutoMatch #1" (no DB write) | click → no dialog, URL `step=target-area&edit=true`, states picker visible |
| … · Fix Payment deep link still lands on Payment Method | AC4 | verify·manual | running app (needs a `stripe_card_error` program — none on dev; `🟤 SKIPPED (DB fixture)` unless seeded) | URL `step=payment`, Payment Method visible |
| Active program never autosaves an empty target area · Deselecting the last county of an active program is blocked | AC1 | unit | `src/app/pages/auto-match-subscription/auto-match-subscription.store.spec.ts` (store) | `service.update` not called, `currentStepErrorMessage()`, `subscription().states`, return false |
| … · Draft saves the empty selection as today | AC2 | unit | `auto-match-subscription.store.spec.ts` | `update` payload shape `[{states:[]},{counties:[]}]`, no error, return true |
| … · Selecting again clears the error and saves | AC1 | unit | `auto-match-subscription.store.spec.ts` | error null + payload |
| … · Another usable rule keeps the save allowed | AC1 | unit | `auto-match-subscription.store.spec.ts` | `update` called, no error |
| … · Browser — last county unchecked on an active program | AC1 | verify·e2e · Browser — last county unchecked on an active program | `.claude/e2e/automatch-setup-wizard/ISTL-7793.pending.spec.ts`, "AutoMatch #6" (self-restoring) | no `PATCH` captured, `[data-testid=automatch-step-error]` text, then re-check → `PATCH` with `states:['AL']`; DB read-back by the verify agent (manual part) |
| … · Browser — draft keeps today's autosave | AC2 | verify·e2e · Browser — draft keeps today's autosave | same file, "AutoMatch #3" (unselect all → select all) | `PATCH` with `states: []` observed, no error element |
| … · Refused change puts the picker back to the stored selection | user — review gate | unit + verify·e2e · Refused change puts the picker back to the stored selection | unit: `auto-match-subscription-states-counties.component.spec.ts` (fix round 1, extended in round 3 for the rendered checkbox); browser: same e2e file, "AutoMatch #6" (restored via API in `finally`) | picker state after refusal; PATCH payload of the next selection keeps `AL` |
| … · Step error is announced | AC1 | verify·manual | running app, a11y tree snapshot | `role="alert"` on the error element, message in the accessibility tree |
| Wizard treats an active program without usable geo as not fully configured · Blank-only states / Usable geo unchanged | AC5, AC6 | unit | `auto-match-subscription.store.spec.ts` | `isSubscriptionActive()` |
| Target Area step has no saved-filters block · Wizard renders the Target Area step without saved filters | user — plan gate: Прибрати все | verify·e2e · Wizard renders the Target Area step without saved filters | `.claude/e2e/automatch-setup-wizard/ISTL-7793.pending.spec.ts`, "AutoMatch #6" read-only; precondition `GET /user_filters/user` docs ≥ 1 (else `🟤 SKIPPED (fixture)`) | heading + Alabama button visible (positive control); `getByText('Saved LeadFeed filters')` count 0; `[data-testid=automatch-saved-filters]` count 0; zero `/api/user_filters/user` requests captured |
| ADJACENT smoke: card for a program with usable geo, card and budget still shows "Active" and no issue box; "AutoMatch #6" in the list | AC6 | verify·e2e · (control inside "Deep link lands on Target Area") | `.claude/e2e/automatch-pause-resume/ISTL-7793.pending.spec.ts` | badge "Active", no `[data-testid=automatch-issue-title]` |
| ADJACENT: seeded counties-only program "AutoMatch #4" shows Action Required / "No target area selected" and its geo caption still reads "15 Counties" (out of scope, observed) | AC5 | verify·manual | running app, seeded fixture (`🟤 SKIPPED (DB fixture)` if declined) | badge + issue title |

Unit scenarios exist in the contract (geo util, status util, card component, store guard, states-counties resync — all green on the branch from rounds 1–3). This revision adds 0 unit scenarios → the Specs step is skipped for round 4 (`certify skipped (0 unit scenarios)`); the spec files for the dropped requirements (`auto-match-subscription-target-area.utils.spec.ts`, the `loadUserFilters` describe in the store spec, the saved-filters describe in the wizard component spec) are deleted by the implementer under this plan, and `spec-tamper.sh` reads those deletions against steps 4, 7, 8.
