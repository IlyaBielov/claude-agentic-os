# ISTL-7710 — [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-28** · PR [#924](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/924) + follow-up [#962](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/962) → `dev` · branch `feature/ISTL-7710-route-preloading-tiered-network-role` · commit `5fa3dd355`
>
> **2026-10-28 update (after QA):** a touch on a menu item now preloads its page too (PR #962). How-to-verify step 6 corrected: drag on the board behaves as before, without a new confirmation. The QA summary items that are not this ticket are listed under Visual changes.
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Until now the app preloaded nothing: every first visit to MyCRM, Profile, Saved leads and the other main pages waited for its JS chunk (300–800 ms of empty content on 4G). The router now preloads a short, chosen list of pages in the background once the lead feed has rendered, and shell links (sidebar, sidebar submenus, header) start loading their page when the pointer enters them, a finger touches them or they receive keyboard focus, before the click.

- Tier 1 (preloaded first): `leads`, `my-leads`, `profile`, `saved-leads`. Tier 2: `packages`, `auto-match`, the DealSpeed properties module. Admin-only tier 1: `dashboard`, `lead-hub`, `users` — loaded only for users with the admin role.
- Nothing is preloaded for guests (login, signup), with Data Saver on, or on 2g / slow-2g; 3g preloads tier 1 only.
- The MyCRM Kanban board (Syncfusion) and its CDN stylesheet are now loaded only when the board view is opened, so preloading MyCRM no longer pulls ~276 KB gzip of Syncfusion code and the 467 KB `cdn.syncfusion.com` theme onto the feed and the login page.
- Measured on the production build: the background download on top of what `/leads` already loads is about 0.46 MB gzip (was 3–6 MB if everything were preloaded).

## Why it was built this way
- **Flags on routes, not a list in the strategy.** Each route opts in with `data: { preload: 1 | 2 }` (and `roles: ['admin']` for admin pages). Unflagged routes are never preloaded, so adding a page cannot silently grow background traffic. The old `preload: true` flags (wired nowhere) were removed.
- **A small tier 2.** The ticket allowed ~1 MB; no usage stats were available to rank pages, so tier 2 holds only pages reachable from every role's header/sidebar (Add funds, AutoMatch). If the measured weight had gone above 1 MB, tier 2 would have been dropped.
- **Start after the feed, not after bootstrap.** Loads wait for the browser idle callback (5 s timeout) AND for in-flight HttpClient requests to settle, with a 10 s cap. Without the HTTP wait, the burst started ~1.5 s after navigation and competed with the feed's own requests (first lead card at ~9 s on dev). The counter is a functional interceptor registered next to the existing DI interceptors.
- **At most two route loads at a time**, counted across the whole strategy, so a burst never saturates the connection.
- **Role gate on `isAdmin()` only.** Admin pages are protected by credentials, not by role; a `lead_hub_manager` without the admin role still loads `lead-hub` on click as before. Preloading only decides what to download early, never who may open a page.
- **Guests preload nothing**, re-checked right before each queued load: someone who logs out while the queue is still waiting does not download private pages on the login screen. Skipped routes stay offerable, so the next navigation after sign-in preloads them.
- **A failed chunk is retried** on the next navigation or hover instead of being disabled until reload; an error never escapes the strategy (one bad chunk must not kill the router's preloader for the whole session).
- **On-intent preloading through a `[routerLink]` directive** imported into the 13 shell components, with no template edits. It respects the network gate (nothing on Data Saver / 2g) but not the tier list — hovering an unflagged page (e.g. DealSpeed, Coupon Club) is exactly when it should load. It does apply the sign-in and admin gates: a guest or a non-admin hovering a link that resolves to an admin-only page downloads nothing.
- **Touch through a passive listener.** `touchstart` is registered with `Renderer2.listen(…, { passive: true })` inside the directive, because Angular host bindings take no listener options: a non-passive `touchstart` on every menu link would make the browser wait for it before starting a swipe over the sidebar. `pointerenter` and `focus` stay host bindings. On a real phone a tap fires `pointerenter` and `touchstart` together; the second call is a no-op, so the chunk still loads once.
- **Kanban via dynamic `import()` + `ViewContainerRef.createComponent`.** `MyLeadsComponent` is NgModule-based, so `@defer` cannot split a dependency out of it, and `NgComponentOutlet` has no output bindings. The theme `<link>` is appended in the Kanban's constructor (idempotent by id `ej2-theme`) instead of at module scope, where merely loading the chunk fetched it.
- **The admin route group (`/admin` + one guard) is not part of this change.** It changes ~120 links and bookmarks and a role-based guard would lock out staff who hold credentials without the admin role; the decision is with the team lead. Preloading identifies admin pages by `data.roles` and does not need the group.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Regular user on `/leads`: after the first lead card is visible and the feed's requests settle, the browser fetches the tier-1/2 chunks in the background; opening MyCRM, Profile or Saved leads afterwards renders without a chunk request.
- Hovering, touching or Tab-focusing a sidebar/header link loads that page's chunk once; the click then renders without waiting for the network. A touch alone does not navigate.
- Admin: also preloads Dashboard, QualityHub (lead-hub) and Users; non-admins never download those chunks.
- Guest (login, signup, guest checkout): no background chunk downloads, no request to `cdn.syncfusion.com`.
- Data Saver / 2g / slow-2g (including the Chrome DevTools «Slow 3G» preset, which reports 2g): no background, hover or touch preloading. 3g: tier 1 only.
- MyCRM board view: the first switch to Board loads the Kanban chunk and the theme stylesheet once; switching back and forth does not reload them. The board itself, its card actions and drag-and-drop behave as before.
- A chunk that fails to preload (offline blip, stale deploy) does not break anything: navigation loads it as before.

## Visual changes
None from this ticket. The «CRM Integration» sidebar item (ISTL-7815) and Datadog RUM (ISTL-7745, `main.ts`) reached `dev` with PR #924 because `main` was merged into this branch; they are not part of ISTL-7710.

## Risk & regressions
- **App-wide HttpClient interceptor** (`pendingHttpInterceptor`): it only counts requests (increment on start, decrement in `finalize`), never changes them. A bug here could delay preloading, not break requests.
- **MyCRM board** now mounts through `createComponent`; inputs (`orders`, `archivedMode`) and outputs (open order, call, status change, archive, restore) are wired in `my-leads.component.ts`. If the Kanban chunk fails to load, the board area stays empty until the next switch retries.
- **13 shell components** import the on-intent directive; its selector is `[routerLink]`, so it applies to every `routerLink` inside those components.
- Known limits, not reachable with today's flags: two nested flagged lazy routes taking both load slots could stall the queue; the link matcher picks the first lazy route whose path is a prefix (a deep link like `/my-leads/details/42` would warm `my-leads`); the network gate is not re-checked for routes already queued; a permanently failing chunk is retried on each navigation/hover with no backoff.
- Performance on dev (mobile emulation, before → after): FCP/LCP/TBT on `/leads` and `/auth/login` within run-to-run noise (±10 %), initial bundle +1 KB gzip, no new third-party hosts from this ticket (the Datadog host is ISTL-7745).
- No feature flags. Rollback = revert the PR.

## How to verify
On `dev`, DevTools → Network, filter `JS`, cache disabled:
1. Log in as a wholesaler, land on `/leads`. After the first lead card renders and the list requests finish, a short burst of chunk requests appears (≤ 2 at a time). Then click MyCRM / Profile / Saved leads: no new JS request before the page renders.
2. Hover a sidebar item without a preload flag (DealSpeed, or Coupon Club for a non-member): one JS request within ~1 s, none on a second hover, none on the click. Same with Tab focus, and with a touch (DevTools device mode, or a phone): one JS request, the URL stays on `/leads`.
3. Log out and stay on `/auth/login`: no route chunks and no `cdn.syncfusion.com` request.
4. Enable Data Saver (or the «Slow 3G» preset) and reload `/leads`: no background chunk requests, no request on hover.
5. Log in as an admin: Dashboard, QualityHub and Users open without a chunk request after the burst. As a non-admin these chunks never appear.
6. MyCRM → switch to Board: the Kanban renders its columns, one `tailwind3.css` request to `cdn.syncfusion.com`; List → Board again: no second request. Open a card, archive (cancel), drag to another column — all behave as before: drag changes the status at once, as it did before this ticket; only the Dead status asks for confirmation.

Unit suite green on the branch.

## Context for whoever picks this up next
- **Strategy:** `src/app/core/preloading/flag-based-preloading.strategy.ts:45` — wired in `app-routing.module.ts:263` (`preloadingStrategy`). Tier/role/network gates at `:59-76`, `MAX_IN_FLIGHT` `:35`, `HTTP_QUIET_CAP_MS` `:37`, drain loop `pump` `:151`, `run` (error swallowing + retry) `:194`, on-intent entry `preloadRoute` `:78`.
- **In-flight counter:** `src/app/core/preloading/pending-http.ts` (`PendingHttpRequests` + `pendingHttpInterceptor`), registered in `app.module.ts` via `withInterceptors([...])`.
- **On intent:** `src/app/shared/directives/preload-on-intent.directive.ts` (selector `[routerLink]`, host `pointerenter`/`focus`, plus a passive `touchstart` through `Renderer2.listen` cleaned up on destroy) → `src/app/core/preloading/match-route.ts` picks the first not-yet-loaded lazy route on the link's path; child routes of an ancestor are matched only against the part of the URL after that ancestor's own path, so a link elsewhere never resolves to a same-named nested child.
- **Flags:** `main.routes.ts` (`data.preload`, `data.roles`), `properties-routing.module.ts:13`, `pages-routing.module.ts:18`. `main.routes.spec.ts` pins the lead-hub route data, so a flag change there needs that spec updated.
- **Kanban:** `my-leads.component.ts:268` (`kanbanHost`), `:375-391` (effects that import once and mount/remount), `:1240` (`loadKanban`); theme in `order-kanban.component.ts:51` (`ensureEj2Theme`). Keep `OrderKanbanComponent` out of every static import of my-leads (a type-only import is fine) or Syncfusion lands back in the my-leads chunk.
- **Invariants:** a route is added to `started` only when its load actually starts; skipped routes (guest, role, network) must stay out of it so the router can offer them again. `active` is incremented once per started queue load and decremented once on completion or error. The strategy must never rethrow — an error kills Angular's RouterPreloader subscription for the whole session.
- **Traps:** the router passes a loader that also preloads the loaded module's children, so a parent's slot is held until its flagged children finish (keep flagged routes flat). `navigator.connection` is read through `DOCUMENT.defaultView`, so specs stub it there. Preloading needs a signed-in `UserStore.user()`; specs default to a signed-in stub.

## Files changed
- **Added (6):** `flag-based-preloading.strategy.spec.ts`, `match-route.spec.ts`, `match-route.ts`, `pending-http.ts`, `preload-on-intent.directive.spec.ts`, `preload-on-intent.directive.ts`
- **Modified (25):** `app-routing.module.ts`, `app.module.ts`, `header-balance.component.ts`, `sale-leads-info-popover.component.ts`, `header-likes.component.ts`, `header-new.component.ts`, `header-support.component.ts`, `header-user.component.ts`, `head-premium-days-left.component.ts`, `header-premium.component.ts`, `main.routes.spec.ts`, `main.routes.ts` _+13 more_

<details><summary>diffstat</summary>

```
 src/app/app-routing.module.ts                      |   5 +-
 src/app/app.module.ts                              |   8 +-
 .../header-balance/header-balance.component.ts     |   2 +
 .../sale-leads-info-popover.component.ts           |   9 +-
 .../header-likes/header-likes.component.ts         |   3 +-
 .../components/header-new/header-new.component.ts  |   2 +
 .../header-support/header-support.component.ts     |   3 +-
 .../header-user/header-user.component.ts           |   3 +-
 .../head-premium-days-left.component.ts            |   3 +-
 .../header-premium/header-premium.component.ts     |   3 +-
 src/app/core/components/main/main.routes.spec.ts   |   2 +
 src/app/core/components/main/main.routes.ts        |  18 +-
 .../closer-academy-sidebar.component.ts            |   3 +-
 .../dealspeed-sidebar.component.ts                 |   3 +-
 .../sidebar/sidebar-menu/sidebar-menu.component.ts |   9 +-
 .../sidebar-referral/sidebar-referral.component.ts |   3 +-
 .../core/components/sidebar/sidebar.component.ts   |   2 +
 .../flag-based-preloading.strategy.spec.ts         | 529 +++++++++++++++++++++
 .../preloading/flag-based-preloading.strategy.ts   | 207 +++++++-
 src/app/core/preloading/match-route.spec.ts        |  50 ++
 src/app/core/preloading/match-route.ts             |  33 ++
 src/app/core/preloading/pending-http.ts            |  46 ++
 .../ai-search-action.component.spec.ts             |   6 +-
 .../properties/pages/pages-routing.module.ts       |   5 +-
 .../properties/properties-routing.module.ts        |   2 +-
 src/app/pages/my-leads/my-leads.component.html     |  11 +-
 src/app/pages/my-leads/my-leads.component.ts       |  61 +++
 src/app/pages/my-leads/my-leads.module.ts          |   2 -
 .../order-kanban/order-kanban.component.ts         |  27 +-
 .../directives/preload-on-intent.directive.spec.ts | 168 +++++++
 .../directives/preload-on-intent.directive.ts      |  63 +++
 31 files changed, 1242 insertions(+), 49 deletions(-)
```
</details>
