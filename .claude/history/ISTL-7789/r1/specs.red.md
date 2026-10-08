# ISTL-7789 — RED run (re-plan: scroll-direction-aware sticky)

Run: `fe-check.sh ISTL-7789 tsc test feedback-call-popup.component.spec.ts` → tsc clean (2 configs) · Tests 5 failed | 6 passed (11).
File: `src/app/pages/coupon-club/components/feedback-call-popup/feedback-call-popup.component.spec.ts` — new describe `Scroll-direction-aware sticky edge` (rAF as microtask, `window.scrollY` override, `scroll` dispatch, descriptor restored in afterEach). The 6 existing tests untouched and green.

| Scenario | its | Result | Red reason |
|---|---|---|---|
| Which edge the card sticks to follows the scroll direction | 1 | 🔴 RED | `toHaveClass("feedback-call-popup--bottom")` false after scroll up to 700 (pre-flip "no modifier" checks pass trivially) |
| Reversals under the jitter threshold are ignored | 1 | 🔴 RED | `toHaveClass` false at the 10px step (790); the 9px "no class" check passes trivially |
| The flip re-anchors the card where it stands — carry | 1 | 🔴 RED | `expected '' to be '2104px'` (`--fcp-carry` never set; rects: card 104, host −2000) |
| The flip re-anchors the card where it stands — dismissed | 1 | 🔴 RED | `expected '' to be '0px'`; "does not throw" passes trivially |
| The scroll listener is torn down with the component | 1 | 🔴 RED | `expected undefined to be defined` — no `scroll` listener registered; `{ passive: true }` and remove-on-destroy asserted behind it |

Narrowed (no public observable):
- "a later scroll event changes nothing" after destroy → certified via `removeEventListener('scroll', <same fn>)`.
- dismissed flip "toggles the modifier state" → aside absent; asserted no throw + `--fcp-carry` stays `0px`.

## Contract change — verify gate 2026-10-08 («Швидко з'їжджає»)
Replaced «The flip re-anchors the card where it stands» (2104px) with «The flip re-anchors the card at the new edge». Run: 4 failed | 10 passed (14), tsc clean.

| Spec | Result | Red reason |
|---|---|---|
| up flip (aside 104, h 250, host −2000, innerHeight 900) → `2626px`, same-direction scroll keeps it | 🔴 RED | `expected '2104px' to be '2626px'` |
| down flip (aside 626, host −2100) → `2204px` | 🔴 RED | `expected '2726px' to be '2204px'` |
| clamp: aside 650, host 200, down flip → `0px` | 🔴 RED | `expected '450px' to be '0px'` |
| short rail (clientHeight 500 → content 476, max carry 226) → `226px` | 🔴 RED | `expected '2104px' to be '226px'` |
| dismissed before the flip → no throw, `0px` (moved unchanged) | 🟢 GREEN | guard, already holds |

Assumed rail content = host clientHeight − 24 (padding-bottom fallback in jsdom).
