# Testing Angular (molily) — unit-testing philosophy, distilled for Vitest

Distilled from **"Testing Angular – A Guide to Robust Angular Applications"** by Mathias Schäfer
(testing-angular.com). The book targets **Jasmine + Karma + Istanbul**; this repo runs **Vitest**
(via the `@angular/build:unit-test` builder) with **typed reactive forms** and **standalone /
Angular 22**. Scope here is **UNIT tests only** — e2e, Cypress/Playwright, Spectator, and the Karma
runner are dropped. Every tool-specific instruction has a Vitest / Angular-20 mapping.

This is a reference for the philosophy, naming, and antipatterns — it does **not** replace this
repo's authoritative `rules/flow-tdd-bdd.md`; it *underpins* it. The book's "black box, semantic,
risk-weighted" stance is exactly what that rule already encodes.

---

## 1. Philosophy — the load-bearing ideas

**Black box over white box (the central rule).** *"Write black box tests whenever possible."* Feed
inputs through the public API / DOM, assert on outputs and rendered state. Never assert on internal
state or call private (or template-only-`public`) members. White-box tests are brittle (*"likely to
break when the implementation slightly changes"*) **and** worse — they *"run the risk of forgetting
to check the real output… they just assume the output without actually checking it."*

The canonical contrast (component increment):
```ts
// ✅ black box — imitates real usage
click(fixture, 'increment-button'); fixture.detectChanges(); expectText(fixture, 'count', '1');
// ❌ white box — passes even if the button is DELETED from the template
component.increment(); fixture.detectChanges(); expectText(fixture, 'count', '1');
```

**A valuable test has four qualities:** cost-effective (cheaper than the bug it prevents),
descriptive (reads as a requirements statement), covers important scenarios (correct **and**
incorrect input), and *"fails when essential code is changed or deleted"* while *"still passing if
unrelated code is changed."* That last line is the regression contract — design each test to fail on
changes to *dependent* behavior and survive changes to *unrelated* code.

**What testing can and can't do.** The purpose of a test is to **find bugs**. A failing test proves a
bug exists; a passing test only proves *that setup* didn't trigger one — never that code is bug-free.
Exhaustive testing is impossible → **risk-weight**: high-risk, business-critical, user-facing
behavior first.

**Testability is architecture.** *"Dependency injection turns tight coupling into loose coupling."*
DI is the seam you fake at. A service that's hard to fake is a design smell — *"the practice teaches
you to write simple Services that are easy to fake: Services with a clear API and an obvious
purpose."*

**Unit vs integration in Angular is subtle.** Unit = one Component/Service/Pipe/Directive with
dependencies faked. Integration = a component *with* its real children/services. Most `TestBed`
component tests are technically integration tests, and the book considers that *"a better trade-off"*
(more confidence, less refactor-fragility) — don't fake reflexively.

---

## 2. Naming & structure — the core conventions

**File:** `.spec.ts` colocated with the implementation (`counter.component.ts` ↔
`counter.component.spec.ts`).

**`describe` = the unit under test** — the class/function name: `describe('CounterComponent', …)`.
Nest inner `describe`s only to group aspects or conditions ("when the plan is business").

**`it` = a behavior sentence whose subject is the pronoun `it`.** *"The pronoun `it` refers to the
code under test."* State what the code **does**, present tense, **no "should"**:
```ts
it('increments the count', …)
it('does not reset if the value is not a number', …)
it('emits countChange events on increment', …)
it('fails if the username is taken', …)
```
Read aloud: *"CounterComponent — it increments the count."* Vague names (`it('works')`,
`it('test 1')`) are banned — the name is the documentation that survives when the spec fails.

**Arrange → Act → Assert** (the book maps this directly to BDD **Given / When / Then**):
1. **Arrange** — instantiate / render, configure fakes. *"Most tests will have a `beforeEach` block
   to host the Arrange code."* Shared setup → `beforeEach`; keep Act + Assert in the `it`.
2. **Act** — one interaction: a method call or a DOM click/type.
3. **Assert** — compare actual to expected output.

Before writing a spec, answer three questions: *what's the setup? what triggers the behavior? what's
the expected result?* If you can't phrase the `it` sentence, you don't yet know the behavior you're
certifying.

**Matchers:** `toBe` = strict `===` (primitives + object identity); `toEqual` = deep structural
equality (objects/arrays). `expect({a:1}).toBe({a:1})` FAILS (different refs); use `toEqual`.

---

## 3. Test doubles / faking — the rules

The book deliberately **collapses the dummy/stub/spy/mock taxonomy** into one word: *"this guide
uses the term 'fake' and 'faking' for any dependency substitution"* (the terms are *"used
inconsistently and their difference is subtle"*).

**Why fake at all:** in a *unit* test you fake to **isolate** the code under test and suppress side
effects — not for convenience. In an integration test you keep the real dependency.

**The rules for a good fake:**
1. **Same shape** — *"A fake implementation must have the same shape as the original"* (same
   signature / same public methods & properties).
2. **Equivalent, not equal** — *"sufficient enough to act as a replacement… equivalent to the
   original as far as the code under test is concerned."* Fake **only** the surface the unit touches.
3. **Effective faking** — the original must be fully shielded; *"strange errors may happen if a mix
   of fake and original code is executed."*
4. **Type-enforced** — *"the fake needs to be strictly typed. The fake's type needs to be a subset of
   the original's type."* The compiler, not discipline, keeps the fake in sync.

**The drift danger (the biggest one):** *"When the fake is outdated, the unit test becomes a fantasy
world where everything magically works. The test passes but in fact the code under test is broken."*
→ subset typing (`Pick<Service, 'method'>` / `satisfies Partial<Service>`) makes API drift a compile
error.

**Spy** = the one named primitive: *"a function that records its calls"* — simultaneously a stub
(canned return) and a call recorder. Assert **both** directions: the return value the unit produced
**and** that the dependency was called correctly (`toHaveBeenCalledWith`).

**Fake at the DI seam:** `providers: [{ provide: Service, useValue: fakeService }]` — *"the crucial
moment where we tell Angular: for this dependency, use the fake instead."* Never monkey-patch the
real service.

---

## 4. Per-artifact recipes (unit)

### Components
- **Contract = Inputs in, Outputs out, DOM in between.** Assert on rendered text/state and emitted
  `@Output` values; act by setting `@Input`s and clicking/typing on the DOM.
- Members `public` only so the template can reach them are **internal** — visibility ≠ contract.
- **Change detection is manual** in tests: `fixture.detectChanges()` after every mutation. This is
  deliberate — it lets you test async behavior synchronously.
- **`@Output` assertions live OUTSIDE the `subscribe` callback** — *"if the Output does not emit,
  `expect` is never called"* if the assertion is inside it (silent pass).
- **`data-testid` convention** — *"an identifier given to an element just for the purpose of finding
  it in a test."* Never select by tag/CSS class (couples the test to markup/styling). Wrap lookups
  in helpers that **throw when not found** (`findEl`, `click`, `expectText`, `setFieldValue`).
- Forms/inputs: setting `.value` isn't enough — Angular listens for the `input` event; you must
  `dispatchEvent(new Event('input', {bubbles:true}))` (checkboxes/selects → `change`).

### Components with children — shallow vs deep
- **Shallow (unit):** render only the parent; assert the child element is present, Inputs are bound,
  Outputs are handled — never the child's internals (they have their own specs).
- **Deep (integration):** render real children; don't re-test child behavior.
- Three shallow techniques, book's ranking **best → worst**:
  1. **ng-mocks `MockComponent(Real)`** (recommended) — stub generated from the real class, can't drift.
  2. **Manual stub component** — same selector/Inputs/Outputs, `implements Partial<Real>`; query with
     `By.directive(FakeChild)` + `.componentInstance` (more robust than DebugElement `.properties`).
     Risk: hand-duplicated selector strings drift silently.
  3. **`NO_ERRORS_SCHEMA`** — cheapest, **dangerous**: it swallows unknown elements *and* misspelled
     property bindings, so *"if HomeComponent uses a wrong element name, the test copies that error
     and passes incorrectly."* Use only paired with real stubs.

### Components depending on Services
- Type the fake to the public surface: `Pick<CounterService, keyof CounterService>` (or just the
  methods the component calls). Provide via `{ provide, useValue }`. Spy the methods and assert both
  the DOM reaction and the service call/args.
- **Observable-returning services:** static → `getX: () => of(value)`; dynamic → a
  `BehaviorSubject`-backed fake the test drives with `.next(...)` then `detectChanges()`; errors →
  `throwError(() => new Error(...))` / `subject.error(...)` and assert the error UI. Rebuild the
  subject fresh in `beforeEach` so no state leaks.

### Complex forms (reactive)
- **Drive through the DOM, never the FormGroup.** Set field value + dispatch `input`; `blur` to mark
  touched; submit via `findEl(fixture,'form').triggerEventHandler('submit', {})`.
- Assert **user-visible** validity: submit button `disabled`, rendered error text, ARIA
  (`aria-required`, `aria-errormessage`) — not `component.form.valid`.
- **Cover every validator's red branch** + the happy path; the invalid-form test asserts the negative
  side effect: `expect(service.signup).not.toHaveBeenCalled()`.
- Debounced async validators → `fakeAsync` + `tick(1000)` (or `vi.useFakeTimers()` +
  `advanceTimersByTime` + `whenStable()` under zoneless), never real waiting.
- Error visibility rule to keep honest: **invalid && (touched || dirty)** — create those states with
  real `blur`/`input` events, don't force-render errors via internals.

### Services · Pipes · Directives
- **Plain service (no deps):** skip TestBed — `new CounterService()` in `beforeEach`. Read state back
  through public getters. Assert Observable results **outside** `subscribe` (pipe `first()` to
  complete the subscription).
- **HTTP service:** `provideHttpClient()` + `provideHttpClientTesting()` (book's
  `HttpClientTestingModule` is deprecated). Five-step pattern: act+subscribe → `controller.expectOne`
  → `req.flush(body)` → assert → `controller.verify()` (in `afterEach`). **Error path is mandatory:**
  `req.error(...)` + a three-handler subscribe proving only the error branch ran.
- **Pipe** = the simplest unit: `new GreetPipe(); expect(pipe.transform('Julie')).toBe('Hello,
  Julie!')` — no TestBed, no DOM. Impure/async pipes → host component + `detectChanges()`.
- **Directive** = always tested through a **host component** + the DOM: apply the directive in a host
  template with a `data-testid`, drive it, assert observable DOM effects (class added, items
  paginated). *"The Component serves as a host for the Directive."*

---

## 5. Coverage & debugging stance (relevant to the 100%-coverage tension)

**Coverage is a guide, not a goal — and it is trivially gameable.** The book's sharpest line:
> *"Test coverage should not be a pointless competition that puts developers under pressure and
> shames those that do not meet an arbitrary mark."*

- 100% is **explicitly not the target**: *"Software testing is not a competition."* Coverage shows
  what **executed**, not what was **verified** — *"it cannot assess the quality of your tests,"* and
  *"writing meaningful, spot-on tests does not necessarily increase the coverage score."*
- Real value = a **discovery tool while writing tests** ("reveals code behavior that is not yet
  tested") and a **declining-score alarm**. Healthy trajectory: a slowly rising floor, ratcheted in
  tiny increments — never a mandated sprint to a round number.
- **Branch coverage is the sharpest signal on logic** (a missed `else` = a missed behavior);
  weight it highest on logic-heavy code, use per-glob thresholds for it.
- Antipattern this directly indicts: **`/* v8 ignore */` / `/* istanbul ignore */` comments to hit a
  mandated number** — gaming the denominator instead of testing or deleting the code. (Directly
  relevant to ISTL-7157's history: honest numbers > ignore-padded 100%.)

**Debugging:** focus one spec (`describe.only`/`it.only`, ex-`fdescribe`/`fit`) — but **strip focus
before committing** (a focused suite skips everything else while reporting green; enforce with the
`vitest/no-focused-tests` lint rule). `console.log` async pitfall: log a snapshot
(`JSON.stringify(obj)`), not the live reference. Avoid `debugger` in `fakeAsync`/timing-sensitive
specs — it can reorder async execution and mask the bug.

---

## 6. Antipattern catalog (the "don'ts")

- **White-box assertions** — reading internal state, calling private / template-only-`public`
  members; brittle and skips verifying real output.
- **Implementation-mirroring specs** that fail as false alarms on refactor: *"you have to fix this
  failing test for technical reasons, not because something broke."*
- **`expect` inside a `subscribe` / async callback** with no guard → silent vacuous pass when nothing
  emits. Capture into a variable, assert outside.
- **Setting `input.value` without dispatching `input`** → Angular never sees it; form stays pristine.
- **Poking the `FormGroup` directly** (`setValue`/`patchValue`, reading `form.valid`) instead of the
  DOM → a broken `formControlName` or detached error component still passes.
- **`NO_ERRORS_SCHEMA` alone** → hides unknown elements & misspelled bindings; broken template ships
  green.
- **Untyped / over-broad fakes** (`as any`, subclassing the real service and overriding a few
  methods) → drift undetected; real calls can leak through. Fake the minimum, type it as a subset.
- **Testing child internals from the parent** / interaction assertions in an integration test.
- **Coverage worship** — filler `toBeTruthy()`-shell tests, ignore-comments, chasing 100%.
- **Focused tests left in** (`fdescribe`/`fit`/`.only`) → CI green while running a fraction.
- **`toBe` on structurally-equal objects** (identity vs equality confusion).
- **`it('should …')`** — filler; the subject is already `it`.

---

## 7. Jasmine/Karma → Vitest cheat-sheet

Structure & assertions carry over unchanged: `describe` / `it` / `expect` /
`beforeEach`/`afterEach`/`beforeAll`/`afterAll`, and matchers `toBe` / `toEqual` / `toContain` /
`toMatch` / `toThrow` / `toHaveBeenCalled(With|Times)`.

| Jasmine / Karma | Vitest |
|---|---|
| `spyOn(obj, 'm')` | `vi.spyOn(obj, 'm')` — **does NOT auto-restore per spec**; set `restoreMocks: true` (or `vi.restoreAllMocks()` in `afterEach`) to match Jasmine |
| `jasmine.createSpy('name')` | `vi.fn()` (opt. `vi.fn().mockName('name')` for failure output) |
| `jasmine.createSpyObj('Svc', ['a','b'])` | `{ a: vi.fn(), b: vi.fn() } satisfies Pick<Svc,'a'\|'b'>` (typed — preserves the subset-fake rule) |
| `.and.returnValue(v)` | `.mockReturnValue(v)` |
| `.and.resolveTo(v)` | `.mockResolvedValue(v)` |
| `.and.callFake(fn)` | `.mockImplementation(fn)` |
| `.and.callThrough()` | default for `vi.spyOn` (calls through until you stub) |
| `spy.calls.reset()` | `spy.mockClear()` / `vi.clearAllMocks()` |
| `jasmine.clock().install()/tick()` | `vi.useFakeTimers()` / `vi.advanceTimersByTime()` / `vi.useRealTimers()` |
| `jasmine.any(T)` / `jasmine.objectContaining` | `expect.any(T)` / `expect.objectContaining` |
| `fdescribe` / `fit` | `describe.only` / `it.only` |
| `xdescribe` / `xit` | `describe.skip` / `it.skip` (also `it.todo`) |
| global `fail('msg')` | `expect.unreachable('msg')` or `throw new Error('msg')` |
| `subscribe(next, err, complete)` | `subscribe({ next, error, complete })` (positional form deprecated) |
| `--code-coverage` (Istanbul) | `ng test --coverage` / `vitest run --coverage`; provider `v8` (fast) or `istanbul` |
| `karma.conf.js` `coverageReporter.check` | `vitest.config` `test.coverage.thresholds` (+ `autoUpdate:true` = the ratchet; per-glob thresholds for logic code) |
| Karma browser page / iframe / DEBUG button | jsdom + `screen.debug()` / `fixture.nativeElement.innerHTML`; `vitest --ui` or browser mode for a live DOM; `--inspect-brk` + `chrome://inspect` to step |

**Framework-level, carries over UNCHANGED (test-runner-agnostic):** `TestBed`, `ComponentFixture`,
`fixture.detectChanges()`, `DebugElement`, `By.css` / `By.directive`, `triggerEventHandler`,
`dispatchEvent`, `fakeAsync`/`tick`/`waitForAsync` (from `@angular/core/testing`),
`HttpTestingController` (`expectOne`/`match`/`flush`/`error`/`verify`), DI `{ provide, useValue |
useClass }`, and all RxJS (`of`/`Subject`/`throwError`).

---

## 8. Angular 22 modernizations of the book's (~v12, pre-standalone) code

- `declarations: [Cmp]` → `imports: [Cmp]` (standalone). Inline-template components need no
  `compileComponents()` under the Vitest builder.
- **Signal inputs**: set via `fixture.componentRef.setInput('startCount', 10)` — this drives
  input-change effects, replacing the book's manual `component.ngOnChanges()` dance.
- `output()` emitters still `.subscribe()` the same way.
- Shallow-render a standalone parent by swapping the child in `imports`:
  `TestBed.overrideComponent(Parent, { remove: { imports: [Child] }, add: { imports: [FakeChild] } })`
  — or ng-mocks (supports standalone).
- HTTP: `provideHttpClient()` + `provideHttpClientTesting()` instead of the deprecated
  `HttpClientTestingModule`.
- **Testing Library (this repo's primary):** `@testing-library/angular` `render()` +
  `screen.getByTestId`/`getByRole` + `fireEvent`/`userEvent` implements the exact same black-box
  philosophy and replaces the book's hand-rolled `findEl`/`click`/`setFieldValue` helpers wholesale
  (with auto change-detection). The book's principles map 1:1; only the helper layer differs — which
  is *why* the book's DOM-event approach ports cleanly.
- jsdom (Vitest default) does **not** evaluate CSS → visual/layout fidelity cannot be unit-tested;
  route those scenarios to runtime **verify** (matches this repo's `rules/flow-tdd-bdd.md` `unit` vs
  `verify` split).

---

## 9. Five sentences worth memorizing

1. *"Write black box tests whenever possible."*
2. *"A valuable test fails when essential code is changed or deleted… still passes if unrelated code
   is changed."*
3. *"A fake implementation must have the same shape as the original"* — and *"the fake's type needs to
   be a subset of the original's type."*
4. *"When the fake is outdated, the unit test becomes a fantasy world where everything magically
   works."*
5. *"Test coverage should not be a pointless competition that… shames those that do not meet an
   arbitrary mark."*
