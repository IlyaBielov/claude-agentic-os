---
key: ISTL-7799
round: r1
title: Wrong error message shown on Target Area step when saving subscription
origin: 2026-10-09T15:10:47+03:00
archived: 2026-10-09T16:30:53+03:00
branch: feature/ISTL-7799-wrong-error-message-shown-target
pr: 911
ships: 1
merged: 2026-10-09T16:29:28+03:00
dev_sha: 20ed3111e
capabilities: automatch-setup-wizard
implement_rounds: 2
verify_runs: 2
verify_fails: 0
review_rounds: 2
gate_notes: 2
files: 12
---

# ISTL-7799 · r1 — Wrong error message shown on Target Area step when saving subscription

Знімок `work/ISTL-7799/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- review gate: Виправити → /dev-implement — fix-list round 1: sticky step error after a later successful save; Continue guard kept (plan wording corrected); 4 pre-existing dropped
- merge gate: Розв'язати разом — --resolve store.spec.ts = dev + feature describes appended (take both)
