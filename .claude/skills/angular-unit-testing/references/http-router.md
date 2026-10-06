# Testing HTTP and routing

## HTTP
```ts
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting, HttpTestingController } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

describe('HeroService', () => {
  let service: HeroService;
  let httpMock: HttpTestingController;
  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    service = TestBed.inject(HeroService);
    httpMock = TestBed.inject(HttpTestingController);
  });
  afterEach(() => httpMock.verify());   // no outstanding/unexpected requests

  it('GETs heroes', () => {
    let result: Hero[] | undefined;
    service.getHeroes().subscribe(h => (result = h));
    const req = httpMock.expectOne('api/heroes');
    expect(req.request.method).toBe('GET');
    req.flush(testHeroes);              // resolve the request
    expect(result).toEqual(testHeroes);
  });

  it('surfaces errors', () => {
    let err: unknown;
    service.getHeroes().subscribe({ error: e => (err = e) });
    httpMock.expectOne('api/heroes').flush('boom', { status: 500, statusText: 'Server Error' });
    expect(err).toBeTruthy();
  });
});
```
Provide `provideHttpClientTesting()` **after** `provideHttpClient()`. Always `verify()` in `afterEach`.

## Routing (RouterTestingHarness)
```ts
import { provideRouter } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';

TestBed.configureTestingModule({
  providers: [provideRouter([{ path: '**', component: Dashboard }]), provideHttpClientTesting()],
});
const harness = await RouterTestingHarness.create();
const comp = await harness.navigateByUrl('/', Dashboard);
// after an action that navigates:
expect(TestBed.inject(Router).url).toEqual(`/heroes/${id}`);
```
`harness.fixture` is the `ComponentFixture` — use `harness.fixture.whenStable()` after actions.
