---
key: ISTL-7858
round: r1
title: [AutoMatch] Show admin custom Lead price in setup and lock Lead price field
origin: 2026-10-23T10:38:28+03:00
archived: 2026-10-23T13:04:35+03:00
branch: feature/ISTL-7858-show-admin-custom-lead-price
pr: 951
ships: 1
merged: 2026-10-23T09:43:07Z
dev_sha: 782d2029ca65
capabilities: automatch-setup-wizard
implement_rounds: 2
verify_runs: 2
verify_fails: 1
review_rounds: 2
gate_notes: 10
files: 16
---

# ISTL-7858 · r1 — [AutoMatch] Show admin custom Lead price in setup and lock Lead price field

Знімок `work/ISTL-7858/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Підказка — Other — запитати BA, чи прибирати «Raise your lead price…» з підказки пріоритету для заблокованої ціни
- plan gate: Бекенд — Написати BE (поза FE-тікетом, FE не чекає)
- plan gate: План — Поки що зупинитися
- plan gate: Бекенд — Other — не писати BE; дірку custom_price/use_custom_price у PATCH не-адміна описати у FE-Impact (/dev-push)
- plan gate: Підказка — Natalia Dirieieva (Slack 11:15): «прибираємо зовсім» → речення «Raise your lead price…» прибрати з тултіпа для всіх; допише коментом у тікет
- implement gate: Other — без Font Awesome у новому коді, лише app-icon (SVG-спрайт)
- ship gate: Конфлікти — У мерж-коміті (/dev-merge)
- ship gate: e2e — Не пушити
- merge gate: Мерж — Розв'язати разом (обидва боки: ISTL-7824 + замок; тести обох)
- merge gate: fixes folded — ask again
