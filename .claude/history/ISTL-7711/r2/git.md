---
ticket: ISTL-7711
generated: 2026-10-20T06:46:44Z
repo: ispeedtolead-fe
decision: CONTINUE
branch: feature/ISTL-7711-dead-code-dependencies-unreachable-files
base: origin/main
in_main: no
in_dev: yes
branches: 1
commits: 6
prs: 1
setup: bash .claude/scripts/worktree-setup.sh ISTL-7711
---

# ISTL-7711 — Git-контекст

## Рішення по гілці

- **CONTINUE** — гілка тікета існує і ще НЕ в `main` — правило «одна гілка на тікет»: нові зміни лягають комітами поверх неї (навіть якщо вона вже змержена в `dev`).
- Гілка: `feature/ISTL-7711-dead-code-dependencies-unreachable-files`
- Команда: `bash .claude/scripts/worktree-setup.sh ISTL-7711`

## Гілки тікета

- `origin/feature/ISTL-7711-dead-code-dependencies-unreachable-files` — у `dev`: так · у `main`: ні · 3 коміт(и) поверх `main` · останній 2026-10-19

## Коміти тікета

- `40a2d6f47` 2026-10-19 · Ilya Bielov · [ISTL-7711] refactor(cleanup): delete unused services, interfaces and helper classes · `origin/dev`
- `643332b76` 2026-10-19 · Ilya Bielov · [ISTL-7711] refactor(coupon-club): remove the unused micro-survey widget · `origin/dev`
- `984b3c1bf` 2026-10-19 · Ilya Bielov · [ISTL-7711] refactor(cleanup): delete unreachable components, pipes and UI blocks · `origin/dev`

## Пул реквести

- **#937** `MERGED` `feature/ISTL-7711-dead-code-dependencies-unreachable-files` → `dev` · [ISTL-7711] refactor(cleanup): delete dead code and unreachable files · оновлено 2026-10-19 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/937

▲ Нечіткі збіги пошуку (ключа немає ні в назві, ні в гілці — швидше за все чужі PR-и):
- **#884** `MERGED` `feature/ISTL-7698-index-html-cleanup-dead-scripts` → `dev` · [ISTL-7698] index.html cleanup: dead scripts out, third-party scripts on demand · оновлено 2026-10-05 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/884
