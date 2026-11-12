---
key: ISTL-7939
round: r1
title: Warm-transfer limit on regular AutoMatch sales for a program
origin: 2026-11-10T10:35:01+02:00
archived: 2026-11-12T08:53:41+02:00
branch: feature/ISTL-7939-warm-transfer-limit-automatch
pr: 1010
ships: 1
merged: 2026-11-12T06:49:22Z
dev_sha: 74ca4376387d
capabilities: —
implement_rounds: 4
verify_runs: 4
verify_fails: 1
review_rounds: 4
gate_notes: 10
files: 13
---

# ISTL-7939 · r1 — Warm-transfer limit on regular AutoMatch sales for a program

Знімок `work/ISTL-7939/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: невизначеності 1,2,4,5 — Так, беремо типові рішення (UI за warm-transfer полями програми; поля з BE PR #994 + мок; формат дати сторінки; вимоги з опису й AC); Ivan vs Serhii — на план-гейт
- plan gate: Рівень — На рівні програми (нотатка: «Роби як каже Сергій»)
- plan gate: Причина — Лише назва в словнику (сторінку ліда й раунди не чіпаємо)
- ship gate: Тільки коміт, без push — коміт 2d101af11
- research gate: Гілка — Rebase на origin/main
- plan gate: Таймаут — FE як є, спитати продукт (нотатка: «Робити як Олексій сказав»)
- plan gate: Ліміт 0 — Один рядок паузи
- ship gate: Тільки коміт, без push — коміти e419fed51 + 45076fc46
- ship gate: Спершу виправити — з'їхав текст рядків стану ліміту (screens/ctx-1.png)
- ship gate: Нова сесія
