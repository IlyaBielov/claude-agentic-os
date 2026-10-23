
## round 1 · 2026-10-23T11:47:28+03:00
Run: 27 red · 17 green (44 tests, 4 files). Compile-only stub: `features/with-pricing.feature.ts` — `hasCustomPrice`, `lockedLeadPrice` (computed, throw 'not implemented'); the implementer replaces them.
Note: spec-map Target cells «…price-budget.component.spec.ts» / bare «price-budget.component.spec.ts» expanded to the full path in scenarios.md (ac-specs.ts resolves by basename; the file is auto-match-subscription-price-budget.component.spec.ts). No scenario text changed.
- features/with-pricing.feature.spec.ts — AC1 (min boundary, fractional, zero/null/off), AC3 (summary): red, stub throws 'not implemented'.
- components/auto-match-subscription-priority/…priority.component.spec.ts — AC2: «Заблокована ціна нижче мінімуму показує Low» red (none instead of low), «Тултіп…» red (old third sentence). guard: «Пороги…» and «Звичайна ціна нижче мінімуму…» green on main.
- steps/…price-budget.component.spec.ts — AC1/AC2/AC3/AC4: red on missing data-testid (automatch-lead-price-input/title/hint), priority fed 175 (high) instead of 100, exceeds-budget with custom 100 (main compares 175). guard (green on main): «Звичайна програма лишається як є», budget 99 / 90 bounds, «Бюджет вводиться посимвольно…», «Кастомна ціна вище бюджету й далі блокує».
- components/auto-match-subscription-save-button/…save-button.component.spec.ts — AC3 «Запуск із заблокованою ціною…»: guard, green (launch payload already correct on main).

## round 2 · 2026-10-23T12:30:00+03:00
- steps/…price-budget.component.spec.ts — «Підпис і підказка для кастомної ціни»: the «no minimum» check now reads only `automatch-lead-price-title` (was a page-wide /min\. \$/ that hit the untouched «Monthly budget (min. $…)» title). Strengthening only; the scenario's other asserts (title 'Lead price', hint text) are unchanged. Green on the current tree (implementation already in place); ac 1 still FAILs on the 3 priority-from-custom-price scenarios (none instead of low).

## round 3 · 2026-10-23T13:10:00+03:00
Fix round, AC1 browser FAILED (empty fa-lock glyph). No stubs.
- steps/…price-budget.component.spec.ts — scenario «Поле заблоковане на кастомній ціні», new `it` «should draw the lock as a sprite icon (app-icon lock), not a fa-lock font glyph»: red on assertion (`.fa-lock` still in the DOM). Only this test is red among the new ones; the other FAILs in the run are earlier rounds' known reds.
