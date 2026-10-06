# Testing philosophy — specs as executable certifications

A spec is an **executable certification of a business requirement**, not a mechanical
restatement of the code. Design for Testability (DfT) beats convenient shortcuts. If a test is
painful to write, the *code* is wrong — refactor the code, don't contort the test.

## What makes a spec valuable (molily, *Testing Angular*)
Four properties — a spec that misses any of them is cost, not safety:
- **Cost-effective** — cheaper to write than the bug it prevents is to ship. A test's job is to
  *find bugs*, so risk-weight: spend effort where breakage hurts (business-critical, user-facing).
- **Descriptive** — reads as a requirements statement (grammar below); the name is the
  documentation that survives when the spec fails.
- **Covers the real scenarios** — correct **and** incorrect input, happy **and** unhappy path — not
  just the golden case.
- **Regression contract (the load-bearing one)** — a valuable spec *fails when essential code is
  changed or deleted, and still passes when unrelated code changes.* A spec that stays green after
  you delete the behavior it "tests" certifies nothing; a spec that reddens on every unrelated
  refactor is a false alarm you'll train yourself to ignore. Both are bugs **in the test**. This is
  why the `Specs` step must red **for the right reason** (assertion/missing-impl, never a setup error).
- **Honest about known bugs** — a green spec that asserts today's broken behavior converts a defect
  into the acceptance bar. Found-not-fixed goes one of two ways: spec the **desired** contract and
  leave it failing (`it.fails` + the defect id), or an explicitly labelled
  `describe('Characterization — known bug: …')`. Never a silent green. Same for types: if the spec must
  use the *wrong* type to compile, that's a **source** bug signal, not a test problem.

## BDD → TDD → Code pipeline
Drive work top-down through three layers:

1. **Business blueprint (BDD)** — plain English `Given / When / Then`.
   `Given a premium user with a cart · When the total exceeds $1000 · Then apply a 15% bulk discount.`
2. **Technical certification (TDD)** — write the failing Vitest spec first, against the *public*
   entry points (rendered DOM, inputs, outputs), before any implementation.
3. **Implementation** — the minimum Angular code that makes the certification pass.

The `describe`/`it` structure mirrors the blueprint (see "Semantic spec grammar" below).

## Black-box execution
- **Never** touch `private`/`protected` members, and don't reach for a method just to call it.
- Verify internal state only through **public inputs, output emissions, and the DOM**.
- Don't invoke component methods directly (`component.calculateTax()`). Trigger behavior via a
  simulated user action and read the result from the template. The one exception is a **pure
  pipe/util** whose public surface *is* the function — call it directly (see [pipes](pipes.md)).

## Faking discipline
A test double — stub, spy, or mock — is one thing: a **fake** that replaces a dependency to
**isolate** the unit. Fake in a *unit* test; keep the real thing in an integration test. Five rules:
- **Same shape** — the fake has the original's signature / public surface. Provide it via DI
  (`{ provide: Dep, useValue: fake }`) — **never** monkey-patch, and never subclass-and-override
  (un-overridden methods leak through to the real code).
- **Typed subset** — type the fake against the real thing (`Mocked<T>`, `Pick<Svc, 'method'>`,
  `satisfies Partial<Svc>`) so the compiler breaks the test the moment the real API drifts. An
  untyped `as any` fake silently rots into *"a fantasy world where everything magically works — the
  test passes but the code is broken."*
- **Minimum surface** — fake only the members the unit actually calls. A fake that re-implements the
  dependency's logic tests the fake, not the unit.
- **Assert both directions** — the value the unit produced **and** that the collaborator was called
  correctly (`toHaveBeenCalledWith`). Command out, result in.
- **Assert the payload, not just the call** — `toHaveBeenCalled()` is not a contract. For every mocked
  collaborator the unit builds a request for, pin the **shape** (`toHaveBeenCalledWith` /
  `expect.objectContaining`). A mock that returns success greens a spec with an argument swapped, a
  field dropped, or a key mis-cased — and BE-boundary **snake→camel remaps** (`client_secret` →
  `clientSecret`) are exactly where that ships broken. Money, identity, auth → assert the shape.
- **Third parties are mocked, never driven** — but under `@angular/build:unit-test` a direct
  `import * as sdk from 'pkg'` **cannot be faked from the spec at all** (verified: `vi.mock` doesn't
  intercept, `vi.spyOn` throws `Cannot redefine property` on the frozen ESM namespace, in jsdom *and*
  browser mode). Add a DI seam in production code, or declare the vendor out of unit scope and say so
  — never drive the live SDK "for coverage". **Executed ≠ asserted.** Detail in
  [test-design](test-design.md#8-isolate-third-parties--and-know-when-you-cant).
- **Assert outside the callback** — when a result arrives via a `subscribe`/callback, capture it into
  a variable and assert *after*, never inside the callback: if the code is broken and never emits,
  an assertion inside the callback simply never runs and the spec passes green. (`findBy*` / `on:`
  spy patterns from testing-library avoid this trap; the rule bites in the TestBed escape hatch and
  in service specs.)

## Unit of work — classes, functions, methods first
The unit is a **public method, a pure function, or a component's class contract** (inputs → outputs →
delegated collaborator calls). The DOM is how you *observe* that contract, never a substitute for it:
a spec file that is mostly "tag exists / CSS class present" never chose a unit. Two specific drifts to
refuse — **setter↔getter mirrors** on a store (they test Angular signals, not your domain) and
**side-effect-only service asserts** (the method exists to compose an outbound call; assert that call).
Case selection, parameterization, shared fixtures, and the anti-greenwashing rule live in
[test-design](test-design.md).

## Component-as-a-bridge
A component is not a TS class you unit-test in isolation — it's the bridge between the data model
and the rendered UI. Always compile the template (`render()` / `createComponent()`) and assert the
**model→DOM** and **DOM→model** bindings, not the class in a vacuum.

## No logic in templates
Templates stay strictly declarative. No ternary chains, array transforms, or inline math in HTML.
Push every derivation into a **`computed()` signal** (or a store selector) so it's independently
unit-testable. Template logic beyond `@if`/`@for`/`@switch` is a refactor target.

## Design-for-Testability refactoring matrix
Sanitize the *code* before finalizing the test:

| Smell | Violates | Refactor to |
|---|---|---|
| Method with side effects (writes globals, reads `localStorage` directly) | predictability / isolation | a **pure function** (inputs → output) in a util/service |
| Monolithic component (fetch + filter + sort in one file) | Single Responsibility | demote to a **view-controller**; move logic to store selectors / a skinny service |
| Hardcoded `new Logger()` | tight coupling; can't stub | **`inject()`** an abstract provider |
| Procedural wall (one handler mutates forms + arrays + network) | unreadable | **Command-Query Separation** — atomic, named methods |

## Coverage strategy — density where bugs hurt
Don't chase a flat 100% line metric. Target by risk (full detail in [coverage](coverage.md)):

- **Business logic & services** (pure functions, store reducers/selectors, calculation engines,
  HTTP payload adapters, custom RxJS operators, state-machine transitions): **100% statement +
  branch**.
- **UI components**: **100% template-path coverage** — every `@if`/`@else`/`@switch`/`@for`
  branch, structural attribute, input/output pipeline, and form-control validation-error path.

## Semantic spec grammar
Ban empty copy ("should work", "executes successfully"). Nest a context and state a requirement:

```ts
describe('PricingCard', () => {
  describe('When the base price exceeds the bulk-discount tier', () => {
    it('should render the 15% discounted cost in the status region', async () => { /* … */ });
  });
});
```

## Further reading
Full distillation of molily's *Testing Angular* (every chapter, Jasmine→Vitest mapped, unit-only):
`testing-angular-distilled.md` (next to this file).
