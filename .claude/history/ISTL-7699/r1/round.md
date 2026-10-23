---
key: ISTL-7699
round: r1
title: [Refactor&Optimization] Self-host fonts: drop Roboto/Montserrat, serve Poppins/Inter locally, make Typekit non-blocking
origin: 2026-10-12T10:20:29+03:00
archived: 2026-10-12T12:52:08+03:00
branch: feature/ISTL-7699-self-host-fonts
pr: 914
ships: 1
merged: 2026-10-12T12:50:16+03:00
dev_sha: 836dc4c2c
capabilities: fonts
implement_rounds: 3
verify_runs: 3
verify_fails: 0
review_rounds: 2
gate_notes: 5
files: 13
---

# ISTL-7699 · r1 — [Refactor&Optimization] Self-host fonts: drop Roboto/Montserrat, serve Poppins/Inter locally, make Typekit non-blocking

Знімок `work/ISTL-7699/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Other — CORS: питання, що таке системний шрифт (наш чи Stripe)
- implement gate: Переписати спеки — фейкові @font-face правила з повним style замість jsdom <style>; асерти ті самі
- verify gate: Тести — Лишити ручними (e2e env/hooks відсутні); R4 лишити пропущеним; доказ через HTTPS-аліас прийнято
- review gate: Виправити → /dev-implement — дедуп шрифтів у stripeFontSources; сценарій «No Google Fonts URL» уточнено (--exclude='*.spec.ts')
- verify gate: Доказ — Перехопити payload (прямий доказ дедупу, launch не виконано)
