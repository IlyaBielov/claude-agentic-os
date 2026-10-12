# ISTL-7699 — [Refactor&Optimization] Self-host fonts: drop Roboto/Montserrat, serve Poppins/Inter locally, make Typekit non-blocking

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-12** · PR [#914](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/914) → `dev` · branch `feature/ISTL-7699-self-host-fonts` · commit `2eb43fe2d`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
**Update 2026-10-12 (follow-up PR #914, after the QA return).** QA found that pages with Stripe payment fields (the coupon-club checkout and five other page types) still made three Google Fonts requests: `stripe-fonts.ts` handed Stripe Elements a `cssSrc` on `fonts.googleapis.com`. Stripe Elements now receive Poppins 400 and 500 from our own origin: the font sources are built in the browser from the same self-hosted `@font-face` rules the app already uses, as absolute URLs of the hashed `media/poppins-*.woff2` files. Checkout pages make no Google Fonts request any more; the only remaining `fonts.googleapis.com` request app-wide is Material Icons (ISTL-7708).

The app no longer loads any text font from a third party. Poppins (300–700) and Inter (400–600) are served from our own origin as hashed `media/*.woff2` files, and the two body weights (Poppins 400, Inter 400) are preloaded in every built `index.html`. The render-blocking Google Fonts Poppins stylesheet and the Typekit stylesheet are gone, together with the unused Roboto, Montserrat and Inter Google links and their preconnects. Every place that still asked for Roboto or Montserrat (Material select / dialog / expansion-panel overrides, the timepicker, the deal-predictor dialog, event-balance-packages) now asks for Poppins.

Measured before/after on the same local stand (mobile profile, median, round 1): first paint on `/leads` 5204 → 4880 ms, on `/` 4636 → 4600 ms, on `/auth/login` 3648 → 3548 ms. Third-party requests on first load: `/leads` 41 → 30, `/` 34 → 22, `/auth/login` 23 → 14; `use.typekit.net`, `p.typekit.net` and `fonts.gstatic.com` no longer appear. Initial CSS grows by 2.5 KB (the `@font-face` rules). The follow-up changes only the lazy Stripe chunk; the initial bundle stays at 1.80 MB and within budget.

## Why it was built this way
- **Stripe gets `CustomFontSource` entries built at runtime, not a `cssSrc` file** (follow-up). Stripe renders its fields in a cross-origin iframe that cannot see our `@font-face`, so the faces must be handed to it. A static same-origin CSS file for `cssSrc` cannot name the hashed woff2 files (the hash exists only after the build), does not exist under `ng serve`, and its relative `url()`s would resolve against a URL we do not control. Reading the Poppins 400/500 rules from the page's own stylesheets keeps `_typography.scss` the single source of truth and always yields the real hashed URLs. Rejected as well: unhashed woff2 copies in `src/assets/` (duplicate bytes, no immutable cache, drift from `_typography.scss`) and a woff2 import through an `angular.json` loader (build-config change, duplicated face list).
- **Only Poppins 400 and 500** go to Stripe — the two weights the old Google URL requested; the form text never uses others.
- **Duplicates are removed** (follow-up). In a production build the used `@font-face` rules exist twice — inlined into `index.html` as critical CSS and again in `styles-<hash>.css` — so the raw list would hand Stripe 8 entries for 4 faces. Entries with the same weight, style, unicode-range and resolved URL are kept once; production Elements receive exactly 4.
- **Four card groups still register no font** (payment form, coupon-club checkout A and B, quiz payment). Their card fields have rendered in the iframe's fallback font since before this ticket; giving them Poppins would change the look of four payment forms nobody asked about. Only the Address Element and the auto-match registration card, which already passed fonts to Stripe, were switched.
- **Fonts are vendored woff2 files, not an `@fontsource/*` dependency.** `package.json` / the lockfile have one owner this sprint (ISTL-7711) and ISTL-7698 also touches `package.json`; committing the files keeps this work to a scripts-only `package.json` change. Source and version are in `src/fonts/README.md` (`@fontsource/poppins@5.3.0`, `@fontsource/inter@5.3.0`, OFL 1.1 licences next to them).
- **Inter is static 400/500/600, not the variable font.** That is exactly the set loaded from Google before. The variable file would make every `font-weight: 700–900` Inter rule render truly bold where today the browser caps at 600 — a visible change on headings this ticket was not asked to make.
- **latin and latin-ext subsets, split by `unicode-range`.** Google served latin-ext as well, so names with ł, ő, ș, ğ, ě would otherwise fall back to a system font mid-word. latin-ext is only downloaded when such a character is on the page. latin-ext rules are declared before latin so the latin file wins the code points both subsets cover.
- **Preload is injected after the build by `scripts/font-preload.mjs`**, chained to all 11 `build*` scripts. File names are hashed and only known after the build; Angular has no hook for this. Unhashed copies in `src/assets/fonts/` were rejected because `assets/` is served with `max-age=0, must-revalidate` while `media/*` already gets `max-age=31536000, immutable`. The script fails the build if a font file or the stylesheet anchor is missing. `ng serve` has no preload by design.
- **No global `body` / `h1–h6` font rule was added**, and **no metric-matched fallback faces** — the stacks are `'Poppins', sans-serif` in 400+ places; `font-display: swap` + preload gives the same swap behaviour Google's CSS had; CLS on `/leads` measured identical before and after.
- **Typekit is removed, not made non-blocking.** Its only consumer, `event-balance-packages`, has no route on `main`, so the kit served no reachable page.
- **Material Icons stays on `fonts.googleapis.com`** — the one remaining Google request, removed by ISTL-7708.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — DevOps / hosting: serve the FE static `media/*.woff2` files (S3 + CloudFront, dev / stage / prod) with `Access-Control-Allow-Origin: *` (CloudFront response-headers policy or S3 CORS for GET). The Stripe iframe on `js.stripe.com` fetches these fonts cross-origin; production static files currently return no `Access-Control-Allow-Origin` header, so until this is added the Stripe address and card fields render in the system sans-serif instead of Poppins. No Google Fonts request is made either way; no FE change is needed once the header exists.

## Behaviour for the user
- Text renders in the same families and weights as before; pages paint slightly earlier because no font stylesheet blocks the first render.
- Payment pages with Stripe fields (coupon-club checkout, auto-match signup, subscription payment forms) no longer contact Google Fonts. The Stripe address field (and the auto-match card fields) use Poppins from our origin once BE-1 is in place; until then they show the system sans-serif (Arial on Windows, Helvetica on Mac, Roboto on Android) — the rest of the page stays in Poppins.
- The card fields of the four card groups listed above look exactly as before (system font).
- On a cold first visit text may briefly show in the system sans-serif and swap to Poppins/Inter (`font-display: swap`) — the same behaviour the Google stylesheet had.
- Material select, dialog, expansion panel and the timepicker now render in Poppins instead of Roboto.
- On local `http://localhost` serves Stripe refuses non-https font URLs and logs a console warning; the Stripe fields there use the fallback font. dev, stage and prod are https and unaffected.

## Visual changes
None intended. Material select / dialog / expansion panel / timepicker text moves from Roboto to Poppins (the app font). The Stripe address field keeps Poppins once BE-1 is done (system sans-serif until then). No Figma frame — this is a font-delivery change.

## Risk & regressions
- **Stripe font until BE-1:** without the CORS header the Stripe fields fall back to the system font on every https environment — cosmetic only, payment works the same.
- **Stripe console warning `Unrecognized font property: type`:** emitted by Stripe.js itself (it adds `type=custom_font_source` internally); the objects we pass carry only Stripe's documented `CustomFontSource` keys.
- **Merge order with ISTL-7698 (PR #884):** both edit the `<head>` of `src/index.html` a few lines apart; expect a textual conflict, resolved by keeping both changes.
- **ISTL-7700 (event-balance-packages rewrite):** round 1 changed two `font-family` lines in `event-balance-packages.component.scss`, but the pre-commit formatter reformatted the whole file (formatting only). Whichever merges second takes the 7700 version and re-applies the two `Montserrat → Poppins` lines.
- **Bebas Neue Pro in event-balance-packages:** 23 Bebas rules stay as dead code (page unrouted, Typekit removed); if the page is routed again it needs its own font source.
- **Build scripts:** any new `build:*` script must also end with `&& node scripts/font-preload.mjs`, otherwise that configuration ships without preloads.
- **Subpath deploys:** the Stripe dedup relies on the inlined and linked stylesheets resolving to the same absolute font URL (true with `<base href="/">` and root-level `styles-*.css`, as built today). A subpath deploy would only bring back duplicate entries, not break the fonts.

## How to verify
On `dev`:
1. **Stripe (the QA return):** as a guest, open `/coupon-club-checkout` with DevTools → Network (all frames), cache disabled. No request to `fonts.gstatic.com`, and the only `fonts.googleapis.com` request is `icon?family=Material+Icons`. Requests from the `js.stripe.com` frames to `<dev origin>/media/poppins-latin-*.woff2` appear; with BE-1 in place they return 200 and the address field shows Poppins, without it they fail CORS and the field uses the system font. Same check on `/auto-match-signup` (card fields) and on an authed subscription payment form.
2. Any account, `/leads` and a guest on `/`: Network → filter `font` shows only same-origin `media/poppins-latin-*.woff2` / `media/inter-latin-*.woff2`; nothing from `fonts.gstatic.com`, `fonts.googleapis.com/css2`, `use.typekit.net`, `p.typekit.net`.
3. View source of the deployed `index.html`: exactly two `<link rel="preload" as="font" … crossorigin>` (Poppins 400, Inter 400); those files carry `Cache-Control: public, max-age=31536000, immutable`.
4. A name with ł / ş / ő triggers the matching `latin-ext` file and renders in the same font.
5. Material select (`/profile/account`), a Material dialog (Change password) and an expansion panel (`/faq`): computed `font-family` starts with `Poppins`.
6. `npm run build:prod` → exits 0 within budget, ends with `font-preload: injected 2 preloads`.
Unit suite: 913 / 913 green (90 files), including new specs for the Stripe font-source builder and the Address Element wiring.

## Context for whoever picks this up next
- `src/app/modules/stripe-payment/stripe-fonts.ts:19` — `stripeFontSources(document)`: walks `document.styleSheets` (a cross-origin sheet such as Material Icons throws on `cssRules` and is skipped), keeps `@font-face` rules for Poppins 400/500 (`STRIPE_FONT_WEIGHTS`, `:6`), resolves each `url()` against `sheet.href ?? document.baseURI`, dedups at `:22–40`, returns `[]` when nothing matches (never a third-party fallback). `STRIPE_FONT_FAMILY` stays `'Poppins, sans-serif'` for the appearance API.
- Callers: `address-element.component.ts:73` and `auto-match-subscription-registration-card.component.ts:117`, both via `inject(DOCUMENT)`. ngx-stripe applies `fonts` only when the Elements group is created, so the list must be final at field initialisation — both live in lazy routes, long after the stylesheet is parsed.
- Stripe accepts only `https://` or `data:` font URLs; on an http serve the fonts are rejected by Stripe.js (warning in the console). Test Stripe fonts on an https origin.
- jsdom (unit tests) drops `src`, `font-display` and `unicode-range` from parsed `@font-face` rules, so `stripe-fonts.spec.ts` uses fake rule objects instead of real `<style>` elements; real CSSOM behaviour is a browser concern.
- `src/assets/scss/_typography.scss` — all 16 `@font-face` rules (latin-ext first, then latin); loaded from `src/styles.scss:6`. `url()`s are relative so the build emits hashed `media/` files; moving the fonts under `src/assets/` would bypass hashing and the immutable cache policy.
- `src/fonts/` — woff2 files, licences, `README.md`. File names must keep the `poppins-latin-400-normal` / `inter-latin-400-normal` prefixes: `scripts/font-preload.mjs` matches on them.
- `src/index.html` — the critical-CSS block only holds Material Icons (removed by ISTL-7708).
- Adding a weight: drop the latin + latin-ext woff2 from the same fontsource version into `src/fonts/`, add both `@font-face` rules with the existing `unicode-range` strings, keep the latin-ext-before-latin order; add it to `STRIPE_FONT_WEIGHTS` only if Stripe text needs it.

## Files changed
- **Added (23):** `font-preload.mjs`, `address-element.component.spec.ts`, `stripe-fonts.spec.ts`, `_typography.scss`, `LICENSE-inter.txt`, `LICENSE-poppins.txt`, `README.md`, `inter-latin-400-normal.woff2`, `inter-latin-500-normal.woff2`, `inter-latin-600-normal.woff2`, `inter-latin-ext-400-normal.woff2`, `inter-latin-ext-500-normal.woff2` _+11 more_
- **Modified (12):** `package.json`, `deal-predictor-dialog.component.scss`, `address-element.component.ts`, `abstract-stripe-card-component.ts`, `stripe-fonts.ts`, `auto-match-subscription-registration-card.component.ts`, `event-balance-packages.component.scss`, `index.html`, `styles.scss`, `stl-material-dialog.scss`, `stl-material-expansion-panel.scss`, `stl-material-select.scss`

<details><summary>diffstat</summary>

```
 package.json                                       |   22 +-
 scripts/font-preload.mjs                           |   48 +
 .../deal-predictor-dialog.component.scss           |   12 +-
 .../address-element.component.spec.ts              |   80 +
 .../address-element/address-element.component.ts   |    6 +-
 .../abstract-stripe-card-component.ts              |    2 +-
 .../modules/stripe-payment/stripe-fonts.spec.ts    |  172 +
 src/app/modules/stripe-payment/stripe-fonts.ts     |   71 +-
 ...tch-subscription-registration-card.component.ts |    8 +-
 .../event-balance-packages.component.scss          | 3883 +++++++++++++-------
 src/assets/scss/_typography.scss                   |  185 +
 src/fonts/LICENSE-inter.txt                        |   93 +
 src/fonts/LICENSE-poppins.txt                      |   93 +
 src/fonts/README.md                                |    8 +
 src/fonts/inter-latin-400-normal.woff2             |  Bin 0 -> 23664 bytes
 src/fonts/inter-latin-500-normal.woff2             |  Bin 0 -> 24272 bytes
 src/fonts/inter-latin-600-normal.woff2             |  Bin 0 -> 24452 bytes
 src/fonts/inter-latin-ext-400-normal.woff2         |  Bin 0 -> 35000 bytes
 src/fonts/inter-latin-ext-500-normal.woff2         |  Bin 0 -> 36024 bytes
 src/fonts/inter-latin-ext-600-normal.woff2         |  Bin 0 -> 36260 bytes
 src/fonts/poppins-latin-300-normal.woff2           |  Bin 0 -> 7840 bytes
 src/fonts/poppins-latin-400-normal.woff2           |  Bin 0 -> 7884 bytes
 src/fonts/poppins-latin-500-normal.woff2           |  Bin 0 -> 7748 bytes
 src/fonts/poppins-latin-600-normal.woff2           |  Bin 0 -> 8000 bytes
 src/fonts/poppins-latin-700-normal.woff2           |  Bin 0 -> 7816 bytes
 src/fonts/poppins-latin-ext-300-normal.woff2       |  Bin 0 -> 5524 bytes
 src/fonts/poppins-latin-ext-400-normal.woff2       |  Bin 0 -> 5644 bytes
 src/fonts/poppins-latin-ext-500-normal.woff2       |  Bin 0 -> 5484 bytes
 src/fonts/poppins-latin-ext-600-normal.woff2       |  Bin 0 -> 5524 bytes
 src/fonts/poppins-latin-ext-700-normal.woff2       |  Bin 0 -> 5432 bytes
 src/index.html                                     |   28 +-
 src/styles.scss                                    |    3 +-
 src/theme/stl-material-dialog.scss                 |   30 +-
 src/theme/stl-material-expansion-panel.scss        |   22 +-
 src/theme/stl-material-select.scss                 |   39 +-
 35 files changed, 3474 insertions(+), 1331 deletions(-)
```
</details>
