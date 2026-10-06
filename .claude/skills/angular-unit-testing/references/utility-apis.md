# Testing utility API quick reference

## testing-library (primary for components)
`render(Cmp, { inputs, on, providers, componentImports })` → `{ fixture, rerender, detectChanges }`
(compiles template + runs CD). `screen` / bound queries: `getBy*` (throws if absent), `queryBy*`
(null if absent — assert non-existence), `findBy*` (async, retries — for async UI). Query priority:
`getByRole(role, { name })` → `getByLabelText` / `getByPlaceholderText` → `getByTestId`. Interaction:
`const user = userEvent.setup()` then `await user.click/type/keyboard/selectOptions(...)`. jest-dom
matchers: `toBeInTheDocument`, `toHaveTextContent`, `toBeDisabled`, `toHaveValue`, `toHaveAttribute`.
Set `inputs:` for signal inputs, `on:` for `output()` emitters. (Verified on `@testing-library/angular` v18.1.x.)

## TestBed
`configureTestingModule({ imports, providers, declarations? })` · `createComponent<T>()` (freezes
config, returns `ComponentFixture`) · `compileComponents()` (async templates/styles) ·
`inject(token, notFoundValue?)` · `runInInjectionContext(fn)` · `overrideComponent` /
`overrideDirective` / `overridePipe` / `overrideModule` / `overrideProvider` ·
`initTestEnvironment` / `resetTestEnvironment` (once per session — the builder does this for you).

## ComponentFixture
Props: `componentInstance`, `debugElement`, `nativeElement`, `changeDetectorRef`.
Methods: `whenStable()` (preferred — await it), `detectChanges()` (runs `ngOnInit` on first call),
`autoDetectChanges(true)`, `checkNoChanges()`, `isStable()`, `destroy()`.

## DebugElement
`nativeElement`, `query(pred)`, `queryAll(pred)`, `injector`, `componentInstance`,
`context` (e.g. `@for` `$implicit`), `children`, `parent`, `name`,
`triggerEventHandler(name, evtObj?)`, `listeners`, `providerTokens`, `references` (`#foo`).

## By
`By.all()` · `By.css(selector)` · `By.directive(DirectiveClass)`.

## Jasmine → Vitest cheat sheet
| Jasmine | Vitest |
|---|---|
| `spyOn(o,'m')` | `vi.spyOn(o,'m')` |
| `jasmine.createSpy()` | `vi.fn()` |
| `jasmine.createSpyObj('S',['a','b'])` | `{ a: vi.fn(), b: vi.fn() }` as `Mocked<S>` |
| `.and.returnValue(x)` | `.mockReturnValue(x)` |
| `.and.callFake(fn)` | `.mockImplementation(fn)` |
| `.and.throwError(e)` | `.mockImplementation(() => { throw e })` |
| `.calls.reset()` | `.mockClear()` |
| `.calls.count()` | `.mock.calls.length` |
| `fdescribe`/`fit`/`xit` | `describe.only`/`it.only`/`it.skip` |
| `fakeAsync`+`tick()` | `async`+`vi.useFakeTimers()`+`await vi.runAllTimersAsync()` |
| `jasmine.objectContaining(o)` | `expect.objectContaining(o)` |
| `jasmine.any(Type)` | `expect.any(Type)` |

## <a name="dodont"></a>DO / DON'T
**DO** — query by **ARIA role/accessible name or `data-testid`**; drive interaction with
`await userEvent.*` (setup once per test); test through the **DOM/public API** only; name specs
semantically (`describe('When …')` › `it('should …')`); `TestBed.inject` (not `new`, incl.
SignalStores); `await fixture.whenStable()` after create/changes on the TestBed escape hatch; type
mocks as `Mocked<T>` from `vi.fn()`; reset mocks in `afterEach`; test directives via a host
component; test pure pipes with `new Pipe()`; `provideHttpClientTesting()` + `verify()` for HTTP;
`provideRouter` + `RouterTestingHarness` for routing; stub heavy children; gate coverage on
**branches** (logic) / template paths (UI); keep `providersFile`/`setupFiles` in `tsconfig.spec.json`;
focus with `it.only`; debug with `ng test --debug`.

**DON'T** — touch `private`/`protected` members or call `component.someMethod()` directly (trigger via
a user action, read the DOM); select by CSS class (`.blue-btn`); use `fireEvent`/`element.click()`
where `userEvent` fits, or forget to `await` an interaction; put logic in templates instead of a
`computed()`; use `fakeAsync`/`tick`/`flush`/`flushMicrotasks`/`waitForAsync` (broken under Vitest);
use any Jasmine idiom (`spyOn`, `jasmine.*`, `.and.*`, `fdescribe`/`fit`/`xit`); `new` a SignalStore;
assume `createComponent()` runs change detection; reconfigure TestBed after `createComponent()`; leave
HTTP expectations unverified or mocks unreset; provide a component-scoped service at root and expect
an override; write "should work"; ship a bare `toBeTruthy()` spec.
