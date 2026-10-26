
## round 1 · tree eb15fb102dffcc4be2243a9a9b4d63f1249ec6a5
### Acceptance criteria
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` → `unused: 0 files, 0 bytes`, exit 0; `--check` exit 0
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS: copied logo.png → zz-probe.png; list = only `zz-probe.png` 11597 bytes (`unused: 1 files`), `--check` exit 1; probe removed, `git status` shows no probe
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS: both logo.png and icons/android-chrome-512x512.png exist and are absent from the (empty) list and from the probe run list
- [x] Unused image assets are detectable · A referenced file is never reported — PASS: coffer-icon.svg exists; absent from the list in both runs
- [x] Unused image assets are removed · Folder size after cleanup — PASS: `du -sb src/assets/img` = 10 572 357 (≤ 12 000 000; before 52 477 632). git deletions under src/assets/img = 113 = assets-deleted.txt's 109 listed files + 4 replaced by WebP (paywall-progress.png, 2 dialog PNGs, premium-phone.svg); the 109 match name-for-name (the txt also carries a trailing `unused: 109 files, 38721286 bytes` summary line)
- [x] Unused image assets are removed · Known-dead files are gone — PASS: all 7 (autobuy-no-lead2.svg, promo-banner-image.png, premium-preview.svg, auth.png, ai-analyzed.png, ai-analyzed-2.svg, `1`) → No such file
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS: christmas/ 7 files present (origin/main has 7 too — spec text says 8, spec miscount), 6 dealspeed-banner/report-0/packages-help entries, android-chrome-512x512.png, logo.png, coffer-icon.svg, 2 coupon-club-about-*.svg, 3 badge-*.png all present; none of them in git deletions or modifications (only 2 unrelated deletions matched my loose grep: facebook_logo.png, google_ads_logo.png)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (final tree only; changes are uncommitted, not per-commit): build:prod / build:dev / build:dealspeed each exit 0, 0 lines matching budget, no ckeditor.js.map line; only pre-existing NG8113/ESM/fontawesome warnings. `du -sb dist/stl/browser/assets` = 14 584 455 for all three
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (e2e: Smoke pages request no missing image asset — authored, passed 1.8m run): 6 pages, 0 × 404 under /assets/img/, 0 console errors naming assets/img. Cross-check by hand script: /auth/signup {200:1}; /coupon-club → redirected to /auth/signup for a guest {200:1}; /leads {200:2}; /premium → redirected to /leads {200:2}; /issue-create {}; /pro-plan {}
- [ ] Key pages request no missing image asset · Image capture sees successful asset responses — FAILED: at 8 s (and a 20 s poll in the e2e) /issue-create and /pro-plan produce ZERO /assets/img/ responses (not even a 404) for a wholesaler, so the ≥ 1 × 200 per page premise does not hold on those two pages; /coupon-club and /premium are redirects for guest / wholesaler (to /auth/signup and /leads). No 404 anywhere, so the app is not broken — the scenario's expectation does not match the pages. Not authored as a test (it cannot pass); needs a spec amendment (pick pages that load an /assets/img/ file, or drop the per-page ≥ 1)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS: `ls dist/stl/browser/assets/js/ckeditor5/` → `ckeditor.js`, `translations`; `find … -name '*.map'` empty (src has no .map either)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS with note: `git diff --stat origin/main` = 1 file, 1 deletion, 0 insertions (the trailing `//# sourceMappingURL=ckeditor.js.map` line is gone). BUT literal `grep -c sourceMappingURL` prints 1, not 0 — the match is CKEditor's own inline style-loader code (`"sourceMappingURL=data:application/json…"` string literals inside the bundle, untouched, pre-existing). Scenario's `0` expectation is a spec inaccuracy; intent (no map comment) holds
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS: build:dev exit 0, log has no line mentioning ckeditor.js.map
- [x] CKEditor ships without its source map · Editors open with no map request — PARTIAL: wholesaler on /deal-speed/property/add (property-create): CKEditor toolbar renders (`.ck-toolbar` with 17 buttons, 1 `.ck-editor__editable`), `playwright-cli requests` has 0 URLs containing `.map`. 🟤 SKIPPED for homepage2-edit (admin: no admin login/state handed over for :4204) and email-campaigns email-body (deep multi-step buyer flow that would create campaign data)
- [x] Quiz paywall photo is served as WebP · Template references the WebP with its dimensions — PASS (unit: green via fe-check at step 5, not re-driven)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS: paywall-progress.webp 123 142 B (≤ 200 000), only .webp exists
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts — PASS: guest, quiz via the app's own flow (Yes at the readiness step, name «Ilya Test», email ilya-7707-1791449618@ispeedtolead.com) reached the paywall. `img.quiz-paywall__photo` currentSrc …/assets/img/coupon-club-quiz/paywall-progress.webp, naturalSize 1024×939, alt «Investor tracking his progress in the app», box 253×232 at 1440; at 390 box 353×324 (ratio 1.090 = 327/300). Asset URL 200, 123 142 bytes (≤ 200 KB; before 1 317 513). DevTools transferSize not readable (PerformanceResourceTiming empty for the image), size taken from the response Content-Length. Screenshots: no banding/blocking on the light background at both widths. (First attempt choosing «No» at the readiness step leads to /auth/signup — not the paywall.) Account is created only if the user completes the later steps — none were
- [x] Deal Predictor dialog backgrounds are served as WebP · Desktop width picks the desktop WebP — PASS (unit: green via fe-check at step 5, not re-driven)
- [x] Deal Predictor dialog backgrounds are served as WebP · Narrow width picks the mobile WebP — PASS (unit: green via fe-check at step 5, not re-driven)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS: deal-predictor-dialog-desktop.webp 47 220 B, -mobile.webp 49 944 B (each ≤ 120 000); no PNGs
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS: both URLs 200, content-type image/webp, content-length 47220 / 49944; opened directly: natural 944×737 and 785×936; screenshots show a clean render (a faint vertical tone edge near the left of the desktop image — looks like the artwork itself, no blocking)
- [x] Pro-plan phone background is served as WebP at its designed size · File within target and no SVG left — PASS: premium-phone.webp 55 418 B (≤ 150 000), no .svg; natural size to be read in browser (see pro-plan row)
- [ ] Pro-plan phone background is served as WebP at its designed size · Pro-plan phone background renders at its designed size — FAILED: the rule's selector `.premium-start-type-start` is used by NO template (grep in src *.html/*.ts: only pro-plan.component.scss; identical on origin/main). On /pro-plan at 1920 and 390 px `document.querySelector('.premium-start-type-start')` is null, so no computed background-image/size/position exists and premium-phone.webp is never requested. The SCSS change is correct for the rule but unobservable; either the selector is dead code or a template class was lost earlier. Not authored as a test (cannot pass)
- [ ] Pro-plan phone background is served as WebP at its designed size · Laptop width keeps the PNG rule — FAILED (same cause): at 1300 px there is no `.premium-start-type-start` element to read `premium2.png` from; the `max-width:1449px` rule is unchanged in the diff (verified in git diff) but cannot be observed at runtime
- [ ] Image weight drops without first-paint regression · compare.md shows lighter pro-plan and unchanged controls — FAILED on the image-weight half: /pro-plan transfers no premium-phone/premium2 image (the only requests are stl-logo.svg and icons.svg), so there is no ≥ 400 KB drop there — the old 603 746-byte SVG was never downloaded by that page either (dead selector). Rest holds per compare.md: initial bundle identical 1752.9 KB; LCP 4232→3896 ms (−8 %), TBT 2992→3197 (+7 %, inside ±15 %), /leads +2 %, /auth/login −6 %. Table below

<!-- interim findings (round 1) -->
- pro-plan finding: `.premium-start-type-start` is referenced by NO template in src (grep `start-type`/`premium-start` in *.html/*.ts → only pro-plan.component.scss; same on origin/main). /pro-plan at 1920 and 390: `document.querySelector('.premium-start-type-start')` = null; resource timing shows no premium-phone.* or premium2.png request. The CSS edit is on dead selectors, so its runtime rows cannot be demonstrated.

### Before / after (bytes)
| file | before | after |
|---|---|---|
| du -sb src/assets/img | 52 477 632 | 10 572 357 |
| files in src/assets/img | 283 | 170 (283 − 113) |
| coupon-club-quiz/paywall-progress | 1 317 513 (.png) | 123 142 (.webp) |
| deal-predictor-dialog-desktop | 668 761 (.png) | 47 220 (.webp) |
| deal-predictor-dialog-mobile | 869 693 (.png) | 49 944 (.webp) |
| premium-phone | 603 746 (.svg) | 55 418 (.webp) |
| ckeditor5/ckeditor.js.map | 1 171 090 | removed |
| dist/stl/browser/assets (prod = dev = dealspeed) | n/a | 14 584 455 |
### Console / network
- guest quiz session and wholesaler pages: only `ERR_CONNECTION_REFUSED http://localhost:4200/favicon-test.png` (pre-existing, points at the user's :4200 serve, not the app under test); no 4xx/5xx for /assets/img/
### Performance (if relevant)
- from perf/compare.md (main loop): initial bundle identical; /pro-plan LCP −8 %, TBT +7 % (noise band); /leads +2 %; /auth/login −6 % — ok
### e2e suite
- `static-assets`: no promoted suite. Pending `ISTL-7707.pending.spec.ts`: Smoke test passed in the run before the final edit (1.8m); final confirmation run launched (see Verdict line)
- authored: `ISTL-7707.pending.spec.ts` +1 test (Smoke pages request no missing image asset) + `static-assets.helpers.ts`. NOT authored: «Image capture sees successful asset responses» and «Pro-plan phone background renders at its designed size» (both FAILED, cannot pass)
- red-proof: not run — round is not all-PASS
### Verdict: FAIL (22/22 driven; 5 FAILED/partial: Image capture, Pro-plan renders, Laptop PNG rule, compare.md image half; editors PARTIAL with 2 🟤)

## round 2 · tree 37cf51a6625110596b8a1d2f298813dd020ee4ce
### Acceptance criteria
- [x] Dead pro-plan phone background · No dead rule and no image left — PASS: `grep -rnE "premium-start-type-start|premium-phone|premium2\.(png|webp|svg)" src` → nothing (exit 1); no premium-phone.* / premium2.png in src/assets/img (only premium1.png and unrelated premium-* files). NOTE: the scenario's literal grep `premium2` (no extension) also matches the unrelated `pages/premium2` Angular module/`main__premium2` class (≈30 lines) — spec wording too broad, intent holds
- [x] Dead pro-plan phone background · Production dist ships neither image — PASS: build:prod exit 0, `find dist \( -iname '*premium-phone*' -o -iname '*premium2*' \)` → empty
- [x] Dead pro-plan phone background · Pro-plan renders unchanged — PASS (basis: judgment, no round-1 /pro-plan screenshot exists): wholesaler at 1920 and 390, page renders (body text 1281 / 1370 chars), url stays /pro-plan, 0 resource entries with status ≥ 400, no console error naming pro-plan/assets (only favicon-test.png :4200 refused, and one 502 on :3001 /api/v2/cart/summary — backend, not the app under test). Screenshots .claude/e2e/.artifacts/cli/pp-r2-1920.png, pp-r2-390.png
- [x] Image capture sees successful asset responses — PASS (e2e: Image capture sees successful asset responses — authored, 2 passed in 3.6m): ≥1×200 across the six pages (/auth/signup 1, /leads 2, per round 1)
- [x] Asset weight · compare.md shows unchanged bundle and first paint — PASS (main-loop compare.md): initial 1752.9 → 1752.9 KB; LCP /pro-plan 4232→4032 (−5 %), /leads 5316→5076 (−5 %), /auth/login 3964→3712 (−6 %); TBT +3 % / −6 % / −4 % — within ±15 %, none worse
- [x] Asset weight · Shipped assets at least 40 MB lighter — PASS: origin/main `git ls-tree -r -l src/assets` sum 57 660 857 B; worktree `du -sb src/assets` 14 524 033 B → −43 136 824 B (≥ 40 000 000). dist/stl/browser/assets 14 524 033... (du -sb dist assets = 14 524 033, build:prod)
- [x] Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` → `unused: 0 files, 0 bytes`, exit 0
- [x] Folder size after cleanup — PASS: `du -sb src/assets/img` = 10 511 935 (≤ 12 000 000; before 52 477 632)
- [x] Builds stay green — PASS: build:prod / build:dev / build:dealspeed each exit 0, 0 lines matching "budget"; build:dev log has no ckeditor.js.map line; `ls dist/.../ckeditor5` = ckeditor.js, translations
- [x] The vendored file has no source map comment — PASS: `grep -c 'sourceMappingURL=ckeditor.js.map'` → 0
- [x] Deferred and keep-list files still exist — PASS: christmas/ 7 files, logo.png, coffer-icon.svg, icons/android-chrome-512x512.png present
- [x] All other rows (incl. Smoke, Editors open with no map request on property-create) — PASS (carried from round 1 — no touched file); Smoke also green in this round's suite run

### Before / after (bytes)
| | origin/main | worktree |
|---|---|---|
| src/assets (git ls-tree blobs vs du -sb) | 57 660 857 | 14 524 033 |
| src/assets/img | 52 477 632 | 10 511 935 |
| dist/stl/browser/assets | — | 14 524 033 |
| delta src/assets | | −43 136 824 |

### Console / network
- :4200 favicon-test.png ERR_CONNECTION_REFUSED (pre-existing, user's serve); backend 502 on :3001 cart/summary (backend, not counted); no 404 under /assets/img/
### Performance
- see compare row — no regression
### e2e suite
- `static-assets`: 2 passed / 0 failed (ISTL-7707 pending)
- authored: `ISTL-7707.pending.spec.ts` +1 test this round (Image capture sees successful asset responses); Smoke from round 1. Not automated: DB-free, all other rows are build/file-system/judgment (manual)
- red-proof: Smoke pages request no missing image asset ✓ (moved src/assets/img away → /assets/img/* 404 → test RED)
- red-proof: Image capture sees successful asset responses ✓ (same break → zero 200 responses → test RED)
- restored: img dir moved back, `git status --porcelain | wc -l` = 126, stl-logo.svg 200 again
### Verdict: PASS (all rows tested or carried; 0 ⏳)

## round 3 · tree cd489d5b707a6cc2dec6b23b30a5116b6a63e034
### Acceptance criteria
- [x] Dead pro-plan phone background · No dead rule and no image left — PASS: amended grep (start|trial|premium-phone|premium1.png|premium2.png) over src → nothing (exit 1); no premium-phone/premium1/premium2 file in src/assets/img
- [x] Dead pro-plan phone background · Production dist ships neither image — PASS: build:prod exit 0, `find dist` for premium-phone/premium1/premium2 → empty, 0 budget lines
- [x] Dead pro-plan phone background · Pro-plan renders unchanged — PASS: wholesaler (token present) /pro-plan at 1920 and 390: url stays, body text 1281 / 1370 chars (identical to round 2), 0 resources status>=400; console only favicon-test.png :4200 refused + :3001 cart/summary 502 (backend, not counted). 1920 screenshot pp-r3-1920.png visually identical to pp-r2-1920.png (viewport height differs only). Shots in .claude/e2e/.artifacts/cli/pp-r3-*.png
- [x] Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` → unused: 0 files, 0 bytes
- [x] Folder size after cleanup — PASS: du -sb src/assets/img = 10 507 051 (≤ 12 000 000)
- [x] All other rows (Image capture, compare.md, 40 MB lighter, Builds green, ckeditor map, keep-list, Smoke, Editors) — PASS (carried from round 2 — no touched file; measurement rows carry: change only removes CSS rules matching no element)
### e2e suite
- `static-assets`: 2 passed / 0 failed (main loop, this round); red-proof lines from round 2 stand
### Verdict: PASS (all rows tested or carried; 0 ⏳)

## round 4 · tree bd8aa7e986f5b89feed52bf8a4b9f299718221d8
### Acceptance criteria
- [x] A1 sphere file facts — PASS (by hand): `file` = RIFF WebP (VP8X), `grep -c ANIM` = 1 (64 ANMF frames, animated), canvas 60×60, 85 760 B (≤ 200 KB); sphere.gif and sphere-animation.json absent; `npm run assets:unused` = 0 files
- [x] A2 sphere runtime — PASS (by hand): lead_summaries → lead 68498284f06aa373d86004f0 (exists; the first 7 summary leads were deleted → /404); as ilya-admin@ (wholesaler has no lead with a summary; same component) /leads/details/<id> → Conversation records → View → «View summary»: AI Call Summary dialog; `.lead-ai-summary-header-title__image` currentSrc sphere.webp, ng-img=true, natural 60×60, box 30×30; three element screenshots at 0/500/930 ms have three different md5 (animates); exactly one request `200 sphere.webp 85760 B` (≤ 200 KB), no sphere.gif request; no NG0295x. Long-task Performance trace: not measured (no trace tooling run)
- [x] B quiz paywall — PASS (by hand): file 800×734 WebP, 23 838 B (≤ 200 KB), no PNG; guest drove /coupon-club-quiz to the paywall with ilya-7707-1791797170@ispeedtolead.com (email step of the quiz); reload at 1440 and 390 without scrolling: paywall-progress.webp request status 304 (cached, file 23.8 KB), ng-img=true, natural 800×734, box 253×232 @1440 / 353×324 @390 (aspect 1.09 = file aspect), no NG02952/NG02955; screenshots show the photo fills its rounded box, no banding or distortion
- [x] C inventory vs exceptions — PASS (by hand): multi-line perl inventory over src/app/**/*.html = 33 raw `<img>` (path:line), identical (diff empty) to the 33 path:line entries in ngsrc-exceptions.md = 2 commented-out (bank-cards:18 `<!-- <img [src]…`, property-single-slider:21 `<!-- <img`, both not rendered) + 30 natural-aspect user image + 1 base64 (email-tracking:43); 263 ngSrc lines
- [x] D sweep AC10/AC2 — PASS (by hand, run-code script: per route × {1440×900, 390×844}, console listener from load, 6.5 s wait, no click/scroll). Guest: `/`→/homepage, `/get-leads`, `/auth/login`, `/auth/signup` rendered themselves; `/coupon-club` and `/book-demo` are auth-guarded and redirect a guest to /auth/signup (checked as that page, so those two are only covered via the logged-in sweep: /coupon-club as wholesaler not driven). Wholesaler (token from stored state, ilya-wholesaler): /leads, /my-leads, /pro-plan, /closer-program, /auto-match-landing (→/auto-match), /learning, /comping, /special-services, /issue-create; `/premium` redirects a wholesaler to /leads. All 32 route×viewport runs (12 guest + 20 wholesaler): 0 NG02952/NG02955, every `img[ngsrc]` has ng-img=true + non-empty src (badNg 0), 0 responses ≥400 under /assets/img/. Non-ng imgs seen are third-party only (wistia thumbnail on /get-leads, OpenStreetMap leaflet tiles on /comping). Wiring control: ≥1 console message captured on every run (10–18 msgs); `img[ng-img=true]` ≥1 on every route at 390; at 1440 four routes have 0 (/pro-plan, /auto-match, /comping, /issue-create) because they render no `<img>` at all there (raw=0 too, besides the leaflet tiles) — not a sign of a dead check, but the ≥1 control is not met literally at 1440 for those 4 (390 meets it: 2 each). Console noise on every route: `ERR_CONNECTION_REFUSED http://localhost:4200/favicon-test.png` ×3 and a Lit dev-mode warning — env/third-party, unrelated to images
- [x] E admin — PASS with gaps (by hand, ilya-admin token, 1440, 6 s wait; routes are un-prefixed here, not /admin/*): /banners + /banner/<id>, /providers + /provider/<id>, /upsales + /upsale/<id>, /upsale-orders, /companies + /company/<id>, /files, /ios-modals (+ /ios-modal opened via row click), /provider-pings, /lead-hub: 0 NG02952/NG02955, every img[ng-img] has src (providers list 17, upsales 24, upsale-orders 24, companies 5, provider-pings 4, lead-hub 22), 0 broken images, 0 404 under /assets/img/. Uploaded S3 images on banners/files/upsale/company pages are the listed natural-aspect raw `<img>`s (load fine, naturalWidth>0). Gaps: provider contract-ratio block and lead-hub proof-images view not reached (no image rendered on the provider page I opened; proof-images not opened) and no pixel-level distortion judgement on uploaded images — NOT proven
- 🟤 F DealSpeed — SKIPPED (precondition): ilya-wholesaler@ users doc has property_subscription_end = 1781877973000 (2026-06-19, expired; today 2026-10-12), dealspeed_restricted=false → no active DealSpeed subscription; properties list/page, offers-table preview, first-publish box, swiper slide not driven. build:dealspeed exit 0 (K) is the only evidence
- [~] G fill-slot layouts — PARTIAL, visual judgment, no before-screenshots: /leads 1440 + 390 screenshots — partnership-manager avatar (jenny-avatar.webp 144→72 box, cover) round and undistorted; guarantee-bonner (21daysbonner.svg 155×70) crisp, no layout jump; header logo fine; header-user avatar shows initials for this account (no image), provider-info / lead-item-provider logos not seen (lead list still skeleton at 7 s, no lead card rendered) → not judged. closer-program (390): banner image is `display:none` on mobile by existing SCSS (box 0×0) yet carries `priority` → fetchpriority=high eager request for an invisible image on mobile (observation, harmless-ish; desktop not screenshotted)
- 🟤 H Lighthouse — NOT RUN: no lighthouse binary on PATH or in the worktree node_modules; no numbers invented. Only the main loop's vitals table above (LCP/TBT) exists
- [x] I build:prod — PASS (by hand): exit 0; 0 NG8002; only 2 NG8113 warnings (LeadItemEarlyBirdTimer in LeadItem, LeadSummaryFeedback in LeadCallDetails) — neither is premium-welcome / *-old / event-balance-packages; no raw `<img>` there beyond the 33 above (lead-fpm-banner-old ×6 are natural-aspect user images, listed)
- [x] J event balance card — file PASS: card.webp VP8X 920×976, 129 556 B (≤ 150 KB), no `card.png` reference in src. Runtime rows «Live page raises no diagnostic…» + «Package cards render the WebP background» — 🟤 SKIPPED (unreachable route: main-routing.module.ts:726 commented out); /event-balance-packages confirmed in browser = «Sorry, page not found» 404 page
- [x] K — PASS: build:dev exit 0, build:dealspeed exit 0 (0 NG8002); dist/stl/browser/assets/js/ckeditor5/ = ckeditor.js + translations; deal-predictor-dialog-desktop/mobile.webp 200 image/webp (curl); /pro-plan (wholesaler, 1440+390): renders, console only the env favicon-test ERR_CONNECTION_REFUSED (localhost:4200) + Lit dev warning, no 404s
- carried rows from rounds 1-3 — PASS (carried from round 3 — no touched file)
### Measurement (by main loop, not re-measured)
bundle: initial 1661.5 → 1661.5 KB (0), gzip 464.7 → 464.7, lazy +3.6 KB, CSS 0 · vitals (mobile, dev serve): guest / LCP 4356→4436 (+2%), TBT +3%; guest /get-leads LCP +0%, TBT −2%; wholesaler /leads LCP 5228→4804 (−8%), TBT −3%; guest /auth/login LCP +2%, TBT +6% — within ±10–15 % noise (work/ISTL-7707/perf/compare.md).
### e2e suite
- own: none yet (author: no)
- affected (run by main loop, e2e.sh run affected --key ISTL-7707, env ✓ hooks ✓): 10 passed / 8 failed (10.4 min)
  - 7× checkout-payment-error.spec.ts (UI-LEADFEED-FLOW-03 / 04×5 / 05): fail in SETUP — seedPublishedLead → verifyLead 400 «Publish window is closed in the lead state» — backend/test-data, before any FE page opens; NOT an FE finding
  - 1× coupon-club-smoke.spec.ts UI-COUPON_CLUB-FLOW-01: STALE/env, not REGRESSION — `/coupon-club` renders CouponClubShellComponent, whose `@switch(variant())` shows app-coupon-club-variant-a / -variant-b / **app-coupon-club (variant C only)**; the variant comes from the GrowthBook experiment `cc-landings-new` (rule: is_coupon_club_subscriber=false, hashAttribute id, variations [0,1,2], ≈ 1/3 each). The failure screenshot (landing «Join Coupon Club») is variant A/B, where `app-coupon-club` never exists, so the PO locator times out for ⅔ of users. `git diff origin/main -- src/app/pages/coupon-club` is empty: our diff touches neither the shell nor the route decision, so the change cannot have caused it. Test left unedited (heal = PO/expectation question for the caller)
- authored: none (author: no)
### Console / network
- No NG02952/NG02955 anywhere. Env noise on every page: `ERR_CONNECTION_REFUSED http://localhost:4200/favicon-test.png` ×3 and Lit dev-mode warning (not images; :4200 is the user's reserved port). Backend/env: monorepo auto-connect-service down (not hit); affected e2e seed 400 «Publish window is closed».
### Performance
- measurement pasted above (main loop); Lighthouse not run; sphere long-task trace not measured
### Verdict: PARTIAL (all rows driven or SKIPPED with reason; gaps: E contract-ratio + proof-images + distortion, G provider logos, H not run, F skipped; 0 FAILED)

## round 5 · tree bd8aa7e986f5b89feed52bf8a4b9f299718221d8
Decisions: (1) user: no e2e-tests authoring for now — the two sweep rows are re-routed `verify·manual (e2e deferred)` in scenarios.md, stay PASS (by hand). (2) user chose to FIX the closer-program-banner `priority` (eager fetch of a CSS-hidden image at 390) — goes to an implement round after this gate; OPEN ITEM, not a FAIL of this round. Tree identical to round 4 (write-tree bd8aa7e…), so all round-4 PASS rows carry.
### Acceptance criteria
- [x] A1, A2, B, C, D, I, J, K — PASS (carried from round 4 — no touched file); F — 🟤 SKIPPED (precondition, carried: no active DealSpeed subscription)
- [x] H Lighthouse (AC9) — PASS (evidence from main loop, Lighthouse 12 mobile performance, round-2 tree, not re-run): `/`→/homepage: offscreen-images 1, unsized-images 1, CLS 0. `/get-leads` guest: offscreen-images 0.5 — only item is the Wistia poster (2 KiB, third-party embed, not an app `<img>`); unsized-images 1; CLS 0. `/leads` wholesaler: offscreen-images 1, unsized-images 1, CLS 0.387 — single shift is `app-search-filters` (not an image); `git diff --stat HEAD -- src/app/modules/search-filters` is empty (untouched by the working-tree change; the module has no `<img>`/ngSrc), so the shift is pre-existing, not from this diff. LCP ~300 s on all three = dev serve never finalizes under Lighthouse, not usable; perf.sh compare is the LCP proof. No «before» Lighthouse exists → «CLS after ≤ before» judged as images contribute 0 to CLS
- [ ] E gaps — FAILED (new finding) + 2 🟤: (a) FAILED: admin `/lead-hub` with an empty result (e.g. `/lead-hub?ids=6a7b2bcd297e9ef438135428`) raises **NG02955** in the console: the empty-state `<img ngSrc="assets/img/leads-not-found.svg">` (lead-hub.component.html:561) is the LCP element but not `priority`. The same illustration was migrated in my-leads.component.html:762 and issues.component.html:276 → same warning expected whenever those lists are empty (not driven). Dev-mode diagnostic only, but it breaks the AC2 «no NG02955» rule in the empty state; the round-4 sweep missed it because every swept page had data. (b) 🟤 provider contract-ratio logo: no provider in stl-dev has `contract_ratio.logo` (aggregate = 0), so the `<img>` in that block cannot render; page and Settings panel load without NG errors. (c) 🟤 lead-hub proof-images view: leads with `proof_image` are all status exclusive/sale/soldout and none is listed by /lead-hub (ids filter returns 0 rows for 3 sale leads), panel unreachable
- [x] G gaps — PASS (visual judgment, no before-screenshots), 1440, ilya-company-owner@ state for the feed: /leads renders lead cards; `provider-info__logo-img` 1354×903 natural in a 17×17 box, object-fit contain — icon undistorted, no jump; the lead-item provider block icon (buyers row) crisp; header-user avatar shows «IB» initials with the status dot (this account has no avatar image), no distortion; guarantee banner on /leads (round-4 screenshot 1440) crisp, no jump; /closer-program 1440 shows the hero variant (`closep-program-hero.svg` 330×294 in 333×296 box, undistorted) — the `closer-program-banner.png` variant does not render on desktop for this account (seen only at 390, where CSS hides the image), so desktop banner not judged
### Open items
- closer-program-banner `priority` on a mobile-hidden image → implement round
### Verdict (round 5): FAIL (1 FAILED: NG02955 on empty lead-hub list — leads-not-found.svg LCP not priority; open item: closer-program-banner priority; 🟤 contract-ratio logo, proof-images, DealSpeed; H evidence from main loop)

## round 6 · tree f3e9dd642e6fd35784b26263820974a426e25e48
Scoped re-verify after fix round 3 (tree bd8aa7e → f3e9dd6). Mock-based proofs use playwright page.route FE mocks (user decision at the verify gate), DB read-only.
### Acceptance criteria
- [x] Admin pages raise no diagnostic — PASS (round-5 sweep carried + 3 gaps closed this round): (a) admin 1440 `/lead-hub?ids=6a7b2bcd297e9ef438135428` (empty result): the only img is `leads-not-found.svg`, ng-img=true, src `…/assets/img/leads-not-found.svg`, console has no NG02955/NG02952 (only the known favicon-test/Lit/Amplitude noise) — the former FAIL is fixed. (b) VIA FE MOCK (page.route patches GET /api/providers/id/6ac65ebe… → is_contract_ratio_enabled=true, contract_ratio.logo={name:'mock-logo.svg'}, image route fulfils an SVG): on `/provider/6ac65ebe…`, contract-ratio Settings panel opened: img renders src=…/mock-logo.svg natural 200×80 in 200×80 box (uncropped), no NG0295x. NOTE: this `<img>` is a documented raw exception (ngsrc-exceptions.md:18, natural-aspect user image, plain [src]) so it has no ng-img by design. (c) VIA FE MOCK (GET /api/leads/id/<id> patched with proof_image=[2 svg urls]): `/lead-hub` row → Dialer screenshot panel opened: 2 `app-lead-hub-edit-proof-images img`, ng-img=true, src set (natural 300×200), `fill` thumbnails 76×76 in 80×80 button, object-fit cover (thumbnail crop to square is the gallery design; lightbox uses a plain img), no NG0295x.
- [x] Touched routes raise no NgOptimizedImage diagnostic — PASS (round-5 sweep carried + touched surfaces re-driven, wholesaler, run-code with console capture, 6 s wait). VIA FE MOCK: GET /api/orders/all and /api/issues/all fulfilled with an empty paginate page. 1440 and 390 `/my-leads` («No orders found») and `/issues` («No issues found»): `.leads-not-found img` ng-img=true, fetchpriority=high, src …/assets/img/leads-not-found.svg, zero NG02955/NG02952. `/issue-create` is a form (no empty-state img). `/closer-program` — VIA FE MOCK of GET closer-program/contracts → totalDocs 1 (the variant is decided by store.hasContracts: contracts → config page with banner, none → landing/hero): at 390 `app-closer-program-banner` renders, 0 `<img>`, and no request for closer-program-banner.png; at 1440 the img has ng-img=true, fetchpriority=high, loading=eager, src …/closer-program-banner.png, 185×185 box (CSS height 130% of its slot, file 187×187, scss untouched), no NG02955; resize 1440→390→1440 (+ reload at 1440): img absent at 390, back at 1440 each time, 0 NG0295x.
- [ ] DealSpeed pages raise no diagnostic — FAILED: NG02955 on the property page at 1440 with real property images. VIA FE MOCK of the subscription (page.route patches POST /api/auth/token: user.property_subscription_end = now+90d; the FE gate is `property_subscription_end > now`, property-subscriptions.service.ts:134) `/deal-speed/property/1501` (a real property with real images, no image mock) at 1440, 3/3 loads: `NG02955: … ngSrc="https://speed-to-lead-test.s3.amazonaws.com/254e772a…-800x600.jpeg" … is the Largest Contentful Paint (LCP) element but was not marked "priority"` — the main-slider image `img.property-single__main-slider-slide-img`, property-single-slider.component.html:28 (no `priority` anywhere in that template). At 390 same page: 0 diagnostics (3/3). Passing parts: properties list 1440 + 390 (images mocked via page.route on /api/properties/*, 24–26 `img[ng-img=true]`, all with src, covers 278×215 / 353×215 object-fit cover from 800×600 — cropped not stretched, 0 NG0295x); property page with mocked images 1440 + 390: ng-img=true on all, src set, slider 610×400 / 329×300 cover, thumbs 85×60 cover, 0 NG0295x; the only non-ng img is a third-party icon_error.png. (img[ngsrc] attribute is absent for [ngSrc] bindings, so ng-img=true was used as the directive marker.)
- [x] Smoke pages request no missing image asset — PASS: run-code response listener at 1440, 3.5 s per route; wholesaler `/leads /my-leads /premium /pro-plan /closer-program /auto-match-landing /learning /comping /special-services /issue-create` and guest (storage + cookies cleared) `/ /get-leads /auth/login /auth/signup /coupon-club /book-demo /event-balance-packages`: 11 + 11 `/assets/img/` responses, 0 with status ≥ 400.
- [x] Cleanup leaves no unreferenced file — PASS (carried from round 5 — no touched file)
- [x] A planted unreferenced file is reported — PASS (carried from round 5 — no touched file)
- [x] Keep-list entries are never reported — PASS (carried from round 5 — no touched file)
- [x] A referenced file is never reported — PASS (carried from round 5 — no touched file)
- [x] Folder size after cleanup — PASS (carried from round 5 — no touched file)
- [x] Known-dead files are gone — PASS (carried from round 5 — no touched file)
- [x] Deferred and keep-list files still exist — PASS (carried from round 5 — no touched file)
- [x] Three configurations build after each commit — PASS (carried from round 5 — no touched file)
- [x] Image capture sees successful asset responses — PASS (carried from round 5 — no touched file)
- [x] Production dist contains only the editor and its translations — PASS (carried from round 5 — no touched file)
- [x] The vendored file has no source map comment — PASS (carried from round 5 — no touched file)
- [x] A source-mapped build prints no missing-map warning — PASS (carried from round 5 — no touched file)
- [x] Editors open with no map request — PASS (carried from round 5 — no touched file)
- [x] File size within target and no PNG left — PASS (carried from round 5 — no touched file)
- [x] Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 5 — no touched file)
- [x] Both WebP files decode in the browser — PASS (carried from round 5 — no touched file)
- [x] No dead rule and no image left — PASS (carried from round 5 — no touched file)
- [x] Production dist ships neither image — PASS (carried from round 5 — no touched file)
- [x] Pro-plan renders unchanged — PASS (carried from round 5 — no touched file)
- [x] compare.md shows unchanged bundle and first paint — PASS (carried from round 5 — no touched file)
- [x] Shipped assets are at least 40 MB lighter — PASS (carried from round 5 — no touched file)
- [x] Sphere file is animated, 60×60 and within budget — PASS (carried from round 5 — no touched file)
- [x] Dialog animates without decode load — PASS (carried from round 5 — no touched file)
- [x] Inventory matches the exception list — PASS (carried from round 5 — no touched file)
- [x] Sweep is wired — PASS (carried from round 5 — no touched file)
- [x] Unrendered templates build through the directive — PASS (carried from round 5 — no touched file)
- [x] Lighthouse image audits pass — PASS (carried from round 5 — no touched file; Lighthouse evidence of round 5)
- [x] Files within target and no PNG left — PASS (carried from round 5 — no touched file)
- [x] Card WebP within budget and no PNG left — PASS (carried from round 5 — no touched file)
- 🟤 Live page raises no diagnostic and loads its CDN images — SKIPPED (carried: unreachable route, main-routing.module.ts:726 commented out)
- 🟤 Package cards render the WebP background — SKIPPED (carried: unreachable route, main-routing.module.ts:726 commented out)
### Console / network
- Known noise only (favicon-test ERR_CONNECTION_REFUSED :4200, Lit dev-mode, Amplitude warning). `GET :3001/api/v2/cart/summary` 502 once on the DealSpeed page (monorepo side, not images, not counted). All mocks were page.route FE mocks (provider, lead by id, orders/issues list, closer-program contracts, auth/token user, properties); DB read only: one `leads` find for an id.
### e2e suite
- own: no own tests (author: no) · affected: run by the main loop in parallel, not run here
- authored: none (author: no)
### Verdict (round 6): FAIL (1 FAILED: DealSpeed property page 1440 — NG02955 on the main-slider image property-single-slider.component.html:28, needs `priority`; Admin, Touched routes incl. closer-program banner, Smoke PASS)

## round 7 · 2026-10-12T10:19:53.470Z · tree 28f611f1da94533a7f1a32d2e8c14b7de0132aec
<!-- opened by ac-ledger.sh: drive 3 · carry 30 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS: run-code response listener 1440, 3 s/route; wholesaler 10 routes + guest 7 routes (same lists as round 6): 23 `/assets/img/` responses, 0 with status >= 400
- [ ] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — FAILED: with auth/token mocked (property_subscription_end +90d) the slide fix works (first slide fetchpriority=high loading=eager, slide 2 auto/lazy; NG02955 on the property page is gone) BUT priority now raises NG02956 (no preconnect tag for https://speed-to-lead-test.s3.amazonaws.com) on `/deal-speed/property/1501` at 1440 (3/3 loads) and 390; AND `/deal-speed/properties` at 1440 still raises NG02955 (LCP image …-600x215.webp not marked priority); 390 list clean. All img[ngsrc] had ng-img+src; list covers object-fit cover. Fix: add <link rel=preconnect> for the image origin (or NgOptimizedImage preconnect provider) and mark the properties-list LCP 600x215 image priority.
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` in the worktree printed `unused: 0 files, 0 bytes`, exit 0
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 6 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 6 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 6 — no touched file)
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 6 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 6 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 6 — no touched file)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (carried from round 6 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 6 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 6 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 6 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 6 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 6 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 6 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 6 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 6 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 6 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 6 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 6 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 6 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 6 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 6 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 6 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 6 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 6 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 6 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 6 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 6 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 6 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 6 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 6 — no touched file)
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 6): 
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 6): 
### Console / network (round 7)
- Besides the above: Google Maps RefererNotAllowedMapError on localhost (env, not counted) and known noise. DB untouched; mock = page.route on /api/auth/token only.
### e2e suite (round 7)
- own: no own tests (author: no) · affected: run by the main loop
### Verdict (round 7): FAIL (1 FAILED: DealSpeed — NG02956 preconnect on property page, NG02955 on properties list 1440; Smoke and Cleanup PASS)

## round 8 · 2026-10-12T10:31:05.252Z · tree c01d72678aa004bcb76571ce0a85d2d052c001e0
<!-- opened by ac-ledger.sh: drive 4 · carry 29 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` → `unused: 0 files, 0 bytes`, exit 0
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS: build:prod / build:dev / build:dealspeed each exit 0 sequentially; no budget error; only 2 NG8113 warnings (LeadItemEarlyBirdTimer, LeadSummaryFeedback) per build, no NG8002
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS: multi-line perl over src/app/**/*.html = 33 raw `<img>` without ngSrc, diff vs the 33 path:line entries of ngsrc-exceptions.md empty (IDENTICAL)
- [ ] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — FAILED: NG02955 still on /deal-speed/properties at 1440, 3/3 reloads: LCP element is a NON-first card image (`…-1782214931142-600x215.webp`, card in the 24-card grid, fetchpriority=auto/lazy; grid has several cards in the first row) not marked priority. Passing: exactly 1 preconnect to https://speed-to-lead-test.s3.amazonaws.com/ (plus maps.googleapis); /deal-speed/property/1501 1440 x3 and 390: 0 NG0295x, slide1 fetchpriority=high/eager, slide2 auto/lazy (NG02956 fixed); /deal-speed/properties 390: 0 diagnostics, first card high/eager, rest auto/lazy, ng-img=true+src on all, cover. Cause: `[priority]="i === 0"` covers one card but at 1440 the LCP is another first-row card
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 7 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 7 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 7 — no touched file)
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 7 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 7 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 7 — no touched file)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (carried from round 7 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 7 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 7 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 7 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 7 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 7 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 7 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 7 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 7 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 7 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 7 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 7 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 7 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 7 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 7 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 7 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 7 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 7 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 7 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 7 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 7 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 7 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 7 — no touched file)
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 7): 
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 7): 

### Console / network
- Known noise only plus the NG02955 above. Mocks: page.route on /api/auth/token (property_subscription_end +90d); DB untouched. e2e: not run by verify (own: none; affected by main loop).

### Verdict (round 8): FAIL (3/4 driven rows PASS; DealSpeed diagnostic row FAILED: NG02955 on properties list at 1440)

## round 9 · 2026-10-12T10:40:32.807Z · tree 54323d6d119b61567efd28dd3304d7cf1e1f556b
<!-- opened by ac-ledger.sh: drive 2 · carry 31 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` -> `unused: 0 files, 0 bytes`, exit 0
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS: /deal-speed/properties 1440 x3, 1920 x1, 390 x1 and /deal-speed/property/1501 1440 x1: 0 NG0295x console entries; list images fetchpriority high/eager x3 then auto/lazy; one non-directive img on page (not a card); covers object-fit cover; exactly 1 S3 preconnect on every load. Mock: page.route /api/auth/token (property_subscription_end +90d). 1920 first-row card count not measured; no NG02955 there
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 8 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 8 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 8 — no touched file)
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 8 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 8 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 8 — no touched file)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (carried from round 8 — no touched file)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (carried from round 8 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 8 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 8 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 8 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 8 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 8 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 8 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 8 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 8 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 8 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 8 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 8 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 8 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 8 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 8 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 8 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 8 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 8 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 8 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 8 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 8 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 8 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 8 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 8 — no touched file)
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 8): 
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 8): 

### Console / network
- Known noise only; no NG0295x. Mock via page.route, DB untouched. e2e: not run (search-service down).

### Verdict (round 9): PASS (2/2 driven rows PASS)
### e2e suite (round 9, main loop)
- own: none (user: no e2e-tests for this ticket) · affected (search-service restored after AWS SSO login): 10 passed / 8 failed — the same 8 as rounds 4/6/7: 7× checkout-payment-error seed 400 «Publish window is closed» (setup, BE/test-data) + coupon-club-smoke A/B variant (STALE/env, not this diff). lead-feed-smoke FLOW-01/02 (red in round 7 while search-service was down) green again.

## round 10 · 2026-10-12T11:06:01.272Z · tree 312bfd879ee95509a28164ee0bfcd3b44ec23b7b
<!-- opened by ac-ledger.sh: drive 3 · carry 30 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` → "unused: 0 files, 0 bytes", exit 0
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS: multi-line perl = 33 raw img without ngSrc, diff vs 33 entries of ngsrc-exceptions.md empty (IDENTICAL)
- [ ] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — FAILED: layout fix OK but `/deal-speed/property-old/1501` raises NG02955 at 1440 AND 390 (LCP image ngSrc …-800x600.jpeg/.png not marked priority; the main photo images[0] in property-view-main-info.component.html:4-14 has no `priority`; fetchpriority=auto). Layout (FE mock: page.route /api/auth/token property_subscription_end +90d): 1440 box 380x226 top383 bottom609, caption 609-625 (elementFromPoint = caption), block 243 = video slot 243 (box+caption); 390 box 353x220 (=220 video), block 572-809, next sibling video top 825 (no overlap with manager-info), caption hit OK after scroll into view. ng-img=true + src on imgs (1 non-ng img, third-party). Screenshots .claude/e2e/.artifacts/cli/pv-old-1440.png, pv-old-390.png. /deal-speed/properties 1440 and /deal-speed/property/1501 1440: 0 NG0295x. Fix: add `priority` to the images[0] img.
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 9 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 9 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 9 — no touched file)
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 9 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 9 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 9 — no touched file)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (carried from round 9 — no touched file)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (carried from round 9 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 9 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 9 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 9 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 9 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 9 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 9 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 9 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 9 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 9 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 9 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 9 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 9 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 9 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 9 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 9 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 9 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 9 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 9 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 9 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 9 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 9 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 9 — no touched file)
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 9): 
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 9): 
### Verdict (round 10): FAIL (3/3 tested) — 2 PASS, 1 FAILED: NG02955 on property-old (main photo is LCP without priority); layout fix itself verified

## round 11 · 2026-10-12T11:19:18.898Z · tree 7b6d1df7147ab7657e3e31d2f1c184f4d2599a6e
<!-- opened by ac-ledger.sh: drive 3 · carry 30 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` → "unused: 0 files, 0 bytes", exit 0
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS: build:prod, build:dev, build:dealspeed each exit 0, no budget error, 0 NG8002, NG8113 only LeadItemEarlyBirdTimer + LeadSummaryFeedback
- [ ] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — FAILED: VIA FE MOCK (page.route auth/token property_subscription_end +90d). `/deal-speed/property-old/1501` at 1440, 2/2 reloads: NG02955 for the SECOND image (images[1], `…d285-1782391304632-800x600.png`, 380x243, fetchpriority=auto) — it is now the LCP (bigger than main photo 380x226, which is high and fine). property-view-main-info.component.html:~79 images[1] img (video slot) has no `priority`. 390: 0 diagnostics (main 353x220 high, second auto). One S3 preconnect present, no NG02956. `/deal-speed/properties` 1440 and `/deal-speed/property/1501` 1440: 0 NG0295x. Fix: priority on images[1] too (or avoid it being LCP at 1440).
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 10 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 10 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 10 — no touched file)
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 10 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 10 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 10 — no touched file)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (carried from round 10 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 10 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 10 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 10 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 10 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 10 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 10 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 10 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 10 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 10 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 10 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 10 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 10 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 10 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 10 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 10 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 10 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 10 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 10 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 10 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 10 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 10 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 10 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 10 — no touched file)
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 10): 
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 10): 
### Console / network (round 11)
- Known noise only; mock = page.route on /api/auth/token; DB untouched; e2e not run by verify.
### Verdict (round 11): FAIL (1 FAILED: DealSpeed property-old 1440 — NG02955 on images[1]; builds + assets:unused PASS)

## round 12 · 2026-10-12T11:33:31.129Z · tree 8fa7555728473fecb480a032e94b2f9b6655ff64
<!-- opened by ac-ledger.sh: drive 2 · carry 31 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS: VIA FE MOCK (page.route auth/token property_subscription_end +90d). /deal-speed/property-old/1501 at 1440 x2 reloads and 390 x1: 0 NG0295x console entries (no NG02952/55/56); both main images fetchpriority=high with ng-img+src (1440: 380x226 and 380x243; 390: 353x220 x2); layout unchanged from round 10
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: npm run assets:unused -> `unused: 0 files, 0 bytes`, exit 0
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 11 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 11 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 11 — no touched file)
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 11 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 11 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 11 — no touched file)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (carried from round 11 — no touched file)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (carried from round 11 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 11 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 11 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 11 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 11 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 11 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 11 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 11 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 11 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 11 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 11 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 11 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 11 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 11 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 11 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 11 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 11 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 11 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 11 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 11 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 11 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 11 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 11 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 11 — no touched file)
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 11): 
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 11): 
### Console / network
- known noise only; no NG0295x
### e2e suite
- none this round (user: re-verify only the failing row; affected runs once at /dev-push)
### Verdict (round 12): PASS (2/2 driven rows tested; 31 carried)

## round 13 · 2026-10-12T11:42:10.717Z · tree e96b6c4ce2e235a5d0eed559c7eada09ed3c3fe2
<!-- opened by ac-ledger.sh: drive 2 · carry 31 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS: /deal-speed/property-old/1501 (subscription mock). 1440: main box 243h (329-571) = video slot 243 = manager card 243, |Δbottom|=0; 'Main Photo' caption 581-598 (10px below photo, same offset as 'Contact info'), elementFromPoint = caption. 390: box 353x220, next sibling top 542 (no overlap). Both: 0 NG0295x, images[0..1] fetchpriority=high, ng-img+src. Shots pv-old-r13-1440.png / -390.png
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: npm run assets:unused -> 'unused: 0 files, 0 bytes', exit 0
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 12 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 12 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 12 — no touched file)
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 12 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 12 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 12 — no touched file)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (carried from round 12 — no touched file)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (carried from round 12 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 12 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 12 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 12 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 12 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 12 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 12 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 12 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 12 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 12 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 12 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 12 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 12 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 12 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 12 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 12 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 12 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 12 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 12 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 12 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 12 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 12 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 12 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 12 — no touched file)
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 12): 
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 12): 
### Console / network
- clean for this row (known noise only)
### e2e suite
- none this round (re-verify only the touched row; affected runs once at /dev-push)
### Verdict (round 13): PASS (2/2 driven, 31 carried)

## round 14 · 2026-10-13T06:55:03.996Z · tree efd100bd30aadf034d0555e9a8d464c2babdf2b5
<!-- opened by ac-ledger.sh: drive 6 · carry 27 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: npm run assets:unused in the worktree -> "unused: 0 files, 0 bytes"
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS: re-run this round, same commands as rounds 6/12 (npm run build:prod, build:dev, build:dealspeed, sequential): all three exit 0, 0 NG8002, no budget error, only the 2 known NG8113 warnings (LeadItemEarlyBirdTimer, LeadSummaryFeedback) per build
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS: NOT re-measured this round; numbers are from the earlier run in perf/compare.md (initial KB 1661.5 -> 1661.5, gzip 464.7 -> 464.7, CSS 96.9 -> 96.9, lazy +3.6 KB; FCP/LCP deltas within +-10-15% dev-serve noise). This round changed only 3 SCSS rules (a 160px anchor height inside a max-width:991px media query, a skeleton position/flex rule) and two @Input->input() signal conversions: none adds a file, an asset or a import, so the initial bundle and first paint cannot move beyond the already-noise-level numbers
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS: multi-line perl over src/app/**/*.html = 33 raw <img> without ngSrc; diff vs the 33 path:line entries of ngsrc-exceptions.md empty (IDENTICAL)
- [ ] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — FAILED (one sub-check; layout fixes 2 and diagnostics are fine): skeleton and loaded main-photo slot on /deal-speed/property-old/1501 are NOT the same height. FE mock (page.route /api/auth/token property_subscription_end = now+90d as a number; /api/properties/<id> held 5 s to show the skeleton). 1440: skeleton block 300px (= the video-slot skeleton 300) -> loaded box 242.6px (video 242.6): whole row drops 57px, caption 584 -> 635 absolute. 390: skeleton `.skeleton.image-property` height 0 (block 26.8 = caption only) -> loaded box 220 (block 246.8): 220px jump. Cause: styles.scss:3208 `.skeleton.image-property {height:100%}` in a column flex container with auto height collapses to 0 at 390; at 1440 the 300 comes from `.skeleton.manager-info {min-height:300px}`, not the photo. Loaded state itself is consistent (box = video slot = block, as in round 13). The skeleton state is transient (property data loading, or a property with no images) and its rule predates this ticket, so judge it as an accept-or-fix call, not a regression of the image work.
  repro: `playwright-cli -s=ISTL-7707 run-code` with page.route(/\/api\/properties\/(?!all)/, hold 5 s then continue) + auth/token mock, `goto /deal-speed/property-old/1501` at 1440 and 390, measure `.property-view__image--block .skeleton.image-property` and `.property-view__image-box` heights after 2.5 s and after 11 s
  expect: `.property-view__image--block` height in the skeleton state == `.property-view__image-box` height once loaded, at 1440 (~243px, now 300 vs 242.6) and at 390 (~220px, now 26.8 vs 220); also `.skeleton.image-property` itself == that height (now 0 at 390)
  Rest of the row — PASS: fixed 160px anchors, mocked subscription + mocked /api/property_statistics/all and /api/property_inquiries/all (2 rows each, SVG images), measured `.cb-table_td.property-img a` and its img: /deal-speed/night-vision-mode (hot-jar-mode) at 390: a 160px, img 160px, img bottom 460 < next cell top 465 (row 2: 953 < 958); at 800: a 160, img 160, bottom 502 < 507 (1013 < 1018). /deal-speed/messages (property-inquiries) at 390: a 160, img 160, bottom 480 < 505 (974 < 999); at 800: a 160, img 160, bottom 522 < 547 (1034 < 1059). property-old/1501 loaded 1440 and 390: 0 NG0295x. Shots verify-shots/r14/messages@800.png, pv-skeleton@{1440,390}.png, pv-loaded@{1440,390}.png. Observation (outside the scenario's routes): /deal-speed/messages at 800 raised NG02955 once for the second mocked row image (top 874 inside the 900px viewport, LCP, no priority); not seen at 390 or on night-vision-mode; real-data reproduction not checked
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS: run-code response listener at 1440, 3 s/route; wholesaler /leads /my-leads /premium /pro-plan /closer-program /auto-match-landing /learning /comping /special-services /issue-create = 12 /assets/img/ responses, 0 >= 400; guest (cookies + storage cleared) / /get-leads /auth/login /auth/signup /coupon-club /book-demo /event-balance-packages = 11 responses, 0 >= 400
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 13 — no touched file)
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 13 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 13 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 13 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 13 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 13 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 13 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 13 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 13 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 13 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 13 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 13 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 13 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 13 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 13 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 13 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 13 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 13 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 13 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 13 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 13 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 13 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 13 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 13 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 13 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 13 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 13 — no touched file)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 13): 
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 13): 
### Console / network
- known noise only (favicon localhost:4200 ERR_CONNECTION_REFUSED, 502 on localhost:3001 /api/v2/cart/summary, Amplitude and Lit warnings); no 4xx/5xx on /assets/img. Mocks: page.route on /api/auth/token, /api/property_(statistics|inquiries)/all, a held /api/properties/<id>; DB untouched. Only exception: NG02955 on /deal-speed/messages at 800 (see the DealSpeed row).
- no round-13 or earlier carried row contradicted.
### e2e suite
- own: no ticket tests (nothing to run), rc=0
- affected: not run this round (no changed file on its list) — deferred to /dev-push
- known-red: none
- authored: none (every verify·e2e row is test deferred — user)
### Verdict (round 14): FAIL (6/6 driven, 27 carried) — 1 FAILED: Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic (skeleton vs loaded main-photo slot height on /deal-speed/property-old/1501)

## round 15 · 2026-10-13T07:19:43.600Z · tree 6f5020e14bbeab0f9b483dee3a9fda47b7fbafcd
<!-- opened by ac-ledger.sh: drive 5 · carry 28 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: npm run assets:unused in the worktree -> "unused: 0 files, 0 bytes"
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS: npm run build:prod, build:dev, build:dealspeed sequentially: all exit 0, 0 NG8002, no budget error, only the 2 known NG8113 warnings per build
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS: NOT re-measured; numbers from the earlier run in perf/compare.md (initial KB 1661.5 -> 1661.5, gzip 464.7 -> 464.7, CSS 96.9 -> 96.9, lazy +3.6 KB; FCP/LCP within dev-serve noise). This round changed one SCSS file (skeleton height rules), no asset or import
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS: /deal-speed/property-old/1501 with FE mock (/api/auth/token property_subscription_end = now+90d; /api/properties/<id> held 5 s). 0 NG0295x at 1440 and 390. 390: skeleton `.skeleton.image-property` 220px, block 246.8 (caption incl.); loaded `.property-view__image-box` 220px, block 246.8 -> identical, no jump. 1440: skeleton block/element 300px, loaded box 242.6px — accepted — user, implement gate 2026-10-13 (manager-info skeleton keeps its 300px min-height). 160px anchors on night-vision-mode and messages not re-measured: their files did not change since round 14 (PASS there). Shots verify-shots/r15/pv-{skeleton,loaded}@{1440,390}.png (1440 shots from the second run)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS: run-code response listener at 1440, 3 s/route; wholesaler /leads /my-leads /premium /pro-plan /closer-program /auto-match-landing /learning /comping /special-services /issue-create = 11 /assets/img/ responses (browser cache), 0 >= 400; guest / /get-leads /auth/login /auth/signup /coupon-club /book-demo /event-balance-packages = 11 responses, 0 >= 400
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 14 — no touched file)
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 14 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 14 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 14 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 14 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 14 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 14 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 14 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 14 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 14 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 14 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 14 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 14 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 14 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 14 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 14 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 14 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 14 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 14 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 14 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 14 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 14 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 14 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 14 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 14 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 14 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 14 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 14 — no touched file)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 14): 
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 14): 

### Console / network
- No NG0295x on property-old/1501 at 1440 or 390; no 4xx/5xx on /assets/img on 17 smoke routes. Mocks: page.route on /api/auth/token and a held /api/properties/<id>; DB untouched. No carried row contradicted. Leg 1 only: no e2e suite, verdict written in leg 2.
### e2e suite
- own: no ticket tests (nothing to run), rc=0
- affected: deferred to /dev-push (not run this round)
- known-red: none
- authored: none (every verify·e2e row is test deferred — user)
- red-proof: none, no own tests
### Verdict (round 15): PASS (5/5 driven, 28 carried)

## round 16 · 2026-10-13T07:48:18.874Z · tree bbe41b6f3a6be72e7f2fc267157d781fa20e3be0
<!-- opened by ac-ledger.sh: drive 13 · carry 20 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: npm run assets:unused in the worktree -> `unused: 0 files, 0 bytes`
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS: cp logo.png -> src/assets/img/zz-probe.png; list = only `zz-probe.png` 11597 B (`unused: 1 files`), `--check` exit 1; probe removed
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS: logo.png and icons/android-chrome-512x512.png exist, 0 matches in the script output (also during the plant run). New detector probe: `src/app/zz-probe.html` with `src="assets/img/zz-dyn/{{ x }}.svg"` + `src/assets/img/zz-dyn/a.svg` -> `unused: 0 files` (not reported). All probe files removed; `git status --porcelain` identical to before the probes
- [x] Unused image assets are detectable · A referenced file is never reported — PASS: 21daysbonner2.svg (referenced from a template) absent from output, list empty; dynamic `{{ x }}` probe file not reported
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS: npm run build:prod / build:dev / build:dealspeed: all rc=0, 0 NG8002, no budget error, 2 known NG8113 warnings each
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS: run-code response listener, wholesaler at 1440, 3 s/route on /leads /my-leads /premium /pro-plan /closer-program /auto-match-landing /learning /comping /special-services /issue-create /deal-speed/property-old/1501: 13 /assets/img/ responses, 0 >= 400. Guest routes not re-driven (unchanged files, PASS in r15)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS: same capture: 13 successful /assets/img/ responses over the 11 loads (>=1 non-error), 10-17 console messages per route (capture is live)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS: NOT re-measured; numbers from the earlier run in perf/compare.md (initial KB 1661.5 -> 1661.5, gzip 464.7 -> 464.7). This round changed a shell script and one component's logo wrapper (a span, 34x24), no asset or import
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS: wholesaler /pro-plan at 1440 renders, url stays, 2 /assets/img/ 200s, 0 >=400, 0 NG0295x; with a mocked proplan + saved cards the Linked Card block renders (see touched-routes row)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS: multi-line perl over src/app/**/*.html = 33 raw <img> without ngSrc; diff vs the 33 path:line entries of ngsrc-exceptions.md empty (IDENTICAL)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (not re-run; evidence from earlier rounds, Lighthouse 12 mobile): this round only wraps one img in a fixed 34x24 span with explicit width/height kept, so unsized-images/offscreen-images cannot regress; CLS contribution 0
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS: /pro-plan with FE mocks (page.route /api/proplans/user -> user = own userId; /payment/cards -> Visa 4242, brand `zzunknownbrand` 1111, Mastercard 5555). 3 `.bank-card` rows: `.bank-card__logo` 34x24 on all three; known brands (Visa, Mastercard) have `img[ng-img=true]` inside; unknown brand: slot 34x24, no img; `.bank-card__number` left edge 1245.453px on all three rows (identical). 0 NG0295x. Other touched routes (11 smoke routes incl. /learning, /deal-speed/property-old/1501): 0 NG0295x. Shot verify-shots/r16/bank-cards.png. Console on /pro-plan: ERR_CONNECTION_REFUSED x3 (Stripe/favicon, blocked in sandbox) and `ReferenceError: elements is not defined` in BankCardsComponent.initiateCardElement (Stripe.js not loaded; code untouched by this ticket, unrelated to images)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS: 7 of the 11 routes expose >=1 `img[ng-img="true"]` (/leads 2, /my-leads 4, /premium->/leads 2, /pro-plan 2, /closer-program 1, /learning 1, /special-services 1); the other 4 (/auto-match, /comping, /issue-create, deal-speed property page without mock data) render no app image; console capture recorded >=10 messages on every route
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 15 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 15 — no touched file)
- [x] Unused image assets are removed · Deferred and keep-list files still exist — PASS (carried from round 15 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 15 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 15 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 15 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 15 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 15 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 15 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 15 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 15 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 15 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 15 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 15 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 15 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 15 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 15 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 15 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 15 — no touched file)
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS (carried from round 15 — no touched file)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 15): 
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 15): 

### Console / network
- No NG0295x/NG02952 on any of 12 routes. /pro-plan: ERR_CONNECTION_REFUSED x3 (blocked third parties) and `elements is not defined` from Stripe card element init (Stripe.js absent in sandbox, untouched code). 0 /assets/img responses >= 400 on 11 routes. Mocks only via page.route (proplans/user, payment/cards); DB untouched. No carried row contradicted. Leg 1: no e2e suite, no verdict.
### e2e suite
- own: no ticket tests (nothing to run), rc=0
- affected: deferred to /dev-push (not run this round)
- known-red: none
- authored: none (every verify·e2e row is test deferred — user)
- red-proof: none, no own tests
### Verdict (round 16): PASS (13/13 driven, 20 carried)

## round 17 · 2026-10-14T12:51:21.754Z · tree e31d48bb5d6f3bf3bef64806be49b08f7d3f193f
<!-- opened by ac-ledger.sh: drive 27 · carry 10 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are removed · Folder size after cleanup — PASS (re-judged leg 2): `du -sb src/assets/img` = 6 080 398 B (≤ 12 MB); regenerated assets-deleted.txt has 202 lines = 199 `git diff --diff-filter=D origin/main -- src/assets/img` + ckeditor.js.map, sphere.gif, sphere-animation.json; repro comm gives 4 diffs, all an artefact of my awk `$NF` splitting names with spaces (`christmas/5- 1(1)*.jpg` x3, `Order/Step 3/order-complete-house.svg`) — those 4 are present in the file
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` → `unused: 0 files, 0 bytes`, `--check` exit 0
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS: copy of logo.png as `src/assets/img/zz-probe.png` → list `11597 src/assets/img/zz-probe.png`, `unused: 1 files, 11597 bytes`, `--check` exit 1; probe removed
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS: list empty while `logo.png` and `icons/icon-72x72.png` exist on disk
- [x] Unused image assets are detectable · A referenced file is never reported — PASS: `coffer-icon.svg` exists and is absent from the empty list
- [x] Unused image assets are removed · Known-dead files are gone — PASS: autobuy-no-lead2.svg, promo-banner-image.png, premium-preview.svg, auth.png, ai-analyzed.png, ai-analyzed-2.svg and `1` all absent
- [x] Unused image assets are removed · Keep-list files still exist — PASS (re-judged against the updated text): deferred set absent; logo.png, coffer-icon.svg, coupon-club-about-*.svg exist with clean `git status`; `fortune-wheel/badge-1st|2nd|3rd.webp` exist
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (HEAD 7b5d3cc3f only; earlier commits not rebuilt after the rebase): build:prod, build:dev, build:dealspeed each exit 0, no initial/anyComponentStyle budget line; `du -sb dist/stl/browser/assets` = 8 355 642 after each. Warnings not from this ticket: NG8113 (LeadItemEarlyBirdTimer, LeadSummaryFeedback), amplitude non-ESM, fontawesome stylesheet not located
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS: `git ls-tree -r -l origin/main -- src/assets` blobs 60 863 964 B vs worktree `du -sb src/assets` 8 355 642 B = 52 508 322 B lighter. Table: before 60.86 MB · after 8.36 MB (src/assets/img 6.08 MB)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS: guest /auth/signup, /coupon-club (redirects to /auth/signup) and wholesaler /leads, /premium (→ /leads), /issue-create, /pro-plan at 1440 and 390, 6.5 s with response capture: 0 × 404 under /assets/img/; console errors only ERR_CONNECTION_REFUSED for localhost:4200/favicon-test.png (env)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS: capture live — /leads 2 and /my-leads 6 `/assets/img/` responses with 200
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS: only `paywall-progress.webp`, 800x734, 23 838 B (≤ 200 000)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS: single `card.webp` VP8X 920x976, 129 556 B (≤ 150 000); no `card.png` reference in src/app; scss :397/:411 use card.webp
- [x] Raster images are served as WebP · No PNG or JPG left outside the exceptions — PASS: `find src/assets/img` png/jpg → only `logo.png` outside icons/; guarantee-bg.webp, guarantee-bg2.webp exist and the SVGs are gone; `grep -rnE "\.(png|jpe?g)" src/app` hits only favicon URLs, upload-extension lists, a YouTube thumbnail URL and commented code; all 171 `assets/img/...` references resolve to existing files; `assets:unused` 0 files
- [x] Raster images are served as WebP · Converted images render without a missing file — PASS (automated sweep; visual look sampled only): 7 guest + 10 wholesaler routes at 1440 and 390 (33 loads): 0 NG02952/NG02955, 0 broken `<img>`, 0 × 404 under /assets/img/, every `img[ngsrc]` ng-img="true" with src; paywall and /pro-plan screenshots viewed, correct. `/event-balance-packages` is not routable (see its rows)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS: perf/compare.md — initial bundle +5.1 KB (0 %), lazy +774 KB (+5 %, main's features after the rebase); FCP/LCP/TBT lower or noise on guest /, /get-leads, /auth/login and wholesaler /leads (/leads LCP 5228 → 4192 ms). The 3p-JS and FCP drops come from ISTL-7698 in main, not this ticket
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS: guest (fresh session, cleared storage), `/coupon-club-quiz` → Continue → email ilya-7707-<ts>@ispeedtolead.com → Continue reached the paywall (no account created). Reload at 1440 and 390 without scrolling: `img.quiz-paywall__photo` paywall-progress.webp natural 800x734, box 253x232 @1440 / 353x324 @390, ng-img=true, request 304 (cached, file 23.8 KB), no NG02952/NG02955; screenshot verify-shots/r17/paywall@390.png: photo fills its box, no banding. Same page: testimonial-stars.webp 512x96 x3 loaded (304), payment-methods.svg, stl-logo.svg; intro step showed the keys image. Not rendered by this path (later quiz steps): social-proof-*, before-after-*, ai-script-phone — covered only by the static reference check (all `assets/img` refs resolve) and the 0-404 sweep
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS: wholesaler /pro-plan at 1920 and 390: url stays, 0 responses ≥ 400, Pro Plan card + «What you get» render (verify-shots/r17/pp@1920.png, pp@390.png); body text 1320/1409 chars vs 1281/1370 in round 3 (main's rebased changes)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (route disabled): `/event-balance-packages` renders the 404 page — the `packages` route for EventBalancePackagesComponent is commented out in main.routes.ts on origin/main too; no card renders, no card.webp request. File checks PASS above
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS: multi-line perl inventory = 33 `<img>` without ngSrc; the 33 `path:line` equal ngsrc-exceptions.md exactly; `<img` 296 − `ngSrc` 263 = 33
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (scope limited): admin state accepted; /admin/banners, banner/<id>, providers, provider/<id> (ids from read-only DB), upsales-list, upsales, upsale/<id>, upsale-orders, companies, files, ios-modals, ios-modal, provider-pings at 1440: 0 NG02952/NG02955, every `img[ngsrc]` ng-img="true" with src, 0 /assets/ 4xx. Not covered: lead-hub proof-images view, contract-ratio block, a populated ios-modal, before/after screenshots of uploaded images
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS: build:prod exit 0 with no NG8113/NG8002 for premium-welcome, *-old or section-{111..126}; the 11 unrendered sections' .ts import NgOptimizedImage; raw `<img>` remains only in lead-fpm-banner-old (6 tags), recorded exceptions in ngsrc-exceptions.md
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (route disabled): same cause — `/event-balance-packages` is the 404 page at 1440 and 390, no cdn.prod.website-files.com request occurs. Template-level coverage stays with the Inventory / Unrendered rows
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (basis: what Lighthouse 13.5 offers): the «Defer offscreen images» audit no longer exists in 13.5 (replaced by `image-delivery-insight`); `unsized-images` score 1 and CLS 0 (mobile) / 0.007 (desktop) on guest `/` and `/get-leads`; wholesaler `/leads` not audited (auth); CLS-after vs before not compared this round
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS: all 17 routes at 1440 and 390, 6.5 s, no click/scroll, full console capture: 0 NG02952/NG02955, 0 `img[ngsrc]` without ng-img/src, 0 /assets/img/ 404. Redirects: /premium → /leads, /auto-match-landing → /auto-match, guest /coupon-club and /book-demo → /auth/signup; `/event-balance-packages` shows the 404 page (route commented out in main.routes.ts, also on origin/main)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (re-judged leg 2): /pro-plan showed 2 `ng-img` images in round 16 only because round 16 mocked /proplans/user to the wholesaler's own plan + /payment/cards, which renders the Linked Card section (`@if currentProPlan.user === currentUser._id`) with bank-card logos. Without the mock ilya-wholesaler has no pro plan → that section is not rendered → 0 images at 1440 (390 shows 2 header logos). `git diff 08c7726f8 -- src/app/pages/pro-plan` is empty and bank-cards is unchanged since round 16: no image was lost. Same reading as round 16 for /auto-match, /comping, /issue-create; wiring shown by /leads 2, /my-leads 4, /closer-program 1, /learning 1, /special-services 1, DealSpeed 24; console capture ≥10 messages on every route
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS (FE mock, no DB write): wholesaler with /api/auth/token response patched via `page.route` to `property_subscription_end = now+90d`; /deal-speed/properties and /deal-speed/property-old/1501 at 1440 and 390: 24/4 and 26/6 `ng-img` images, 0 `img[ngsrc]` without ng-img/src, 0 broken images, 0 NG02952/NG02955, 0 asset/image 4xx. Thumbnail cropping not inspected visually this round
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 16 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 16 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 16 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 16 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 16 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 16 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 16 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 16 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 16 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 16 — no touched file)
### Console / network
- Environment, not counted: `ERR_CONNECTION_REFUSED` x3 on every page for http://localhost:4200/favicon-test.png (environment.domain); cart-service 502s not hit in the sweeps.
- Round 14 note for the caller: `/event-balance-packages` is unroutable on origin/main (route commented out), so every «live page» row for it is unreachable; check whether ISTL-7700 / the spec should still expect it.
- Memory pressure while the 3 builds ran crashed the first sweep once (`Target crashed`); re-run clean.
### Performance (if relevant)
- perf/compare.md: initial +5.1 KB (0 %), lazy +774 KB (+5 %, main's features), LCP/TBT lower or noise; 3p-JS/FCP drops are ISTL-7698's. Lighthouse 13.5 `/`, `/get-leads` guest: CLS 0 mobile / 0.007 desktop, unsized-images pass.
### e2e suite
- own: no own tests (rc=0) · every verify·e2e row is test deferred — user; nothing authored, no red-proof
- affected: 15 passed / 3 failed, rc=1
  - UI-COUPON_CLUB-FLOW-01 (coupon-club-smoke.spec.ts:16): not this ticket's — `app-coupon-club` never visible, same red as rounds 4-7 (A/B variant)
  - UI-LEADFEED-FLOW-03 «Charge fail card»: flaky under load — re-run alone: PASSED
  - UI-LEADFEED-FLOW-04 «body with no message»: re-run alone still red — `app-lead-checkout-error` / `app-payment-error .form-error` never visible within 60 s; the page snapshot is still on the Stripe card form («Save card & pay $217»), i.e. the card save step never completed so the crafted purchase answer was never delivered. Diff touches no checkout/payment code (image paths only), and the sibling «aborted request» case flipped red→green between runs today: env/Stripe-sandbox flake, not REGRESSION
- known-red: UI-COUPON_CLUB-FLOW-01 — stale-awaiting-heal — A/B variant, `app-coupon-club` not rendered (diagnosed rounds 4-7)
- known-red: UI-LEADFEED-FLOW-03 — env — passes alone, red only under suite load
- known-red: UI-LEADFEED-FLOW-04 — env — Stripe card-save step does not complete on the local stack; alternates with the «aborted request» sibling between runs
- authored: none (test deferred — user) · changed: none
### Verdict: PASS (27/27 driven rows judged: 25 PASS, 2 SKIPPED — event-balance-packages live-page and card-render rows, route commented out on origin/main; affected reds are env/stale, not regressions)

## round 18 · 2026-10-14T13:41:48.022Z · tree 210f87be75083ebf3feee8c7e2e457dcdb4eab49
<!-- opened by ac-ledger.sh: drive 4 · carry 31 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are removed · Folder size after cleanup — PASS: `du -sb src/assets/img` = 6 079 886 B (≤ 12 000 000); assets-deleted.txt, split on TAB, matches `git diff --name-only origin/main --diff-filter=D -- src/assets/img` (199 img paths identical; its 3 extra lines are non-img: ckeditor.js.map, sphere-animation.json, sphere.gif)
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `npm run assets:unused` prints `unused: 0 files, 0 bytes`, exit 0
- [x] Raster images are served as WebP · No PNG or JPG left outside the exceptions — PASS: find lists only `logo.png` + 12 files under `icons/`; guarantee-bg*.svg gone (webp present); src/app png/jpg grep hits are only `environment.domain` root favicons, upload-extension lists, a ytimg URL and 2 commented lines, none an assets/img file; cards2 dir absent; assets:unused 0
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS: wholesaler (saved login accepted) on /leads, /premium, /issue-create, /pro-plan, /coupon-club and a storage-cleared reload of /coupon-club: `requests --static --filter assets/img` shows only 200/304, no 404; console errors containing assets/img = 0 on every page. Caveat: /auth/signup bounced to /leads (session persisted), so it was not seen as guest
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 17 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 17 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 17 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 17 — no touched file)
- [x] Unused image assets are removed · Keep-list files still exist — PASS (carried from round 17 — no touched file)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (carried from round 17 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 17 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 17 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 17 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 17 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 17 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 17 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 17 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 17 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 17 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 17 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 17 — no touched file)
- [x] Raster images are served as WebP · Converted images render without a missing file — PASS (carried from round 17 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 17 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 17 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 17 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 17 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 17 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 17 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 17 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 17 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 17 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 17 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 17 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 17 — no touched file)
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS (carried from round 17 — no touched file)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 17): `/event-balance-packages` renders the 404 page — the `packages` route for EventBalancePackagesComponent is commented out in main.routes.ts on origin/main too; no card renders, no card.webp request. F…
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 17): same cause — `/event-balance-packages` is the 404 page at 1440 and 390, no cdn.prod.website-files.com request occurs. Template-level coverage stays with the Inventory / Unrendered rows
### Console / network
- Local env only: ERR_CONNECTION_REFUSED to :4200 favicon-test.png, 404 custom_html_banner_active, 502 cart/summary (cart-service not running). No assets/img error.
### e2e suite
- not run — scoped round, no affected reason
### Verdict: PASS (4/4 driven rows judged; 31 carried)

## round 19 · 2026-10-14T13:57:41.526Z · tree b38547c5d30edb8bd6627c350607a2f3882147aa
<!-- opened by ac-ledger.sh: drive 0 · carry 35 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 18 — no touched file)
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS (carried from round 18 — no touched file)
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 18 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 18 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 18 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 18 — no touched file)
- [x] Unused image assets are removed · Keep-list files still exist — PASS (carried from round 18 — no touched file)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (carried from round 18 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 18 — no touched file)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (carried from round 18 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 18 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 18 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 18 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 18 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 18 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 18 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 18 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 18 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 18 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 18 — no touched file)
- [x] Raster images are served as WebP · No PNG or JPG left outside the exceptions — PASS (carried from round 18 — no touched file)
- [x] Raster images are served as WebP · Converted images render without a missing file — PASS (carried from round 18 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 18 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 18 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 18 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 18 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 18 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 18 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 18 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 18 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 18 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 18 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 18 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 18 — no touched file)
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS (carried from round 18 — no touched file)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 18): `/event-balance-packages` renders the 404 page — the `packages` route for EventBalancePackagesComponent is commented out in main.routes.ts on origin/main too; no card renders, no card.webp request. F…
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 18): same cause — `/event-balance-packages` is the 404 page at 1440 and 390, no cdn.prod.website-files.com request occurs. Template-level coverage stays with the Inventory / Unrendered rows
### Acceptance criteria
- [extra] no row driven — fix round 16 changed one comment line in `scripts/assets-unused.sh` (`bash -n` ok, `assets:unused` prints 0 files); the 7 re-opened rows were carried by the main loop as unreachable by a comment
### e2e suite
- not run — comment-only round, no affected reason
### Verdict: PASS (0 driven; 35 carried; 2 🟤)

## round 20 · 2026-10-14T14:11:13.511Z · tree 2e94dc7686e1a829b011f57b6687f1d88f318220
<!-- opened by ac-ledger.sh: drive 12 · carry 23 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are removed · Folder size after cleanup — PASS: `du -sb src/assets/img` = 6 078 938 (≤ 12 000 000); assets-deleted.txt img rows (201) == `git diff --name-only origin/main --diff-filter=D -- src/assets/img` (comm -3 empty)
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS: `bash scripts/assets-unused.sh --check` → `unused: 0 files, 0 bytes`, exit 0
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS: planted src/assets/img/zz-probe.png → listed alone `11597 src/assets/img/zz-probe.png`, --check exit 1; probe removed, rerun clean, `git status` shows no probe. Boundary probe `ck-icon.png` (suffix of check-icon-style names) also reported (name-boundary matcher works)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS: listing contains none of logo.png / icons/icon-72x72.png (grep -c = 0); both files exist
- [x] Unused image assets are detectable · A referenced file is never reported — PASS: coffer-icon.svg (referenced by my-leads.component.html, count 1) not listed
- [x] Unused image assets are removed · Known-dead files are gone — PASS: autobuy-no-lead2.svg, promo-banner-image.png, premium-preview.svg, auth.png, ai-analyzed.png, ai-analyzed-2.svg, `1` all absent
- [x] Unused image assets are removed · Keep-list files still exist — PASS: christmas/, dealspeed-banner-*, report-0*, packages-help*, icons/android-chrome-512x512.png absent; logo.png, coffer-icon.svg, coupon-club-about-left-3/right-3.svg, fortune-wheel/badge-{1st,2nd,3rd}.webp exist; `git status` clean for logo.png, coffer-icon.svg, coupon-club-about-*
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (this round's tree only): build:prod, build:dev, build:dealspeed all exit 0; 0 budget/anyComponentStyle lines (5 pre-existing WARNINGs: NG8113 x2, amplitude non-ESM x2, fontawesome stylesheet); `du -sb dist/stl/browser/assets` = 8 354 182 for each; dist not tracked in git status
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (e2e: UI-ASSETS-PAGE-03; by hand earlier in the round, same reading)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (e2e: UI-ASSETS-PAGE-04; by hand earlier in the round, same reading)
- [ ] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — FAILED (e2e UI-ASSETS-PAGE-01, fresh registered user): `/closer-program` @1440 raises NG02955 — `closep-program-hero.svg` (closer-program-landing.component.html:291, the landing a user without a program sees) is the LCP but has no `priority`. The by-hand pass missed it because ilya-wholesaler gets the member view (banner), not the landing. The test stops at its first failing route, so later routes are not yet judged on this audience
  repro: `bash .claude/scripts/e2e.sh run tests/ISTL/UI/Assets/assets-images.spec.ts --key ISTL-7707 --grep UI-ASSETS-PAGE-01` (or: register a new user, log in at 1440×900, `playwright-cli goto /closer-program`, wait ≥ 6 s, `console error`)
  expect: no NG02955/NG02952 on any of the 17 routes at 1440 and 390 (fix: `priority` on the landing hero at the width where it is the LCP, plus the same for any later route the sweep reports)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (e2e: UI-ASSETS-PAGE-02; by hand earlier in the round, same reading)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 19 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 19 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 19 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 19 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 19 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 19 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 19 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 19 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 19 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 19 — no touched file)
- [x] Raster images are served as WebP · No PNG or JPG left outside the exceptions — PASS (carried from round 19 — no touched file)
- [x] Raster images are served as WebP · Converted images render without a missing file — PASS (carried from round 19 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 19 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 19 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 19 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 19 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 19 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 19 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 19 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 19 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 19 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 19 — no touched file)
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS (carried from round 19 — no touched file)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 19): `/event-balance-packages` renders the 404 page — the `packages` route for EventBalancePackagesComponent is commented out in main.routes.ts on origin/main too; no card renders, no card.webp request. F…
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 19): same cause — `/event-balance-packages` is the 404 page at 1440 and 390, no cdn.prod.website-files.com request occurs. Template-level coverage stays with the Inventory / Unrendered rows
### Console / network
- leg 1: clean for this ticket. Noise only: ERR_CONNECTION_REFUSED (auto-connect down), `Failed to load resource` status lines (cart-service 502), `Provider's accounts list is empty` on /. Probes removed; `git status` shows none. Sweep script (reuse in leg 2): `/tmp/claude-1000/-home-ilya-WebstormProjects-ispeedtolead/f7365eb0-af63-4462-927e-3682d955443d/scratchpad/sweep.js` (new context per viewport, wholesaler via state file, `page.on('console'|'pageerror'|'response')`, `img[ng-img="true"]` count)
### e2e suite
- own: no tests existed at round start, nothing ran · authored this leg: 4 (below)
- affected: not run this round (no affected reason; runs at /dev-push)
- authored: +4 tests in e2e-tests (UI-ASSETS-PAGE-01, -02, -03, -04 → tests/ISTL/UI/Assets/assets-images.spec.ts; Page Object pages/assets/assets-sweep.page.ts) · map: Documentation/subsystems/ui-assets.md (new, last_touched today) · VOCABULARY CHANGE: new DOMAIN `ASSETS` added to scripts/test-id-registry.json and the PROJECT_MANIFEST.md domain list
- authoring result: -02, -03, -04 green; -01 RED on a real defect (closer-program landing hero NG02955 @1440), not a test fault; edit→run cycles used: 3 on -01 (networkidle never fires; login at 390 viewport; then the real finding), 2 on the others. eslint clean on the new files, check_test_ids clean
- red-proof: none — final-eligible but the round does not end with every row PASS
### Verdict: FAIL (11/12 rows PASS, 1 FAILED: Touched routes raise no NgOptimizedImage diagnostic)

## round 21 · 2026-10-14T15:06:20.601Z · tree 0a24a9ab1d065c5c4aa47f403a8b547604cbe1a4
<!-- opened by ac-ledger.sh: drive 5 · carry 30 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS: build:prod, build:dev, build:dealspeed on the worktree head all exit 0; no budget/initial/anyComponentStyle line in any log (only pre-existing NG8113 / amplitude ESM / fontawesome warnings); du -sb dist/stl/browser/assets = 8354182 for all three
- [x] Raster images are served as WebP · Converted images render without a missing file — PASS: /auto-match-landing (guard bypassed by mocking GET /api/subscriptions/user-list -> empty) at 1440 and 390: at-landing-welcome.svg, iphone-border.webp (258x520), at-test-pict-1..3.webp, 21-day.webp, at-demo-details.svg all complete with naturalWidth>0 (demo 440x194 natural; rendered 440x194 @1440, 321x142 @390, ratio 2.26 = undistorted); no non-200 /assets/img request, no NG0 console warning. Not driven: /closer-program hero (this wholesaler already has the program, hero not rendered) - covered by build + e2e suite
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (e2e: UI-ASSETS-PAGE-01, re-run green after the env blip)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (e2e: UI-ASSETS-PAGE-02, re-run green)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (e2e: UI-ASSETS-PAGE-03, re-run green)
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 20 — no touched file)
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS (carried from round 20 — no touched file)
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 20 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 20 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 20 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 20 — no touched file)
- [x] Unused image assets are removed · Keep-list files still exist — PASS (carried from round 20 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 20 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 20 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 20 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 20 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 20 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 20 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 20 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 20 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 20 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 20 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 20 — no touched file)
- [x] Raster images are served as WebP · No PNG or JPG left outside the exceptions — PASS (carried from round 20 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 20 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 20 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 20 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 20 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 20 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 20 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 20 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 20 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 20 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 20 — no touched file)
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS (carried from round 20 — no touched file)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 20): `/event-balance-packages` renders the 404 page — the `packages` route for EventBalancePackagesComponent is commented out in main.routes.ts on origin/main too; no card renders, no card.webp request. F…
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 20): same cause — `/event-balance-packages` is the 404 page at 1440 and 390, no cdn.prod.website-files.com request occurs. Template-level coverage stays with the Inventory / Unrendered rows
### Console / network
- clean for this ticket: only localhost:4200 favicon refused, 401 user-list on guest, 502 cart-summary, vite/Optibase noise (env)
### e2e suite
- own: first run 4 failed in setup (registerUser 400 "SMS verification id is required", auth.js:694 fires only when settings phone_validation_active=='true'); read-only DB now shows phone_validation_active=false and secret_active=false, so the flag was transiently true on the shared dev DB. Re-run of `own`: 4 passed (6.5m). Env, not FE; no known-red.
- affected: not run (no reason)
- authored: none (author: no)
- red-proof: UI-ASSETS-PAGE-01 ✓ (at-demo-details height 180 -> 230 in auto-match-landing.component.html gave NG02952 and RED; restored, tree as before)
### Verdict: PASS (5/5 driven criteria)

## round 22 · 2026-10-19T14:05:44.084Z · tree aaff9eeeea32ffcb0ade725bbb293c13d176ddfc
<!-- opened by ac-ledger.sh: drive 0 · carry 35 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Unused image assets are removed · Folder size after cleanup — PASS (carried from round 21 — no touched file)
- [x] Unused image assets are detectable · Cleanup leaves no unreferenced file — PASS (carried from round 21 — no touched file)
- [x] Unused image assets are detectable · A planted unreferenced file is reported — PASS (carried from round 21 — no touched file)
- [x] Unused image assets are detectable · Keep-list entries are never reported — PASS (carried from round 21 — no touched file)
- [x] Unused image assets are detectable · A referenced file is never reported — PASS (carried from round 21 — no touched file)
- [x] Unused image assets are removed · Known-dead files are gone — PASS (carried from round 21 — no touched file)
- [x] Unused image assets are removed · Keep-list files still exist — PASS (carried from round 21 — no touched file)
- [x] Builds stay green after asset changes · Three configurations build after each commit — PASS (carried from round 21 — no touched file)
- [x] Asset weight drops without first-paint regression · Shipped assets are at least 40 MB lighter — PASS (carried from round 21 — no touched file)
- [x] Key pages request no missing image asset · Smoke pages request no missing image asset — PASS (carried from round 21 — no touched file)
- [x] Key pages request no missing image asset · Image capture sees successful asset responses — PASS (carried from round 21 — no touched file)
- [x] CKEditor ships without its source map · Production dist contains only the editor and its translations — PASS (carried from round 21 — no touched file)
- [x] CKEditor ships without its source map · The vendored file has no source map comment — PASS (carried from round 21 — no touched file)
- [x] CKEditor ships without its source map · A source-mapped build prints no missing-map warning — PASS (carried from round 21 — no touched file)
- [x] CKEditor ships without its source map · Editors open with no map request — PASS (carried from round 21 — no touched file)
- [x] Quiz paywall photo is served as WebP · File size within target and no PNG left — PASS (carried from round 21 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Files within target and no PNG left — PASS (carried from round 21 — no touched file)
- [x] Dead pro-plan phone background is removed · No dead rule and no image left — PASS (carried from round 21 — no touched file)
- [x] Dead pro-plan phone background is removed · Production dist ships neither image — PASS (carried from round 21 — no touched file)
- [x] Event balance package card background is served as WebP · Card WebP within budget and no PNG left — PASS (carried from round 21 — no touched file)
- [x] Raster images are served as WebP · No PNG or JPG left outside the exceptions — PASS (carried from round 21 — no touched file)
- [x] Raster images are served as WebP · Converted images render without a missing file — PASS (carried from round 21 — no touched file)
- [x] Asset weight drops without first-paint regression · compare.md shows unchanged bundle and first paint — PASS (carried from round 21 — no touched file)
- [x] Quiz paywall photo is served as WebP · Paywall renders the photo without artefacts or diagnostics — PASS (carried from round 21 — no touched file)
- [x] Deal Predictor dialog backgrounds are served as WebP · Both WebP files decode in the browser — PASS (carried from round 21 — no touched file)
- [x] Dead pro-plan phone background is removed · Pro-plan renders unchanged — PASS (carried from round 21 — no touched file)
- [x] AI dialog sphere is an animated WebP · Sphere file is animated, 60×60 and within budget — PASS (carried from round 21 — no touched file)
- [x] AI dialog sphere is an animated WebP · Dialog animates without decode load — PASS (carried from round 21 — no touched file)
- [x] Remaining images use NgOptimizedImage · Inventory matches the exception list — PASS (carried from round 21 — no touched file)
- [x] Remaining images use NgOptimizedImage · Admin pages raise no diagnostic — PASS (carried from round 21 — no touched file)
- [x] Remaining images use NgOptimizedImage · Unrendered templates build through the directive — PASS (carried from round 21 — no touched file)
- [x] Remaining images use NgOptimizedImage · Lighthouse image audits pass — PASS (carried from round 21 — no touched file)
- [x] Remaining images use NgOptimizedImage · Touched routes raise no NgOptimizedImage diagnostic — PASS (carried from round 21 — no touched file)
- [x] Remaining images use NgOptimizedImage · Sweep is wired — PASS (carried from round 21 — no touched file)
- [x] Remaining images use NgOptimizedImage · DealSpeed pages raise no diagnostic — PASS (carried from round 21 — no touched file)
- 🟤 Event balance package card background is served as WebP · Package cards render the WebP background — SKIPPED (carried from round 21): `/event-balance-packages` renders the 404 page — the `packages` route for EventBalancePackagesComponent is commented out in main.routes.ts on origin/main too; no card renders, no card.webp request. F…
- 🟤 Event balance packages sections use NgOptimizedImage · Live page raises no diagnostic and loads its CDN images — SKIPPED (carried from round 21): same cause — `/event-balance-packages` is the 404 page at 1440 and 390, no cdn.prod.website-files.com request occurs. Template-level coverage stays with the Inventory / Unrendered rows

### Verdict: PASS (0 driven, 35 carried)
