---
key: ISTL-7930
round: r1
title: [Support request] [MyCRM] Add lead type filter to orders table
origin: 2026-11-05T10:34:13+02:00
archived: 2026-11-05T12:27:24+02:00
branch: feature/ISTL-7930-add-lead-type-filter-orders
pr: 987
ships: 1
merged: 2026-11-05T10:25:09Z
dev_sha: 1ac17d06a74f
capabilities: —
implement_rounds: 3
verify_runs: 3
verify_fails: 2
review_rounds: 3
gate_notes: 8
files: 12
---

# ISTL-7930 · r1 — [Support request] [MyCRM] Add lead type filter to orders table

Знімок `work/ISTL-7930/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Телефон — Окрема кнопка (кнопка «Lead type» над картками на <768px)
- plan gate: Дошка — Скинути на All
- plan gate: План — Затвердити; відповідь «Окрема кнопка» додала поведінку → план і QA-кейси доповнено (TC16, TC17), гейт показано знову
- review gate: Пам'ять — Зупинити сайт ISTL-7952
- implement gate: Other — дизайн фільтра як на макеті (#1): воронка в світло-синьому квадраті, заголовок меню, галочка й підсвічений рядок вибраного
- ship gate: Далі → /dev-merge
- merge gate: Конфлікт — Розв'язати так (dev + LeadTypeFilter/Chip у my-leads.module.ts)
- merge gate: Далі — Закрити → /dev-close
