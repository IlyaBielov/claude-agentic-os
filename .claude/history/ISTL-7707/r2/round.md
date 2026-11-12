---
key: ISTL-7707
round: r2
title: [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif
origin: 2026-10-27T10:01:19+02:00
archived: 2026-11-04T09:35:58+02:00
branch: feature/ISTL-7707-images-assets-delete-unused-40
pr: —
ships: 0
merged: —
dev_sha: —
capabilities: —
implement_rounds: 0
verify_runs: 0
verify_fails: 0
review_rounds: 0
gate_notes: 4
files: 5
---

# ISTL-7707 · r2 — [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif

Знімок `work/ISTL-7707/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Деплой — Спитати DevOps (власник deploy-s3 / action.yml.tftpl, --delete для D-DEPLOY-1)
- research gate: Далі — Розібрати повернення → /dev-retro ISTL-7707 --return
- retro gate: retro-2 · mixed · уроки L-082
- close gate: Закриття — Закрити (Jira Done; D-DEPLOY-1 у DevOps)
