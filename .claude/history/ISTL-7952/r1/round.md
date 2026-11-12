---
key: ISTL-7952
round: r1
title: [AutoMatch] Do not show Low priority for custom lead price
origin: 2026-11-05T10:33:26+02:00
archived: 2026-11-05T12:02:07+02:00
branch: feature/ISTL-7952-do-not-show-low-priority
pr: 986
ships: 1
merged: 2026-11-05T09:57:03Z
dev_sha: 21b11e3442ff
capabilities: —
implement_rounds: 1
verify_runs: 2
verify_fails: 0
review_rounds: 2
gate_notes: 10
files: 12
---

# ISTL-7952 · r1 — [AutoMatch] Do not show Low priority for custom lead price

Знімок `work/ISTL-7952/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- implement gate: Повторити → /dev-implement
- review gate: Перевірити ще раз → /dev-review
- ship gate: Тільки коміт, без push
- ship gate: Далі — Поки що зупинитися · NEXT: /dev-push ISTL-7952 --push
- ship gate: Other — Відкривай ПР
- ship gate: Далі → /dev-merge
- merge gate: Версія — Лишити як у dev
- merge gate: Тести — Лишити як у dev
- merge gate: Мерж — Розв'язати разом
- merge gate: Далі → /dev-close
