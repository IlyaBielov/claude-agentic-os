---
key: ISTL-7921
round: r1
title: [My Tickets] Add 'Action Required – Continue Follow-Up' refund ticket status for users
origin: 2026-11-05T10:34:14+02:00
archived: 2026-11-05T13:26:59+02:00
branch: feature/ISTL-7921-add-action-required-continue-follow
pr: 985
ships: 3
merged: 2026-11-05T10:59:36Z
dev_sha: c7b6613c5a00
capabilities: —
implement_rounds: 3
verify_runs: 3
verify_fails: 0
review_rounds: 3
gate_notes: 7
files: 12
---

# ISTL-7921 · r1 — [My Tickets] Add 'Action Required – Continue Follow-Up' refund ticket status for users

Знімок `work/ISTL-7921/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Other — чи можна тестові дані в Mongo замість моку; чому даних нема, якщо BE готовий
- plan gate: Дані — Запис у базу dev: 1–2 тікети тестового акаунта → status 'action required – continue follow-up', date_solved null (як вебхук PR #977); старі значення зберегти, повернути після verify; пише основна сесія, verify лишається read-only
- ship gate: Далі — Поки що зупинитися
- ship gate: Other — колір тексту бейджа під дизайн (скріншот #2): фон #FFF0C2, текст #7A5300 замість #FFFF00/#000000
- ship gate: Виправити → /dev-implement
- ship gate: Other — бейдж у два рядки, як на скріншоті #2: ACTION REQUIRED – / CONTINUE FOLLOW-UP
- ship gate: Виправити → /dev-implement
