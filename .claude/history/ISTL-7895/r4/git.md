---
ticket: ISTL-7895
generated: 2026-11-04T07:29:39Z
repo: ispeedtolead-fe
decision: CONTINUE
branch: feature/ISTL-7895-warm-transfer-v1-ai-calls
base: origin/main
in_main: no
in_dev: yes
branches: 1
commits: 19
prs: 3
setup: bash .claude/scripts/ticket/worktree-setup.sh ISTL-7895
---

# ISTL-7895 — Git-контекст

## Рішення по гілці

- **CONTINUE** — гілка тікета існує і ще НЕ в `main` — правило «одна гілка на тікет»: нові зміни лягають комітами поверх неї (навіть якщо вона вже змержена в `dev`).
- Гілка: `feature/ISTL-7895-warm-transfer-v1-ai-calls`
- Команда: `bash .claude/scripts/ticket/worktree-setup.sh ISTL-7895`

## Гілки тікета

- `origin/feature/ISTL-7895-warm-transfer-v1-ai-calls` — у `dev`: так · у `main`: ні · 9 коміт(и) поверх `main` · останній 2026-11-01

## Коміти тікета

- `18ee1c083` 2026-11-01 · Ilya Bielov · [ISTL-7895] fix(warm-transfer): calling hours follow the buyer AutoConnect settings · `origin/dev`
- `7be1c9075` 2026-11-01 · Ilya Bielov · [ISTL-7895] fix(warm-transfer): reveal the owner phone and show buyer calling hours · `origin/dev`
- `44f577242` 2026-10-31 · Ilya Bielov · [ISTL-7895] fix(warm-transfer): global calling window and honest save · `origin/dev`
- `546c6ae65` 2026-10-31 · Ilya Bielov · [ISTL-7895] refactor(order-edit): follow the refetched order with linkedSignal · `origin/dev`
- `2727499ce` 2026-10-30 · Ilya Bielov · [ISTL-7895] feat(warm-transfer): warm transfer v1 on the BE contract · `origin/dev`
- `3561955b6` 2026-10-30 · Ilya Bielov · [ISTL-7895] refactor(warm-transfer): read only the live BE contract · `origin/dev`
- `7812f28a6` 2026-10-30 · Ilya Bielov · [ISTL-7895] fix(merge): keep dev set-password and header-user · `origin/dev`
- `8614f5ae6` 2026-10-30 · Ilya Bielov · [ISTL-7895] feat(warm-transfer): label the three new BE skip reasons · `origin/dev`
- `c5395f2b8` 2026-10-30 · Ilya Bielov · [ISTL-7895] fix(warm-transfer): seller contact labels follow the Retell agent enum · `origin/dev`
- `fc828844e` 2026-10-30 · Ilya Bielov · [ISTL-7895] fix(warm-transfer): hide an empty Callr line and fit the price hint · `origin/dev`

## Пул реквести

- **#978** `MERGED` `feature/ISTL-7895-warm-transfer-v1-ai-calls` → `dev` · [ISTL-7895] fix(warm-transfer): reveal the owner phone and show buyer calling hours (follow-up) · оновлено 2026-11-01 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/978
- **#973** `MERGED` `feature/ISTL-7895-warm-transfer-v1-ai-calls` → `dev` · [ISTL-7895] feat(warm-transfer): warm transfer v1 for AI calls · оновлено 2026-10-30 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/973
- **#977** `MERGED` `feature/ISTL-7895-warm-transfer-v1-ai-calls` → `dev` · [ISTL-7895] fix(warm-transfer): QA follow-up for calling hours and program save · оновлено 2026-11-01 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/977
