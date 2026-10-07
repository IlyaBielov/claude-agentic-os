# Capability: Bundle Budgets
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Repeatable bundle statistics
The production build SHALL be reproducible with statistics via `npm run build:stats`, which writes an
esbuild metafile `stats.json` next to the browser output and exits 0.

#### Scenario: Local run writes the metafile
- Given a worktree with dependencies installed and no `dist/`
- When `npm run build:stats` is run
- Then the process exits 0 and `dist/stl/stats.json` exists with top-level `inputs` and `outputs` keys
  that load in the esbuild analyzer

_Provenance:_ ISTL-7696 · verify · `npm run build:stats` (PR #883)

### Requirement: Initial bundle budget
The production build SHALL print a budget WARNING when the initial total exceeds the fixed limit of 2500kb and SHALL fail with a non-zero exit when it exceeds the fixed limit of 3mb (3000kb, decimal units), in every one of the ten optimized configurations; growth that keeps the initial total under 2500kb produces no budget message.

#### Scenario: Clean dev build passes without any initial budget message
- Given a checkout of `origin/dev` at its current HEAD (73a20e829 on 2026-10-07, initial ≈ 1 996.8 kB) with the 2500kb / 3mb budgets
- When `npm run build:prod` is run
- Then the process exits 0 and no `initial` budget WARNING or ERROR line is printed

#### Scenario: Eager growth that stays under the warning limit is silent
- Given a temporary eager import that raises the initial total by about 200 kB while keeping it under 2500kb
- When `npm run build:prod` is run
- Then the process exits 0 and no `initial` budget WARNING or ERROR line is printed

#### Scenario: Eager growth between the warning and error limits warns only
- Given a temporary eager import that puts the initial total above 2500kb and below 3mb
- When `npm run build:prod` is run
- Then "Initial total exceeded maximum budget" is printed as a WARNING and the process exits 0

#### Scenario: Eager growth over the error limit fails the build
- Given a temporary eager import that puts the initial total above 3mb
- When `npm run build:prod` is run
- Then "Initial total exceeded maximum budget" is printed as an ERROR and the process exits non-zero

_Provenance:_ ISTL-7696 · verify · `npm run build:prod` on `origin/dev` + temporary eager pads 200 kB / 750 kB / 1.3 MB (PR #898)

### Requirement: Component style budget
The production build SHALL warn for any component stylesheet over 100 kB and SHALL fail with a
non-zero exit for any component stylesheet over the error limit kept as headroom for the
event-balance-packages stylesheet.

#### Scenario: No built stylesheet exceeds the component style warning
- Given the current code, where `event-balance-packages.component.scss` is not part of the build
  because its route is commented out
- When `npm run build:prod` is run
- Then no `anyComponentStyle` message is printed and the process exits 0

#### Scenario: Stylesheet over the error limit fails the build
- Given a temporary component stylesheet padded above the error limit
- When `npm run build:prod` is run
- Then an `anyComponentStyle` ERROR naming it is printed and the process exits non-zero

_Provenance:_ ISTL-7696 · verify · `npm run build:prod` + temporarily padded stylesheet (PR #883)

### Requirement: Budget parity across configurations
All ten optimized build configurations SHALL carry byte-identical `budgets` blocks.

#### Scenario: Ten identical blocks
- Given `angular.json` after the change
- When the configurations are inspected
- Then `"budgets"` occurs exactly 10 times and the set of distinct `budgets` values has size 1

_Provenance:_ ISTL-7696 · verify · `angular.json` read-through (PR #883)

### Requirement: Deploy builds enforce the error budget
The production-optimized builds the deploy workflows run (`build:dev`, `build:prod` and the other
per-environment scripts) SHALL exit non-zero when a build exceeds a `maximumError` budget, which fails
the workflow step (no `continue-on-error`).

#### Scenario: Over-budget build fails the deploy build command
- Given the budgets set in every deploy configuration and a temporary eager import that puts the
  initial total above the error limit
- When `npm run build:dev` (the command `dev-ci.yml` runs) is run
- Then the build prints the ERROR line and exits non-zero

_Provenance:_ ISTL-7696 · verify · `npm run build:dev` + `dev-ci.yml` read-through (PR #883)

### Requirement: Budget-lowering agreement
The repository README SHALL document the fixed initial budget limits, the team agreement for changing them, and the dated measurement history they are judged against.

#### Scenario: README states the fixed limits and the change rule
- Given the README after the change
- When a reader opens the bundle budgets section
- Then the budget table shows `initial` 2500kb / 3mb and `anyComponentStyle` 100kb / 1mb, the text states that the initial limits are fixed team values agreed 2026-10-06, that a limit is changed in either direction only by FE-team agreement recorded as a dated line in the section, that a limit is never raised to make a PR pass without that, and that a PR shrinking the initial bundle records the new measured size in the measurement table in the same PR; no sentence derives the current limits from a measured baseline or a 90 % rule

#### Scenario: README carries the dated measurement history
- Given the README after the change
- When the measurement table is read
- Then it lists the 2026-10-05 baseline rows (`origin/main` 04c22eb68, `origin/dev` 34ac21239, exact bytes per configuration shape) marked as the source of the superseded 1620kb / 1801kb limits, and a 2026-10-07 `origin/dev` 73a20e829 row with the initial size (≈ 1 996.8 kB, 36 files) and the Datadog ≈ 233 kB note; the component-style paragraph (no compiled stylesheet over 100 kB, `event-balance-packages.component.scss` re-enable risk, ISTL-7700) and the `build:stats` regeneration instructions are still present, and the stats paragraph no longer claims the budgets "include" the named-chunk margin

_Provenance:_ ISTL-7696 · verify · `README.md` § Bundle budgets (PR #898)

### Requirement: Bundle baseline recorded
The ticket SHALL carry a bundle baseline measured at a named SHA on both `origin/main` and
`origin/dev`.

#### Scenario: Baseline report is complete
- Given the baseline measurement is done
- When the report attached to the ticket is read
- Then it contains, for both SHAs, the initial size in kB with the exact byte count, the eager-package
  list (swiper, ngx-stripe, angular-oauth2-oidc, ngx-sharebuttons/@fortawesome, hammerjs) with
  presence in the main chunk, the top-20 chunks, the lazy-chunk list with sizes and the chunks shared
  between them, and a pointer to `stats.json`

#### Scenario: /leads runtime baseline is attached
- Given a prod-optimized local build served against the local backend and a logged-in wholesaler with
  an empty HTTP cache
- When Lighthouse (mobile, simulated Slow 4G) and a Network recording of `/leads` are taken
- Then the report lists the Lighthouse scores and metrics, the XHR count before the first lead card
  renders, the transfer size of `GET /providers/all`, and the time of the first Intercom and Survicate
  request relative to LCP

_Provenance:_ ISTL-7696 · verify · `ISTL-7696-FE-IMPACT.md` (Jira attachment) + `/leads` Lighthouse
