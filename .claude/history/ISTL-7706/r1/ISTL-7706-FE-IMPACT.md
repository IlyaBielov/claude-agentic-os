# ISTL-7706 — [Refactor&Optimization] Fewer requests on /leads: providers cache, backend count endpoint, websocket-only transport and listener cleanup

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-20** · PR [#923](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/923) → `dev` · branch `feature/ISTL-7706-fewer-requests-leads-providers-cache` · commit `295533158`
>
> **2026-10-20 update (after the PR review):** `/leads` keeps the one-document list probe (no `/leads/count`); `/my-leads` uses the list probe for the Deal Predictor sort and admin search too; the legacy filters component is untouched; the socket now lets the client try all transports.
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
The lead feed (`/leads`) and MyCRM (`/my-leads`) make fewer and lighter requests:
- **Provider list cached for the session.** Users with the `leads_list` credential (admins) no longer reload every provider (`GET /providers/all?limit=10000`) each time the filters open. The list is fetched once per session and cleared on logout and after any provider change.
- **`/my-leads` More Filters live count uses `GET /orders/count`.** For a personal account the «Show N results» number is one count request per changed draft instead of a one-document list request (`GET /orders/all?…limit=1`). Three cases keep the one-document list request, because the count endpoint would return a different number than the list: a company account, the Deal Predictor sort, and an `orders_list` (admin) search.
- **`/leads` live count unchanged.** It stays the one-document list request (`POST /leads/all` / `/leads/admin` with `limit: 1`), as before this ticket.
- **Socket lets the client try all transports.** The socket keeps websocket first with polling behind it (as before) and sets `tryAllTransports`, so a websocket that fails while connecting moves on to polling in the same attempt. A websocket that hangs without an error (a proxy swallowing the upgrade) times out after 20 s; before the first connect that switches the socket to polling.
- **Listener cleanup.** The My Tickets page (`/issues`) holds one merged set of socket listeners and releases it when the user leaves, so return visits no longer stack duplicate refetches.

## Why it was built this way
- **Session cache in the service, not a store.** It is a cached HTTP response with an Observable consumer, so it follows the existing counties cache (`cities.service.ts`). A failed request is not cached, so the next consumer retries. The cache is cleared on logout and after provider create/update/delete/token writes, so an admin never sees a stale list after editing a provider.
- **`/leads` stays on the list probe.** `POST /leads/count` counts in Mongo (`Lead.countDocuments(_query$(…))`), while the list searches the search service (`_searchServiceQuery$`). They disagree on saved leads (`bookmark`), text search (county, zip and state names), the admin Refund Sold Out chip and the Lead price sort, so the footer would show a number the applied list does not match. The one-document list probe matches the list by definition (BE-2).
- **`/my-leads` keeps the list probe in three cases.** `GET /orders/count` does not substitute the company owner the way `GET /orders/all` does (BE-3); under the Deal Predictor sort the list adds `predictor_rate_number: {$ne: null}` and the count does not (BE-8); for an `orders_list` search the list matches tag names and the count does a text regex (BE-5). For every other draft the two agree, so the count request is used.
- **Orders date shift is opt-in.** Only the `/my-leads` probe asks `getCount` to apply the user-timezone shift, the same one `getAll` applies to `date_start`/`date_end`. The admin dashboard KPIs call `getCount` with a digit-string `date_start`, which the shift would turn into `NaN`, so they keep sending raw values exactly as before.
- **`tryAllTransports` plus a timeout switch.** The old config already opened websocket first (engine.io opens the first listed transport); what it lacked was a way to fall back. `tryAllTransports` covers a websocket that errors; it does not cover one that hangs, which only ends in the manager timeout, so that one case switches to polling before the first connect. After a successful connect nothing switches the transports: a later drop reconnects over websocket.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — Search-service lead index is out of sync with Mongo. `POST /leads/all` and `POST /leads/admin` (`controllers/leads.js` `getAll` / `getByAdmin` → `microservices.searchService.searchLeads`) return a `total` that counts ids with no Mongo lead. Dev, wholesaler, default filters: `totalDocs` 693, while paging returns 644 leads. Deleted or changed leads need to leave the index, and `totalDocs` should match what the list can return.
- [ ] BE-2 — `POST /leads/count` (`controllers/leads.js` `count` → `Lead.countDocuments(_query$(…))`) counts in Mongo, while `POST /leads/all` / `/leads/admin` filter in the search service (`_searchServiceQuery$`). Saved leads (`bookmark` → ids), text search (county, zip, state names), `refund_soldout` and the Lead price sort (`exclusive, sale` only) are handled only by the list. Please count through the same query as the list; until then `/leads` keeps the one-document list probe for the More Filters number.
- [ ] BE-3 — `POST /leads/count` and `GET /orders/count` (`controllers/orders.js` `count`) ignore the `company` parameter. `getAll` replaces `req.user` with the company owner (`leads.js` ~1276, `orders.js` ~879). Until the count does the same, `/my-leads` under a company account stays on the one-document list probe.
- [ ] BE-4 — `POST /leads/count` does not apply `provider_types`, `population_from` / `population_to` or the tag-name match on `search` that `POST /leads/admin` applies. An admin who uses those filters sees a count that differs from the list.
- [ ] BE-5 — `GET /orders/count` keeps the text clause on `search`, while `GET /orders/all` replaces it with tag ids when an admin's search matches a tag name.
- [ ] BE-6 — Infra: on dev/test/stage the socket host `ws.dev.is2l.net` sits behind Cloudflare Access. Please confirm the websocket transport passes for browsers with an Access session, and check prod. The FE now tries websocket first; if websocket is blocked, it falls back to polling after one failed attempt. On dev that polling fallback gets no response: `https://ws.dev.is2l.net/api/socket.io/?…transport=polling` answers `Access-Control-Allow-Origin: *`, while the socket sends credentials (`withCredentials` for Access-fronted hosts), so browsers reject every polling response. Please return the requesting origin plus `Access-Control-Allow-Credentials: true` on the socket host.
- [ ] BE-7 — `GET /providers/all?limit=10000` returns full provider documents (dev: 66 providers = 452 KB decoded / 31 KB brotli). The Providers filter needs only id and name. A lightweight projection or a search/paginated endpoint would cut this further. The response size on prod is not available from telemetry; prod sees 229 calls in 7 days, p95 0.44 s.
- [ ] BE-8 — `GET /orders/count` (`controllers/orders.js` `count`) ignores `sortField`: under the Deal Predictor sort `GET /orders/all` adds `predictor_rate_number: {$ne: null}` (`orders.js` ~956), the count does not. Dev, an admin with 226 orders: the list shows 177, the count would say 226. Until the count applies the same filter, `/my-leads` keeps the one-document list probe under that sort.

## Behaviour for the user
- Admin on `/leads`: the Providers section loads once per session. Reopening the filters or returning to `/leads` makes no new provider request. Provider search in the filter works as before.
- More Filters «Show N results»: same footer rules as before. The number shows only after the current draft is answered, and a failed count leaves the label without a number, never 0. On `/leads` the request is the same as before. On `/my-leads` a personal account sees the number from `GET /orders/count`; it matches the applied list, including under the Deal Predictor sort and an admin search.
- Guest funnel `/get-leads`, signed-out visitors, and company accounts on `/my-leads`: unchanged.
- Socket: no visible change. If websocket is blocked, the socket moves on to polling and keeps working; a reconnect after a network drop starts from websocket again.
- `/issues`: badge counters and silent refreshes work as before; repeat visits no longer trigger extra refetches.

## Visual changes
None.

## Risk & regressions
- `providers.service.ts`: any new provider write path must call `clearCache()`, or admins keep a stale list until logout.
- `orders.service.ts` `getCount`: the third argument `{ shiftDates }` defaults to `false`. Only `my-leads.component.ts` opts in. Passing `true` from the dashboard would send `date_start=NaN`.
- `my-leads.component.ts` `draftProbeUsesList()`: a new orders filter or sort that the list applies and `/orders/count` ignores must be added there, or the footer number will not match the list.
- `web-socket.service.ts`: the timeout switch fires only before the first successful connect. On dev/test/stage the polling fallback still gets no response until BE-6 is fixed.
- Merge with `dev`: `filters-more.component.spec.ts` conflicts with ISTL-7701; it is resolved in the merge commit.
- No feature flag.

## How to verify
On `dev`, DevTools → Network:
1. Admin on `/leads`: open All filters, then go to `/my-leads` and back, and open All filters again. There is one `GET /providers/all` per session.
2. Any user on `/leads`: open All filters and tick a chip. The number comes from `POST /leads/all` (or `/leads/admin`) with `limit: 1`, as before; no `POST /leads/count`.
3. Personal account on `/my-leads`: tick a filter. One `GET /orders/count` fires, with no `GET /orders/all?…limit=1`; after Apply the list total equals the number shown.
4. Admin on `/my-leads`, sort by Deal Predictor: tick a filter. The number comes from `GET /orders/all?…limit=1`, no `/orders/count`; after Apply the list total equals it. The same with a search typed in.
5. Company account on `/my-leads`: the `limit=1` list request remains.
6. Admin dashboard: the orders KPI tiles show numbers (their `GET /orders/count` carries a numeric `date_start`, not `NaN`).
7. On any page with a socket: the first socket request is the websocket upgrade. With websocket blocked (DevTools request blocking on `transport=websocket`), socket requests continue with `transport=polling`.

Unit suite, lint, tsc and the production build are green.

## Context for whoever picks this up next
- Provider cache: `src/app/core/services/providers.service.ts` — `getAllCached()` (one request, shared in flight, replayed after, not cached on error) and `clearCache()`. Consumer: `filters-more.component.ts` `getProviders()`.
- Live count, leads: unchanged — `leads-list.component.ts` `probeDraftCount` is the one-document list probe, as on main.
- Live count, orders: `src/app/pages/my-leads/my-leads.component.ts` `probeDraftCount` + `draftProbeUsesList()` — company account, sort `predictor_contract_score`, or `orders_list` with a non-empty search → `getAll(…, 1)`; otherwise `getCount(filters, search, { shiftDates: true })`.
- `src/app/core/services/orders.service.ts` `buildQueryParams` is shared by `getAll` and `getCount`. `dateTimezone()` throws if the user's timezone abbreviation is missing from the timezone table (old behaviour, also on `getAll`).
- Socket: `src/app/core/services/web-socket.service.ts` — `SOCKET_IO` injection token (so the transport options can be unit-tested), `transports: ['websocket', 'polling']`, `tryAllTransports: true`, and one switch to `['polling']` on a `timeout` `connect_error` before the first connect.
- `/issues` listeners: `src/app/pages/issues/issues.component.ts` — one `merge(...)` of the four `listen()` streams under `takeUntilDestroyed`.
- Dead code noticed, not removed here: the old header chain (`<app-header>` → `header-profile` → `header-messenger`) is not rendered (`main.component.html` renders only `app-header-new`); `LeadsFiltersModule` (`leads-filters.component.ts`) is imported by nobody — not changed here.
- Seen in prod logs, not changed here: `POST /api/sockets/messenger/unsubscribe` returns 400 (~84/24h, «No order id»); a likely FE source is `order-data.component.ts` emitting `messenger/unsubscribe` with a null `currentOrderId()` when the dialog closes before the order loads. Also `main.component.ts` `ngOnDestroy` calls `listen('leads/va-notification/unsubscribe')` where an `emit` was meant (a no-op today).

## Files changed
- **Added (5):** `header-messenger.component.spec.ts`, `orders.service.spec.ts`, `providers.service.spec.ts`, `web-socket.service.spec.ts`, `my-leads.component.spec.ts`
- **Modified (10):** `logout.service.spec.ts`, `logout.service.ts`, `orders.service.ts`, `providers.service.ts`, `web-socket.service.ts`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `issues.component.spec.ts`, `issues.component.ts`, `my-leads.component.ts`

<details><summary>diffstat</summary>

```
 .../header-messenger.component.spec.ts             | 105 +++++
 src/app/core/services/logout.service.spec.ts       |  12 +
 src/app/core/services/logout.service.ts            |   3 +
 src/app/core/services/orders.service.spec.ts       | 155 +++++++
 src/app/core/services/orders.service.ts            |  51 ++-
 src/app/core/services/providers.service.spec.ts    | 189 ++++++++
 src/app/core/services/providers.service.ts         |  39 +-
 src/app/core/services/web-socket.service.spec.ts   | 147 +++++++
 src/app/core/services/web-socket.service.ts        |  29 +-
 .../filters-more/filters-more.component.spec.ts    | 129 ++++--
 .../filters-more/filters-more.component.ts         |  16 +-
 src/app/pages/issues/issues.component.spec.ts      | 121 ++++-
 src/app/pages/issues/issues.component.ts           |  30 +-
 src/app/pages/my-leads/my-leads.component.spec.ts  | 490 +++++++++++++++++++++
 src/app/pages/my-leads/my-leads.component.ts       |  29 +-
 15 files changed, 1433 insertions(+), 112 deletions(-)
```
</details>
