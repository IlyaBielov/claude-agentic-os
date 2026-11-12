---
ticket: ISTL-7951
generated: 2026-11-11T13:02:54Z
repo: ispeedtolead-fe
decision: CONTINUE
branch: feature/ISTL-7951-replace-sms-activation-email-confirmation
base: origin/main
in_main: no
in_dev: yes
branches: 1
commits: 6
prs: 2
setup: bash .claude/scripts/ticket/worktree-setup.sh ISTL-7951
---

# ISTL-7951 — Git-контекст

## Рішення по гілці

- **CONTINUE** — гілка тікета існує і ще НЕ в `main` — правило «одна гілка на тікет»: нові зміни лягають комітами поверх неї (навіть якщо вона вже змержена в `dev`).
- Гілка: `feature/ISTL-7951-replace-sms-activation-email-confirmation`
- Команда: `bash .claude/scripts/ticket/worktree-setup.sh ISTL-7951`

## Гілки тікета

- `origin/feature/ISTL-7951-replace-sms-activation-email-confirmation` — у `dev`: так · у `main`: ні · 3 коміт(и) поверх `main` · останній 2026-11-11

## Коміти тікета

- `3284845c4` 2026-11-11 · Ilya Bielov · [ISTL-7951] feat(signup): signup tab checks the email confirmation when it comes back · `origin/dev`
- `c419bef62` 2026-11-11 · Ilya Bielov · [ISTL-7951] fix(signup): QA return fixes, email settings panel, restart prompt · `origin/dev`
- `7a5540449` 2026-11-09 · Ilya Bielov · [ISTL-7951] feat(signup): confirm email by code or link before the phone step · `origin/dev`

## Пул реквести

- **#1007** `MERGED` `feature/ISTL-7951-replace-sms-activation-email-confirmation` → `dev` · [ISTL-7951] fix(signup): QA return fixes, email settings panel and tab status check · оновлено 2026-11-11 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1007
- **#999** `MERGED` `feature/ISTL-7951-replace-sms-activation-email-confirmation` → `dev` · [ISTL-7951] feat(signup): confirm email by code or link before the phone step · оновлено 2026-11-09 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/999
