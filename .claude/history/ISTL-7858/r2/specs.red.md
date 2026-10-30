
## round 1 · 2026-10-28T16:24:04+02:00
- src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.spec.ts — Scenario «Блок пріоритету без іконки «?» і тултіпа» (AC2): 4 red (2 stories x [no icon: <i> still in DOM; no tooltip on hover: app-tooltip rendered]), 1 guard green (no thresholds -> no status). The old tooltipText test (:79-90) is left untouched per the round's instructions; it goes stale once the implementer removes tooltipText.

## round 2 · 2026-10-28T14:26:07Z
- auto-match-subscription-priority.component.spec.ts — AC2: removed the stale block «Scenario: Тултіп пріоритету без поради підняти ціну» (read the removed `tooltipText`, TS2339); the «без іконки» block stays. Green (8/8), because the implementation is already in the worktree — the replaced block is a deliberate removal, not a weakening.
