---
ticket: ISTL-7711
type: Task
generated: 2026-10-20T06:46:41+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7711 — [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7711

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-09-28  |  **Updated:** 2026-10-19  |  **Labels:** —

## Description

Context

The import graph from main.ts shows ~79 ts files (plus their html/scss) that nothing reaches. Verified on dev bbc557a58 (2026-09-25): every path exists, there are no live imports, only mentions in comments. src/app has 2404 ts files without specs in total. esbuild already drops these files from the bundle, so the user gets nothing from this — with one exception: if a component turns out to be declared in some NgModule, that module's chunk shrinks by a few KB. Next to that, dev (2026-09-25) has two blocks of new code with no import and no selector usage outside their own folders — shared/components/subscription-cards/ (component, store, feature, 7 child components, enum; 13 files) and pages/coupon-club/components/micro-survey-widget/ — and one route without an entry point: bookmarks-leads (core/components/main/main-routing.module.ts:620, line 613 when the plan was written) has no routerLink or navigate call anywhere in src/app and can only be reached by a direct URL (a browser bookmark or an external link — emails, support articles). auto-match-signup, listed in the same plan item, is the guest AutoMatch landing (

PB-123
Done

), gets external traffic, is alive and is not part of this ticket.

On the dependency side: of the five packages the plan marked for removal, angular2-text-mask and @firebase/messaging are already gone (

ISTL-7622
Done

), but package.json still lists zod ^3.23.8, crypto-js ^4.2.0 and memoize-one ^6.0.0 — 0 imports in src/ and scripts/; zod additionally adds noise to npm outdated (4.x is available). After the Angular upgrade nobody has updated the non-Angular packages systematically. Per npm outdated (2026-09-25) the following are available within semver: @angular/ 22.1.6→22.2.0, dompurify 3.4.16, driver.js 1.4→1.8, @uploadcare/file-uploader 1.27→1.34, @growthbook/growthbook 1.7, @types/google.maps 3.66, socket.io-client 4.8.4 (closes the high in socket.io-parser), prettier 3.9.9, typescript-eslint 8.70.1, jsdom 30.1.1, moment 2.31, @intercom/messenger-js-sdk 0.0.20, browserslist/caniuse-lite, zone.js 0.15→0.16 (minor). npm audit reports 79 vulnerabilities (65 moderate, 11 high, 3 critical), most of them transitive. lint-staged ^15.5.0 is installed, latest is 17.5.1 (the plan targeted 16); the config lives in .lintstagedrc (.ts → eslint --fix, {{*.

{html,scss}
→ prettier --write}}); husky 9.1.7 is fine. New majors have appeared outside the plan: eslint 9.39→10.11, vitest/@vitest/coverage-v8 4.1→5.0, prettier-eslint 16→17 (the only direct high in npm audit, via @typescript-eslint/parser), typescript 6.0→7.0 (a separate TS7 ticket per CLAUDE.md gotcha 11, not here). firebase ^11.4.0 (11.10 installed), latest is 12.19; the only consumer is src/app/core/components/main/main.component.ts, the imports are already modular (firebase/app, firebase/messaging), major 12 dropped the compat layer so modular imports tree-shake better, and npm audit reports high @grpc/grpc-js and critical protobufjs coming transitively through firebase 11. ckeditor5 (npm) stays deliberately (gotcha 17); the 5 @fortawesome/* packages are removed by 

ISTL-7702
Ready for Deploy on STG

.

For the user almost nothing is visible: 20–50 KB less in the chunk that carries messaging (plan estimate) and one lazy chunk fewer if bookmarks-leads is dead. For the team: −~79 ts files of 2404 (~3 %) plus −14 files of dead scaffold, faster ng build/ng lint/ng test on CI (plan estimate: 10–20 s per build), fewer files for the schematics in 

ISTL-7713
Ready for FE

to process and nothing dead for them to rewrite that nobody would test by hand; a cleaner lock file, a shorter npm ci, less noise in npm outdated/npm audit, fewer high/critical findings, fresh types, current tooling and groundwork for the major upgrades. Delete the unreachable code, settle the unreferenced new code and the dead route, and bring the dependencies up to date in several small PRs with one owner of package.json per sprint.

Changes

The sub-sections below map 1:1 to separate PRs, in execution order. Steps 1, 2 and 3 are code cleanups; 4 → 5 → 6 → 7 all touch package.json and go one after another, each merged immediately.

FE — ispeedtolead-fe

1. Remove unreachable code: dead components, services, interfaces (batch 1)

Delete (components together with html/scss/spec):

- core/components/header-new/header-referral/, core/components/sidebar/sidebar-referral/

- modules/ai-search/components/ai-search-divider/

- modules/search-filters/components/filters-label/

- modules/properties/pages/property-subscription/property-subscription-single/property-subscription-single-calendly/

- pages/admin/providers/provider/provider-payout-amount/provider-payout-breakdown.component.ts (+ the commented-out <app-provider-payout-breakdown in provider.component.html:815)

- pages/admin/subscriptions/components/zips-mode-confirm-dialog/

- pages/admin/prices/prices-category/prices-category.store.ts

- pages/admin/lead-hub/hub-type-filter/ — if not already removed in 

ISTL-7705
Ready for test on STG

- pages/auth/components/auth-fb/ (+ the comment in auth-or.component.html:5), pages/auth/components/signup-step-line/ (the live copy is pages/auth/signup/components/signup-step-line/, imported in signup.component.ts:40 — leave it), pages/auth/signup/signup-steps/signup-phone/ (the live copy is pages/auth/signup/signup-phone/, imported in signup-flow-test-a/b/c — leave it)

- {{pages/event-balance-packages/sections/section-
{93,111,112,113,116,119,121,122,123,124,125,126,128}
/}} — keep 127, 130–136 and 138, which event-balance-packages.component.ts:2–10 imports

- pages/issue-create/components/issue-create-refund-banner-ai/ (+ the comment in issue-create-refund-flow.component.html:15)

- pages/premium2/premium-welcome/

- pages/subscription2/components/subscription-lead-price/subscription-lead-price-details/

- shared/components/modals/call-r-integration/, shared/components/modals/exit-intent-dialog/ (+ the commented-out block in signup.component.ts:~105)

- shared/components/sms-code-input/

- shared/components/subscribe-to-notifications/ — component, service, model, 2 pipes

- shared/components/upsells-offer/lead-checkout-upsell-lead-item/ — a 27-file duplicate (the plan said "14"); the working copy shared/components/lead-checkout-upsell-lead-item/ is imported in upsells-offer.component.ts:30

- shared/components/lead-components/lead-name-old/, lead-not-found-old/, lead-status-info-old/lead-status-info.module.ts, lead-call-details-old/lead-summary-feedback/ (these 4 have no import even from the old card — safe to delete regardless of the A/B decision)

- shared/ui/form/istl-price-filter/ (3 files)

- shared/pipes/balance-transform-text/ (module + pipe)

- core/services/facebook.service.ts, core/services/openings.service.ts

- core/interfaces/: autorefund-settings.model.ts, faq.model.ts, opening-plan-order.model.ts, opening-plan.model.ts, opening-transaction.model.ts, openings-analytic.model.ts, order-call-progress.interface.ts, premium-products.model.ts, range.ts, states-prices.model.ts, auth/fb-authorize.interface.ts

- modules/properties/classes/property-types.ts (the only match is the selector app-email-campaigns-property-types — a different component), shared/classes/provider-fields.ts

- shared/components/leads-filters/directives/leads-filters-export.directive.ts (keep the ng-content select="[leads-filters-export]" in leads-filters.component.html:1138)

- the commented-out my-account in pages/buyers/buyers-routing.module.ts:11

Before deleting each path: grep -rn across src for the folder/class/selector name, specs excluded — must be 0 live hits. Two PRs recommended: (1) components/pipes/UI, (2) services/interfaces/classes — so the diff stays readable.

2. Decide and clean up unreferenced new code: subscription-cards, micro-survey-widget

- Via git log – <folder> find the task/author of each block and ask: wire it up, keep it for a specific task with a link, or delete it.

- "Wire up" → a separate feature task, not this one.

- "Keep" → record in the task/PR the ticket number that will wire it up; deadline — before 

ISTL-7713
Ready for FE

.

- "Delete" → git rm both folders, npm run build:prod && npm run lint && npm test; subscription-cards-cancel.feature.ts then drops out of ISTL-7701's list.

3. Confirm and remove dead route bookmarks-leads

- Ask product/marketing whether anything external links to /bookmarks-leads (email campaigns, support, Intercom articles). Where possible, check Amplitude/GA for views of this path over the last 90 days.

- If dead: remove the route from main-routing.module.ts:620, the page/module it points to, and everything that becomes unreachable afterwards (grep by module/component name).

- If alive: close this step with a comment stating where the traffic comes from.

4. Remove unused npm packages: zod, crypto-js, memoize-one

- Before removing, verify against the built bundle by data (string literals / object keys), not by grep over src/ (gotcha 18): npm run build:prod, then search for string traces of zod/crypto-js/memoize-one in dist/*/.js.

- npm uninstall zod crypto-js memoize-one (plus @types/crypto-js if present); keep buffer@5, @testing-library/dom, luxon/@types/luxon, patch-package (deliberate, see CLAUDE.md gotcha 5).

- Do not use --legacy-peer-deps or npm run install-packages — the lock must pass npm ci.

- Record npm audit before/after in the ticket. No other package.json changes in this PR.

5. Semver-minor and patch updates for non-Angular packages

- npm update within semver for the non-Angular packages in one PR; @angular/* to 22.2.x via npx ng update @angular/core @angular/cli @angular/cdk @angular/material (minor) — same PR or a separate one.

- Amplitude (@amplitude/*) is pinned exact per 

ISTL-7639
Done

— bump deliberately in a separate commit, or leave as is.

- npm audit after the update; record the result (count per severity) in the ticket; npm audit fix without --force.

- Check that patch-package (postinstall) still applies patches/ngx-material-timepicker+13.1.1.patch.

6. Upgrade lint-staged 15 → 17 (tooling majors)

- npm i D lint-staged@17; check the config changes (.lintstagedrc format, behaviour with -fix); verify the pre-commit hook on a real commit.

- prettier-eslint@17 — separate commit, if it closes the high in the audit and does not break eslint-plugin-prettier.

- eslint 10 and vitest 5 — not in the plan; either separate tickets after a decision, or record them as "deferred" (angular-eslint 22.5 and @angular/build:unit-test must support those majors — check peers before starting).

7. Upgrade firebase 11 → 12

- npm i firebase@12; check the v12 changelog for firebase/app + firebase/messaging (getMessaging, getToken, onMessage, the firebase-messaging-sw.js service worker in src/).

- Check firebase-messaging-sw.js — if it has compat imports (firebase/compat/*), replace them with modular imports or the CDN v12 build.

- Run npm audit and record whether @grpc/grpc-js / protobufjs are gone.

Out of scope

- core/preloading/flag-based-preloading.strategy.ts — goes into 

ISTL-7710
Code review

in place of NoPreloading (app-routing.module.ts:260).

- lead-card-old and the rest of *-old — kept for a possible A/B.

- MyHammerConfig — already removed in 

ISTL-7622
Done

.

- lead-save-old and guarantee-details — marked dead in the plan, but LIVE on dev (imported from lead-item-actions.feature.ts:8–9); they are not part of this ticket and must not be excluded from 

ISTL-7701
Ready for test on STG

either.

- auto-match-signup — guest AutoMatch landing (

PB-123
Done

), alive, stays.

- rxjs 7.8 (keep), swiper (pinned, major — 

ISTL-7702
Ready for Deploy on STG

), ckeditor5/@ckeditor/ckeditor5-angular and @syncfusion/* (deliberately not upgraded, gotcha 17), ngx-material-timepicker (patch-package, 

ISTL-7716
Ready for FE

), @survicate 27→28 (major).

- typescript 6.0→7.0 — separate TS7 ticket (CLAUDE.md gotcha 11).

Technical notes

- Order: steps 1 and 2 first — they block nothing, depend on nothing and must be closed BEFORE 

ISTL-7713
Ready for FE

(standalone schematic) and 

ISTL-7717
Ready for FE

. Step 3 whenever product answers. Then the package.json chain 4 → 5 → 6 → 7: step 5 after step 4 so nothing that is about to be removed gets updated; step 7 as its own PR.

- Several small PRs. package.json/package-lock.json has one owner per sprint — it is also edited by 

ISTL-7699
Ready for test on STG

(@fontsource/*), 

ISTL-7698
Done

(@googlemaps/markerclusterer), 

ISTL-7701
Ready for test on STG

(eslint-plugin-rxjs-x) and 

ISTL-7702
Ready for Deploy on STG

(swiper); every package.json PR is merged immediately.

- Step 1 does not touch package.json, index.html, styles.scss or main.component.ts.

- Step 7: main.component.ts is a 1000+ line file also edited by 

ISTL-7697
Done

and 

ISTL-7693
Done

. Here the change is only in the imports / messaging initialisation — do it after those branches are merged, or strictly sequentially.

- Step 2: coupon-club is actively changing — agree with the branch owner before deleting micro-survey-widget.

- Step 3 edits main-routing.module.ts (917 lines) — the same file as 

ISTL-7710
Code review

. Merge before or after it, not in parallel.

- Open question: owners of the respective tasks / product — for subscription-cards and micro-survey-widget: wire up, keep for a specific task, or delete.

- Open question: product — is /bookmarks-leads used from outside (emails, support)? Do not remove without confirmation.

- Open question: FE lead — take the majors outside the plan (eslint 10, vitest 5) into work, or record them as deferred.

Dependencies

- Blocks 

ISTL-7712
Ready for FE

— Isolate the old lead card.

- Blocks 

ISTL-7713
Ready for FE

— Schematics under merge freeze.

- Blocks 

ISTL-7717
Ready for FE

— Critical CSS.

- Related: 

ISTL-7710
Code review

— Route preloading (shared files, merge sequentially).

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned FE
Ilya Bielov

### Acceptance criteria
1. For every removed path in sub-task 55, grep -rn across src (specs excluded) for its folder/class/selector name returns 0 live hits.

2. grep -rln "subscription-cards|micro-survey-widget" src/app → 0 hits outside their own folders (or a live import, if the decision was to wire them up); the decision for each block (with author/task reference) is recorded in the ticket.

3. Product confirmation for /bookmarks-leads is recorded; if removed, dist contains no chunk for the former page and opening /bookmarks-leads shows the application's 404 page.

4. grep -c "zod|crypto-js|memoize-one" package.json → 0; grep -c over dist/ for the package names → 0 both before and after (confirms the bundle did not change).

5. npm audit counts before/after are recorded per package.json PR; after sub-task 58 it shows fewer high/critical than 11/3; after 59 it no longer lists prettier-eslint; after 44 it no longer lists protobufjs / @grpc/grpc-js.

6. patches/ngx-material-timepicker+13.1.1.patch still applies on npm ci.

7. Pre-commit: change a .ts and a .scss file and commit — eslint and prettier run on them.

8. Push notifications on testing-1: permission prompt, token retrieval, message in the foreground and via the service worker; the webview scenario works.

9. ng build --stats-json before/after: initial and lazy chunk sizes are unchanged or smaller; the size of the chunk containing firebase/messaging is recorded.

10. npm ci, npm run build:prod, npm run lint and npm test are green after every PR.

11. Smoke on testing-1: signup (/signup, step-line and phone step work), issue-create refund flow, admin providers/provider, event-balance-packages, subscription2, premium2, lead-checkout order-complete upsells; Amplitude events (if bumped), Uploadcare upload, driver.js tour, GrowthBook flags, socket notifications, Intercom.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **блокує** `ISTL-7712` — [Refactor&Optimization] Isolate the old lead card: move shared pieces out of *-old folders, decouple the upsell item and Game Mode card *(Ready for FE)*
- · **блокує** `ISTL-7713` — [Refactor&Optimization] Schematics under merge freeze: standalone, bootstrapApplication, signal inputs/outputs, inject and host metadata, stable track keys *(Ready for FE)*
- · **блокує** `ISTL-7717` — [Refactor&Optimization] Critical CSS: split styles.scss into components, move Material overrides to mat.*-overrides() tokens *(Ready for FE)*
- · **пов'язаний** `ISTL-7710` — [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group *(Code review)*
- · **пов'язаний** `ISTL-7726` — [TEST] [Refactor&Optimization] Remove commented-out console.log calls in core *(Dev Backlog)*

### `ISTL-7712` — [Refactor&Optimization] Isolate the old lead card: move shared pieces out of *-old folders, decouple the upsell item and Game Mode card

**блокує**  |  Task  |  Ready for FE  |  пріоритет Medium  |  Andrii Malamuzh

Context

The old lead card (pages/leads/leads-list/lead-card-old plus 37 folders shared/components/lead-components/-old, 59 ts files without specs in total) was kept in the repo for a possible A/B test; it has already been removed from leads-list.module.ts. The plan assumed that after that the whole tree becomes unreachable. On dev it is not: 18 of the 37 folders are imported by live code, including 7 modules outside the old card that pull components, types or services from -old folders, although those things are not "old" but shared. Because of this esbuild pulls parts of *-old into user-facing chunks (/leads, leads-filters, order-edit, lead-status, webview). 19 folders have no external …

**Acceptance criteria:**
1. ng build --stats-json before/after: the /leads, order-edit and webview chunks contain no modules with -old/ in the path; the checkout, thank-you, auth and game-mode chunks contain no files from -old/; the KB difference is recorded in the ticket.

2. grep -rln "lead-components/[a-z-]-old/|lead-card-old/" src/app outside the -old / lead-card-old folders → 0. …

### `ISTL-7713` — [Refactor&Optimization] Schematics under merge freeze: standalone, bootstrapApplication, signal inputs/outputs, inject and host metadata, stable track keys

**блокує**  |  Task  |  Ready for FE  |  пріоритет Medium  |  Andrii Malamuzh

Context

On dev, after the Angular 22 upgrade, there are still 320 files with @NgModule (258 with declarations) and 333 components with standalone: false out of 1296. esbuild sees the module's whole imports: [] rather than the component's real dependencies, so lazy chunks pull in components "just in case". @angular-eslint/prefer-standalone is off (eslint.config.*:33), so nobody catches new NgModules. main.ts is already on {{platformBrowser().bootstrapModule(AppModule, 

{ applicationProviders: [provideZoneChangeDetection()] } …

**Acceptance criteria:**
1. grep -rl "standalone: false" src/app | wc -l → 0; grep -rl "@NgModule" src/app | wc -l → 0 (or only explicitly justified ones).

2. grep -rn "HTTP_INTERCEPTORS|withInterceptorsFromDi|bootstrapModule|AppModule" src → 0.

3. grep -rE "@Input(|@Output(" src/app | wc -l → 0.

4. grep -rE "constructor((private|public|protected|readonly)" src/app | wc -l → 0; grep -rE "@HostListener|@HostBinding" src/app | wc -l → 0.

5. grep -rE 'track \$index' src/app --include='*.html' | wc -l — only static lists remain; the count is documented in the PR.

6. In DevTools (Elements), adding/removing an item in the cart and in the filters re-renders only the affected nodes; focus and animations are not reset. …

### `ISTL-7717` — [Refactor&Optimization] Critical CSS: split styles.scss into components, move Material overrides to mat.*-overrides() tokens

**блокує**  |  Task  |  Ready for FE  |  пріоритет Low  |  Andrii Malamuzh

Context

src/styles.scss has grown to 4423 lines (3971 in the plan), plus 4 assets/css/* files in angular.json styles (ripple, button, ams-button, ai-button). The built styles.css on dev is 192 KB and is loaded and parsed before first render on every page, while a given page needs 10–20 % of it. ::ng-deep 1073 and !important 573 in SCSS (395 in src/app) — moving styles into components without cleaning these up will make something come loose on another page. This is the last task of the plan precisely because it rewrites styles.scss entirely. …

**Acceptance criteria:**
1. grep cE "\.(mat|mdc)" src/styles.scss src/theme/*.scss — before/after numbers recorded in the PR; the remainder is documented in CLAUDE.md as a known risk for the next Material upgrade.

2. Visual smoke of the Material components: buttons, form-field, select, dialog, snackbar, datepicker, radio, expansion panel, slide-toggle on desktop and mobile — no visual difference.

3. ng build -configuration production → dist/stl/browser/styles*.css size recorded before/after (reference point: 192 KB before 

ISTL-7700
Done

); the after value is 50–70 % below the value measured after 

ISTL-7700
Done

.

4. Lighthouse on /leads, /, /pro-plan: FCP and "Reduce unused CSS" recorded before/after. …

### `ISTL-7710` — [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group

**пов'язаний**  |  Task  |  Code review  |  пріоритет Medium  |  Ilya Bielov

Context

app-routing.module.ts:260 sets preloadingStrategy: NoPreloading, so every first entry into a section is a network request for its chunk — 300–800 ms of empty content on 4G. core/preloading/flag-based-preloading.strategy.ts exists (providedIn root, loads routes with data.preload === true) but is not wired up; the flags sit on leads (main-routing.module.ts:38), properties-routing.module.ts:13 and properties/pages/pages-routing.module.ts:10,14,20. PreloadAllModules is not an option: 207 lazy points and 66 imports from pages/admin in main-routing.module.ts (917 lines) mean 3–6 MB of background traffic. UserStore.isAdmin (computed, user.store.ts:55) already exists; routes have no …

**Acceptance criteria:**
1. Network on /leads after start: a regular user sees ~0.5–1 MB of background traffic, only tier 1/2 chunks, 2 in parallel, starting after idle; an admin sees more, including admin chunks; with DevTools "Slow 3G" / Data Saver there are zero background requests.

2. Transition /leads → my-leads after preload: no request for a JS chunk.

3. DevTools Network: hovering a sidebar item that leads to a route without a flag (e.g. subscription2) fetches its chunk before the click; hovering again fetches nothing; with Data Saver nothing is fetched.

4. Keyboard: Tab onto a menu item also triggers the preload (focus); AXE reports no new errors. …

### `ISTL-7726` — [TEST] [Refactor&Optimization] Remove commented-out console.log calls in core

**пов'язаний**  |  Task  |  Dev Backlog  |  пріоритет Low  |  Dmytro Ovcharenko

Context

src/app/core contains 10 commented-out console.log(...) lines left over from debugging, for example main.component.ts:501, :505, flag-based-preloading.strategy.ts:9, orders.service.ts:436, dom-purify-sanitize.service.ts:113. They do not run, but they add noise to the most-read files and show up in every grep for real logging.

Once removed, core has no dead debug lines and a grep for console.log in core returns only real calls (none today).

Changes

FE — ispeedtolead-fe

The sub-sections below map 1:1 to separate PRs, in execution order.

1. Remove commented-out console.log lines in core …

**Acceptance criteria:**
1. grep -rn "// console.log" src/app/core --include='*.ts' returns 0 lines.

2. No behaviour change: npm run lint, npm test and npm run build:prod pass.

3. The diff contains only deleted comment lines and, where applicable, the empty blocks they left.

## Development (PRs / branches — Jira dev panel)

- **#937** `MERGED` — [ISTL-7711] refactor(cleanup): delete dead code and unreachable files
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/937  ·  `feature/ISTL-7711-dead-code-dependencies-unreachable-files` → `dev`  ·  updated 2026-10-19
- **#884** `MERGED` — [ISTL-7698] index.html cleanup: dead scripts out, third-party scripts on demand
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/884  ·  `feature/ISTL-7698-index-html-cleanup-dead-scripts` → `dev`  ·  updated 2026-10-05
- branch `feature/ISTL-7711-dead-code-dependencies-unreachable-files` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7711`; context+captions: `attachments/INDEX.md`)

- `34186` ISTL-7711-FE-IMPACT.md — application/octet-stream — 8483 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

The import graph from {{main.ts}} shows ~79 ts files (plus their html/scss) that nothing reaches. Verified on dev {{bbc557a58}} (2026-09-25): every path exists, there are no live imports, only mentions in comments. {{src/app}} has 2404 ts files without specs in total. esbuild already dr
  - after:  h2. Context

The import graph from {{main.ts}} shows ~79 ts files (plus their html/scss) that nothing reaches. Verified on dev {{bbc557a58}} (2026-09-25): every path exists, there are no live imports, only mentions in comments. {{src/app}} has 2404 ts files without specs in total. esbuild already dr
- **Acceptance criteria** edited by Dmytro Ovcharenko *(2026-09-29)*
  - after:  # For every removed path in sub-task 55, {{grep -rn}} across {{src}} (specs excluded) for its folder/class/selector name returns 0 live hits.
# {{grep -rln "subscription-cards\|micro-survey-widget" src/app}} → 0 hits outside their own folders (or a live import, if the decision was to wire them up); 
- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

The import graph from {{main.ts}} shows ~79 ts files (plus their html/scss) that nothing reaches. Verified on dev {{bbc557a58}} (2026-09-25): every path exists, there are no live imports, only mentions in comments. {{src/app}} has 2404 ts files without specs in total. esbuild already dr
  - after:  h2. Context

The import graph from {{main.ts}} shows ~79 ts files (plus their html/scss) that nothing reaches. Verified on dev {{bbc557a58}} (2026-09-25): every path exists, there are no live imports, only mentions in comments. {{src/app}} has 2404 ts files without specs in total. esbuild already dr
- 👤 assignee changed 3× — latest — → **Ilya Bielov** by Ilya Bielov *(2026-10-19)*

_Status: 12 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7622`
- `ISTL-7639`
- `ISTL-7693`
- `ISTL-7697`
- `ISTL-7698`
- `ISTL-7699`
- `ISTL-7701`
- `ISTL-7702`
- `ISTL-7705`
- `ISTL-7716`
- `PB-123`

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 2 PR(s), 1 branch(es)
- [x] Related tickets fetched — 5/5 deep
- [x] Custom fields scanned — 4 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 24 events, 3 content edit(s), 3 assignee move(s), 0 reopen(s), 12 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 11 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
