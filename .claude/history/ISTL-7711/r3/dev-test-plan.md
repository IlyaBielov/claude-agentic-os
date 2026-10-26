# ISTL-7711 · План ручної перевірки

Тікет: [Refactor&Optimization] Мертвий код і залежності: недосяжні файли, невикористані npm-пакети, semver-оновлення, мажори тулінгу, firebase 12, bookmarks-leads, непідключений новий код
Сервер: http://localhost:4207 · джерело: verify.md, раунд 1 (2026-10-26 09:26) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 Dead route bookmarks-leads is gone · Old URL lands on the 404 page
- Роль: wholesaler
- Сторінки: http://localhost:4207/bookmarks-leads · http://localhost:4207/leads
- Що перевірено: руками також: wholesaler (state-load), goto /bookmarks-leads на :4207 → URL лишився /bookmarks-leads, GET /api/affiliations/code/bookmarks-leads 200, snapshot: heading «404», «Sorry, page not found», link «Back to home» (/leads). Консоль: лише env-шум (api.dev.is2l.net/ 404, localhost:4200/favicon-test.png REFUSED), помилок застосунку нема

### 2. 🟢 Dead route bookmarks-leads is gone · Guest on the old URL sees the 404 page too
- Роль: не названа у verify
- Сторінки: http://localhost:4207/bookmarks-leads · http://localhost:4207/auth/signup
- Що перевірено: руками також: свіжий контекст без логіну, goto /bookmarks-leads → pathname /bookmarks-leads (без редиректу на /auth/signup), текст «404 / Sorry, page not found / Back to home»

### 3. 🟢 Saved-lists pages inaccessible to admin · Saved leads page still renders after the route removal
- Роль: wholesaler
- Сторінки: http://localhost:4207/saved-leads
- Що перевірено: руками також: wholesaler, goto /saved-leads → URL лишився, `app-leads-list` присутній, H2 «My list», елемент «Back»; консоль без помилок застосунку (лише env-шум)

## Без сторінки (код, скрипти, збірка)

- 🟢 Dead route bookmarks-leads is gone · Bundle carries no route string and keeps the shared page chunk — `npm run build:prod` у worktree (exit 0, ~60 с); `grep -l 'bookmarks-leads' dist/stl/browser/*.js` → 0 файлів; `grep -l 'bookmarks__title'` → рівно 1 (chunk-CZ-c7qdH.js)
- 🟢 Dead route bookmarks-leads is gone · Source has no live reference — `grep -rn 'bookmarks-leads' src --exclude='*.spec.ts'` у worktree → 0 рядків
