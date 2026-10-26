# ISTL-7707 — [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-14** · PR [#925](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/925) → `dev` · branch `feature/ISTL-7707-images-assets-delete-unused-40` · commit `e6c74de25`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
The app shipped about 51 MB of images under `src/assets/img`, most of them unused, and many in-use images were heavy PNG/JPG files loaded without dimensions. This ticket:
- **Deletes the unused images.** 201 files under `src/assets/img` are gone. Also gone are the vendored CKEditor source map, `sphere.gif` and `sphere-animation.json`. `src/assets/img` drops from ~51 MB to **6.08 MB**, and the built `dist/stl/browser/assets` is 8.35 MB on prod, dev and dealspeed alike.
- **Converts every remaining PNG/JPG under `src/assets/img` to WebP.** The exceptions are `icons/**` (PWA manifest icons) and `logo.png` (the backend push-notification icon). Heavy images were re-encoded at ≈2× their largest display size, WebP q50–65.
- **Shrinks the AI dialog sphere:** `sphere.gif` (1.69 MB) becomes an animated `sphere.webp`, 60×60, 86 KB.
- **Renders every remaining `<img>` through NgOptimizedImage** (`ngSrc`) with explicit `width`/`height`. That includes admin pages, templates that are not rendered today, and the `*-old` components. First-screen hero/LCP images get `priority`, and the app preconnects to the files origin.
- **Adds `npm run assets:unused`.** It lists any image under `src/assets/img` that nothing references, so the folder cannot silently refill.

Nothing behaves differently for the user. Pages load less image weight, and the dev console no longer shows the NgOptimizedImage warnings NG02952 (aspect ratio) and NG02955 (LCP image without priority) on the touched routes.

## Why it was built this way
- **Deletion is decided by references, with a keep-list.** A file is kept when its basename appears as a whole name in `src` (ts/html/scss/css/json/js), `angular.json` or `ngsw-config.json`, when a dynamic `assets/img/…` prefix covers it, or when it is on the keep-list. Whole name means `applogo.png` does not keep `logo.png`. Before deleting, the backend repos and the dev DB content collections (settings, email templates, popups, banners, upsales, texts, newsletters, posts) were searched for `assets/img/`. Only two files are referenced from outside the FE, and both are kept on purpose:
  - `logo.png`: `ispeedtolead-be` `pushes/send.js` uses it as the push icon.
  - `coffer-icon.svg`: the email fallback icon in `controllers/leads.js`.

  Deleting by a hand-made list was rejected because nobody could re-check it later. The script makes the result reproducible.
- **One WebP file at ≈2× display size, no srcset.** This follows the image guide agreed with Dmytro: WebP q50–65, `width`/`height` always, `ngSrc` with a single 2× file. It also rules out `ngSrcset`, a custom `IMAGE_LOADER`, and `<picture>`/`image-set()`. The goal is fewer variants to maintain. Responsive variants can be added later per image if a page needs them.
- **`icons/**` and `logo.png` stay PNG.** The PWA manifest and the backend push service request those exact paths and formats.
- **User-uploaded images of unknown aspect are not put through NgOptimizedImage.** These are about 10 tags, for example the `/leads` banners uploaded from admin. Uploaded files carry no stored dimensions, so `ngSrc` would need invented `width`/`height` or forced `fill` boxes, and either would distort the image. These tags stay plain `<img>` with `loading="lazy" decoding="async"`. base64 images stay plain too.
- **`priority` goes only on the image that is actually the LCP**, per viewport where they differ. `/auto-match-landing` is the one place where the LCP candidate swaps between desktop (welcome illustration) and mobile (phone frame), so both carry `priority`. The accepted trade-off: at 390 px the welcome SVG (224 KB) is fetched eagerly although it is hidden. Rendering it only on desktop would avoid that. It was deferred as not worth another round. The closer-program member banner uses that pattern already (`@if (isDesktop())`).
- **The preconnect to `environment.files` is added at runtime** in an app initializer, not hard-coded in `index.html`. The files origin differs per environment, and NgOptimizedImage warns when a `priority` image's origin has no preconnect.
- **The vendored CKEditor `ckeditor.js.map` is deleted together with its `sourceMappingURL` comment.** Deleting only the map makes every source-mapped build (dev, test, stage, qa) warn about a missing map.
- **`premium-phone` and the pro-plan phone background were removed rather than converted.** The `.premium-start-type-start` rules on `/pro-plan` turned out to be dead CSS.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
None — internal only. Every page renders the same images. They are lighter files, loaded with the right priority and dimensions.

On the dev serve, mobile LCP went down on all four measured routes:

| Route | LCP before → after |
|---|---|
| guest `/` | 4.36 s → 3.90 s |
| guest `/get-leads` | 4.33 s → 3.71 s |
| wholesaler `/leads` | 5.23 s → 4.19 s |
| guest `/auth/login` | 3.50 s → 3.02 s |

The initial bundle is unchanged (+5 KB, 0%). These are dev-serve numbers, not prod, and they vary ±10–15% between runs. The before/after span includes a rebase onto newer `main`, so not all of the difference belongs to this ticket.

## Visual changes
None intended. One deliberate correction: the `/auto-match-landing` demo illustration (`at-demo-details.svg`) used to be stretched vertically. Its markup said 408×230 for a 440×194 file. It now renders in its own proportions (408×180), 50 px shorter.

## Risk & regressions
- **A deleted image still referenced from somewhere the search could not see**, such as an external email, an old cached page or a third-party embed, now returns 404. The backend repos and the dev DB content were checked. The remaining check is the CDN: watch CloudFront 404s on `/assets/img/*` for a week after the release.
- **Old `.png`/`.jpg` URLs** of converted images are gone. Anything that cached or bookmarked an exact asset URL gets 404. The app itself references only the new `.webp` paths. The service worker already caches `*.webp`.
- **Wide template change, 126 templates.** Every `<img>` moved to `ngSrc`, so a wrong `width`/`height` would show as a distorted image or a dev-console NG02952. The touched routes were swept at 1440 and 390 with no diagnostics, and the unit suite is green.
- **Admin and `*-old` templates were migrated too.** Expect merge conflicts with any parallel ticket that moves or deletes those files.
- No feature flag. WebP decodes in every browser the app supports (iOS ≥ 14).

## How to verify
On `dev`, after the release:
1. As a guest, open `/`, `/get-leads`, `/auth/login`, `/coupon-club` and `/book-demo` at desktop and mobile width.
2. As a wholesaler, open `/leads`, `/premium`, `/pro-plan`, `/issue-create`, `/closer-program` and `/auto-match`.
3. In DevTools → Network, filter `assets/img`: there should be no 404, and the images should be `.webp` except `logo.png` and the icons.
4. Console: no `NG02952` or `NG02955`.
5. Open any lead's AI analysis dialog. The sphere animates smoothly and the dialog opens without a decode stall.
6. Open a property create/edit page that uses CKEditor. The editor loads, and there is no `ckeditor.js.map` request.

Automated checks:
- The unit suite is green: 1687/1687.
- Builds pass for prod, dev and dealspeed, with no budget warnings.
- The company e2e repo has 4 new tests: `UI-ASSETS-PAGE-01`…`04` in `tests/ISTL/UI/Assets/assets-images.spec.ts`. They cover no missing image and no NgOptimizedImage diagnostic on the key routes, for a freshly registered user.

## Context for whoever picks this up next
- `scripts/assets-unused.sh` (`npm run assets:unused`): list / `--check` / `--delete`. The keep-list (`KEEP=(…)`) says why each entry stays. Adding a file that only the backend or an email references? Add it there with the reason, or the next cleanup deletes it.
- `src/app/app.module.ts:92`: the initializer that adds `<link rel="preconnect">` for `environment.files`. It sits next to the Datadog providers and does not depend on them.
- `src/app/shared/components/lead-ai-analyzed-text-dialog/lead-ai-analyzed-text-dialog.component.html:6`: the sphere is a 60×60 animated WebP through `ngSrc`.
- Invariant: every new `<img>` uses `ngSrc` with `width`/`height` matching the file's aspect ratio. The exceptions are base64 and user uploads of unknown aspect, which stay plain `<img loading="lazy" decoding="async">`. A first-screen hero needs `priority`. A hidden-on-mobile hero should be wrapped in `@if (isDesktop())` (see `closer-program-banner.component.html`) rather than given `priority` unconditionally.
- Trap: NgOptimizedImage only warns in dev mode, and only on the route and audience that actually renders the image. The `/closer-program` landing is visible only to a user without a program, and `/auto-match-landing` only to a user without a subscription. Check those audiences, not just a seeded wholesaler.
- Trap: `angular.json` still copies `src/assets/js/ckeditor5` (≈2.5 MB) into every build, although the editor is bundled through its import and the copy is dead at runtime. Dropping that asset entry would save ≈2.5 MB per deploy. It was left out here because `angular.json` belongs to other in-flight tickets.
- Not done here: a week of CloudFront 404 monitoring after release, and Lighthouse numbers on prod.

## Files changed
- **Added (82):** `assets-unused.sh`, `deal-predictor-dialog.component.spec.ts`, `auth-header.component.spec.ts`, `closer-program-banner.component.spec.ts`, `quiz-paywall.component.spec.ts`, `event-balance-packages-package.component.spec.ts`, `homepage-default-banner.component.spec.ts`, `lead-ai-analyzed-text-dialog.component.spec.ts`, `provider-info.component.spec.ts`, `lead-checkout-upsell-item.component.spec.ts`, `21-day.webp`, `Wholesale-Nationwide-bg.webp` _+70 more_
- **Modified (255):** `package.json`, `app.module.ts`, `header-user.component.html`, `header-user.component.scss`, `header-user.component.ts`, `header-profile-item.component.html`, `header-profile-item.module.ts`, `deal-predictor-dialog.component.html`, `ai-search-icon.component.html`, `fortune-leaderboard.component.ts`, `deal-marketplace-lightbox.component.html`, `deal-marketplace-lightbox.component.scss` _+243 more_
- **Deleted (204):** `1`, `100m-closed-deals.webp`, `21-day.png`, `21-day.svg`, `60daysbonner.svg`, `Check.svg`, `Liquidity-1.png`, `order-complete-house.svg`, `Rj_Bates_III_Jerry_Norton.webp`, `WSL-LOGO.png`, `WSL-LOGO.webp`, `Wholesale-Nationwide-bg.jpg` _+192 more_

<details><summary>diffstat</summary>

```
 src/assets/img/premium-video.png                   | Bin 909620 -> 0 bytes
 src/assets/img/premium.png                         | Bin 36221 -> 0 bytes
 src/assets/img/premium1.png                        | Bin 4884 -> 0 bytes
 src/assets/img/premium2.png                        | Bin 5004 -> 0 bytes
 src/assets/img/promo-banner-image.png              | Bin 1749406 -> 0 bytes
 src/assets/img/property-no-image.jpg               | Bin 7967 -> 0 bytes
 src/assets/img/property-no-image.webp              | Bin 0 -> 446 bytes
 src/assets/img/report-01.png                       | Bin 93641 -> 0 bytes
 src/assets/img/report-03.png                       | Bin 74831 -> 0 bytes
 src/assets/img/report-bonner.jpg                   | Bin 82673 -> 0 bytes
 src/assets/img/report-bonner.webp                  | Bin 0 -> 36792 bytes
 src/assets/img/right.svg                           |   9 -
 src/assets/img/s2l-logo-start.svg                  |  29 --
 src/assets/img/signup-steps-bg.png                 | Bin 54174 -> 0 bytes
 src/assets/img/slide-next.svg                      |   3 -
 src/assets/img/slide-prev.svg                      |   3 -
 src/assets/img/sphere.webp                         | Bin 0 -> 85760 bytes
 src/assets/img/stl-logo-hp.png                     | Bin 6161 -> 0 bytes
 src/assets/img/stl-upsale.png                      | Bin 18402 -> 0 bytes
 src/assets/img/stl.svg                             |   4 -
 src/assets/img/summary-buyer.png                   | Bin 4227 -> 0 bytes
 src/assets/img/svg/better-homes.svg                |   1 -
 src/assets/img/svg/close.svg                       |  10 -
 src/assets/img/svg/rs.svg                          |   1 -
 src/assets/img/svg/titanium.svg                    |   1 -
 src/assets/img/svg/trust-pilot-micro-star.svg      |   1 -
 src/assets/img/svg/unlock.svg                      |   6 -
 src/assets/img/testhouse.jpg                       | Bin 136624 -> 0 bytes
 src/assets/img/tips.png                            | Bin 2133 -> 0 bytes
 src/assets/img/title-companies-icon.png            | Bin 3546 -> 0 bytes
 src/assets/img/title-companies-icon.webp           | Bin 0 -> 2030 bytes
 src/assets/img/ttinv.png                           | Bin 301318 -> 0 bytes
 src/assets/img/ttinv.webp                          | Bin 0 -> 33530 bytes
 src/assets/img/whol-live.png                       | Bin 272891 -> 0 bytes
 src/assets/img/whol-live.webp                      | Bin 207286 -> 0 bytes
 src/assets/js/ckeditor5/ckeditor.js                |   1 -
 src/assets/js/ckeditor5/ckeditor.js.map            |   1 -
 src/assets/sphere-animation.json                   |   1 -
 src/assets/sphere.gif                              | Bin 1687672 -> 0 bytes
 541 files changed, 2011 insertions(+), 3273 deletions(-)
```
</details>
