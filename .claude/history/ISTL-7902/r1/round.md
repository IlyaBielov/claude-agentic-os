---
key: ISTL-7902
round: r1
title: Save the warm-transfer call recording on the lead
origin: 2026-11-04T15:38:48+02:00
archived: 2026-11-04T17:38:58+02:00
branch: feature/ISTL-7902-save-warm-transfer-call-recording
pr: 984
ships: 1
merged: 2026-11-04T15:38:11Z
dev_sha: bdb2f712bc61
capabilities: —
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 8
files: 12
---

# ISTL-7902 · r1 — Save the warm-transfer call recording on the lead

Знімок `work/ISTL-7902/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Other — покажи скріншоти до і після
- plan gate: Other — гілка: робимо в гілці ISTL-7895 (feature/ISTL-7895-warm-transfer-v1-ai-calls), не нова від main
- plan gate: Info — Лише у Warm transfer (запис WT прибираємо з Info → Call records)
- plan gate: Старі — Лишити як є; нотатка людини: «Давай самі в базі оновимо та і все» → проставляємо source=warm_transfer старим WT-записам на stl-dev самі, Олексія не просимо
- plan gate: Доступ — Лишаємо як є (публічне посилання на аудіо, окрема BE-задача за потреби)
- ship gate: Тільки коміт, без push — коміт f108a14a3
- ship gate: Далі — Поки що зупинитися (коміт f108a14a3 локально, без push)
- ship gate: Далі — Далі → /dev-merge
