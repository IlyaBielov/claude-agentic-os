---
key: ISTL-7691
round: r1
title: Implement new filter Design to other user pages
origin: 2026-10-08T16:59:47+03:00
archived: 2026-10-09T14:07:50+03:00
branch: feature/ISTL-7691-implement-new-filter-design-other
pr: 908
ships: 1
merged: 2026-10-09T13:00:58+03:00
dev_sha: c9c82082c
capabilities: search-filters
implement_rounds: 3
verify_runs: 3
verify_fails: 1
review_rounds: 2
gate_notes: 17
files: 13
---

# ISTL-7691 · r1 — Implement new filter Design to other user pages

Знімок `work/ISTL-7691/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- workspace gate: Other — URL-синхронізацію фільтрів перетестити й виправити в корені, без костилів
- implement gate: Спек — прибрати Rate comment зі store spec (AC10); правку внесено, 249/249 зелені
- implement gate: Механізм — лишити порівняння URL-проєкцій замість результату стору
- implement gate: Скоуп — лишити без другої умови пропуску в handleRoute
- verify gate: Скоуп — Лишити читання (My leads still owns its URL: only host-owned keys in the URL)
- implement gate: Спек — Зміна правильна — прийняти (store spec prettier reflow :980)
- verify gate: Тест — Лишити тест (My leads still owns its URL catches foreign keys, not a re-enabled orders sync)
- review gate: Finding — Виправити (first mount URL write adds a history entry on auto-match/issues/lead-hub)
- review gate: Старі баги — Відкинути (leads/orders admin deep-link keys; zips dialog h4 title)
- review gate: Виправити → /dev-implement — 2 blocking (pinned-bar replaceState vs followUrl; MODIFIED blocks drop living scenarios) + back-trap
- implement gate: Спек — Оголосити REMOVED (The four existing schemas are unchanged; Lead Hub SHALL now names leads and orders only)
- implement gate: Скоуп — Лишити (mount-sync replaceUrl on /leads too)
- verify gate: Стрибок — Прийняти пояснення (lead-hub pinned edit unpins: list collapses on reload, not the URL write)
- report-back gate: BE — Додати BE-1 (re-asked: BE comment shows non-admin filters on own programs are intentional)
- merge gate: Підхід — Router + scroll manual (router.navigate with scroll manual; lead-hub moves to navigateQuery/closeEditorQuery)
- merge gate: Розв'язати разом (--resolve) — building resolution files
- merge gate: Виправити в merge-коміті — drift: drop appliedFromDraft in hydrate, filterChoiceApplied → filterChoiceSelected in spec
