---
name: angular-unit-testing
description: Write, repair, or scaffold Angular 22 unit tests for the first-party Vitest builder (@angular/build:unit-test). Use when adding/fixing specs, raising coverage, or migrating Jasmine idioms to Vitest. Scaffolds correct TestBed/DI/harness boilerplate per file kind (component/service/pipe/directive). Invoke explicitly as /angular-unit-testing; do not auto-invoke.
disable-model-invocation: true
argument-hint: "[path/to/file.ts | \"topic\"]  (scaffold a spec for a file, or ask for a pattern)"
---

# /angular-unit-testing — Angular 22 unit tests on the Vitest builder

Portable, repo-agnostic skill: it discovers the Angular workspace at runtime (nearest
`angular.json`) and hardcodes nothing. Two jobs: **scaffold** correct spec files and be the
**reference** the writer/reviewer read before touching tests.

## Philosophy — READ FIRST ([philosophy](references/philosophy.md))
A spec **certifies a business requirement**, it doesn't restate code. Non-negotiables:
- **BDD → TDD → Code**: `Given/When/Then` → failing Vitest spec against public entry points → minimum code.
- **Black-box**: never touch `private`/`protected`; verify via public inputs, output emissions, and the DOM. Don't call `component.someMethod()` — trigger it through a user action and read the result.
- **Regression contract**: a valuable spec fails when the behavior is deleted and survives unrelated refactors. If it stays green after you gut the feature, it certifies nothing (that's why the RED must red for the *right* reason).
- **Faking discipline**: a fake is a **typed subset** of the real dep (`Mocked<T>`/`Pick`) — fake only what's used, provide via DI (never monkey-patch), and assert **both** the result and the call (`toHaveBeenCalledWith`); an untyped `as any` fake rots into a false green. Assert stream/callback results *outside* the callback so a non-emit fails.
- **Unit of work = method / function / class contract**: for a component that's inputs → outputs → delegated calls; the DOM *observes* the contract, it doesn't replace it. Refuse setter↔getter mirrors and side-effect-only service asserts ([test-design](references/test-design.md)).
- **Assert the payload, not just the call**: pin the **shape** of every outbound request the unit composes — a success-returning mock greens a swapped arg or a mis-cased BE remap (`client_secret` → `clientSecret`). Money/identity/auth → assert the shape.
- **Third parties mocked, never driven**: and a service's direct `import * as sdk from 'pkg'` is **unfakeable under this builder** (`vi.mock` misses; `vi.spyOn` throws on the frozen ESM namespace — jsdom *and* browser). Add a DI seam, or declare the vendor out of unit scope — **executed ≠ asserted** ([services](references/services.md#third-party-sdk)).
- **Never greenwash a known bug**: spec the *desired* contract and leave it red (`it.fails` + defect id), or label it `describe('Characterization — known bug: …')`. A spec that must use the wrong type to compile is a **source** bug signal.
- **Coverage is a guide, not a goal**: never chase a number with filler tests or `/* v8 ignore */` comments to game the denominator — honest 99% beats ignore-padded 100% ([coverage](references/coverage.md)).
- **Component-as-a-bridge**: compile the template and assert model→DOM / DOM→model bindings, not the class in isolation.
- **No logic in templates**: derivations live in `computed()`/selectors, not HTML — that's what stays unit-testable.
- **Query like a user**: ARIA role + accessible name, then `data-testid` — **never** a CSS-class selector.
- **Semantic names**: ban "should work"; nest `describe('When <condition>')` › `it('should <requirement>')`.
- If a test is painful, the **code** is wrong — refactor it (DfT matrix in [philosophy](references/philosophy.md)).

## ⚠ Runner context — READ FIRST (this is why old examples break)
Angular 22's `ng test` runs **Vitest + jsdom** via `@angular/build:unit-test`. `TestBed`,
`ComponentFixture`, `HttpTestingController`, `RouterTestingHarness` are **runner-agnostic and
unchanged**. Only the assertion + spy/mock layer changed:

| Jasmine (old)                         | Vitest (now)                                  |
|---------------------------------------|-----------------------------------------------|
| `spyOn(obj, 'm')`                     | `vi.spyOn(obj, 'm')`                          |
| `jasmine.createSpy()`                 | `vi.fn()`                                     |
| `jasmine.createSpyObj('S', ['a'])`    | `{ a: vi.fn() }` typed `Mocked<S>`            |
| `spy.and.returnValue(x)`              | `spy.mockReturnValue(x)`                      |
| `spy.and.callFake(fn)`                | `spy.mockImplementation(fn)`                  |
| `spy.calls.reset()`                   | `spy.mockClear()`                             |
| `fdescribe` / `fit` / `xit`           | `describe.only` / `it.only` / `it.skip`       |
| `fakeAsync(() => { …; tick(); })`     | `async () => { …; await vi.runAllTimersAsync() }` |

- **`fakeAsync` / `tick` / `flush` / `flushMicrotasks` / `waitForAsync` are DEPRECATED and do
  NOT work under Vitest.** Use `async` + `await fixture.whenStable()` and, for timers,
  `vi.useFakeTimers()` + `await vi.runAllTimersAsync()` + `vi.useRealTimers()`.
- Globals (`describe`/`it`/`expect`/`vi`) come from `vitest/globals` — needs
  `"types": ["vitest/globals"]` in `tsconfig.spec.json`.
- Default DOM is **jsdom** (fast, simulated). For a real browser engine use **browser mode**
  (`ng test --browsers=chromium` via Playwright) — see [browser-mode](references/browser-mode.md).
- `createComponent()` does **NOT** auto-run change detection → `await fixture.whenStable()`
  after creation and after any state change before asserting. TestBed is **frozen** after
  `createComponent()`.

## Decision tree — what am I testing?
| Kind        | Approach                                                                 | Reference |
|-------------|--------------------------------------------------------------------------|-----------|
| **Service** | `TestBed.inject(S)`; stub deps with `Mocked<T>` from `vi.fn()`.          | [services](references/services.md) |
| **Component** | **`render()` + `screen` + `userEvent`** (testing-library); query by role/`data-testid`; inputs via `inputs:`, outputs via `on:`. `TestBed.createComponent` is the escape hatch. | [components](references/components.md) |
| **SignalStore** | `TestBed.inject(Store)` — **never `new`**; assert exposed signals/methods only. | [services](references/services.md#signalstore) |
| **HTTP / Router** | `provideHttpClientTesting()` + `HttpTestingController`; `provideRouter` + `RouterTestingHarness`. | [http-router](references/http-router.md) |
| **Directive** | Test through a **host component**; query `By.directive(D)`.            | [directives](references/directives.md) |
| **Pipe (pure)** | `new Pipe()` directly — no TestBed.                                  | [pipes](references/pipes.md) |
| **Which cases?** | EP + BVA for partitions/boundaries; `it.each` for decision tables; shared builders in `<feature>/testing/`; one logical goal per test. | [test-design](references/test-design.md) |
| **Coverage** | Density by risk: **100% branch** on logic/services, **template-path** on UI — not a flat line %. | [coverage](references/coverage.md) |
| **Debugging** | `ng test --debug`; isolate with `it.only`.                            | [debugging](references/debugging.md) |
| **Real browser** | `ng test --browsers=chromium` (Playwright) instead of jsdom, for genuine DOM/layout/browser APIs. | [browser-mode](references/browser-mode.md) |
| **Interactive UI** | `bash scripts/test-ui.sh` — headed watch run + the Vitest Browser UI (test tree, filters, run buttons, live render) auto-opened in your browser. (Coverage in the UI is empty — use `coverage-gate.sh`.) | [ui](references/ui.md) |
| **Responsive** | `page.viewport(w,h)` per breakpoint (mobile/tablet/desktop/4k) — assert `@media` layout in a real browser (jsdom can't). Retina/dpr + theme = launch-level caveats. | [responsive](references/responsive.md) |
| **API lookup** | TestBed / ComponentFixture / DebugElement / By quick ref + cheat sheet. | [utility-apis](references/utility-apis.md) |

## Scaffolding (scripts/)
- **Scaffold one spec:** `bash scripts/scaffold-spec.sh <src.ts> [--force]` — detects kind by
  decorator, emits a Vitest-native sibling `*.spec.ts`. Refuses to clobber unless `--force`.
- **List untested source:** `bash scripts/find-untested.sh [dir]`.
- **Run only affected specs:** `bash scripts/run-affected-specs.sh [base-ref]` (git diff → sibling specs).
- **Coverage gate:** `bash scripts/coverage-gate.sh [min] [--metric lines|branches|…]`.

After scaffolding, **replace the placeholder `toBeTruthy()` with real assertions** — a
boilerplate-only spec has negative value.

## Two setups — pick by how the IDE should run tests
`ng test` reads the target's `browsers`: **absent → jsdom**, **present → real browser**. The IDE
"run test" gutter runs the DEFAULT target, so the default decides what a gutter-click does. You
cannot un-set `browsers` per-command (`--browsers=` fails schema), so the default is a real fork.

**A — Browser-first (IDE gutter runs a real browser).** `angular.json` test options set
`"browsers": ["chromium"]`.
```jsonc
"test":          "ng test",                                                   // headed browser + watch (gutter uses this)
"test:headless": "ng test --browsers=chromiumHeadless",                       // headless watch (no window)
"test:ci":       "ng test --no-watch --browsers=chromiumHeadless",            // CI: headless, single run
"test:coverage": "ng run <project>:test-cov --no-watch"                       // jsdom target — browser-mode coverage is EMPTY (0/0)
```
⚠ **Coverage must run on a jsdom target, not the browser default** — v8 instruments the Node/jsdom
context, so `ng test --browsers=… --code-coverage` reports 0/0. Add a separate jsdom `test-cov`
target that **mirrors `setupFiles`** and adds `json-summary` (see [coverage](references/coverage.md)).
Trade-off: the *watch/gutter* path uses a browser (CI needs `npx playwright install chromium`);
higher fidelity, slower. Best when you want the IDE gutter and `npm test` to open a real browser.

**B — jsdom-first (fast; browser is opt-in).** Target has **no** `browsers`.
```jsonc
"test":          "ng test --browsers=chromium",   "test:watch": "ng test",
"test:ci":       "ng test --no-watch",             "test:coverage": "ng test --no-watch --code-coverage",
"test:browser":  "ng test --browsers=chromiumHeadless --no-watch"
```
Fast jsdom for CI/TDD; the IDE gutter runs jsdom (to make it browser, add `--browsers=chromium` to
WebStorm's run-config template). `CI=true` also forces headless.

Common to both: coverage flag is **`--code-coverage`** (NOT `--coverage`). Keep specs on the default
`**/*.spec.ts`; a spec importing `@vitest/browser/context` (`page.viewport`) is **browser-only**
(throws in jsdom) — name those `*.browser.spec.ts` and exclude them from any jsdom command.

## Prerequisites (one-time, per repo)
The Vitest builder must be wired in `angular.json` — see [components](references/components.md#builder-setup)
for the `test` target + `tsconfig.spec.json` + devDeps. Two dep groups:
- **Runner**: `vitest`, `jsdom`, `@vitest/coverage-v8` (+ `@vitest/browser` for browser mode).
- **testing-library** (primary component layer): `@testing-library/angular` (**v19.x on Angular 22** — the
  repo pins `^19.5.0`), `@testing-library/user-event`, `@testing-library/jest-dom`. Wire
  `src/test-setup.ts` (`import '@testing-library/jest-dom/vitest'`) via the target's `setupFiles`,
  and add it to `tsconfig.spec.json` `include`. **Don't** put `@testing-library/jest-dom` in
  `types` (pulls a `jest` type ref → `TS2688`).

The `run-affected-specs`/`coverage-gate` scripts require the builder wired.

## Rules (enforce when writing/reviewing)
See the DO/DON'T list at the bottom of [utility-apis](references/utility-apis.md#dodont). Highlights:
DO query by role/`data-testid`, drive with `await userEvent.*`, type mocks as `Mocked<T>`,
`verify()` the `HttpTestingController`, reset mocks in `afterEach`, test through the DOM, name specs
semantically. DON'T touch `private`/`protected` or call `component.method()` directly, select by CSS
class, use `fireEvent`/`element.click()` over `userEvent`, use any Jasmine idiom or `fakeAsync`,
reconfigure TestBed after `createComponent()`, or ship a bare `toBeTruthy()` spec.

**Review checklist** (senior-AQA derived, paste it into a review):
[test-design](references/test-design.md#checklist-paste-into-a-review) — unit chosen, outbound payloads
asserted, EP/BVA cases, `it.each` for tables, fixtures extracted at the third copy, one goal per test
(+ mid-flight state), no greenwashed bug, no live SDK, suite kind labelled.
