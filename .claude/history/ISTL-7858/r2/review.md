## round 1 · 2026-10-28T16:40:07+02:00 · tree fc0ffce5aef76883fd5776fad2522834bc5d8a36 · reviewer
Scope: r2 delta (`git diff a2bbf1074`, 4 files — removal only); one reviewer instead of the panel (trivial diff; r1 code was reviewed in PR #951).

### Blocking
- none

### Non-blocking
- `auto-match-subscription-priority.component.spec.ts:81-84` — test data departs from scenarios.md (minLeadPrice 150/50, price 100/155, aria-label «low» not asserted in the new block); the removal proof does not depend on it.
- `auto-match-subscription-priority.component.spec.ts:93` — `[aria-describedby]` checked before any hover; green on old code too (the directive sets it only while shown).
- `auto-match-subscription-priority.component.spec.ts:100-102` — hover leg red on old code only because `<i>` is last in document order (no pointerleave); fragile, the DOM assert carries the regression.

### Verified OK
- template: only the `<i [tooltip]>` removed; role=status / aria-label intact · no dead code left · layout parity (fixed 91 px width, row height from `priority__value`) · spec red on origin/main · spec-tamper CHANGED = formatting only · MODIFIED requirement exists in the living spec.
