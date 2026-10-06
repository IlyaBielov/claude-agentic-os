# Test design — what to test, how many times, and with whose data

[philosophy](philosophy.md) says a spec certifies a requirement. This file is the *design* layer:
picking the **unit**, picking the **cases**, and keeping 25 spec files from drifting into 25 dialects.
Distilled from two rounds of senior-AQA review on a real 250-case payments suite.

## 1. Unit of work — classes, functions, methods first
The unit under test is a **public method, a pure function, or a component's class contract**
(inputs → outputs → delegated collaborator calls). The DOM is how you *observe* that contract — it is
never a substitute for it. Both halves matter: black-box discipline says don't call
`component.privateThing()`; this rule says don't let "a node rendered" stand in for "the contract held".

| Layer | Shape that scores well | The drift to catch |
|---|---|---|
| **Service** | `describe` per public method; act through the service API; deps mocked | asserting only the state side effect, never the outbound call the method exists to compose |
| **Pipe / pure util** | call `transform(...)` / the function directly | — |
| **Store / state** | composite domain methods (`setCardsData`, `deleteCard`, `resetState`) | setter↔getter mirrors that only prove `setX()` → `x()` — that tests Angular signals, not your domain |
| **Component** | inputs → rendered output, user action → emitted output / service call, via typed child stubs | a matrix of "tag exists / CSS class present" with the class contract unasserted |

**Practical bar:** every public method on a service/store gets dedicated coverage; components assert
the class contract **first**, then keep DOM cases sparse and explicitly supporting it. If a spec file
is mostly render assertions, the unit was never chosen.

## 2. Assert the boundaries you own (outbound contracts)
For **every** mocked collaborator the unit builds a request for, assert the **call shape** —
`toHaveBeenCalledWith(...)` or `expect.objectContaining({...})` — not just that the happy path
returned. A mock that returns success will green a spec with the arguments swapped, a field dropped,
or a key mis-cased.

Highest-risk instance, and the one that bites in practice: **snake_case → camelCase remaps at the BE
boundary.** If the source turns `{ client_secret }` into `{ clientSecret }`, the spec must pin the
camel key and its value; asserting the sibling fields around it proves nothing.

```ts
// ✗ passes even if clientSecret is undefined, redirect is wrong, return_url is missing
expect(confirmPaymentSpy).toHaveBeenCalledWith(expect.objectContaining({ elements }));

// ✓ pins the whole FE-owned payload, including the remapped key
expect(confirmPaymentSpy).toHaveBeenCalledWith({
  elements,
  clientSecret: 'secret_xyz',           // remapped from BE `client_secret`
  confirmParams: { return_url: 'https://app.test/checkout' },
  redirect: 'if_required',
});
```

Rule of thumb: if the payload carries money, identity, or auth, its shape is asserted.

## 3. Case selection — EP and BVA, not vibes
- **Equivalence partitioning** — one case per class of behavior: role × membership, empty vs
  non-empty collection, dialog vs page mode, authorized vs not.
- **Boundary value analysis** — amounts (`0`, fractional, `NaN`, negative), viewports around the
  breakpoint (`767`/`768`/`769`), indices (first / middle / last / absent), `null` / `undefined` / `''`.
- **Unhappy paths are cases, not extras** — transport error, malformed payload, response with neither
  result nor error, failure *after* a dialog opened (does loading stop? does the dialog stay?).
- **Don't test the third party.** Rows that vary only the *mocked* response shape while driving the
  same FE branch certify the vendor's documentation, not your code. Keep one representative
  vendor-shaped error + one unexpected/malformed error + the transport failure; the vendor's full
  decline catalogue belongs in docs.

## 4. Parameterize decision tables
When cases share arrange/act/assert and differ only in data, use `it.each` with a named table.
It turns a 7-copy block into a table a reviewer can read, and makes a missing partition visible.

```ts
const cases = [
  { name: 'buyer, own company',      role: 'buyer',      sameCompany: true,  canDelete: false },
  { name: 'owner, own company',      role: 'owner',      sameCompany: true,  canDelete: true  },
  { name: 'owner, other company',    role: 'owner',      sameCompany: false, canDelete: false },
];
it.each(cases)('given $name, should expose canDelete=$canDelete', ({ role, sameCompany, canDelete }) => { … });
```

Interpolate table fields into the test name (`$name`, `$code`) so a failure names the row. Copy-paste
is the smell; a table with one row is worse than an `it`.

## 5. Extract shared fixtures once a third file copies the setup
Two copies is a coincidence, three is a library. Put builders next to the feature —
`<feature>/testing/` — and export:
- entity **builders** with overrides (`buildCard({ brand: 'visa' })`), never shared mutable literals,
- the **decision tables** used by more than one spec (role × membership),
- **typed child stubs** for the components you orchestrate,
- **spy factories** for the collaborators (`createPaymentServiceSpy()`).

Ten files each hand-rolling `createService()` drift apart silently; when the real API changes, you fix
it ten times or — worse — nine.

## 6. One logical goal per test
Name the goal, then assert it. Multiple `expect`s are fine when they describe the *same* concept
(`alt` and `src` of one image); bundling "populates the list **and** flips the mode **and** stops
loading **and** emits once" into one `it` means the failure message tells you almost nothing. Split by
goal, not by expect count.

Also assert **mid-flight** state, not only the settled state: a spec that checks `isLoading() === false`
after completion passes even when loading never turned on.

## 7. Never greenwash a known bug
A passing spec that asserts today's broken behavior converts a defect into the acceptance bar. When
you find a bug you are not fixing, pick one — never a silent green:
- **Preferred** — file the defect, write the spec against the **desired** contract, leave it failing
  (or `it.fails`) with the ticket referenced.
- **Acceptable** — a `describe('Characterization — known bug: <defect>')` block, explicitly labelled,
  linked to the filed defect, so nobody reads it as a requirement.

Same rule for types: if the spec must use the *wrong* type to compile (a mis-declared generic, a cast
that fights the signature), that is a **source bug signal**, not a test problem. Fix the source or
characterize it — don't quietly follow the bad contract.

## 8. Isolate third parties — and know when you can't
Never drive a live vendor SDK in a unit test. Inject a seam when you cannot intercept the import.

⚠ **Verified limitation of `@angular/build:unit-test` (Angular 22, Vitest runner) — a direct
`import * as sdk from 'pkg'` in a service cannot be faked from the spec.** Measured on this repo, in
**jsdom and browser mode alike** (so it is not a browser-mode artifact):

| Attempt | Result |
|---|---|
| `vi.mock('pkg', factory)` | no interception — the Angular-compiled service *and* the spec's own import both resolve to the real module (`sdk.fn.mock === undefined`) |
| `vi.spyOn(sdk, 'fn')` | throws **`Cannot redefine property: fn`** — the ESM namespace object is frozen |

So there are exactly two honest outcomes:
1. **Add a DI seam in production code** — a thin `@Injectable()` wrapper (`AnalyticsClient` with
   `track`/`identify`) that the service injects. Small change, large testability win; then mock the
   wrapper and assert payloads.
2. **Declare the vendor out of unit-test scope** — assert only the genuinely observable effects
   (`window.dataLayer`, platform gating, `console.error`) and say so in the spec header.

What is **not** acceptable: driving the real SDK "for coverage" and letting the coverage number imply
those branches are verified. Executed ≠ asserted.

## 9. Label the suite kind
Keep **unit**, **characterization**, and **integration** visibly separate — in the file name or the
top-level `describe`. Mixing them is how a coverage target starts forcing unreal isolation
compromises, and how a DOM matrix gets mistaken for method-level coverage.

## Checklist (paste into a review)
- [ ] The unit is a method / function / class contract — not "what rendered"
- [ ] Every outbound call the unit composes has its **payload shape** asserted (esp. snake→camel remaps)
- [ ] Cases chosen by EP + BVA; unhappy paths present; no vendor-catalogue rows
- [ ] Repeated decision tables are `it.each`, with the row interpolated into the name
- [ ] Setup copied a third time → extracted to `<feature>/testing/`
- [ ] One logical goal per test; mid-flight state asserted, not just settled
- [ ] No known bug asserted as expected behavior without an explicit characterization label + defect
- [ ] No live third-party SDK; seam injected, or scope honestly dropped
- [ ] Suite kind (unit / characterization / integration) is labelled
