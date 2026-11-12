---
key: ISTL-7708
round: r6
title: [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule
origin: 2026-10-28T12:19:03+02:00
archived: 2026-11-04T09:33:58+02:00
branch: feature/ISTL-7708-one-icon-system-single-sprite
pr: —
ships: 0
merged: 2026-10-28T11:45:36Z
dev_sha: f7ac5a3597c3
capabilities: —
implement_rounds: 0
verify_runs: 0
verify_fails: 0
review_rounds: 0
gate_notes: 12
files: 6
---

# ISTL-7708 · r6 — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

Знімок `work/ISTL-7708/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Пп. 1–4 — Пояснити Анні (код не міняємо; Dmytro оновлює AC2 до ≤290 KB)
- research gate: П. 5 — Лише пояснити (лапки — CSS-маска, check-circle був у мертвому коді)
- research gate: Пп. 6–8 — Лишити й пояснити
- research gate: Далі — Поки що зупинитися; питання: чому пп. 1–2 і 6–8 зроблено не як у плані
- research gate: 7705 — Влити main у гілку (origin/main → feature, конфлікти 5 файлів 7705; push окремим питанням)
- research gate: Main — Робимо зараз (20 конфліктів, іконки 7787/7740 у спрайт; push окремим питанням)
- main-merge gate: Push — Коміт і push
- merge gate: conflicts — Все з dev (--take-dev provider-info ×3, icons.svg)
- merge gate: fixes folded — ask again
- merge gate: fixes folded — ask again (dev advanced to 542c2f255, rebuilt with the same 7761 restores)
- retro gate: retro-6 · session · уроки L-098 L-099 L-100 L-101
- close gate: Закриття — Закрити (Jira Ready for Deploy on STG)
