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
The production build SHALL print a budget warning when the initial total exceeds the measured baseline
minus 10 % and SHALL fail with a non-zero exit when it exceeds the measured baseline.

#### Scenario: Clean baseline build passes with the target warning
- Given the code at the measured baseline SHA with the budgets set
- When `npm run build:prod` is run
- Then the process exits 0, no `initial` budget ERROR is printed, and exactly one `initial` WARNING is
  printed because the warning limit is the −10 % target below the measured size

#### Scenario: Eager growth inside the warning band warns only
- Given a temporary eager import that puts the initial total between the warning and error limits
- When `npm run build:prod` is run
- Then "Initial total exceeded maximum budget" is printed as a WARNING and the process exits 0

#### Scenario: Eager growth over the error limit fails the build
- Given a temporary eager import that puts the initial total above the error limit
- When `npm run build:prod` is run
- Then "Initial total exceeded maximum budget" is printed as an ERROR and the process exits non-zero

_Provenance:_ ISTL-7696 · verify · `npm run build:prod` + temporary eager import (PR #883)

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
The repository README SHALL document the bundle-budget agreement and the measured baseline it was set
from.

#### Scenario: README states the rule and the baseline
- Given the README after the change
- When a reader opens the bundle budgets section
- Then it states that every PR shrinking the initial bundle lowers both initial limits in the same PR,
  names the measured baseline (SHA, initial size, warning, error), states that no compiled component
  stylesheet exceeds 100 kB today and names `event-balance-packages.component.scss` (route commented
  out, shrunk by ISTL-7700) as the re-enable risk, and explains how to regenerate `stats.json`

_Provenance:_ ISTL-7696 · verify · `README.md` § Bundle budgets (PR #883)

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
