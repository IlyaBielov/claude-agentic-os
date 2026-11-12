---
key: ISTL-7863
round: r1
title: Pause the platform onboarding drip for new registrants and limit news newsletters to engaged users
origin: 2026-11-06T10:43:22+02:00
archived: 2026-11-06T12:02:17+02:00
branch: feature/ISTL-7863-pause-platform-onboarding-drip-new
pr: 993
ships: 1
merged: 2026-11-06T09:59:29Z
dev_sha: a90e53a544f7
capabilities: —
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 3
files: 11
---

# ISTL-7863 · r1 — Pause the platform onboarding drip for new registrants and limit news newsletters to engaged users

Знімок `work/ISTL-7863/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Обсяг — FE робить лише тоггл «Send registration reminder email» в Admin → Settings → Registration settings поруч із полем затримки; дріп і news — не FE
- merge gate: Стоп — конфлікти з dev лише через реліз 18.29.0 у main (package.json, icon.component.ts, cart-datalayer spec); людина зупинила мерж
- merge gate: Other — розв'язати розумно: package.json версія з main (18.29.0) + залежності dev; icon.component.ts і cart-datalayer spec — dev (вже містять зміни main)
