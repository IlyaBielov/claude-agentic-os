---
key: ISTL-7708
round: r2
title: [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule
origin: 2026-10-14T11:03:03+03:00
archived: 2026-10-20T15:06:57+03:00
branch: feature/ISTL-7708-one-icon-system-single-sprite
pr: 938
ships: 2
merged: 2026-10-20T11:29:52Z
dev_sha: cef3e326c467
capabilities: icon-system
implement_rounds: 6
verify_runs: 7
verify_fails: 2
review_rounds: 5
gate_notes: 30
files: 16
---

# ISTL-7708 · r2 — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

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
- plan gate: lead-detail — усі 51 символ lead-* (33 + 18 premium)
- plan gate: premium-welcome — видалити папку, як на dev
- plan gate: e2e id — UI-LEADFEED-PAGE-NN
- plan gate: AC2 — лишити 180 КБ, відхилення в FE-Impact
- implement gate: Повторити
- review gate: Спрайт — Відхилення, не фікс (AC2 → later, числа у FE-Impact)
- review gate: #undefined — Виправити тут
- review gate: spec-tamper — Прийняти (PROVES-DEPENDENCY lead-detail.component.spec.ts: map absent on main)
- review gate: Виправити
- review gate: unit-red — Дописати 2 сценарії (scenarios.md: «Filter field without an icon…», «Service without an icon…» under AC5 · user; notice scenario wording fixed); ac 5 PASS on 4 specs; red-proof --regression has no base for r2+ — evidence: prove-new comping red on an assertion at fix time (base dc1ce734)
- ship gate: dev — Так, на /dev-merge (leads-list.component.scss, icons.svg)
- ship gate: e2e — Лишити локально
- merge gate: conflicts — Розв'язати разом (icons.svg = dev 330 + feature 63 = 393 symbols, 265 346 B; leads-list.component.scss — drop both the app-svg-icons and the share-block rules)
- merge gate: fixes folded — ask again (leads-filters.component.spec.ts fake + getLeadSourceLabels, dev drift; rebuilt on dev 252ffa4c7; merged tree GREEN 2437 tests, check-icons clean)
- retro gate: retro-2 · ours · уроки L-040 L-041 L-042 (e2e.sh doctor dead-login + history archive --rotate — named, not offered)
- spec-sync gate: e2e — settled (r1 answer: local only, ids dropped) — comping rows routed verify, guest row 🟤
