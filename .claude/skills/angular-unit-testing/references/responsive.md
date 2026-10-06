# Responsive testing (viewport breakpoints) in browser mode

**Prefer browser mode.** A real engine gives real `matchMedia`, real `@media` evaluation, and
`page.viewport(width, height)` (the same control as the Browser UI device selector). This is
strictly higher-fidelity than the jsdom/happy-dom `matchMedia`-mock pattern — reach for the mock
(bottom of this file) **only** when a spec must run under jsdom. Assert **DOM existence / functional
rendering** at each breakpoint, not style strings.

## Breakpoints (derived from this repo's media queries)
The app has **no central breakpoint file** — it uses raw px in media queries. The dominant
boundaries are classic **Bootstrap-style**: mobile ≤ **767**, tablet `768–991`, desktop `≥ 992`,
wide `≥ 1200` (also seen: 480/600 for small phones, 1140 container).

```ts
// src/testing/viewports.ts
export interface Viewport { width: number; height: number; dpr?: number; }

/** Representative device sizes for page.viewport(). */
export const VIEWPORTS = {
  mobile:  { width: 375,  height: 812 },   // ≤767 mobile band (iPhone-class)
  tablet:  { width: 768,  height: 1024 },  // 768–991 tablet band (iPad portrait)
  desktop: { width: 1440, height: 900 },   // ≥992 / ≥1200 desktop
  uhd4k:   { width: 3840, height: 2160 },  // 4K UHD
  // Retina = a desktop-class size at 2× device-pixel-ratio. ⚠ page.viewport() sets ONLY
  // width/height; devicePixelRatio is a browser LAUNCH option (deviceScaleFactor) that the
  // Angular @angular/build:unit-test builder does NOT expose (see "Retina" below).
  retina:  { width: 1440, height: 900, dpr: 2 },
} as const satisfies Record<string, Viewport>;

/** CSS min-width breakpoints matching the app's media queries (Bootstrap-style). */
export const BREAKPOINTS = { sm: 576, md: 768, lg: 992, xl: 1200, xxl: 1400 } as const;
```

## Example: assert layout at each breakpoint
```ts
import { page } from '@vitest/browser/context';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { VIEWPORTS } from '../testing/viewports';
import { Header } from './header';

describe('Header responsive layout', () => {
  for (const [name, vp] of Object.entries(VIEWPORTS)) {
    it(`lays out at ${name} (${vp.width}×${vp.height})`, async () => {
      await page.viewport(vp.width, vp.height);          // resize BEFORE render
      const fixture: ComponentFixture<Header> = TestBed.createComponent(Header);
      fixture.detectChanges();
      await fixture.whenStable();

      expect(window.innerWidth).toBe(vp.width);
      const burger = fixture.nativeElement.querySelector('[data-testid="nav-burger"]');
      if (vp.width <= 767) expect(getComputedStyle(burger).display).not.toBe('none'); // mobile → burger
      else                 expect(getComputedStyle(burger).display).toBe('none');     // ≥768 → full nav
    });
  }
});
```
`getComputedStyle(...)` reflects the REAL applied CSS media queries (this is why browser mode beats
jsdom for responsive checks — jsdom doesn't evaluate `@media`). Optionally snapshot each size:
`await page.screenshot({ path: \`header-${name}.png\` })`.

## Retina / device-pixel-ratio (honest limitation)
`window.devicePixelRatio` is fixed at browser launch (`deviceScaleFactor`). The Angular builder's
`test` options expose only `browsers: string[]` — no launch/context config — so **you cannot set
dpr=2 per test through `ng test`**. Options:
- Assert the current ratio where meaningful: `expect(window.devicePixelRatio).toBeGreaterThanOrEqual(1)`.
- For a true 2× run, drive raw Vitest (outside the Angular builder) with a Playwright instance
  configured `deviceScaleFactor: 2`, or test `srcset`/`ngSrc` density descriptors in jsdom by asserting
  the emitted `srcset` string rather than the chosen resource.

## jsdom fallback — stub `window.matchMedia`
jsdom/happy-dom don't implement `matchMedia`, so any code behind `BreakpointObserver` /
`matchMedia()` sees `undefined` and throws. When a spec is pinned to jsdom, stub it at the harness
root (`src/test-setup.ts`) so every spec inherits a sane default, then override per test:
```ts
// src/test-setup.ts (jsdom only — unnecessary in browser mode)
import { vi } from 'vitest';
Object.defineProperty(window, 'matchMedia', {
  writable: true, configurable: true,
  value: vi.fn().mockImplementation((query: string) => ({
    matches: false, media: query, onchange: null,
    addEventListener: vi.fn(), removeEventListener: vi.fn(),
    addListener: vi.fn(), removeListener: vi.fn(), dispatchEvent: vi.fn(),
  })),
});
```
Per test, drive a breakpoint by making the query match, then assert the DOM branch (which
`@if (isMobile())` element rendered) — **not** a class string:
```ts
(window.matchMedia as unknown as Mock).mockReturnValue({ matches: true, /* …as above… */ } as MediaQueryList);
```
This is the mechanism behind the observer-mock (`{ provide: BreakpointObserver, useValue: { observe: () => of({ matches: true }) } }`) — a testing-library `render` with that provider is cleaner than poking `matchMedia` directly.

## Theme (dark UI)
The Vitest **UI** theme is the ☀/🌙 toggle in the UI header — per browser (localStorage). Playwright
uses a fresh profile each run, so it resets to light; toggle it per session. There is no builder
option to force it, and no `colorScheme` launch hook via `@angular/build:unit-test`. To test YOUR
app under dark mode, drive the app's own theme switch in the spec (e.g. set the theme signal / add
the `dark` class) and assert — don't rely on the runner's OS color-scheme.
