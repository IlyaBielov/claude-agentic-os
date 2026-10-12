**Capability: fonts** (spec: `.claude/specs/fonts/spec.md`)
Already true (living spec — gate context, not re-certified): Roboto/Montserrat absent from `*.scss`/`*.html`; Material controls, timepicker and deal-predictor in Poppins; shell routes (`/leads`, `/`) load Poppins/Inter as hashed `media/*.woff2` with two preloads and no Google Fonts traffic (Material Icons excluded until ISTL-7708); Typekit gone; no CLS on landings; perf compare on `/leads`, `/`, `/auth/login`.

## MODIFIED Requirements
### Requirement: Roboto and Montserrat are not referenced
The FE source — `*.ts` as well as `*.scss` and `*.html` — SHALL reference neither the Roboto nor the Montserrat family (only the monospace stack `'SF Mono', 'Roboto Mono', Consolas, monospace` in the next-purchase banner remains) and SHALL contain no Google Fonts URL (`fonts.googleapis.com`, `fonts.gstatic.com`) outside the Material Icons stylesheet line in `index.html`, which stays until ISTL-7708.
_Was: the grep covered `*.scss` and `*.html` only, so the Google URL in `stripe-fonts.ts` went unnoticed._
#### Scenario: Source tree references only Roboto Mono
- Given the worktree after implementation
- When `grep -rn "Roboto\|Montserrat" src --include='*.scss' --include='*.html' --include='*.ts'` runs
- Then the only matches are the two `Roboto Mono` lines in `next-purchase-banner.component.scss`, and `index.html` has no `family=Roboto` / `family=Montserrat` link
#### Scenario: No Google Fonts URL in the app source
- Given the worktree after implementation
- When `grep -rn "fonts.googleapis\|fonts.gstatic" src --include='*.ts' --include='*.scss' --include='*.html' --exclude='*.spec.ts'` runs (specs are excluded: their negative assertions and fixtures name the hosts on purpose)
- Then the only match is the Material Icons `<link>` in `src/index.html`, and `src/app/modules/stripe-payment/stripe-fonts.ts` matches nothing

### Requirement: Poppins and Inter are served from the app origin
The app SHALL load Poppins (300–700) and Inter (400–600) from its own origin as `media/*.woff2`, SHALL make no request to `fonts.googleapis.com` for a font family or to `fonts.gstatic.com` from any frame — including the Stripe Elements iframes, which SHALL receive Poppins 400 and 500 as `CustomFontSource` entries whose `src` are absolute URLs of the app's own hashed `media/poppins-latin-*.woff2` files, derived from the shell's `@font-face` rules — and the built `index.html` SHALL preload exactly Poppins 400 and Inter 400 with `crossorigin`.
_Was: the requirement covered the shell only; Stripe Elements were handed a `cssSrc` on `fonts.googleapis.com`, so every route mounting Stripe fields made three Google requests (the CSS from the top frame, two woff2 from the Stripe iframe)._
#### Scenario: Cold load fetches fonts from the app origin only
- Given a cold browser context (no cache)
- When a wholesaler loads `/leads` and, separately, a guest loads `/` and each settles (≥5 s)
- Then zero requests went to `fonts.gstatic.com` or to `fonts.googleapis.com/css2?family=…`, and at least one same-origin request to `/media/poppins-latin-*.woff2` and one to `/media/inter-latin-*.woff2` completed with 200 (the Material Icons stylesheet at `fonts.googleapis.com/icon` is excluded until ISTL-7708)
#### Scenario: Production build emits hashed font files and two preloads
- Given `npm run build:prod` on the worktree
- When it finishes
- Then it exits 0 with no budget error, `dist/stl/browser/media/` contains `poppins-latin-{300,400,500,600,700}-normal-<hash>.woff2` and `inter-latin-{400,500,600}-normal-<hash>.woff2`, `dist/stl/browser/index.html` contains exactly two `<link rel="preload" as="font" type="font/woff2" crossorigin …>` whose hrefs are files that exist in `media/`, and no file under `dist/stl/browser/` contains the substring `fonts.googleapis.com/css2` or a `fonts.gstatic.com` URL for Poppins, Inter, Roboto or Montserrat (the inlined Material Icons face from `fonts.gstatic.com/s/materialicons/` is excluded until ISTL-7708)
#### Scenario: Preloaded URLs are the URLs the stylesheet uses
- Given the built `index.html` and `dist/stl/browser/styles-*.css`
- When the two preload hrefs are compared with the `@font-face src` URLs for Poppins 400 and Inter 400
- Then they are byte-identical (same hashed name), so no preload is wasted
#### Scenario: Stripe font sources are the shell's Poppins faces with absolute hashed URLs
- Given a document whose same-origin stylesheet (`href` `https://host/styles-abc.css`) holds the shell's `@font-face` rules: Poppins 400 and 500 in latin and latin-ext (each `font-display: swap`, its `unicode-range`, `src: url(media/poppins-latin-400-normal-h1.woff2) format("woff2")` …), plus Poppins 300/600/700 and Inter 400/500/600
- When `stripeFontSources(document)` runs
- Then it returns exactly four entries, all `family: 'Poppins'`, weights `'400'` and `'500'` twice each (one per unicode range), `style: 'normal'`, `display: 'swap'`, the rule's `unicodeRange` copied, and each `src` equal to `url("https://host/media/poppins-latin[-ext]-<weight>-normal-<hash>.woff2") format("woff2")` — absolute, resolved against the sheet's `href`; no entry's `src` contains `fonts.googleapis.com` or `fonts.gstatic.com`; Inter and the other Poppins weights are absent
#### Scenario: An inline stylesheet resolves font URLs against the document base
- Given the Poppins 400 `@font-face` lives in a `<style>` element (sheet `href` null, as critters inlines it in production) with a relative `src`, and `document.baseURI` is `https://host/coupon-club-checkout`
- When `stripeFontSources(document)` runs
- Then the entry's `src` URL is `https://host/media/poppins-latin-400-normal-<hash>.woff2` (resolved against `baseURI`, not against the route path's parent)
#### Scenario: A cross-origin stylesheet is skipped, not fatal
- Given `document.styleSheets` holds first a sheet whose `cssRules` getter throws a `SecurityError` (the Material Icons link) and then the same-origin sheet with the Poppins rules
- When `stripeFontSources(document)` runs
- Then it does not throw and still returns the Poppins entries from the second sheet
#### Scenario: No Poppins rule yields no font source and never a third-party fallback
- Given a document whose stylesheets contain no Poppins `@font-face` at all
- When `stripeFontSources(document)` runs
- Then it returns an empty array (Stripe keeps its default face); no entry and no `cssSrc` pointing at any host is produced
#### Scenario: The Address Element hands the resolved sources to its Elements group
- Given `AddressElementComponent` created in a test document whose stylesheet declares the Poppins 400 face with a relative `src`
- When `elementsOptions()` is read
- Then its `fonts` is the `stripeFontSources(document)` result — one entry with `family 'Poppins'`, `weight '400'` and an absolute same-origin `src` — and no element of `fonts` has a `cssSrc` property; `appearance.variables.fontFamily` is still `'Poppins, sans-serif'`
#### Scenario: Stripe Elements load Poppins from the app origin on the coupon-club checkout
- Given a cold guest context (no cache, no login — a logged-in user is redirected to `/coupon-club`) with request capture across all frames
- When the guest loads `/coupon-club-checkout` and the Stripe address and card iframes (`js.stripe.com`) have mounted and the page settles (≥5 s)
- Then zero requests from any frame went to `fonts.gstatic.com` or to `fonts.googleapis.com` other than `/icon?family=Material+Icons`; at least one request issued by a `js.stripe.com` frame to `<origin>/media/poppins-latin-400-normal-*.woff2` completed with 200 and carried an `access-control-allow-origin` response header; and inside the Stripe address iframe `[...document.fonts]` contains a `Poppins` face with `status === 'loaded'`
#### Scenario: Stripe card fields on the auto-match signup load Poppins from the app origin
- Given a cold guest context with request capture across all frames
- When the guest loads `/auto-match-signup` (the registration card and its Stripe card group mount on load, class-hidden until the payment step) and the page settles (≥5 s)
- Then zero requests from any frame went to `fonts.gstatic.com` or to `fonts.googleapis.com` other than `/icon?family=Material+Icons`, at least one request from a `js.stripe.com` frame fetched `<origin>/media/poppins-latin-400-normal-*.woff2` with 200, and inside the Stripe card-number iframe `[...document.fonts]` contains a loaded `Poppins` face
#### Scenario: Card groups that register no font make no font request
- Given the `/coupon-club-checkout` page of the scenario above, whose `ngx-stripe-card-group` passes no `elementsOptions`
- When the card-number iframe has mounted
- Then that frame issued no request ending in `.woff2` and its `[...document.fonts]` holds no `Poppins` face — unchanged behavior, the fallback face it had before this ticket
#### Scenario: An authed Stripe page is Google-free too
- Given `ilya-wholesaler@` on `/subscription2-edit` (payment form with the Address Element) with DevTools network showing all frames
- When the Stripe fields render
- Then the `fonts.` filter shows only same-origin `/media/*.woff2` entries and no `fonts.googleapis.com` / `fonts.gstatic.com` row

## Spec map
| Requirement · Scenario | AC | Route | Target | Assert via |
|-------------------------|----|-------|--------|------------|
| Roboto and Montserrat are not referenced · Source tree references only Roboto Mono | AC1* — grep extended to `*.ts` | verify·manual | worktree grep | grep output: two `Roboto Mono` lines only |
| Roboto and Montserrat are not referenced · No Google Fonts URL in the app source | AC4* — source-level proof of "no Google Fonts" | verify·manual | worktree grep | grep output: `index.html` Material Icons line only |
| Poppins and Inter are served from the app origin · Cold load fetches fonts from the app origin only | — unchanged (living spec, e2e-todo backlog; not re-driven this round) | — | — | — |
| Poppins and Inter are served from the app origin · Production build emits hashed font files and two preloads | AC6 | verify·manual | `npm run build:prod` in the worktree + grep over `dist/stl/browser/` | exit 0, no budget error, initial size vs round 1, dist grep for `fonts.googleapis.com/css2` / gstatic empty outside Material Icons |
| Poppins and Inter are served from the app origin · Preloaded URLs are the URLs the stylesheet uses | — unchanged (living spec; `font-preload.mjs` untouched) | — | — | — |
| Poppins and Inter are served from the app origin · Stripe font sources are the shell's Poppins faces with absolute hashed URLs | AC4* — our mechanism: Poppins 400/500, CSSOM-derived | unit | `src/app/modules/stripe-payment/stripe-fonts.spec.ts` (service-like pure function) | return value: length 4, family/weight/display/unicodeRange, `src` regex `^url\("https://host/media/poppins-latin(-ext)?-(400\|500)-normal-[^"]+\.woff2"\) format\("woff2"\)$`, no Google host, no Inter/300/600/700 |
| Poppins and Inter are served from the app origin · An inline stylesheet resolves font URLs against the document base | own — Safari/jsdom serialize relative `url()`; prod critters inlines the face | unit | `stripe-fonts.spec.ts` | return value `src` absolute against `baseURI` |
| Poppins and Inter are served from the app origin · A cross-origin stylesheet is skipped, not fatal | own — `index.html:71` Material Icons sheet throws on `cssRules` | unit | `stripe-fonts.spec.ts` | no throw; entries from the second sheet |
| Poppins and Inter are served from the app origin · No Poppins rule yields no font source and never a third-party fallback | own — regression guard against a Google fallback | unit | `stripe-fonts.spec.ts` | return value `[]`, no `cssSrc` anywhere |
| Poppins and Inter are served from the app origin · The Address Element hands the resolved sources to its Elements group | AC4 | unit | `src/app/modules/stripe-payment/components/address-element/address-element.component.spec.ts` (component; template overridden to `''`, typed fakes of `StripePaymentState` / `UserStore`) | `elementsOptions().fonts` shape (family, weight, absolute `src`, no `cssSrc`), `appearance.variables.fontFamily` |
| Poppins and Inter are served from the app origin · Stripe Elements load Poppins from the app origin on the coupon-club checkout | AC4 | verify·e2e | running app, guest, `/coupon-club-checkout` (QA's repro) · Stripe Elements load Poppins from the app origin on the coupon-club checkout | `page.on('request'/'response')` across frames: 0 Google (excluding Material Icons), ≥1 `js.stripe.com`-frame request to `/media/poppins-latin-400-normal-*.woff2` 200 with `access-control-allow-origin`; `frame.evaluate` on the address iframe: loaded `Poppins` in `document.fonts` |
| Poppins and Inter are served from the app origin · Stripe card fields on the auto-match signup load Poppins from the app origin | AC4* — QA's page list; the card-group wiring (`registration-card.component.ts:114`) | verify·e2e | running app, guest, `/auto-match-signup` · Stripe card fields on the auto-match signup load Poppins from the app origin | same capture; `frame.evaluate` on the card-number iframe |
| Poppins and Inter are served from the app origin · Card groups that register no font make no font request | own — ADJACENT smoke of the four untouched card groups; the paired negative that shows the iframe assertion discriminates | verify·e2e | running app, guest, `/coupon-club-checkout` (same test file) · Card groups that register no font make no font request | card-number frame: no `.woff2` request, no `Poppins` face in `document.fonts` |
| Poppins and Inter are served from the app origin · An authed Stripe page is Google-free too | AC4* — one authed control among QA's six pages (same `AddressElementComponent`) | verify·manual | running app, `ilya-wholesaler@`, `/subscription2-edit` | DevTools / playwright-cli network list filtered by `fonts.` with all frames |
> Unit scenarios: 5 (step 4 `/dev-specs` runs). Verify: 3 `e2e` (one pending file `.claude/e2e/fonts/ISTL-7699.pending.spec.ts`, guest, no `asRole`) + 4 `manual`. The living spec's `e2e-todo` lines for the other three scenarios of the MODIFIED requirement stay a backlog item of the capability, not of this round.
