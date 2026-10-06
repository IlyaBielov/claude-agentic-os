# Code coverage

```bash
npm i -D @vitest/coverage-v8
ng test --no-watch --code-coverage   # builder option is `codeCoverage`; CLI flag is --code-coverage (NOT --coverage)
```

## Coverage is a guide, not a goal (read this first)
Coverage shows what code **executed**, never what was **verified** — a line runs green while its
behavior is asserted nowhere. So (molily, *Testing Angular*):
- **100% is not the target.** *"Software testing is not a competition… don't reach a score for the
  sake of it."* Chasing an arbitrary mark manufactures execute-only tests indistinguishable in the
  report from real ones — false confidence plus maintenance cost.
- **The report is a discovery tool**, best read *while writing tests* to find untested branches, and
  as a **declining-score alarm**. Healthy trajectory: a slowly rising floor, ratcheted in small
  steps — never a mandated sprint to a round number.
- **Weight branch coverage on logic highest** — a missed `else` is a missed behavior; line coverage
  hides it. Gate on `branches` (below), demand more of services/stores than of glue.
- **Never game the denominator.** `/* v8 ignore */` / `/* istanbul ignore */` comments added to hit
  a number are the canonical form of gaming — they hide code instead of testing or deleting it. An
  ignore comment is legitimate ONLY for genuinely undriveable framework artifacts (e.g. a
  signal-factory branch), each one justified; it is a BLOCKING review finding when it masks real
  logic. Prefer honest 99.3%/81% over ignore-padded 100%.

## angular.json — the ONLY coverage options the Angular builder honors
The `@angular/build:unit-test` builder does **not** read a `vitest.config.ts`, so Vitest-native
`coverage.*` keys (`thresholds`, `include`, `watermarks`, `all`) **do nothing here**. The builder
exposes exactly three:
```jsonc
"test": {
  "builder": "@angular/build:unit-test",
  "options": {
    "buildTarget": "<project>:build:development",
    "tsConfig": "tsconfig.spec.json",
    "runner": "vitest",
    "codeCoverageReporters": ["text-summary", "text", "html", "lcov"],
    "codeCoverageExclude": [
      "**/assets/**",              // ← WITHOUT this you get 0% noise
      "**/firebase-messaging-sw.js",
      "**/*.spec.ts",
      "src/main.ts",
      "src/polyfills.ts",
      "src/environments/**",
      "**/*.d.ts"
    ]
  }
}
```

## ⚠ The "0% / hundreds of asset files" gotcha (important)
Out of the box, v8 reports the **built output** it serves — `dist/test-out/<ts>/…` including copied
**assets** (ckeditor bundles + translations, `firebase-messaging-sw.js`), all at 0%. That is not a
bug in your tests; it's missing scope. There is **no `codeCoverageInclude`** option, so you must
**exclude** the noise via `codeCoverageExclude` (above). After that the report shows only real
`src/**` files, with true percentages, e.g.:
```
File               | % Stmts | % Branch | % Funcs | % Lines
All files          |     100 |      100 |     100 |     100
 ...-label.pipe.ts |     100 |      100 |     100 |     100
```
Also: files are only listed once a spec **imports** them — a file no test touches won't appear
(the builder has no "report all uncovered files" switch).

## ⚠ Coverage needs jsdom — v8 coverage is EMPTY in browser mode
v8 code coverage instruments the Node/jsdom context; in **browser mode it reports 0/0** (no source
instrumented). So if your default `test` target uses `browsers` (browser-first, e.g. for the IDE
gutter), run **coverage on a separate jsdom target**:
```jsonc
// angular.json → architect
"test":     { "builder": "@angular/build:unit-test", "options": { …, "browsers": ["chromium"] } },   // gutter = browser
"test-cov": { "builder": "@angular/build:unit-test", "options": {                                     // jsdom = real coverage
  "buildTarget": "<p>:build:development", "tsConfig": "tsconfig.spec.json", "runner": "vitest",
  "setupFiles": ["src/test-setup.ts"],                              // ← MUST mirror the `test` target, else jest-dom matchers are missing (toHaveTextContent → "Invalid Chai property")
  "codeCoverage": true, "codeCoverageReporters": ["text-summary","text","html","json-summary"],   // json-summary → coverage-gate.sh reads coverage-summary.json
  "codeCoverageExclude": ["**/assets/**","**/firebase-messaging-sw.js","**/*.spec.ts","src/main.ts","src/polyfills.ts","src/environments/**","**/*.d.ts"] } }
```
```jsonc
"test:coverage":      "ng run <p>:test-cov --no-watch",
"test:coverage:html": "npm run test:coverage && node -e \"const c=process.platform==='win32'?'start':process.platform==='darwin'?'open':'xdg-open';require('child_process').exec(c+' coverage/index.html')\""
```
(If your default target is jsdom-first, you don't need the extra target — just `ng test --no-watch --code-coverage`.)

## Thresholds (CI gate)
The builder has **no `coverageThresholds`** option. Gate in CI with the `scripts/coverage-gate.sh`
helper — add `"json-summary"` to `codeCoverageReporters` so it can read `coverage/coverage-summary.json`,
then `bash scripts/coverage-gate.sh 80 --metric branches`. (Or feed `coverage/lcov.info` to an
external checker.) Gate on **`branches`**, not just lines — high line coverage ≠ meaningful.

## Pitfalls
- Missing `@vitest/coverage-v8` → coverage silently unavailable.
- Using `--coverage` → `Unknown argument: coverage`; the flag is `--code-coverage`.
- Forgetting `codeCoverageExclude` → the asset-noise report above.
