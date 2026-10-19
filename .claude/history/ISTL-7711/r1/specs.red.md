# ISTL-7711 · specs.red — RED baseline (round 1)

authors: 1 (spec-author) · run: `fe-check.sh ISTL-7711 test src/app/core/services/hide-on-scroll.service.spec.ts` · RESULT: FAIL · 1 red / 44 green (45 tests, 57 s, warm runner)

## src/app/core/services/hide-on-scroll.service.spec.ts (existing file, 1 unit scenario)
- Removed `it.each` row (inside `describe('keyboard focus')`): `['the micro survey widget', '<app-micro-survey-widget><button id="t"></button></app-micro-survey-widget>']` — it asserted the behavior the plan removes.
- Added, nested at the end of `describe('keyboard focus')` (reuses its `:focus-visible` mock, `hideBars()`, `hidden()`):
  - `describe('Scenario: Keyboard focus inside a removed widget leaves the bars hidden')`
    - `When a button inside a stray micro survey widget gets keyboard focus` › `it('should keep the bars hidden')` — 🔴 RED
      `AssertionError: expected false to be true // Object.is equality` at spec line 452 — the post-focus `expect(hidden()).toBe(true)`; the setup assertion before the focus passed, so the failure is the behavior, not setup.
    - `When a button inside the feedback call popup gets keyboard focus` › `it('should still show the bars')` — 🟢 GREEN (paired positive control)
- Other 43 tests in the file: 🟢 GREEN, untouched.

## Not unit-specced (by the spec map)
15 rows go to step 6: 10 `check`, 2 `verify·e2e` (existing UI-REGISTRATION-FLOW-01, UI-LEADFEED-FLOW-01), 3 `verify·manual`.
