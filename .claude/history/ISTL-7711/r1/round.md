---
key: ISTL-7711
round: r1
title: [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code
origin: 2026-10-15T12:16:10+03:00
archived: 2026-10-19T16:46:40+03:00
branch: feature/ISTL-7711-dead-code-dependencies-unreachable-files
pr: 937
ships: 1
merged: 2026-10-19T13:28:32Z
dev_sha: c40ab8d46e06
capabilities: coupon-club-landing, dependency-hygiene, search-filters
implement_rounds: 2
verify_runs: 4
verify_fails: 0
review_rounds: 2
gate_notes: 16
files: 15
---

# ISTL-7711 · r1 — [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code

Знімок `work/ISTL-7711/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- implement gate: Спек — Зміна правильна — прийняти (DELETED micro-survey-widget.component.spec.ts, plan step 5)
- implement gate: Сирота — Прибрати зараз (signup.component.ts: orphan @HostListener mouseleave + exitIntentShown + EXIT_INTENT_SESSION_KEY; plan step 4 amended)
- verify gate: Чанк — Зняти зараз (build у worktree, назвати чанк firebase/messaging + розмір)
- verify gate: Тулчейн — Прогнати зараз (npm ci --force + npm run build:prod у worktree)
- verify gate: Вручну — Прийняти (issue-create з FE-моками; subscription2/premium2 → /autobuy-coupon-club, /premium/:id)
- verify gate: Husky — Прийняти як середовище (npm ci rc=1 only on prepare: husky EACCES .husky/_/h; deps + patch OK, build:prod rc=0)
- review gate: Виправити → /dev-implement — picked without notes; asking which 🟡 go into fix round 1
- review gate: Фікс — Невживані інжекції signup + Дубль-it у спеку → fix-list round 1 (2 items)
- review gate: Прийняти — push cancelled by the user (manual local test first); /dev-push not launched
- ship gate: Тільки коміт, без push — 3 commits 9b6f2f898..60a87a6a0, push waits
- ship gate: Push і PR — reviewer Dmitrovich2022 (user)
- ship gate: Rebase — rebase onto origin/main c0afbdb91 approved (user)
- ship gate: Далі — Поки що зупинитися; NEXT: /dev-merge ISTL-7711 after Dmytro's review
- merge gate: conflicts — --take-feature subscription2-edit-summary.component.html (user)
- merge gate: red tree (take-feature) — rebuild with --take-dev src/app/pages/subscription2/subscription2-edit/subscription2-edit-summary/subscription2-edit-summary.component.html (user)
- retro gate: retro-1 · session · уроки L-029 L-030 L-031 (applied); freshness.sh lesson not asked
