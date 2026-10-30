## round 1 — from check · 2026-10-28T16:25:21+02:00
- AC2 · 🔴 red: `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.spec.ts` — unspecced: plan step 1 says REPLACE the block «Scenario: Тултіп пріоритету без поради підняти ціну» (:79-90); the spec-author added the new «без іконки» block but left the old one, which reads `tooltipText` (removed by step 3) → TS2339 at :85,:88, the file no longer compiles. Delete that old describe block only; the new block stays.
closed: implement done 2026-10-28T16:34:12+02:00
