---
key: ISTL-7793
round: r3
title: AutoMatch: active programs can lose their target area and look "Cancelled"
origin: 2026-10-21T14:53:49+03:00
archived: 2026-10-22T11:02:52+03:00
branch: feature/ISTL-7793-automatch-active-programs-can-lose
pr: 947
ships: 1
merged: 2026-10-21T15:53:48Z
dev_sha: 8a03dd0a7d39
capabilities: automatch-pause-resume, automatch-setup-wizard
implement_rounds: 5
verify_runs: 5
verify_fails: 4
review_rounds: 5
gate_notes: 11
files: 16
---

# ISTL-7793 · r3 — AutoMatch: active programs can lose their target area and look "Cancelled"

Знімок `work/ISTL-7793/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Адмін-тогл — Помилка й відкат тогла (після 400 модалка показує помилку, лоадер знімається, тогл повертається; зміна режиму без geo — без змін)
- plan gate: Перегляд — Беремо (subscription2-view: лише придатні states/zips)
- plan gate: Зведення — Ховаємо (секція 02 не відкривається для лише пробільних ZIP)
- review gate: Виправити
- ship gate: Конфлікт — У merge-коміті
- ship gate: e2e — Не пушити
- ship gate: Далі — Мерж у dev → /dev-merge
- merge gate: Компонент — Обидва разом; Спек — Усі тести разом; Мерж — Розв'язати разом
- merge gate: Далі — Ретро → /dev-retro
- retro gate: retro-2 · session · уроки L-043 L-044 L-045
- close: gate: Закриття — Закрити (spec застосовано, PR тестів — пізніше)
