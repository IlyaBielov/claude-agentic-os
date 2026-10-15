---
key: ISTL-7684
round: r1
title: Remove inactive lead sources from filters and clean them up in saved filters
origin: 2026-10-14T09:17:46+03:00
archived: 2026-10-14T11:08:18+03:00
branch: feature/ISTL-7684-remove-inactive-lead-sources-from
pr: 919
ships: 1
merged: 2026-10-14T10:47:29+03:00
dev_sha: cb1f6d90c
capabilities: admin-categories, admin-coupons, lead-edit, search-filters
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 5
files: 12
---

# ISTL-7684 · r1 — Remove inactive lead sources from filters and clean them up in saved filters

Знімок `work/ISTL-7684/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- implement gate: Check — check-row grep narrowed (settingsService.getSources\(, LeadSources.sources\b); 0 hits
- verify gate: Тест — UI-LEADFEED-FILTER-03 deferred (seeding blocked by closed publish window); test removed from the e2e branch, row verify·e2e (test deferred — user, verify gate)
- merge gate: conflicts — resolve together: filters-more.component.spec.ts = dev + ISTL-7684 fake field + Source describe (--resolve)
- merge gate: red merged tree — fixed in merge commit: withSquareParam fake gains getLeadSourceLabels
- merge gate: PR тестів — not opened (user: no e2e PR for this ticket)
