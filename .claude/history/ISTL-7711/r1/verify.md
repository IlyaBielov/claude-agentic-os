## round 1 · 2026-10-15T10:05:44.509Z · tree d559053de9be7eb3b5b02b489d6fbe50914f163f
<!-- opened by ac-ledger.sh: drive 15 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Unreachable code is absent · Every removed path has no live reference — PASS: 67 deleted file stems (git diff HEAD --diff-filter=D) grepped in src (specs excluded) by import path + class/selector; 0 live hits. Only residues: the 3 duplicate-pair twins (found under their live twin path: signup/components/signup-step-line, signup-phone, shared/components/lead-checkout-upsell-lead-item), `LeadStatusInfoComponent` import of the kept lead-status-info-old, unrelated CSS classes/other components named `premium-welcome`/`filters-label`/`property-types`, and the deferred comment `main.component.ts:701`.
- [x] Unreachable code is absent · Live duplicates keep their imports — PASS: signup.component.ts:39 imports signup/components/signup-step-line; signup-flow-test-a/b/c each 1 hit `../../signup-phone/signup-phone.component`; upsells-offer.component.ts 1 hit and auth-signup-sidebar .ts/.html/.scss hits for lead-checkout-upsell-lead-item; twin folders exist, copies absent (ls: No such file).
- [x] Unreachable code is absent · Projection slot survives the directive — PASS: leads-filters.component.html:1138 `<ng-content select="[leads-filters-export]" />`; leads-filters/directives/ absent.
- [x] Unreachable code is absent · Kept event sections still imported — PASS: `grep -c 'sections/section-'` = 9 (127, 130-136, 138); the same 9 folders exist in sections/, no others.
- [x] Unreachable code is absent · Comment-only mentions are gone — PASS: grep of the 5 patterns in src/app (specs excluded) = 0 hits (exit 1); CallRIntegrationComponent single commented hit main.component.ts:701.
- [x] Dead scaffold is decided · Neither block is referenced — PASS (with note): `grep -rln "subscription-cards\|micro-survey-widget" src/app` lists 1 file, `hide-on-scroll.service.spec.ts:446` — the planned negative unit spec (stray `<app-micro-survey-widget>` element, MODIFIED search-filters scenario), no source file. Spec map says 0 files literally; with specs excluded it is 0.
- [x] Dead scaffold is decided · Decision per block recorded in the ticket — PASS (decision recorded in user-context; FE-IMPACT at step 9): research-write.sh user-context --get — micro-survey-widget: delete round 1, owner Ilya, ISTL-7537; subscription-cards: dev-only, Dmytro Ovcharenko, 83e5c985f / 8adefd445 (PRDT-49), not deleted from this branch.
- [x] Bundle does not grow · Chunks byte-stable — PASS: compare.md — initial KB 1861.6 -> 1861.6 (0), gzip 535.3 -> 535.3, lazy KB 15131.5 -> 15131.4 (-0.1), lazy files 464 -> 464, CSS 96.9 -> 96.9. firebase/messaging chunk not named — no dist in the worktree (dist/stl/browser absent; perf/after/bundle.json has no firebase entry).
- [x] Toolchain stays green · Install, build, lint, suite exit 0 — PASS (partial by citation): `fe-check.sh ISTL-7711 lint suite` -> lint cached PASS on tree d559053de, suite 148 files / 1648 tests passed, RESULT PASS. Build: perf.sh after produced a production build on this tree (caller); no dist kept so NG8113 not re-read. npm ci not re-run: node_modules installed in the worktree, patches/ngx-material-timepicker+13.1.1.patch present.
- [x] Neighbouring pages keep rendering · Signup step-line and phone step — PASS (e2e: UI-REGISTRATION-FLOW-01)
- [x] Neighbouring pages keep rendering · Issue-create refund flow with its upsell offer — PASS (mocked orders list, POST /issues and POST /leads/upsale — the account has no refundable purchases; the lead in the mock is a real feed lead): ilya-wholesaler@ on /issue-create, Lead Refund -> reason Other -> mocked purchase -> description -> Create Ticket. Result renders `app-issue-result` > `app-upsells-offer` > 1 `app-lead-checkout-upsell-lead-item` ("Leads picked for you", EXCLUSIVE LEAD card); 0 `app-issue-create-refund-banner-ai`. Console: only 502 on :3001 /api/v2/cart/summary (BE) and the vite Optibase notices; no app error.
- [x] Neighbouring pages keep rendering · Admin provider page — PASS: ilya-admin@ (state-load needed a localStorage.clear first, the stale wholesaler token otherwise stayed), /providers -> Details -> /provider/6acf6573274ae25f407193de renders the provider form (Webhook URL, Name, Lead Category ...), 0 `app-provider-payout-breakdown`; console: only the cart/summary 502 + Optibase notices.
- [x] Neighbouring pages keep rendering · subscription2 and premium2 — PASS (routes differ from the row's names): subscription2 module = /autobuy-coupon-club as ilya-wholesaler@ renders the page (Active Auto Coupon Club 05.01.2026 - 06.30.2026); /subscription2 itself is a 404 by design. premium2 module = /premium/:id (ilya-admin@): landing "TIRED OF GAMBLING ON LEADS..." renders; /premium redirects away (PremiumGuard -> /leads or /coupon-club). Console: cart/summary 502 and a 500 on /api/premiums/id/<id> because I fed a made-up id (a user id), not an FE error.
- 🟤 Neighbouring pages keep rendering · event-balance-packages is unreachable — SKIPPED (unrouted page): `grep -n event-balance-packages main.routes.ts` -> only line 744, inside the `/* ... */` block at 741-747.
- [x] Neighbouring pages keep rendering · Leads feed with its filters — PASS (e2e: UI-LEADFEED-FLOW-01)

### Console / network
- cart/summary: `GET :3001/api/v2/cart/summary` returned 502 on every page (admin and wholesaler) — local v2 backend, not this ticket. Vite `[Optibase]` notices and `localhost:4200/favicon-test.png` refused are dev-env noise. No app console error from any touched page.
- DB: not read. Mocks used on the refund-flow row only (orders list, POST /issues, POST /leads/upsale) — no write reached the backend.
- Spec-map drift for the planner: the `subscription2`/`premium2` rows name folders, the routes are /autobuy-coupon-club and /premium/:id.
### e2e suite
- own: no own tests (rc=0)
- affected: 5 passed / 0 failed (1.2 min, rc=0): UI-HOMEPAGE-READ-01, UI-LEADFEED-FLOW-01, UI-LEADFEED-FLOW-02, UI-REGISTRATION-FLOW-01, UI-REGISTRATION-FLOW-02; checkout-payment-error.spec.ts had no test selected
- authored: none (both verify·e2e rows name existing tests)
- red-proof: n/a (no test authored; inherited tests only)
### Verdict: PASS (15/15 — 14 PASS, 1 🟤 SKIPPED unrouted page)

### gate re-check (round 1, verify gate 2026-10-15 — user picks «Зняти зараз» · «Прогнати зараз»)
- Bundle does not grow · Chunks byte-stable — ADDENDUM: `npm run build:prod` in the worktree; the chunk carrying `firebase/messaging` (`getMessaging`) is `dist/stl/browser/chunk-CH1rnZrd2.js` — raw 719 002 B · gzip 187 277 B (step-12 baseline; hashed name, re-identify by content grep).
- Toolchain stays green · Install, build, lint, suite exit 0 — ADDENDUM: `npm ci --force` installed the lock (node_modules/.package-lock.json rewritten 13:23) and `postinstall: patch-package` applied `ngx-material-timepicker+13.1.1.patch` (patched line present in `fesm2015/ngx-material-timepicker.js`), BUT the `prepare: husky` script exited 1 — `EACCES copyfile node_modules/husky/husky → .husky/_/h` (the same env quirk worktree-setup reported at Workspace: `.husky/_` stays empty, pre-commit does not run in this worktree). `npm ci` rc=1 (prepare only), `npm run build:prod` rc=0 (warnings only: NG8113 on untouched `lead-call-details-old`, CommonJS amplitude deps, fontawesome stylesheet — all pre-existing). Verdict unchanged: PASS with the husky env caveat recorded.

## round 2 · 2026-10-15T10:47:20.554Z · tree c11290643c01db24f01d95fa7ed4bee796fea103
<!-- opened by ac-ledger.sh: drive 6 · carry 8 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Unreachable code is absent · Every removed path has no live reference — PASS: 66 deleted stems (git status D, src, specs excluded) re-grepped on tree c11290643; only residues are same-named live twins (signup-phone, signup-step-line, lead-checkout-upsell-lead-item + its upsell-lead-* children) and unrelated names (range, property-types); facebook/lead-status-info 0 import hits. DialogService live in 93 src files, SessionStorageService in 10; signup.component.ts has 0 refs to either (the fix only dropped its unused injections).
- [x] Unreachable code is absent · Live duplicates keep their imports — PASS: signup-step-line 1 hit in signup.component.ts; signup-phone import 3 hits in signup-flow-tests; lead-checkout-upsell-lead-item 6 hits in upsells-offer/auth-signup-sidebar; all 3 twin folders exist.
- [x] Unreachable code is absent · Comment-only mentions are gone — PASS: spec-map grep of the 5 patterns in src/app (specs excluded) = 0 hits (rc=1).
- [x] Bundle does not grow · Chunks byte-stable — PASS: perf compare.md — initial 1861.6 -> 1861.6 KB (0), initial gzip 535.3 -> 535.3, lazy 15131.5 -> 15131.3 KB (-0.2), lazy files 464 -> 464, CSS 96.9 -> 96.9; firebase/messaging chunk chunk-CH1rnZrd2.js 719002 B raw / 187277 B gzip (round-1 build; fix did not touch main.component.ts).
- [x] Toolchain stays green · Install, build, lint, suite exit 0 — PASS (with caveat): fe-check lint + suite cached PASS on tree c11290643 (suite 1647/1647); build:prod green in perf.sh after on this tree; npm ci --force done at round-1 gate (patch applied; only husky prepare EACCES, accepted as env).
- [x] Neighbouring pages keep rendering · Signup step-line and phone step — PASS (e2e: UI-REGISTRATION-FLOW-01)
- [x] Unreachable code is absent · Projection slot survives the directive — PASS (carried from round 1 — no touched file)
- [x] Unreachable code is absent · Kept event sections still imported — PASS (carried from round 1 — no touched file)
- [x] Dead scaffold is decided · Neither block is referenced — PASS (carried from round 1 — no touched file)
- [x] Dead scaffold is decided · Decision per block recorded in the ticket — PASS (carried from round 1 — no touched file)
- [x] Neighbouring pages keep rendering · Issue-create refund flow with its upsell offer — PASS (carried from round 1 — no touched file)
- [x] Neighbouring pages keep rendering · Admin provider page — PASS (carried from round 1 — no touched file)
- [x] Neighbouring pages keep rendering · subscription2 and premium2 — PASS (carried from round 1 — no touched file)
- [x] Neighbouring pages keep rendering · Leads feed with its filters — PASS (carried from round 1 — no touched file)
- 🟤 Neighbouring pages keep rendering · event-balance-packages is unreachable — SKIPPED (carried from round 1): `grep -n event-balance-packages main.routes.ts` -> only line 744, inside the `/* ... */` block at 741-747.

### Console / network
- Round 2: no browser driven by hand; nothing contradicts a carried row.
### e2e suite
- own: no own tests
- affected: `registration.spec.ts --grep UI-REGISTRATION-FLOW-01` run 1 RED (locator.click timeout, vite-error-overlay intercepted pointer events), run 2 (serve restarted with clean .angular/cache, --no-cache) 1 passed (16.9 s), rc=0. Diagnosis of run 1: env, stale ng serve on :4207 after the round-1 npm ci --force (NG2012/NG8001/TS2554 in untouched files; tsc and build:prod green) — not REGRESSION, not STALE.
- authored: none (author: no) · red-proof: n/a
### Verdict: PASS (6 driven, 8 carried, 1 🟤)

## round 3 · 2026-10-16T08:36:50.398Z · tree c11290643c01db24f01d95fa7ed4bee796fea103
<!-- opened by ac-ledger.sh: drive 0 · carry 14 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- [x] Unreachable code is absent · Every removed path has no live reference — PASS (carried from round 2 — no touched file)
- [x] Unreachable code is absent · Live duplicates keep their imports — PASS (carried from round 2 — no touched file)
- [x] Unreachable code is absent · Projection slot survives the directive — PASS (carried from round 2 — no touched file)
- [x] Unreachable code is absent · Kept event sections still imported — PASS (carried from round 2 — no touched file)
- [x] Unreachable code is absent · Comment-only mentions are gone — PASS (carried from round 2 — no touched file)
- [x] Dead scaffold is decided · Neither block is referenced — PASS (carried from round 2 — no touched file)
- [x] Dead scaffold is decided · Decision per block recorded in the ticket — PASS (carried from round 2 — no touched file)
- [x] Bundle does not grow · Chunks byte-stable — PASS (carried from round 2 — no touched file)
- [x] Toolchain stays green · Install, build, lint, suite exit 0 — PASS (carried from round 2 — no touched file)
- [x] Neighbouring pages keep rendering · Signup step-line and phone step — PASS (carried from round 2 — no touched file)
- [x] Neighbouring pages keep rendering · Issue-create refund flow with its upsell offer — PASS (carried from round 2 — no touched file)
- [x] Neighbouring pages keep rendering · Admin provider page — PASS (carried from round 2 — no touched file)
- [x] Neighbouring pages keep rendering · subscription2 and premium2 — PASS (carried from round 2 — no touched file)
- [x] Neighbouring pages keep rendering · Leads feed with its filters — PASS (carried from round 2 — no touched file)
- 🟤 Neighbouring pages keep rendering · event-balance-packages is unreachable — SKIPPED (carried from round 2): `grep -n event-balance-packages main.routes.ts` -> only line 744, inside the `/* ... */` block at 741-747.
Round 3: re-opened only because a later review round closed round 2's verify; the tree is unchanged (c11290643), so ac-ledger drove nothing and no verify agent was spawned.
### e2e suite
- own: no own tests
- planned: UI-REGISTRATION-FLOW-01 · UI-REGISTRATION-FLOW-02 · UI-LEADFEED-FLOW-01 · UI-LEADFEED-FLOW-02 — 4 passed (1.1 m), rc=0
- authored: none (author: no) · red-proof: n/a (no verify·e2e row authored by this ticket)
### Verdict: PASS (0 driven, 14 carried, 1 🟤)
