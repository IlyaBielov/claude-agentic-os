---
ticket: ISTL-7787
generated: 2026-10-21T11:53:43Z
repo: ispeedtolead-fe
decision: CONTINUE
branch: feature/ISTL-7787-add-year-built-filter-leadfeed
base: origin/main
in_main: no
in_dev: yes
branches: 1
commits: 6
prs: 3
setup: bash .claude/scripts/worktree-setup.sh ISTL-7787
---

# ISTL-7787 — Git-контекст

## Рішення по гілці

- **CONTINUE** — гілка тікета існує і ще НЕ в `main` — правило «одна гілка на тікет»: нові зміни лягають комітами поверх неї (навіть якщо вона вже змержена в `dev`).
- Гілка: `feature/ISTL-7787-add-year-built-filter-leadfeed`
- Команда: `bash .claude/scripts/worktree-setup.sh ISTL-7787`

## Гілки тікета

- `origin/feature/ISTL-7787-add-year-built-filter-leadfeed` — у `dev`: так · у `main`: ні · 3 коміт(и) поверх `main` · останній 2026-10-16

## Коміти тікета

- `a545248b4` 2026-10-16 · Ilya Bielov · [ISTL-7787] test(search-filters): guard the Year built clamp at the edges and the one-side clear · `origin/dev`
- `267fd697f` 2026-10-14 · Ilya Bielov · [ISTL-7787] fix(search-filters): type years key by key and keep edge buckets in the Year built filter · `origin/dev`
- `f09c3d6f5` 2026-10-09 · Ilya Bielov · [ISTL-7787] feat(search-filters): add Year built range filter to LeadFeed · `origin/dev`

## Пул реквести

- **#936** `MERGED` `feature/ISTL-7787-add-year-built-filter-leadfeed` → `dev` · [ISTL-7787] test(search-filters): guard the Year built clamp at the edges (follow-up) · оновлено 2026-10-19 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/936
- **#918** `MERGED` `feature/ISTL-7787-add-year-built-filter-leadfeed` → `dev` · [ISTL-7787] fix(search-filters): type years key by key and keep edge buckets in the Year built filter · оновлено 2026-10-14 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/918
- **#909** `MERGED` `feature/ISTL-7787-add-year-built-filter-leadfeed` → `dev` · [ISTL-7787] feat(search-filters): add Year built range filter to LeadFeed · оновлено 2026-10-09 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/909
  - 💬 Dmitrovich2022 COMMENTED 2026-10-09 — «Проблеми 🔴 Рік не можна надрукувати в Min/Max [filters-range.component.ts:500-516](vscode-webview://1bg09mal9580nc0g1qn1»
