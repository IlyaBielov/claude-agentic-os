# Capability: Fonts
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Roboto and Montserrat are not referenced
The FE source — `*.ts` as well as `*.scss` and `*.html` — SHALL reference neither the Roboto nor the Montserrat family (only the monospace stack `'SF Mono', 'Roboto Mono', Consolas, monospace` in the next-purchase banner remains) and SHALL contain no Google Fonts URL (`fonts.googleapis.com`, `fonts.gstatic.com`) anywhere, `index.html` included.

_Was: the Material Icons stylesheet line in `index.html` was the one allowed Google Fonts URL, «until ISTL-7708»._

#### Scenario: No Google Fonts URL in the app source
- Given worktree після реалізації · When `grep -rnE "fonts.googleapis|fonts.gstatic" src --include='*.ts' --include='*.scss' --include='*.html' --exclude='*.spec.ts'` · Then жодного рядка з `Material+Icons` / `icon?family` / `materialicons`; єдиний дозволений рядок на гілці — `src/app/modules/stripe-payment/stripe-fonts.ts:9` (Stripe-шрифт ISTL-7699, на dev уже з власного origin — гілка dev не вливає); `grep -c 'googleapis' src/index.html` → `1` (лише preconnect `maps.googleapis.com`)

#### Scenario: Source tree references only Roboto Mono
- Given the worktree after implementation
- When `grep -rn "Roboto\|Montserrat" src --include='*.scss' --include='*.html' --include='*.ts'` runs
- Then the only matches are the two `Roboto Mono` lines in `next-purchase-banner.component.scss`, and `index.html` has no `family=Roboto` / `family=Montserrat` link

_Provenance:_ ISTL-7699 · verify · source grep of `*.ts` / `*.scss` / `*.html` · ISTL-7708 · check · `grep -rnE "fonts.googleapis|fonts.gstatic" src --include='*.ts' --include='*.scss' --include='*.html' --exclude='*.spec.ts'`

### Requirement: Material controls, the timepicker and the deal-predictor dialog use Poppins
Material select triggers and options, the dialog title, the expansion-panel header and body, the ngx-material-timepicker and the deal-predictor dialog's info block SHALL render in Poppins.

#### Scenario: Material overrides resolve to Poppins
- Given a route rendering a `mat-select`, a `mat-dialog` and a `mat-expansion-panel` (the verify agent picks the routes and records them)
- When each control is rendered/opened
- Then `getComputedStyle(...).fontFamily` of the select value, an option label, the dialog title and the panel header starts with `Poppins`, and no element in those controls resolves to `Roboto`

#### Scenario: Deal-predictor dialog info block renders in Poppins
- Given the deal-predictor dialog is open on `/leads`
- When its `__info` block is inspected
- Then its computed `font-family` starts with `Poppins`

_Provenance:_ ISTL-7699 · verify · running app mat-select / mat-dialog / mat-expansion-panel, /leads deal-predictor dialog

### Requirement: Poppins and Inter are served from the app origin
The app SHALL load Poppins (300–700) and Inter (400–600) from its own origin as `media/*.woff2`, SHALL make no request to `fonts.googleapis.com` or `fonts.gstatic.com` from any frame — including the Stripe Elements iframes, which SHALL receive Poppins 400 and 500 as `CustomFontSource` entries whose `src` are absolute URLs of the app's own hashed `media/poppins-latin-*.woff2` files, derived from the shell's `@font-face` rules — and the built `index.html` SHALL preload exactly Poppins 400 and Inter 400 with `crossorigin`.

_Was: a request to `fonts.googleapis.com/icon?family=Material+Icons` and the inlined `fonts.gstatic.com/s/materialicons/` face were excluded «until ISTL-7708»._

#### Scenario: Cold load fetches fonts from the app origin only
- Given свіжий контекст без кешу із записом запитів (локальний `UI-LEADFEED-PERF-03`) · When гість відкриває `/auth/login` і `/coupon-club-checkout`, далі admin-wholesaler входить і відкриває `/leads`, кожна сторінка осідає · Then 0 запитів до `fonts.googleapis.com/icon?family=Material+Icons` і `fonts.gstatic.com/s/materialicons/` з будь-якого фрейму на всіх трьох сторінках; на `/auth/login` і `/leads` — 0 запитів до цих хостів узагалі (на `/coupon-club-checkout` фрейм Stripe гілки ще бере Poppins з Google — це ISTL-7699, на dev уже виправлено); на `/coupon-club-checkout` 0 нерозв'язаних `app-icon`-фрагментів (око варіанта B), сторінки рендеряться без помилок спрайта

#### Scenario: Production build emits hashed font files and two preloads
- Given `npm run build:prod` на worktree · When завершився · Then exit 0 без budget-помилок, `dist/stl/browser/index.html` містить рівно два `<link rel="preload" as="font" … crossorigin>`, і `grep -rlE 'Material\+Icons|icon\?family|materialicons' dist/stl/browser | wc -l` → `0` (виняток для Material Icons знято; Stripe-URL гілки — ISTL-7699, на dev його нема)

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
- Then zero requests from any frame went to `fonts.gstatic.com` or to `fonts.googleapis.com`; at least one request issued by a `js.stripe.com` frame to `<origin>/media/poppins-latin-400-normal-*.woff2` completed with 200 and carried an `access-control-allow-origin` response header; and inside the Stripe address iframe `[...document.fonts]` contains a `Poppins` face with `status === 'loaded'`

#### Scenario: Stripe card fields on the auto-match signup load Poppins from the app origin
- Given a cold guest context with request capture across all frames
- When the guest loads `/auto-match-signup` (the registration card and its Stripe card group mount on load, class-hidden until the payment step) and the page settles (≥5 s)
- Then zero requests from any frame went to `fonts.gstatic.com` or to `fonts.googleapis.com`, at least one request from a `js.stripe.com` frame fetched `<origin>/media/poppins-latin-400-normal-*.woff2` with 200, and inside the Stripe card-number iframe `[...document.fonts]` contains a loaded `Poppins` face

#### Scenario: Card groups that register no font make no font request
- Given the `/coupon-club-checkout` page of the scenario above, whose `ngx-stripe-card-group` passes no `elementsOptions`
- When the card-number iframe has mounted
- Then that frame issued no request ending in `.woff2` and its `[...document.fonts]` holds no `Poppins` face — unchanged behavior, the fallback face it had before this ticket

#### Scenario: An authed Stripe page is Google-free too
- Given `ilya-wholesaler@` on `/subscription2-edit` (payment form with the Address Element) with DevTools network showing all frames
- When the Stripe fields render
- Then the `fonts.` filter shows only same-origin `/media/*.woff2` entries and no `fonts.googleapis.com` / `fonts.gstatic.com` row

_Provenance:_ ISTL-7699 · `stripe-fonts.spec.ts` · `address-element.component.spec.ts` · unit · e2e-todo · /leads (wholesaler), / (guest) network capture · verify · /coupon-club-checkout, /auto-match-signup (guest, Stripe frames), build:prod output · ISTL-7708 · `UI-LEADFEED-PERF-03` · e2e · ISTL-7708 · check · `npm run build:prod`

### Requirement: No third-party font stylesheet is loaded
The app SHALL load no third-party font stylesheet: the Typekit link (`use.typekit.net/ytv7pvj.css`) and its preconnect SHALL be absent, so no font request ever blocks first paint.

#### Scenario: Cold load makes no request to use.typekit.net
- Given a cold load of `/leads` (wholesaler) and `/` (guest) with network capture
- When each page settles (≥5 s)
- Then zero requests went to `use.typekit.net` or `p.typekit.net`, and `index.html` (source and `dist/stl/browser/index.html`) contains no `typekit` substring

_Provenance:_ ISTL-7699 · e2e-todo · /leads (wholesaler), / (guest) network capture

### Requirement: Self-hosted fonts cause no layout jump on landings
The swap from fallback to Poppins/Inter SHALL cause no visible layout jump on the public and authed landings.

#### Scenario: Landings show no cumulative layout shift from the font swap
- Given `/`, `/pro-plan`, `/coupon-club`, `/auto-match-landing`, `/referral-program`, `/closer-program`, `/premium` (guest where public, wholesaler otherwise), each loaded cold with a `layout-shift` PerformanceObserver
- When each page settles (≥5 s)
- Then the summed CLS is ≤ 0.1 and not higher than the same page measured on the untouched tree, and a before/after screenshot pair shows no element moved

_Provenance:_ ISTL-7699 · verify · 7 landing routes, layout-shift observer

### Requirement: First load carries no Google Fonts traffic
The before/after measurement on the same setup SHALL show the Google Fonts hosts gone from every route — the Material Icons stylesheet included — and first-paint metrics on `/leads` no worse.

_Was: the hosts were «gone» except the Material Icons stylesheet, which ISTL-7699 left for ISTL-7708._

#### Scenario: compare.md proves the hosts are gone and paint is no worse
- Given `work/ISTL-7708/perf/before/` на дереві до кроку 1 і `after/` на реалізованому · When `perf.sh ISTL-7708 compare` · Then `compare.md` показує 0 запитів до `fonts.googleapis.com`/`fonts.gstatic.com` на `/leads`, `/auth/login` і `/` (до: ≥ 1 — `/icon?family=Material+Icons`), 3p KB нижче на кожному, `/leads` LCP (FCP, якщо є) не гірше за ±15 % шуму, і render-blocking без Material Icons — різниця переноситься у FE-Impact

Also touches: `search-filters` (цитує `leads-filters.component.spec.ts:878`) — у `leads-filters` міняється лише іконка кнопки «Clear» (:85), county-кеш не чіпається; `orders-list-filters` («no legacy `app-leads-filters` markup», :88) — селектор і DOM `leads-filters` без змін; `dependency-hygiene` — видалення `exit-intent-dialog/` робить сценарій :23 істинним і на гілці, жодна вимога не змінюється; `choose-lead-select` (`closer-program-choose-lead.component.spec.ts`) — prefix-іконка і проєктований Clear у select-search, вибір ліда без змін; `admin-provider-pings` (`provider-pings.component.spec.ts`) — імпорт `MatIconModule` → `IconComponent`, у шаблоні лише проєкція Clear у select-search, фільтри без змін; `company-lead-refund` (`issue-create.store.spec.ts`) — `issue-create.store.ts` не змінюється; `third-party-scripts` («index.html carries no dead third-party blocks», :199) — список маркерів :205 не називає Material Icons, вимога не змінюється.

_Provenance:_ ISTL-7699 · verify · perf.sh compare on /leads, /, /auth/login · ISTL-7708 · check · `bash .claude/scripts/perf/perf.sh ISTL-7708 compare`
