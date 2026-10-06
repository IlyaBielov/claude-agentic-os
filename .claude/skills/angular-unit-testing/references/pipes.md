# Testing pipes

A **pure** pipe is a plain function — test it directly, no TestBed, no `beforeEach`.

```ts
import { TitleCasePipe } from './title-case.pipe';

describe('TitleCasePipe', () => {
  const pipe = new TitleCasePipe();
  it('capitalizes a single word', () => expect(pipe.transform('abc')).toBe('Abc'));
  it('capitalizes each word', () => expect(pipe.transform('abc def')).toBe('Abc Def'));
  it('handles empty input', () => expect(pipe.transform('')).toBe(''));
});
```

## Pipe with dependencies
If the pipe uses `inject()`, don't `new` it — build it in an injection context:
```ts
TestBed.configureTestingModule({ providers: [{ provide: Dep, useValue: depStub }] });
const pipe = TestBed.runInInjectionContext(() => new MyPipe());
```

## Integration (pipe used in a template)
```ts
nameInput.value = 'quick BROWN  fOx';
nameInput.dispatchEvent(new Event('input'));
await harness.fixture.whenStable();
expect(nameDisplay.textContent).toBe('Quick Brown  Fox');
```

## Pitfalls
- Cover edge cases: empty string, multiple/whitespace, already-cased input.
- Isolated tests miss template wiring — add one integration test when the pipe drives UI.
