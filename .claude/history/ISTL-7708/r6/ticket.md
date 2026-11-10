---
ticket: ISTL-7708
type: Task
generated: 2026-10-28T10:19:05+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7708 — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7708

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Unassigned  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-09-28  |  **Updated:** 2026-10-28  |  **Labels:** Reopen

## Description

#### Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through app-icon come from 14 separate sprites in src/assets/icons (400 KB in total; menu-icons.svg alone is 135 KB for 73 symbols — unoptimized paths straight from an editor). 200 of the 419 <app-icon> usages pass file="…" (lucide-icons 59, header-icons 33, automatch-icons 22, icons 22, base-icons 21, lead-item-icons 17, menu-icons 12, the rest minor), and 6 more use a dynamic [file]. 31 id}}s are duplicated across files with different drawings ({{plus ×5, wallet ×4, settings / close / chevron-right / question / minus / phone / heart / cart ×3). The browser fetches each sprite on the first <use> that points to it, so every section has its own "empty icon" moment; in game-mode one template pulls 4 files. The sprites are copied to dist without a hash, which is why leads-minicart.component.html:30 already inlines an icon to work around a stale cache.

<mat-icon> is used 65 times in 32 files (25 user-facing: chat, tag-add, info-modal, exit-intent-dialog, leads-filters, clipboard-copy-button, 5 in modules/properties, 6 password pages, buy-premium-details, zapier, coupon-club-checkout-b, closer-program ×2, coupon-club-variant-a, issue-create ×3; 7 admin: motivated-leads-settings, orders-settings-rating, autorefund-settings, users-selection, lead-hub-edit, closer-program-admin-controls, upsale-edit). All are ligatures of the Material Icons font, which is loaded by a blocking <link href="https://fonts.googleapis.com/icon?family=Material+Icons"> in index.html:79; svgIcon/MatIconRegistry are not used. 21 unique names (close 12, check_circle 6, info_outline 4, check 4, content_copy 3, schedule, phone, cancel, attach_money ×2, the rest once each) plus 3 dynamic ones: hidePassword ? 'visibility_off' : 'visibility' (8 times), {{category.icon}} from issue-category.enum.ts:21-45 (autorenew, inventory_2, credit_card, settings, help_outline) and SUBSCRIPTION_TYPE_ICONS in issue-create.store.ts:116. MatIconModule is imported in 38 ts files. exit-intent-dialog is dead and goes to 

ISTL-7711
Ready for Deploy on STG

. FontAwesome 5.15.3 CSS classes (fa fa-trash, fas fa-pen, …) are used 569 times in 158 files, 89 unique icons (the plan counted 163/581/88): 92 files in pages/admin, the 6 old components of the old lead card (lead-provider-old, lead-recommendation-old, lead-buy-button-old, lead-jv-timer-old, lead-status-old, lead-card-old), and about 60 files elsewhere: shared/components 17, modules/properties 15, pages/leads 5, subscription2 3, my-leads 3, lessons 3, profile and company 2 each, and ~10 more pages with 1 each (game-mode, auto-match, affiliation2, issues, terms, …). On top of that, 3 glyphs are injected through CSS content: styles.scss:509-510 (blockquote:before, \f10d quote-left), styles.scss:1949-1950 (.subscription-description li:before, \f058 check-circle), learning.component.scss:35-40 (.learning-start__adv li:before, \f00c check). About 80 % of the icons have direct equivalents in Lucide, which is already in the sprite. The font itself is a self-hosted subset in assets/fontawesome (76 KB, css + webfonts), linked non-blocking from index.html:84-89; 57 KB of it is parsed on every page. While the 92 admin files are alive, the font and the link cannot be removed — otherwise the admin area shows empty squares.

shared/components/svg-icons is a legacy component: svg-icons.component.html is 1833 lines with ~70 inline <svg> blocks selected by @if on name. Only 8 names are actually used (input-bathrooms, input-bedrooms, input-radar, input-sale-date-range, input-square, input-year, success, year) across 7 files: leads-filters, notices/notice, subscription2-notification, premium2/premium-welcome (dead, 

ISTL-7711
Ready for Deploy on STG

), comping/comping-get, comping/comping-service and lead-details-old/lead-detail (old card kept for A/B). The whole 1833-line template is compiled into every chunk that imports the component, so the filters, subscriptions and comping chunks each carry ~70 icons to render 8. Finally, there are 203 raw <svg> elements in templates across 85 html files (+24 ts files with inline templates), and the number grows (the plan said 193/84); eslint.config.js has no rule on <svg>, and in CLAUDE.md the only icon note is Gotcha 18 (about @fortawesome) — there is no rule "icons via app-icon from a single sprite".

For the user: one icons.svg request on the first open and cache hits on every page after that (400 KB in 14 files → ~150 KB), icons no longer "draw in" when entering a section with its own sprite; one blocking request to fonts.googleapis.com and 50–130 KB of font fewer on the first paint of every page, with no FOIT on icons; one more request and ~70 KB of CSS parsing gone once FontAwesome is deleted — noticeable on slow networks; ~10–30 KB out of the filters, subscriptions and comping chunks and a lighter DOM (one <use> instead of an <svg> with several <path>}}s). For the team: one rule — "if it is in icons.svg use it, if not add it" — no more five different {{plus, a sprite that can be linted on CI (unused / duplicate symbols), a single icon system instead of five, and a lint rule so a sixth does not appear while the 203 inline svgs shrink gradually during refactors. Merge the 14 sprites into one versioned icons.svg, replace app-svg-icons, mat-icon and FontAwesome with app-icon, drop the Material Icons link and the FA assets, and enforce the convention.

#### Changes

The sub-sections below map 1:1 to separate PRs, in execution order (steps 1 → 2 → 3 → 4 → 5 → 6).

FE — ispeedtolead-fe

DevOps — only if the CI build hash is chosen for ?v=<hash> in step 1: expose the build hash to the Angular build in the GitHub Actions workflows.

##### 1. Merge 14 SVG icon sprites into a single icons.svg and drop the file= input from app-icon

- Collect the symbol list of all 14 files; for the 31 duplicated {{id}}s pick one canonical drawing (Lucide style preferred), rename or delete the rest.

- Merge into one src/assets/icons/icons.svg (option: a second admin-icons.svg for icons used only in pages/admin); run svgo over it (menu-icons.svg and deal-predictor-icons.svg — 32 KB for 9 symbols — are the main candidates). Size target: 120–180 KB for the whole set.

- src/app/shared/ui/icon/icon.component.ts: remove file = input<string>('icons'), url → {{/assets/icons/icons.svg#$
{name}
}}; add cache busting ?v=<hash> (environment.*.ts has no version field — add one or substitute the build hash from CI).

- Remove file="…" from the 200 usages and [file]= from the 6 dynamic ones (templates plus the ts configs these values come from).

- partnership-manager-banner.component.html:45,57,69 — raw <use xlink:href="/assets/icons/lucide-icons.svg#…"> → app-icon.

- leads-minicart.component.html:30 — once versioning exists, move the icon back into the sprite (the comment explains why it was inlined).

- sidebar-menu.component.spec.ts:121 — update the sprite URL assertion.

- Delete the 13 old sprite files from assets/icons; confirm nothing references them (grep -rn "assets/icons/" src).

##### 2. Remove app-svg-icons: move its 8 icons to the sprite

- Move the 8 used <svg> blocks into the sprite (icons.svg) as symbols; run them through svgo.

- Replace <app-svg-icons name="…"> with <app-icon name="…"> in the live consumers (leads-filters, notices/notice, subscription2-notification, comping/comping-get, comping/comping-service). In lead-detail-old do a mechanical replacement only, so the component keeps compiling — do not touch the old card beyond that.

- Delete shared/components/svg-icons/* and its imports from modules / imports arrays.

##### 3. Replace mat-icon with app-icon and remove the Material Icons font link

- Build a map of the 21 ligatures + 5 names from the enum + the SUBSCRIPTION_TYPE_ICONS values → sprite symbols (most exist in Lucide: x, check-circle, info, check, copy, clock, phone, eye/eye-off, mail, settings…); add the missing ones to the sprite.

- Replace <mat-icon> with <app-icon> in the 32 files; for the password pages — [name]="hidePassword() ? 'eye-off' : 'eye'"; for issue-create — switch icon in the enum/store to sprite names.

- Remove MatIconModule/MatIcon from imports where it is no longer needed (38 ts files; some may have to stay because of matSuffix buttons — check).

- index.html:79 — delete the Material Icons <link> (after the fonts branch is merged).

- Verify that no SCSS relies on font-family: 'Material Icons' (currently 0 mentions).

##### 4. Replace FontAwesome classes with app-icon in user-facing code (incl. 3 CSS glyphs)

- Build a map of the 89 fa-* names → sprite symbol names (trash, pen, search, eye, history, clock, bell, cog, users, envelope, star, …); add the missing ~20 % to the sprite in Lucide style. Store the map (script or JSON) — step 5 reuses it for the admin codemod.

- Replace the classes with <app-icon> in this order: shared/components (17 files, except user-name, setup-user-selection, base-price, user-selections-select — those belong to 

ISTL-7705
Done

) → modules/properties (except offers, property-subscription-list, property-inquiries, hot-jar-mode — 

ISTL-7705
Done

) → pages/leads → pages/my-leads (except order-edit — 

ISTL-7705
Done

) → the remaining pages.

- Replace the 3 CSS glyphs with app-icon in the templates (blockquote, subscription-description, learning). This must land BEFORE the font is removed in step 5.

##### 5. Admin: FontAwesome → app-icon codemod and delete the FA font assets

- Codemod (script over the map from step 4): <i class="fa[s] fa-xxx"> / [class] bindings → <app-icon name="…" /> in the 92 files of pages/admin; manual pass over dynamic classes and ngClass.

- Add the icons that exist only in the admin area to the sprite (or to a separate admin-icons.svg, if two files were chosen in step 1).

- Check that the *-old files (6) are the only ones with remaining FA classes, and record that in the A/B decision description.

- Delete src/assets/fontawesome and the <link> in index.html:84-89 together with the comment about the subset.

- Check ngsw-config.json/angular.json assets for mentions of fontawesome.

##### 6. Enforce the single-sprite icon convention: ESLint rule for inline <svg> and CLAUDE.md rule

- eslint.config.js: a rule for html templates that forbids <svg> (options — an @angular-eslint/template custom rule or no-restricted-syntax on Element$1[name="svg"]); for the 85 existing files — warn or an exception list, so lint-staged is not blocked.

- The same (or a separate) rule for the file=/[file] attribute on <app-icon> — after step 1 it must not exist.

- CLAUDE.md, "Component Conventions": icons only via <app-icon name="…"> from assets/icons/icons.svg, no file, no inline <svg>, no FontAwesome/mat-icon; how to add a new icon (Lucide style, svgo, duplicate-id check). Update Gotcha 18.

- Optional: a scripts/check-icons.* script for CI — unused symbols, duplicate ids, name= without a symbol.

#### Out of scope

- exit-intent-dialog — dead code, removed in 

ISTL-7711
Ready for Deploy on STG

.

- premium2/premium-welcome — dead, removed by ISTL-7711; do not rework it here.

- Any change to the old lead card beyond the mechanical app-svg-icons → app-icon swap in lead-detail-old; the 6 *-old FA files stay untouched until the A/B decision on the old card.

- assets/fontawesome and the <link> in index.html:84-89 are NOT removed in step 4 — step 5 does that after the 92 admin files.

- Moving the 203 inline <svg> elements — no separate task; they go into the sprite when components are refactored, the lint rule only stops new ones.

#### Technical notes

- Order and why: step 1 first — it is the base file every other step adds symbols to (steps 2, 3, 4, 5 all add to icons.svg; do them after step 1 is merged, or add to icons.svg — the default file — and rebase), and a rule on file= (step 6) before that merge would break lint in 200 places. Step 2 next (small, leads-filters is shared with step 3 — do them sequentially or in the same branch). Step 3 then step 4 (user-facing replacements produce the fa-* → symbol map). Step 5 after step 4 (the 3 CSS glyphs must be replaced before the font is deleted; the map is ready) and after 

ISTL-7705
Done

(admin-only shared components are moved with git mv). Step 6 last.

- Step 1 edits 200 templates across the whole app — do not run it in parallel with big branches that edit the same templates (the lead-item redesign 

ISTL-6970
Done

is still actively merging into dev and adds symbols to lead-item-icons.svg); merge fast and rebase open feature branches afterwards. Shared file icon.component.ts with step 6.

- 

ISTL-7702
Done

(share buttons) adds facebook/sms symbols to the sprite — after step 1 is merged, or add to icons.svg and rebase. Step 1 does not depend on other tickets.

- index.html: deleting the Material Icons <link> (:79) and the FA <link> (:84-89) only after 

ISTL-7699
Done

(fonts; index.html:74-89 are neighbouring lines) is merged, and after 

ISTL-7698
Done

(third-party scripts, index.html) — the template replacements can be done earlier in the same branch.

- chat.component and users-selection (mat-icon) and the 9 FA files user-name (3 FA uses), offers (8), property-subscription-list (16), property-inquiries (2), hot-jar-mode (2), order-edit (3), setup-user-selection (2), base-price (3), user-selections-select (1) are on the admin-leak list of 

ISTL-7705
Done

— do 

ISTL-7705
Done

first (git mv merges badly with content edits), or exclude these files here and handle them in that branch.

- styles.scss:509, 1949 is a different region from what 

ISTL-7699
Done

, 

ISTL-7700
Done

edit — no conflict if they are already in dev. 

ISTL-7717
Dev Backlog

rewrites styles.scss entirely — step 4 must be merged before it.

- Step 4 shares html files with 

ISTL-7707
Done

(ngSrc); step 5 shares the 31 shared admin components with 

ISTL-7715
Dev Backlog

— either one branch "admin: OnPush + icons", or OnPush first and the codemod afterwards. premium-welcome is edited by 

ISTL-7711
Ready for Deploy on STG

— not in parallel.

- eslint.config.js and CLAUDE.md are also edited by 

ISTL-7705
Done

, 

ISTL-7701
Done

, 

ISTL-7713
Dev Backlog

— small edits, rebase.

- Open question: design — which of the duplicated drawings is canonical for the 31 ids (plus, wallet, settings, close, chevron-*…); one sprite + ?v=hash or two files (icons.svg + admin-icons.svg).

- Open question: product / design — the ~20 % of FA icons without a direct Lucide equivalent: which replacements to use.

- Open question: product — does the old card (*-old) stay under A/B or not (after the font is removed its icons will disappear).

- Open question: team — rule level for the existing 85 files with inline <svg>: warn, or error with exceptions.

#### Dependencies

- Blocked by 

ISTL-7705
Done

— Admin boundary.

- Blocks 

ISTL-7717
Dev Backlog

— Critical CSS.

- Related: 

ISTL-7699
Done

— Self-host fonts (shared files, merge sequentially).

- Related: 

ISTL-7707
Done

— Images and assets (shared files, merge sequentially).

- Related: 

ISTL-7715
Dev Backlog

— OnPush migration (shared files, merge sequentially).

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
1. grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l → 0; ls src/assets/icons → 1 (or 2) files; grep -rn "assets/icons/" src shows no reference to a deleted sprite.

2. ls -l src/assets/icons — the whole set is 120–180 KB.

3. DevTools Network on /leads → /auto-match → /game-mode → admin: one icons.svg request per session, then from cache; no empty icon anywhere.

4. Verification script: every name= in the templates has a symbol in the sprite; every symbol is used at least once.

5. grep -rl 'app-svg-icons|SvgIconsComponent' src/app returns 0 files; the svg-icons folder no longer exists.

6. grep -rEo '<mat-icon\b' src/app | wc -l → 0; grep -n 'Material+Icons' src/index.html → 0.

7. Lighthouse on /leads: no fonts.googleapis.com/icon in Network; render-blocking resources without Material Icons.

8. grep rlE '\bfa[srlb]?\s+fa' src/app | grep -v – -old | wc -l → 0 (intermediate check after sub-task 32: the same with | grep -v pages/admin → 0); grep -rnE 'Font Awesome' src --include='*.scss' → 0; ls src/assets/fontawesome → missing; grep -n fontawesome src/index.html → 0.

9. The Network panel on any page shows no all.min.css/fa-solid-900.woff2.

10. The fa-* → symbol map is committed as a script or JSON file.

11. ng build --stats-json before/after: the leads-filters, comping and subscription2 chunks are smaller; the difference is recorded in the ticket.

12. A new template with <svg> or <app-icon file="…"> produces a warning/error; the rule is written down in CLAUDE.md.

13. Smoke: header, sidebar, filters (field icons), lead card, coupon club, AutoMatch; password pages (eye toggle), issue-create (categories), clipboard-copy-button, property-create, admin settings; notice, subscription2-notification, comping; property single/list, my-leads, subscriptions, lessons/learning, profile, game-mode; key admin screens (users, leads, orders, settings, lead-hub, closer-program) — every icon renders with an app-icon, none is missing.

14. npm run lint, npm test (sidebar-menu spec) and npm run build:prod are green.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **блокує** `ISTL-7705` — [Refactor&Optimization] Admin boundary: lazy admin dialogs, deferred affiliation controls, ESLint rule, move admin-only shared code under pages/admin *(Done)*
- · **блокує** `ISTL-7717` — [Refactor&Optimization] Critical CSS: split styles.scss into components, move Material overrides to mat.*-overrides() tokens *(Dev Backlog)*
- ✓ **пов'язаний** `ISTL-7699` — [Refactor&Optimization] Self-host fonts: drop Roboto/Montserrat, serve Poppins/Inter locally, make Typekit non-blocking *(Done)*
- ✓ **пов'язаний** `ISTL-7707` — [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif *(Done)*
- · **пов'язаний** `ISTL-7715` — [Refactor&Optimization] OnPush migration: shared components and pages, modules/properties, pages/admin *(Dev Backlog)*
- · **блокує** `ISTL-7853` — New checkout purchase flow *(Test on dev)*
- · **блокує** `ISTL-7854` — Show a Game Mode subscription icon next to the user's name for admins *(Ready for FE)*
- ✓ **блокує** `ISTL-7893` — Add Call Verified SMS, Facebook and Google lead sources *(Done)*

### `ISTL-7705` — [Refactor&Optimization] Admin boundary: lazy admin dialogs, deferred affiliation controls, ESLint rule, move admin-only shared code under pages/admin

**блокує**  |  Task  |  Done  |  пріоритет High  |  Karmanov.artem0102  |  резолюція: Done

#### Context

Admin code leaks into user-facing chunks in several ways, and nothing stops new leaks.

src/app/core/components/main/main.module.ts:20,44 imports HubTypeFilterModule from pages/admin/lead-hub/hub-type-filter. The selector app-hub-type-filter is not rendered in any template under src/app (admin included) — the import is dead, but it pulls HubTypeFilterComponent, SwiperDirective and MatSlideToggleModule into the shell (the plan estimates a few tens of KB) for every user at startup. The plan's item "move it to where it is rendered" no longer applies — there is nowhere to render it. It is the only admin import inside core/. …

**Acceptance criteria:**
1. ng build --stats-json before/after against the baseline from ISTL-7696: hub-type-filter is absent from the initial chunks; users-edit and coupon-edit are in their own chunks and the chat, my-leads, properties, lead-edit and issues chunks are smaller; withdraws-controls and affiliate-levels are in separate chunks and the affiliation2 chunk is smaller.

2. Smoke: the authenticated shell (header, sidebar, /leads, /lead-hub as admin) works with no console errors. …

### `ISTL-7717` — [Refactor&Optimization] Critical CSS: split styles.scss into components, move Material overrides to mat.*-overrides() tokens

**блокує**  |  Task  |  Dev Backlog  |  пріоритет Low  |  Andrii Malamuzh

#### Context

src/styles.scss has grown to 4423 lines (3971 in the plan), plus 4 assets/css/* files in angular.json styles (ripple, button, ams-button, ai-button). The built styles.css on dev is 192 KB and is loaded and parsed before first render on every page, while a given page needs 10–20 % of it. ::ng-deep 1073 and !important 573 in SCSS (395 in src/app) — moving styles into components without cleaning these up will make something come loose on another page. This is the last task of the plan precisely because it rewrites styles.scss entirely. …

**Acceptance criteria:**
1. grep cE "\.(mat|mdc)" src/styles.scss src/theme/*.scss — before/after numbers recorded in the PR; the remainder is documented in CLAUDE.md as a known risk for the next Material upgrade.

2. Visual smoke of the Material components: buttons, form-field, select, dialog, snackbar, datepicker, radio, expansion panel, slide-toggle on desktop and mobile — no visual difference.

3. ng build -configuration production → dist/stl/browser/styles*.css size recorded before/after (reference point: 192 KB before 

ISTL-7700
Done

); the after value is 50–70 % below the value measured after 

ISTL-7700
Done

.

4. Lighthouse on /leads, /, /pro-plan: FCP and "Reduce unused CSS" recorded before/after. …

### `ISTL-7699` — [Refactor&Optimization] Self-host fonts: drop Roboto/Montserrat, serve Poppins/Inter locally, make Typekit non-blocking

**пов'язаний**  |  Task  |  Done  |  пріоритет High  |  Karmanov.artem0102  |  резолюція: Done

#### Context

Every page loads four font families from two third-party domains, and two of the links block rendering. Poppins (420 mentions in SCSS) is loaded through a render-blocking <link> from Google Fonts (src/index.html:76–78); Inter (403 mentions) through a non-blocking one (:103); plus preconnect to fonts.googleapis.com/fonts.gstatic.com (:46–47). The file URLs are unknown until Google's CSS responds, so it is always two sequential round trips, and Google Fonts has had no shared cross-site cache since 2020. There is no @fontsource/* in package.json, src/fonts and src/styles do not exist, and there is no @font-face for these families in SCSS. …

**Acceptance criteria:**
1. grep -rn "Roboto|Montserrat" src --include='.scss' --include='.html' returns only Roboto Mono.

2. Network: no request with family=Roboto or family=Montserrat.

3. Visual check: mat-select, mat-dialog, expansion panel, deal-predictor dialog and the event-balance-packages landing render with the chosen family.

4. Network on a cold start: no request to fonts.googleapis.com or fonts.gstatic.com; fonts come from our own domain as media/*.woff2 with a hash, 2 of them via preload.

5. Lighthouse mobile on /leads before/after: FCP/LCP recorded and "Eliminate render-blocking resources" no longer lists Google Fonts or use.typekit.net. …

### `ISTL-7707` — [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif

**пов'язаний**  |  Task  |  Done  |  пріоритет Medium  |  Karmanov.artem0102  |  резолюція: Done

#### Context

src/assets (56 MB, of which img is 51 MB) is copied into dist in full by every angular.json configuration (angular.json:44; dist/stl/browser/assets/img is 52 MB). A check on dev (2026-09-25) by full file name across src/app, index.html, manifest.json, styles.scss, assets/css, angular.json and ngsw-config.json found that 126 of the 288 files in img are referenced nowhere — ~40.6 MB. The largest: autobuy-no-lead2.svg 21.2 MB, promo-banner-image.png 1.7, premium-preview.svg 1.6, auth.png 1.55, july-sale.svg 1.06, ai-summary-logo.svg and ai-analyzed-2.svg 0.93 each, premium-video.png 0.89, balance-package-gradient.png 0.76, christmas/NewYearSuperBoost*.png (4 files), …

**Acceptance criteria:**
1. du -sh src/assets/img before/after: 51 MB → ~10–12 MB; npm run build:prod and npm run build:dev are green; the size of dist/*/assets is recorded in the ticket.

2. Smoke on key pages (auth/signup, leads, premium, coupon-club, issue-create, dealspeed build): no 404 on assets/img/* in the console.

3. Prod: one week after release, CloudFront/S3 logs show no 404s under assets/img. …

### `ISTL-7715` — [Refactor&Optimization] OnPush migration: shared components and pages, modules/properties, pages/admin

**пов'язаний**  |  Task  |  Dev Backlog  |  пріоритет Medium  |  Andrii Malamuzh

#### Context

dev has 1296 components; 939 are OnPush and 357 are not (the plan counted 355). They fall into three areas. The user-facing part outside modules/properties and pages/admin (~130): shared/components 45, pages/subscription2 22, pages/comping 11, pages/leads 6, pages/premium2 4, and 1–3 each in profile, my-leads, lessons, do-not-call, auto-match-subscription, auth, terms, privacy-policy, email-unsubscribe, syndication-opt-out, special-services, pro-plan, news, messenger, learning*, leadfeed-frame, issues, faq, cookies, buy-lead, plus 1 in shared/ui; the largest and heaviest per the plan are leads-filters (1366 lines) and chat (1110). src/app/modules/properties has 159 — 44 % of …

**Acceptance criteria:**
1. grep -rL 'ChangeDetectionStrategy.OnPush' --include='*.component.ts' src/app/shared src/app/pages (excluding admin and -old) returns nothing.

2. grep -rL 'ChangeDetectionStrategy.OnPush' --include='*.component.ts' src/app/modules/properties returns nothing.

3. grep -rL 'ChangeDetectionStrategy.OnPush' --include='*.component.ts' src/app/pages/admin is empty.

4. npm test and npm run lint are green; no new prefer-on-push warnings.

5. Smoke: /leads filters + chat + checkout + cart + subscription2; nothing stays stale on screen after user actions.

6. Smoke: property search, filter-map (range slider), email campaigns wizard (preview), bank-cards — all work as before. …

### `ISTL-7853` — New checkout purchase flow

**блокує**  |  Task  |  Test on dev  |  пріоритет Medium  |  Oleksii Vasylenko

Design: checkout.pen 

#### Context

When a user buys a lead, the checkout doesn't clearly say where the money comes from. Balance is already taken first, but the screen still looks like a regular "pick a card and pay" form — when the balance covers the whole order, the card list stays active and selectable, and users can't tell whether their card will be charged.

The new checkout makes the charge explicit: how much comes from the balance, how much goes to which card or wallet, and how much balance is left after the order. It also keeps the rule that every account needs a card on file, even when the balance pays for everything. …

### `ISTL-7854` — Show a Game Mode subscription icon next to the user's name for admins

**блокує**  |  Task  |  Ready for FE  |  пріоритет Medium  |  Ilya Bielov

#### Context

Admins see small icons next to a user's name that show which paid subscriptions the user has: Premium (crown), Coupon Club (ticket), DealSpeed, Elite ("E"). They appear everywhere the shared user name component is used: Users list, orders, transactions, refunds and other admin tables.

Game Mode is a paid subscription too, but it has no icon. To see if a user has it, an admin has to open the user's profile or the Game Mode Subscriptions list.

The same gap shows up in the admin "Edit user" modal, where admins extend subscriptions: the Premium, Coupon Club and DealSpeed rows have icons, but the Game Mode row shows an empty space instead of one.

#### Scope

FE only: …

### `ISTL-7893` — Add Call Verified SMS, Facebook and Google lead sources

**блокує**  |  Task  |  Done  |  пріоритет 🔥 Hot Feature  |  Oleksii Vasylenko  |  резолюція: Done

#### Context

We want to sell call-verified leads as separate products: SMS, Facebook and Google leads where the seller was also reached and confirmed on a phone call. Buyers should be able to see, filter and subscribe to them separately from regular SMS / Facebook / Google Ads leads, and we want to price them per source.

Today there are no such sources. If a provider sends a string like "Call Verified Facebook Leads" in form_source, source detection resolves it to plain Facebook (and "Call Verified SMS Leads" to SMS).

Same pattern as ISTL-7651 (SMS source) and the existing Triple Verified Call Leads source.

#### How a lead gets its source today …

## Development (PRs / branches — Jira dev panel)

- **#958** `MERGED` — [ISTL-7708] refactor(icons): Font Awesome out of admin and the old lead card, lint rule on inline svg
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/958  ·  `feature/ISTL-7708-one-icon-system-single-sprite` → `dev`  ·  updated 2026-10-27
- **#956** `MERGED` — [ISTL-7708] refactor(icons): step 4, Font Awesome classes to app-icon in user-facing code
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/956  ·  `feature/ISTL-7708-one-icon-system-single-sprite` → `dev`  ·  updated 2026-10-26
- **#941** `MERGED` — [ISTL-7708] refactor(icons): replace mat-icon with app-icon
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/941  ·  `feature/ISTL-7708-one-icon-system-single-sprite` → `dev`  ·  updated 2026-10-26
- **#938** `MERGED` — [ISTL-7708] refactor(icons): replace app-svg-icons with app-icon (step 2)
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/938  ·  `feature/ISTL-7708-one-icon-system-single-sprite` → `dev`  ·  updated 2026-10-20
- **#922** `MERGED` — [ISTL-7708] refactor(icons): one content-hashed sprite for app-icon
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/922  ·  `feature/ISTL-7708-one-icon-system-single-sprite` → `dev`  ·  updated 2026-10-19
- **#885** `MERGED` — [ISTL-7699] feat(fonts): self-host Poppins and Inter, drop Google Fonts and Typekit
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/885  ·  `feature/ISTL-7699-self-host-fonts` → `dev`  ·  updated 2026-10-07
- branch `feature/ISTL-7708-one-icon-system-single-sprite` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7708`; context+captions: `attachments/INDEX.md`)

- `34322` ISTL-7708-fails-for-dev.md — text/plain — 3831 B — comment by Anna Kurkotova (2026-10-28) #1
- `34315` ISTL-7708-FE-IMPACT.md — application/octet-stream — 30181 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through {{app-icon}} come from 14 separate sprites in {{src/assets/icons}} (400 KB in total; {{menu-icons.svg}} alone is 135 KB for 73 symbols — unoptimized paths straight from an ed
  - after:  h2. Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through {{app-icon}} come from 14 separate sprites in {{src/assets/icons}} (400 KB in total; {{menu-icons.svg}} alone is 135 KB for 73 symbols — unoptimized paths straight from an ed
- **Acceptance criteria** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: # {{grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l}} → 0; {{ls src/assets/icons}} → 1 (or 2) files; {{grep -rn "assets/icons/" src}} shows no reference to a deleted sprite.
# {{ls -l src/assets/icons}} — the whole set is 120–180 KB.
# DevTools Network on {{/leads}} → {{/auto-match}} → {{/game-mod
  - after:  # {{grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l}} → 0; {{ls src/assets/icons}} → 1 (or 2) files; {{grep -rn "assets/icons/" src}} shows no reference to a deleted sprite.
# {{ls -l src/assets/icons}} — the whole set is 120–180 KB.
# DevTools Network on {{/leads}} → {{/auto-match}} → {{/game-mod
- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through {{app-icon}} come from 14 separate sprites in {{src/assets/icons}} (400 KB in total; {{menu-icons.svg}} alone is 135 KB for 73 symbols — unoptimized paths straight from an ed
  - after:  h2. Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through {{app-icon}} come from 14 separate sprites in {{src/assets/icons}} (400 KB in total; {{menu-icons.svg}} alone is 135 KB for 73 symbols — unoptimized paths straight from an ed
- **description** edited by Anna Kurkotova *(2026-09-28)*
  - before: h2. Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through {{app-icon}} come from 14 separate sprites in {{src/assets/icons}} (400 KB in total; {{menu-icons.svg}} alone is 135 KB for 73 symbols — unoptimized paths straight from an ed
  - after:  h2. Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through {{app-icon}} come from 14 separate sprites in {{src/assets/icons}} (400 KB in total; {{menu-icons.svg}} alone is 135 KB for 73 symbols — unoptimized paths straight from an ed
- **Acceptance criteria** edited by Anna Kurkotova *(2026-09-28)*
  - after:  # {{grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l}} → 0; {{ls src/assets/icons}} → 1 (or 2) files; {{grep -rn "assets/icons/" src}} shows no reference to a deleted sprite.
# {{ls -l src/assets/icons}} — the whole set is 120–180 KB.
# DevTools Network on {{/leads}} → {{/auto-match}} → {{/game-mod
- 👤 assignee changed 4× — latest Ilya Bielov → **—** by Automation for Jira *(2026-10-28)*

_Status: 22 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-6970`
- `ISTL-7698`
- `ISTL-7700`
- `ISTL-7701`
- `ISTL-7702`
- `ISTL-7711`
- `ISTL-7713`

## Comments (chronological, full — raw)

- **Ilya Bielov** *(2026-10-26)*: Step 5 (Font Awesome out of the admin, the old lead card and the font itself), agreed with Dmytro on 2026-10-26:

- AC2: the sprite norm is now at most 290 KB, one file. The sprite took in the svg-icons, lead-detail and about 90 Font Awesome replacements, which the 120-180 KB estimate did not count. After an svgo pass it is 231 KB on the branch; the number on dev is measured at merge.

- Merge order with ISTL-7715: step 5 goes to dev first. 

ISTL-7715
Dev Backlog

will meet only the <i> to <app-icon> lines (about 230) in the admin templates; nothing else in the shared admin components changes.
- **Anna Kurkotova** *(2026-10-28)*: ISTL-7708-fails-for-dev.md

Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c), подивись пліз

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 2/2
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 6 PR(s), 1 branch(es)
- [x] Related tickets fetched — 8/8 deep
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 46 events, 5 content edit(s), 4 assignee move(s), 0 reopen(s), 22 status toggles
- [x] Attachments listed — 2 (download via jira-attachments.sh)
- [x] Attachment context map — 1/2 referenced in ticket text
- [x] attachments/INDEX.md written — 2 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 2 row(s)
- [x] Informal mention scan — 7 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
