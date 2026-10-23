---
key: ISTL-7793
round: r2
title: AutoMatch: active programs can lose their target area and look "Cancelled"
origin: 2026-10-13T14:09:24+03:00
archived: 2026-10-14T10:07:12+03:00
branch: feature/ISTL-7793-automatch-active-programs-can-lose
pr: 917
ships: 1
merged: 2026-10-14T09:50:09+03:00
dev_sha: fb77c85c8
capabilities: automatch-setup-wizard
implement_rounds: 1
verify_runs: 2
verify_fails: 0
review_rounds: 1
gate_notes: 7
files: 13
---

# ISTL-7793 · r2 — AutoMatch: active programs can lose their target area and look "Cancelled"

Знімок `work/ISTL-7793/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: AC 3 — Вважати викресленим
- verify gate: Докази — Ще зі справжнім BE
- verify gate: Page Object — Прийняти
- verify gate: Моки e2e — e2e-тести поки лише для локальної перевірки, у e2e-tests не комітити й не пушити
- report-back gate: Завантажити — питання: що ще потрібно від BE (нічого для FE; техборг BE поза скоупом)
- merge gate: conflicts — --resolve store.spec.ts = union (feature + ISTL-7799 blocks)
- retro gate: retro-1 · session · уроки L-007 L-008 L-009
