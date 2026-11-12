---
key: ISTL-7854
round: r1
title: Show a Game Mode subscription icon next to the user's name for admins
origin: 2026-11-10T10:35:15+02:00
archived: 2026-11-12T11:27:54+02:00
branch: feature/ISTL-7854-show-game-mode-subscription-icon
pr: 1014
ships: 1
merged: 2026-11-12T09:27:06Z
dev_sha: c961fcb27e1b
capabilities: —
implement_rounds: 2
verify_runs: 2
verify_fails: 0
review_rounds: 2
gate_notes: 12
files: 13
---

# ISTL-7854 · r1 — Show a Game Mode subscription icon next to the user's name for admins

Знімок `work/ISTL-7854/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Порядок — Робимо зараз (гілка від main, конфлікт з ISTL-7708 — у мерж-коміті dev)
- research gate: Іконка — closer-academy
- ship gate: Тільки коміт, без push
- research gate: Гілка — Перенести на main
- research gate: Скріни — Відкотити на хвилину (зняти «до»)
- research gate: Далі — Поки що зупинитися
- research gate: Other — іконка Game Mode підскочила вгору (ctx-1.png); зробити її червоною; показати скріни
- research gate: Виправити → /dev-implement
- merge gate: Модалка — Іконка з сайдбару
- merge gate: Чекаут — Як у dev
- merge gate: Мерж — Розв'язати разом
- merge gate: fixes folded — ask again
