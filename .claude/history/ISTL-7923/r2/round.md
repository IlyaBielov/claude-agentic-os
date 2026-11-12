---
key: ISTL-7923
round: r2
title: Add the lead list and amount due to the cart and checkout events (for abandoned-cart emails)
origin: 2026-11-03T10:10:57+02:00
archived: 2026-11-06T10:41:58+02:00
branch: feature/ISTL-7923-add-lead-list-amount-due
pr: —
ships: 0
merged: —
dev_sha: —
capabilities: —
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 10
files: 12
---

# ISTL-7923 · r2 — Add the lead list and amount due to the cart and checkout events (for abandoned-cart emails)

Знімок `work/ISTL-7923/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: 7816 — Спершу спитати Nane (add-on події без amount_due і полів картки)
- research gate: Далі — Поки що зупинитися (чекаємо на Nane)
- research gate: Дослідження — Поки що зупинитися; відповідь Nane надіслати без «Привет»
- plan gate: cart_leads — 8 полів (Nane)
- plan gate: Add-on ціна — Як дасть кошик
- plan gate: Статус — Після рев'ю (рішення і перехід у FE-Impact на Push)
- review gate: Рев'ю — WARP увімкнув
- review gate: Рев'ю — WARP зареєстровано
- ship gate: Статус — Перевести
- ship gate: Далі — Чекати QA · NEXT: повернення QA → /dev-retro ISTL-7923 --return; прийнято → /dev-close ISTL-7923
