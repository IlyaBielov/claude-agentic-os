---
key: ISTL-7793
round: r1
title: AutoMatch: active programs can lose their target area and look "Cancelled"
origin: 2026-10-08T13:47:51+03:00
archived: 2026-10-09T14:53:37+03:00
branch: feature/ISTL-7793-automatch-active-programs-can-lose
pr: 906
ships: 2
merged: 2026-10-09T14:49:35+03:00
dev_sha: c7e5de36e
capabilities: automatch-pause-resume, automatch-setup-wizard
implement_rounds: 4
verify_runs: 4
verify_fails: 1
review_rounds: 3
gate_notes: 19
files: 12
---

# ISTL-7793 · r1 — AutoMatch: active programs can lose their target area and look "Cancelled"

Знімок `work/ISTL-7793/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Статус — Чекати ISTL-7791
- research gate: Кнопка — Крок Target Area
- research gate: Дизайн — Наявний стиль
- plan gate: Статус — A — перед бюджетом
- plan gate: Скоуп — Лишити поза скоупом
- plan gate: Фільтри — Увімкнути список
- implement gate: Стор — Прийняти (methods in the last withMethods block: signalStore max 16 features)
- verify gate: Контракт — PUT → PATCH у scenarios.md; два capability — на /dev-spec-sync
- review gate: Виправити — блокуюча (фокус чіпів) + розсинхрон вибору; Pause прийнято й записано; counties as any відкинуто
- implement gate: Колір — Замінити на токен var(--text-main-900)
- verify gate: Тест — Прийняти зміну last county unchecked + новий тест Refused change
- implement gate: Скоуп — Лишити спільний чекбокс; смоук джерел/параметрів на Verify
- ship gate: E2E — Шипити, червоні не наші (choose-lead-select flaky rotation, coupon-club-landing 1px)
- report-back gate: BE — Додати BE-1 (BE validation: active program without usable geo)
- plan gate: Скоуп — Прибрати все (Dmytro 2026-10-09: saved-filters block must not exist; remove markup, userFilters loader, onFilterClick, parseSavedFilterGeo, styles; AC3 dropped; ticket being rewritten)
- implement gate: Гілка — Без ребейзу (origin/main +4 CI-only commits, no overlap; PR #906 kept without force-push)
- implement gate: Спеки — Прийняти видалення (3 approved removals, plan steps 4/7/8)
- verify gate: Тести — Переписати тести (guard e2e made independent of #6 county count; data drift 1→3 counties)
- merge gate: Розв'язати разом — --resolve auto-match-list.store.ts = dev side + AutoMatchEditStep import + step type
