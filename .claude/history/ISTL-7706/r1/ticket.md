---
ticket: ISTL-7706
type: Task
generated: 2026-10-20T06:54:29+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7706 — [Refactor&Optimization] Fewer requests on /leads: providers cache, backend count endpoint, websocket-only transport and listener cleanup

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7706

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-09-28  |  **Updated:** 2026-10-20  |  **Labels:** —

## 🆕 Delta

- ✏️ **description edited**
- 📎 new attachment: `34190_ISTL-7706-FE-IMPACT.md`
- 🔗 new PR #923 (OPEN)
- 🔗 `ISTL-7697` (relates to): Ready for FE → **Done**
- 🔗 `ISTL-7701` (relates to): Ready for FE → **Ready for test on STG**

## Description

Context

Entering /leads costs more requests than the list itself needs. On every initialization of the filters (src/app/pages/leads/leads-filters/leads-filters.component.ts) two redundant requests are made: usersService.refreshUser() (:264, in ngOnInit under if (userStore.token())) — the user is already in UserStore after initUser; and providersService.getAll(null, null, null, null, 10000) (:403, getProviders(), gated by checkCredentials('leads_list')) — up to 10,000 providers in one request, without a cache, with a new subscription every time (providers.service.ts:55 getAll is a direct HTTP call). The leads list competes with these two requests for connections and starts later. Counties are already cached (citiesService.getCountiesCache through shareReplay) — the same approach should cover providers.

While the More Filters modal is open, the list keeps the applied results and the footer needs a live count for the draft filters. For that a separate list request with itemsPerPage: 1 is made (probeDraftCount): src/app/pages/leads/leads-list/leads-list.component.ts:298, :385-399, and the same for /orders in src/app/pages/my-leads/my-leads.component.ts:478, :675 (not in the plan). The BE still runs a full count, the only saving is serialisation; the code itself notes this is the one place to swap for /leads/count. Plan section 3.5 expected "total in the list response", but the list already returns totalDocs — the problem is the second request on every draft change (not "on every filter change", as the plan says).

src/app/core/services/web-socket.service.ts:16-18 opens one socket.io connection in the constructor of a root service with transports: ['websocket', 'polling'] — on start this is a double handshake through polling. Listeners in the shell: sidebar.component.ts:319-343 (4 events, already on signals with takeUntilDestroyed), main.component.ts:961 (leads/va-notification, has takeUntilDestroyed), header-messenger.component.ts:51,54 (chats/unviewed, chats/viewed — write into a plain field, no unsubscribe), closer-program-notification.service.ts:135 (root service). A duplicate is confirmed: src/app/pages/issues/issues.component.ts:320-335 listens to the same 4 events issues/, issue_messages/ as the sidebar, without unsubscribing — every repeat entry to /issues adds another set of listeners. Zoneless is not enabled yet (CLAUDE.md, Gotcha 10), so after the migration socket events written into plain fields in components will stop updating the UI. socket.io-client is ~40 KB in the shell — per the plan it stays. Nonprod access was recently moved behind CloudFlare (commit 1981a6497).

Together this saves 2 XHRs and one polling handshake on every entry to /leads, so the leads list starts loading earlier; repeat entries do not fetch the reference list at all; the footer in the filters modal updates from a lighter request; the listener leak on /issues is gone. For the team it creates a single place for reference-data caching that enums can move to later, one contract point for count without a "list of 1 item", and socket handlers on signals as a precondition for zoneless (plan 2.2). Cache the providers list for the session, remove the redundant refreshUser(), switch the count probes to a count endpoint, go websocket-only on start and clean up the shell listeners.

Changes

The sub-sections below map 1:1 to separate PRs, in execution order.

FE — ispeedtolead-fe

BE — ispeedtolead-be: a count endpoint for leads and orders that takes the same filters as the list (or another contract, as the BE decides) — blocks step 3. Separately, and only if the measurement in step 1 warrants it: a provider search / pagination endpoint for the filter.

1. Cache providers list and drop redundant refreshUser on /leads filters init

- providers.service.ts: add a cached method for the full list (shareReplay(1) / BehaviorSubject, as in getCountiesCache) or a small ReferenceDataStore (signalStore) for reference data; switch leads-filters.component.ts:403 to it.

- Measure the response size of providers/getAll (limit 10000) on dev/prod; if it is hundreds of KB, open a BE task for provider search/pagination in the filter instead of the full list (the client-side onProvidersSearch :417 filters in memory).

- leads-filters.component.ts:264 — remove refreshUser(); check that after a purchase / top-up the user is refreshed elsewhere (checkout, balance) and, if needed, keep the refresh only there.

- When switching to the cache, remove or close the providers$ subscription correctly (no new subscription on every entry).

2. WebSocketService: websocket-only transport and shell listener cleanup

- web-socket.service.ts:18 → transports: ['websocket']; on connect_error switch once to socket.io.opts.transports = ['polling', 'websocket'] and reconnect (the documented socket.io pattern).

- header-messenger.component.ts:51,54: unviewedMessagesCount → signal, listeners under takeUntilDestroyed(destroyRef) (unless already done in 

ISTL-7697
Done

).

- issues.component.ts:320-335: add takeUntilDestroyed; resolve the duplicate with the sidebar — either issues reacts to the sidebar's / a shared store's signals (unViewedIssue / unReadIssue), or keeps its own listeners but without the leak.

- Go over the other listen() calls without unsubscribe (chat.component.ts:341-403, order-data.component.ts:81, leads-list.component.ts:848) — only verify that they unsubscribe in ngOnDestroy; do not rewrite them.

3. Replace limit=1 count probes with a backend count endpoint for leads and orders

- leads-list.component.ts:385 probeDraftCount and my-leads.component.ts:675 probeDraftCount switch to the count endpoint; keep the catchError(() => of(null)) fallback (the footer shows the applied total, not 0).

Out of scope

- Removing socket.io-client (~40 KB) from the shell — it stays per the plan.

- Rewriting the listeners in chat.component.ts, order-data.component.ts, leads-list.component.ts — verification only.

- The debounce on draft changes in the modal (from filtersChanged$) stays as is.

- The BE provider search / pagination endpoint — a separate task; it does not block the cache.

Technical notes

- Order: steps 1 and 2 are independent and can start right away; step 3 is blocked by the BE count contract and goes last.

- leads-filters.component.ts may be in the file list of 

ISTL-7701
Ready for test on STG

(subscription teardown) and 

ISTL-7712
Ready for FE

(leads-filters imports) — align so the file is not edited in parallel.

- leads-list.component.ts is a large file also touched by 

ISTL-7701
Ready for test on STG

(timers and subscription teardown, leads/new buffer, :848) and 

ISTL-7709
Ready for FE

(innerWidth copy in leads-list/my-leads) — not in parallel, rebase before merging.

- sidebar.component.ts is also edited by 

ISTL-7709
Ready for FE

— different regions of the file (:194-195 vs :286-350), a rebase is enough. header-messenger is on the shell list of ISTL-7697; the same components get OnPush in 

ISTL-7715
Ready for FE

.

- The websocket-only transport must pass through CloudFlare on all environments.

- Open question: BE — the contract shape: a separate /leads/count (+ /orders/count) or total in a lightweight list response.

- Open question: infra / BE — confirm that the websocket transport is allowed through CloudFlare / the load balancer on all environments, including prod.

Dependencies

- Related: 

ISTL-7697
Done

— Shell (shared files, merge sequentially).

- Related: 

ISTL-7701
Ready for test on STG

— Timers and subscriptions (shared files, merge sequentially).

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
1. DevTools → Network on /leads with a clean cache: before the change, record the number of XHRs before the first render and the size of providers/getAll; after the change there is no users/me-like refresh, and providers loads once per session (re-entering /leads — 0 reference-data requests).

2. The measured providers/getAll response size is recorded in the ticket, with a linked BE ticket if it is hundreds of KB.

3. Smoke: the provider filter shows the full list, search inside it works, balance / user data updates after buying a lead.

4. Network → WS on start: one connection, the first frame goes over websocket with no preceding transport=polling GET; the same on dev/test/stage through CloudFlare.

5. Blocking WS artificially (proxy) → the client falls back to polling and keeps working.

6. Smoke: the issues badges in the sidebar and the chat counter in the header update on events; entering /issues 3 times → one set of listeners in DevTools (the number of getIssues calls per event = 1).

7. Network: on a filter change in the open More Filters modal one count request goes out instead of leads?page=1&limit=1; the number in the footer matches totalDocs after Apply. The same on /my-leads (orders).

8. npm run lint and npm test are green.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **пов'язаний** `ISTL-7697` — [Refactor&Optimization] Shell: defer Intercom/Survicate, lower Session Replay, OnPush on remaining shell components *(Done)*
- · **пов'язаний** `ISTL-7701` — [Refactor&Optimization] Timers and subscriptions: shared 1s clock, teardown in 43 files, rxjs lint rules *(Ready for test on STG)*

### `ISTL-7697` — [Refactor&Optimization] Shell: defer Intercom/Survicate, lower Session Replay, OnPush on remaining shell components

**пов'язаний**  |  Task  |  Done  |  пріоритет High  |  Oleksii Vasylenko  |  резолюція: Done

Context

MainComponent (src/app/core/components/main/main.component.ts, 1000+ lines) wraps every authenticated page, and its ngOnInit does too much in the first seconds. It synchronously boots Intercom Messenger (bootIntercom() :674 → :709-721, ~250–350 KB of JS + an iframe + its own websocket) and Survicate (initSurvicate() :680 → survicateService.init(...) :706, immediately followed by showFeedBack() :681). All of this starts in parallel with the leads-list requests and competes with them for the main thread and connections. custom_launcher_selector: 'intercom-launcher-button-custom' is configured, but no template renders such an element (checked 2026-10-05) — users see Intercom's default …

**Acceptance criteria:**
1. Baseline: bundle numbers are in the 

ISTL-7696
Done

README (initial ≈ 1 792 kB on main); the Network timing of the first Intercom / Survicate request relative to LCP on /leads with a cold cache is recorded by the developer before the change and attached to this ticket.

2. After the change, Intercom requests (widget.intercom.io, iframe) and Survicate requests start after LCP / after idle (≤ 5 s).

3. Smoke: the launcher opens the messenger; Survicate surveys (feedback / leavers) are shown; after logout and re-login the SDKs boot again; in the webview Intercom does not start.

4. sampleRate in main.component.ts is 0.1. …

### `ISTL-7701` — [Refactor&Optimization] Timers and subscriptions: shared 1s clock, teardown in 43 files, rxjs lint rules

**пов'язаний**  |  Task  |  Ready for test on STG  |  пріоритет High  |  Karmanov.artem0102

Context

In shared/components 9 live components own a setInterval / interval(1000) inside the zone: hold-timer, lead-price, premium-waiting, phone-verify/phone-timer, user-selections-select, upsells-offer, next-purchase-banner, registration-text-agree, update-policy-terms. None of them uses runOutsideAngular; 3 are not OnPush (lead-price, premium-waiting, user-selections-select — ChangeDetectionStrategy.Eager). Each such timer is a full CD cycle once per second for as long as the component is alive, and NgZone never stabilizes. state-time has already been converted (OnPush, no interval). The repo has shared/utils/zone-less-interval.ts (zoneLessInterval(ngZone, ms) — setInterval outside the …

**Acceptance criteria:**
1. Angular DevTools Profiler on /leads/checkout/:id with hold-timer + upsells: at rest ≤ 1 CD cycle/s; the Performance panel shows one setInterval instead of N.

2. ApplicationRef.isStable on a page with a timer becomes true (previously — never).

3. Smoke: the hold timer in checkout, the SMS timer in phone verify, premium-waiting, the counters in registration-text-agree / update-policy-terms reach zero and trigger their action.

4. The verification script from sub-task 17 returns 2 files (only the *-old ones).

5. Chrome DevTools → Memory: a heap snapshot after 20 navigations /leads ↔ /my-leads ↔ /profile — the number of detached Component instances does not grow. …

## Development (PRs / branches — Jira dev panel)

- **#923** `OPEN` — [ISTL-7706] Fewer requests on /leads: providers cache, count endpoints, websocket-first socket
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/923  ·  `feature/ISTL-7706-fewer-requests-leads-providers-cache` → `dev`  ·  updated 2026-10-19
- branch `feature/ISTL-7706-fewer-requests-leads-providers-cache` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7706`; context+captions: `attachments/INDEX.md`)

- `34190` ISTL-7706-FE-IMPACT.md — application/octet-stream — 14446 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

Entering {{/leads}} costs more requests than the list itself needs. On every initialization of the filters ({{src/app/pages/leads/leads-filters/leads-filters.component.ts}}) two redundant requests are made: {{usersService.refreshUser()}} (:264, in {{ngOnInit}} under {{if (userStore.toke
  - after:  h2. Context

Entering {{/leads}} costs more requests than the list itself needs. On every initialization of the filters ({{src/app/pages/leads/leads-filters/leads-filters.component.ts}}) two redundant requests are made: {{usersService.refreshUser()}} (:264, in {{ngOnInit}} under {{if (userStore.toke
- **Acceptance criteria** edited by Dmytro Ovcharenko *(2026-09-29)*
  - after:  # DevTools → Network on {{/leads}} with a clean cache: before the change, record the number of XHRs before the first render and the size of {{providers/getAll}}; after the change there is no {{users/me}}-like refresh, and {{providers}} loads once per session (re-entering {{/leads}} — 0 reference-dat
- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

Entering {{/leads}} costs more requests than the list itself needs. On every initialization of the filters ({{src/app/pages/leads/leads-filters/leads-filters.component.ts}}) two redundant requests are made: {{usersService.refreshUser()}} (:264, in {{ngOnInit}} under {{if (userStore.toke
  - after:  h2. Context

Entering {{/leads}} costs more requests than the list itself needs. On every initialization of the filters ({{src/app/pages/leads/leads-filters/leads-filters.component.ts}}) two redundant requests are made: {{usersService.refreshUser()}} (:264, in {{ngOnInit}} under {{if (userStore.toke
- 👤 assignee changed 1× — latest Dmytro Ovcharenko → **Ilya Bielov** by Dmytro Ovcharenko *(2026-09-28)*

_Status: 6 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7709`
- `ISTL-7712`
- `ISTL-7715`

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 2/2 deep
- [x] Custom fields scanned — 4 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 14 events, 3 content edit(s), 1 assignee move(s), 0 reopen(s), 6 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 3 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — 5 change(s) vs the previous fetch
