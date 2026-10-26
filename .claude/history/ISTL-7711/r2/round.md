---
key: ISTL-7711
round: r2
title: [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code
origin: 2026-10-20T09:46:38+03:00
archived: 2026-10-26T10:51:36+02:00
branch: feature/ISTL-7711-dead-code-dependencies-unreachable-files
pr: 953
ships: 2
merged: 2026-10-26T08:29:03Z
dev_sha: 9b402006f990
capabilities: dependency-hygiene
implement_rounds: 6
verify_runs: 6
verify_fails: 3
review_rounds: 6
gate_notes: 48
files: 17
---

# ISTL-7711 · r2 — [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code

Знімок `work/ISTL-7711/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: bookmarks — /bookmarks-leads не чіпати, спитати продукт
- research gate: subs-cards — знайти автора через git log, спитати; код не чіпати
- research gate: Тулінг — eslint 10 і vitest 5 беремо в раунд 2
- research gate: Обсяг — усі кроки 3–7 на тій самій гілці, один PR → dev
- plan gate: bookmarks — надіслати PM питання + Datadog RUM; маршрут не чіпаємо, AC3 later
- plan gate: subs-cards — спитати Dmytro про PRDT-49 (блоку на dev немає)
- plan gate: Angular — ng update 22.2 окремим комітом
- plan gate: prettier — prettier-eslint@17 окремим комітом
- plan gate: vitest — лише якщо peer пускає, інакше deferred
- plan gate: FCM — Ilya відправляє test message на verify (артефакт змінено)
- plan gate: PR — один PR, як вирішено на Research
- plan gate: overrides — лише записати, AC5 може лишитись відкритим (артефакт змінено)
- implement gate: Повторити → /dev-implement
- implement gate: Повторити → /dev-implement
- implement gate: Повторити → /dev-implement (без AC2, foundation off)
- review gate: Бандл — знайти джерело (stats.json, атрибуція по пакетах)
- review gate: Audit — поріг на фінальному дереві (after-step7 8/1); сценарій переписано
- review gate: FLOW-06 — спробувати ще (headed/persistent context) у наступному раунді verify
- review gate: блокер spec-delta — MODIFIED «Unreachable code is absent» додано в scenarios.md
- review gate: Виправити
- review gate: Бандл — прийняти ріст за умови атрибуції; сценарії AC9 переписано
- review gate: FLOW-06 — лишити з channel chrome, в e2e-PR назвати вимогу
- review gate: Виправити
- review gate: compare.md — Then AC9 → attribution.md (сценарій переписано)
- review gate: Other — idb: «Я взагалі не розумію що це таке» (пояснити, спитати знову)
- review gate: Other — FCM: «Що це таке?» (пояснити, спитати знову)
- review gate: idb — прибрати дублі (overrides idb), перевірити пуші заново
- review gate: FCM — QA на testing-1; рядок доставки 🟤 SKIPPED (precondition)
- review gate: Виправити
- review gate: Міграції — запустити зараз (ng update --migrate-only), окремим комітом
- review gate: Інжекції — лишити (згадати в FE-IMPACT)
- review gate: Спек — прийняти (spec-tamper accept leads-filters.component.spec.ts)
- review gate: Виправити
- ship gate: Групування — Обговорити (питання: що таке overrides idb)
- ship gate: Докази — Довести
- ship gate: dev — Поки що зупинитися; нічого не закомічено
- ship gate: Докази — Комітити з причиною: audit-числа зняті (audit/*.json), ★ AC5 = їх запис у FE-IMPACT на кроці 8 цього ж push
- ship gate: Далі — Поки що зупинитися; чекаємо рев'ю PR #943, далі /dev-merge
- merge gate: Розв'язати разом — package.json: firebase ^12.19.0 (feature), без hammerjs (dev ISTL-7702); lock регенерується
- report-back gate: FE-Impact — Додати й оновити (AC5 рядок re-check 2026-10-26, той самий lock: high 5 / critical 1 / total 68)
- merge gate: Виправити в merge-коміті — spec auto-match-subscription-sources: точна назва чекбокса SMS
- merge gate: fixes folded — ask again
- merge gate: Далі — Поки що зупинитися; чекаємо Сергія (/bookmarks-leads), далі /dev-close
- merge gate: Лінт dev — Полагодити в 7711 (dev lint red since 5c87ca76d: eslint 10/prettier 3.9 bump, 52 errors; fix-list round 6 = 24 shared files, 11 dev-only → re-merge commit)
- ship gate: e2e — Не пушити (PR тестів на /dev-close)
- merge gate: 11 dev-only lint files fixed in the merge worktree (agent) — fold with --verify --continue
- merge gate: fixes folded — ask again
- retro gate: retro-2 · ours · уроки L-068 (applied, untested — lib/lint-tools.sh untracked), L-069, L-070
