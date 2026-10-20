# ISTL-7708 — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-14** · PR [#922](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/922) → `dev` · branch `feature/ISTL-7708-one-icon-system-single-sprite` · commit `4f071c722`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Step 1 of 6 of the ticket. The app used to load icons from 14 separate SVG sprites (about 377 KB, 360 symbols, 31 ids duplicated across files), each referenced by its file name and cache-busted by a hand-bumped `?ts=` date. They are now one sprite, `src/assets/icons/icons.svg` (179,359 bytes, 305 symbols, no duplicate ids), which the production build emits once as `media/icons-<hash>.svg`. The browser downloads it once per session (one HTTP 200, later navigations hit the cache), and a new symbol can no longer render empty for users with an old cached sprite.

`<app-icon>` no longer has a `file` input — every icon is `<app-icon name="…">`. Steps 2–6 of the ticket (app-svg-icons, mat-icon, FontAwesome, admin, lint rule) are not in this PR.

## Why it was built this way
- **Content hash from the build, not a version string.** The sprite is imported as a URL through the Angular `file` loader (`angular.json` → `loader: { ".svg": "file" }`), so the hash changes exactly when the file changes. The ticket's alternative — a `?v=` value from `environment.*.ts` — would need a hand bump in 12 environment files, which is the same failure mode that made the old `?ts=` stale (the minicart cart icon had been inlined to work around it). Cost: the `src/assets` glob still copies an unhashed `assets/icons/icons.svg` into `dist` that nothing requests; excluding it means editing the 10 `assets` arrays in `angular.json`, left alone to avoid conflicts with ISTL-7707.
- **Duplicated ids keep their drawing.** Copies with the same viewBox and paths were merged into one symbol. Where two sprites had different drawings under one id, the bare id keeps the Lucide drawing (or the one with most consumers) and the other drawing lives on as `<id>-<old-sprite-name>` (`cart-menu-icons`, `close-header-icons`, `wallet-automatch-icons`, …) with its consumers re-pointed. No page changes its look; unifying glyphs to Lucide is a separate design decision and is now a one-line rename per id.
- **Unused symbols removed.** 32 symbols had no consumer anywhere in `src/app` (incl. all 9 of `deal-predictor-icons.svg`, `password-straightness-good/bad`, `step-1..4`, `benefit-1..3`) and were dropped — the acceptance criterion requires every symbol to be used, and it keeps the sprite inside the 120–180 KB target.
- **Icons are decorative by default.** The inner `<svg>` of `app-icon` carries `aria-hidden="true" focusable="false"`; no `<app-icon>` had its own label, and icon-only buttons label the button itself.
- **svgo run once, output committed.** `package.json` was not touched (no new devDependency); ids, viewBox, `fill="none"` / `currentColor` defaults and groups were preserved by the settings used. Re-run svgo the same way if the sprite is regenerated.
- **`scripts/check-icons.mjs` lands now, not in step 6.** Merging 360 symbols with 31 duplicated ids is not safe without it.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
None intended — every icon should look exactly as before. Two visible differences:
- The coupon remove button in the checkout order summary (`lead-checkout-order-summary-coupon`) now shows a trash icon. It asked for `trash` from a sprite that never had that symbol, so it was an empty slot before.
- Icons are hidden from screen readers (`aria-hidden`); labelled buttons and links are unchanged.

## Visual changes
None by design. A symbol-by-symbol pixel comparison of the old sprites against the merged one matched 247 of 253 (old file, id) pairs; the 6 differences are drawings that no page used. The header, sidebar, lead card, filters, AutoMatch cards, Coupon Club quiz, minicart and Support Center tiles were checked in the running app.

## Risk & regressions
- **Blast radius:** ~130 templates and 8 config-driven icon sites lost their `file` reference; a missed one would show an empty icon. `scripts/check-icons.mjs` and a route walk over 15 pages found none.
- **Merge into `dev`:** `dev` has edited the old sprites since this branch was cut (`menu-icons.svg`, `filters-more.svg`, `icons.svg`), plus `icon.component.ts` and the `sidebar-menu` spec. Any symbol `dev` added to an old sprite must be carried into `icons.svg` when the conflict is resolved, and any new `file=` on `<app-icon>` removed — otherwise that icon renders empty. Run `node scripts/check-icons.mjs` on the merged tree.
- **Parallel tickets:** ISTL-7705 / ISTL-7715 / ISTL-7717 touch many of the same templates; the edits here are one-attribute deletions and re-apply mechanically.
- No feature flag, no back-compat path: the old sprite files are deleted.

## How to verify
On `dev` after the merge, any role (wholesaler and admin cover the most icons):
1. Open DevTools → Network, filter `icons`. Load `/leads`: exactly one `media/icons-<hash>.svg` with 200; no request to `/assets/icons/`. Navigate to `/auto-match`, `/my-leads`, `/profile/account`, `/users`: no new sprite download (cache hits only).
2. Walk the header, sidebar (expanded and collapsed), lead card, filters (incl. More filters), AutoMatch list and subscription, Coupon Club and its quiz, profile → notifications, `/lead-hub`, `/closer-program`, `/packages-orders`, `/settings`: no empty icon slot, no icon that changed shape.
3. Mobile width (375px): bottom navigation icons and the header minicart cart (white, badge in place).
4. Checkout with a coupon applied: the coupon remove button shows a trash icon.

Unit suite 1521/1521 green; `npm run build:prod` green; `node scripts/check-icons.mjs` exits 0. On `/leads`, `/` and `/auth/login`, LCP / TBT / third-party KB moved only within run-to-run noise (+1–3 % on dev serve).

## Context for whoever picks this up next
- **Entry point:** `src/app/shared/ui/icon/icon.component.ts` — ``url = computed(() => `${spriteUrl}#${this.name()}`)``, `spriteUrl` imported from `assets/icons/icons.svg` (typed by `src/app/shared/ui/icon/svg-url.d.ts`). Only `name` and `size` inputs remain.
- **Adding an icon:** add a `<symbol id="…" viewBox="…">` to `src/assets/icons/icons.svg` and use `<app-icon name="…">`. Ids are the public API — never rename one without moving its consumers. The hash updates by itself.
- **`scripts/check-icons.mjs`** (`node scripts/check-icons.mjs`): exit 1 on (a) an icon name with no symbol — from templates (`name=`, `[name]="'…'"`) and from `icon:` / `iconName:` / `inputIcon:` literals in `.ts` files — (b) a symbol nobody uses, (c) a duplicate id. Files whose `icon:` values are not sprite ids (mat-icon names, inline-SVG switches) are listed in `NON_SPRITE_CONFIG_FILES`; a new such file must be added there.
- **Renamed duplicates** follow `<id>-<old-sprite-name>`; the bare id is the Lucide drawing where Lucide had one.
- **Traps:** a leftover static `file="…"` on `<app-icon>` compiles fine (only a `[file]` binding fails the build), so the script and a grep are the guard. The inline SVG `<clipPath>` / gradient ids inside symbols are prefixed with their symbol id so they cannot collide in the merged sprite — keep that when pasting new symbols. Dev serve names the sprite `media/icons.svg` (unhashed); production `media/icons-<hash>.svg`.
- **Next steps of the ticket:** 2 — app-svg-icons; 3 — mat-icon and the Material Icons font link; 4–5 — FontAwesome; 6 — the lint rule on `<svg>` / `file=`.

## Files changed
- **Added (3):** `check-icons.mjs`, `icon.component.spec.ts`, `svg-url.d.ts`
- **Modified (152):** `angular.json`, `bottom-nav.component.html`, `bottom-nav.component.ts`, `header-balance.component.html`, `sale-leads-info-popover.component.html`, `header-new.component.html`, `header-referral.component.html`, `header-support.component.html`, `header-user.component.html`, `header-balance.component.html`, `header-profile.component.html`, `closer-academy-sidebar.component.html` _+140 more_
- **Deleted (13):** `auto-match-subscription-items.svg`, `automatch-icons.svg`, `base-icons.svg`, `coupon-club-icons.svg`, `coupon-club-quiz.svg`, `deal-predictor-icons.svg`, `filters-icons.svg`, `filters-more.svg`, `header-icons.svg`, `ic-icons.svg`, `lead-item-icons.svg`, `lucide-icons.svg` _+1 more_

<details><summary>diffstat</summary>

```
 .../churn-cancellation-dialog.component.html       |   4 +-
 .../leads-cart-cclub-upsell.component.html         |   2 +-
 .../leads-cart-summary-coupon.component.html       |   6 +-
 .../leads-minicart/leads-minicart.component.html   |  20 +-
 .../leads-minicart/leads-minicart.component.ts     |   3 +-
 .../state-time/state-time.component.html           |  10 +-
 .../lead-checkout-upsell-item.component.html       |   2 +-
 .../automatch-errors-summary.component.html        |   3 +-
 src/app/shared/ui/buttons/chip/chip.component.html |   2 +-
 .../shared/ui/buttons/label/label.component.html   |   2 +-
 .../ui/buttons/link-btn/link-btn.component.html    |   2 +-
 .../istl-chip-input/istl-chip-input.component.html |   2 +-
 .../istl-data-range/istl-data-range.component.html |   9 +-
 .../istl-price-filter.component.html               |   2 +-
 .../ui/form/istl-search/istl-search.component.html |  13 +-
 .../ui/form/istl-select/istl-select.component.html |   2 +-
 src/app/shared/ui/icon/icon.component.html         |   2 +-
 src/app/shared/ui/icon/icon.component.spec.ts      |  80 ++++
 src/app/shared/ui/icon/icon.component.ts           |   6 +-
 src/app/shared/ui/icon/svg-url.d.ts                |   4 +
 .../shared/ui/tab-group/tab-group.component.html   |   2 +-
 src/app/shared/ui/tab-group/tab/tab.component.ts   |   1 -
 src/app/shared/ui/table/README.md                  |   2 +-
 .../istl-table-columns.component.html              |   2 +-
 .../istl-table-icon-button.component.ts            |   2 +-
 src/assets/icons/auto-match-subscription-items.svg |  33 --
 src/assets/icons/automatch-icons.svg               |  58 ---
 src/assets/icons/base-icons.svg                    | 123 ------
 src/assets/icons/coupon-club-icons.svg             |  73 ----
 src/assets/icons/coupon-club-quiz.svg              |  62 ---
 src/assets/icons/deal-predictor-icons.svg          | 166 --------
 src/assets/icons/filters-icons.svg                 |  46 --
 src/assets/icons/filters-more.svg                  |  63 ---
 src/assets/icons/header-icons.svg                  | 106 -----
 src/assets/icons/ic-icons.svg                      |  13 -
 src/assets/icons/icons.svg                         | 410 +-----------------
 src/assets/icons/lead-item-icons.svg               | 355 ----------------
 src/assets/icons/lucide-icons.svg                  | 292 -------------
 src/assets/icons/menu-icons.svg                    | 461 ---------------------
 168 files changed, 604 insertions(+), 2922 deletions(-)
```
</details>
