---
key: ISTL-7787
round: r2
title: Add Year built filter to Leadfeed filters
origin: 2026-10-16T14:14:02+03:00
archived: 2026-10-19T12:19:20+03:00
branch: feature/ISTL-7787-add-year-built-filter-leadfeed
pr: 936
ships: 1
merged: 2026-10-19T08:04:43Z
dev_sha: a8157aa90e21
capabilities: search-filters
implement_rounds: 2
verify_runs: 2
verify_fails: 0
review_rounds: 2
gate_notes: 19
files: 16
---

# ISTL-7787 · r2 — Add Year built filter to Leadfeed filters

Знімок `work/ISTL-7787/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- workspace gate: BE — Підтягнути (--sync): be-sync ff BE 13 + mono 1 commits, :3000 reloaded and answering
- plan gate: Міграція — Other: замокати для тесту, Vladimir'у написати про --apply на dev після задачі
- plan gate: Лічильник — Other: Dmytro навпаки залив наш тікет у свій ISTL-7681
- plan gate: Межа 2000 — Обговорити
- plan gate: Засів — SKIPPED через середовище
- plan gate: Межа 2000 — Спитати Natalia (amendment in plan.md, scenarios unchanged)
- plan gate: Перевірка — HEAD + ручна на DEV
- implement gate: Дошка AC — Лишити, як у плані: AC2/AC3 ✗ = scenario-name artifact on reused #918 specs, suite 1140/1140 green
- review gate: Виправити → /dev-implement — fix-list round 1: in-place clamp not pinned in the guard spec
- verify gate: e2e — Зупинити прогін: run own (21 specs importing edited POs, additive changes only) stopped by the user; full run is QA CI on stage
- ship gate: Ключ — Прибрати (search-filters.utils.spec.ts:392 comment)
- ship gate: Докази — Other: А запитання для Наталії?
- ship gate: Коміт — Змінити повідомлення (no text given)
- ship gate: Push і PR — Other: Запитання для Наталі
- ship gate: Наталія — Чекати відповіді (user: покажи месседж і поки нічого не пуш)
- ship gate: Докази — Комітити з причиною: UI-LEADFEED-FILTER-04 covers the AC3 round trip and passed 3/3 on this tree; the verify row was named before authoring
- ship gate: Push і PR — Тільки коміт, без push
- ship gate: Other — user 2026-10-19: Natalia answered (variant 1, keep the lower-bucket boundary); no Jira comment, put the boundary note into the FE-Impact file; push, PR, merge to dev and finish the ticket
- retro gate: retro-3 · ours · уроки L-026 L-027 L-028
