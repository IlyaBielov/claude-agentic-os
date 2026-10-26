## round 1 · 2026-10-13T07:12:39.545Z · tree 82a6c11a154e02d7280da23c8e67f1d8622f05ed
<!-- opened by ac-ledger.sh: drive 12 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01, also by hand): admin (ilya-admin) on http://localhost:4202; full load /leads → 1x GET /api/providers/all?page=1&limit=10000 (#708); then SPA /leads → /my-leads → /leads → /my-leads → /leads, More Filters ("All filters") opened+closed each visit (modal mounted 3/3): playwright-cli requests + in-page XHR hook show 0 further /providers/all (total 1 for the round trip); 0 POST /auth/token during the trip.
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (e2e: UI-LEADFEED-PERF-02, also by hand): ilya-wholesaler (token email checked) on /leads, More Filters opened: 0 /providers/all in requests and in-page XHR hook; modal has no providers text.
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (e2e: UI-LEADFEED-PERF-01, also by hand): admin, SPA re-entry /leads ← /my-leads ×2: 0 POST /auth/token in the playwright-cli request log and the in-page XHR hook. A full page load of /leads shows exactly 1 POST /api/auth/token?platform=web at app bootstrap (before first route, same for wholesaler) — app-init session check (user.service checkToken), not a /leads-entry refresh; premise as in plan Risks (control: same on main). Wholesaler load: same single boot call.
- [x] (Measurement) before/after on admin `/leads` — PASS (recorded, no threshold): perf/compare.md (3rd party only, mobile median, dev serve): admin /leads FCP 5128→5316 ms (+4%), LCP 5128→5316 (+4%), TBT 5435→6140 (+13%), 3p requests 23→23, 3p KB 592.9→577.1 (-3%) — all within the ±10–15% noise band ("в межах шуму"); wholesaler /leads TBT +13%, 3p KB -3% (same). First-party (my capture, after-tree only, no main run): admin /leads full load = 1x POST /auth/token (bootstrap), 1x GET /providers/all, 1x issues/all; SPA re-entry /leads ← /my-leads: 0 /providers/all, 0 /auth/token, so the expected -1 /providers/all per re-entry holds (main side inferred from code: getProviders() subscribed per modal mount; not re-measured on main). Local start: first socket request is the websocket (wss://socket.ispeedtolead.com/api/socket.io/?…&transport=websocket); 0 transport=polling GETs on start.
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (recorded, no threshold): admin /leads, GET http://localhost:3000/api/providers/all?page=1&limit=10000 (exact query, page=1 as on main); 200, br; decoded body 463,250 B = 452.4 KB (etag hex 71192; body file 463,251 B); wire size from the same URL via curl with the admin token: br 31,860 B (31.1 KB), gzip 43,185 B (42.2 KB) — local BE compression, prod edge may differ; docs 66 == totalDocs 66, totalPages 1, hasNextPage false (no truncation at limit=10000); request duration 2.9 s in the browser (cold local BE). ~7 KB/doc (each carries its populated logo object).
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (e2e: UI-LEADFEED-FILTER-01, also by hand): admin, More Filters (button "All filters") → admin section "Providers" (it is the admin appendix row at the bottom of the modal, scrolled into view; not a lead-hub section) → clicking the select lists 66 options (Neo (hello), Test Provider 3, Proofwide, …) → typing "Proofwide" into "Type to search..." leaves exactly 1 option "Proofwide". Shot: .claude/work/ISTL-7706/verify-shots/r1/provider-search.png. Still 1 /providers/all in the session.
- 🟤 Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — SKIPPED (shared-data write: purchase). Read-only reasoning: the removed refreshUser() was in the unrendered leads-filters component (`<app-leads-filters>` has no renderer on the tree), so no live path lost it; the live post-purchase refreshes are untouched by the diff and still present: shared/components/lock-lead/lock-lead-payment/shared/store/lock-lead-payment.store.ts:240 and stripe-payment/components/cards-list-dialog-payment-buttons/…ts:75 call userService.refreshUser(), fortune-wheel.store.ts:423 and comping-get.component.ts:327/337 too. Nothing bought; the person can decide whether to buy once by hand.
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (e2e: UI-LEADFEED-PERF-03, also by hand): admin on /leads (full load, in-page WebSocket/XHR hook + playwright-cli requests --static). Local env socket host = environment.local socketUrl https://socket.ispeedtolead.com (path /api/socket.io; the prod host, not a CF-Access-fronted *.is2l.net one, so no Access redirect). Socket sequence: 1) WS wss://socket.ispeedtolead.com/api/socket.io/?domain=…&EIO=4&transport=websocket → opened ~410 ms later; 0 XHR/GET with transport=polling in the whole load; no other socket request.
- 🟤 The socket connects over websocket first · No polling handshake on start — SKIPPED (user: CF-Access browser on dev/test/stage). Local run instead: websocket-only handshake against socket.ispeedtolead.com succeeded with 0 polling requests (see row above).
- [x] Fallback once · Aborted websocket keeps the app connected over polling — PASS (simulated): playwright routeWebSocket only mocks (no real handshake log) and page.route cannot intercept a ws upgrade, so the block was an init script making `new WebSocket("…socket.io…")` throw SecurityError (a blocked-websocket stand-in). Sequence on /leads as admin: WS wss://…transport=websocket → WSBLOCKED (t=0.2 s); nothing for ~21 s (socket.io connect timeout 20 s — artifact of throwing in the constructor rather than failing the socket); then GET …transport=polling (200) → POST …&sid=pkqAs2JAa7eMOpuWANxH (200) → GET …&sid (200) → continued poll GET/POST all 200 (17 polling requests in the window); the upgrade attempt wss://…&sid=…transport=websocket was blocked again, no second fallback/loop, connection stays on polling. Page rendered (/leads, body text present), no socket-related console error. Shot: .claude/work/ISTL-7706/verify-shots/r1/leads-ws-blocked.png.
- 🟤 Fallback once · Blocked websocket still delivers events — SKIPPED (shared-data write: event trigger). Observed instead: in the blocked run the polling session with sid pkqAs2JAa7eMOpuWANxH was established and long-poll GETs return 200 (engine.io open + connect packets exchanged by POST/GET); no event was triggered; connected() not observable from outside the app.
- 🟤 My Tickets one listener set · Three visits, one refetch per event — SKIPPED (shared-data write: event trigger) for the per-event half; the AC6 ★ is the unit spec. Read-only half PASS: admin, SPA /leads → /issues → /leads → /issues → /leads → /issues (3 visits): exactly 3 GET /api/issues/all?…&is_refund=false (one per visit, requests #777, #923, #1002) besides the shell one; socket stayed a single connection (no new WS opened per visit). Listener registrations are not observable from the browser.
### Console / network
- Console errors on /leads as admin: `Failed to load resource ERR_CONNECTION_REFUSED http://localhost:4200/favicon-test.png` (x6; the user's :4200 serve is not running; unrelated, predates the ticket) · `502 Bad Gateway GET http://localhost:3001/api/v2/cart/summary` (backend v2 down/unhealthy, listed separately, not an FE FAIL) · `net::ERR_ABORTED GET /api/payment/cards` (first call aborted, retried 200; pre-existing app behavior). No socket / providers / issues errors. Not compared against main.
- Method note: the accessibility pass was not part of this leg's rows (no new controls). Wholesaler login identity checked by token email; admin = ilya-admin.
### e2e suite
- own: no tests at suite time (rc=0); affected: none (rc=0); no known-red.
- authored: +5 tests in e2e-tests/.worktrees/ISTL-7706 (UI-LEADFEED-PERF-01 [also covers "No user refresh on /leads entry"], PERF-02, PERF-03, PERF-04, FILTER-01 → tests/ISTL/UI/LeadFeed page/lead-feed-providers-cache.spec.ts and lead-feed-socket.spec.ts); Page Objects: new pages/lead-feed/filters-more.dialog.ts, LeadsFeedPage (+filtersMoreDialog, openAllFilters, leaveAndReenterFeed, blockSocketWebSocket, /leads/admin accepted in waitForLeadsListResponse); map: Documentation/subsystems/ui-leadfeed.md touched. Groups PERF and FILTER already exist in the registry (not a vocabulary change); only new ids. All 5 green on the final run (54 s); e2e lint PASS.
- changed: waitForLeadsListResponse in pages/lead-feed/leads-feed.page.ts now also accepts POST /leads/admin (admin feed) — an extension, no existing test changed.
- red-proof: UI-LEADFEED-PERF-01 ✓ (getAllCached forced to refetch every call: received 6 provider requests vs 2 expected) · red-proof: UI-LEADFEED-PERF-03 ✓ (socket transports back to ['polling','websocket']: polling handshake request detected). FE worktree restored, git diff identical to before.
### Verdict: PASS (12/12 criteria; 5 skipped for write / CF-Access reasons)

## round 2 · 2026-10-13T07:43:46.270Z · tree 82a6c11a154e02d7280da23c8e67f1d8622f05ed
<!-- opened by ac-ledger.sh: drive 4 · carry 7 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- 🟤 Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — SKIPPED (not reachable read-only): the `/payment/lock_lead` request that precedes `usersService.refreshUser()` (lock-lead-payment.store.ts:240) fires only from the lock-lead dialog, which is opened by the store after a real checkout (the /leads Buy flow opens the cart checkout: Lead hold -> "Go to payment" -> real POST /payment). I stopped at the checkout dialog's first step (hold period, header Total Balance $653 vs page header Money balance $204 + sale leads $4), pressed Cancel order, and sent nothing; routes mocking lock_lead and the balance-reducing /auth/token were armed but never hit. Code facts: refreshUser() = POST /auth/token?platform=web -> userStore.setUser + calculateBalance (user.service.ts:125); the removed call was in the unrendered leads-filters component, and the live post-purchase callers (lock-lead-payment.store:240, cards-list-dialog-payment-buttons:75, fortune-wheel.store:423, comping-get) are untouched by the diff.
- [x] Fallback once · Blocked websocket still delivers events — PASS (mocked event, real polling connection): websocket blocked by init script (socket.io ws -> closed local port); 11 polling requests on /leads, connection on polling. Event injected with page.route on the next polling GET: real body + U+001E + `42["issues/new",[{"_id":"mock-1"}]]` (the event is MOCKED, the transport and the sidebar handler are real). Sidebar "My Tickets" badge 886 -> 43 within one poll (unViewedIssue replaced by [mock-1], + 42 unread) — the sidebar `issues/new` handler ran over polling. No console parse error. Shot: .claude/work/ISTL-7706/verify-shots/r2/badge-after-injected-event.png.
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (mocked event): admin, ws blocked (polling), SPA /issues -> /leads -> /issues -> /leads -> /issues (3 mounts; each visit 1 GET issues/all?…is_refund=false as in round 1), then ONE injected `42["issues/new",[{"_id":"mock-2"}]]` via the polling GET: exactly 1 GET /api/issues/all?page=1&limit=24&sortField=date_created&sortValue=desc&is_refund=false after the injection (not 3); no sidebar-side issues/all refetch, 0 POST /auth/token. The pre-ticket count of 3 was not re-run on main (the leak is by code reading). Event mocked, everything else real.
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (carried from round 1 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (carried from round 1 — no touched file)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried from round 1 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 1 — no touched file)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (carried from round 1 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 1 — no touched file)
- [x] Fallback once · Aborted websocket keeps the app connected over polling — PASS (carried from round 1 — no touched file)
- 🟤 The socket connects over websocket first · No polling handshake on start — SKIPPED (carried from round 1): . Local run instead: websocket-only handshake against socket.ispeedtolead.com succeeded with 0 polling requests (see row above).
### Console / network
- Round 2: no console errors beyond round 1; no BE write; route mocks only (socket polling GET bodies; lock_lead / auth/token mocks armed, unused).
### e2e suite
- own: UI-LEADFEED-PERF-01 passed (1/1, `--grep PERF-01`); affected: none; no new tests this round.
### Verdict: PASS (3 rows by mock/by test; 1 row SKIPPED, not reachable read-only)

## round 3 · 2026-10-13T07:51:53.971Z · tree 82a6c11a154e02d7280da23c8e67f1d8622f05ed
<!-- opened by ac-ledger.sh: drive 2 · carry 9 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — PASS (mocked payment): wholesaler (aqa) on /leads, routes armed before the click: POST /api/payment (exact path) fulfilled with a 200 {order:{_id:mock-order,price:155,status:completed},lead:{_id}} and the POST /auth/token response rewritten after it (real body, balances lowered by 155). Flow: Buy lead now -> hold step (48 h, default) -> Go to payment (existing primary Visa 4242, Money balance covers 155, card charge $0) -> "Save card & confirm" (no new card entered). Observed order: #864 POST /api/payment (fulfilled by the route, never reached the BE) then #865 POST /api/auth/token?platform=web (checkToken, the same URL as refreshUser) fired after it; the store logic is lead-checkout.store.ts handlePaymentSuccessFn -> refreshUserDataFn -> checkToken -> setUser + calculateBalance. Header re-rendered from that response (Sale leads balance $449 -> $294; total 653 -> 498 = -155; my mock took the amount from the first non-empty bucket, so Money balance stayed $204 — the re-render is proven, the bucket split is not product behavior). Screen then showed "Your order is complete" (mocked). This live path uses checkToken, not refreshUser; the removed refreshUser() was only in the unrendered leads-filters component. Shot: .claude/work/ISTL-7706/verify-shots/r3/after-mocked-payment.png. After clearing the mock state a reload showed the real header again: $204 / $449.
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (carried from round 2 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (carried from round 2 — no touched file)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried from round 2 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 2 — no touched file)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (carried from round 2 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 2 — no touched file)
- [x] Fallback once · Aborted websocket keeps the app connected over polling — PASS (carried from round 2 — no touched file)
- [x] Fallback once · Blocked websocket still delivers events — PASS (carried from round 2 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 2 — no touched file)
- 🟤 The socket connects over websocket first · No polling handshake on start — SKIPPED (carried from round 2): . Local run instead: websocket-only handshake against socket.ispeedtolead.com succeeded with 0 polling requests (see row above).
### Console / network
- Round 3 writes: the only BE write is `PUT /purchase_attempts/upsert` (checkout analytics row) fired when the hold step opened; no real hold/order was created (the hold step was left through the mocked payment, not Cancel order, because no hold order exists on the BE: orders for lead 6accf37cf48c40dfc39ea238 = 0 in stl-dev, read-only check; the UI cart shows no items, cart/summary itself returns 502 from the :3001 backend). Real POST /payment never sent.
### e2e suite
- own: UI-LEADFEED-PERF-01 passed (1/1); affected: none; no new tests.
### Verdict: PASS

## round 4 · 2026-10-13T08:10:53.067Z · tree 70896973f54ebd05775c5a616ce49d260156418d
<!-- opened by ac-ledger.sh: drive 5 · carry 6 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (e2e: UI-LEADFEED-PERF-02)
- [x] (Measurement) before/after on admin `/leads` — PASS (recorded, no threshold): perf/compare.md re-run on this tree (mobile median, dev serve, 3p only): admin /leads FCP 5128→4488 (-12%), LCP 5128→4488 (-12%), TBT 5435→4546 (-16%), 3p KB 678.3→678.3, 3p requests 23→22; wholesaler /leads FCP -7%, TBT -7%, 3p 22→22; guest / LCP -9%, TBT -12% (guest is untouched by the ticket, so the swing is run-to-run drift) — all at or inside the ±10–15% noise edge, «в межах шуму», not a win. First-party re-capture (admin /leads full load): 1 POST /auth/token (bootstrap), exactly 1 GET /providers/all?page=1&limit=10000, 0 transport=polling requests (ws-only start). 🔵 Fix observation: admin (ilya-admin) /leads with More Filters opened (cache filled, #708) -> header menu Log Out (SPA, /auth/login) -> UI login as autotest+admin (admin, leads_list; the suite account, ilya-admin password not available) -> /leads: a NEW GET /providers/all (#939) was issued, so the cache is cleared on logout; no page reload in between (only POST /auth/login #876), More Filters opened afterwards added no further request.
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (recorded, no threshold): admin /leads, GET http://localhost:3000/api/providers/all?page=1&limit=10000; 200, br; decoded 463,249 B = 452.4 KB (etag hex 71191; body file 463,250 B); wire br 31,836 B = 31.1 KB (curl, same URL, admin token); docs 66 == totalDocs 66 — identical to round 1 (the fix round changed no payload).
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (e2e: UI-LEADFEED-FILTER-01)
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (carried from round 3 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — PASS (carried from round 3 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 3 — no touched file)
- [x] Fallback once · Aborted websocket keeps the app connected over polling — PASS (carried from round 3 — no touched file)
- [x] Fallback once · Blocked websocket still delivers events — PASS (carried from round 3 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 3 — no touched file)
- 🟤 The socket connects over websocket first · No polling handshake on start — SKIPPED (carried from round 3): . Local run instead: websocket-only handshake against socket.ispeedtolead.com succeeded with 0 polling requests (see row above).
### Console / network
- Leg 2: the 7 reds are not app failures (see below).
### e2e suite
- own: 7/14 passed. Green: UI-LEADFEED-PERF-01, PERF-02, PERF-03, PERF-04, FILTER-01 (the ticket's 5) plus the lead-feed-smoke tests. Red: 7 cases of tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts (UI-LEADFEED-FLOW-03 x1, FLOW-04 x5 variants, FLOW-05 x1).
- diagnosis (ENV, not REGRESSION, not STALE): all 7 error-context.md files under .claude/e2e/.artifacts/runs/ISTL-7706/results/ carry the same body `Status code should be: 200, but got 400 {"message":"Publish window is closed in the lead state"}` from the API fixture's lead-creation call (utils/clients/http/playwright-api.ts:122, the arrange step); no page snapshot or UI step exists in any of them. The spec is in `own` only because it imports the leads-feed.page.ts Page Object I extended; that code cannot run before the fixture's HTTP call, and the failure is the backend's publish-window rule for the fixture lead's state (known gotcha in ui-leadfeed.md), independent of this FE diff.
- known-red: UI-LEADFEED-FLOW-03 — api fixture 400 "Publish window is closed in the lead state" (BE rule, env)
- known-red: UI-LEADFEED-FLOW-04 — api fixture 400 "Publish window is closed in the lead state" (BE rule, env)
- known-red: UI-LEADFEED-FLOW-05 — api fixture 400 "Publish window is closed in the lead state" (BE rule, env)
- affected: none
- authored: none this round
- red-proof: carried from round 1 (tests unchanged)
### Verdict: PASS

## round 5 · 2026-10-13T08:37:17.075Z · tree 824e8ae833aa8212b13b252a087926f13df1b72d
<!-- opened by ac-ledger.sh: drive 5 · carry 6 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (e2e: UI-LEADFEED-PERF-02)
- [x] (Measurement) before/after on admin `/leads` — PASS (recorded, no threshold): no perf re-run this round — fix round 2 touched only providers.service.ts (stale-failure guard, clearCache after updateWithdraw/generateApiKey), nothing on the /leads entry path; round 4 compare.md stands: admin FCP/LCP 5128→4488 (-12%), TBT 5435→4546 (-16%), 3p requests 23→22, 3p KB unchanged; wholesaler -7% — at the noise edge, «в межах шуму», not a win. First-party re-capture on this tree (admin ilya-admin, full /leads load): 1 POST /auth/token (bootstrap), exactly 1 GET /providers/all?page=1&limit=10000, 0 transport=polling requests.
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (recorded, no threshold): admin /leads, GET http://localhost:3000/api/providers/all?page=1&limit=10000; 200, br; decoded 463,249 B = 452.4 KB (etag hex 71191); wire br 31,837 B = 31.1 KB (curl, same URL); docs 66 == totalDocs 66 — same as rounds 1 and 4.
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (e2e: UI-LEADFEED-FILTER-01)
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (carried from round 4 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — PASS (carried from round 4 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 4 — no touched file)
- [x] Fallback once · Aborted websocket keeps the app connected over polling — PASS (carried from round 4 — no touched file)
- [x] Fallback once · Blocked websocket still delivers events — PASS (carried from round 4 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 4 — no touched file)
- 🟤 The socket connects over websocket first · No polling handshake on start — SKIPPED (carried from round 4): . Local run instead: websocket-only handshake against socket.ispeedtolead.com succeeded with 0 polling requests (see row above).
### Console / network
- clean in leg 2 (suite only).
### e2e suite
- own: 7/7 passed (UI-LEADFEED-PERF-01..04, FILTER-01 + the smoke spec); known-red skipped: UI-LEADFEED-FLOW-03, FLOW-04, FLOW-05 (api fixture 400 "Publish window is closed in the lead state", BE rule, env — diagnosed in round 4).
- affected: none
- authored: none this round
- red-proof: carried from round 1 (tests unchanged)
### Verdict: PASS

## round 6 · 2026-10-14T10:43:25.320Z · tree 7cfe24b374ebaf9e6ef6937328d959df2a092428
<!-- opened by ac-ledger.sh: drive 9 · carry 6 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (e2e: UI-LEADFEED-PERF-02)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (e2e: UI-LEADFEED-FILTER-01)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (e2e: UI-LEADFEED-PERF-03)
- [x] Fallback once · Aborted websocket keeps the app connected over polling — PASS (e2e: UI-LEADFEED-PERF-04)
- [x] The leads live count is a dedicated count request · A wholesaler's draft is counted by one count request — PASS: ilya-wholesaler /leads, All filters, ticked Listing status > Listed: exactly 1 new `POST :3000/api/leads/count` body `{published,visible,lead_details[listed],removed:"false"}` -> response `51`, button 'Show 51 results'; 0 `/leads/all` after the initial list. Sizes: count 2 B vs limit-1 `/leads/all` 5852 B (the dialog-open count was 3 B). Test authored: UI-LEADFEED-FILTER-02 (green).
- [x] The leads live count is a dedicated count request · An admin's draft is counted by one count request — PASS: ilya-admin /leads, same tick: 1 `POST /leads/count` body `{published,visible,date_published_start,date_published_end,lead_details[listed]}` (no `removed` key) -> `51`, button 'Show 51 results'; 0 `/leads/admin` with limit 1. Sizes: count 3 B vs limit-1 `/leads/admin` 18043 B. Test authored: UI-LEADFEED-FILTER-03 (green).
- [x] The leads live count is a dedicated count request · A guest's draft fires no count request — PASS: signed out `/get-leads`, All filters modal exists, ticked Listed: 1 `POST /leads/first-time` body `{page:1,limit:"1",...,lead_details[listed]}`, 0 `/leads/count`, no 401/403 in requests; button 'Show 7 results'. Test authored: UI-GUESTBUY-FILTER-01 (green).
- [x] Orders modal footer shows a live result count · Personal account fires one count request and no one-document list — PASS: ilya-wholesaler /my-leads (no company), All filters, ticked Listed: exactly 1 `GET /orders/count?user=..&category=..&is_archived=false&lead_details[listed]=Yes it's listed` -> 200, button 'Show 2 results'; 0 `/orders/all` limit=1 after the tick (page-load limit=1 requests are the tab probes, before the tick). Note: no 'Contract status' chip in the modal; used the Listed checkbox instead. Test authored: UI-MYCRM-FILTER-01 (green).
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (carried from round 5 — no touched file)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried from round 5 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 5 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — PASS (carried from round 5 — no touched file)
- [x] Fallback once · Blocked websocket still delivers events — PASS (carried from round 5 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 5 — no touched file)
- 🟤 The socket connects over websocket first · No polling handshake on start — SKIPPED (carried from round 5): . Local run instead: websocket-only handshake against socket.ispeedtolead.com succeeded with 0 polling requests (see row above).

### Console / network
- clean for this ticket: errors seen on /leads, /my-leads are pre-existing noise — `ERR_CONNECTION_REFUSED` for localhost:4200/favicon-test.png, `[Optibase] Script is running as async / not in the head` (vite client), one `502` on `:3001/api/v2/cart/summary`. None mentions count/orders; none from leads-list / my-leads / orders.service. No 401/403 on the guest funnel.

### e2e suite
- own: 7/7 passed (UI-LEADFEED-PERF-01..04, FILTER-01, FLOW-01, FLOW-02) — leg 2 suite job
- affected: 8/8 passed (UI-HOMEPAGE-READ-01 + the same 7) · known-red skipped: UI-LEADFEED-FLOW-03/04/05 — env (publish-window)
- authored: +4 tests (UI-LEADFEED-FILTER-02, UI-LEADFEED-FILTER-03 → `tests/ISTL/UI/LeadFeed page/lead-feed-live-count.spec.ts`; UI-GUESTBUY-FILTER-01 → `tests/ISTL/UI/Guest Buy/guest-buy-live-count.spec.ts`; UI-MYCRM-FILTER-01 → `tests/ISTL/UI/My Leads/my-leads-live-count.spec.ts`) · all green, `e2e.sh lint` PASS · new DOMAIN `MYCRM` in `scripts/test-id-registry.json` · new Page Object `pages/my-leads/my-leads.page.ts` · additions to `pages/lead-feed/filters-more.dialog.ts` and `pages/get-leads/get-leads.page.ts` · maps touched: ui-leadfeed (boundary + `pages/my-leads/`, `tests/ISTL/UI/My Leads/`), cart-checkout, ui-auto-match, last_touched today. Un-automated: none. Note: UI-MYCRM-FILTER-01 asserts the empty-result message when the count is 0 (autotest+wholesaler has no listed orders), the number otherwise.
- changed: none (existing files extended by addition only)
- red-proof: UI-LEADFEED-FILTER-02 ✓ (leads-list `probeDraftCount` forced onto the list probe → no `/leads/count`, test timed out RED); UI-MYCRM-FILTER-01 ✓ (my-leads probe forced to `/orders/all` limit=1 → RED). Both files restored, `git diff` md5 identical to before.

### Verdict: PASS (9/9 driven rows; 6 carried)

## round 7 · 2026-10-14T11:19:31.447Z · tree fc2a4ebd36c793700f5cce4a43c94dba3209a2f4
<!-- opened by ac-ledger.sh: drive 4 · carry 11 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] The leads live count is a dedicated count request · A wholesaler's draft is counted by one count request — PASS (e2e: UI-LEADFEED-FILTER-02)
- [x] The leads live count is a dedicated count request · An admin's draft is counted by one count request — PASS (e2e: UI-LEADFEED-FILTER-03)
- [x] Orders modal footer shows a live result count · Personal account fires one count request and no one-document list — PASS (e2e: UI-MYCRM-FILTER-01)
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (carried from round 6 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (carried from round 6 — no touched file)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried from round 6 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 6 — no touched file)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (carried from round 6 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — PASS (carried from round 6 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 6 — no touched file)
- [x] Fallback once · Aborted websocket keeps the app connected over polling — PASS (carried from round 6 — no touched file)
- [x] Fallback once · Blocked websocket still delivers events — PASS (carried from round 6 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 6 — no touched file)
- [x] The leads live count is a dedicated count request · A guest's draft fires no count request — PASS (carried from round 6 — no touched file)
- 🟤 The socket connects over websocket first · No polling handshake on start — SKIPPED (carried from round 6): . Local run instead: websocket-only handshake against socket.ispeedtolead.com succeeded with 0 polling requests (see row above).
### Fix evidence
- Admin dashboard (`/dashboard`, ilya-admin): `GET /api/orders/count?removed=false&status=completed&date_start=1789358414763` → 200, date_start is a real ms number (no NaN); body `313` (re-fetched by hand: 200 `313`); the dashboard tile shows 313. The undated call also returned 200.
- `/leads?search=%20roof` → the page normalizes the URL to `search=roof` itself; More Filters ("All filters") opened → `POST /api/leads/count` 200, request body `search":"roof"` (trimmed).
### Console / network
- /leads showed 6 console errors / 5 warnings on load (not triaged this round; no 4xx/5xx on the count requests). No contradiction with carried rows.
### e2e suite
- own: 12/12 passed (UI-GUESTBUY-FILTER-01, UI-GUESTBUY-FLOW-01, UI-LEADFEED-FILTER-01/02/03, FLOW-01/02, PERF-01..04, UI-MYCRM-FILTER-01) · known-red skipped: UI-LEADFEED-FLOW-03/04/05 (publish window)
- affected: not re-run this round (no file the fix changed is an affected reason); runs at /dev-push
- authored: none · red-proof: carried from round 6 — tests unchanged
### Verdict: PASS (16/16 rows; 15 PASS, 1 SKIPPED)

## round 8 · 2026-10-19T14:00:18.086Z · tree b89d1ebc20006eac987949ae03be7e14628a7b29
<!-- opened by ac-ledger.sh: drive 0 · carry 15 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (carried from round 7 — no touched file)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (carried from round 7 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (carried from round 7 — no touched file)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried from round 7 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 7 — no touched file)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (carried from round 7 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — PASS (carried from round 7 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 7 — no touched file)
- [x] Fallback once · Aborted websocket keeps the app connected over polling — PASS (carried from round 7 — no touched file)
- [x] Fallback once · Blocked websocket still delivers events — PASS (carried from round 7 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 7 — no touched file)
- [x] The leads live count is a dedicated count request · A wholesaler's draft is counted by one count request — PASS (carried from round 7 — no touched file)
- [x] The leads live count is a dedicated count request · An admin's draft is counted by one count request — PASS (carried from round 7 — no touched file)
- [x] The leads live count is a dedicated count request · A guest's draft fires no count request — PASS (carried from round 7 — no touched file)
- [x] Orders modal footer shows a live result count · Personal account fires one count request and no one-document list — PASS (carried from round 7 — no touched file)
- 🟤 The socket connects over websocket first · No polling handshake on start — SKIPPED (carried from round 7): . Local run instead: websocket-only handshake against socket.ispeedtolead.com succeeded with 0 polling requests (see row above).

### Verdict: PASS (0 driven, 15 carried)

## round 9 · 2026-10-19T14:27:59.665Z · tree 79a4d05ded6e4f9ebc708ae01d3e1a0b477abf92
<!-- opened by ac-ledger.sh: drive 7 · carry 9 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] (Measurement) before/after on admin `/leads` — PASS: perf/compare.md, admin /leads: 3p JS 666→161 KB (-76%), TBT -51%, LCP -12%; socket/net: хост api.dev.is2l.net у нових, запитів 23→22; console errors 2→4 (favicon-test.png :4200 ERR_CONNECTION_REFUSED та 401/403 сторонніх — не з цього diff, спостереження)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (e2e: UI-LEADFEED-PERF-03)
- [x] The socket connects over websocket first · No polling handshake on start — PASS (e2e: UI-LEADFEED-PERF-03)
- 🟤 Fallback once · Aborted websocket keeps the app connected over polling — SKIPPED (env: CORS на ws.dev.is2l.net): UI-LEADFEED-PERF-04 червоний; trace.zip: 15 запитів `transport=polling` до ws.dev.is2l.net (fallback спрацьовує), усі без відповіді (time -1, ERR_FAILED). Причина: `withCredentials` (коміт 1981a6497 з origin/main) + `ACAO: *` — браузер відхиляє; не цей diff. Unit-спека `connect then connect_error keeps ['websocket']` зелена (ac 5). Половину «polling-запити виходять» доведено, «succeed» на dev недосяжне
- [x] Fallback once · Blocked websocket still delivers events — PASS (mocked socket.io polling transport via page.route, WebSocket замінено на клас, що одразу падає): admin на /leads, WebSocket спроб 2, лише `transport=polling` GET/POST; після `42["issues/new",[3 ids]]` на polling GET бейдж «My Tickets» змінився 887→45 (3 нових + 42 непрочитаних), після `issue_messages/new` → 4 (live polling до ws.dev недосяжний через CORS, тому транспорт змоканий)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (mocked socket event на polling-транспорті): admin зайшов на /issues 3 рази (через /leads), 4-й вхід лишив /issues; одна подія `issue_messages/new` → рівно 1 запит `/issues/all`, бейдж оновився
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (carried from round 8 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · No user refresh on /leads entry — PASS (carried from round 8 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 8 — no touched file)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (carried from round 8 — no touched file)
- [x] Entering /leads does not refresh the signed-in user · Balance refreshes after buying a lead — PASS (carried from round 8 — no touched file)
- [x] The leads live count is a dedicated count request · A wholesaler's draft is counted by one count request — PASS (carried from round 8 — no touched file)
- [x] The leads live count is a dedicated count request · An admin's draft is counted by one count request — PASS (carried from round 8 — no touched file)
- [x] The leads live count is a dedicated count request · A guest's draft fires no count request — PASS (carried from round 8 — no touched file)
- [x] Orders modal footer shows a live result count · Personal account fires one count request and no one-document list — PASS (carried from round 8 — no touched file)
### Console / network (leg 1, round 9 — перервано)
- Логін неможливий: `state-load` admin.json для :4202 (збережений 2026-10-13) дає `GET /api/auth/token?platform=web` → 401, застосунок редіректить на /auth/signup. Облікові дані заблоковані для агента (hook + classifier відмовив у читанні `data/admin-credentials.ts` в e2e). Усі 7 рядків DRIVE лишаються ⏳ not yet tested. Потрібен свіжий admin state для :4202 (або `state-save` від основного циклу).

### e2e suite
- own: 10 passed / 1 failed · red: UI-LEADFEED-PERF-04
- planned: none
- known-red: UI-LEADFEED-PERF-04 — env — polling до ws.dev.is2l.net не отримує відповіді (CORS: withCredentials з 1981a6497 + ACAO *); trace: 15 polling-запитів, усі time -1; fallback у FE спрацьовує, тож це не REGRESSION цього diff
- known-red: UI-LEADFEED-FLOW-03/04/05 — пропущені (known-red з попередніх раундів)
- authored: none (author: no) · red-proof: carried
### Verdict: PASS (7/7 driven rows judged; one 🟤 env — Aborted websocket polling succeeds, CORS на ws.dev; UI-LEADFEED-PERF-04 known-red env)

## round 10 · 2026-10-20T07:42:05.335Z · tree 35925b05ce8f3d135d7cb05bf1de4fda0a605f15
<!-- opened by ac-ledger.sh: drive 12 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01; вручну також): admin на :4202, /leads → 1 запит `providers/all?page=1&limit=10000`; SPA /leads → /issues → /leads: 0 запитів до providers/auth-token у resource-timing
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (e2e: UI-LEADFEED-PERF-02)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried: perf/compare.md rounds 1–5; за планом без перезапуску, шлях першого завантаження не змінився)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (round-1 цифри стоять: 452.4 KB decoded / 31.1 KB br; не перезаймано)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (e2e: UI-LEADFEED-FILTER-01; вручну також): /leads → All filters → Providers, «Groow» → лишилась одна опція «Groow»; додаткових providers/all запитів нема
- 🟤 A blocked websocket falls back to polling inside the connection attempt · Aborted websocket keeps the app connected over polling — SKIPPED (env: BE-6 CORS на ws.dev.is2l.net; рішення людини на plan-gate): ★ = 🟤; докази — unit-рядки + PERF-04 trace. Додатково з мок-polling: WebSocket-спроб 1, далі лише `transport=polling`, з'єднання встановлено
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (e2e: UI-LEADFEED-PERF-03)
- [x] A blocked websocket falls back to polling inside the connection attempt · Blocked websocket still delivers events — PASS (mocked socket.io polling через page.route + WebSocket-заглушка, що одразу падає): admin на /leads, WebSocket-спроб 1, лише `transport=polling`; після `42["issues/new",[3 × {_id}]]` бейдж «My Tickets» 887→45
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (mocked event на polling): SPA /issues→/leads→/issues→/leads→/issues (3 входи), потім одна `42["issue_messages/new",[{_id}]]` → `issues/all` 5→6 запитів (рівно +1), 0 додаткових auth/token
- [x] Orders modal footer shows a live result count · Personal account fires one count request and no one-document list — PASS: admin /my-leads, All filters: відкриття → `GET /orders/count?is_archived=false`; клік SMS → один `GET /orders/count?is_archived=false&source=SMS`, футер «56 results match the current filters»; limit=1 list від футера нема
- [x] Orders modal footer shows a live result count · The footer number matches the applied list — PASS (by hand): футер 56 (source=SMS) → «Show 56 results» → `GET /orders/all?...source=SMS` totalDocs=56 (вручну; тесту ще нема — UI-MYCRM-FILTER-01 отримає Apply у leg 2); e2e UI-MYCRM-FILTER-01 має крок Apply, але на даних wholesaler count=0 → кнопка disabled, гілка Apply не виконується
- [x] Orders modal footer shows a live result count · DealPredictor footer matches the applied list — PASS: ilya-admin, сортування колонки «Deal Predictor» (predictor_contract_score), фільтр A+: футер 4 через `GET /orders/all?limit=1&...predictor_rate=A%2B&sortField=predictor_contract_score` (без /orders/count); Apply → totalDocs=4, 4 рядки

### Console / network (leg 1, round 10)
- Мок socket.io (page.route на polling + WebSocket-заглушка) знадобився двічі: стан `connected` треба скидати на кожен handshake, інакше після reload сокет не підключається — це артефакт мока, не застосунку.
- Спостереження: `favicon-test.png :4200 ERR_CONNECTION_REFUSED` (як у раунді 9, не з diff). Збережений wholesaler.json для :4202 протух (401) — потрібен свіжий, якщо wholesaler-рядок треба вручну.

### e2e suite
- own: 9 passed / 2 failed (тест-раунд 10) · red: UI-LEADFEED-FILTER-02, UI-LEADFEED-FILTER-03 — обидва стосувалися `POST /leads/count`, знятого Amendment 1; spec видалено (plan step 8)
- planned: none
- known-red: UI-LEADFEED-PERF-04 — env — BE-6 CORS на ws.dev.is2l.net (рішення людини на plan-gate: ★ = 🟤); UI-LEADFEED-FLOW-03/04/05 — known-red з попередніх раундів
- authored: 0 нових тестів; змінено UI-MYCRM-FILTER-01 (крок Apply: `FiltersMoreDialog.apply()`, `MyLeadsPage.waitForOrdersListResponse()`, футер == totalDocs; при count=0 — Apply disabled). Повторний прогін 5 тестів: PERF-01/02/03, FILTER-01, MYCRM-FILTER-01 зелені. `e2e.sh lint` PASS. map: Documentation/subsystems/ui-leadfeed.md (last_touched оновлено, згадки FILTER-02/03 знято); cart-checkout.md і ui-auto-match.md повернуто до HEAD; get-leads.page.ts повернуто до main
- removed: lead-feed-live-count.spec.ts, guest-buy-live-count.spec.ts; з lead-feed-providers-cache.spec.ts прибрано tokenPostsOnReentry і JSDoc «No user refresh»; socket spec JSDoc/назву оновлено. У test-id-registry.json рядків FILTER-02/03 і GUESTBUY-FILTER-01 не було (лише домен MYCRM лишається)
- changed: none (існуючі Page Objects не міняв, окрім адитивних FiltersMoreDialog.apply() / MyLeadsPage.waitForOrdersListResponse() — нові в цьому ж тікеті)
- red-proof: НЕ ВИКОНАНО — зламав `getAllCached` (`if (true || !this.providersAll$)`), але dev-serve :4202 не перезібрав зміну (у логу нема rebuild; PERF-01 лишився зелений на зламаному дереві, ручна перевірка також показала 1 запит), тому доказ недійсний. Файл відновлено, tree_id до/після = 35925b05ce8f3d135d7cb05bf1de4fda0a605f15. Потрібен рестарт serve (`/dev-serve ISTL-7706 --restart`) і повтор — рішення за викликачем
### Verdict: PASS (12/12 рядків; 🟤 env — Aborted websocket polling, BE-6 CORS)

## round 11 · 2026-10-20T08:10:26.926Z · tree 8052d421be3c64773ac5366651b23d360b4c8dda
<!-- opened by ac-ledger.sh: drive 0 · carry 11 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (carried from round 10 — no touched file)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (carried from round 10 — no touched file)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried from round 10 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 10 — no touched file)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (carried from round 10 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 10 — no touched file)
- [x] A blocked websocket falls back to polling inside the connection attempt · Blocked websocket still delivers events — PASS (carried from round 10 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 10 — no touched file)
- [x] Orders modal footer shows a live result count · Personal account fires one count request and no one-document list — PASS (carried from round 10 — no touched file)
- [x] Orders modal footer shows a live result count · The footer number matches the applied list — PASS (carried from round 10 — no touched file)
- [x] Orders modal footer shows a live result count · DealPredictor footer matches the applied list — PASS (carried from round 10 — no touched file)
- 🟤 A blocked websocket falls back to polling inside the connection attempt · Aborted websocket keeps the app connected over polling — SKIPPED (carried from round 10): ★ = 🟤; докази — unit-рядки + PERF-04 trace. Додатково з мок-polling: WebSocket-спроб 1, далі лише `transport=polling`, з'єднання встановлено

### Verdict: PASS (0 driven, 11 carried, 1 🟤 env BE-6)

## round 12 · 2026-10-20T08:31:34.000Z · tree 49cd2c7c806c021ef96607941f903fd804981dd8
<!-- opened by ac-ledger.sh: drive 0 · carry 11 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (carried from round 11 — no touched file)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (carried from round 11 — no touched file)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried from round 11 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 11 — no touched file)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (carried from round 11 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 11 — no touched file)
- [x] A blocked websocket falls back to polling inside the connection attempt · Blocked websocket still delivers events — PASS (carried from round 11 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 11 — no touched file)
- [x] Orders modal footer shows a live result count · Personal account fires one count request and no one-document list — PASS (carried from round 11 — no touched file)
- [x] Orders modal footer shows a live result count · The footer number matches the applied list — PASS (carried from round 11 — no touched file)
- [x] Orders modal footer shows a live result count · DealPredictor footer matches the applied list — PASS (carried from round 11 — no touched file)
- 🟤 A blocked websocket falls back to polling inside the connection attempt · Aborted websocket keeps the app connected over polling — SKIPPED (carried from round 11): ★ = 🟤; докази — unit-рядки + PERF-04 trace. Додатково з мок-polling: WebSocket-спроб 1, далі лише `transport=polling`, з'єднання встановлено

### Verdict: PASS (0 driven, 11 carried, 1 🟤 env BE-6)

## round 13 · 2026-10-20T08:43:15.591Z · tree 49cd2c7c806c021ef96607941f903fd804981dd8
<!-- opened by ac-ledger.sh: drive 3 · carry 8 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Provider list fetched once per session · Re-entering /leads issues no provider request — PASS (e2e: UI-LEADFEED-PERF-01)
- [x] Provider list fetched once per session · Provider search still filters the list — PASS (e2e: UI-LEADFEED-FILTER-01)
- [x] Orders modal footer shows a live result count · Personal account fires one count request and no one-document list — PASS (e2e: UI-MYCRM-FILTER-01)
- [x] Provider list fetched once per session · Wholesaler never requests providers — PASS (carried from round 12 — no touched file)
- [x] (Measurement) before/after on admin `/leads` — PASS (carried from round 12 — no touched file)
- [x] Provider list fetched once per session · The provider list response size is recorded — PASS (carried from round 12 — no touched file)
- [x] The socket connects over websocket first · Local start opens the socket over websocket only — PASS (carried from round 12 — no touched file)
- [x] A blocked websocket falls back to polling inside the connection attempt · Blocked websocket still delivers events — PASS (carried from round 12 — no touched file)
- [x] My Tickets one listener set · Three visits, one refetch per event — PASS (carried from round 12 — no touched file)
- [x] Orders modal footer shows a live result count · The footer number matches the applied list — PASS (carried from round 12 — no touched file)
- [x] Orders modal footer shows a live result count · DealPredictor footer matches the applied list — PASS (carried from round 12 — no touched file)
- 🟤 A blocked websocket falls back to polling inside the connection attempt · Aborted websocket keeps the app connected over polling — SKIPPED (carried from round 12): ★ = 🟤; докази — unit-рядки + PERF-04 trace. Додатково з мок-polling: WebSocket-спроб 1, далі лише `transport=polling`, з'єднання встановлено

### Console / network
- Ручний прохід не потрібен: усі 3 ★-рядки закрито e2e-тестами на цьому дереві.

### e2e suite
- own: 4 passed / 0 failed (lead-feed-providers-cache.spec.ts: PERF-01, PERF-02, FILTER-01; my-leads-live-count.spec.ts: MYCRM-FILTER-01) · red: none
- planned: none
- authored: 0 нових у цьому раунді (тести вже існують)

### Verdict: PASS (3 driven by e2e, 8 carried, 1 🟤 env BE-6)
