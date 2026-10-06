# Vitest UI (interactive dashboard)

## TL;DR for THIS stack (Angular builder)
The Angular `@angular/build:unit-test` builder **ignores a hand-written `vitest.config.ts`**, so
the classic `vitest --ui` flow (`@vitest/ui`, port `51204`, `/__vitest__/`, `test.ui`/`test.api`
config) does **not** apply. You don't need it: **browser mode already serves the full interactive
Vitest Browser UI** at `/__vitest_test__/` — test tree, Fail/Pass/Skip/Only filters, per-test and
run-all buttons, a live component render panel, a pass/fail Dashboard, and module graph.
⚠ **Coverage numbers are NOT meaningful here** — v8 instruments the Node/jsdom context, so in
browser mode coverage reports 0/0. For real coverage use `scripts/coverage-gate.sh` (jsdom
`test-cov` target); see [coverage](coverage.md).

**One command:**
```bash
bash scripts/test-ui.sh           # opens ONE "Chrome for Testing" window that IS the interactive UI
bash scripts/test-ui.sh --open    # ALSO try to open it in your default browser (best-effort)
bash scripts/test-ui.sh --headless# executor headless (CI/no-UI — no visible dashboard)
bash scripts/test-ui.sh --coverage# ⚠ browser-mode coverage is EMPTY (0/0) — use coverage-gate.sh for real numbers
bash scripts/test-ui.sh stop      # stop the runner
```
By default the executor is **headed**: Playwright opens a single **"Chrome for Testing"** window
that renders the full Vitest Browser UI (test tree, filters, run/rerun buttons, live render,
Dashboard). **That window IS the UI you see and control** — it's the "default chromium for test".
⚠ The UI lives on the executor's *own* port inside that window; opening the same URL in a *different*
browser can mismatch the session and render **blank**, so `--open` is best-effort — prefer the
Chrome-for-Testing window.
Manual equivalent:
```bash
ng test --browsers=chromium --watch      # NOT CI=true (CI forces headless)
```
The Browser-UI port is **dynamic** (e.g. `http://localhost:63315/__vitest_test__/`); the script
finds it by probing localhost listeners for a `200` on `/__vitest_test__/`.

## angular.json "super config" (the real knobs)
```jsonc
"test": {
  "builder": "@angular/build:unit-test",
  "options": {
    "buildTarget": "<project>:build:development",
    "tsConfig": "tsconfig.spec.json",
    "runner": "vitest",
    "browsers": ["chromium"],          // omit → jsdom (headless, fast); present → real browser
    "watch": true,                     // reruns on change (also default in a TTY)
    "codeCoverage": true,              // ⚠ EMPTY in browser mode — real coverage needs a jsdom target
    "codeCoverageReporters": ["html"],
    "setupFiles": ["src/test-setup.ts"],
    "providersFile": "src/test-providers.ts"
  }
}
```
- A browser name ending in `Headless` (e.g. `chromiumHeadless`) runs headless; `CI=true` forces
  headless regardless. For a **visible, controllable** window use `chromium` and don't set `CI`.
- `codeCoverage: true` (+ `@vitest/coverage-v8`) adds a coverage tab, but in browser mode it shows
  **0/0** (v8 instruments jsdom, not the browser) — run coverage on a jsdom `test-cov` target instead.

## Standalone Vitest UI (reference only — NOT used by the Angular builder)
```bash
npm i -D @vitest/ui
vitest --ui            # → http://localhost:51204/__vitest__/
```
```ts
// vitest.config.ts  (only honored when running raw `vitest`, not `ng test`)
export default defineConfig({ test: { api: { port: 51204 }, open: true } });
```
Also: `reporters: ['default', 'html']` writes a static HTML report (`npx vite preview --outDir ./html`).

## Open it in YOUR browser
Browser mode opens a Playwright-controlled "Chrome for Testing" window automatically. To drive the
same session from your normal browser, open the printed `/__vitest_test__/` URL there too
(`scripts/test-ui.sh` does this via `xdg-open`). Both connect to the same watch session.
