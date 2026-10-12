---
key: ISTL-7787
round: r1
title: Add Year built filter to Leadfeed filters
origin: 2026-10-09T10:29:15+03:00
archived: 2026-10-09T14:16:13+03:00
branch: feature/ISTL-7787-add-year-built-filter-leadfeed
pr: 909
ships: 1
merged: 2026-10-09T14:13:27+03:00
dev_sha: cba8ff357
capabilities: search-filters
implement_rounds: 3
verify_runs: 3
verify_fails: 0
review_rounds: 3
gate_notes: 17
files: 13
---

# ISTL-7787 · r1 — Add Year built filter to Leadfeed filters

Знімок `work/ISTL-7787/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Бекенд — Чекати на бек (FE не читає year повз filter:false; BE-ask filter:true, re-gate)
- plan gate: BE-ask — Пізніше, у FE-Impact
- certify gate: Сценарій — Як Years of ownership (scenario reworded: Min 1900 alone = null)
- implement gate: Чіп — Лишити (raw-chip edge tokens named; recorded in plan.md)
- implement gate: Специ — Зміна правильна — прийняти (prettier only, 3 files accepted)
- review gate: a11y — Виправити в цьому раунді
- review gate: Гігієна — Лишити
- review gate: Виправити → /dev-implement — 1 blocking + 1 a11y (fix-list round 1)
- implement gate: Скоуп — Лишити (shared-slider untouched-side fix covers all bucket sliders)
- review gate: Спек a11y — Лишити
- ship gate: Спек — Оновити ts у спеку
- ship gate: Виправити → /dev-implement — full suite red (sidebar-menu ICONS_TS literal), fix-list round 2
- implement gate: sidebar-menu spec CHANGED accepted — the exact hunk the user picked at the ship gate («Оновити ts у спеку»)
- ship gate: Далі → /dev-impact
- report-back gate: Далі → /dev-merge
- merge gate: Розв'язання — Прийняти (--resolve x3: filters-more.component.ts, filters-more.component.spec.ts, search-filters.utils.spec.ts — union of both sides)
- merge gate: Далі → /dev-spec-sync
