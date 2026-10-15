---
key: ISTL-7689
round: r1
title: Allow Owner, Admin and Buyer to refund any lead bought under the company
origin: 2026-10-15T13:12:09+03:00
archived: 2026-10-15T16:13:20+03:00
branch: feature/ISTL-7689-allow-owner-admin-buyer-refund
pr: 928
ships: 2
merged: 2026-10-15T13:04:01Z
dev_sha: 83de23e8d1ba
capabilities: company-lead-refund
implement_rounds: 4
verify_runs: 4
verify_fails: 0
review_rounds: 4
gate_notes: 7
files: 14
---

# ISTL-7689 · r1 — Allow Owner, Admin and Buyer to refund any lead bought under the company

Знімок `work/ISTL-7689/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Скоуп — Обговорити
- research gate: Галочка — Обговорити
- review gate: Виправити → /dev-implement — canReply ownership (fix-list round 1)
- review gate: Виправити → /dev-implement — 🟣 canReply with company role null (fix-list round 2)
- review gate: Раунд 3 на дельту — user lifted the 2-round cap for the fix-round-2 delta
- report-back gate: Автор — Обговорити
- report-back gate: Автор — Natalia (Slack 2026-10-15): one rule as Vladimir proposed; fix-list round 3
