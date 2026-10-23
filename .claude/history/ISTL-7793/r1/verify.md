## round 1 · tree df042cf29cb64c677aafaeb49371821153886d9d
### Acceptance criteria
- ⏳ [e2e] Deep link lands on Target Area (AC4)
- ⏳ [e2e] Browser — last county unchecked on an active program (AC1)
- ⏳ [e2e] Browser — draft keeps today's autosave (AC2)
- ⏳ [e2e] Browser — saved filter with states applies to a draft (AC3)
- ⏳ [e2e] Browser — saved filter without geo is refused on an active program (AC1, AC3)
- ⏳ [e2e] ADJACENT smoke: #6 card Active, no issue title (AC6)
- ⏳ [manual] Add target area matches the Fix Payment slot (AC4)
- ⏳ [manual] Fix Payment deep link still lands on Payment Method (AC4)
- ⏳ [manual] Step error is announced (AC1)
- ⏳ [manual] Block appears only with filters, in states mode (AC3)
- ⏳ [manual] ADJACENT counties-only #4 (AC5)
### e2e suite
- no suite yet for automatch-pause-resume / automatch-setup-wizard

#### Verdicts (appended as reached; supersede the ⏳ lines above)
Mock method: context.route on `/api/subscriptions/(all|user-list)?` patching the real response (list uses `/all`). No DB writes.
- [x] Deep link lands on Target Area (AC4) — PASS (manual drive, mocked #1 active/no geo): card showed Action Required + "No target area selected" + body + "Add target area"; reached via keyboard (Shift+Tab from Edit → :focus-visible on automatch-add-target-area, Enter) → URL `/auto-match/6a02fbef4dfc433bc003f549?step=target-area&edit=true`, 0 dialogs, "Set your target area" step visible. ▲ focus ring: computed `outline: none`, boxShadow none on the focused button — ring not detectable via computed style (same component style as sibling buttons; judge visually).
- [x] ADJACENT counties-only #4 (AC5) — PASS: mocked active+states [] keeps counties → Action Required, "No target area selected", geo caption "15 Counties".
- [x] Add target area matches the Fix Payment slot (AC4) — PASS: both 32px high, padding 6px 14px, bg rgb(204,0,0), color white, 14px/400, radius 8px, same y (24) in actions row, both right-aligned (right edges 1196.4 vs 1195.9).
- ADJACENT smoke: unmocked #6 shows "Active", Pause/Edit, no issue box (observed in the card dump) — manual PASS; e2e authoring pending.
- [x] Fix Payment deep link still lands on Payment Method (AC4) — PASS (mocked #5 stripe_card_error:true): 'Fix Payment' visible, click → URL .../6a3bb19baeabbe5cc2ec8fcb?step=payment&edit=true, 'Select payment method' heading the only visible step heading.
- [x] (manual) Last county unchecked on active #6 (AC1) — PASS: opened Alabama, clicked "Autauga" label → no PATCH/PUT in `requests`; `[data-testid=automatch-step-error]` text exactly "Select at least one state or ZIP code — this program is active and can't receive leads without a target area."; read-back (BE `GET /api/subscriptions/user-list`, indirect — the mongodb MCP tools are NOT available to this agent) → #6 still active, states ['AL'], 1 county; re-check → `PATCH /api/subscriptions/6a70673c41cb740c7644ffbb` 200 (NB the app autosaves with PATCH, not PUT) and error element gone. Note: the checkbox UI shows the county unchecked while the stored geo stays — as per spec (store keeps previous geo).
- [x] (manual) Step error is announced (AC1) — PASS: error element `role="alert"`, text present in the a11y snapshot (`find` matched it).
- [x] Block appears only with filters, in states mode — PASS: #6 (states) → 1 `automatch-saved-filter` 'ilya-7573-tmp' in `automatch-saved-filters`, 0 'Show more'; #2 (ZIP, /auto-match/6a02fc1d4dfc433bc003f654) → block absent (step 'Target area (ZIP codes)').
- [x] (manual) draft keeps today's autosave (AC2) — PASS: #3 (AZ,15) Arizona → 'Unselect all' → PATCH 200 with states [] (BE read-back st [], counties 0), no step-error; 'Select all' → PATCH 200, read-back AZ + 15 counties (restored).
- [x] (manual) Saved filter with states applies to a draft (AC3) — PASS: created draft via list "Create New AutoMatch" (#7, 6ac78c8b75dbfa3c4ac382c4); Target Area step → click "ilya-7573-tmp" → `PATCH /api/subscriptions/<id>` body `{"states":["GA"],"counties":[]}` 200, Georgia selected, no step error, read-back states ['GA'], 0 counties.
- [x] (manual) Saved filter without geo refused on active #6 (AC1, AC3) — PASS: POST /api/user_filters 'ilya-7793-nogeo' (query {status:'new'}) 201 → block lists both filters → click → no PATCH/PUT, step error with exact text, Alabama 1 selected still.
- ⚠ LEFTOVER: `DELETE /api/subscriptions/<draft>` returns 403 for the wholesaler (and the card has no delete UI for the account) → draft "AutoMatch #7" (6ac78c8b75dbfa3c4ac382c4, GA, inactive) cannot be removed by this account; needs an admin/DB cleanup.
- [x] ADJACENT smoke (AC6) — PASS (e2e: Deep link lands on Target Area, control assertion: unmocked #6 'Active', 0 `automatch-issue-title`)
- [x] Deep link lands on Target Area — PASS (e2e: Deep link lands on Target Area; also manual, keyboard Enter)
- [x] Browser — last county unchecked on an active program — PASS (e2e + manual; read-back via BE API, not mongodb MCP — unavailable to me)
- [x] Browser — draft keeps today's autosave — PASS (e2e + manual)
- [x] Browser — saved filter with states applies to a draft — PASS (e2e + manual)
- [x] Browser — saved filter without geo is refused on an active program — PASS (e2e + manual)

### Console / network
- Clean for the app: only `ERR_CONNECTION_REFUSED :4200/favicon-test.png` and `502 :3001/api/v2/cart/summary` (monorepo down — BE-side, not counted). No 4xx/5xx from the ticket's flows. The app autosaves with PATCH (not PUT).
### e2e suite
- no prior suite for either capability (dirs created). Pending files: 5 tests, all green on a clean tree (4 wizard + 1 pause-resume).
- authored: `automatch-setup-wizard/ISTL-7793.pending.spec.ts` +4 (last county unchecked / draft keeps autosave / saved filter with states / saved filter without geo) + `automatch-setup-wizard.helpers.ts`; `automatch-pause-resume/ISTL-7793.pending.spec.ts` +1 (Deep link lands on Target Area, mocks #1 via context route, includes ADJACENT control).
- `e2e.sh check`: MISMATCH "automatch-setup-wizard file sits in … delta targets 'automatch-pause-resume'" (checker takes only the first capability of a two-capability delta — tool limitation, files are in the right capability per scenarios.md); TODO for ADJACENT smoke row (it is a control inside the Deep link test, no scenario name of its own).
- red-proof: Deep link lands on Target Area ✓ (list onAddTargetArea → step 'payment')
- red-proof: last county unchecked ✓ + saved filter without geo refused ✓ (store `sub.active &&` → `false &&`)
- red-proof: draft keeps today's autosave ✓ (guard → `true &&`, drafts refused)
- red-proof: saved filter with states applies to a draft ✓ (onFilterClick passes `states: []`). Mutating `parseSavedFilterGeo` itself did NOT turn it red (served bundle likely stale for the utils module) — covered by the unit spec, not proven here.
- ⚠ red-proof side effect: breaking the guard let the test write empty geo to #6; restored via the app (AL + Autauga, 1 county, active — read-back confirmed). #3 confirmed AZ/15.
### Leftovers / fixture notes
- LEFTOVER: draft "AutoMatch #7" (6ac78c8b75dbfa3c4ac382c4, inactive, GA) created through the list; `DELETE /api/subscriptions/<id>` is 403 for the wholesaler and the card has no delete → needs admin/DB cleanup. The authored test REUSES it (any inactive program with GA-only/empty geo) instead of creating more (10-program limit).
- Saved filter 'ilya-7793-nogeo' created and deleted (200); none left.
- Mongo MCP not available in this agent's tool set → DB read-backs done through the app's own BE API (user-list), not stl-dev directly.
- ▲ Add target area focus ring: computed outline none / no box-shadow on :focus-visible — judge visually.
### Verdict: PASS (11/11 criteria tested)

#### Gate notes (main loop, 2026-10-08T15:43:28+03:00)
- focus ring on `automatch-add-target-area`: computed outline none — same shared `&__action` class as the existing Fix Payment; accepted as pre-existing card behavior, not this ticket's regression.
- leftover draft "AutoMatch #7" (`6ac78c8b75dbfa3c4ac382c4`, inactive, GA) kept on purpose as the AC3 e2e fixture (owner DELETE → 403).
- scenarios.md wording PUT → PATCH (the app autosaves with PATCH); two-capability MISMATCH from `e2e.sh check` left for /dev-spec-sync.

## round 2 · tree 868c542545249ed112e4195ca59cac9686fc0a86
### Acceptance criteria
- ⏳ NEW Refused change puts the picker back to the stored selection (browser)
- ⏳ Updated test: last county unchecked on an active program (contract-changed vs regression)
- ⏳ [manual] Step error is announced (AC1)
- ⏳ [manual] Block appears only with filters, in states mode (AC3)
- ⏳ [manual] focus-visible ring on saved-filter chip / Show more
- ⏳ Deep link lands on Target Area — e2e suite carried (pause-resume PASS 1/1)
- ⏳ other round-1 rows carried
### e2e suite (handed over by main loop)
- automatch-pause-resume 1/1 PASS; automatch-setup-wizard 3 PASS / 1 FAIL (last county unchecked — waitForRequest PATCH timeout line 38)

#### Round 2 verdicts (appended as reached; supersede the ⏳ above)
- [ ] NEW Refused change puts the picker back to the stored selection — FAILED (defect in fix round 2): #6 → target-area → open Alabama → click "Autauga" label: no PATCH, exact step error shown, but the Autauga `<input>` is `checked=false` (screenshot: empty box), while the model is restored ("1 selected" badge on Alabama, "Autauga ×" in the summary). Cause: `resyncFromStored()` sets the signals back to the same value, so `[checked]` on `app-auto-match-subscription-checkbox` is unchanged (true→true) and Angular never rewrites the native input that the click already toggled. Picker visually shows the county UNCHECKED while stored selection has it. After switching state and back (re-render) it shows checked=true. Second half PASS: Arizona → Cochise → `PATCH {"states":["AL","AZ"],"counties":[Autauga,Cochise]}` (AL + Autauga kept, AZ added); restored via the app (uncheck Cochise → `PATCH {"states":["AL"],"counties":[Autauga]}`; BE read-back user-list #6: active=true, states ['AL'], 1 county).
- Diagnosis of the red e2e test: PARTLY right. Model-wise the 2nd click on Autauga is an uncheck of the stored county → refused again → no PATCH (old test encoded the old out-of-sync behavior = contract-changed). BUT the box is still visually unchecked after the refusal, so the user-visible contract ("shows CHECKED again") is NOT met → fix round 2 is incomplete (REGRESSION against the new scenario, not just a stale test).
- [x] Focus ring (chip) — PASS: Tab onto `automatch-saved-filter` → `:focus-visible` true, computed outline `solid 2px rgb(10,13,20)` = --text-main-900 (#0a0d14). "Show more": 🟤 not rendered (account has 1 saved filter, limit 8) — same SCSS rule, not driven.
- [x] Block appears only with filters, in states mode — PASS: #6 (states) → 1 chip `ilya-7573-tmp`, 0 Show more (ZIP-mode absence carried from round 1, no touched file in that path).
- [x] Step error is announced — PASS: template `app-auto-match-subscription-step-error role="alert" data-testid="automatch-step-error"` (unchanged), rendered with exact text after refusal in this round.
- [x] Deep link lands on Target Area (AC4) — PASS (e2e: Deep link lands on Target Area, suite run by main loop 1/1)
- [x] Add target area matches Fix Payment slot / Fix Payment deep link / ADJACENT counties-only #4 / draft keeps autosave / saved filter with states / saved filter without geo / ADJACENT smoke — PASS (carried from round 1 — no touched file; those e2e rows PASS in this round's suite run 3/4)
- Fix needed (for implement): after `resyncFromStored()` the native `<input>` stays unchecked (bound `checked` didn't change). Force the DOM back, e.g. in `auto-match-subscription-checkbox` set `event.target.checked = checked()` in the `(change)` handler, or make resync bump a key / re-render the county list.

### e2e suite (round 2)
- pause-resume 1/1 PASS; setup-wizard (main loop) 3 PASS / 1 FAIL. After my update: both `last county unchecked on an active program` (updated) and NEW `Refused change puts the picker back to the stored selection` are RED, on `toBeChecked()` of Autauga after the refusal — a REAL defect (above), not a stale test. Left red on purpose; they go green when the fix lands. Whole-suite re-run skipped (result is known: 2 red / 3 green).
- authored change in `automatch-setup-wizard/ISTL-7793.pending.spec.ts`: test 1 before → after:
```diff
-    // Re-checking restores a usable target area: the save goes out and the error goes away.
-    const save = page.waitForRequest(PATCH ...);
-    await countyLabel(page, 'Autauga').click();
-    await save;
-    await expect(page.getByTestId('automatch-step-error')).toHaveCount(0);
+    // The refusal puts the picker back on the stored selection: Autauga is checked again.
+    await expect(countyLabel(page, 'Autauga').getByRole('checkbox')).toBeChecked();
+    expect(writes).toHaveLength(0);
```
  + new test "Refused change puts the picker back to the stored selection" (uncheck → error + checked + no PATCH → AZ county → PATCH keeps AL, 2 counties → finally PATCH back AL+Autauga, read-back asserted).
- red-proof: not run — a red-proof needs a green test; both are already red against the unbroken code.
- Leftovers: #6 restored (active, AL, 1 county); draft #7 (6ac78c8b75dbfa3c4ac382c4) from round 1 still there.
### Verdict: FAIL (1 criterion failed: refused change → picker shows Autauga checked; 10/11 + new row tested)

## round 3 · tree 0ba1643f98231f32d8cef134a534b4388205749e
### Acceptance criteria
- ⏳ Refused change puts the picker back to the stored selection (e2e + hand check checked)
- ⏳ ADJACENT smoke sources block on draft #3
- ⏳ ADJACENT smoke params block on draft #3
- ⏳ red-proof x2
- carried rows: see below
### Acceptance criteria (round 3 results)
- [x] Refused change puts the picker back to the stored selection — PASS (e2e: Refused change puts the picker back to the stored selection) + hand check: #6 → Alabama → click Autauga → exact step error shown, no subscription PATCH, Autauga input `checked=true` (round-2 FAIL fixed). Screenshot .claude/e2e/.artifacts/cli/r3-autauga.png
- [x] ADJACENT smoke sources (shared checkbox) — PASS: draft #3 SMS toggled on → DOM [true,true,true] + `PATCH /api/subscriptions/6a350a0e…` 200; off → [true,true,false] + PATCH 200. (First attempts clicking the hidden input ref did nothing; label click works.) Reload shows start state (Digital ✓, Triple ✓, SMS ✗).
- [x] ADJACENT smoke params — PASS: Listing status → "Not listed" unchecked (DOM false, PATCH 200) → checked (DOM true, PATCH 200); back to start. BE user-list read-back of #3: active=false, sources/params consistent with start (no baseline diff of raw doc taken; indirect, BE API).
- [x] Last county unchecked on active program / draft autosave / saved filter (states, no-geo) / deep link / ADJACENT smoke #6 — PASS (e2e suite run by main loop: wizard 5/5, pause-resume 1/1)
- [x] Add target area slot / Fix Payment deep link / counties-only #4 / step error announced / block only with filters / focus ring — PASS (carried from round 2/1 — no touched file)
### Console / network
- clean apart from the known localhost:4200 favicon-test.png ERR_CONNECTION_REFUSED (user's absent serve); no 4xx/5xx on app calls.
### e2e suite
- automatch-setup-wizard 5/5, automatch-pause-resume 1/1 (main loop). authored: nothing new.
- red-proof: Refused change puts the picker back to the stored selection ✓ (commented out `input.checked = this.checked()` → RED)
- red-proof: Browser — last county unchecked on an active program ✓ (same break → RED)
- restored byte-identical (sha256 660965b8… same before/after), rerun of both: 2 passed.
### Verdict: PASS (all rows: 3 driven + 3 e2e/suite + 6 carried; 2 red-proofs)

## round 4 · tree cdaff073dc0a3dc18817764335f291cadc706422
### Acceptance criteria
- ⏳ Diagnose 2 reds (active program last-county / refused change)
- ⏳ AC1 step error text, no PATCH, role=alert
- ⏳ Target Area visual after block removal
- ⏳ Target Area step has no saved-filters block (e2e PASS handed over)
- ⏳ carried rows
### Round 4 verdicts (supersede the ⏳ above)
- [x] Diagnosis of the 2 reds — DATA/ENV, not a regression: `AutoMatch #6` (6a70673c…, active) now stores AL + 3 counties (Autauga, Baldwin, Barbour; mongo read); rounds 1-3 had exactly 1 county. With 3 counties, unchecking Autauga is a legal save (PATCH, no refusal) → no `automatch-step-error`; the failure screenshot shows "3 → 2 selected". The tests assume the fixture holds exactly one county. Tests not edited. Fixture drift came from outside this run (someone/earlier run left 3).
- [x] Last county unchecked on active program / Refused change restores picker (AC1) — PASS by hand on the new code: via the app UI unchecked Baldwin, Barbour (2 PATCH 200), then Autauga (last) → no PATCH, `data-testid=automatch-step-error role="alert"` text "Select at least one state or ZIP code — this program is active and can't receive leads without a target area.", Autauga input `checked=true`. Restored through the app (re-checked Baldwin, Barbour → PATCH 200): DB shape back to AL + Autauga/Baldwin/Barbour (UI shows 3 selected). Screenshot work/ISTL-7793/r4-refused.png. The two e2e tests stay RED vs this data (fixture), not code.
- [x] Step error is announced — PASS: role="alert" confirmed in the DOM.
- [x] Target Area step has no saved-filters block — PASS (e2e: Wizard renders the Target Area step without saved filters) + by hand: no "Saved LeadFeed" text, 0 `[data-testid*=saved]`, no leftover empty container.
- [x] Visual: heading "Set your target area" → subtitle "Select a state, then choose which counties to target." gap 0 (same box, margins 0), subtitle → "States" label 24px, then States/Counties picker; looks like a normal step (screenshot work/ISTL-7793/r4-a.png, r4-step2.png). Lead Parameters comparison: deep-link `step=lead-parameters` still rendered Target Area for an active program, not driven; judgment, not comparison.
- [x] AC4 card / Add target area slot / status utils / program-card rows / Fix Payment deep link (🟤 fixture) / ADJACENT #4 — PASS (carried from round 3 — no touched file)
### Console / network
- known localhost:4200 favicon ERR_CONNECTION_REFUSED only; no 4xx/5xx on app calls.
### e2e suite
- `--own`: 3 passed / 2 failed (handed over) · red: last county unchecked on active program, Refused change puts the picker back — DATA (fixture has 3 counties)
- authored: none (author: no)
- red-proof: Wizard renders the Target Area step without saved filters ✓ (inserted `<p data-testid="automatch-saved-filters">Saved LeadFeed filters</p>` at top of target-area html → RED; restored, sha256 fe872c04… identical before/after)
### Verdict: PASS (all product criteria; 2 e2e reds are fixture drift on #6, need the 1-county fixture restored or tests made data-independent)
### e2e suite — round 4 addendum (user decision at verify gate)
- Rewrote the 2 guard tests in `automatch-setup-wizard/ISTL-7793.pending.spec.ts` (names verbatim, other tests untouched) so they no longer depend on #6's county count: read the stored counties at runtime, uncheck all but the last (each PATCH asserted 200), then uncheck the last → no new PATCH, exact step error, checkbox checked again (test 2: AZ pick saves AL+AZ together); `finally` restores the starting states/counties through the app API and asserts the read-back. 1 edit→run cycle used.
- `--grep 'Active program never autosaves'`: 3 passed / 0 failed. Full `--own --no-cache`: 5 passed / 0 failed.
- #6 read-back (mongo, read-only): AL, counties {0e3ee, 0e302, 0e651} = the same 3 as at round start (set equal), active=true.
- `e2e.sh check`: note MISMATCH (file sits in setup-wizard, delta targets pause-resume) and TODO for the ADJACENT smoke row; both pre-existing, untouched here.
### Verdict: PASS (reds resolved; 5/5 own tests green)
