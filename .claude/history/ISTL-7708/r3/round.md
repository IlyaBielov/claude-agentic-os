---
key: ISTL-7708
round: r3
title: [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule
origin: 2026-10-14T11:03:03+03:00
archived: 2026-10-26T10:06:59+02:00
branch: feature/ISTL-7708-one-icon-system-single-sprite
pr: 941
ships: 3
merged: 2026-10-26T07:51:46Z
dev_sha: ca20404b4257
capabilities: fonts, icon-system
implement_rounds: 9
verify_runs: 10
verify_fails: 4
review_rounds: 8
gate_notes: 49
files: 18
---

# ISTL-7708 · r3 — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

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
- research gate: settled — FontAwesome incl *-old (research gate 2026-10-20)
- research gate: settled — Lint warn (research gate 2026-10-20)
- research gate: settled — AC2 norm 180 KB stays (plan gate 2026-10-20)
- research gate: decided — FA glyph with no Lucide analog → its FA path as a sprite symbol (look unchanged)
- research gate: Скоуп — крок 3 окремо (mat-icon → app-icon, прибрати Material Icons link)
- plan gate: Підписки — Перенести в спрайт (SUBSCRIPTION_TYPE_ICONS → 4 символи, step 16a, scenario + unit row AC6 · user)
- ship gate: Other — перед комітом: що змінили і як протестувати руками, з лінками на сторінки (Push + PR → dev picked, held until the commit is re-asked)
- Далі gate: Поки що зупинитися — чекаємо апрув Dmytro на PR #941 · NEXT: /dev-merge ISTL-7708
- merge gate: Провайдер — Dev + 5 іконок (--resolve provider.component.html)
- merge gate: Спрайт — Об'єднати (--resolve icons.svg: dev + 8 − visibility = 400)
- merge gate: check-icons — Обидві зміни (--resolve check-icons.mjs)
- merge gate: Upsale — Шлях dev + Icon (--resolve upsale-edit.module.ts)
- merge gate: Селект — Видалити (--rm user-selections-select.component.html)
- merge gate: Мерж — Розв'язати разом → --verify
- retro gate: Урок — Прийняти урок — lib-css-lost.mjs (planner.md, 7 blockers)
- retro gate: Урок — Прийняти урок — ac-status --howto у гейті коміту (dev-push)
- retro gate: Урок — Прийняти урок — fix-scope REPRO-REWRITTEN
- retro gate: Урок — Прийняти урок — history archive --rotate
- retro gate: retro-3 · ours · уроки L-060 L-061 L-062 L-063
