## round 1 · tree b4fb0829c5e1763146e0cd5719bb8672a8aca938
### Acceptance criteria
- [x] A customer deep link does not light the admin filter — PASS (e2e driven via the new pending test; ISTL-7691.pending.spec.ts)
- [x] Picking a State on AutoMatch writes the URL — PASS (e2e driven via the new pending test; ISTL-7691.pending.spec.ts)
- [x] A reload restores the applied filters — PASS (e2e driven via the new pending test; ISTL-7691.pending.spec.ts)
- [x] My Tickets and QualityHub write too — PASS (e2e driven via the new pending test; ISTL-7691.pending.spec.ts)
- ⏳ My leads still owns its URL
- [x] Browser Back on AutoMatch — PASS (e2e: pending test; GA,AL → Back = Georgia chip + one states=GA request, history.length unchanged; Forward = Alabama)
- [x] Browser Back on the lead feed — PASS (e2e: pending test; /leads as wholesaler Alabama→Alaska, Back restores Alabama chip, no Alaska chip)
- [x] Admin round trip with Cancel and confirm — PASS (hand-driven + e2e: on-dialog text «Your selected states and counties will be kept and come back when you switch to States.», Cancel keeps State section + unticked chip, confirm → ZIP input & State hidden; off-dialog «Your entered ZIP codes will be cleared.» only with a ZIP typed, Cancel keeps ZIP input, confirm → State back)
- [x] Status under County at 1440 — PASS (e2e driven via the new pending test; ISTL-7691.pending.spec.ts)
- [x] Support modal without Rate comment — PASS (e2e driven via the new pending test; ISTL-7691.pending.spec.ts)
- [x] QualityHub state deep link filters — PASS (e2e driven via the new pending test; ISTL-7691.pending.spec.ts)
- [ ] A states deep link is ignored on both hosts — FAILED: `/auto-match?states=GA` and `/lead-hub?states=GA` apply no chip and send no state filter (OK), but the URL is NOT rewritten without `states`: observed `/auto-match?states=GA&page=1` and `/lead-hub?states=GA&page=1` (scenario: 'the URL is rewritten without states'). Cause: `states` is not in urlKeys so pageOwnedUrlParams carries it through as page-owned.
- [ ] QA path — State and County survive a ZIP round trip — FAILED: chips Georgia + county and request `states=GA&county=<id>` with no zips are right, but the URL is `/auto-match?page=1&county_slugs=<id>` — `state=GA` is missing (scenario expects `state=GA&county_slugs=<id>`). Reproduced WITHOUT the ZIP round trip (State+County picked in the modal, Show results) so it is not ZIP related. Consequence: reload of that URL drops everything — chips empty, URL back to `?page=1` (AC11 'a reload restores the applied filters' broken for State+County).
- ⏳ Closing the lead editor keeps the filters (manual)
- ⏳ Paging keeps the filters (manual)
- ⏳ 4 promoted reds diagnosis
### Console / network
- ⏳
### e2e suite
- search-filters: 16 passed / 18 failed (handed over; 14 known reds)
### Diagnosis of the 4 new promoted reds
- #1 «A Combined row applied by a bare Enter enables the button» — REGRESSION: search "Texas, Vacant" is applied then read back from the URL through hydrateUrlFilters → handleFiltersFromApi, whose string branch does `val.split(',').join(SEPARATOR)`; box shows `Texas; Vacant` (hand repro on /leads, URL `search=Texas,%20Vacant`). Cause: this round's URL read-back of `search` (search-filters.component followUrl/readUrl + utils.hydrateUrlFilters).
- #2 «A picked suggestion enables the button» — REGRESSION: same cause; picking "Kingman, AZ" renders chip `Search: Kingman; AZ` (hand repro), so the `Search: Kingman, AZ` locator is not found.
- #3 «No blank band under the pinned bar» — NOT THIS ROUND: the worktree base is 115 commits behind origin/main and still carries the pre-fix `search-filters__container--filter-placeholder` markup (absent on origin/main); this round does not touch that markup (`git diff HEAD` on search-filters.component.html is empty). Hand repro at 375: pinned `.search-filters__filters--pinned` is visibility:hidden inside the placeholder container.
- #4 «Every host keeps the painted card» — NOT THIS ROUND: same stale-base cause (ISTL-7767 second-round fix lives on main, not in this tree).

## round 2 · tree b4fb0829c5e1763146e0cd5719bb8672a8aca938
Continues round 1, interrupted; same tree.
### Acceptance criteria
- [x] A customer deep link does not light the admin filter — PASS (carried from round 1 — same tree)
- [x] Picking a State on AutoMatch writes the URL — PASS (carried from round 1 — same tree)
- [x] A reload restores the applied filters — PASS (carried from round 1 — same tree)
- [x] My Tickets and QualityHub write too — PASS (carried from round 1 — same tree)
- [x] Browser Back on AutoMatch — PASS (carried from round 1 — same tree)
- [x] Browser Back on the lead feed — PASS (carried from round 1 — same tree)
- [x] Admin round trip with Cancel and confirm — PASS (carried from round 1 — same tree)
- [x] Status under County at 1440 — PASS (carried from round 1 — same tree)
- [x] Support modal without Rate comment — PASS (carried from round 1 — same tree)
- [x] QualityHub state deep link filters — PASS (carried from round 1 — same tree)
- [ ] A states deep link is ignored on both hosts — FAILED (carried from round 1 — same tree): URL stays `?states=GA&page=1`, expected rewritten without `states`
- [ ] QA path — State and County survive a ZIP round trip — FAILED (carried from round 1 — same tree): URL `?page=1&county_slugs=<id>` lacks `state=GA`; reload drops chips
- ⏳ My leads still owns its URL
- ⏳ Closing the lead editor keeps the filters (manual)
- ⏳ Paging keeps the filters (manual)
- [x] My leads still owns its URL — PASS with a wording caveat (e2e: pending test, wholesaler /my-leads, chip + Apply): the panel adds no key of its own; the PAGE writes its own query `?page=1&lead_details[listed]=…` (my-leads.component owns the URL, `[skipUrlSync]="true"`). The scenario's literal «URL does not change» is not what happens — the URL does change, but only in the host's own format; judged as intended (host owns its URL).
- [x] Closing the lead editor keeps the filters — PASS (hand, ilya-admin): `/lead-hub?state=CA&page=2` → edit button opened `…&open=<id>` → editor close button → URL `/lead-hub?page=2&state=CA`, State California chip kept, no extra `/leads/admin` request (2 before, 2 after). GA has only 2 leads on dev, so CA (25 leads) was used.
- [x] Paging keeps the filters — PASS (hand, ilya-admin): `/lead-hub?state=CA` (25 leads found) → page 2 → URL `?page=2&state=CA`, State California chip kept; request `leads/admin?page=2&limit=24&state=CA`.
### Console / network
- Pages driven: /my-leads, /lead-hub (CA, GA, TX/FL), /leads. No uncaught exceptions from the app. Own calls clean except the known cancelled (ERR_ABORTED) in-flight requests.
- Noise, not counted: `http://localhost:4200/favicon-test.png` ERR_CONNECTION_REFUSED (asset URL points at the user's reserved :4200), hs-scripts ORB-blocked, `settings/slug/custom_html_banner_active` 404.
### Backend (not FE)
- `GET :3001/api/v2/cart/summary` → 502 Bad Gateway on every page (known gateway fault, same as the ISTL-7683/7700 reds).
### e2e suite
- search-filters: 27 passed / 19 failed (handed over, 10.9 min, not re-run).
- KNOWN environment-wide: ISTL-7683.spec x3, ISTL-7700.spec x3, ISTL-7767.spec :104 :206 :226, search-filters.spec :317 :353.
- STALE BASE (not this round): ISTL-7767-2.spec :74 :108, ISTL-7767.spec :153 :182.
- REGRESSION of this round: search-filters.spec :76, :111, :155 (see Diagnosis).
- pending (ISTL-7691.pending.spec.ts): 13 tests, 12 green + 1 red (QA path — State and County survive a ZIP round trip = FAILED row). +1 authored this round: «My leads still owns its URL» (green, run alone). Housekeeping: 3 MISMATCH names fixed (suffixes dropped, other-hosts describe merged into the requirement describe, «Browser Back on AutoMatch» nested under `The panel follows the URL…` › `on AutoMatch`). The 6 renamed/new tests re-run green. `e2e.sh lint` clean; `e2e.sh check` → OK 13 match, 1 TODO (A states deep link is ignored on both hosts — FAILED, so no test).
- red-proof: not run (final-eligible: no).
- Not automated: Closing the lead editor / Paging (manual, ride shared dev data).
### Diagnosis
- :111 «A picked suggestion is sent as the search text, not as State/County params» — REGRESSION, same cause as :76/:155. Hand repro on /leads as wholesaler: typed «kingman», picked «Kingman, AZ» (ArrowDown+Enter) → URL `?page=1&search=Kingman,%20AZ` (right), but the box shows `Kingman; AZ`, the chip `Search: Kingman; AZ`, and the list request that follows is `search=Kingman;%20AZ` (the test expects `search=Kingman, AZ`). Cause: URL read-back of `search` via hydrateUrlFilters → handleFiltersFromApi (split on ',' joined with ';'), which then re-applies and re-sends the mangled value. No state/county params were sent.
### Verdict
FAIL (13/15 runtime rows PASS; 2 carried FAILED rows + 1 regression)
FAILED items (feed fix-list.md):
1. A states deep link is ignored on both hosts — observed `/auto-match?states=GA` and `/lead-hub?states=GA` keep `states=GA&page=1` in the URL; expected the URL rewritten without `states` (`states` is not in urlKeys so it is carried as a page-owned param).
2. QA path — State and County survive a ZIP round trip — observed URL `/auto-match?page=1&county_slugs=<id>` without `state=GA` (reload drops chips); expected `state=GA&county_slugs=<id>`.
3. Search read-back regression (search-filters.spec :76 :111 :155) — observed `search` read back from the URL turns «Texas, Vacant» / «Kingman, AZ» into «Texas; Vacant» / «Kingman; AZ» in the box, chip and list request; expected the comma text unchanged.
Note for gate: scenario «My leads still owns its URL» says «URL does not change»; actually the page writes its own `page=1&lead_details[...]` — passed as host-owned, wording differs.

## round 3 · tree 85b16759c1513f426ea0dcb8e3506b1075d0a58f
### Acceptance criteria
- [x] A customer deep link does not light the admin filter — PASS (e2e: pending test, green in suite)
- [x] Picking a State on AutoMatch writes the URL — PASS (e2e: pending test)
- [x] A reload restores the applied filters — PASS (e2e: pending test)
- [x] My Tickets and QualityHub write too — PASS (e2e: pending test)
- [x] My leads still owns its URL — PASS (e2e: pending test; gate-approved reading: page's own page/lead_details keys allowed)
- [x] Browser Back on AutoMatch — PASS (e2e)
- [x] Browser Back on the lead feed — PASS (e2e)
- [x] Admin round trip with Cancel and confirm — PASS (e2e)
- [x] Status under County at 1440 — PASS (e2e)
- [x] Support modal without Rate comment — PASS (e2e)
- [x] QualityHub state deep link filters — PASS (e2e)
- [x] QA path — State and County survive a ZIP round trip — PASS (e2e)
- [x] A states deep link is ignored on both hosts — PASS (hand, ilya-admin): `/auto-match?states=GA` → URL `/auto-match?page=1`, no Georgia chip, no state in requests; `/lead-hub?states=GA` → `/lead-hub?page=1`, first `leads/admin` carries no state. Authored + green alone
- [x] Closing the lead editor keeps the filters — PASS (hand): `/lead-hub?state=CA&page=2` → edit → `&open=<id>` → close → `?page=2&state=CA`, California chip kept, no extra `leads/admin` request
- [x] Paging keeps the filters — PASS (hand): `/lead-hub?state=CA` → page 2 → `?page=2&state=CA`, chip kept, request `page=2&limit=24&state=CA`
- [x] Hand smoke of the 3 fixes — PASS: State+County URL (`state=GA&county_slugs`) + reload = e2e QA path green; search comma = promoted :76/:111/:155 green; hand: `/auto-match?state=GA` keeps `?page=1&state=GA`
- [x] :122 — FLAKY, see Diagnosis
- :122 — rerun 1 red, rerun 2 green (8.9s) => FLAKY (KNOWN env). Fix round touched no layout/scroll code.
### Console / network
- Pages: /auto-match, /lead-hub (states, CA, paging, editor). No uncaught app exceptions. Noise: `localhost:4200/favicon-test.png` refused.
### Backend (not FE)
- `GET :3001/api/v2/cart/summary` 502 on every page (known).
### e2e suite
- search-filters: 31 passed / 16 failed (handed over). 13 pending green + 1 authored this round (A states deep link is ignored on both hosts) = 14 pending, all green. Reds: KNOWN env — ISTL-7683 x3, ISTL-7700 x3, ISTL-7767 :104 :206 :226, search-filters.spec :317 :353; STALE BASE — ISTL-7767-2 :74 :108, ISTL-7767 :153 :182; ISTL-7691.spec :122 FLAKY.
- authored: ISTL-7691.pending.spec.ts +1 (A states deep link is ignored on both hosts). `e2e.sh lint` clean; `e2e.sh check` OK 14 match, 0 MISMATCH, 0 TODO.
- red-proof (temporary edits, restored; `git diff` sha identical before/after):
  - A states deep link is ignored on both hosts ✓ (removed the retiredUrlKeys skip in pageOwnedUrlParams)
  - QA path — State and County survive a ZIP round trip ✓ (dropped outranksState arg to filtersToAPI)
  - Picking a State on AutoMatch writes the URL ✓, My Tickets and QualityHub write too ✓, Browser Back on AutoMatch ✓, Browser Back on the lead feed ✓ (writeUrl made a no-op)
  - A reload restores the applied filters ✓, QualityHub state deep link filters ✓ (hydrate({}) in handleQueryParams)
  - A customer deep link does not light the admin filter ✓ (removed the filterCredentials gate in the URL door; admin variant red under hydrate break)
  - Admin round trip with Cancel and confirm ✓ (needsZipsConfirm bypassed)
  - Status under County at 1440 ✓ (dropped automatchActivity from columnLeft)
  - Support modal without Rate comment ✓ (injected a Rate comment section)
  - My leads still owns its URL ✓ (panel writes a foreign `panel_key`; note: removing the skipUrlSync guard alone does NOT redden it, because the orders panel's own keys are `lead_details[...]`, which the test's allowed pattern accepts — a weak spot, not a bug)
### Diagnosis
- ISTL-7691.spec :122 «A list opened below the fold is scrolled into view» — FLAKY (KNOWN env): re-run alone twice with --key ISTL-7691: first red, second green (8.9s). No layout/scroll code touched this round. Not a regression.
### Verdict
PASS (16/16 runtime rows PASS; 0 FAILED, 0 not tested)

## round 4 · tree 51205056c4d83f6017823c93767e1d58097a489a
After fix round 2 (review): `handleRoute` pinned-bar write via router.navigate(replaceUrl) + first write replaces landing entry.
### Acceptance criteria
- [x] A customer deep link does not light the admin filter — PASS (e2e: A customer deep link does not light the admin filter)
- [x] Picking a State on AutoMatch writes the URL — PASS (e2e)
- [x] A reload restores the applied filters — PASS (e2e)
- [x] My Tickets and QualityHub write too — PASS (e2e)
- [x] My leads still owns its URL — PASS (e2e)
- [x] Browser Back on AutoMatch — PASS (e2e)
- [x] Browser Back on the lead feed — PASS (e2e)
- [x] Admin round trip with Cancel and confirm — PASS (e2e)
- [x] Status under County at 1440 — PASS (e2e)
- [x] Support modal without Rate comment — PASS (e2e)
- [x] QualityHub state deep link filters — PASS (e2e)
- [x] QA path — State and County survive a ZIP round trip — PASS (e2e)
- [x] A states deep link is ignored on both hosts — PASS (e2e)
- [x] Closing the lead editor keeps the filters — PASS (hand, round 4, see Review fixes 2; `/lead-hub?page=1&state=CA,GA,TX&open=<id>` -> close -> `?page=1&state=CA,GA,TX`, chip kept, no extra leads/admin request)
- [x] Paging keeps the filters — PASS (hand, round 4: page 2 -> `?page=2&state=CA,GA,TX`, request page=2 with same states, chips unchanged)
### Review fixes
- [x] 1 pinned-bar edit on /leads (wholesaler) — PASS (hand): GA has only 9 leads, so used CA (18) + GA = 27. `/leads?page=1&state=CA`, scrolled to Y=900 (compact bar pinned), Filters button -> modal, added Georgia, Show 27 results: before URL `?page=1&state=CA` y=900 pinned; after URL `?page=1&state=CA,GA` y=900 pinned (|dY|=0, no unpin, badge 2). Page 2 click: URL `?page=2&state=CA,GA`, State chip 'California, Georgia', request `leads/all?page=2&limit=24&state=CA,GA`; no request with old `state=CA` after the edit. Second state kept.
- [x] 2 pinned-bar edit on /lead-hub (admin) — PASS (hand, ilya-admin, state reloaded cleanly after an identity mix-up): `/lead-hub?page=1&state=CA` (25 leads), Y=900 pinned, Filters modal: +Georgia then +Texas. URLs `?page=1&state=CA,GA` then `?page=1&state=CA,GA,TX`; requests `leads/admin?...state=CA,GA` / `state=CA,GA,TX`, no stale-filter request. Open lead (`&open=<id>`) -> close -> URL back to `?page=1&state=CA,GA,TX`, chip 'California, Georgia, Texas' kept, no extra leads/admin request. Page 2 -> `?page=2&state=CA,GA,TX`, request page=2 with all 3 states, chip kept. CAVEAT (not a failure): on /lead-hub scrollY goes 900 -> 48 and the bar unpins after a pinned edit, because the document height collapses 3295 -> 1128 while the list reloads (sampled every 40ms: [900,3295] -> [48,1128] -> [48,3308]); on /leads (list stays in place) dY was 0. Page-level list loading, not the URL write.
- [x] 4 history per host — PASS (hand, ilya-admin, in-app navigation from /leads or /issues, history.length + location after ONE history.back()): /lead-hub `/lead-hub?page=1` hl 31->32, Back -> `/leads?page=1`; /issues `?page=1`, Back -> `/leads?page=1`; /auto-match `?page=1`, Back -> `/leads?page=1`; /leads (via LeadFeed link from /issues) `?page=1` hl 33, Back -> `/issues?page=1`. One Back each. Direct visit /auto-match: hl 33 before, 34 after first pick (landing entry replaced, pick pushed). Filter history on /auto-match (State is multi-select): pick GA -> `?page=1&state=GA` (hl 34), add AL -> `?page=1&state=AL,GA` (hl 35); Back -> `state=GA`, GA chip, one request `states=GA`, hl 35; Forward -> `state=AL,GA`, both chips, one request `states=AL,GA`.
### Console / network
- Pages: /leads, /lead-hub, /auto-match, /issues. No app exceptions. Noise only: third-party scripts (openai/stapecdn ERR_CONNECTION_CLOSED, Optibase), `localhost:4200/favicon-test.png`. List requests carried the right filters; no stale-filter request after any edit.
### Backend (not FE)
- `GET :3001/api/v2/cart/summary` 502 on every page (known).
### e2e suite
- search-filters (handed over, `--diff`): 27 passed / 3 failed, PASS (diff): no NEW red. KNOWN: 3, not ours. All 14 pending tests of ISTL-7691 green. Promoted ISTL-7767 pinned-bar tests are not in this base: pinned-bar behaviour proven by hand only (Review fixes 1, 2).
- authored: none (author: no). `e2e.sh lint --key ISTL-7691` ok; `e2e.sh check ISTL-7691` OK 14 match.
- red-proof: Picking a State on AutoMatch writes the URL ✓ and Browser Back on AutoMatch ✓ (made handleRoute return before the write; both went RED with --grep, restored byte-identical (sha256 equal), tree id re-computed = 51205056c4d83f6017823c93767e1d58097a489a)
### Verdict: PASS (15/15 runtime rows PASS; 3/3 review-fix checks PASS; caveat: /lead-hub pinned edit unpins because the list collapses during reload, page-level, not the URL write)
