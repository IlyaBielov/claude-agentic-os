## round 1 · 2026-10-26T09:26:01.283Z · tree 7373dd2391b2c9eb6a4c62c22bdc214b7567e4ac
<!-- opened by ac-ledger.sh: drive 5 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Dead route bookmarks-leads is gone · Old URL lands on the 404 page — PASS (e2e: UI-LEAD-PAGE-01) — руками також: wholesaler (state-load), goto /bookmarks-leads на :4207 → URL лишився /bookmarks-leads, GET /api/affiliations/code/bookmarks-leads 200, snapshot: heading «404», «Sorry, page not found», link «Back to home» (/leads). Консоль: лише env-шум (api.dev.is2l.net/ 404, localhost:4200/favicon-test.png REFUSED), помилок застосунку нема
- [x] Dead route bookmarks-leads is gone · Guest on the old URL sees the 404 page too — PASS (e2e: UI-LEAD-PAGE-02) — руками також: свіжий контекст без логіну, goto /bookmarks-leads → pathname /bookmarks-leads (без редиректу на /auth/signup), текст «404 / Sorry, page not found / Back to home»
- [x] Dead route bookmarks-leads is gone · Bundle carries no route string and keeps the shared page chunk — PASS: `npm run build:prod` у worktree (exit 0, ~60 с); `grep -l 'bookmarks-leads' dist/stl/browser/*.js` → 0 файлів; `grep -l 'bookmarks__title'` → рівно 1 (chunk-CZ-c7qdH.js)
- [x] Dead route bookmarks-leads is gone · Source has no live reference — PASS: `grep -rn 'bookmarks-leads' src --exclude='*.spec.ts'` у worktree → 0 рядків
- [x] Saved-lists pages inaccessible to admin · Saved leads page still renders after the route removal — PASS (e2e: UI-LEAD-PAGE-03) — руками також: wholesaler, goto /saved-leads → URL лишився, `app-leads-list` присутній, H2 «My list», елемент «Back»; консоль без помилок застосунку (лише env-шум)
### Console / network
- Лише env-шум на кожній сторінці: `GET https://api.dev.is2l.net/` 404 (корінь API) і `localhost:4200/favicon-test.png` ERR_CONNECTION_REFUSED (хардкод :4200) — не від цієї зміни.
- Сесія `ISTL-7711` закрита помилково в кінці leg 1 (після row 5); у leg 2 відкрити заново: `open` → goto /auth/login → `state-load` wholesaler.
### e2e suite
- own: 3 passed / 0 failed (UI-LEAD-PAGE-01, -02, -03; `e2e.sh run` на :4207, e2e-runs.tsv)
- planned: none (`e2e to check: none`)
- authored: +3 tests in e2e-tests (UI-LEAD-PAGE-01/02/03 -> tests/ISTL/UI/Saved Leads page/saved-leads-routes.spec.ts; POs pages/not-found, pages/users-bookmarks) · map: new Documentation/subsystems/ui-saved-leads.md
- red-proof: UI-LEAD-PAGE-01 ✓ (повернув маршрут bookmarks-leads у main.routes.ts -> тест RED, TimeoutError на waitForResponse; файл відновлено, tree_id 7373dd2391b2c9eb6a4c62c22bdc214b7567e4ac збігається, тест знову GREEN). Примітка: перший прогін з поломкою був зелений через ще не перебудований serve, підтверджено з --no-cache.
### Verdict: PASS (5/5 criteria tested)
