# ISTL-7958 — [ACTIVATION] [HOT FEATURE] A/B test new header on the affiliate signup page

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-09** (round 2 — the QA return of 9 November fixed) · PR [#996](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/996) → `dev` (follow-up to [#991](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/991), merged 2026-11-05) · branch `feature/ISTL-7958-b-test-new-header-affiliate` · commit `58e62eaa1`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
The header of `/homepage` for affiliate traffic has three new versions:

- **Variant A** — headline, perks card, signup CTA and an animated live leads window (browser frame, rotating search hint, leads counter, lead card with steps checking off and the AI call summary typing in).
- **Variant B** — light layout with a phone that receives new seller notifications one by one and an AI call summary card under it.
- **TITANIUM page** — the RJ Bates layout (photo, glow, recommendation card).

Visitors who arrive with an affiliate code whose affiliate has no custom hero are split 50/50 between A and B by the GrowthBook experiment `affiliate-headers`. Visitors of the TITANIUM affiliate get the RJ Bates layout instead of their constructor hero and are outside the test. Everyone else (no affiliate code, or an affiliate with its own hero) sees the page as before. All three versions have a Watch quick overview button that opens the overview video in a modal.

**Round 2 (2026-11-09, PR #996) — after the QA report of 9 November:**
- An affiliate link with URL parameters (`/titanium?utm_source=…`, `?fbclid=`, `?gclid=`) now opens the RJ Bates page. Before, the code was remembered together with the query string (`titanium?utm_source=…`), so it was not recognized as TITANIUM and the old constructor page showed.
- A numeric affiliate link (`/743708` — the number of TITANIUM, also `/homepage?affiliation=743708`) opens the RJ Bates page too.
- The Referral code field on signup step 2 carries the code alone (`QA7437`), not `QA7437?utm_source=…`. The UTM parameters themselves are still captured, as before.
- If the script of variant A or B fails to load, the standard banner with its signup button shows instead of an empty dark block.

## Why it was built this way
- **Built inside the Angular app, not as static pages on the promo domain.** The ticket ships ready HTML, but the existing affiliate links point to `/homepage?aff=<code>`; porting keeps the links, the signup flow and the affiliate code / UTM handling unchanged.
- **TITANIUM is decided by the affiliate code in code, before the affiliation request returns.** The RJ Bates layout cannot be built in the hero constructor (it only supports an image and text), so the code overrides the constructor hero for this one code. The constructor settings of TITANIUM are untouched; an admin still sees the constructor hero, so it stays editable. Removing the code from `RJ_AFFILIATE_CODES` restores the constructor page.
- **Variant mapping is strict:** only the numbers `0` (A) and `1` (B) select a variant; `false`, `null`, any other value, a missing feature or no answer within 5 s keep the standard banner. The exposure is reported only for visitors who actually enter the test (default context with an affiliate code, not TITANIUM).
- **Header height is reserved while GrowthBook resolves** (700 / 1200 / 1530 px at desktop / ≤980 / ≤620) instead of rendering the standard banner first and swapping it, so the page does not jump.
- **Own video modal instead of the Wistia popover used on `/get-leads`:** the mockups use a dark overlay over the whole page with a 16:9 box up to 1000 px and a round close button; the modal sits above the site header and the phone button, closes on Esc and outside click, traps focus and returns it to the trigger.
- **Reduced motion** (`prefers-reduced-motion`) shows the final frame of the animations without looping.
- **No extra analytics events:** the test goal is signup, which is already tracked; the variant comes from the standard experiment tracking (`ab-test-id`).
- **(Round 2) The affiliate code is cleaned in one place, on write and on read.** Five places save the code and six read it, so `AffiliationsService` trims it and cuts everything from the first `?` or `#` both when saving and when reading localStorage; a code remembered with a query tail before this fix heals itself on the next read. The `/<code>` route additionally takes the code from the route segment instead of the raw URL, so the query string never reaches it.
- **(Round 2) A numeric link to TITANIUM is recognized on the frontend only.** `GET /api/affiliations/code/:code` answers a number as well as a code but returns neither, so for an all-digit code the page also asks for TITANIUM and compares the ids. The alternative — the backend adding `code` to that response — was rejected for this round: the fix would wait on a backend deploy and could be verified on dev only with a mock. The extra request happens only for numeric codes.
- **(Round 2) `@defer` of the variants got an `@error` branch** rendering the standard banner — the same thing the block replaces, not the constructor hero and not the RJ page.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Affiliate visitor (code from `?aff=` / `?affiliation=` or remembered in localStorage `stl-auth-promocode`), affiliate without custom hero → A or B, the same one on every visit (sticky bucketing by `anonymous_id`).
- TITANIUM (any letter case) → RJ Bates layout, no experiment exposure.
- No affiliate code, or affiliate with its own hero → as before.
- Live leads come from `POST /api/leads/public`; if the request fails or returns fewer than 4 usable leads, built-in sample leads are shown and the counter reads 40,000+.
- Signup CTAs go to `/auth/signup`; the affiliate code and UTM parameters are kept as before.
- (Round 2) `/<code>?…` and `/<code>#…` remember the code without the tail; an empty code after the cut (`/?utm=…` never reaches this route, `/#x` does) shows the 404 page without an API call. An all-digit code of another affiliate behaves as before (constructor hero, A/B or 404).
- (Round 2) For a numeric TITANIUM link the RJ layout appears once both affiliation answers are in; until then the usual loading skeleton shows. Every in-page navigation on `/homepage` (lead pagination) re-runs that lookup, so the RJ header briefly shows the skeleton again — the same as every affiliate with a constructor hero.

## Visual changes
New header layouts A, B and TITANIUM on `/homepage`, taken from the attached `aff-page.zip`, `aff-page-c.zip` and `RJ.zip` (no Figma). Desktop, ≤980 px and ≤620 px layouts follow the zips. New video modal shared by the three layouts. The standard banner is unchanged.

## Risk & regressions
- Scope is limited to `homepage2-banner`; the standard banner and the custom hero branch are unchanged.
- GrowthBook feature `affiliate-headers` currently exists on dev / test environments only, with a 50/50 experiment and `defaultValue` 1; on production it is not served yet, so production keeps the standard banner until the feature is enabled there. Both variants promise a $100 signup bonus, so the feature must not go live on production before ISTL-7957.
- A and B have slightly different natural heights; the reserved height can leave a small residual shift (tens of px) on some widths.
- Reload in a profile that once visited with `?aff=TITANIUM` keeps showing the TITANIUM page (the code is remembered in localStorage).
- (Round 2) Every all-digit affiliate code now triggers a second `GET /api/affiliations/code/TITANIUM`; if that request fails or answers null, the page behaves as before the fix.
- (Round 2) The chunk-failure fallback is visible only in a production build: the dev build inlines the deferred variants into the route chunk, so blocking the variant script on dev has no effect.

## How to verify
On dev, logged out, in a clean (incognito) profile:

1. https://dev.is2l.net/homepage?aff=0gjL (affiliate without custom hero, in the test) → variant A or B; reload and open a new tab → the same variant. Delete the `gbStickyBuckets__*` cookie or open a new incognito window to get re-bucketed; to force a variant, override `affiliate-headers` to `0` (A) or `1` (B) in the GrowthBook DevTools extension.
2. https://dev.is2l.net/homepage?aff=TITANIUM (any case) → RJ Bates layout, no `ab-test-id` in `dataLayer`. There is no TITANIUM affiliate on dev; the RJ layout is selected by the code itself.
3. https://dev.is2l.net/homepage?aff=FAMILY (affiliate with custom hero) → its constructor hero, as before.
4. https://dev.is2l.net/homepage without a code (clean profile) → standard banner, as before.
5. Watch quick overview → dark overlay over the whole page, video plays, Esc / × / outside click close it, focus returns to the button.
6. Signup CTA → `/auth/signup` with the affiliate code and UTM kept.
7. Narrow the window to 980 and 390 px → mobile layouts; with reduced motion enabled in the OS the animations show their final frame.

Round 2 (the QA report of 9 November), clean incognito profile each time:

8. https://dev.is2l.net/titanium?utm_source=test — also with `?fbclid=test` and `?gclid=test` → the RJ Bates page (photo, Recommended by most trusted wholesalers on the planet, Sign up and get a $100 bonus), not the constructor page; `GET /api/affiliations/code/titanium` goes out without the query tail; localStorage `stl-auth-promocode.code` is `titanium`.
9. https://dev.is2l.net/743708 and https://dev.is2l.net/homepage?affiliation=743708 → the same RJ Bates page; two requests, `…/code/743708` and `…/code/TITANIUM`.
10. https://dev.is2l.net/QA7437?utm_source=test&utm_medium=cpc → signup CTA → step 2: the Referral code field shows `QA7437` only; sessionStorage `stl-advertising-tags` still holds the UTM values.
11. A profile that still has `stl-auth-promocode` with `titanium?utm_source=old` → https://dev.is2l.net/homepage shows the RJ page and the stored code is rewritten to `titanium`.
12. (Production build only) with `affiliate-headers` forced to A or B for an affiliate without a hero, block the variant script in DevTools and reload → the standard banner with its signup button, no empty block.

Unit suite, lint, typecheck and build pass on the shipped commit.

## Context for whoever picks this up next
- Branch selection lives in `headerKind` (`homepage-banner.component.ts`): `rj` first (TITANIUM, not for admins), then `hero` (custom hero, skeleton while loading), then `pending` → `ab-a` / `ab-b` / `default` for the default context with an affiliate code.
- `AffHeaderVariantService.resolve()` must be called only for test participants — calling it reports an exposure.
- The video modal is moved under `<body>` after render so it covers the fixed site header; `cdkTrapFocus` sits on the inner box so its anchors move with it. Keep its z-index above `.homepage-phone-button` (9999999).
- Animations run outside NgZone and write only signals; all timers stop on destroy.
- The global `img { width: auto; height: auto }` overrides image attributes — icon sizes are set in SCSS.
- When the test ends, remove the losing variant, the experiment read and the reserved-height block together.
- (Round 2) `HeroSettingsStore.isRjAffiliate` is the numeric-link verdict; `headerKind` checks it next to `isRjAffiliateCode` and the exposure effect skips both. `AffiliationsService.normalizeCode` is the single place the code is cleaned — new readers of `stl-auth-promocode` must go through `getCodeFromLocalStorage`, never `localStorage` directly.

## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
- `src/app/pages/homepage2/homepage2-banner/components/aff-feed-window/aff-feed-window.component.ts:30` — `AffFeedWindowComponent` (`app-aff-feed-window`)
- `src/app/pages/homepage2/homepage2-banner/components/aff-phone-feed/aff-phone-feed.component.ts:35` — `AffPhoneFeedComponent` (`app-aff-phone-feed`)
- `src/app/pages/homepage2/homepage2-banner/components/aff-watch-overview/aff-watch-overview.component.ts:28` — `AffWatchOverviewComponent` (`app-aff-watch-overview`)
- `src/app/pages/homepage2/homepage2-banner/components/aff-header-a/aff-header-a.component.ts:24` — `AffHeaderAComponent` (`app-aff-header-a`)
- `src/app/pages/homepage2/homepage2-banner/components/aff-header-b/aff-header-b.component.ts:24` — `AffHeaderBComponent` (`app-aff-header-b`)
- `src/app/pages/homepage2/homepage2-banner/components/homepage-banner/homepage-banner.component.ts:48` — `HomepageBannerComponent` (`app-homepage-banner`) · shown on `/homepage`, `/promo-homepage`
- `src/app/pages/homepage2/homepage2-banner/components/aff-header-rj/aff-header-rj.component.ts:17` — `AffHeaderRjComponent` (`app-aff-header-rj`)
- `src/app/pages/homepage2/homepage2-banner/components/aff-live-leads/aff-live-leads.component.ts:20` — `AffLiveLeadsComponent` (`app-aff-live-leads`)
- `src/app/shared/components/not-found/not-found.component.ts:25` — `NotFoundComponent` (`app-not-found`) · shown on `/**`, `/404`
- `src/app/pages/homepage2/homepage2-banner/aff-header-variant.service.ts:14` — `AffHeaderVariantService`
- `src/app/pages/homepage2/stores/hero-settings.store.ts:37` — `HeroSettingsStore`
- `src/app/core/services/affiliations.service.ts:34` — `AffiliationsService`
- `src/app/pages/homepage2/homepage2-banner/components/aff-live-leads/aff-lead.ts:23` — `AFF_MIN_FEED_LEADS`
- `src/app/pages/homepage2/homepage2-banner/components/aff-live-leads/aff-feed-motion.ts:17` — `twoSentences`
- `src/app/pages/homepage2/homepage2-banner/aff-header-variant.ts:4` — `AFF_HEADER_FLAG`

## Files changed
- **Added (44):** `affiliations.service.spec.ts`, `_aff-header-height.scss`, `aff-header-variant.service.spec.ts`, `aff-header-variant.service.ts`, `aff-header-variant.ts`, `aff-feed-window.component.html`, `aff-feed-window.component.scss`, `aff-feed-window.component.spec.ts`, `aff-feed-window.component.ts`, `aff-header-a.component.html`, `aff-header-a.component.scss`, `aff-header-a.component.ts` _+32 more_
- **Modified (6):** `affiliations.service.ts`, `homepage-banner.component.html`, `homepage-banner.component.scss`, `homepage-banner.component.ts`, `hero-settings.store.ts`, `not-found.component.ts`

<details><summary>diffstat</summary>

```
 .../aff-header-a/aff-header-a.component.scss       | 227 +++++++
 .../aff-header-a/aff-header-a.component.ts         |  39 ++
 .../aff-header-b/aff-header-b.component.html       |  82 +++
 .../aff-header-b/aff-header-b.component.scss       | 206 +++++++
 .../aff-header-b/aff-header-b.component.ts         |  39 ++
 .../aff-header-rj/aff-header-rj.component.html     |  96 +++
 .../aff-header-rj/aff-header-rj.component.scss     | 311 ++++++++++
 .../aff-header-rj/aff-header-rj.component.ts       |  32 +
 .../aff-live-leads/aff-feed-motion.spec.ts         |  21 +
 .../components/aff-live-leads/aff-feed-motion.ts   |  83 +++
 .../components/aff-live-leads/aff-lead.ts          | 211 +++++++
 .../aff-live-leads/aff-live-leads.component.html   |   5 +
 .../aff-live-leads/aff-live-leads.component.scss   |   3 +
 .../aff-live-leads.component.spec.ts               | 137 +++++
 .../aff-live-leads/aff-live-leads.component.ts     |  32 +
 .../aff-phone-feed/aff-phone-feed.component.html   |  66 ++
 .../aff-phone-feed/aff-phone-feed.component.scss   | 247 ++++++++
 .../aff-phone-feed.component.spec.ts               |  59 ++
 .../aff-phone-feed/aff-phone-feed.component.ts     | 127 ++++
 .../aff-watch-overview.component.html              |  67 +++
 .../aff-watch-overview.component.scss              | 119 ++++
 .../aff-watch-overview.component.spec.ts           |  82 +++
 .../aff-watch-overview.component.ts                |  80 +++
 .../homepage-banner/homepage-banner.component.html | 293 +++++----
 .../homepage-banner/homepage-banner.component.scss |  44 +-
 .../homepage-banner.component.spec.ts              | 215 +++++++
 .../homepage-banner/homepage-banner.component.ts   |  37 ++
 .../homepage2/stores/hero-settings.store.spec.ts   | 104 ++++
 .../pages/homepage2/stores/hero-settings.store.ts  |  28 +-
 .../not-found/not-found.component.spec.ts          |  86 +++
 .../components/not-found/not-found.component.ts    |  10 +-
 src/assets/img/aff-header/hood-line-m.webp         | Bin 0 -> 94780 bytes
 src/assets/img/aff-header/hood-line.webp           | Bin 0 -> 211766 bytes
 src/assets/img/aff-header/i-ai.webp                | Bin 0 -> 3962 bytes
 src/assets/img/aff-header/i-auto.webp              | Bin 0 -> 4870 bytes
 src/assets/img/aff-header/i-community.webp         | Bin 0 -> 3952 bytes
 src/assets/img/aff-header/i-sources.webp           | Bin 0 -> 3634 bytes
 src/assets/img/aff-header/rj-bates-hero.webp       | Bin 0 -> 35068 bytes
 src/assets/img/aff-header/stl-logo-small.svg       |  18 +
 50 files changed, 4567 insertions(+), 147 deletions(-)
```
</details>
