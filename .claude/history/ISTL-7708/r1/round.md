---
key: ISTL-7708
round: r1
title: [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule
origin: 2026-10-14T11:03:03+03:00
archived: 2026-10-20T09:58:21+03:00
branch: feature/ISTL-7708-one-icon-system-single-sprite
pr: 922
ships: 1
merged: 2026-10-19T15:33:50Z
dev_sha: d107e3889f0a
capabilities: icon-system, sidebar-support-menu
implement_rounds: 4
verify_runs: 5
verify_fails: 1
review_rounds: 3
gate_notes: 14
files: 14
---

# ISTL-7708 · r1 — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

Знімок `work/ISTL-7708/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- implement gate: Спек — Переписати через setInput (file-binding scenario: AOT test build makes the [file] host uncompilable; assert NG0303 on componentRef.setInput)
- verify gate: Red-proof — Довести і PERF-01
- review gate: Other — e2e тести поки що не заливати (no commit/push in e2e-tests at /dev-push)
- review gate: Виправити → /dev-implement — both non-blocking findings (check-icons TS config names, stale cache-trap comment)
- review gate: Виправити → /dev-implement — check-icons component exemption (sidebar.component.ts); round 2 was the last review round
- ship gate: Other — PR reviewer Dmitrovich2022 (Dmytro Ovcharenko)
- ship gate: Other — e2e тести не заливаємо (reminder on the check-icons.mjs question; re-presented)
- merge gate: conflicts — Розв'язати разом (take-feature icon.component.ts + sidebar-menu spec; rm 5 dev-deleted templates + filters-more/menu-icons.svg; icons.svg = feature sprite + 30 dev symbols; drop file= in dev consumers; delete call-summary/provider-level sprites)
- merge gate: fixes folded — ask again (icons.svg +27 dev symbols, 4 clash renames, -2 orphaned; file= dropped in 12 dev files; 2 dev sprites deleted; check-icons skips .spec.ts; merged tree GREEN 2309 tests; sprite 196,413 B > AC2 184,320)
- merge gate: Розмір — прийняти 196 КБ (AC2 over by dev's new icons)
- research gate: Скоуп — крок 2 окремо (app-svg-icons → app-icon)
- research gate: FontAwesome — прибрати FA повністю, *-old картку теж на app-icon (крок 5, пізніший раунд)
- research gate: Lint — warn
- spec-sync gate: e2e — лишити локально, id UI-LEADFEED-PAGE-01/PERF-01/PERF-02 відкинути зі Spec map
