# ISTL-7711 — [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-26** (round 3: `/bookmarks-leads` removed) · PR [#954](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/954) → `dev` · branch `feature/ISTL-7711-dead-code-dependencies-unreachable-files` · commit `b31dd2f36`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
The ticket ships in four PRs, all to `dev`.

- **Round 1 — PR [#937](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/937), merged to `dev` 2026-10-19.** 146 files that no live code reaches were deleted: unreachable components, pipes and UI blocks (referral header/sidebar, Facebook auth, exit-intent dialog, subscribe-to-notifications, a 27-file duplicate of the upsell lead item, the unused price filter, 13 unimported event-balance sections and more), unused interfaces/models, helper classes, the Facebook service, an unused export directive and the coupon-club micro-survey widget. Commented-out blocks that still named the deleted code went with them.
- **Round 2 — PR [#943](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/943).** Dependencies brought up to date: Angular 22.1.6 → 22.2.3 (zone.js 0.16.3), firebase 11.10.0 → 12.19.0 with the messaging service worker on the matching CDN build 12.19.0, eslint 9 → 10 (with `@eslint/js` now listed explicitly), vitest / coverage 4 → 5, lint-staged 15 → 17, prettier-eslint 16 → 17, semver updates (dompurify 3.4.17, socket.io-client 4.8.4, Uploadcare 1.35.1, GrowthBook 1.8.0, moment 2.31.0, jsdom 30.1.3, prettier 3.9.10, typescript-eslint 8.70.1). zod, crypto-js and memoize-one are removed from `package.json`. `overrides: { "idb": "8.0.0" }` is added. In code: the commented-out `registerCRMPopUp()` block is removed from `main.component.ts`, and the leads-filters unit spec now imports its NgModule so it compiles under the new toolchain.
- **Lint follow-up — PR [#953](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/953), merged to `dev` 2026-10-26.** eslint 10 and prettier 3.9 from round 2 flagged files nobody had edited, so `dev` lint went red after PR #943; the formatting and dead initial values (`no-useless-assignment`) were fixed, with no behavior change.
- **Round 3 — PR [#954](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/954).** The `/bookmarks-leads` route is removed (product confirmed: no links point to it, 0 views in the last 30 days). The old URL now shows the 404 page. `/saved-leads` and `/saved-properties` are unchanged. The same lint clean-up is applied to the remaining files eslint 10 re-judges.

For a user nothing else is meant to look different. What a tester may notice: push notifications now run on firebase 12.

## Why it was built this way
- **Only code with zero live references was deleted (round 1).** Where a block exists twice (`signup-step-line`, `signup-phone`, `lead-checkout-upsell-lead-item`), only the unimported copy went. 9 event-balance sections the (unrouted) page still imports were kept.
- **No override for `@grpc/grpc-js`.** firebase pins its `@firebase/*` packages exactly; forcing a different grpc-js under those pins is an untested combination, so the high finding is recorded rather than patched (see Risk).
- **`overrides idb@8.0.0`.** After firebase 12 the bundle carried four copies of `idb` (idb 8 plus three idb 7.1.1 nested under `@firebase/app`, `installations`, `messaging`). The override leaves one copy. `@firebase/*` only call `openDB`/`deleteDB`, which idb 8 keeps, but it does bend firebase's exact pins — which is why push notifications were re-checked after it (see How to verify).
- **Messaging service worker uses the CDN compat build 12.19.0**, not a rewrite to modular imports: the SW is a plain static asset with no bundling step. App code already used modular `firebase/app` + `firebase/messaging` imports and needed no change.
- **Bundle growth is attributed, not rolled back.** The updates made the bundle slightly larger (numbers below); every byte of growth is traced to a package or to chunk re-splitting, and pinning packages back would undo the updates the ticket asks for.
- **Angular 22.2 migrations were run** (`ng update --migrate-only` for core, cdk, material from 22.1.6): they changed no files.
- **Left as is on purpose:** `@amplitude/*` stay exact-pinned (ISTL-7639); `@intercom/messenger-js-sdk` stays 0.0.14 — its range `^0.0.14` does not admit 0.0.20, so the update listed in the ticket did not happen; `zod` still exists in `node_modules` as a dependency of `@angular/cli`/`@angular/forms` (only the direct dependency was removed). Two injected services that are no longer used (`hideOnScroll` in `main.component.ts`, `growthBookService` in `signup.component.ts`) were left untouched.

- **`/bookmarks-leads` removed, its page kept.** The «My list» page component stays: `/saved-leads` and `/saved-properties` render it. So the bundle loses the route, not a chunk.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
Opening `/bookmarks-leads` now shows the 404 page (logged in or as a guest — a guest is no longer sent to sign-up for this URL). `/saved-leads` and `/saved-properties` work as before. The push-notification flow is unchanged in behaviour: after permission is granted the messaging service worker registers and the token is posted to `POST /api/push_tokens`; with permission not granted no token is requested; in the webview the player ID is posted without an FCM token request.

## Visual changes
None.

## Risk & regressions
- **Push notifications (round 2)** — the main risk: firebase major + the `idb` override. Checked on the final tree: SW `/firebase-messaging-sw.js` active with firebase 12.19.0, Firebase installation and FCM registration requests 200, token POST to `/api/push_tokens` 200 (a repeated identical token → 400 "Token already exists", expected), firebase IndexedDB databases open, no Firebase/idb errors in the console; permission-denied and webview paths behave as before. **Not verified:** clicking the browser permission prompt itself, and real message delivery (foreground and background) — that needs a real FCM send and is left to QA on testing-1.
- **npm audit (AC5)**, high / critical / total from the audit reports:

  | step | high | critical | total |
  |---|---|---|---|
  | before | 22 | 5 | 93 |
  | after removing zod / crypto-js / memoize-one | 22 | 5 | 93 |
  | after semver updates + `npm audit fix` | 14 | 1 | 76 |
  | after tooling majors (lint-staged, prettier-eslint, eslint, vitest) | 8 | 1 | 70 |
  | after firebase 12 (final tree, also with the idb override) | 8 | 1 | 70 |
  | re-check 2026-10-26, same lock (the npm advisory DB moved) | 5 | 1 | 68 |

  On 2026-10-26 the same lock reports 4 fewer high (braces, micromatch, find-yarn-workspace-root, patch-package no longer flagged) and new entries for vite (high) and @angular/build (low); plus 1 low.

  prettier-eslint and protobufjs are no longer in the audit. `@grpc/grpc-js` stays (high, fixed only in ≥1.13.6) via firebase@12.19.0 → @firebase/firestore@4.17.2 → @grpc/grpc-js@1.9.16, so the "no grpc-js" part of AC5 stays open. The remaining critical is swiper (out of scope, ISTL-7702). Out-of-scope pinned packages kept identical versions: ckeditor5 46.1.1, @ckeditor/ckeditor5-angular 10.1.0, @syncfusion/ej2-angular-kanban 31.2.12, @survicate 27.1.16, ngx-material-timepicker 13.1.1, rxjs 7.8.2, swiper 11.2.5.
- **Bundle (AC9)** — "unchanged or smaller" is not met literally; the growth comes from the updated packages:
  - Initial 1862.3 → 1874.8 KB (+12.5, gzip 535.6 → 539.1); lazy 15130.8 → 15210.6 KB (+79.8) in 464 → 447 files; CSS unchanged (96.9 KB). These figures were taken before the idb dedupe, which only removes bytes.
  - All `.js` after the dedupe: 497 → 480 files, 17 302 606 → 17 388 879 B (+84.3 KiB). By package: Uploadcare +49.0 KiB, app code +43.4 KiB (Angular 22.2 compiler output and Uploadcare's CSS inlined into the file-uploader component — no app source changed), @angular/material +11.0, dompurify +10.9, firebase code +6.9, GrowthBook +6.4, moment +2.5, ngx-stripe +2.5, @angular/core +2.4, idb −3.6 KiB. Removing dead code added or removed no bundled modules — it was never in the bundle.
  - Chunk with `firebase/messaging` (`main.routes`): 720 906 B (704.0 KiB) → 906 035 B (884.8 KiB), +180.8 KiB. Firebase's own code in it grew +6.9 KiB (51 239 → 58 308 B) and idb +0.7 KiB; the rest is app and Angular Material modules that esbuild now places in this chunk instead of other chunks. The hoped-for 20–50 KB reduction from firebase 12 did not happen.
- **Merge to `dev`**: PR #943 conflicts with `dev` in `package.json` / `package-lock.json` (dev has dependency changes from ISTL-7699, ISTL-7701, ISTL-7702). They are resolved at merge; the peer compatibility of `eslint-plugin-rxjs-x` (dev-only) with eslint 10 can only be confirmed on the merged tree.
- **Round 1** risk is low: a deleted file still imported would break the build, and build/tsc/lint/unit suite were green; bundle byte-stable then (initial 1861.6 KB, lazy 464 → 464 files).
- No feature flags involved.

## How to verify
On `dev` / testing-1 after deploy:
- **Push notifications (AC8, needs QA):** as a fresh browser profile, log in → the permission prompt appears → allow → in DevTools › Application the `firebase-messaging-sw.js` worker is active and loads `gstatic.com/firebasejs/12.19.0`; `POST /api/push_tokens` succeeds. Send a test message to that token (Firebase console or a backend trigger): it shows while the tab is in the foreground and via the service worker when the tab is in the background. Repeat the webview scenario. Not verified before this PR.
- **Time picker above dialogs (AC6, not verified):** after the Angular CDK 22.2 update, open a time picker inside a dialog — the appointment modal on lead edit, or the deal-deadline dialog on a property page — and check the picker opens above the dialog, the chosen time lands in the field, and nothing is left on the page after the dialog closes. The timepicker patch still applies on install.
- **SDK smoke (AC11):** `/leads` as a wholesaler — socket connects, GrowthBook features load, Intercom boots; Uploadcare uploader renders on Issue create › General Question (a real file upload was not tested).
- **Pages next to deleted code:** signup (step line and phone step), Issue create › Lead Refund › upsell offer, `/autobuy-coupon-club`, `/packages` were checked; admin › Providers › provider page, `premium2`, lead-checkout order-complete upsells were **not** opened in round 2 — worth a look.
- **Pre-commit:** change a `.ts` and a `.scss` file and commit — eslint `--fix` runs on the `.ts`, prettier on the `.scss`; an unfixable eslint error blocks the commit.
- **`/bookmarks-leads` (AC3):** as a wholesaler and as a guest, open `/bookmarks-leads` → the 404 page («Sorry, page not found», «Back to home»); open `/saved-leads` → «My list» with the leads list; as an admin, `/saved-leads` redirects to `/404` as before.
- No new errors in the browser console.

Unit suite: 148 files / 1660 tests green; tsc, lint and the production build green on the final tree (round 2 as well as round 1).

## Context for whoever picks this up next
- **Still open:** AC2 — `subscription-cards` exists only on `dev` (not in `main`), so it cannot be removed from this branch; Dmytro Ovcharenko was asked on 2026-10-20 whether to wire it up, keep it (with the ticket that wires it up) or delete it — the block came from PRDT-49; no answer yet. `micro-survey-widget` was deleted in round 1. AC3 is done in round 3: `/bookmarks-leads` removed after Sergey Maystrenko confirmed (2026-10-26; Datadog RUM showed 0 views in 30 days vs 5 952 for `/leads`). AC5 — `@grpc/grpc-js` via firebase.
- The only `micro-survey-widget` mention left in `src` is a string fixture in `hide-on-scroll.service.spec.ts`, not an import.
- `LeadsFiltersComponent` is `standalone: false` and `LeadsFiltersModule` is imported nowhere in the app — the spec is its only consumer; the spec must import the module for the template to compile.
- When firebase is next updated: keep `firebase-messaging-sw.js` CDN version in step with the installed `firebase`, re-check whether the `idb` override is still needed (`npm ls idb`), and re-run `npm audit` for `@grpc/grpc-js`.
- `eslint.config.js` requires `@eslint/js`; it must stay a direct devDependency under eslint 10.
- Before deleting anything else here, check for a same-named twin folder — several blocks exist twice and only one is live. The `event-balance-packages` page is unrouted; its remaining sections go only together with the page. `*-old` lead components belong to ISTL-7712.

## Entry points
- `src/app/core/components/main/main.component.ts:132` — `MainComponent` (`app-main`) · shown on `/`
- `src/app/pages/auth/signup/signup.component.ts:63` — `SignupComponent` (`app-signup`) · shown on `/auth/signup`
- `src/app/pages/admin/lead-hub/lead-hub-edit/lead-hub-edit.component.ts:87` — `LeadHubEditComponent` (`app-lead-hub-edit`) · shown on `/lead-hub`
- `src/app/pages/coupon-club/sections/coupon-club-motivated-sellers/coupon-club-motivated-seller-card/coupon-club-motivated-seller-card.component.ts:35` — `CouponClubMotivatedSellerCardComponent` (`app-coupon-club-motivated-seller-card`) · shown on `/coupon-club`, `/coupon-club/:id`, `/couponclub`, `/webview/coupon-club`
- `src/app/shared/components/modals/churn-cancellation-dialog/churn-cancellation-dialog.component.ts:53` — `ChurnCancellationDialogComponent` (`app-churn-cancellation-dialog`)
- `src/app/shared/components/link-subscription-to-stripe/link-subscription-to-stripe.component.ts:26` — `LinkSubscriptionToStripeComponent` (`app-link-subscription-to-stripe`) · shown on `/DealSpeed/subscription/my`, `/DealSpeed/subscription/my/:id`, `/deal-speed/subscription/my`, `/deal-speed/subscription/my/:id`
- `src/app/modules/properties/components/deal-marketplace-filter/deal-marketplace-filter.component.ts:54` — `CountyVirtualScrollStrategy` (`app-dealmarketplace-filter`)
- `src/app/modules/properties/components/filter-map/filter-map.component.ts:36` — `FilterMapComponent` (`app-filter-map`) · shown on `/DealSpeed/buyers`, `/deal-speed/buyers`, `/dealspeed/buyers`, `/DealSpeed/email-campaigns/start/:id`
- `src/app/modules/properties/pages/email-campaigns/email-campaigns-start/email-campaigns-edit/components/email-campaigns-edit-dialog/email-campaigns-edit-dialog.component.ts:32` — `EmailCampaignsEditDialogComponent` (`app-email-campaigns-edit-dialog`)
- `src/app/modules/properties/pages/prorepties-list/property-create/property-create-general-info/property-create-general-info.component.ts:49` — `PropertyCreateGeneralInfoComponent` (`app-property-create-general-info`) · shown on `/DealSpeed/property/add`, `/DealSpeed/property/edit/:id`, `/deal-speed/property/add`, `/deal-speed/property/edit/:id`
- `src/app/pages/leads/leads-list/leads-list.component.ts:124` — `LeadsListComponent` (`app-leads-list`) · shown on `/get-leads`, `/get-leads-signup`, `/homepage`, `/leadfeed-frame`
- `src/app/pages/subscription2/components/subscription-total-leads/subscription-total-leads.component.ts:12` — `SubscriptionTotalLeadsComponent` (`app-subscription-total-leads`) · shown on `/auto-match-signup`, `/auto-match/:id`, `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:193` — `LEAD_CHECKOUT_INITIAL_DATA`
- `src/app/pages/game-mode-subscription/game-mode-subscription.store.ts:68` — `GameModeSubscriptionStore`
- `src/app/core/guards/buyer.guard.ts:9` — `BuyerGuard`
- _+20 more changed source files — see Files changed_

## Files changed
- **Modified (47):** `package-lock.json`, `package.json`, `main.component.ts`, `main.routes.spec.ts`, `main.routes.ts`, `game-mode.data-layer.ts`, `buyer.guard.ts`, `issue.model.ts`, `next-purchase-coupon.model.ts`, `api.service.ts`, `hide-on-scroll.service.spec.ts`, `hide-on-scroll.service.ts` _+35 more_
- **Deleted (146):** `header-referral.component.html`, `header-referral.component.scss`, `header-referral.component.ts`, `sidebar-referral.component.html`, `sidebar-referral.component.scss`, `sidebar-referral.component.ts`, `fb-authorize.interface.ts`, `autorefund-settings.model.ts`, `faq.model.ts`, `order-call-progress.interface.ts`, `premium-products.model.ts`, `range.ts` _+134 more_

<details><summary>diffstat</summary>

```
 .../upsell-lead-button-buy.component.scss          |    53 -
 .../upsell-lead-button-buy.component.ts            |    24 -
 .../upsell-lead-date-published.component.scss      |    16 -
 .../upsell-lead-date-published.component.ts        |    14 -
 .../upsell-lead-dealpredictor.component.scss       |    17 -
 .../upsell-lead-dealpredictor.component.ts         |    20 -
 .../upsell-lead-geo/upsell-lead-geo.component.scss |    11 -
 .../upsell-lead-geo/upsell-lead-geo.component.ts   |    14 -
 .../upsell-lead-orders.component.scss              |    17 -
 .../upsell-lead-orders.component.ts                |    14 -
 .../upsell-lead-params.component.scss              |    41 -
 .../upsell-lead-params.component.ts                |    22 -
 .../upsell-lead-price.component.html               |    10 -
 .../upsell-lead-price.component.scss               |    28 -
 .../upsell-lead-price.component.ts                 |    24 -
 .../upsell-lead-provider.component.scss            |    14 -
 .../upsell-lead-provider.component.ts              |    14 -
 .../upsell-lead-show.component.scss                |    37 -
 .../upsell-lead-show/upsell-lead-show.component.ts |    37 -
 .../upsell-lead-status.component.ts                |    15 -
 .../upsell-lead-summary.component.ts               |    19 -
 .../lead-checkout-upsell-lead-item.component.html  |    46 -
 .../lead-checkout-upsell-lead-item.component.scss  |    98 -
 .../lead-checkout-upsell-lead-item.component.ts    |    58 -
 .../balance-transform-text.module.ts               |    10 -
 .../balance-transform-text.pipe.ts                 |    20 -
 src/app/shared/pipes/lead-status.pipe.ts           |     2 +-
 src/app/shared/pipes/roles/roles.pipe.ts           |     2 +-
 src/app/shared/pipes/short-name/short-name.pipe.ts |     2 +-
 src/app/shared/pipes/states/states.pipe.ts         |     2 +-
 .../istl-price-filter-body.component.html          |    60 -
 .../istl-price-filter-body.component.scss          |   174 -
 .../components/istl-price-filter-body.component.ts |   146 -
 .../istl-price-filter.component.html               |    53 -
 .../istl-price-filter.component.scss               |   262 -
 .../istl-price-filter.component.ts                 |    74 -
 .../models/istl-price-filter.model.ts              |     4 -
 src/app/shared/utils/automatch-status.ts           |     8 +-
 src/firebase-messaging-sw.js                       |     4 +-
 193 files changed, 8883 insertions(+), 18860 deletions(-)
```
</details>
