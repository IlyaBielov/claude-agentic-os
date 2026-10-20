## round 1 · 2026-10-14T09:04:08.939Z · tree 273866b693e812d3ab3427e8de706bf3f9fc8522
<!-- opened by ac-ledger.sh: drive 18 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] No per-file sprite references · Zero file attributes on app-icon — PASS: grep printed `0`
- [x] No per-file sprite references · Zero dynamic file plumbing — PASS: only `files-list.component.html:3` `<app-files-list-item [file]`
- [x] No per-file sprite references · Zero references to a deleted sprite — PASS: only match `icon.component.ts:2` sprite import; `ls src/assets/icons` = `icons.svg` alone
- [x] One sprite file within the size budget · Sprite size is inside the budget — PASS: one file, 179,359 bytes (122,880..184,320)
- [x] One sprite file within the size budget · No duplicate ids and no symbol without a viewBox — PASS: check-icons 305 symbols/305 unique, 0 duplicates; grep of symbols lacking viewBox = 0
- [x] One sprite request per session · One sprite fetch across the session — PASS (e2e: UI-LEADFEED-PERF-01): fresh admin-wholesaler session /leads → /auto-match → /users, sprite matched by `/media/icons[-.\w]*\.svg`: exactly one HTTP 200 (304 revalidations allowed), 0 `/assets/icons/` requests. By hand: dev walk showed only 304s, 0 legacy requests; prod build guest walk = one 200.
- [x] One sprite request per session · Every icon on the route resolves to a symbol — PASS: admin session via run-code: /leads 62 uses, /auto-match 119, /users 89 → 0 unresolved fragments vs sprite symbol set, 0 icons with zero-width box | e2e: UI-LEADFEED-PERF-02 green
- [x] One sprite request per session · Game Mode page shows no empty icon — PASS: ilya-wholesaler /game-mode → redirected /game-mode-subscription: 40 icons, 0 unresolved, 0 zero-width; no `/assets/icons/` request. (Sprite requests there are dev-serve 304 revalidations, see Console / network.)
- [x] One sprite request per session · Production build emits exactly one hashed sprite — PASS: `npm run build:prod` exit 0; `dist/stl/browser/media/icons-3A3YDETM.svg` only; `main-WL4DNFND.js` contains `media/icons-`; no built file references `assets/icons/` except the unhashed copy `dist/.../assets/icons/icons.svg`
- [x] Icon inventory check script · Clean tree passes — PASS: exit 0, `305 symbols, 305 unique ids, 187 names referenced`, 0/0/0/0, `check-icons: OK`
- [ ] Icon inventory check script · An unknown name fails the check — FAILED: temp `<app-icon name="no-such-icon" />` appended to files-list.component.html → exit 1 and names `no-such-icon  ←  src/app/shared/components/files-list/files-list.component.html`, but WITHOUT the line number the scenario requires (file:line). Failing-exit part works. Reverted (git status identical to before).
  repro: append `<app-icon name="no-such-icon" />` to any template in the worktree, `node scripts/check-icons.mjs`; revert
  expect: output line for no-such-icon ends in `<file>:<line>`
- [ ] Icon inventory check script · An unused symbol fails the check — FAILED: the literal Given `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` appended to icons.svg → `node scripts/check-icons.mjs` exits 0 (self-closing symbol not parsed; `305 symbols … check-icons: OK`). A non-self-closing orphan `<symbol …><path d="M0 0"/></symbol>` does exit 1 and names `orphan-symbol`. Reverted.
  repro: python/sed-insert `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` before the last `</svg>` of src/assets/icons/icons.svg, `node scripts/check-icons.mjs; echo $?`; revert
  expect: exit 1 and `orphan-symbol` listed under (b) symbols nobody uses
- [x] One sprite request per session · Every icon on the route resolves to a symbol (AC13 route walk) — PASS: same walk as above (/leads, /auto-match, /users): 0 unresolved, 0 empty | e2e: UI-LEADFEED-PAGE-01 green over /leads /auto-match /coupon-club /my-leads /users (0 unresolved, 0 empty, 0 uncaught page errors; console errors not asserted — the app logs unrelated noise). Admin-only pages beyond /users and profile/lessons/properties were not walked.
- [x] Canonical drawings for duplicated ids · Pages whose id was re-pointed look as before — PASS (symbol-level, not live screenshots): no origin/main serve, so every old symbol of the 13 old sprites was rendered next to its mapped new id (`<id>-<stem>` or bare) in a scratch page at 48px and pixel-diffed: 247/253 within tolerance (incl. re-pointed header `wallet/menu/close/chevron-down`, `cart-menu-icons`, `heart-menu-icons`, `settings-menu-icons`, `close-filters-more`, `svg-info`, `svg-info-lead-item-icons`, quiz icons, automatch `pencil/pause/wallet/credit-card`). 6 outliers all explained: `svg-premium` = harness lost the gradient defs (new crown renders correctly); lucide `heart/question/briefcase/timer` differ but NO consumer on origin/main references them with file=lucide-icons (static scan of all `<app-icon>`; the used `heart/question/timer` came from header-icons / quiz / the old default icons.svg); `eye` minor. Live pages: /leads, /auto-match, /users, /game-mode-subscription, /issue-create have 0 unresolved symbols and no empty icon.
- [x] Canonical drawings for duplicated ids · Consumers of an identical-copy id render the Lucide drawing — PASS: check-icons reports 305 unique ids / 0 duplicates; one `<symbol id="check|x|chevron-right">` each; pixel compare of lucide `check`, `x`, `chevron-right` against the new symbols matched
- [x] Converted raw sprite references · Minicart cart icon is the sprite's cart — PASS: admin, /leads at 800px and 1100px (the minicart renders only at tablet/desktop widths, not 390): `<app-icon name="cart">` svg 24px, computed color rgb(255,255,255) (currentColor), bbox 22px non-empty, no `path[d^="M7.31768"]`. Badge not observable (empty cart).
- [x] (build + suite green) — PASS: `fe-check.sh ISTL-7708 lint tsc suite` → lint, tsc, suite cached PASS on tree 273866b69; `npm run build:prod` exit 0
- [x] Create support ticket tile content · Visual parity with the Refund a lead tile — PASS: wholesaler /issue-create 1440x900: both tiles 248x56, icon slot 16x16, title `14px/18px Poppins`, subtitle same class `sidebar-menu-nav-item__subtitle`, `300 12px Poppins` rgb(134,140,152); Create-ticket icon bbox 13.06px non-empty
### Console / network
- Dev serve sprite requests: unhashed `/media/icons.svg`, every navigation/SPA route change shows 304 revalidations (Vite no-cache) so "exactly one request" cannot be asserted on the dev serve; e2e UI-LEADFEED-PERF-01 must tolerate this or it will be red. Prod build (static, immutable cache) = exactly one 200 on a guest walk.
- Backend noise only: `/api/payment/cards` and `/v2/cart/summary` ERR_ABORTED on navigation, `localhost:4200/favicon-test.png` refused (app's own probe) — not this ticket.
- Not driven by hand: checkout coupon summary `trash` (needs cart+coupon) — symbol `trash` exists in sprite with stroke currentColor, so it renders a Lucide trash.
- check-icons.mjs: unknown-name output lacks line numbers; self-closing `<symbol/>` not parsed.
### e2e suite
- own: no own tests existed at run time (rc=0); authored this leg, see below — all 3 green (1.3 min)
- affected: 10 passed / 1 failed · UI-COUPON_CLUB-FLOW-01: not a regression (see known-red)
- known-red: UI-COUPON_CLUB-FLOW-01 — env|seed — the freshly registered user is offered the trial plan: the page's plan cards read «Free trial / Start free trial», «Quarterly», «Annual»; the test waits for «Start monthly plan», which `hero-plan-card.component.ts` renders only for a `month` plan (label logic and `coupon-club-hero` are untouched by the diff — only icon markup changed in 5 coupon-club files). Trial eligibility is dev settings/data driven.
- authored: +3 tests in e2e-tests (UI-LEADFEED-PERF-01, UI-LEADFEED-PERF-02, UI-LEADFEED-PAGE-01 → tests/ISTL/UI/LeadFeed page/app-icon-sprite.spec.ts; helper pages/common/app-icon-audit.ts, exported from pages/common/index.ts) · map: Documentation/subsystems/ui-leadfeed.md touched · e2e lint PASS · 3 edit→run cycles used on PAGE-01 (networkidle wait hung; replaced by a fixed 1.5 s settle)
- changed: none
- red-proof: skipped (a row is FAILED)
### Verdict: FAIL (18/18 tested — 2 FAILED: unknown-name file:line missing; literal self-closing orphan symbol not detected)

## round 2 · 2026-10-14T09:41:58.890Z · tree 931204732b3567bbfbc98e90b1f6a8cef4686209
<!-- opened by ac-ledger.sh: drive 7 · carry 11 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] One sprite file within the size budget · No duplicate ids and no symbol without a viewBox — PASS: check-icons 305 symbols/305 unique, 0 duplicates; 0 symbols without viewBox; icons.svg 179,359 B
- [x] Icon inventory check script · Clean tree passes — PASS: exit 0, `305 symbols, 305 unique ids, 187 names referenced`, 0/0/0/0, `check-icons: OK`
- [x] Icon inventory check script · An unknown name fails the check — PASS: temp `<app-icon name="no-such-icon" />` appended to files-list.component.html → exit 1, `no-such-icon  ←  src/app/shared/components/files-list/files-list.component.html:6`. Restored from backup.
- [x] Icon inventory check script · An unused symbol fails the check — PASS: literal `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` before the last `</svg>` → 306 symbols, exit 1, `(b) symbols nobody uses: 1  orphan-symbol`. Restored from backup; `git status` identical to before, check-icons exit 0 with 305 symbols, icons.svg 179,359 B.
- [x] One sprite request per session · Every icon on the route resolves to a symbol (AC13 route walk) — PASS (e2e: UI-LEADFEED-PAGE-01): admin wholesaler walks /leads /auto-match /coupon-club /my-leads /users /profile(→/profile/account) /profile/sale-leads-credits /notifications /leads/create /packages-orders /upsale-orders /settings /lead-hub /closer-program /deal-speed/properties — 0 unresolved fragments, 0 empty icons, 0 uncaught page errors, 0 sprite/icon console errors or failed sprite requests. Not covered: /lessons (404 / 0 icons, untouched by the diff), /admin/closer-program (404 for the e2e admin account; /closer-program covers it), /properties and /saved-properties (404; properties = /deal-speed/properties).
- [x] (build + suite green) — PASS: `fe-check.sh ISTL-7708 lint tsc suite` on tree 931204732: lint clean on 151 files, tsc + suite PASS (cached; the one cold-suite flake in window-width.store.spec.ts passed alone and the re-run was 1521/1521, as reported by the caller). Build: round 1's `npm run build:prod` exit 0 stands (check-icons.mjs is not part of the build).
- [x] One sprite request per session · One sprite fetch across the session — PASS (e2e: UI-LEADFEED-PERF-01): green in round 2 own run
- [x] No per-file sprite references · Zero file attributes on app-icon — PASS (carried from round 1 — no touched file)
- [x] No per-file sprite references · Zero dynamic file plumbing — PASS (carried from round 1 — no touched file)
- [x] No per-file sprite references · Zero references to a deleted sprite — PASS (carried from round 1 — no touched file)
- [x] One sprite file within the size budget · Sprite size is inside the budget — PASS (carried from round 1 — no touched file)
- [x] One sprite request per session · Every icon on the route resolves to a symbol — PASS (carried from round 1 — no touched file)
- [x] One sprite request per session · Game Mode page shows no empty icon — PASS (carried from round 1 — no touched file)
- [x] One sprite request per session · Production build emits exactly one hashed sprite — PASS (carried from round 1 — no touched file)
- [x] Canonical drawings for duplicated ids · Pages whose id was re-pointed look as before — PASS (carried from round 1 — no touched file)
- [x] Canonical drawings for duplicated ids · Consumers of an identical-copy id render the Lucide drawing — PASS (carried from round 1 — no touched file)
- [x] Converted raw sprite references · Minicart cart icon is the sprite's cart — PASS (carried from round 1 — no touched file)
- [x] Create support ticket tile content · Visual parity with the Refund a lead tile — PASS (carried from round 1 — no touched file)
### Console / network
- Extra AC13 routes walked by hand: no sprite/icon-related console errors, 0 unresolved, 0 empty (see the route-walk row).
### e2e suite
- own: 3 passed / 0 failed (app-icon-sprite.spec.ts) · affected: not run this round (fix touches no affected reason)
- known-red: UI-COUPON_CLUB-FLOW-01 — env|seed — trial plan offered to a fresh user, test waits for «Start monthly plan» (round 1 diagnosis)
- authored: PAGE-01 extended to 15 routes (above) + `iconErrors` collector and `document.baseURI` fix in pages/common/app-icon-audit.ts (the relative `./media/icons.svg` resolves against the base href, not the route) · map: ui-leadfeed.md already touched in round 1 · e2e lint PASS · 3 edit→run cycles used this round
- changed: none (no existing test or Page Object touched)
- red-proof: UI-LEADFEED-PERF-02 + UI-LEADFEED-PAGE-01 ✓ (appended `-broken` to the `<use>` href in icon.component.html → both red on /leads; restored from backup, git status and the file's diff identical, PERF-02 green again)
- red-proof: UI-LEADFEED-PERF-01 ✓ (appended `?n=${Date.now()}` before the `#` in the sprite URL of icon.component.ts → sprite downloaded 232 times, expected 1; restored from backup, file diff and git status identical, PERF-01 green again)
### Verdict: PASS (18/18)

## round 3 · 2026-10-14T10:17:41.531Z · tree d23fb479d6b6eeed9d22a95b524729f19afe32bb
<!-- opened by ac-ledger.sh: drive 9 · carry 9 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] No per-file sprite references · Zero file attributes on app-icon — PASS: grep printed `0`
- [x] One sprite file within the size budget · No duplicate ids and no symbol without a viewBox — PASS: 305 symbols / 305 unique, 0 duplicates, 0 symbols without viewBox, icons.svg 179,359 B
- [x] One sprite request per session · Every icon on the route resolves to a symbol — PASS (e2e: UI-LEADFEED-PERF-02): green in round 3 own run (3 passed, 2.6 min)
- [x] Icon inventory check script · Clean tree passes — PASS: exit 0, `305 symbols, 305 unique ids, 285 names referenced`, 0/0/0/0 (285 now counts `icon:`/`iconName:`/`inputIcon:` literals)
- [x] Icon inventory check script · An unknown name fails the check — PASS: temp `<app-icon name="no-such-icon" />` → exit 1, `no-such-icon ← …files-list.component.html:6`. Review failing input too: bottom-nav `icon: 'my-leads'`→`'my-lead'` → exit 1, `my-lead ← …/bottom-nav.component.ts:74, …:86`. Both restored from backups.
- [x] Icon inventory check script · An unused symbol fails the check — PASS: literal `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` → 306 symbols, exit 1, `orphan-symbol` under (b). Restored; git status identical, check-icons exit 0 with 305 symbols, icons.svg 179,359 B.
- [x] One sprite request per session · Every icon on the route resolves to a symbol (AC13 route walk) — PASS (e2e: UI-LEADFEED-PAGE-01): green in round 3 own run (3 passed, 2.6 min)
- [x] (build + suite green) — PASS: fe-check lint/tsc/suite PASS on tree d23fb479d (cached). The cold suite hit the known order-dependent window-width.store.spec.ts flake once more (pre-existing, ISTL-7684 retro); re-run 1521/1521. Build: round 1 `build:prod` exit 0 stands (comment-only + non-build script change).
- [x] One sprite request per session · One sprite fetch across the session — PASS (e2e: UI-LEADFEED-PERF-01): green in round 3 own run (3 passed, 2.6 min)
- [x] No per-file sprite references · Zero dynamic file plumbing — PASS (carried from round 2 — no touched file)
- [x] No per-file sprite references · Zero references to a deleted sprite — PASS (carried from round 2 — no touched file)
- [x] One sprite file within the size budget · Sprite size is inside the budget — PASS (carried from round 2 — no touched file)
- [x] One sprite request per session · Game Mode page shows no empty icon — PASS (carried from round 2 — no touched file)
- [x] One sprite request per session · Production build emits exactly one hashed sprite — PASS (carried from round 2 — no touched file)
- [x] Canonical drawings for duplicated ids · Pages whose id was re-pointed look as before — PASS (carried from round 2 — no touched file)
- [x] Canonical drawings for duplicated ids · Consumers of an identical-copy id render the Lucide drawing — PASS (carried from round 2 — no touched file)
- [x] Converted raw sprite references · Minicart cart icon is the sprite's cart — PASS (carried from round 2 — no touched file)
- [x] Create support ticket tile content · Visual parity with the Refund a lead tile — PASS (carried from round 2 — no touched file)

### Console / network
- No browser used in leg 1.
### e2e suite
- own: 3 passed / 0 failed (app-icon-sprite.spec.ts) · affected: not run (no reason from this fix; runs at /dev-push)
- known-red: UI-COUPON_CLUB-FLOW-01 — env|seed — trial plan offered to a fresh user (round 1 diagnosis)
- authored: none this round · changed: none
- red-proof: carried from round 2 (runtime code unchanged this round): UI-LEADFEED-PERF-02 + UI-LEADFEED-PAGE-01 ✓ (`-broken` appended to the `<use>` href); UI-LEADFEED-PERF-01 ✓ (`?n=${Date.now()}` in the sprite URL → 232 downloads)
### Verdict: PASS (9/9 driven; 9 carried)

## round 4 · 2026-10-14T10:28:05.436Z · tree f243d919f9e590d7a4d73041be9b9ec0c76d4d01
<!-- opened by ac-ledger.sh: drive 6 · carry 12 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] One sprite file within the size budget · No duplicate ids and no symbol without a viewBox — PASS: 305 symbols / 305 unique, 0 duplicates, 0 without viewBox, icons.svg 179,359 B
- [x] Icon inventory check script · Clean tree passes — PASS: exit 0, `305 symbols, 305 unique ids, 288 names referenced`, 0/0/0/0
- [x] Icon inventory check script · An unknown name fails the check — PASS: `no-such-icon` template → exit 1, `…files-list.component.html:6`; review input `icon: 'issues'`→`'issue'` at sidebar.component.ts:273 → exit 1, `issue ← …sidebar.component.ts:273`; bottom-nav `my-lead` → exit 1, `…bottom-nav.component.ts:74, :86`. All three restored from backups (cmp identical).
- [x] Icon inventory check script · An unused symbol fails the check — PASS: literal self-closing `orphan-symbol` → 306 symbols, exit 1, named under (b). Restored (cmp identical); git status identical, check-icons exit 0 with 305 symbols.
- [x] (build + suite green) — PASS: fe-check lint/tsc/suite PASS on tree f243d919f (cached, suite 1521/1521); round 1 `build:prod` exit 0 stands (only a non-build script changed).
- [x] One sprite request per session · One sprite fetch across the session — PASS (e2e: UI-LEADFEED-PERF-01): green in round 4 own run (3 passed, 2.6 min)
- [x] No per-file sprite references · Zero file attributes on app-icon — PASS (carried from round 3 — no touched file)
- [x] No per-file sprite references · Zero dynamic file plumbing — PASS (carried from round 3 — no touched file)
- [x] No per-file sprite references · Zero references to a deleted sprite — PASS (carried from round 3 — no touched file)
- [x] One sprite file within the size budget · Sprite size is inside the budget — PASS (carried from round 3 — no touched file)
- [x] One sprite request per session · Every icon on the route resolves to a symbol — PASS (carried from round 3 — no touched file)
- [x] One sprite request per session · Game Mode page shows no empty icon — PASS (carried from round 3 — no touched file)
- [x] One sprite request per session · Production build emits exactly one hashed sprite — PASS (carried from round 3 — no touched file)
- [x] One sprite request per session · Every icon on the route resolves to a symbol (AC13 route walk) — PASS (carried from round 3 — no touched file)
- [x] Canonical drawings for duplicated ids · Pages whose id was re-pointed look as before — PASS (carried from round 3 — no touched file)
- [x] Canonical drawings for duplicated ids · Consumers of an identical-copy id render the Lucide drawing — PASS (carried from round 3 — no touched file)
- [x] Converted raw sprite references · Minicart cart icon is the sprite's cart — PASS (carried from round 3 — no touched file)
- [x] Create support ticket tile content · Visual parity with the Refund a lead tile — PASS (carried from round 3 — no touched file)

### Console / network
- No browser used in leg 1.
### e2e suite
- own: 3 passed / 0 failed (app-icon-sprite.spec.ts) · affected: not run (runs at /dev-push)
- known-red: UI-COUPON_CLUB-FLOW-01 — env|seed — trial plan offered to a fresh user (round 1 diagnosis)
- authored: none · changed: none
- red-proof: carried from round 2 (no runtime code changed since): UI-LEADFEED-PERF-01 ✓, UI-LEADFEED-PERF-02 + UI-LEADFEED-PAGE-01 ✓
### Verdict: PASS (6/6 driven; 12 carried)
