# ISTL-7918 — дизайн, раунд 3 (повернення QA 11.11)

## leads · users · my-leads · /leads, /users, /my-leads · wholesaler · 2026-11-11
target: специфікація pen.dev без змін — `history/ISTL-7918/r2/design.md` (значення desktop / tablet / mobile звідти; `i375jR`, `K2KGZ`)
before: пропущено — worktree вже несе код тікета (PR #980 у dev), а «before» першого раунду не збережено; «before» зміненого коду не є «before»
expected (QA, Jira): F1 стрілки 36×36 без тексту · F2 мобільна смуга над нижнім меню · F3 на телефоні не липне · F4 ?page=999999 → остання сторінка · F5 page=abc у MyCRM · F6 Back після помилки · F7 Lead type скидає page · F8 «Showing 49–1» під час завантаження · F9 Status + page=3 (`attachments/INDEX.md` #1–9)
components: `istl-pagination` — `src/app/shared/ui/pagination/istl-pagination.component.{ts,html,scss}` · reused: istl-table, leads-list, app-bottom-nav (mobile)
not in scope: 11 візуальних дефектів V1–V11 — рішення людини на гейті дослідження 11.11 (лише 9 функціональних)
conflicts: —
