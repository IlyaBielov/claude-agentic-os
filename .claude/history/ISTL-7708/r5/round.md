---
key: ISTL-7708
round: r5
title: [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule
origin: 2026-10-14T11:03:03+03:00
archived: 2026-10-27T10:22:50+02:00
branch: feature/ISTL-7708-one-icon-system-single-sprite
pr: 958
ships: 5
merged: 2026-10-27T08:05:16Z
dev_sha: b6804d0a6153
capabilities: icon-system
implement_rounds: 15
verify_runs: 18
verify_fails: 7
review_rounds: 16
gate_notes: 74
files: 53
---

# ISTL-7708 · r5 — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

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
- plan gate: Лапки — Ті самі лапки без шрифту (CSS mask quote-left, 3 places)
- plan gate: Підписки — Видалити мертве поле (SubscriptionsService.description + .subscription-description rule)
- plan gate: AC11 — Відкласти до кроку 5 (this round records numbers only)
- plan gate: Заливка — Додати заливні варіанти (filled check-circle/eye/question-circle/clock)
- review gate: Виправити
- review gate: e2e-тести — Напиши нові тести (no recovery of the deleted ones)
- review gate: Лапки — Лишити як є (FA6 quote-left mask)
- ship gate: e2e — Не пушити
- Далі gate: Поки що зупинитися — чекаємо апрув Dmytro на PR #956 · NEXT: /dev-merge ISTL-7708 (13 dev conflicts → merge commit)
- merge gate: 13 conflicts resolved + 2 fixes folded (prettier, leads-filters stub) — ask again
- plan gate: AC2 — спитати Дмитра про нову норму під виміряне merged tree (напр. ≤ 290 КБ); до відповіді — svgo + відхилення з топ-30
- plan gate: AC11 — виконано за зведеною таблицею (svg-icons −191 КБ, FA −68 КБ на першому завантаженні; три чанки іконок не тримали)
- plan gate: ISTL-7715 — спитати Дмитра, чи можна мержити крок 5 першим; implement іде, мерж лише після відповіді
- plan gate: AC13 — ручний прохід ~40 admin-екранів приймається як доказ, якщо autotest+admin@ не логіниться; PAGE-05 лишається на e2e-гілці
- implement gate: Повторити — user allows svgo (runs npx -y svgo@3 --version to cache it)
- implement gate: Лінт як у CI — fe-check changed_files limited to src/** (CI ng lint scope); maintenance.html prettier noise to be reverted, 2 plan edits kept
- review gate: Виправити
- ship gate: Так, комітити · Тільки коміт, без push · e2e Не пушити — push waits on Dmytro
- ship gate: Рев'ю — Спершу рев'ю (maintenance.html reflowed by husky prettier after the review); Push і PR — Не пушити; e2e — Не пушити
- ship gate: Рев'ю → /dev-review
- ship gate: Push і PR — Не пушити; e2e — Не пушити (commits stay local)
- plan gate: Конвенція — README.md § Icons (OQ 5)
- ship gate: e2e — Не пушити
- merge gate: Конфлікти — Так, як нижче
- retro gate: retro-5 · ours · уроки L-083 L-084 L-085 L-086 L-087
