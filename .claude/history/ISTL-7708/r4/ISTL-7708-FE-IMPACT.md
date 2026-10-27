# ISTL-7708 — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-26** (step 4 added) · PRs [#922](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/922) (step 1, merged), [#938](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/938) (step 2, merged), [#941](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/941) (step 3, merged) and [#956](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/956) (step 4) → `dev` · branch `feature/ISTL-7708-one-icon-system-single-sprite` · commit `7f3359dc0`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Step 1 of 6 of the ticket. The app used to load icons from 14 separate SVG sprites (about 377 KB, 360 symbols, 31 ids duplicated across files), each referenced by its file name and cache-busted by a hand-bumped `?ts=` date. They are now one sprite, `src/assets/icons/icons.svg`, which the production build emits once as `media/icons-<hash>.svg`. The browser downloads it once per session (one HTTP 200, later navigations hit the cache), and a new symbol can no longer render empty for users with an old cached sprite. `<app-icon>` no longer has a `file` input — every icon is `<app-icon name="…">`.

**Step 2 (PR #938, merged).** The legacy `app-svg-icons` component (one 1,833-line template of inline SVG behind `@if` branches) is deleted. Its consumers — the notices in the app shell, the Comping page, the lead detail rows of the old lead card, Game Mode and the checkout upsell — now render `<app-icon>` from the sprite (63 symbols added, incl. 51 `lead-<field>` / `lead-<field>-premium` lead detail symbols). The dead `premium2/premium-welcome` component is deleted as well.

**Step 3 (PR #941, merged).** `<mat-icon>` is gone from `src/app` (65 usages in 30 templates) and `MatIconModule` from every module; the render-blocking Material Icons stylesheet is removed from `index.html`. The clear button of the 32 `ngx-mat-select-search` fields and the completed step of the Coupon Club checkout stepper (variant B) project sprite icons; password toggles use one map, `PASSWORD_EYE_ICON`; the issue-create category icons and the four gold subscription icons are sprite symbols. The dead `exit-intent-dialog` component is deleted.

**Step 4 (PR #956, 2026-10-26).** Every Font Awesome class outside `pages/admin`, the six `*-old` lead-card files and five files that live under admin on `dev` now renders through `<app-icon>` from the one sprite. 32 symbols were added: the sprite is now 407 symbols, 271,638 bytes on the branch. Filled Font Awesome icons got filled sprite variants (`eye-filled`, `circle-check-filled`, `circle-question-mark-filled`, `star-filled`), so e.g. the Zapier API-key circle stays green and filled. The three glyphs Font Awesome injected through CSS `content` are gone:
- the blockquote quote mark (policy pages, FAQ, DealSpeed property description) is now a CSS mask of `quote-left` — same 30px box and position, a slightly narrower FA6 shape;
- the learning list check marks are `<app-icon>` in the template;
- the unused `SubscriptionsService.description` field and its `.subscription-description` CSS were deleted — nothing rendered them.

`scripts/fa-icon-map.json` maps every `fa-*` class in the source to a sprite symbol (`map` = replaced now, `pending` = admin / `*-old`, for step 5). The Font Awesome stylesheet and font are still loaded from `index.html` until step 5, so **AC9 and AC11 (chunk sizes) are not met by this PR.**

Steps 5–6 of the ticket (Font Awesome in admin and the old lead card plus removing the font; the lint rule and the sprite size) are not done yet.

## Why it was built this way
- **Content hash from the build, not a version string.** The sprite is imported as a URL through the Angular `file` loader (`angular.json` → `loader: { ".svg": "file" }`), so the hash changes exactly when the file changes. The ticket's alternative — a `?v=` value from `environment.*.ts` — would need a hand bump in 12 environment files, the same failure mode that made the old `?ts=` stale. Cost: the `src/assets` glob still copies an unhashed `assets/icons/icons.svg` into `dist` that nothing requests; excluding it means editing the 10 `assets` arrays in `angular.json`, left alone to avoid conflicts with ISTL-7707.
- **Duplicated ids keep their drawing.** Copies with the same viewBox and paths were merged into one symbol. Where two sprites had different drawings under one id, the bare id keeps the Lucide drawing (or the one with most consumers) and the other lives on as `<id>-<old-sprite-name>` (`cart-menu-icons`, `close-header-icons`, …). No page changes its look; unifying glyphs to Lucide is a separate design decision.
- **Unused symbols removed.** Symbols with no consumer are dropped — the acceptance criterion requires every symbol to be used.
- **Icons are decorative by default.** The inner `<svg>` of `app-icon` carries `aria-hidden="true" focusable="false"`; icon-only buttons label the button itself.
- **svgo run once, output committed.** `package.json` was not touched (no new devDependency).
- **Step 2 — lead detail icons via a literal map.** `app-lead-detail` receives field names from data, so `lead-detail.icons.ts` (`LEAD_DETAIL_ICON`) maps each field to `lead-<field>` / `lead-<field>-premium`; an unknown field renders no icon (as before). All field drawings were carried over, so a field present only in production does not lose its icon.
- **Step 3 — library ligatures replaced, not hidden.** Without the Material Icons font, `ngx-mat-select-search` would print the word close and MatStepper the word done. The clear icon is projected through the library's own `ngxMatSelectSearchClear` slot; only the stepper's `done` state got a template (`edit` / `error` never render there).
- **Step 3 — `@angular/material/icon` stays in the bundle.** `ngx-mat-select-search` and `@angular/material/stepper` import it themselves; the gain is the font request, not bundle bytes.
- **Step 3 — box and spacing kept per site, not by a global rule.** `app-icon` is an inline host around a block `<svg>`, unlike the inline-block `mat-icon`; where layout relied on that, the fix is local SCSS. A global form-field prefix/suffix rule was tried and dropped — it doubled the spacing of fields that already styled their `app-icon`.
- **Step 3 — subscription icons moved into the sprite.** `[innerHTML]` with a sanitizer bypass is gone; the gold gradients keep their colours and use `subscription-*` ids.
- **Step 4 — Lucide first, Font Awesome path only without an analog.** A glyph with a Lucide analog uses the Lucide drawing (`sort-amount-up` → `arrow-up-wide-narrow`, `project-diagram` → `workflow`, `certificate` → `award`); only glyphs without an analog keep the Font Awesome path as a sprite symbol. Brand icons reuse the existing drawings (`youtube`, `instagram`, `facebook`, `linkedin`), no duplicates.
- **Step 4 — filled and outline are different symbols.** `fas` and `far` of the same name are different drawings, so map keys carry the prefix (`fas fa-eye` → `eye-filled`, `far fa-eye` → `eye`). A single outline symbol would have turned the Zapier "key exists" circle from filled to outline.
- **Step 4 — the five files that live under admin on `dev` are left with Font Awesome on this branch.** On `dev` four of them are under `pages/admin/shared/components/**` and `user-selections-select` is deleted, so editing them here would edit files that do not exist in the merged tree; they move with admin in step 5.
- **Step 4 — `subscription-description` deleted instead of replaced.** The field was never rendered, so there was nothing to replace; the CSS glyph went with it.
- **Step 4 — `clock-filled` is only in `pending`.** The one `fas fa-clock` outside admin is in the old lead card; a symbol without a consumer fails `check-icons`, so it is added in step 5.
- **Step 4 — admin selectors kept.** Global `styles.scss` offsets for `.table__sort i`, `.fa-sort-*` and the export refresh hover rotation stay next to the new `.table__sort-icon*` rules, because admin still uses Font Awesome until step 5.
- **Sprite size above the 120–180 KB target (AC2).** Every step added drawings that pages still need: 248 KB after step 2, 257 KB after step 3, 272 KB after step 4. This is a known deviation until step 5 removes unused symbols and re-runs svgo.
- **Step 4 — chunk sizes (AC11) deferred to step 5.** The Font Awesome bytes are the stylesheet and the font, which leave only in step 5; this PR records the measured numbers.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
Step 4: none intended — Font Awesome icons on user-facing pages are replaced by sprite icons of the same box, colour and place. Visible differences: the blockquote quote mark is a slightly narrower shape; the three glyphs with a Lucide analog (sort-amount-up, project-diagram, certificate) use the Lucide drawing. Admin pages and the old lead card still show Font Awesome until step 5. Step 4 adds no network saving yet — the Font Awesome stylesheet and font are still requested.

Step 3: one fewer render-blocking request on every page (the Material Icons stylesheet). The clear button of select search fields shows the sprite `x` (24px), and the Deal deadline dialog's clear / time picker icons can be reached with the keyboard (Tab, Enter) and show a red focus outline.

Step 2: none intended — notice, Comping, lead detail and Game Mode icons look as before.

Step 1: none intended. The coupon remove button in the checkout order summary now shows a trash icon (it was an empty slot before). Icons are hidden from screen readers (`aria-hidden`); labelled buttons and links are unchanged.

## Visual changes
None by design (no Figma). Step 4: blockquote quote mark (same 30px box and position, narrower FA6 shape); `arrow-up-wide-narrow`, `workflow` and `award` replace the Font Awesome sort-amount-up, project-diagram and certificate glyphs. Company → Users: the Invite button icon sits beside its text and the Role header `?` stays on the line. Steps 1–3: a symbol-by-symbol pixel comparison of the old sprites against the merged one matched 247 of 253 pairs; the 6 differences are drawings no page used.

## Risk & regressions
- **Step 4 — blast radius:** 138 files; a missed class or a misspelled map value would show an empty icon. `node scripts/check-icons.mjs` fails on a map value without a symbol and on an icon name without a symbol; a walk over 20 wholesaler routes found no Font Awesome glyph outside the old card.
- **Step 4 — chunk sizes:** no reduction. `auto-match-subscription`, `main-routes`, `my-leads` and `subscription2` chunks +0.1 KB each; initial bundle 1666.4 → 1666.5 KB (gzip 466.3 → 466.2 KB); CSS 96.9 → 97.9 KB. The Font Awesome bytes leave with the font in step 5.
- **Step 4 — not checked in the browser:** `leads-filters` is not mounted anywhere (unit tests only); `subscription2-param` was not reachable; some panels and modals were checked only partially.
- **Step 4 — merge into `dev`:** PR #956 conflicts with `dev` in 13 files; they are resolved in the merge commit. `company-users` is on `<app-table-sort>` on `dev` — the merged tree takes `dev`'s version plus the new `circle-plus` icon. `node scripts/check-icons.mjs` must pass on the merged tree.
- **Sprite size:** 271,638 bytes on the branch, above the 120–180 KB target (AC2); `dev` is larger still.
- **Step 3 — measured gain is small:** one third-party request fewer and about 1 KB less on `/leads`, `/` and `/auth/login`; initial bundle unchanged.
- **Step 2 — bundle:** the lazy chunk that held `svg-icons` (191.1 KB) is gone; lazy total −173 KB.
- **Parallel tickets:** ISTL-7705 / ISTL-7707 / ISTL-7717 touch many of the same templates and `styles.scss`.
- No feature flag, no back-compat path: the old sprite files are deleted; the Font Awesome assets stay until step 5.

## How to verify
Step 4, on `dev` after the merge, as a wholesaler unless noted — every icon in place, no empty slot, same size and position as before:
1. `/leads`, `/my-leads`, `/auto-match`, `/autobuy-coupon-club`.
2. `/deal-speed/buyers` → Import: upload a CSV with a long name — the file icon shows and the name ends with `…`.
3. `/profile/integrations` → Zapier: the API-key circle is green and filled; the eye icon toggles.
4. Company → Users: the Invite button icon sits beside its text; the Role header `?` is on the same line.
5. As admin, lead details: the Resurrect button shows its icon. Admin property list: views / date badges on one line. Closer Program config: prefix field icons inset in the field.
6. Policy pages, FAQ and a DealSpeed property description with a blockquote: the quote mark shows (30px, top left).
7. Admin pages still show Font Awesome — expected until step 5.

Step 3: DevTools → Network, filter `Material` / `materialicons`: 0 requests on any page. `/issue-create` category and subscription icons; `/profile/account` → Change password eye toggle; a select search `x` clears it.

Step 2: `/comping` service cards and field icons; a notice in the app shell (type icon, close cross accent on hover); Game Mode lead card and checkout upsell lead detail icons.

Step 1: DevTools → Network, filter `icons`: `/leads` loads exactly one `media/icons-<hash>.svg` (200), no request to `/assets/icons/`, later navigations hit the cache. Mobile width (375px): bottom navigation icons and the header minicart cart.

Unit suite green; `npm run build:prod` green; `node scripts/check-icons.mjs` exits 0 (407 symbols, no missing, unused or duplicate ids, no map value without a symbol).

## Context for whoever picks this up next
- **Adding an icon:** add a `<symbol id="…" viewBox="…">` to `src/assets/icons/icons.svg` and use `<app-icon name="…">`. Ids are the public API — never rename one without moving its consumers. The hash updates by itself. Only `name` and `size` inputs exist.
- **`scripts/check-icons.mjs`** (`node scripts/check-icons.mjs`): exit 1 on (a) an icon name with no symbol — from templates and from `icon:` / `iconName:` / `inputIcon:` literals in `.ts` files, `issue-category.enum.ts`, `SUBSCRIPTION_TYPE_ICONS`, the `social` icons — (b) a symbol nobody uses, (c) a duplicate id, (d) a `fa-icon-map.json` value without a symbol. Files whose `icon:` values are not sprite ids are listed in `NON_SPRITE_CONFIG_FILES`.
- **`scripts/fa-icon-map.json`:** keys are prefix + class (`fas fa-eye`, `far fa-eye`), values are sprite ids. Step 5 moves every `pending` entry into `map`, adds its symbol (e.g. `clock-filled`) and replaces the remaining classes in admin and `*-old` by this map.
- **Filled variants:** `<lucide>-filled` ids are the Lucide path with `fill="currentColor"`; keep the pair distinct.
- **Traps:** a leftover static `file="…"` on `<app-icon>` compiles fine, so the script and a grep are the guard. `<clipPath>` / gradient ids inside symbols are prefixed with their symbol id — keep that when pasting new symbols. Dev serve names the sprite `media/icons.svg` (unhashed).
- **`app-icon` is inline:** inside a centred or text-aligned block give the host `display: inline-block`, and pass `[size]` — CSS width / height on the host do not scale the svg. Icons that sat in `matPrefix` stay inside `<span matPrefix>` to keep the Material inset.
- **No Material icon font:** a new `<mat-icon>` or a library default ligature would print its name as text. For `ngx-mat-select-search` project `<app-icon ngxMatSelectSearchClear name="x" />`, for MatStepper a `matStepperIcon` template.
- **Font Awesome is still loaded** (`index.html`, `src/assets/fontawesome`) only for admin and the old lead card; do not add new `fa-*` classes.
- **Lead detail icons:** add a field to `LEAD_DETAIL_ICON` together with its `lead-<field>` symbol. **Password eye:** `passwordEyeIcon(hidden)` / `PASSWORD_EYE_ICON`.
- **Next steps of the ticket:** 5 — Font Awesome in admin and the old lead card, the five files under admin, removing the stylesheet, font and `src/assets/fontawesome` (AC8 in full, AC9, AC11 chunk sizes), unused symbols and svgo to bring the sprite under 180 KB; 6 — the lint rule on `<svg>` / `file=`.

## Entry points
- `src/app/pages/auth/new-password/new-password.component.ts:39` — `NewPasswordComponent` (`app-new-password`) · shown on `/auth/:token`
- `src/app/pages/coupon-club-set-password/coupon-club-set-password.component.ts:50` — `CouponClubSetPasswordComponent` (`app-coupon-club-set-password`) · shown on `/coupon-club-set-password/:token`
- `src/app/pages/first-time-set-password/first-time-set-password.component.ts:46` — `FirstTimeSetPasswordComponent` (`app-first-time-set-password`) · shown on `/first-time-set-password/:token`
- `src/app/shared/components/lead-components/lead-details-old/lead-detail/lead-detail.component.ts:14` — `LeadDetailComponent` (`app-lead-detail`) · shown on `/game-mode`, `/get-leads`, `/get-leads-signup`, `/homepage`
- `src/app/shared/components/social/social.component.ts:10` — `SocialComponent` (`app-social`) · shown on `/`, `/auth`, `/book-demo`, `/cart/thank-you`
- `src/app/pages/profile/components/control-center-nav/control-center-nav.component.ts:36` — `ControlCenterNavComponent` (`app-control-center-nav`) · shown on `/profile`
- `src/app/pages/profile/pages/account/components/account-password/change-password/change-password.component.ts:56` — `ChangePasswordComponent` (`app-change-password`)
- `src/app/pages/set-password/set-password.component.ts:64` — `SetPasswordComponent` (`app-set-password`) · shown on `/set-password`
- `src/app/pages/admin/settings/motivated-leads-settings/motivated-leads-settings.component.ts:25` — `MotivatedLeadsSettingsComponent` (`app-motivated-leads-settings`) · shown on `/settings`
- `src/app/pages/coupon-club-quiz/components/quiz-paywall/quiz-paywall.component.ts:61` — `QuizPaywallComponent` (`app-quiz-paywall`) · shown on `/coupon-club-quiz`
- `src/app/pages/issue-create/components/issue-create-select-subscription/issue-create-select-subscription.component.ts:12` — `IssueCreateSelectSubscriptionComponent` (`app-issue-create-select-subscription`) · shown on `/issue-create`, `/webview/issue-create`
- `src/app/shared/components/csat/csat-table/csat-table.component.ts:38` — `CsatTableComponent` (`app-csat-table`) · shown on `/issues`, `/my-leads`, `/webview/issues`
- `src/app/pages/coupon-club-checkout/components/coupon-club-checkout-b/coupon-club-checkout-b.component.ts:97` — `CouponClubCheckoutBComponent` (`app-coupon-club-checkout-b`) · shown on `/coupon-club-checkout`
- `src/app/pages/leads/leads-list/leads-auto-match-banner/leads-auto-match-banner.component.ts:45` — `LeadsAutoMatchBannerComponent` (`app-leads-auto-match-banner`) · shown on `/get-leads`, `/get-leads-signup`, `/homepage`, `/leadfeed-frame`
- `src/app/shared/ui/icon/icon.component.ts:11` — `IconComponent` (`app-icon`) · shown on `/DealSpeed/subscription/my`, `/DealSpeed/subscription/my/:id`, `/admin/closer-program`, `/auto-match-landing`
- _+114 more changed source files — see Files changed_

## Files changed
- **Added (30):** `check-icons.mjs`, `fa-icon-map.json`, `bayers-export-modal-error.component.spec.ts`, `buyer-import.component.spec.ts`, `property-item-dates.component.spec.ts`, `property-sent-inquiry-modal.component.spec.ts`, `deal-deadline-dialog.component.spec.ts`, `autorefund-settings.component.spec.ts`, `orders-settings-rating.component.spec.ts`, `closer-program-submission.component.spec.ts`, `company-users.component.spec.ts`, `comping-service.component.spec.ts` _+18 more_
- **Modified (402):** `angular.json`, `bottom-nav.component.html`, `bottom-nav.component.ts`, `header-balance.component.html`, `sale-leads-info-popover.component.html`, `header-new.component.html`, `header-referral.component.html`, `header-support.component.html`, `header-user.component.html`, `header-balance.component.html`, `header-profile.component.html`, `closer-academy-sidebar.component.html` _+390 more_
- **Deleted (24):** `certificate-record.component.scss`, `premium-welcome.component.html`, `premium-welcome.component.scss`, `premium-welcome.component.ts`, `exit-intent-dialog.component.html`, `exit-intent-dialog.component.scss`, `exit-intent-dialog.component.ts`, `svg-icons.component.html`, `svg-icons.component.scss`, `svg-icons.component.ts`, `svg-icons.module.ts`, `auto-match-subscription-items.svg` _+12 more_

<details><summary>diffstat</summary>

```
 .../components/user-name/user-name.module.ts       |    2 +
 .../user-selections-select.component.html          |    4 +-
 .../user-selections-select.module.ts               |    2 +
 .../automatch-errors-summary.component.html        |    3 +-
 src/app/shared/ui/buttons/chip/chip.component.html |    2 +-
 .../shared/ui/buttons/label/label.component.html   |    2 +-
 .../ui/buttons/link-btn/link-btn.component.html    |    2 +-
 .../istl-chip-input/istl-chip-input.component.html |    2 +-
 .../istl-data-range/istl-data-range.component.html |    9 +-
 .../istl-price-filter.component.html               |    2 +-
 .../ui/form/istl-search/istl-search.component.html |   13 +-
 .../ui/form/istl-select/istl-select.component.html |    2 +-
 src/app/shared/ui/icon/icon.component.html         |    2 +-
 src/app/shared/ui/icon/icon.component.spec.ts      |   80 +
 src/app/shared/ui/icon/icon.component.ts           |    6 +-
 src/app/shared/ui/icon/password-eye-icon.spec.ts   |   22 +
 src/app/shared/ui/icon/password-eye-icon.ts        |    6 +
 src/app/shared/ui/icon/svg-url.d.ts                |    4 +
 .../shared/ui/tab-group/tab-group.component.html   |    2 +-
 src/app/shared/ui/tab-group/tab/tab.component.ts   |    1 -
 src/app/shared/ui/table/README.md                  |    2 +-
 .../istl-table-columns.component.html              |    2 +-
 .../istl-table-icon-button.component.ts            |    2 +-
 src/assets/icons/auto-match-subscription-items.svg |   33 -
 src/assets/icons/automatch-icons.svg               |   58 -
 src/assets/icons/base-icons.svg                    |  123 --
 src/assets/icons/coupon-club-icons.svg             |   73 -
 src/assets/icons/coupon-club-quiz.svg              |   62 -
 src/assets/icons/deal-predictor-icons.svg          |  166 --
 src/assets/icons/filters-icons.svg                 |   46 -
 src/assets/icons/filters-more.svg                  |   63 -
 src/assets/icons/header-icons.svg                  |  106 --
 src/assets/icons/ic-icons.svg                      |   13 -
 src/assets/icons/icons.svg                         |  410 +----
 src/assets/icons/lead-item-icons.svg               |  355 ----
 src/assets/icons/lucide-icons.svg                  |  292 ----
 src/assets/icons/menu-icons.svg                    |  461 -----
 src/index.html                                     |    3 -
 src/styles.scss                                    |   56 +-
 456 files changed, 3561 insertions(+), 5983 deletions(-)
```
</details>
