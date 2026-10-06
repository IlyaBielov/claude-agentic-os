# Testing attribute/structural directives

Directives manipulate the DOM — test them through a **host component**, not in isolation.

```ts
import { Component, DebugElement } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { Highlight } from './highlight';

@Component({
  imports: [Highlight],
  template: `
    <h2 highlight="yellow">Something Yellow</h2>
    <h2 highlight>The Default (Gray)</h2>
    <h2>No Highlight</h2>
    <input #box [highlight]="box.value" value="cyan" />`,
})
class TestHost {}

describe('Highlight', () => {
  let fixture: ComponentFixture<TestHost>;
  let des: DebugElement[];
  beforeEach(async () => {
    fixture = TestBed.createComponent(TestHost);
    await fixture.whenStable();
    des = fixture.debugElement.queryAll(By.directive(Highlight));   // elements WITH the directive
  });

  it('colors the first element yellow', () =>
    expect(des[0].nativeElement.style.backgroundColor).toBe('yellow'));

  it('uses the directive default color', () => {
    const dir = des[1].injector.get(Highlight);                     // the directive instance
    expect(des[1].nativeElement.style.backgroundColor).toBe(dir.defaultColor);
  });

  it('leaves un-decorated elements alone', () => {
    const bare = fixture.debugElement.query(By.css('h2:not([highlight])'));
    expect(bare.nativeElement.style.backgroundColor).toBeFalsy();
  });
});
```

Dynamic binding: `input.value = 'red'; input.dispatchEvent(new Event('input')); await fixture.whenStable();`.

## Pitfalls
- `By.directive(D)` finds hosts regardless of element type — use it when the tag isn't fixed.
- Isolated directive tests (no DOM) give low confidence; prefer the host-component approach.
