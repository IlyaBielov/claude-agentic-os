# Debugging specs

```bash
ng test --debug                      # waits for a debugger to attach (VS Code / Node DevTools)
ng test --debug --browsers=chromium  # browser mode → attach browser DevTools
```
Node debugging is fastest for logic/DI/async failures; browser mode is for DOM/browser-API issues.

## Isolate a spec (Vitest-native)
```ts
describe.only('just this suite', () => { /* … */ });
it.only('just this test', () => { /* … */ });
it.skip('temporarily off', () => { /* … */ });
```
Replaces Jasmine `fdescribe` / `fit` / `xit`.

## Common failures
- **`NullInjectorError: No provider for X`** — add the provider/stub (or `provideHttpClientTesting()`,
  `provideRouter([])`) to `configureTestingModule`.
- **DOM is empty / stale** — you forgot `await fixture.whenStable()` after creation or a change.
- **Timer/async never resolves** — you used `fakeAsync`/`tick` (unsupported); switch to
  `vi.useFakeTimers()` + `await vi.runAllTimersAsync()`.
- **Mock leaks across tests** — reset in `afterEach` (`mockClear`/`mockReset`).
- **"missing from the TypeScript compilation"** — the referenced file isn't in
  `tsconfig.spec.json` `include`/`files`.
