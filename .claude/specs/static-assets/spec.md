# Capability: Static assets
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: Unused image assets are detectable
The FE repository SHALL provide `npm run assets:unused`, which lists every file under `src/assets/img` whose basename is referenced by no `*.ts|html|scss|css|json|js` file under `src`, by neither `angular.json` nor `ngsw-config.json`, by no dynamic `assets/img/` string prefix, and by no keep-list entry; after the cleanup the list SHALL be empty.

#### Scenario: Cleanup leaves no unreferenced file
- Given the worktree after commit 1 · When `npm run assets:unused` runs · Then it prints an empty list, a total of 0 bytes and exits 0

#### Scenario: A planted unreferenced file is reported
- Given a copy of any image placed at `src/assets/img/zz-probe.png` with no reference anywhere · When `npm run assets:unused` runs · Then the list contains exactly `zz-probe.png` with its byte size, and `--check` exits 1 (the probe is removed afterwards)

#### Scenario: Keep-list entries are never reported
- Given `src/assets/img/logo.png` (0 source references, BE push icon) and `src/assets/img/icons/icon-72x72.png` (manifest icon under the `icons/` keep-list prefix) · When `npm run assets:unused` runs · Then neither path is listed (`android-chrome-512x512.png` deleted — user, 2026-10-14)

#### Scenario: A referenced file is never reported
- Given `src/assets/img/coffer-icon.svg` referenced by `my-leads.component.html` · When `npm run assets:unused` runs · Then it is not listed

_Provenance:_ ISTL-7707 · check · `npm run assets:unused`

### Requirement: Unused image assets are removed
`src/assets/img` SHALL contain no file the check reports as unused, SHALL keep every keep-list file, and SHALL weigh at most 12 MB.

#### Scenario: Folder size after cleanup
- Given the worktree after commit 1 · When `du -sb src/assets/img` runs · Then the size is ≤ 12 000 000 bytes (before: ≈ 51 MB), and the deleted list saved as `work/ISTL-7707/assets-deleted.txt` matches `git diff --name-status origin/main --diff-filter=D -- src/assets/img`

#### Scenario: Known-dead files are gone
- Given the worktree after commit 1 · When `src/assets/img` is listed · Then `autobuy-no-lead2.svg`, `promo-banner-image.png`, `premium-preview.svg`, `auth.png`, `ai-analyzed.png`, `ai-analyzed-2.svg` and the extensionless file `1` no longer exist

#### Scenario: Keep-list files still exist
- Given the worktree after commit 1 · When `src/assets/img` is listed · Then `christmas/`, `dealspeed-banner-*`, `report-0*`, `packages-help*` and `icons/android-chrome-512x512.png` are gone (0 references in FE and BE — user, 2026-10-14), and `logo.png`, `coffer-icon.svg`, `coupon-club/coupon-club-about-*.svg` and the three `fortune-wheel/badge-*.webp` exist (converted from PNG in fix round 14 — user, 2026-10-14); `git status` is clean for `logo.png`, `coffer-icon.svg` and `coupon-club-about-*.svg`

_Provenance:_ ISTL-7707 · check · `du -sb src/assets/img` · ISTL-7707 · check · `git status` · ISTL-7707 · check · `ls src/assets/img`

### Requirement: Builds stay green after asset changes
`npm run build:prod`, `npm run build:dev` and `npm run build:dealspeed` SHALL exit 0 after each commit, with no budget WARNING or ERROR, and the size of `dist/stl/browser/assets` SHALL be recorded.

#### Scenario: Three configurations build after each commit
- Given the worktree at commit 1, then 2, then 3 · When the three build scripts run · Then each exits 0, prints no `initial` / `anyComponentStyle` budget line, and `du -sb dist/stl/browser/assets` is recorded per commit (expected ≈ −40 MB after 1, −1.17 MB after 2, −≈3.2 MB after 3)

_Provenance:_ ISTL-7707 · check · `npm run build:prod|dev|dealspeed`

### Requirement: Key pages request no missing image asset
Loading the key pages SHALL produce no 404 for a URL under `/assets/img/` and no console error naming `assets/img`, while at least one `/assets/img/` request across them completes with 200.

#### Scenario: Smoke pages request no missing image asset
- Given a guest on `/auth/signup` and `/coupon-club`, and a wholesaler on `/leads`, `/premium`, `/issue-create` and `/pro-plan`, each loaded with response capture until network idle (≥ 5 s) · When responses whose URL contains `/assets/img/` are collected · Then none has status 404 and the console has no error containing `assets/img`

#### Scenario: Image capture sees successful asset responses
- Given the same six page loads · When the captured `/assets/img/` responses of all six are counted together · Then at least one has status 200 (proves the capture is wired, so an empty 404 set is not a silent no-op; `/issue-create` and `/pro-plan` load no `/assets/img/` file at all)

_Provenance:_ ISTL-7707 · `ISTL-7707.spec.ts` · e2e

### Requirement: CKEditor ships without its source map
`src/assets/js/ckeditor5` SHALL contain no `.map` file, `ckeditor.js` SHALL carry no `sourceMappingURL` comment, the production dist SHALL contain only `ckeditor.js` and `translations/` under `assets/js/ckeditor5/`, and a source-mapped build SHALL print no warning about the missing map.

#### Scenario: Production dist contains only the editor and its translations
- Given `npm run build:prod` on the worktree after commit 2 · When `ls dist/stl/browser/assets/js/ckeditor5/` runs · Then it lists exactly `ckeditor.js` and `translations/`, and `find dist -name '*.map'` under `assets/js/ckeditor5` returns nothing

#### Scenario: The vendored file has no source map comment
- Given `src/assets/js/ckeditor5/ckeditor.js` after commit 2 · When `grep -c 'sourceMappingURL=ckeditor.js.map'` runs on it · Then it prints 0 (CKEditor's own inline `sourceMappingURL=data:` string literals stay — they are not a map comment), and `git diff --stat origin/main -- src/assets/js/ckeditor5/ckeditor.js` shows one deleted line and zero insertions

#### Scenario: A source-mapped build prints no missing-map warning
- Given `npm run build:dev` (`sourceMap: true`) after commit 2 · When the build output is read · Then it contains no line mentioning `ckeditor.js.map` and exits 0

#### Scenario: Editors open with no map request
- Given a wholesaler on property-create (`/deal-speed/property/add`, general info) — all 8 editors import the same bundled `ckeditor.js` module, so one proves the module — with network capture · When the CKEditor instance initializes · Then the toolbar renders and no request for a `.map` URL is made (before: on dev serve the composed chunk map referenced the vendored map)

_Provenance:_ ISTL-7707 · verify · running app: property-create `/deal-speed/property/add` · ISTL-7707 · check · `grep -c` · ISTL-7707 · check · `npm run build:dev` · ISTL-7707 · check · `npm run build:prod`

### Requirement: Quiz paywall photo is served as WebP
_(Round 2 replaced the round-1 block of the same name — nothing is synced yet; dimensions change from 1024×939 to 800×734 per the tech lead's 2× rule.)_
The quiz paywall SHALL render `assets/img/coupon-club-quiz/paywall-progress.webp` through `ngSrc` with `width="800" height="734"` (≈ 2× its largest display box), the file SHALL weigh at most 200 KB, and no `paywall-progress.png` SHALL remain.

#### Scenario: Template references the WebP with its dimensions
- Given the `QuizPaywallComponent` rendered · When the `img.quiz-paywall__photo` element is read · Then its `ngSrc` ends with `coupon-club-quiz/paywall-progress.webp`, `width` is `800`, `height` is `734`, `alt` is non-empty, and the element has no `priority` attribute

#### Scenario: File size within target and no PNG left
- Given the worktree after commit 4b · When `ls -l src/assets/img/coupon-club-quiz/paywall-progress.*` and `file` run · Then exactly one file, `.webp`, exists, 800×734, sized ≤ 200 000 bytes

#### Scenario: Paywall renders the photo without artefacts or diagnostics
- Given a guest who reached the paywall step on `/coupon-club-quiz` (fresh `ilya-7707-*` email) and reloads the page at 1440 px and at 390 px without scrolling or clicking · When the photo region is screenshotted and the console is read · Then the image request returned 200 with a transfer size ≤ 200 KB, the photo fills its 253×232 box (mobile: full width, aspect 327/300) with no visible banding on the light background, and the console has no `NG02952` and no `NG02955`

_Provenance:_ ISTL-7707 · `quiz-paywall.component.spec.ts` · unit · ISTL-7707 · verify · running app `/coupon-club-quiz` paywall step, reload at 1440 + 390, DevTools Network + console · ISTL-7707 · check · `ls -l`

### Requirement: Deal Predictor dialog backgrounds are served as WebP
The Deal Predictor dialog SHALL pick `deal-predictor-dialog-desktop.webp` (944×737) when the window is wider than 1199 px and `deal-predictor-dialog-mobile.webp` (785×936) otherwise, both via `ngSrc` with `priority`; each file SHALL weigh at most 120 KB; no `deal-predictor-dialog-*.png` SHALL remain.

#### Scenario: Desktop width picks the desktop WebP
- Given the dialog component with `windowWidth` set to 1200 · When the `img.deal-predictor-dialog__bg` element is read · Then its `ngSrc` ends with `deal-predictor-dialog-desktop.webp`, `width` is `944`, `height` is `737`, and the mobile file is not in the DOM

#### Scenario: Narrow width picks the mobile WebP
- Given the dialog component with `windowWidth` set to 1199 · When the `img.deal-predictor-dialog__bg` element is read · Then its `ngSrc` ends with `deal-predictor-dialog-mobile.webp`, `width` is `785`, `height` is `936`, and the desktop file is not in the DOM

#### Scenario: Files within target and no PNG left
- Given the worktree after commit 3 · When `ls -l src/assets/img/deal-predictor-dialog*` runs · Then exactly two files exist, both `.webp`, each ≤ 120 000 bytes

#### Scenario: Both WebP files decode in the browser
- Given the dev serve · When `http://localhost:4204/assets/img/deal-predictor-dialog-desktop.webp` and `…-mobile.webp` are opened directly · Then each responds 200 with `content-type: image/webp`, renders at 944×737 / 785×936 natural size, and shows no visible artefacts (the dialog itself has no caller — `main.component.ts:691` — so the asset is checked at its URL)

_Provenance:_ ISTL-7707 · `deal-predictor-dialog.component.spec.ts` · unit · ISTL-7707 · verify · `http://localhost:4204/assets/img/deal-predictor-dialog-*.webp` opened directly · ISTL-7707 · check · `ls -l`

### Requirement: Dead pro-plan phone background is removed
`pro-plan.component.scss` SHALL contain no `.premium-start-type-start` or `.premium-start-type-trial` rule — no template renders that class, on `origin/main` either — and none of `premium-phone.*`, `premium1.png`, `premium2.png` SHALL remain under `src/assets/img` or in the production dist (esbuild emitted both through the dead rule's `url()`).

#### Scenario: No dead rule and no image left
- Given the worktree after the fix · When `grep -rn "premium-start-type-start\|premium-start-type-trial\|premium-phone\|premium1\.png\|premium2\.png" src` runs and `src/assets/img` is listed · Then grep prints nothing and none of the three image files exists

#### Scenario: Production dist ships neither image
- Given `npm run build:prod` after the fix · When `find dist \( -iname '*premium-phone*' -o -iname '*premium1*' -o -iname '*premium2*' \)` runs · Then it returns nothing

#### Scenario: Pro-plan renders unchanged
- Given a wholesaler on `/pro-plan` at 1920 px and at 390 px · When the page loads · Then it shows no console error and no 404, and matches the before screenshot of the same width (the removed rule never matched an element)

_Provenance:_ ISTL-7707 · verify · running app `/pro-plan` wholesaler, 1920 + 390 px · ISTL-7707 · check · `grep -rn` · ISTL-7707 · check · `npm run build:prod`

### Requirement: Asset weight drops without first-paint regression
The before/after measurement on the same setup SHALL show an identical initial bundle and no first-paint regression on the measured routes, and the shipped assets SHALL be at least 40 MB lighter than on `origin/main`.

#### Scenario: compare.md shows unchanged bundle and first paint
- Given `work/ISTL-7707/perf/before/` on the untouched tree and `after/` after the fix · When `perf.sh ISTL-7707 compare` runs · Then the initial bundle size is identical and LCP/TBT on `/pro-plan`, `/leads` and `/auth/login` are lower or within the ±15 % noise band — never worse

#### Scenario: Shipped assets are at least 40 MB lighter
- Given the worktree after the fix · When the summed blob sizes of `git ls-tree -r -l origin/main -- src/assets` are compared with `du -sb src/assets` of the worktree · Then the worktree is ≥ 40 000 000 bytes smaller, and `verify.md` carries the `du`/`ls -l` before/after table

_Provenance:_ ISTL-7707 · check · `git ls-tree -r -l origin/main -- src/assets` · ISTL-7707 · check · `work/ISTL-7707/perf/compare.md`

### Requirement: AI dialog sphere is an animated WebP
The AI analyzed-text dialog SHALL render `assets/img/sphere.webp` — an animated WebP of 60×60 px weighing at most 200 KB — through `ngSrc` with `width="60"`, `height="60"` and an empty `alt`, in a 30×30 CSS box, and `src/assets/sphere.gif` and `src/assets/sphere-animation.json` SHALL no longer exist.

#### Scenario: Dialog renders the sphere through ngSrc
- Given `LeadAiAnalyzedTextDialogComponent` rendered with `MAT_DIALOG_DATA` `{ type: 'summary', summary: '<p>x</p>', isAnimate: true }` · When `img.lead-ai-summary-header-title__image` is read · Then its `ngSrc` ends with `img/sphere.webp`, `width` is `60`, `height` is `60`, `alt` is `""`, the element carries `ng-img="true"` with a non-empty `src`, and no element with inline `style` remains in the header title

#### Scenario: Sphere file is animated, 60×60 and within budget
- Given the worktree after commit 4a · When `file src/assets/img/sphere.webp`, `grep -c ANIM src/assets/img/sphere.webp` and `ls -l` run · Then the file is a WebP of 60×60 with an `ANIM` chunk (≥ 1), sized ≤ 200 000 bytes; `src/assets/sphere.gif` and `src/assets/sphere-animation.json` do not exist; `npm run assets:unused` prints an empty list

#### Scenario: Dialog animates without decode load
- Given a wholesaler on a lead whose conversation record has an AI summary (lead chosen by the main loop, exists in `leads`) · When the AI Call Summary dialog opens and is observed for 5 s with a DevTools Performance recording · Then the sphere renders at 30×30, two screenshots 500 ms apart differ in the sphere region (it plays), the network shows one `sphere.webp` response 200 ≤ 200 KB and no request for `sphere.gif`, and the trace shows no long task (> 50 ms) attributed to image decoding

_Provenance:_ ISTL-7707 · `lead-ai-analyzed-text-dialog.component.spec.ts` · unit · ISTL-7707 · verify · running app :4204, lead conversation record → AI summary dialog, DevTools Performance · ISTL-7707 · check · `grep -c ANIM`

### Requirement: Remaining images use NgOptimizedImage
Every `<img>` under `src/app` outside the recorded exceptions SHALL carry `ngSrc`/`[ngSrc]` with either numeric `width` and `height` matching the file's aspect or `fill` inside a positioned, sized container; `NgOptimizedImage` SHALL be imported by every standalone component and NgModule whose template uses it; `priority` SHALL appear only on an image that is the page's LCP element — a landing's first-screen hero, an empty-state illustration, the closer-program banner at ≥ 768 px, the first property-slider slide (verify gate 2026-10-12: LCP images, not landings only); the exceptions SHALL be listed in `work/ISTL-7707/ngsrc-exceptions.md`, each with one of the allowed reasons (`base64` · `natural-aspect user image`). Admin, `*-old` and unrendered templates are migrated too (user — plan gate 2026-10-12: «Мігрувати все»).

#### Scenario: Inventory matches the exception list
- Given the worktree after commit 5e · When the multi-line-aware inventory (`perl -0777 … /<img\b[^>]*>/` without `ngSrc`) runs over `src/app/**/*.html` · Then every reported `path:line` is present in `ngsrc-exceptions.md` with an allowed reason and the file lists nothing else; the count equals `grep -rhoE '<img\b' src/app --include='*.html' | wc -l` minus `grep -rhoE '\bngSrc\b' … | wc -l` (AC8's own arithmetic)

#### Scenario: Static asset tag migrated
- Given `AuthHeaderComponent` rendered · When its `img` is read · Then `ngSrc` ends with `assets/img/stl-logo.svg`, `width` is `124`, `height` is `38` (the file's size, as `get-leads.component.html:6` already declares), `alt` is non-empty, and the element carries `ng-img="true"`

#### Scenario: Dynamic image in a fixed box uses fill
- Given `LeadCheckoutUpsellItemComponent` rendered with `upsale` `{ name: 'Skip Trace', image: { location: 'https://cdn.example/u.png' } }` · When its `img` is read · Then it has the `fill` attribute, `ngSrc` equals the location, `alt` equals the name, and it has neither `width` nor `height` attributes

#### Scenario: NgModule-declared component renders through the directive
- Given `ProviderInfoComponent` (declared in `ProviderInfoModule`) rendered with a provider whose logo resolves to `https://cdn.example/logo.png` · When its first `img` is read · Then it carries `ng-img="true"`, `src` equals the logo URL and the `fill` attribute is set (a missing module import would leave `src` empty)

#### Scenario: Landing hero is the only priority image
- Given `HomepageDefaultBannerComponent` rendered · When `img.homepage-banner__image` is read · Then it has `priority`, numeric `width`/`height` (the `ttinv.png` intrinsic size), `ngSrc` ending `assets/img/ttinv.png`, and no `loading` attribute; and the component's template contains exactly one `priority` attribute

#### Scenario: Touched routes raise no NgOptimizedImage diagnostic
- Given a guest on `/`, `/get-leads`, `/auth/login`, `/auth/signup`, `/coupon-club`, `/book-demo`, `/event-balance-packages` and a wholesaler on `/leads`, `/my-leads`, `/premium`, `/pro-plan`, `/closer-program`, `/auto-match-landing`, `/learning`, `/comping`, `/special-services`, `/issue-create`, each loaded at 1440×900 and at 390×844 with console capture of every message type, waiting ≥ 6 s with no click and no scroll · When the captured console and DOM are read · Then no message matches `/NG02952|NG02955/`, every `img[ngsrc]` on the page has `ng-img="true"` and a non-empty `src`, and no response under `/assets/img/` has status 404

#### Scenario: Sweep is wired
- Given the same route loads · When the captures are counted · Then every route exposes ≥ 1 `img[ng-img="true"]` (the directive ran) and the console capture recorded ≥ 1 message of any type across the run (the capture is live, so an empty diagnostic set is not a silent no-op)

#### Scenario: Admin pages raise no diagnostic
- Given `ilya-admin@` on `/admin/banners`, one banner, `/admin/providers`, one provider (incl. its contract-ratio block), `/admin/upsales`, one upsale edit, `/admin/upsale-orders`, `/admin/companies`, `/admin/files`, `/admin/ios-modals` (one modal), `/admin/provider-pings` and one lead-hub proof-images view, at 1440 · When the console and DOM are read as in the sweep · Then no `NG02952`/`NG02955`, every `img[ngsrc]` has `ng-img="true"` and a non-empty `src`, and uploaded images render uncropped where they were uncropped before (before/after screenshots)

#### Scenario: Unrendered templates build through the directive
- Given the worktree after the last commit · When `npm run build:prod` runs and the inventory is re-read for `*-old` · Then the build exits 0 with no NG8113/NG8002 line for those files, none of them keeps a raw `<img>`, and each standalone one lists `NgOptimizedImage` in `imports`

#### Scenario: DealSpeed pages raise no diagnostic
- Given a wholesaler with an active DealSpeed subscription (precondition checked by the main loop; unmet → `🟤 SKIPPED (precondition)`) on the properties list and one property page, at 1440 and 390 · When the console and DOM are read as in the sweep · Then no `NG02952`/`NG02955`, every `img[ngsrc]` has `ng-img="true"` and a `src`, property thumbnails render cropped in their boxes (no stretched photo)

#### Scenario: Lighthouse image audits pass
- Given `/leads` (wholesaler), `/` and `/get-leads` (guest) audited with Lighthouse desktop + mobile before (round-1 HEAD) and after · When the "Defer offscreen images" and "Image elements have explicit width and height" audits and CLS are read · Then both audits pass on all three after, and CLS after ≤ CLS before (values in verify.md)

_Provenance:_ ISTL-7707 · `auth-header.component.spec.ts` · unit · ISTL-7707 · `homepage-default-banner.component.spec.ts` · unit · ISTL-7707 · `lead-checkout-upsell-item.component.spec.ts` · unit · ISTL-7707 · `provider-info.component.spec.ts` · unit · ISTL-7707 · e2e-todo · running app :4204, 17 routes × 2 viewports · ISTL-7707 · verify · running app :4204 as `ilya-admin@`, 12 admin views, console + screenshots, running app, properties list + property page, subscribed wholesaler (precondition) · ISTL-7707 · check · DevTools Lighthouse on `/leads`, `/`, `/get-leads` , before = round-1 HEAD; `work/ISTL-7707/perf/compare.md` for LCP/TBT · ISTL-7707 · check · `npm run build:prod` · ISTL-7707 · check · `perl -0777`

### Requirement: Event balance packages sections use NgOptimizedImage
_(In the contract: D2 resolved to "include" — ISTL-7700's `origin/dev` diff touches only `event-balance-packages.component.scss`, no template. Unrendered sections included — user, plan gate 2026-10-12.)_
Every section and component of `/event-balance-packages` — the rendered ones (130, 131, 132, 133, 134, 136, package, FAQ, scroll button) — SHALL use `ngSrc` for its CDN images with the image's real width/height and no `priority`.

#### Scenario: Package badge binds ngSrc with dimensions
- Given `EventBalancePackagesPackageComponent` rendered with a package whose `badge()` resolves to a CDN URL · When `img.image-2022531331` is read · Then `ngSrc` equals the badge URL, `width`/`height` are the badge's numeric size, `ng-img="true"` is set and no `loading` attribute remains

#### Scenario: Live page raises no diagnostic and loads its CDN images
- Given a guest on `/event-balance-packages` at 1440 and 390 · When the page settles without scrolling and then is scrolled to the bottom · Then no `NG02952`/`NG02955` before the scroll, every rendered `img[ngsrc]` has `ng-img="true"` and a non-empty `src`, and every `cdn.prod.website-files.com` image response after the scroll is 200

_Provenance:_ ISTL-7707 · `event-balance-packages-package.component.spec.ts` · unit · ISTL-7707 · verify · running app `/event-balance-packages` guest, 1440 + 390, scroll to bottom

### Requirement: Event balance package card background is served as WebP
_(Added 2026-10-12 with the ISTL-7700 merge — user, implement start; Dmytro 2026-10-09.)_
The event balance packages page SHALL paint its package card background from `assets/img/event-balance-packages/card.webp` (≈ 920×976, at most 150 KB), and no `card.png` SHALL remain.

#### Scenario: Card WebP within budget and no PNG left
- Given the worktree after commit 4c · When `file`, `ls -l src/assets/img/event-balance-packages/card.*` and `grep -rn 'card\.png' src/app` run · Then exactly one `card.webp` exists, ≈ 920×976, ≤ 150 000 bytes, and no source references `card.png`

#### Scenario: Package cards render the WebP background
- Given a guest on `/event-balance-packages` at 1440 and 390 · When the package cards are screenshotted and Network is read · Then `card.webp` returns 200 ≤ 150 KB, no request for `card.png` is made, and the card background looks as before (before/after screenshots)

_Provenance:_ ISTL-7707 · verify · running app `/event-balance-packages` guest, 1440 + 390, DevTools Network · ISTL-7707 · check · `ls -l`

### Requirement: Raster images are served as WebP
_(Added 2026-10-14 — user, fix round 14: «давай все переведемо», «без png і jpg»; exceptions picked at the same gate.)_
`src/assets/img` SHALL hold no PNG or JPG file except the PWA / favicon icons under `icons/` and the BE push icon `logo.png`; every other raster image SHALL be a WebP about 2× its largest display size (quality 50–65), and the two SVGs that only wrap embedded rasters (`guarantee-bg.svg`, `guarantee-bg2.svg`) SHALL be replaced by WebP.

#### Scenario: No PNG or JPG left outside the exceptions
- Given the worktree after fix round 14 · When `find src/assets/img -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \)` and `grep -rnE "\.(png|jpe?g)" src/app` run · Then the only files listed are under `icons/` plus `logo.png`, no `src/app` source references a removed PNG/JPG, `guarantee-bg*.svg` are gone, and `npm run assets:unused` reports 0 files

#### Scenario: Converted images render without a missing file
- Given a guest and the wholesaler on the routes that show the converted images, at 1440 and 390 · When each page loads and Network is read · Then every converted `.webp` returns 200, no `.png`/`.jpg` request under `/assets/img/` returns 404, the console has no NG02952 / NG02955, and the images look as before (no stretched aspect, no visible artifacts)

_Provenance:_ ISTL-7707 · verify · running app :4204, the routes of the converted images, guest + wholesaler, 1440 + 390 · ISTL-7707 · check · `find src/assets/img …`
