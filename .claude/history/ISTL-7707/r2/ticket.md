---
ticket: ISTL-7707
type: Task
generated: 2026-10-27T08:01:22+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7707 — [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7707

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-09-28  |  **Updated:** 2026-10-27  |  **Labels:** Reopen

## Description

Context

src/assets (56 MB, of which img is 51 MB) is copied into dist in full by every angular.json configuration (angular.json:44; dist/stl/browser/assets/img is 52 MB). A check on dev (2026-09-25) by full file name across src/app, index.html, manifest.json, styles.scss, assets/css, angular.json and ngsw-config.json found that 126 of the 288 files in img are referenced nowhere — ~40.6 MB. The largest: autobuy-no-lead2.svg 21.2 MB, promo-banner-image.png 1.7, premium-preview.svg 1.6, auth.png 1.55, july-sale.svg 1.06, ai-summary-logo.svg and ai-analyzed-2.svg 0.93 each, premium-video.png 0.89, balance-package-gradient.png 0.76, christmas/NewYearSuperBoost*.png (4 files), new-locked-photo-mini.svg, confeti.svg/confeti2.svg, map-rent-blurred.svg, auth-desctop/mobile/info-mobile/screen.svg, cc-club-member-pay.png, premium-mobile.svg, premium-preview-mob.svg, premium-preview.jpg, issues-banner.webp, home1.jpg, home2.webp, testhouse.jpg, signup-steps-bg.png. Next to them, src/assets/js/ckeditor5/ckeditor.js.map (1 171 090 bytes) ships to prod alongside the vendored ckeditor.js, whose line 6 carries //# sourceMappingURL=ckeditor.js.map, so a browser with DevTools open downloads it as well. CKEditor is deliberately not upgraded (CLAUDE.md gotcha 17) — the file stays vendored; the npm package ckeditor5 stays as the source of types (homepage2-edit.component.ts:23). Plan section 1.1 had the map at Medium ("public source map"), section 3.2 at Low; Low is right — CKEditor is open source, the map reveals nothing, the only effect is deploy size.

Of the images that are in use, five are heavy. Verified on dev: coupon-club-quiz/paywall-progress.png 1,317 KB (pages/coupon-club-quiz/components/quiz-paywall/quiz-paywall.component.html:160, already ngSrc); deal-predictor-dialog-mobile.png 870 KB and deal-predictor-dialog-desktop.png 669 KB (core/components/main/deal-predictor-dialog/deal-predictor-dialog.component.html:4, 13, ngSrc, one of them loads depending on windowWidth); premium-phone.svg 604 KB (background in pages/pro-plan/pro-plan.component.scss:135, 280) — about 3.5 MB together on payment/upsell screens, and all the in-use images over 300 KB apart from at-video.webm (video, untouched) and src/assets/sphere.gif: 1 688 KB, an animated GIF with a single usage in shared/components/lead-ai-analyzed-text-dialog/lead-ai-analyzed-text-dialog.component.html:7. A GIF is decoded frame by frame on the CPU with no hardware acceleration; on low-end phones this is a typical cause of "the dialog lags". Per the plan, on 4G every extra MB adds 1–2 s to that screen's LCP.

Loading is not optimised either: on dev there are 298 <img> tags in 157 templates. ngSrc is already on ~70 of them (43 files; NgOptimizedImage is imported in 46 components — the plan saw 12), loading="lazy" on 107. The remaining ~228 images load immediately, including those several screens below the fold. NgOptimizedImage sets loading="lazy", fetchpriority and decoding="async" automatically and requires width/height (removes CLS). IMAGE_CONFIG / IMAGE_LOADER are not configured.

For users: about 85 % less image weight on the coupon-club quiz paywall, in the Deal Predictor dialog and on pro-plan; about 1.5 MB less and no CPU decoding when the AI dialog opens; 50–80 % less image traffic on the first screen of a typical page (plan estimate) and a lower CLS. Unused files and the map are never requested by users, but for the team dist/ goes from ~56 MB of assets to ~16 MB (plan estimate, about −70 %) plus 1.1 MB less on every deploy: shorter aws s3 sync and CloudFront invalidation in all 4 pipelines, less copying in ng build, less junk in S3 / CloudFront invalidation, and one image convention instead of three. Delete what is dead, stop shipping the map, convert the heavy files, replace the GIF, and put every remaining <img> on ngSrc.

Changes

The sub-sections below map 1:1 to separate PRs, in execution order (steps 1 → 2 → 3 → 4 → 5).

FE — ispeedtolead-fe

1. Delete unused image assets from src/assets/img (~40 MB)

- Write a script (not committed): for every file in src/assets/img/* search the full name with extension (grep -F) in {{src//.
{ts,html,scss,css,json,js}
}}, angular.json, ngsw-config.json; separately check template strings like {{img/$

{…}
}} and assets/img/' + name — keep files that match such prefixes.

- Check the dealspeed configuration in angular.json (separate assets / fileReplacements) — do not delete brand files.

- Do NOT delete: img/coupon-club/coupon-club-about-*.svg (used in pages/coupon-club/legacy/variant-b/sections/coupon-club-about/); img/icons/android-chrome-512x512.png — 0 references even in src/manifest.json, but keep until PWA icons are checked by hand (browsers may pick it up by convention).

- Delete the rest of the list; for doubtful ones (christmas/, dealspeed-banner-, report-0*, packages-help*) get a quick confirmation from design/marketing that they are not planned to return.

- Optional: add an npm script assets:unused with this grep so the folder does not fill up again.

2. Exclude ckeditor.js.map from production build assets

- Delete src/assets/js/ckeditor5/ckeditor.js.map.

- Remove the //# sourceMappingURL=ckeditor.js.map line from src/assets/js/ckeditor5/ckeditor.js (so DevTools does not 404 on it).

- Alternative, if the map should stay in the repo for debugging: in angular.json replace "src/assets" with {{
{ "glob": "**/*", "input": "src/assets", "output": "assets", "ignore": ["**/*.map"] }
}} — in every build configuration (default + dealspeed).

- Check that ngsw-config.json does not reference .map.

3. Convert heavy in-use images (quiz paywall, Deal Predictor, pro-plan) to WebP and run svgo on premium-phone.svg

- paywall-progress.png → WebP (target 120–200 KB); update the path in quiz-paywall.component.html:160; keep width/height for ngSrc.

- deal-predictor-dialog-mobile.png / -desktop.png → WebP (target 80–120 KB each); update deal-predictor-dialog.component.html:4, 13.

- premium-phone.svg → svgo (check whether it embeds a raster; if it does, convert to WebP); update pro-plan.component.scss:135, 280.

- Delete the old PNGs from src/assets/img in the same PR (do not keep both versions).

4. Replace sphere.gif in AI analyzed text dialog with webm or Lottie

- Get the animation source from design (Lottie JSON or video), or agree on a static SVG/WebP instead of an animation.

- webm option: <video autoplay muted loop playsinline> with webm (+ mp4 for Safari if needed), target 100–200 KB. Lottie option: check whether a Lottie player is already in the bundle (grep -rn lottie package.json src/app); if not, do not add a new package for one dialog — use webm.

- Delete src/assets/sphere.gif.

5. Adopt NgOptimizedImage (ngSrc) with lazy loading for below-the-fold images

- Collect the list: grep -rnE '<img\b' src/app --include='.html' | grep -v ngSrc; exclude -old components (kept for A/B — do not touch until the decision) and base64 / data: src (NgOptimizedImage is not for base64, CLAUDE.md).

- Priority order: lazy pages with large images (landings, pro-plan, coupon-club-quiz, event-balance-packages, closers-community, auto-match-landing), then leads-list / lead-item, then admin (or leave admin for later together with icons).

- For every <img>: ngSrc + explicit width/height (or fill for backgrounds), priority only for the LCP image of the first screen; dynamic [src] → [ngSrc].

- Import NgOptimizedImage into standalone components / modules where it is missing.

- Ship as small PRs per directory (pages/<feature>), rebasing before each merge.

Out of scope

- AVIF — not without a separate decision; WebP is enough and carries less cache/CDN risk.

- *-old components — untouched until the A/B decision.

- base64 / data: images — NgOptimizedImage does not apply to them.

- at-video.webm — video, untouched.

Technical notes

- Order inside the ticket: step 1 first — it touches no code, only src/assets/img, and blocks nothing, but it must run before steps 3 and 5 so that dead files are not converted or put on ngSrc and the lists do not get mixed up. Step 2 in the same PR as step 1 or right after it (same src/assets folder). Step 3 after step 1 is merged (different files in the same folder, git will merge; the files are verified as in use, nothing dead is being converted). Step 4 after step 1 (different files in src/assets; waits for the animation source from design). Step 5 last, after step 1 (do not touch dead assets) and step 3 (do not edit the same tags twice), preferably after 

ISTL-7711
Test on dev

so that dead templates are not edited.

- The angular.json variant of step 2 overlaps 

ISTL-7696
Done

(budgets) and 

ISTL-7709
Dev Backlog

(includePaths) — same file, different keys, do them sequentially.

- Step 5: template conflicts with 

ISTL-7708
Code review

(FA → app-icon in the same html) and 

ISTL-7705
Done

(admin boundary, git mv of admin components) — do admin directories after 

ISTL-7705
Done

is merged, or exclude them. 

ISTL-7713
Dev Backlog

(standalone and signal input schematics) means a merge freeze — do not keep open PRs of this step while the schematics run.

- Open question: design — provides the animation source (Lottie/video) for the AI analyzed text dialog or approves a static replacement; product — is an animation needed at all.

Dependencies

- Related: 

ISTL-7708
Code review

— One icon system (shared files, merge sequentially).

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
1. du -sh src/assets/img before/after: 51 MB → ~10–12 MB; npm run build:prod and npm run build:dev are green; the size of dist/*/assets is recorded in the ticket.

2. Smoke on key pages (auth/signup, leads, premium, coupon-club, issue-create, dealspeed build): no 404 on assets/img/* in the console.

3. Prod: one week after release, CloudFront/S3 logs show no 404s under assets/img.

4. ng build --configuration production && ls dist/stl/browser/assets/js/ckeditor5/ → only ckeditor.js (+ translations); the editor opens in email-campaigns body, property-create and homepage2-edit with no 404 for .map in the console; after deploy to dev curl -I https://<dev-host>/assets/js/ckeditor5/ckeditor.js.map → 403/404.

5. ls la src/assets/img/coupon-club-quiz/paywall-progress.* src/assets/img/deal-predictor-dialog* src/assets/img/premium-phone.* shows the new sizes within the targets (120–200 KB, 80–120 KB each) and no leftover PNGs.

6. Lighthouse / Network on the /coupon-club-quiz paywall, the Deal Predictor dialog and /pro-plan: image request size and LCP recorded before/after; visual check: no compression artefacts on the light paywall background; the pro-plan background renders on desktop and mobile.

7. The new AI-dialog asset is at most 200 KB; a Performance trace in Chrome DevTools with the dialog open shows no constant decode load on the main thread; on iOS Safari and Android Chrome the animation plays and autoplay is not blocked (muted + playsinline).

8. grep -rhoE '<img\b' src/app --include='.html' | wc -l vs grep -rhoE '\bngSrc\b' src/app --include='.html' | wc -l — every <img> except base64 and *-old uses ngSrc.

9. Lighthouse on /leads and on 2–3 landings: "Defer offscreen images" and "Image elements do not have explicit width and height" pass; CLS before/after recorded.

10. Console has no NG02952 / NG02955 (NgOptimizedImage warnings about sizes / priority).

11. npm run lint and npm test are green.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **пов'язаний** `ISTL-7708` — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule *(Code review)*

### `ISTL-7708` — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

**пов'язаний**  |  Task  |  Code review  |  пріоритет Medium  |  Ilya Bielov

Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through app-icon come from 14 separate sprites in src/assets/icons (400 KB in total; menu-icons.svg alone is 135 KB for 73 symbols — unoptimized paths straight from an editor). 200 of the 419 <app-icon> usages pass file="…" (lucide-icons 59, header-icons 33, automatch-icons 22, icons 22, base-icons 21, lead-item-icons 17, menu-icons 12, the rest minor), and 6 more use a dynamic [file]. 31 id}}s are duplicated across files with different drawings ({{plus ×5, wallet ×4, settings / close / chevron-right / question / minus / phone / heart / cart ×3). The browser fetches each sprite …

**Acceptance criteria:**
1. grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l → 0; ls src/assets/icons → 1 (or 2) files; grep -rn "assets/icons/" src shows no reference to a deleted sprite.

2. ls -l src/assets/icons — the whole set is 120–180 KB.

3. DevTools Network on /leads → /auto-match → /game-mode → admin: one icons.svg request per session, then from cache; no empty icon anywhere.

4. Verification script: every name= in the templates has a symbol in the sprite; every symbol is used at least once.

5. grep -rl 'app-svg-icons|SvgIconsComponent' src/app returns 0 files; the svg-icons folder no longer exists.

6. grep -rEo '<mat-icon\b' src/app | wc -l → 0; grep -n 'Material+Icons' src/index.html → 0. …

## Development (PRs / branches — Jira dev panel)

- **#925** `MERGED` — [ISTL-7707] perf(images): delete unused assets and serve images as WebP through NgOptimizedImage
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/925  ·  `feature/ISTL-7707-images-assets-delete-unused-40` → `dev`  ·  updated 2026-10-26
- branch `feature/ISTL-7707-images-assets-delete-unused-40` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7707`; context+captions: `attachments/INDEX.md`)

- `34139` ISTL-7707-FE-IMPACT.md — application/octet-stream — 14370 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

{{src/assets}} (56 MB, of which {{img}} is 51 MB) is copied into {{dist}} in full by every {{angular.json}} configuration ({{angular.json:44}}; {{dist/stl/browser/assets/img}} is 52 MB). A check on dev (2026-09-25) by full file name across {{src/app}}, {{index.html}}, {{manifest.json}},
  - after:  h2. Context

{{src/assets}} (56 MB, of which {{img}} is 51 MB) is copied into {{dist}} in full by every {{angular.json}} configuration ({{angular.json:44}}; {{dist/stl/browser/assets/img}} is 52 MB). A check on dev (2026-09-25) by full file name across {{src/app}}, {{index.html}}, {{manifest.json}},
- **Acceptance criteria** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: # {{du -sh src/assets/img}} before/after: 51 MB → ~10–12 MB; {{npm run build:prod}} and {{npm run build:dev}} are green; the size of {{dist/*/assets}} is recorded in the ticket.
# Smoke on key pages (auth/signup, leads, premium, coupon-club, issue-create, dealspeed build): no 404 on {{assets/img/*}}
  - after:  # {{du -sh src/assets/img}} before/after: 51 MB → ~10–12 MB; {{npm run build:prod}} and {{npm run build:dev}} are green; the size of {{dist/*/assets}} is recorded in the ticket.
# Smoke on key pages (auth/signup, leads, premium, coupon-club, issue-create, dealspeed build): no 404 on {{assets/img/*}}
- **description** edited by Dmytro Ovcharenko *(2026-09-29)*
  - before: h2. Context

{{src/assets}} (56 MB, of which {{img}} is 51 MB) is copied into {{dist}} in full by every {{angular.json}} configuration ({{angular.json:44}}; {{dist/stl/browser/assets/img}} is 52 MB). A check on dev (2026-09-25) by full file name across {{src/app}}, {{index.html}}, {{manifest.json}},
  - after:  h2. Context

{{src/assets}} (56 MB, of which {{img}} is 51 MB) is copied into {{dist}} in full by every {{angular.json}} configuration ({{angular.json:44}}; {{dist/stl/browser/assets/img}} is 52 MB). A check on dev (2026-09-25) by full file name across {{src/app}}, {{index.html}}, {{manifest.json}},
- **description** edited by Anna Kurkotova *(2026-09-28)*
  - before: h2. Context

{{src/assets}} (56 MB, of which {{img}} is 51 MB) is copied into {{dist}} in full by every {{angular.json}} configuration ({{angular.json:44}}; {{dist/stl/browser/assets/img}} is 52 MB). A check on dev (2026-09-25) by full file name across {{src/app}}, {{index.html}}, {{manifest.json}},
  - after:  h2. Context

{{src/assets}} (56 MB, of which {{img}} is 51 MB) is copied into {{dist}} in full by every {{angular.json}} configuration ({{angular.json:44}}; {{dist/stl/browser/assets/img}} is 52 MB). A check on dev (2026-09-25) by full file name across {{src/app}}, {{index.html}}, {{manifest.json}},
- **Acceptance criteria** edited by Anna Kurkotova *(2026-09-28)*
  - after:  # {{du -sh src/assets/img}} before/after: 51 MB → ~10–12 MB; {{npm run build:prod}} and {{npm run build:dev}} are green; the size of {{dist/*/assets}} is recorded in the ticket.
# Smoke on key pages (auth/signup, leads, premium, coupon-club, issue-create, dealspeed build): no 404 on {{assets/img/*}}
- 👤 assignee changed 5× — latest — → **Ilya Bielov** by Karmanov.artem0102 *(2026-10-27)*

_Status: 10 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7696`
- `ISTL-7705`
- `ISTL-7709`
- `ISTL-7711`
- `ISTL-7713`

## Comments (chronological, full — raw)

- **Karmanov.artem0102** *(2026-10-27)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

Код цель закрывает. Но если команда проверяет AC буквально на задеплоенном dev (curl .map → 404, «минус ~40 MB»), это упрётся в D-DEPLOY-1 — деплой не удаляет старые ключи. То есть:

- принимать по коду — да, всё сделано правильно;

- «освобождение места / 404 старых URL» на деплое — не достигнуто, пока не починят деплой (--delete).
- **Karmanov.artem0102** *(2026-10-27)*: D-DEPLOY-1 — почему «освобождение места / 404 старых URL» на деплое не достигнуто (подробно)

Суть. Код 

ISTL-7707
FE In progress

удаляет ~40 MB ассетов из репозитория корректно, но на задеплоенном dev эти файлы остаются доступны (HTTP 200) и место в бакете не освобождается. То есть цель оптимизации выполнена в коде, но не на деплое.

Почему (подтверждено по CI). Деплой-экшен .github/actions/deploy-s3 выкладывает статику так:

- assets/, img/ и прочие build-файлы → через aws s3 sync без флага --delete;

- JS/CSS/map → отдельными aws s3 cp в корень.

s3 sync без --delete только добавляет новые объекты и никогда не удаляет из бакета те, что исчезли из сборки. Поэтому все старые .png/.gif/.map, которые убрал 7707, продолжают лежать в бакете dev-ispeedtolead-com рядом с новыми .webp.

CloudFront-инвалидация / на деплое *есть, но она лишь сбрасывает edge-кэш, а не удаляет объекты из S3 — после неё старые URL всё равно отдают 200.

Как воспроизвести. curl -I по старому пути на dev (напр. .../assets/img/.../sphere.gif или ckeditor.js.map) → 200, реальный content-type (image/*), content-length = точный старый размер (напр. sphere.gif = 1 687 672 B). Нюанс: несуществующий путь на этом SPA отдаёт 200 text/html (fallback index.html, НЕ 404) — поэтому проверять надо по content-type/размеру, а не по коду ответа.

Что это значит для AC:

- AC1 «освободить ~40 MB» — на деплое не выполнено (в коде — да);

- AC4 «curl .map → 404» — буквально не выполняется (отдаёт 200);

- AC2/AC3 «нет 404 на assets» — проходят тривиально и регресс не ловят (missing → 200 text/html).

Что нужно, чтобы починить:

1. Постоянно: добавить -delete в шаги Upload assets/ и Upload repo /img экшена deploy-s3. Править в Terraform-шаблоне (из него генерится action.yml): ispeedtolead-terraform → modules/nonprod/templates/actions/ci-frontend-branch/deploy-s3/action.yml.tftpl. Шаблон общий для nonprod → чинит dev/qa/stage разом. -delete по префиксу assets/ безопасен: JS/CSS в корне грузятся отдельными cp и не затрагиваются.

2. Разово: вычистить уже лежащие orphan-ключи из dev-ispeedtolead-com (либо s3 sync … --delete из свежего build:dev строго по префиксу assets/).

3. Прод: проверить production-ci.yml — если механизм тот же, на проде ~40 MB тоже не освободятся и AC3 окажется бессмысленным.

4. CloudFront-инвалидация уже есть — добавлять не нужно.

Важно: для пользователей безвредно — приложение ссылается только на новые пути. Это storage-гигиена и выполнение цели оптимизации «по факту», а не функциональный дефект кода 7707 (первопричина — общий деплой-механизм, не исходник тикета).

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 2/2
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 22 events, 5 content edit(s), 5 assignee move(s), 0 reopen(s), 10 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 5 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
