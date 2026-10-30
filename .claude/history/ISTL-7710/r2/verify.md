## round 1 · 2026-10-28T10:55:29.712Z · tree 573fc902cc9c0de44cdb9d24c60945db6c1d4bd3
<!-- opened by ac-ledger.sh: drive 3 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Preload on intent · Hover loads the chunk before the click, once — PASS (e2e: UI-LEADFEED-PERF-11): hover loads scripts within 2s, re-hover loads none, click navigates to /deal-speed with no new scripts
  earlier: PASS: свіжий /leads, hover на «DealSpeed» → chunk-MU6GVLQL.js (PropertiesModule, маршрут без preload-прапора) запитано через 688 мс; hover на Coupon Club і знову на DealSpeed → 0 нових запитів за 2 с; click → URL /deal-speed/properties, chunk вдруге не вантажився (усього 1 запит). Тесту PERF-11 у гілці e2e ще немає — пройдено руками.
  shot: screens/r1/row1-1.png — сайдбар після переходу на /deal-speed
  clip: screens/r1/row1.webm — hover → chunk, re-hover → 0, click → URL змінився
- [x] Preload on intent · Дотик до пункту меню тягне чанк до кліку, один раз — PASS (e2e: UI-LEADFEED-PERF-14): touchstart loads scripts within 2s without navigating, second touch and hover load none
  earlier: PASS: свіжий /leads, dispatchEvent('touchstart') на «DealSpeed» → chunk-MU6GVLQL.js через 56 мс, URL лишився /leads?page=1; другий touchstart + hover → 0 нових запитів за 2 с (усього 1).
  shot: screens/r1/row2-1.png — /leads без навігації після touchstart
  clip: screens/r1/row2.webm — touchstart → chunk, повторно → 0
- [x] Preload on intent · Дотик під Data Saver нічого не вантажить — PASS (e2e: UI-LEADFEED-PERF-08): no same-origin scripts for 2s after touchstart under saveData
  earlier: PASS: init-script навігатор.connection.saveData=true (підтверджено true), /leads, 12 с простою, hover і touchstart на «DealSpeed» → 0 запитів chunk-MU6GVLQL і 0 нових same-origin *.js за 2 с після touchstart.
  shot: screens/r1/row3-1.png — /leads під saveData після touchstart
  clip: screens/r1/row3.webm — hover і touchstart без завантажень

### Console / network
- 404 api.dev.is2l.net/ та ERR_CONNECTION_REFUSED localhost:4200/favicon-test.png — не пов'язані з тікетом (зовнішнє / dev-середовище).

### e2e suite
- authored: +3 tests (UI-LEADFEED-PERF-08, -11, -14 → tests/ISTL/UI/LeadFeed page/sidebar-preload.spec.ts) · map: ui-leadfeed
- red-proof: UI-LEADFEED-PERF-14 ✓ (у preload-on-intent.directive.ts слухач 'touchstart' перейменовано на 'touchstart-broken' — тест впав на «Touch should load a chunk within 2s»; код відновлено, tree 573fc902 = tree раунду)

### Verdict: PASS (3/3 judged · 0 FAILED · 0 🟤 · 0 carried)
