# Capability: Fonts
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Roboto and Montserrat are not referenced
The FE source SHALL reference neither the Roboto nor the Montserrat family — only the monospace stack `'SF Mono', 'Roboto Mono', Consolas, monospace` in the next-purchase banner remains.

#### Scenario: Source tree references only Roboto Mono
- Given the worktree after implementation
- When `grep -rn "Roboto\|Montserrat" src --include='*.scss' --include='*.html'` runs
- Then the only matches are the two `Roboto Mono` lines in `next-purchase-banner.component.scss`, and `index.html` has no `family=Roboto` / `family=Montserrat` link

_Provenance:_ ISTL-7699 · verify · source grep of `*.scss` / `*.html`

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
The app SHALL load Poppins (300–700) and Inter (400–600) from its own origin as `media/*.woff2`, SHALL make no request to `fonts.googleapis.com` for a font family or to `fonts.gstatic.com`, and the built `index.html` SHALL preload exactly Poppins 400 and Inter 400 with `crossorigin`.

#### Scenario: Cold load fetches fonts from the app origin only
- Given a cold browser context (no cache)
- When a wholesaler loads `/leads` and, separately, a guest loads `/` and each settles (≥5 s)
- Then zero requests went to `fonts.gstatic.com` or to `fonts.googleapis.com/css2?family=…`, and at least one same-origin request to `/media/poppins-latin-*.woff2` and one to `/media/inter-latin-*.woff2` completed with 200 (the Material Icons stylesheet at `fonts.googleapis.com/icon` is excluded until ISTL-7708)

#### Scenario: Production build emits hashed font files and two preloads
- Given `npm run build:prod` on the worktree
- When it finishes
- Then it exits 0 with no budget error, `dist/stl/browser/media/` contains `poppins-latin-{300,400,500,600,700}-normal-<hash>.woff2` and `inter-latin-{400,500,600}-normal-<hash>.woff2`, `dist/stl/browser/index.html` contains exactly two `<link rel="preload" as="font" type="font/woff2" crossorigin …>` whose hrefs are files that exist in `media/`, and contains no `fonts.googleapis.com/css2` substring and no `fonts.gstatic.com` URL for Poppins, Inter, Roboto or Montserrat (the inlined Material Icons face from `fonts.gstatic.com/s/materialicons/` is excluded until ISTL-7708)

#### Scenario: Preloaded URLs are the URLs the stylesheet uses
- Given the built `index.html` and `dist/stl/browser/styles-*.css`
- When the two preload hrefs are compared with the `@font-face src` URLs for Poppins 400 and Inter 400
- Then they are byte-identical (same hashed name), so no preload is wasted

_Provenance:_ ISTL-7699 · e2e-todo · /leads (wholesaler), / (guest) network capture · verify · build:prod output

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
The before/after measurement on the same setup SHALL show the Google Fonts hosts gone from every route and first-paint metrics on `/leads` no worse.

#### Scenario: compare.md proves the hosts are gone and paint is no worse
- Given `work/ISTL-7699/perf/before/` taken on the untouched tree and `after/` on the implemented tree
- When `perf.sh ISTL-7699 compare` runs
- Then `compare.md` shows 0 requests to `fonts.googleapis.com`/`fonts.gstatic.com` on `/leads`, `/` and `/auth/login` (before: >0), 3p KB lower on each, and `/leads` LCP (FCP when captured) lower or within the ±15 % noise band — never worse

_Provenance:_ ISTL-7699 · verify · perf.sh compare on /leads, /, /auth/login
