# Testing services

Verify business logic in isolation. Get the service via DI, not `new`.

```ts
import { TestBed } from '@angular/core/testing';
import { Calculator } from './calculator';

describe('Calculator', () => {
  let service: Calculator;
  beforeEach(() => {
    TestBed.configureTestingModule({});
    service = TestBed.inject(Calculator);   // NOT `new Calculator()`
  });
  it('adds', () => expect(service.add(1, 2)).toBe(3));
});
```

## Stubbing a dependency (Vitest mock)
```ts
import { Mocked } from 'vitest';

const taxStub: Mocked<TaxCalculator> = { calculate: vi.fn() };

beforeEach(() => {
  taxStub.calculate.mockReturnValue(5);
  TestBed.configureTestingModule({
    providers: [{ provide: TaxCalculator, useValue: taxStub }],
  });
  service = TestBed.inject(Calculator);
});
afterEach(() => taxStub.calculate.mockClear());   // avoid cross-test leakage

it('applies tax once', () => {
  service.total(100);
  expect(taxStub.calculate).toHaveBeenCalledExactlyOnceWith(100);
});
```

Jasmine → Vitest: `jasmine.createSpyObj('Tax', ['calculate'])` → `{ calculate: vi.fn() }` as
`Mocked<T>`; `.and.returnValue(5)` → `.mockReturnValue(5)`; `.calls.reset()` → `.mockClear()`.

## Observable-returning methods — capture then assert (never inside `subscribe`)
Assign the emission to a variable and assert **after** the subscription, so a stream that never
emits FAILS instead of passing vacuously (see [philosophy](philosophy.md#faking-discipline)). Stub
deps to return synchronous streams (`of(...)`); pipe `first()` so the subscription self-completes.
```ts
it('returns the mapped todos', () => {
  let actual: Todo[] | undefined;
  service.getTodos().pipe(first()).subscribe((t) => (actual = t));
  expect(actual).toEqual(todos);                       // OUTSIDE the callback
  expect(httpStub.get).toHaveBeenCalledWith('/todos'); // assert both directions
});
```
**The unhappy path is mandatory, not optional.** For every stream that can error, feed a failing
stub (`throwError(() => new Error('boom'))` or `subject.error(...)`) and assert the error branch ran
*and* the success branch did not:
```ts
it('surfaces the error', () => {
  httpStub.get.mockReturnValue(throwError(() => new Error('HTTP 500')));
  let err: Error | undefined;
  service.getTodos().subscribe({ next: () => expect.unreachable('must not emit'), error: (e) => (err = e) });
  expect(err?.message).toBe('HTTP 500');
});
```

## <a name="third-party-sdk"></a>Third-party SDKs — a direct namespace import is UNFAKEABLE here
⚠ Under `@angular/build:unit-test` (Angular 22 + Vitest runner), a service that does
`import * as sdk from 'pkg'` and calls `sdk.track(…)` **cannot be intercepted from the spec** — verified
in **jsdom and browser mode alike**, so it is not a browser-mode artifact:

| Attempt | Result |
|---|---|
| `vi.mock('pkg', factory)` | no interception — the Angular-compiled service *and* the spec's own import resolve to the real module (`sdk.track.mock === undefined`) |
| `vi.spyOn(sdk, 'track')` | throws **`Cannot redefine property: track`** — the ESM namespace object is frozen |

Two honest outcomes, pick one:
1. **DI seam in production code** — a thin `@Injectable()` wrapper the service injects, then mock the
   wrapper and assert `track`/`identify` payloads. Small change, large testability win.
2. **Declare the vendor out of unit scope** — assert only genuinely observable effects (`window.dataLayer`,
   platform gating, `console.error`) and state that in the spec header.

Never drive the live SDK "for coverage" and let the number imply the branches are verified —
**executed ≠ asserted.** Design a seam *before* the service ships; retrofitting one is a production
change to whatever path the SDK sits on.

## Pitfalls
- A `useValue` stub must implement **every** member the code under test touches — and be **typed** as
  a subset of the real service (`Mocked<T>` / `Pick`) so API drift breaks the test, not production.
- **Assert the outbound payload**, not just that the collaborator was called — see
  [test-design](test-design.md#2-assert-the-boundaries-you-own-outbound-contracts). A success-returning
  mock hides a swapped argument or a mis-cased BE-boundary remap (`client_secret` → `clientSecret`).
- Reset mocks in `afterEach` (`mockClear` keeps the mock, `mockReset` also drops the impl).
- HTTP-backed services → provide `provideHttpClient()` + `provideHttpClientTesting()` and use
  `HttpTestingController`; see [http-router](http-router.md).

## <a name="signalstore"></a>NgRx SignalStore
A SignalStore **is an Angular service** — resolve it through `TestBed`, and per the official NgRx
guidance **never** `new SomeStore()` (that skips DI and breaks `rxMethod()` / internal tokens).
```ts
import { TestBed } from '@angular/core/testing';
import { ProductsStore } from './products.store';

describe('ProductsStore', () => {
  let store: InstanceType<typeof ProductsStore>;
  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [ProductsStore] });
    store = TestBed.inject(ProductsStore);   // resolve via DI — never `new`
  });

  describe('When first created', () => {
    it('should start with an empty, non-loading collection', () => {
      expect(store.entities()).toEqual([]);
      expect(store.isLoading()).toBe(false);
    });
  });
});
```
- **Public API only** — assert exposed **signals** and call exposed **methods**; don't spy on
  internals or test private slices.
- Provide the store's dependencies as `useValue` mocks (`Mocked<T>`) in the testing module.
- If a store method grows too large to test cleanly, that's a DfT smell — extract it into a
  standalone service and mock that service in the store's isolated test.
