---
ticket: ISTL-7699
generated: 2026-10-12T07:20:33Z
repo: ispeedtolead-fe
decision: CONTINUE
branch: feature/ISTL-7699-self-host-fonts
base: origin/main
in_main: no
in_dev: yes
branches: 1
commits: 9
prs: 1
setup: bash .claude/scripts/worktree-setup.sh ISTL-7699
---

# ISTL-7699 — Git-контекст

## Рішення по гілці

- **CONTINUE** — гілка тікета існує і ще НЕ в `main` — правило «одна гілка на тікет»: нові зміни лягають комітами поверх неї (навіть якщо вона вже змержена в `dev`).
- Гілка: `feature/ISTL-7699-self-host-fonts`
- Команда: `bash .claude/scripts/worktree-setup.sh ISTL-7699`

## Гілки тікета

- `origin/feature/ISTL-7699-self-host-fonts` — у `dev`: так · у `main`: ні · 3 коміт(и) поверх `main` · останній 2026-10-05

## Коміти тікета

- `38816606e` 2026-10-06 · Ilya Bielov · [ISTL-7699] feat(fonts): self-host Poppins and Inter, drop Google Fonts and Typekit · `origin/dev`
- `b47c9b4a4` 2026-10-06 · Ilya Bielov · [ISTL-7699] refactor(theme): replace Roboto and Montserrat with Poppins · `origin/dev`
- `fa6c76603` 2026-10-06 · Ilya Bielov · [ISTL-7699] build(fonts): preload the Poppins and Inter 400 faces after every build · `origin/dev`

## Пул реквести

- **#885** `MERGED` `feature/ISTL-7699-self-host-fonts` → `dev` · [ISTL-7699] feat(fonts): self-host Poppins and Inter, drop Google Fonts and Typekit · оновлено 2026-10-07 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/885

▲ Нечіткі збіги пошуку (ключа немає ні в назві, ні в гілці — швидше за все чужі PR-и):
- **#890** `MERGED` `feature/ISTL-7700-third-party-css-out-styles` → `dev` · [ISTL-7700] refactor(styles): move third-party CSS out of the global stylesheet · оновлено 2026-10-07 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/890
