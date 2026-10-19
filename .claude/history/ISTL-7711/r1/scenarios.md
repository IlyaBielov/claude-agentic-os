**Capability: dependency-hygiene** (spec: `.claude/specs/dependency-hygiene/spec.md` · _new_)
Already true (living spec — gate context, not re-certified): none — new capability

## ADDED Requirements
### Requirement: Unreachable code is absent from the source tree
The FE source SHALL contain no file that nothing reachable from `main.ts` imports, among the paths the ticket lists as dead, and SHALL keep every live twin of a deleted duplicate.
#### Scenario: Every removed path has no live reference
- Given the 20 dead folders, the 2 empty files and the 11 dead services/interfaces/classes are deleted · When `src` (specs excluded) is searched for each one's folder name, class name and selector (folder path for the three duplicate pairs) · Then every search returns 0 lines
#### Scenario: Live duplicates keep their imports
- Given the copies `pages/auth/components/signup-step-line/`, `pages/auth/signup/signup-steps/signup-phone/` and `shared/components/upsells-offer/lead-checkout-upsell-lead-item/` are gone · When the twins are searched · Then `signup.component.ts` imports `signup/components/signup-step-line`, `signup-flow-test-a/b/c` import `../../signup-phone/signup-phone.component`, and `upsells-offer.component.ts` + `auth-signup-sidebar.component.html` still use `shared/components/lead-checkout-upsell-lead-item`, whose folders exist
#### Scenario: Projection slot survives the directive
- Given `leads-filters-export.directive.ts` is deleted · When `leads-filters.component.html` is read · Then `<ng-content select="[leads-filters-export]" />` is still present at its line
#### Scenario: Kept event sections still imported
- Given the 13 listed `section-*` folders are deleted · When `event-balance-packages.component.ts` is read · Then it still imports exactly the 9 sections 127, 130–136, 138 and each folder exists
#### Scenario: Comment-only mentions are gone
- Given the five comment blocks are removed · When `src/app` (specs excluded) is searched for `app-provider-payout-breakdown`, `app-auth-fb`, `app-issue-create-refund-banner-ai`, `ExitIntentDialogComponent`, `settings-about.module` · Then 0 hits; `CallRIntegrationComponent` still has its single commented hit in `main.component.ts` (deferred to the firebase round)

### Requirement: Dead scaffold is decided, not left behind
The source SHALL reference neither `subscription-cards` nor `micro-survey-widget` outside their own folders, and the ticket SHALL carry each block's decision with its author/task.
#### Scenario: Neither block is referenced
- Given micro-survey-widget is deleted with its `FOCUS_REVEAL` entry (and subscription-cards does not exist on this branch) · When `grep -rln "subscription-cards\|micro-survey-widget" src/app` runs · Then it lists 0 files
#### Scenario: Decision per block recorded in the ticket
- Given the owners answered · When the FE-IMPACT text is read · Then it names micro-survey-widget → ISTL-7537 with the verdict, and subscription-cards → dev-only commits 83e5c985f / 8adefd445 with its author, the verdict and where the deletion happens

### Requirement: Toolchain stays green after the cleanup
After the cleanup `npm ci`, `npm run build:prod`, `npm run lint` and the unit suite SHALL all exit 0.
#### Scenario: Install, build, lint, suite exit 0
- Given the round's tree · When `npm ci`, `npm run build:prod`, `fe-check.sh ISTL-7711 lint suite` run · Then each exits 0, the build prints no NG8113 for a touched file, and `postinstall` applied `patches/ngx-material-timepicker+13.1.1.patch`

### Requirement: Bundle does not grow from the cleanup
The production bundle SHALL be no larger after the cleanup, chunk by chunk, and the chunk carrying `firebase/messaging` SHALL be named with its size.
#### Scenario: Chunks byte-stable
- Given `perf.sh ISTL-7711 before` on the untouched tree and `after` on the round's tree · When `compare` runs · Then the initial total Δ is 0, no lazy chunk is larger, and `compare.md` records the chunk that lists `node_modules/firebase/messaging` with its size

### Requirement: Neighbouring pages keep rendering
Every page that sat next to deleted code SHALL render and work as before.
#### Scenario: Signup step-line and phone step
- Given a new user on `/signup` · When the email signup flow runs through the step line and the phone step · Then it reaches `/book-demo` and, after declining, `/leads` with the registered name in the header
#### Scenario: Issue-create refund flow with its upsell offer
- Given `ilya-wholesaler@` on `/issue-create` · When the refund flow is walked to its result · Then the flow renders without the AI-banner slot and the result shows `app-upsells-offer` with the live `app-lead-checkout-upsell-lead-item`, no console error
#### Scenario: Admin provider page
- Given `ilya-admin@` on `/providers` → a provider · When the page settles · Then it renders with no console error and no payout-breakdown remnant
#### Scenario: subscription2 and premium2
- Given `ilya-wholesaler@` · When `/subscription2` and `/premium2` open · Then both render with no console error
#### Scenario: event-balance-packages is unreachable
- Given `main.routes.ts` · When `event-balance-packages` is searched · Then its only hit is inside the commented `/* … */` block at 741–747, so the page cannot be smoked and the row is recorded 🟤 SKIPPED (unrouted page)
#### Scenario: Leads feed with its filters
- Given a logged-in user on `/leads` · When the lead-feed smoke runs · Then it passes unchanged

Also touches: `bundle-budgets` — AC9 reuses `npm run build:stats` / `perf.sh`; none of its requirements changes. `coupon-club-landing` «Legacy landing parity» — still true after the deletion (the selector is absent from the DOM by construction); not modified.

**Capability: search-filters** (spec: `.claude/specs/search-filters/spec.md`)
Already true (living spec — gate context, not re-certified): «Elements pinned to the bars ride with them» — keyboard focus on a bar or a riding control (incl. `app-micro-survey-widget`) brings the bars back; pointer focus does not (ISTL-7767, `hide-on-scroll.service.spec.ts`).

## MODIFIED Requirements
### Requirement: Elements pinned to the bars ride with them
While the bars are hidden, the pinned compact filters bar SHALL be translated up by exactly the header's fixed height so its top sits at the viewport top with no gap and no overlap, and at ≤767px the floating Sort/Filter pill SHALL be translated down until it fully leaves the viewport together with the bottom nav; both SHALL return with the bars. Keyboard focus landing on a bar or on a riding control (the bars, `app-filters-floating`, `app-feedback-call-popup`, `istl-table-bulk-bar`, `.homepage-phone-button`, `.new-leads-button`) SHALL bring the bars back; pointer focus SHALL NOT; `app-micro-survey-widget` is no longer a riding control because the component no longer exists.
_Was: the riding set included `app-micro-survey-widget`._
#### Scenario: Compact bar rides with the header without a gap
- Given `/leads` at 375×812 scrolled until the compact bar is pinned · When the user scrolls 120px further down · Then the header's bounding bottom is ≤0 and `.search-filters__compact`'s bounding top is 0 (±1px); when the user scrolls 40px up the header's bottom is back at 60px and the bar's top at 60px (±1px)

#### Scenario: Floating pill rides with the bottom nav
- Given the same page with the pill mounted · When the bars hide · Then the pill's bounding top is ≥ the viewport height (off screen) and it is back 8px above the nav when the bars show

#### Scenario: Keyboard focus on a riding control brings the bars back
- Given `/leads` at 375×812 with the bars hidden · When the keyboard (Tab / Shift+Tab) moves focus onto the Sort or Filter button of the pill · Then `body.bars-hidden` is removed, the pill is on screen and the focused button shows a 2px `:focus-visible` outline; and focus moved by keyboard onto a control outside the bars and their riding elements leaves the bars hidden

#### Scenario: Pointer focus on a bar control does not reveal
- Given the bars hidden · When a bottom-nav link receives focus without `:focus-visible` (a tap) · Then `body.bars-hidden` stays set; and while a bar control is keyboard-focused a further scroll down does not hide the bars

_Provenance:_ ISTL-7767 · `ISTL-7767.spec.ts` · e2e · `hide-on-scroll.service.spec.ts` · unit (pointer focus)
#### Scenario: Keyboard focus inside a removed widget leaves the bars hidden
- Given the bars hidden and a stray `<app-micro-survey-widget>` element with a button inside · When that button receives keyboard focus · Then `body.bars-hidden` stays set; and a button inside `<app-feedback-call-popup>` focused the same way still removes it

**Capability: coupon-club-landing** (spec: `.claude/specs/coupon-club-landing/spec.md`)
Already true (living spec — gate context, not re-certified): «Micro-survey widget (survey-box variant of the side card)» — an entirely unreferenced mockup kept on disk awaiting a product decision (ISTL-7537).

## REMOVED Requirements
### Requirement: Micro-survey widget (survey-box variant of the side card)
_Removed — reason: the product decision the requirement waited for is «delete» (ISTL-7711 AC2, owner-confirmed); the component, its spec and its only reference are gone._

## Spec map
| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Unreachable code is absent · Every removed path has no live reference | AC1 | ★ check | `grep -rn -E '<folder>\|<Class>\|<selector>' src --exclude='*.spec.ts'` once per removed path (folder path for the 3 duplicate pairs) | 0 lines each — not e2e: a deleted file is invisible to a browser | `src/app/**` |
| Unreachable code is absent · Live duplicates keep their imports | AC1 · own — the three «delete the copy, keep the twin» pairs are the likeliest wrong deletion | check | `grep -n 'signup/components/signup-step-line' src/app/pages/auth/signup/signup.component.ts`; `grep -rn '../../signup-phone/signup-phone.component' src/app/pages/auth/signup/signup-flow-tests`; `grep -rn 'lead-checkout-upsell-lead-item' src/app/shared/components/upsells-offer/upsells-offer.component.ts src/app/pages/auth/components/auth-signup-sidebar` | ≥1 hit each; twin folders exist | `src/app/pages/auth/signup/**`, `src/app/shared/components/upsells-offer/**`, `src/app/shared/components/lead-checkout-upsell-lead-item/**` |
| Unreachable code is absent · Projection slot survives the directive | AC1 · own — the attribute doubles as the ng-content selector | check | `grep -n 'select="\[leads-filters-export\]"' src/app/shared/components/leads-filters/leads-filters.component.html` | 1 hit; `directives/leads-filters-export.directive.ts` absent | `src/app/shared/components/leads-filters/**` |
| Unreachable code is absent · Kept event sections still imported | AC1 · own — 13 of 22 sections go, the 9 kept are the page's only imports | check | `grep -c 'sections/section-' src/app/pages/event-balance-packages/event-balance-packages.component.ts` + `ls` of the 22 folders | 9 imports, 9 folders present, 13 absent | `src/app/pages/event-balance-packages/**` |
| Unreachable code is absent · Comment-only mentions are gone | AC1* — comments are not live hits; the ticket lists them anyway, `main.component.ts:701` waits for the firebase round | check | `grep -rn -E 'app-provider-payout-breakdown\|app-auth-fb\|app-issue-create-refund-banner-ai\|ExitIntentDialogComponent\|settings-about.module' src/app --exclude='*.spec.ts'` | 0 hits | `src/app/pages/admin/providers/**`, `src/app/pages/auth/**`, `src/app/pages/issue-create/**`, `src/app/modules/properties/pages/buyers/**` |
| Dead scaffold is decided · Neither block is referenced | AC2 | ★ check | `grep -rln "subscription-cards\|micro-survey-widget" src/app` | 0 files — not e2e: a grep | `src/app/pages/coupon-club/**`, `src/app/core/services/hide-on-scroll.service.ts` |
| Elements pinned to the bars ride with them · Keyboard focus inside a removed widget leaves the bars hidden | AC2 · user — delete after the owner's OK (research gate 2026-10-15) | unit | `src/app/core/services/hide-on-scroll.service.spec.ts` (service) | `body.bars-hidden` stays `true` after focusing inside `<app-micro-survey-widget>`; becomes `false` inside `<app-feedback-call-popup>` | `src/app/core/services/hide-on-scroll.service.ts` |
| Dead scaffold is decided · Decision per block recorded in the ticket | AC2 · user — the owners' answers | check | `work/ISTL-7711/ISTL-7711-FE-IMPACT.md` § AC2 | names ISTL-7537 + verdict for micro-survey-widget; 83e5c985f / 8adefd445 + author + verdict + where for subscription-cards | `src/app/pages/coupon-club/**` |
| Bundle does not grow · Chunks byte-stable | AC9 | ★ check | `bash .claude/scripts/perf/perf.sh ISTL-7711 compare` → `work/ISTL-7711/perf/compare.md` | initial Δ = 0, no lazy chunk larger, firebase/messaging chunk named with size — not e2e: dist sizes | `*` |
| Toolchain stays green · Install, build, lint, suite exit 0 | AC10 | ★ check | `npm ci` · `npm run build:prod` · `fe-check.sh ISTL-7711 lint suite` | all exit 0; no NG8113 in touched files; patch-package line for `ngx-material-timepicker+13.1.1.patch` — not e2e: a build | `*` |
| Neighbouring pages keep rendering · Signup step-line and phone step | AC11 | ★ verify·e2e | `UI-REGISTRATION-FLOW-01` existing · `pages/registration/registration.page.ts`, `step-5-add-phone-number.step.ts` | the flow passes through the step line and the phone step to `/book-demo` → `/leads` | `src/app/pages/auth/**` |
| Neighbouring pages keep rendering · Issue-create refund flow with its upsell offer | AC11 | verify·manual | running app http://localhost:4207/issue-create as `ilya-wholesaler@` | refund flow renders, result shows `app-upsells-offer` → `app-lead-checkout-upsell-lead-item`, console clean | `src/app/pages/issue-create/**`, `src/app/shared/components/upsells-offer/**` |
| Neighbouring pages keep rendering · Admin provider page | AC11 | verify·manual | http://localhost:4207/providers → a provider as `ilya-admin@` | renders, console clean, no payout-breakdown remnant | `src/app/pages/admin/providers/**` |
| Neighbouring pages keep rendering · subscription2 and premium2 | AC11 | verify·manual | http://localhost:4207/autobuy-coupon-club · /premium/:id as `ilya-wholesaler@` (the `/subscription2` and `/premium2` URLs do not exist — verify gate 2026-10-15) | both render, console clean | `src/app/pages/subscription2/**`, `src/app/pages/premium2/**` |
| Neighbouring pages keep rendering · event-balance-packages is unreachable | AC11* — the page's route is commented out, so it cannot be smoked; its kept sections are proven by the AC1 import check | check | `grep -n 'event-balance-packages' src/app/core/components/main/main.routes.ts` | only hit inside the `/* … */` block → 🟤 SKIPPED (unrouted page) | `src/app/pages/event-balance-packages/**` |
| Neighbouring pages keep rendering · Leads feed with its filters | own — leads-filters lost a directive file; the slot stays | verify·e2e | `UI-LEADFEED-FLOW-01` existing · `pages/lead-feed/leads-feed.page.ts` | passes unchanged | `src/app/shared/components/leads-filters/**` |
