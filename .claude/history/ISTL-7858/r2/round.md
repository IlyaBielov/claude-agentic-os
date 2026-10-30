---
key: ISTL-7858
round: r2
title: [AutoMatch] Show admin custom Lead price in setup and lock Lead price field
origin: 2026-10-28T15:51:56+02:00
archived: 2026-10-28T17:10:44+02:00
branch: feature/ISTL-7858-show-admin-custom-lead-price
pr: 965
ships: 1
merged: 2026-10-28T14:58:55Z
dev_sha: 18896f3ee0e1
capabilities: automatch-setup-wizard
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 5
files: 17
---

# ISTL-7858 · r2 — [AutoMatch] Show admin custom Lead price in setup and lock Lead price field

Знімок `work/ISTL-7858/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Далі — Розібрати повернення → /dev-retro ISTL-7858 --return
- retro gate: retro-2 · ours · уроки L-105
- ship gate: Конфлікти — У мерж-коміті (/dev-merge)
- ship gate: Відповідь QA — Не надсилати
- merge gate: Мерж — Розв'язати разом (--take-feature priority.component.html + .ts: без іконки й обох імпортів)
