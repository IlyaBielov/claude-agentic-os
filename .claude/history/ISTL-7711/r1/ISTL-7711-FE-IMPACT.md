# ISTL-7711 — [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-19** · PR [#937](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/937) → `dev` · branch `feature/ISTL-7711-dead-code-dependencies-unreachable-files` · commit `643332b76`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Round 1 of the dead-code cleanup: 146 files that no live code reaches are deleted — unreachable components, pipes and UI blocks (referral header/sidebar, Facebook auth, exit-intent dialog, subscribe-to-notifications, a 27-file duplicate of the upsell lead item, the unused price filter, 13 unimported event-balance sections and more), seven unused interfaces/models, two helper classes, the Facebook service, an unused export directive and the coupon club micro-survey widget. Five commented-out blocks that still named the deleted code are removed too. Nothing a user sees changes.

The rest of the ticket (bookmarks-leads route, npm package removals and updates, lint-staged, firebase 12) is planned as later rounds, each in its own PR.

## Why it was built this way
- **Only code with zero live references was deleted.** Every removed path was grepped in `src` by import path, class name and selector before deletion; anything with a live importer stayed.
- **Live twins were kept.** Three blocks exist twice (`signup-step-line`, `signup-phone`, `lead-checkout-upsell-lead-item`); only the unimported copy was removed — the live copies under `pages/auth/signup/` and `shared/components/lead-checkout-upsell-lead-item/` stay.
- **`<ng-content select="[leads-filters-export]">` stays** in `leads-filters.component.html` although its directive is deleted — the projection slot is still used by attribute.
- **9 event-balance sections stay** (127, 130–136, 138): the page is unrouted today, but they are the ones it imports, and ISTL-7700 may re-enable it.
- **`main.component.ts` is untouched** in this round (its commented `CallRIntegrationComponent` line goes in a later round together with firebase 12), to avoid colliding with the parallel shell work.
- **`*-old` lead components are left to ISTL-7712**; `subscription-cards` exists only in dev (not in main), so it cannot be deleted from a branch cut from main.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
None — internal only. The hide-on-scroll service no longer lists the deleted micro-survey widget among the elements whose focus keeps the bars visible; no live page renders that widget.

## Visual changes
None.

## Risk & regressions
Low. The only realistic failure is a deleted file still imported somewhere — that breaks the build, and the build, tsc, lint and the full unit suite (148 files, 1660 tests) are green. Bundle is byte-stable: initial 1861.6 KB before and after, lazy chunks 464 → 464. No feature flags involved. Pages that sat next to the deleted code — signup, issue-create refund flow with its upsell offer, admin provider page, autobuy coupon club, premium landing, lead feed — were checked and render as before.

## How to verify
On `dev` after deploy, a quick smoke is enough:
- signup flow (step line and phone step render);
- Issue create → Lead Refund → submit → the result page shows the upsell offer with lead cards;
- admin → Providers → a provider details page opens;
- `/autobuy-coupon-club` and `/premium/<id>` render; lead feed with filters works;
- no new errors in the browser console.

Unit suite: 148 files / 1660 tests green.

## Context for whoever picks this up next
- Before deleting anything else in this codebase, check for a same-named twin: several blocks exist in two folders and only one is live.
- `event-balance-packages` is unrouted (its route is commented out in `main.routes.ts`); its 9 remaining sections are live imports of that page — delete them only together with the page.
- `lead-status-info-old` component stays (used by `lead-card-old`); only its empty module file was removed.
- Later rounds of this ticket: `/bookmarks-leads` route (needs product confirmation), removal of zod / crypto-js / memoize-one (after ISTL-7702), npm audit before/after per package.json PR, lint-staged in pre-commit, firebase 12 (after the shell branch ISTL-7697 + ISTL-7693 is in dev).

## Entry points
- `src/app/pages/auth/signup/signup.component.ts:63` — `SignupComponent` (`app-signup`) · shown on `/auth/signup`
- `src/app/core/services/hide-on-scroll.service.ts:55` — `HideOnScrollService`
- `src/app/modules/properties/pages/buyers/buyers-routing.module.ts:20` — `BuyersRoutingModule`

## Files changed
- **Modified (7):** `hide-on-scroll.service.spec.ts`, `hide-on-scroll.service.ts`, `buyers-routing.module.ts`, `provider.component.html`, `auth-or.component.html`, `signup.component.ts`, `issue-create-refund-flow.component.html`
- **Deleted (146):** `header-referral.component.html`, `header-referral.component.scss`, `header-referral.component.ts`, `sidebar-referral.component.html`, `sidebar-referral.component.scss`, `sidebar-referral.component.ts`, `fb-authorize.interface.ts`, `autorefund-settings.model.ts`, `faq.model.ts`, `order-call-progress.interface.ts`, `premium-products.model.ts`, `range.ts` _+134 more_

<details><summary>diffstat</summary>

```
 .../subscribe-to-notifications.component.ts        |  63 ---
 .../subscribe-to-notifications.model.ts            |  19 -
 .../subscribe-to-notifications.service.ts          | 106 -----
 .../upsell-lead-add-list.component.scss            |   7 -
 .../upsell-lead-add-list.component.ts              |  15 -
 .../upsell-lead-button-buy.component.html          |  29 --
 .../upsell-lead-button-buy.component.scss          |  53 ---
 .../upsell-lead-button-buy.component.ts            |  24 --
 .../upsell-lead-date-published.component.scss      |  16 -
 .../upsell-lead-date-published.component.ts        |  14 -
 .../upsell-lead-dealpredictor.component.scss       |  17 -
 .../upsell-lead-dealpredictor.component.ts         |  20 -
 .../upsell-lead-geo/upsell-lead-geo.component.scss |  11 -
 .../upsell-lead-geo/upsell-lead-geo.component.ts   |  14 -
 .../upsell-lead-orders.component.scss              |  17 -
 .../upsell-lead-orders.component.ts                |  14 -
 .../upsell-lead-params.component.scss              |  41 --
 .../upsell-lead-params.component.ts                |  22 -
 .../upsell-lead-price.component.html               |  10 -
 .../upsell-lead-price.component.scss               |  28 --
 .../upsell-lead-price.component.ts                 |  24 --
 .../upsell-lead-provider.component.scss            |  14 -
 .../upsell-lead-provider.component.ts              |  14 -
 .../upsell-lead-show.component.scss                |  37 --
 .../upsell-lead-show/upsell-lead-show.component.ts |  37 --
 .../upsell-lead-status.component.ts                |  15 -
 .../upsell-lead-summary.component.ts               |  19 -
 .../lead-checkout-upsell-lead-item.component.html  |  46 ---
 .../lead-checkout-upsell-lead-item.component.scss  |  98 -----
 .../lead-checkout-upsell-lead-item.component.ts    |  58 ---
 .../balance-transform-text.module.ts               |  10 -
 .../balance-transform-text.pipe.ts                 |  20 -
 .../istl-price-filter-body.component.html          |  60 ---
 .../istl-price-filter-body.component.scss          | 174 --------
 .../components/istl-price-filter-body.component.ts | 146 -------
 .../istl-price-filter.component.html               |  53 ---
 .../istl-price-filter.component.scss               | 262 ------------
 .../istl-price-filter.component.ts                 |  74 ----
 .../models/istl-price-filter.model.ts              |   4 -
 153 files changed, 16 insertions(+), 6637 deletions(-)
```
</details>
