---
ticket: ISTL-7707
generated: 2026-10-27T08:01:25Z
repo: ispeedtolead-fe
decision: CONTINUE
branch: feature/ISTL-7707-images-assets-delete-unused-40
base: origin/main
in_main: no
in_dev: yes
branches: 1
commits: 13
prs: 1
setup: bash .claude/scripts/worktree-setup.sh ISTL-7707
---

# ISTL-7707 — Git-контекст

## Рішення по гілці

- **CONTINUE** — гілка тікета існує і ще НЕ в `main` — правило «одна гілка на тікет»: нові зміни лягають комітами поверх неї (навіть якщо вона вже змержена в `dev`).
- Гілка: `feature/ISTL-7707-images-assets-delete-unused-40`
- Команда: `bash .claude/scripts/worktree-setup.sh ISTL-7707`

## Гілки тікета

- `origin/feature/ISTL-7707-images-assets-delete-unused-40` — у `dev`: так · у `main`: ні · 6 коміт(и) поверх `main` · останній 2026-10-14

## Коміти тікета

- `855a468c0` 2026-10-26 · AndriiMalamuzh · [ISTL-7857]: serve the upsell image through ngSrc and take check icons from lucide · `origin/dev`
- `474628e42` 2026-10-14 · Ilya Bielov · [ISTL-7707] chore(assets): delete the remaining unused images and match basenames as whole names · `origin/dev`
- `a52c6c509` 2026-10-14 · Ilya Bielov · [ISTL-7707] perf(images): serve the quiz paywall and Deal Predictor images as WebP · `origin/dev`
- `aeb430d19` 2026-10-14 · Ilya Bielov · [ISTL-7707] chore(ckeditor): stop shipping the vendored ckeditor source map · `origin/dev`
- `b4cdf9901` 2026-10-14 · Ilya Bielov · [ISTL-7707] chore(assets): delete 109 unused images and add assets:unused check · `origin/dev`
- `e0ea866e6` 2026-10-14 · Ilya Bielov · [ISTL-7707] refactor(pro-plan): remove dead premium-start background rules · `origin/dev`
- `e6c74de25` 2026-10-14 · Ilya Bielov · [ISTL-7707] perf(images): serve raster images as WebP through NgOptimizedImage · `origin/dev`

## Пул реквести

- **#925** `MERGED` `feature/ISTL-7707-images-assets-delete-unused-40` → `dev` · [ISTL-7707] perf(images): delete unused assets and serve images as WebP through NgOptimizedImage · оновлено 2026-10-26 · https://github.com/iSpeedToLead/ispeedtolead-fe/pull/925
  - 💬 Dmitrovich2022 APPROVED 2026-10-26 — «»
