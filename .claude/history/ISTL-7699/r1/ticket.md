---
ticket: ISTL-7699
type: Task
generated: 2026-10-12T07:20:31+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7699 — [Refactor&Optimization] Self-host fonts: drop Roboto/Montserrat, serve Poppins/Inter locally, make Typekit non-blocking

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7699

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** High
**Assignee:** Ilya Bielov  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-09-28  |  **Updated:** 2026-10-12  |  **Labels:** Reopen

## Description

Context

Every page loads four font families from two third-party domains, and two of the links block rendering. Poppins (420 mentions in SCSS) is loaded through a render-blocking <link> from Google Fonts (src/index.html:76–78); Inter (403 mentions) through a non-blocking one (:103); plus preconnect to fonts.googleapis.com/fonts.gstatic.com (:46–47). The file URLs are unknown until Google's CSS responds, so it is always two sequential round trips, and Google Fonts has had no shared cross-site cache since 2020. There is no @fontsource/* in package.json, src/fonts and src/styles do not exist, and there is no @font-face for these families in SCSS.

Google Fonts also serves Roboto 300/400/500 (:91) and Montserrat 400–700 (:97), both with media=print. Roboto is absent from our own styles: what is left is styles.scss:2981 (--primary-font-family) and 4 Material overrides (src/theme/stl-material-select.scss:50,54, stl-material-dialog.scss:7, stl-material-expansion-panel.scss:8,10). Montserrat has 3 uses: deal-predictor-dialog.component.scss:52, event-balance-packages.component.scss:4804,15124. The third domain is Typekit: <link rel="stylesheet" href="https://use.typekit.net/ytv7pvj.css"> (:74) blocks rendering on every page, while bebas-neue-pro is used in 23 places, all in one file, event-balance-packages.component.scss (a landing page). The Adobe Fonts licence does not allow self-hosting, so either Typekit stays as a non-blocking link (the only third-party font domain left) or the font is swapped for the free Bebas Neue (a single regular cut, no expanded/semiexpanded).

Effect for the user: all three third-party font domains off the critical path — 2 of them gone entirely, and one render-blocking request (Google Fonts) plus one blocking request to a third external domain (Typekit, 100–300 ms of DNS+TLS on mobile, only partly hidden by preconnect) removed; the plan estimates 200–500 ms to first text on 4G and 150–300 KB less font traffic (Roboto/Montserrat alone are 2 requests and about 7 woff2 files of that); preload removes FOUT on the first screen. In webviews and on networks that block Google, the app no longer looks broken. For the team: two families instead of four, fonts live in the repo and the build, cache through the hashed file name, the GDPR question around Google Fonts is closed, and — if Bebas is replaced — zero third-party domains for fonts.

Drop the two unused families, serve Poppins and Inter from our own domain, remove the Google Fonts links and stop the Typekit stylesheet from blocking first paint.

Changes

FE — ispeedtolead-fe

The sub-sections below map 1:1 to separate PRs, in execution order.

1. Drop Roboto and Montserrat font families

- Replace Roboto with Poppins or Inter in the 6 lines above (one family for all Material controls, as decided by design).

- Replace Montserrat with Poppins in the 3 lines.

- Delete the <link> for Roboto (index.html:89–94) and Montserrat (:95–100).

2. Self-host Poppins and Inter, remove Google Fonts links

- npm i @fontsource/poppins @fontsource-variable/inter (or files via google-webfonts-helper); take the latin woff2 set: Poppins 300/400/500/600/700 and Inter variable (~90 KB).

- Put the files in src/fonts/ (not assets); declare @font-face in src/styles/_typography.scss with font-display: swap, latin unicode-range, url('../fonts/….woff2') — esbuild emits them into dist/media/ with a hash.

- Include _typography.scss from styles.scss.

- Add <link rel="preload" as="font" type="font/woff2" crossorigin href="…"> for Poppins 400 and Inter variable in <head>; no preload for the other weights. Because hashed paths are unknown in index.html, either keep these two files unhashed in assets/fonts/ (for preload only) or get the path through an index transform — decide in the PR.

- Delete from index.html: preconnect :46–47, Poppins :75–78, Inter :101–106. Keep the preconnect to use.typekit.net (:48) — step 3.

- After npm run build:prod check that optimization.fonts.inline (on by default through optimization: true) does not inline anything unexpected into index.html.

- Walk through the landings, pro-plan, coupon-club and event-balance-packages: swap must not cause a layout jump; if needed add size-adjust/ascent-override for the fallback (metrics are available in fontsource).

DevOps

- Agree on CDN caching for dist/media/*: Cache-Control: public, max-age=31536000, immutable.

3. Make Typekit (Bebas Neue Pro) non-blocking or replace the font

- Minimum (no decision needed): media="print" onload="this.media='all'" on index.html:74, like the other non-blocking links. Bebas is only in landing headings — swap is safe.

- If design approves the replacement: self-host Bebas Neue (as in step 2), replace bebas-neue-pro → 'Bebas Neue' in the 23 lines of event-balance-packages.component.scss, delete the <link> at :74 and the preconnect at :48.

- Optional: since the font is needed by one landing only, consider loading the Typekit CSS from event-balance-packages alone (via a ScriptLoaderService-like loader for <link>).

Out of scope

- 'Roboto Mono' in next-purchase-banner.component.scss:200,261 — a monospace stack, leave it.

Technical notes

- One "fonts" branch. Order: 1 → 2 → 3. Step 1 first because it removes two families and the index.html:89–103 lines that step 2 then rewrites; step 3 last because index.html:74 is adjacent to the Poppins link (:75–78) and its full variant reuses the self-host setup from step 2.

- index.html:46–106 is the same <head> region edited by 

ISTL-7698
Ready for test on STG

(:110, :111–121) and 

ISTL-7708
Ready for FE

(Material Icons :79). Plan: ISTL-7698's "index.html cleanup" branch first, this branch after it is merged (or the same branch); the icon tickets start after both are merged.

- styles.scss:2981 does not overlap with the "Icons" section edits (:509, :1949).

- event-balance-packages.component.scss is also edited by 

ISTL-7700
Ready for test on STG

— sequence the 23 bebas-neue-pro lines and the 2 Montserrat lines with it.

- package.json/lock — one owner per sprint (

ISTL-7698
Ready for test on STG

"npm markerclusterer", 

ISTL-7711
Ready for FE

"Remove unused npm packages" and "Semver-minor and patch updates").

- Open question: design — Poppins or Inter for Material controls (select/dialog/expansion) and --primary-font-family.

- Open question: design — keep Bebas Neue Pro via Typekit (non-blocking) or replace it with the free Bebas Neue without the expanded/semiexpanded cuts.

Dependencies

- Blocked by 

ISTL-7698
Ready for test on STG

— index.html cleanup.

- Blocks 

ISTL-7717
Ready for FE

— Critical CSS.

- Related: 

ISTL-7708
Ready for FE

— One icon system (shared files, merge sequentially).

- Related: 

ISTL-7700
Ready for test on STG

— Third-party CSS (shared files, merge sequentially).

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
1. grep -rn "Roboto|Montserrat" src --include='.scss' --include='.html' returns only Roboto Mono.

2. Network: no request with family=Roboto or family=Montserrat.

3. Visual check: mat-select, mat-dialog, expansion panel, deal-predictor dialog and the event-balance-packages landing render with the chosen family.

4. Network on a cold start: no request to fonts.googleapis.com or fonts.gstatic.com; fonts come from our own domain as media/*.woff2 with a hash, 2 of them via preload.

5. Lighthouse mobile on /leads before/after: FCP/LCP recorded and "Eliminate render-blocking resources" no longer lists Google Fonts or use.typekit.net.

6. npm run build:prod passes the budgets and dist/media contains the woff2 files.

7. No visible layout jump on font swap on the landings, pro-plan, coupon-club and event-balance-packages.

8. /event-balance-packages: headings render in Bebas, with no FOIT longer than a swap.

9. npm run lint and the tests are green.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **блокує** `ISTL-7698` — [Refactor&Optimization] index.html cleanup: dead scripts, ScriptLoaderService, on-demand GSI/Calendly/FB SDK, gtag, markerclusterer *(Ready for test on STG)*
- · **блокує** `ISTL-7717` — [Refactor&Optimization] Critical CSS: split styles.scss into components, move Material overrides to mat.*-overrides() tokens *(Ready for FE)*
- · **пов'язаний** `ISTL-7708` — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule *(Ready for FE)*
- · **пов'язаний** `ISTL-7700` — [Refactor&Optimization] Third-party CSS out of styles.scss and shrink the event-balance-packages Webflow stylesheet *(Ready for test on STG)*

### `ISTL-7698` — [Refactor&Optimization] index.html cleanup: dead scripts, ScriptLoaderService, on-demand GSI/Calendly/FB SDK, gtag, markerclusterer

**блокує**  |  Task  |  Ready for test on STG  |  пріоритет High  |  Karmanov.artem0102

Context

src/index.html (535 lines on dev; edited twice since the plan was written — 1981a6497 Cloudflare nonprod, ced30fad8 

ISTL-7638
Done

— so the plan's line numbers have shifted; the numbers below are current for dev) loads a set of third-party scripts on every page for every user, most of them needed by one component or none at all:

- apis.google.com/js/platform.js (:110) — the old Google Sign-In library that Google has shut down; gapi is not referenced anywhere in the code. Next to it about 80 lines of commented-out scripts that only add noise. …

**Acceptance criteria:**
1. grep -rn gapi src/app returns 0 matches.

2. DevTools → Network on /leads and /auth: no request to apis.google.com.

3. Smoke: login through Google (OAuth redirect and One Tap) works; profile → Account opens.

4. Network on /leads after login: no requests to gsi/client, calendly.com or mm-uxrv.com.

5. Smoke: /auth shows One Tap; signup with the Calendly step works; /subscription → pause → want-to-cancel and call-with-expert render the inline widget; /book-call and /book-demo work; property subscription single → Calendly works; dealspeed homepage fires exactly one request for mm_abf514c0...js.

6. A repeated load() of the same URL inserts no second <script> tag. …

### `ISTL-7717` — [Refactor&Optimization] Critical CSS: split styles.scss into components, move Material overrides to mat.*-overrides() tokens

**блокує**  |  Task  |  Ready for FE  |  пріоритет Low  |  Andrii Malamuzh

Context

src/styles.scss has grown to 4423 lines (3971 in the plan), plus 4 assets/css/* files in angular.json styles (ripple, button, ams-button, ai-button). The built styles.css on dev is 192 KB and is loaded and parsed before first render on every page, while a given page needs 10–20 % of it. ::ng-deep 1073 and !important 573 in SCSS (395 in src/app) — moving styles into components without cleaning these up will make something come loose on another page. This is the last task of the plan precisely because it rewrites styles.scss entirely. …

**Acceptance criteria:**
1. grep cE "\.(mat|mdc)" src/styles.scss src/theme/*.scss — before/after numbers recorded in the PR; the remainder is documented in CLAUDE.md as a known risk for the next Material upgrade.

2. Visual smoke of the Material components: buttons, form-field, select, dialog, snackbar, datepicker, radio, expansion panel, slide-toggle on desktop and mobile — no visual difference.

3. ng build -configuration production → dist/stl/browser/styles*.css size recorded before/after (reference point: 192 KB before 

ISTL-7700
Ready for test on STG

); the after value is 50–70 % below the value measured after 

ISTL-7700
Ready for test on STG

. …

### `ISTL-7708` — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

**пов'язаний**  |  Task  |  Ready for FE  |  пріоритет Medium  |  Ilya Bielov

Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through app-icon come from 14 separate sprites in src/assets/icons (400 KB in total; menu-icons.svg alone is 135 KB for 73 symbols — unoptimized paths straight from an editor). 200 of the 419 <app-icon> usages pass file="…" (lucide-icons 59, header-icons 33, automatch-icons 22, icons 22, base-icons 21, lead-item-icons 17, menu-icons 12, the rest minor), and 6 more use a dynamic [file]. 31 id}}s are duplicated across files with different drawings ({{plus ×5, wallet ×4, settings / close / chevron-right / question / minus / phone / heart / cart ×3). The browser fetches each sprite …

**Acceptance criteria:**
1. grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l → 0; ls src/assets/icons → 1 (or 2) files; grep -rn "assets/icons/" src shows no reference to a deleted sprite.

2. ls -l src/assets/icons — the whole set is 120–180 KB.

3. DevTools Network on /leads → /auto-match → /game-mode → admin: one icons.svg request per session, then from cache; no empty icon anywhere.

4. Verification script: every name= in the templates has a symbol in the sprite; every symbol is used at least once.

5. grep -rl 'app-svg-icons|SvgIconsComponent' src/app returns 0 files; the svg-icons folder no longer exists.

6. grep -rEo '<mat-icon\b' src/app | wc -l → 0; grep -n 'Material+Icons' src/index.html → 0. …

### `ISTL-7700` — [Refactor&Optimization] Third-party CSS out of styles.scss and shrink the event-balance-packages Webflow stylesheet

**пов'язаний**  |  Task  |  Ready for test on STG  |  пріоритет High  |  Karmanov.artem0102

Context

Two stylesheets ship far more CSS than the screens that use them need.

src/styles.scss imports third-party styles globally that only a few screens need: lines 2–3 (driver.js/dist/driver.css + assets/scss/driver-js, ~15 KB), line 14 (leaflet/dist/leaflet.css, 15 KB), lines 15–16 (Uploadcare uc-file-uploader-regular.min.css and -minimal.min.css, 76 KB each). All of it is still there on dev; minimal is dead — file-uploader.component.html:14 uses only <uc-file-uploader-regular>. The built styles.css is 192 KB and loads on every page for every user. …

**Acceptance criteria:**
1. ng build -configuration production: size of dist/stl/browser/styles*.css before/after (now 192 KB; about 170 KB less in total); no component-styles warning; the CSS part of the event-balance-packages page chunk is recorded in the ticket.

2. grep -n 'uploadcare|leaflet|driver' src/styles.scss returns nothing.

3. wc -c src/app/pages/event-balance-packages/event-balance-packages.component.scss before/after: 848 KB → ≤ 100 KB.

4. Smoke: file upload in issue-create, homepage2-edit, affiliation2-w8 (uploader in light and dark theme); map in lead-item-map, comping, chat, order-modal-lead; tour in the leads filters and AI search — styles present, popups/overlays not unstyled. …

## Development (PRs / branches — Jira dev panel)

- **#890** `MERGED` — [ISTL-7700] refactor(styles): move third-party CSS out of the global stylesheet
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/890  ·  `feature/ISTL-7700-third-party-css-out-styles` → `dev`  ·  updated 2026-10-07
- **#885** `MERGED` — [ISTL-7699] feat(fonts): self-host Poppins and Inter, drop Google Fonts and Typekit
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/885  ·  `feature/ISTL-7699-self-host-fonts` → `dev`  ·  updated 2026-10-07
- branch `feature/ISTL-7699-self-host-fonts` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7699`; context+captions: `attachments/INDEX.md`)

- `34039` ISTL-7699-FE-IMPACT.md — application/octet-stream — 12634 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

Every page loads four font families from two third-party domains, and two of the links block rendering. Poppins (420 mentions in SCSS) is loaded through a render-blocking {{<link>}} from Google Fonts ({{src/index.html:76–78}}); Inter (403 mentions) through a non-blocking one ({{:103}});
  - after:  h2. Context

Every page loads four font families from two third-party domains, and two of the links block rendering. Poppins (420 mentions in SCSS) is loaded through a render-blocking {{<link>}} from Google Fonts ({{src/index.html:76–78}}); Inter (403 mentions) through a non-blocking one ({{:103}});
- **Acceptance criteria** edited by Dmytro Ovcharenko *(2026-09-29)*
  - after:  # {{grep -rn "Roboto\|Montserrat" src --include='*.scss' --include='*.html'}} returns only {{Roboto Mono}}.
# Network: no request with {{family=Roboto}} or {{family=Montserrat}}.
# Visual check: mat-select, mat-dialog, expansion panel, deal-predictor dialog and the event-balance-packages landing ren
- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

Every page loads four font families from two third-party domains, and two of the links block rendering. Poppins (420 mentions in SCSS) is loaded through a render-blocking {{<link>}} from Google Fonts ({{src/index.html:76–78}}); Inter (403 mentions) through a non-blocking one ({{:103}});
  - after:  h2. Context

Every page loads four font families from two third-party domains, and two of the links block rendering. Poppins (420 mentions in SCSS) is loaded through a render-blocking {{<link>}} from Google Fonts ({{src/index.html:76–78}}); Inter (403 mentions) through a non-blocking one ({{:103}});
- 👤 assignee changed 5× — latest — → **Ilya Bielov** by Karmanov.artem0102 *(2026-10-12)*

_Status: 8 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7711`

## Comments (chronological, full — raw)

- **Karmanov.artem0102** *(2026-10-12)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

QA — один запрос к Google Fonts всё ещё остался: форма оплаты Stripe

Простыми словами: тикет убрал Google Fonts везде, где мы искали, но страницы оплаты по-прежнему просят у Google шрифт Poppins. Мы его там не грузим сами — мы говорим Stripe сходить за ним. В итоге на любой странице с формой карты браузер пользователя всё равно обращается к fonts.googleapis.com и fonts.gstatic.com, то есть ровно к тому, от чего тикет должен был избавить (скорость + аргумент про GDPR из описания).

Почему греп из AC 1 это не поймал: греп ищет по .scss и .html. А эта строка живёт в .ts-файле, и сам файл не входил в PR #885 — поэтому ничего не подсветилось.

Где именно:

src/app/modules/stripe-payment/stripe-fonts.ts:9

cssSrc: 'https://fonts.googleapis.com/css2?family=Poppins:wght@400;500&display=swap'

Это значение передаётся в группу Stripe Elements, и Stripe подгружает его уже внутри своего iframe. Отдельно: докстринг этого файла говорит «Same Poppins the shell loads in index.html» — после этого тикета это больше не так.

Как воспроизвести (dev):

1. Открыть чистый разлогиненный профиль браузера с пустым кешем (залогиненного пользователя роут редиректит на /coupon-club)

2. Открыть DevTools → Network и включить показ запросов из всех фреймов — это легко пропустить: файлы шрифтов тянет iframe js.stripe.com, и при фильтре по верхнему фрейму не видно вообще ничего

3. Перейти на https://dev.is2l.net/coupon-club-checkout

4. Дождаться отрисовки полей карты / адреса

5. Отфильтровать список запросов по fonts.

Ожидаемый результат: нет запросов к fonts.googleapis.com / fonts.gstatic.com (AC 4 — «шрифты приходят со своего домена»).

Фактический результат: три запроса к Google:

- https://fonts.googleapis.com/css2?family=Poppins:wght@400;500&display=swap → 200, уходит из верхнего фрейма (stripe.js сначала читает cssSrc из родительского документа)

- https://fonts.gstatic.com/s/poppins/v24/pxiEyp8kv8JHgFVrJJfecnFHGPc.woff2 (Poppins 400) → 200, уходит из iframe Stripe

- https://fonts.gstatic.com/s/poppins/v24/pxiByp8kv8JHgFVrLGT9Z1xlFd2JQEk.woff2 (Poppins 500) → 200, тот же iframe

Затронутые страницы (всё, что монтирует Stripe Elements): /coupon-club-checkout, /coupon-club-quiz, /auto-match-signup, регистрационная карточка auto-match подписки, subscription2-edit и шаг оплаты при покупке лида. Потребители: address-element.component.ts:71, auto-match-subscription-registration-card/*.component.ts:114.

Важно про фикс — это не удаление одной строки. Stripe нужен публично доступный URL в cssSrc; наши локальные правила @font-face он из своего iframe прочитать не может. Варианты примерно такие: отдавать маленький same-origin CSS-файл, который ссылается на наши собственные media/*.woff2, либо убрать cssSrc совсем и дать форме Stripe уехать в системный шрифт.

Чей это фикс? Файл вне PR #885, так что это не регрессия данного тикета — это пробел, который цель тикета вскрыла. Нужно решить: доделываем здесь или выносим в отдельный тикет. Пока вопрос не закрыт, AC 4 нельзя засчитать как пройденный.

Всё остальное в рефакторе шрифтов на dev сходится: self-hosted Poppins/Inter отдаются со своего домена как хешированные media/*.woff2 с immutable-кешем, ровно два preload, ноль Typekit, ноль Roboto/Montserrat, latin-ext подгружается только когда на экране реально есть CE/турецкие символы, вёрстка не ломается ни на лендингах, ни на pro-plan, coupon-club, Material-контролах и таймпикере.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 2 PR(s), 1 branch(es)
- [x] Related tickets fetched — 4/4 deep
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 20 events, 3 content edit(s), 5 assignee move(s), 0 reopen(s), 8 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 1 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
