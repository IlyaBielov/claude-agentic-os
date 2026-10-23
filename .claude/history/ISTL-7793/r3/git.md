---
ticket: ISTL-7793
generated: 2026-10-21T11:53:54Z
repo: ispeedtolead-fe
decision: CONTINUE
branch: feature/ISTL-7793-automatch-active-programs-can-lose
base: origin/main
in_main: no
in_dev: yes
branches: 1
commits: 6
prs: 2
setup: bash .claude/scripts/worktree-setup.sh ISTL-7793
---

# ISTL-7793 — Git-контекст

## Рішення по гілці

- **CONTINUE** — гілка тікета існує і ще НЕ в `main` — правило «одна гілка на тікет»: нові зміни лягають комітами поверх неї (навіть якщо вона вже змержена в `dev`).
- Гілка: `feature/ISTL-7793-automatch-active-programs-can-lose`
- Команда: `bash .claude/scripts/worktree-setup.sh ISTL-7793`

## Гілки тікета

- `origin/feature/ISTL-7793-automatch-active-programs-can-lose` — у `dev`: так · у `main`: ні · 3 коміт(и) поверх `main` · останній 2026-10-14

## Коміти тікета

- `5bd858865` 2026-10-14 · Ilya Bielov · [ISTL-7793] fix(automatch): keep the stored target area when the backend refuses a save · `origin/dev`
- `f247812a2` 2026-10-09 · Ilya Bielov · [ISTL-7793] fix(automatch): remove the saved LeadFeed filters block from Target Area · `origin/dev`
- `6f49bd362` 2026-10-08 · Ilya Bielov · [ISTL-7793] fix(automatch): guard active programs against an empty target area · `origin/dev`

## Пул реквести

- **#917** `MERGED` `feature/ISTL-7793-automatch-active-programs-can-lose` → `dev` · [ISTL-7793] fix(automatch): keep the stored target area when the backend refuses a save · оновлено 2026-10-14 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/917
- **#906** `MERGED` `feature/ISTL-7793-automatch-active-programs-can-lose` → `dev` · [ISTL-7793] fix(automatch): guard active programs against an empty target area · оновлено 2026-10-09 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/906
