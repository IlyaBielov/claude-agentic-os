---
ticket: ISTL-7710
type: Task
generated: 2026-10-28T10:19:34+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7710 — [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7710

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Unassigned  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-09-28  |  **Updated:** 2026-10-28  |  **Labels:** Reopen

## Description

#### Context

app-routing.module.ts:260 sets preloadingStrategy: NoPreloading, so every first entry into a section is a network request for its chunk — 300–800 ms of empty content on 4G. core/preloading/flag-based-preloading.strategy.ts exists (providedIn root, loads routes with data.preload === true) but is not wired up; the flags sit on leads (main-routing.module.ts:38), properties-routing.module.ts:13 and properties/pages/pages-routing.module.ts:10,14,20. PreloadAllModules is not an option: 207 lazy points and 66 imports from pages/admin in main-routing.module.ts (917 lines) mean 3–6 MB of background traffic. UserStore.isAdmin (computed, user.store.ts:55) already exists; routes have no data.roles; navigator.connection is used nowhere. The service worker is disabled. Tiers 1 and 2 of the plan go into one PR because the plan calls both mandatory — without role and network awareness this is a regression on mobile.

After the preload tiers are enabled, part of the routes remain without flags. Between pointerenter / focus on a menu item and the click there are 100–300 ms — enough for a 100–200 KB chunk to arrive in full on Wi-Fi. Entry points on dev: core/components/sidebar (3 routerLink), core/components/sidebar-submenu (5), core/components/header (10), core/components/header-new (11). With on-intent preloading there is no need to maintain a full list of flags on 207 lazy routes.

The admin area is wired in src/app/core/components/main/main-routing.module.ts as 58 unique lazy entry points import('…pages/admin/…') across ~66 routes with no shared path: 'admin' (only one 'admin/closer-program'). About 30 of them have no credentialGuard at route level (dashboard, lead-hub, logs, cities, categories, tags, push-tokens, conflicts, premiums, pro-plans, withdraws…). There is no role guard, only credentialGuard (a CanActivateFn) and userStore.isAdmin(). Two complications: an admin group changes URLs (/users → /admin/users), and lead-hub is used by holders of the lead_hub_manager credential (12 places) who may not have role=admin. The preloading strategy does not depend on this group — its admin marker is derived from the pages/admin import path or data.roles — so the admin group is optional and can come later.

For users: transitions /leads → my-leads → profile → saved-leads happen without the network, render only (today 300–800 ms of empty content on 4G on every first entry); most other transitions start loading 100–300 ms before the click with no extra traffic, because only what the user reaches for is loaded. Background traffic ~0.5–1 MB instead of 3–6 MB, zero with data saver; regular users never download admin chunks. For the team: a controlled mechanism instead of "either nothing or everything", and, if the admin group lands, one guard instead of ~30 unguarded routes. Wire up a tiered, network- and role-aware preloading strategy, add on-intent preloading on the menu links, and (after a product decision) group the admin routes under one canMatch-guarded parent.

#### Changes

The sub-sections below map 1:1 to separate PRs, in execution order.

FE — ispeedtolead-fe

##### 1. Route preloading: idle-time, tiered, network- and role-aware FlagBasedPreloadingStrategy

- Before choosing priorities: from stats.json — sizes of lazy chunks and shared chunks; from Amplitude — where users actually go from /leads in the first 5 minutes of a session. Record the tier 1 list (plan candidates: my-leads :56, saved-leads :636, profile :145, notifications :525, the checkout flow) and the tier 2 list.

- FlagBasedPreloadingStrategy: start not right after navigation but after the first render + idle: afterNextRender + requestIdleCallback with a 3–5 s timeout (fallback for Safari) — without ApplicationRef.isStable, because ~36 setInterval / interval( sites are still in the zone (

ISTL-7701
Done

closes only 9 in shared/components; the afterNextRender + requestIdleCallback pattern already exists in app.component.ts:262-267). If 

ISTL-7701
Done

is merged, isStable can be added as one more condition.

- data.preload becomes a number: 1 first tier, 2 second; no flag — no preload. Replace preload: true with a number in main-routing.module.ts:38, properties-routing.module.ts:13, properties/pages/pages-routing.module.ts:10,14,20.

- Queue: all 1 first, then 2, at most 2 parallel load() calls.

- Network: skip when navigator.connection?.saveData is set or effectiveType is in ['slow-2g','2g']; on 3g load tier 1 only.

- Role: inject(UserStore) in the strategy; admin routes (marker — data.roles: ['admin'] or the pages/admin import path; after step 3 — the path: 'admin' group) load only when isAdmin(), and for an admin they are the first tier.

- Wire it up: preloadingStrategy: FlagBasedPreloadingStrategy in app-routing.module.ts, remove NoPreloading.

- Verify that preloading does not trigger guards/resolvers (the strategy calls only loadChildren / loadComponent) and does not break @defer (on viewport) inside pages.

- Spec for the strategy: tier order, parallelism limit, skip on saveData/2g, role gate.

##### 2. Preload route chunks on intent (hover/focus on sidebar and header links)

- In the preload service/strategy add preloadRoute(path | Route), which finds the Route in the router configuration and calls loadChildren / loadComponent idempotently (cache per route, honouring saveData / 2g as in step 1).

- A standalone directive in shared/directives (e.g. appPreloadOnIntent) for elements with routerLink: on pointerenter / touchstart (passive) / focus call preloadRoute; no Hammer, native events only; host bindings through host.

- Attach it to the items of sidebar, sidebar-submenu, header, header-new.

- Do not preload external links or the current route.

##### 3. Group admin routes under a single 'admin' path with a canMatch role guard (optional — needs a product decision)

- Get the decision (see open question): whether URLs change (/users → /admin/users) and what gates the group — role === 'admin' or "any credential from the admin list".

- Add a canMatch guard (adminCanMatchGuard in core/guards/, based on userStore.isAdmin() or the credential list; with no user — do not match, as in liveOnlyGuard).

- In main-routing.module.ts collect the 58 admin import('src/app/pages/admin/…') under one parent route {{
{ path: 'admin', canMatch: [adminCanMatchGuard], children: [...] }
}}; keep the existing credentialGuard on child routes.

- If URLs change: redirectTo from the old paths; update routerLink/navigate in the sidebar, header, admin tables, e-mail/Intercom links (separate grep for '/users', '/lead-hub' and so on).

- Decide lead-hub separately: either leave it outside the admin group, or gate the group by credentials rather than role.

- If step 1 is already merged — move data.preload/data.roles together with the routes.

#### Technical notes

- Order: 1 → 2 → 3. Step 2 needs the shared service with load() and the network gates from step 1. Step 3 is optional: if the product decision arrives before step 1 starts, do step 3 first (otherwise the flags land on routes that will move); if it is postponed, put flags only on user routes and gate admin by import path, and move data.preload/data.roles together with the routes later. Merge step 3 fast, right after the decision.

- main-routing.module.ts (917 lines) is shared with 

ISTL-7711
Ready for Deploy on STG

(bookmarks-leads) and with feature branches that add routes — sequentially, not in parallel.

- Dialogs (481 dialog.open calls) are statically bundled into page chunks, so tier 1 pulls them too — account for that in the sizes.

- header / sidebar components are edited by 

ISTL-7697
Done

, 

ISTL-7693
Done

and 

ISTL-7709
Dev Backlog

— different files or regions, but one area; rebase before merging.

- The admin group makes migrating the admin area as a separate PR in 

ISTL-7713
Dev Backlog

safer.

- Open question: product / analytics — the tier 1 / tier 2 lists, based on Amplitude data (transitions from /leads in the first 5 minutes); needs access or an export.

- Open question: product / FE lead — (1) is changing the admin URLs (/users → /admin/users) with redirects acceptable; (2) gate the group by role === 'admin' or by admin credentials (lead_hub_manager and other non-admin roles with credentials); (3) does lead-hub belong to the admin group.

#### Dependencies

- Blocked by 

ISTL-7696
Done

— Bundle baseline.

- Related: 

ISTL-7711
Ready for Deploy on STG

— Dead code and dependencies (shared files, merge sequentially).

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
1. Network on /leads after start: a regular user sees ~0.5–1 MB of background traffic, only tier 1/2 chunks, 2 in parallel, starting after idle; an admin sees more, including admin chunks; with DevTools "Slow 3G" / Data Saver there are zero background requests.

2. Transition /leads → my-leads after preload: no request for a JS chunk.

3. DevTools Network: hovering a sidebar item that leads to a route without a flag (e.g. subscription2) fetches its chunk before the click; hovering again fetches nothing; with Data Saver nothing is fetched.

4. Keyboard: Tab onto a menu item also triggers the preload (focus); AXE reports no new errors.

5. If sub-task 64 is done — as a user without the admin role: /admin/users (and the old paths, if redirects were kept) → 404; the Network panel shows no admin chunks. As an admin: all 58 screens open from both old and new links; the sidebar leads to the correct URLs. As a lead_hub_manager holder without role=admin: /lead-hub is accessible.

6. npm run lint and npm test are green; the strategy spec exists (tier order, parallelism limit, skip on saveData/2g, role gate).


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **блокує** `ISTL-7696` — [Refactor&Optimization] Bundle baseline and real budgets *(Done)*
- · **пов'язаний** `ISTL-7711` — [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code *(Ready for Deploy on STG)*

### `ISTL-7696` — [Refactor&Optimization] Bundle baseline and real budgets

**блокує**  |  Task  |  Done  |  пріоритет High  |  Karmanov.artem0102  |  резолюція: Done

#### Context

Plan section 2.1 of the frontend performance plan needs one production build with statistics so the actual initial-chunk size is on record. On dev (bbc557a58) the repo has neither a stats.json nor an npm script that produces one, and the initial size is not written down anywhere. Without that number we cannot set real budgets in angular.json and cannot show what moving Swiper, Stripe and the share icons out of the initial chunk actually saved. The same measurement is the baseline for the /leads start-up work (Network panel with a clean cache). …

**Acceptance criteria:**
1. The ticket contains the initial size in KB, the list of eager packages, and a link to stats.json or a screenshot of the analyzer.

2. npm run build:stats succeeds locally. Running it in CI/CD is out of scope for this ticket and goes to a separate DevOps task.

3. Lighthouse result for /leads (4G/5G) and the clean-cache Network numbers (XHR count before first list render, providers/getAll size, first Intercom/Survicate request vs LCP) are attached.

4. The lazy-chunk list with sizes and shared chunks is attached. …

### `ISTL-7711` — [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code

**пов'язаний**  |  Task  |  Ready for Deploy on STG  |  пріоритет Medium  |  Ilya Bielov

#### Context

The import graph from main.ts shows ~79 ts files (plus their html/scss) that nothing reaches. Verified on dev bbc557a58 (2026-09-25): every path exists, there are no live imports, only mentions in comments. src/app has 2404 ts files without specs in total. esbuild already drops these files from the bundle, so the user gets nothing from this — with one exception: if a component turns out to be declared in some NgModule, that module's chunk shrinks by a few KB. Next to that, dev (2026-09-25) has two blocks of new code with no import and no selector usage outside their own folders — shared/components/subscription-cards/ (component, store, feature, 7 child components, enum; 13 …

**Acceptance criteria:**
1. For every removed path in sub-task 55, grep -rn across src (specs excluded) for its folder/class/selector name returns 0 live hits.

2. grep -rln "subscription-cards|micro-survey-widget" src/app → 0 hits outside their own folders (or a live import, if the decision was to wire them up); the decision for each block (with author/task reference) is recorded in the ticket.

3. Product confirmation for /bookmarks-leads is recorded; if removed, dist contains no chunk for the former page and opening /bookmarks-leads shows the application's 404 page. …

## Development (PRs / branches — Jira dev panel)

- **#924** `MERGED` — [ISTL-7710] feat(preloading): tiered network- and role-aware route preloading
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/924  ·  `feature/ISTL-7710-route-preloading-tiered-network-role` → `dev`  ·  updated 2026-10-20
- branch `feature/ISTL-7710-route-preloading-tiered-network-role` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7710`; context+captions: `attachments/INDEX.md`)

- `34324` ISTL-7710-fails-summary.md — text/plain — 4197 B — comment by Anna Kurkotova (2026-10-28) #1
- `34189` ISTL-7710-FE-IMPACT.md — application/octet-stream — 13726 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

{{app-routing.module.ts:260}} sets {{preloadingStrategy: NoPreloading}}, so every first entry into a section is a network request for its chunk — 300–800 ms of empty content on 4G. {{core/preloading/flag-based-preloading.strategy.ts}} exists (providedIn root, loads routes with {{data.pr
  - after:  h2. Context

{{app-routing.module.ts:260}} sets {{preloadingStrategy: NoPreloading}}, so every first entry into a section is a network request for its chunk — 300–800 ms of empty content on 4G. {{core/preloading/flag-based-preloading.strategy.ts}} exists (providedIn root, loads routes with {{data.pr
- **Acceptance criteria** edited by Dmytro Ovcharenko *(2026-09-29)*
  - after:  # Network on {{/leads}} after start: a regular user sees ~0.5–1 MB of background traffic, only tier 1/2 chunks, 2 in parallel, starting after idle; an admin sees more, including admin chunks; with DevTools "Slow 3G" / Data Saver there are zero background requests.
# Transition {{/leads}} → {{my-lead
- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

{{app-routing.module.ts:260}} sets {{preloadingStrategy: NoPreloading}}, so every first entry into a section is a network request for its chunk — 300–800 ms of empty content on 4G. {{core/preloading/flag-based-preloading.strategy.ts}} exists (providedIn root, loads routes with {{data.pr
  - after:  h2. Context

{{app-routing.module.ts:260}} sets {{preloadingStrategy: NoPreloading}}, so every first entry into a section is a network request for its chunk — 300–800 ms of empty content on 4G. {{core/preloading/flag-based-preloading.strategy.ts}} exists (providedIn root, loads routes with {{data.pr
- 👤 assignee changed 8× — latest Ilya Bielov → **—** by Automation for Jira *(2026-10-28)*

_Status: 12 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7693`
- `ISTL-7697`
- `ISTL-7701`
- `ISTL-7709`
- `ISTL-7713`

## Comments (chronological, full — raw)

- **Anna Kurkotova** *(2026-10-28)*: ISTL-7710-fails-summary.md

Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c), подивись пліз

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 2/2 deep
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 28 events, 3 content edit(s), 8 assignee move(s), 0 reopen(s), 12 status toggles
- [x] Attachments listed — 2 (download via jira-attachments.sh)
- [x] Attachment context map — 1/2 referenced in ticket text
- [x] attachments/INDEX.md written — 2 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 2 row(s)
- [x] Informal mention scan — 5 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
