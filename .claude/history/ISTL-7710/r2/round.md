---
key: ISTL-7710
round: r2
title: [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group
origin: 2026-10-28T12:19:31+02:00
archived: 2026-10-28T13:59:34+02:00
branch: feature/ISTL-7710-route-preloading-tiered-network-role
pr: 962
ships: 1
merged: 2026-10-28T11:35:46Z
dev_sha: 542c2f255427
capabilities: route-preloading
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 6
files: 15
---

# ISTL-7710 · r2 — [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group

Знімок `work/ISTL-7710/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Anna — спершу фікси (touchstart), повідомлення Anna про незмінені пункти показати після фіксу
- plan gate: touchstart — Passive, поза host (Renderer2.listen { passive: true }; pointerenter/focus лишаються в host)
- review gate: Помилка — Залишити (flag-based-preloading.strategy.ts:202 catchError свідомий, r1)
- ship gate: Anna — Other: додати Jira-коментар-відповідь Анні як у ISTL-7706
- ship gate: Коментар — Опублікувати (Jira comment 37462, відповідь Anna)
- retro gate: Урок ×4 — Прийняти урок (тертя 2 impact How-to-verify · 3 fe-warm first-build edit · 6 QA reply step · 4 e2e-affected -z)
