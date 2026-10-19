# Capability: Dependency hygiene
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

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

_Provenance:_ ISTL-7711 · check · `grep -c 'sections/section-' src/app/pages/event-balance-packages/event-balance-packages.component.ts` · ISTL-7711 · check · `grep -n 'select="\[leads-filters-export\]"' src/app/shared/components/leads-filters/leads-filters.component.html` · ISTL-7711 · check · `grep -n 'signup/components/signup-step-line' src/app/pages/auth/signup/signup.component.ts` · ISTL-7711 · check · `grep -rn -E '<folder>|<Class>|<selector>' src --exclude='*.spec.ts'` · ISTL-7711 · check · `grep -rn -E 'app-provider-payout-breakdown|app-auth-fb|app-issue-create-refund-banner-ai|ExitIntentDialogComponent|settings-about.module' src/app --exclude='*.spec.ts'`

### Requirement: Dead scaffold is decided, not left behind
The source SHALL reference neither `subscription-cards` nor `micro-survey-widget` outside their own folders, and the ticket SHALL carry each block's decision with its author/task.

#### Scenario: Neither block is referenced
- Given micro-survey-widget is deleted with its `FOCUS_REVEAL` entry (and subscription-cards does not exist on this branch) · When `grep -rln "subscription-cards\|micro-survey-widget" src/app` runs · Then it lists 0 files

#### Scenario: Decision per block recorded in the ticket
- Given the owners answered · When the FE-IMPACT text is read · Then it names micro-survey-widget → ISTL-7537 with the verdict, and subscription-cards → dev-only commits 83e5c985f / 8adefd445 with its author, the verdict and where the deletion happens

_Provenance:_ ISTL-7711 · check · `grep -rln "subscription-cards|micro-survey-widget" src/app` · ISTL-7711 · check · `work/ISTL-7711/ISTL-7711-FE-IMPACT.md` § AC2

### Requirement: Toolchain stays green after the cleanup
After the cleanup `npm ci`, `npm run build:prod`, `npm run lint` and the unit suite SHALL all exit 0.

#### Scenario: Install, build, lint, suite exit 0
- Given the round's tree · When `npm ci`, `npm run build:prod`, `fe-check.sh ISTL-7711 lint suite` run · Then each exits 0, the build prints no NG8113 for a touched file, and `postinstall` applied `patches/ngx-material-timepicker+13.1.1.patch`

_Provenance:_ ISTL-7711 · check · `npm ci`

### Requirement: Bundle does not grow from the cleanup
The production bundle SHALL be no larger after the cleanup, chunk by chunk, and the chunk carrying `firebase/messaging` SHALL be named with its size.

#### Scenario: Chunks byte-stable
- Given `perf.sh ISTL-7711 before` on the untouched tree and `after` on the round's tree · When `compare` runs · Then the initial total Δ is 0, no lazy chunk is larger, and `compare.md` records the chunk that lists `node_modules/firebase/messaging` with its size

_Provenance:_ ISTL-7711 · check · `bash .claude/scripts/perf/perf.sh ISTL-7711 compare`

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

_Provenance:_ ISTL-7711 · `UI-LEADFEED-FLOW-01` · e2e · ISTL-7711 · `UI-REGISTRATION-FLOW-01` · e2e · ISTL-7711 · verify · running app http://localhost:4207/issue-create as `ilya-wholesaler@`, http://localhost:4207/providers → a provider as `ilya-admin@`, http://localhost:4207/autobuy-coupon-club · /premium/:id as `ilya-wholesaler@` · ISTL-7711 · check · `grep -n 'event-balance-packages' src/app/core/components/main/main.routes.ts`
