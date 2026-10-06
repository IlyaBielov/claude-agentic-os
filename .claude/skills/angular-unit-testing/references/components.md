# Testing components (basics + scenarios)

**Primary approach: `@testing-library/angular` + `@testing-library/user-event`.** Test the
component as the **bridge** between model and DOM (see [philosophy](philosophy.md)) — query the way
a user/screen-reader does (ARIA role, accessible name, `data-testid`), never by CSS class, and drive
behavior with `userEvent`, never by calling component methods. `render()` wraps `TestBed`, so it
runs unchanged under `@angular/build:unit-test` in both jsdom and real-browser mode.

## Builder setup
`angular.json` `test` target:
```jsonc
"test": {
  "builder": "@angular/build:unit-test",
  "options": {
    "buildTarget": "<project>:build:development",
    "tsConfig": "tsconfig.spec.json",
    "runner": "vitest",
    "setupFiles": ["src/test-setup.ts"],   // registers jest-dom matchers (see below)
    "browsers": ["chromium"]                // present → real browser; absent → jsdom
  }
}
```
`tsconfig.spec.json` — types `["vitest/globals"]`, and `include` must list the specs, `*.d.ts`,
`src/polyfills.ts` **and** `src/test-setup.ts`:
```jsonc
{
  "extends": "./tsconfig.json",
  "compilerOptions": { "outDir": "./out-tsc/spec", "types": ["vitest/globals"] },
  "include": ["src/**/*.spec.ts", "src/**/*.d.ts", "src/polyfills.ts", "src/test-setup.ts"]
}
```
`src/test-setup.ts`:
```ts
import '@testing-library/jest-dom/vitest';   // toBeInTheDocument, toHaveTextContent, …
```
⚠ **Do NOT add `@testing-library/jest-dom` to tsconfig `types`** — its package entry does
`/// <reference types="jest" />` and the Angular compiler then fails with `TS2688 Cannot find type
definition file for 'jest'`. The `/vitest` import from a setup file that is inside the spec TS
program provides both the runtime matchers and their type augmentation.

devDeps: `vitest`, `jsdom`, `@vitest/coverage-v8`, `@testing-library/angular` (**v19.x** on
Angular 22 — the repo pins `^19.5.0`), `@testing-library/user-event`, `@testing-library/jest-dom`.
`setupFiles` **must** be inside `tsconfig.spec.json`'s program or DI/matchers fail silently. ⚠ If the
build target references `src/polyfills.ts`, that file must be in the spec TS program or the build
errors ("File 'src/polyfills.ts' is missing from the TypeScript compilation").

## Basic component — render + query by role
```ts
import { render, screen } from '@testing-library/angular';
import { Banner } from './banner';

describe('Banner', () => {
  it('should render the banner heading', async () => {
    await render(Banner);
    expect(screen.getByRole('heading', { name: /banner works/i })).toBeInTheDocument();
  });
});
```
`render()` compiles the template and runs change detection — no manual `whenStable()`. Standalone
components are auto-imported. Query priority: **role/accessible-name → label/placeholder →
`data-testid`**; avoid `container.querySelector('.class')`.

## Signal inputs / outputs (Angular 22)
`render`'s `inputs` sets signal inputs; `on` subscribes to outputs. (Verified on
`@testing-library/angular` v18.1.x.)
```ts
const buySpy = vi.fn();
await render(PricingCard, {
  inputs: { plan: 'Enterprise', rawPrice: 1200 },
  on: { buy: buySpy },   // output() emitter
});
expect(screen.getByRole('status', { name: /final-cost/i })).toHaveTextContent('1020.00');
```
To re-render with new inputs mid-test: `const { rerender } = await render(Cmp, { inputs });` then
`await rerender({ inputs: { … } });`.

## User interaction — userEvent, always await
Prefer `userEvent` over `fireEvent`/`element.click()`: it fires the full browser event chain
(`keydown`→`keypress`→`input`→`keyup`) and flushes Angular's microtasks. Every interaction is async.
```ts
import userEvent from '@testing-library/user-event';

it('should emit the plan name when the buy control is clicked', async () => {
  const user = userEvent.setup();
  const buySpy = vi.fn();
  await render(PricingCard, { inputs: { plan: 'Pro', rawPrice: 500 }, on: { buy: buySpy } });

  await user.click(screen.getByRole('button', { name: /purchase/i }));      // or getByTestId('buy')
  await user.type(screen.getByRole('textbox', { name: /email/i }), 'a@b.co');

  expect(buySpy).toHaveBeenCalledExactlyOnceWith('Pro');
});
```

## Async / timers (replaces fakeAsync/tick)
Control debounced/delayed streams with fake timers; find async UI with `findBy*` (retries until it
appears). Never `fakeAsync`/`tick`.
```ts
it('should show the error message after the request fails', async () => {
  vi.useFakeTimers();
  await render(Twain);
  await vi.runAllTimersAsync();
  expect(await screen.findByRole('alert')).toHaveTextContent(/failure/i);
  vi.useRealTimers();
});
```

## Injecting test doubles
```ts
await render(PricingCard, {
  inputs: { plan: 'Pro', rawPrice: 500 },
  providers: [{ provide: Quotes, useValue: { get: vi.fn().mockReturnValue('hi') } as Mocked<Quotes> }],
});
```
Stub heavy child components with `componentImports` / `TestBed.overrideComponent`. Centralize
repeated queries in a small **page-object** helper.

## Child components — stub, don't blind (shallow vs deep)
A container's unit test asserts its **contract with the child** (child present, inputs bound,
outputs handled) — never the child's internals (those have their own specs). Choose per component:
- **Shallow (unit)** — swap the real child for a typed stub so the parent renders in isolation.
  Standalone: `TestBed.overrideComponent(Parent, { remove: { imports: [Child] }, add: { imports:
  [FakeChild] } })`, or `MockComponent(Child)` from **ng-mocks** (stub generated from the real class
  — same selector/inputs/outputs, so it can't drift). A hand-rolled stub must carry the child's real
  `input()`/`output()` surface and be typed against it.
- **Deep (integration)** — render the real child; then do **not** re-assert child behavior.
- ⚠ **Never reach for `NO_ERRORS_SCHEMA` to "make it compile."** It silences unknown elements **and**
  misspelled property bindings, so a broken template ships green — *"if the parent uses a wrong
  element name, the test copies that error and passes incorrectly."* Prefer real stubs (ng-mocks);
  if you must use the schema, pair it with stubs so bindings still resolve.

## @Output / EventEmitter — assert via a spy, outside the callback
With testing-library, `on: { myOutput: vi.fn() }` + `toHaveBeenCalledWith(payload)` is the safe form.
In the TestBed escape hatch, subscribe into a captured variable and assert **after** the interaction
— an `expect` inside the `subscribe` callback silently never runs if a broken output never emits
(see [philosophy](philosophy.md#faking-discipline)).

## TestBed-native escape hatch
When you need the raw fixture — component-provided DI you must read via the component injector,
`DebugElement`/`By.directive`, or `ComponentRef` internals — drop to `TestBed`:
```ts
import { ComponentFixture, TestBed } from '@angular/core/testing';
const fixture: ComponentFixture<Banner> = TestBed.createComponent(Banner);  // frozen after this
await fixture.whenStable();                                                  // NOT automatic here
const svc = fixture.debugElement.injector.get(UserAuth);                     // component injector
```
Even here, prefer asserting the DOM over `componentInstance` fields. Use signal-binding via
`createComponent(Cmp, { bindings: [inputBinding('value', () => 42), outputBinding('valueChange', v => …)] })`.

## Pitfalls
- `TestBed.createComponent()` never triggers change detection — `await whenStable()` after every
  change. (`render()` does this for you.)
- Don't reconfigure TestBed after `createComponent()` (frozen).
- Root providers can't override a component-provided service — use `overrideComponent`.
- Query by role/testid, not `.class` — CSS-class selectors are brittle and untied to behavior.
