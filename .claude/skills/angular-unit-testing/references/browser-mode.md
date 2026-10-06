# Browser mode (real browser instead of jsdom)

By default `ng test` runs in **jsdom** (a simulated DOM in Node — fast). **Browser mode** runs
the same specs in a **real browser engine** (Chromium/Firefox/WebKit) via Playwright, giving
genuine `window`/`document`/layout/CDP events. Use it for real DOM interaction, layout/visual
behavior, or browser-only APIs; keep jsdom for logic and speed. Verified working on Angular
20.3 + `@angular/build:unit-test` + Vitest 3.2.7.

## On the Angular builder (THIS is the project path)
The Angular first-party builder abstracts Vitest config — **do NOT hand-write a
`vitest.config.ts`** (the Angular docs state a custom Vitest `runnerConfig` is unsupported).
Instead:

1. Install the provider (in addition to `vitest` + `jsdom`):
   ```bash
   npm i -D @vitest/browser playwright     # this repo installs with --force (peer conflict)
   npx playwright install chromium         # once, if the browser isn't cached
   ```
2. Turn it on either per-run or in `angular.json`:
   ```bash
   ng test --no-watch --browsers=chromium            # headless auto when CI=true
   ```
   ```jsonc
   // angular.json → projects.<p>.architect.test.options
   { "builder": "@angular/build:unit-test",
     "options": { "buildTarget": "<p>:build:development", "tsConfig": "tsconfig.spec.json",
                  "runner": "vitest", "browsers": ["chromium"] } }
   ```
   Omit `browsers` → jsdom. Present → real browser. `chromiumHeadless` / `CI=true` = no UI.
3. Failure screenshots are written under `dist/test-out/**/__screenshots__/`.

> ⚠ Gotcha proven here: with the browser (or any) builder, a component created with
> `createComponent()` renders an EMPTY DOM until the first change-detection tick. Call
> `fixture.detectChanges()` (and again after an event that mutates state) before asserting on
> `textContent` — `whenStable()` alone was not enough for an OnPush component in this repo.

## Raw Vitest browser config (only for standalone Vitest, NOT the Angular builder)
For reference — a non-Angular project would use:
```ts
import { defineConfig } from 'vitest/config';
export default defineConfig({
  test: {
    browser: {
      enabled: true,
      provider: 'playwright',           // or 'webdriverio'
      instances: [{ browser: 'chromium' }],
      headless: true,
    },
  },
});
```

## Caveats (from the Vitest browser guide)
- **Dialogs hang:** `alert()`/`confirm()`/`prompt()` block the thread — Vitest mocks them with
  defaults; don't rely on real dialogs.
- **Module spying is sealed (ESM):** `vi.spyOn(mod, 'fn')` on an imported namespace won't work.
  Use `vi.mock('./mod', { spy: true })` instead.
- **Slower than jsdom** — reserve browser mode for specs that truly need a real engine; run the
  bulk in jsdom.
- **Engine floor:** modern ESM + `import.meta` (Chrome ≥87, FF ≥78, Safari ≥15.4).
