
## round 1 · 2026-11-05 · tree 45fb5e4c74981c9a398101f558a37127c0ac186e
Сторінка: /my-leads (MyCRM), покупець ilya-wholesaler, 62 ліди (29 Sale, 16 Exclusive, решта без типу).
- TC1 — PASS: іконка «Filter by lead type» відкриває меню з трьох radio (All lead types ✓, Exclusive, Sale); при відкритті нового запиту нема
  shot: screens/r1/tc1.png
- TC2 — PASS: за замовчуванням All lead types, іконка без підсвітки, чипа нема, ліди обох типів; GET /api/orders/all без lead_status
- TC3 — PASS: Exclusive → меню закрилось, GET /api/orders/all?…lead_status=exclusive (limit=24), 16 лідів, усі «Exclusive Lead», total 16 (на сервері; серед них ордери, яких нема на 1-й сторінці без фільтра)
  shot: screens/r1/tc3.png
- TC4 — PASS: Sale → 24 рядки + 5 на 2-й сторінці (29 total); 2-й запит page=2&lead_status=sale; усі «Sale Lead»
  shot: screens/r1/tc4.png
- TC5 — PASS: у БД 4 ордери покупця з order.lead_status=exclusive, а в лід вже sale (6a8ebdeb…, 6ad1dfbe…, 6ad61f7b…, 6ad8ce60…); у відповіді lead_status=exclusive вони є, у lead_status=sale (total 29) їх нема
- TC6 — PASS: під Exclusive є refunded-ордери (3 рядки «Actions disabled…» / refund), виглядають як без фільтра
  shot: screens/r1/tc6.png
- TC7 — PASS: Exclusive → Sale: іконка підсвічена (--active), один чип «Lead type: Sale», запити з lead_status=exclusive, потім =sale
  shot: screens/r1/tc7.png
- TC8 — PASS: «×» на чипі → чип зник, іконка без підсвітки, 62 ліди; GET без lead_status
  shot: screens/r1/tc8.png
- TC9 — PASS: Sale → All lead types: чип зник, 62 ліди, GET без lead_status
  shot: screens/r1/tc9.png
- TC10 — PASS (mocked: відповідь lead_status=exclusive підмінена порожньою через page.route, бо в покупця є обидва типи): «No leads match this filter.», чип і підсвітка є; «Clear filter» → чип зник, 62 ліди, GET без lead_status
  shot: screens/r1/tc10.png
- TC11 — PASS: з активним Sale F5 → All lead types, без чипа, 62 ліди, GET без lead_status; жодних PATCH/PUT при виборі фільтра; у storage фільтра нема
  shot: screens/r1/tc11.png
- TC12 — PASS: Customize Columns → зняв Lead type: іконка і чип зникли, 62 ліди, GET без lead_status; PUT /api/v2/user/table-preferences/my_crm_leads з {"hidden_columns":[…,"lead-type"]} (без полів фільтра). Після повторного вмикання — колонка і фільтр «All lead types» (не відновив Exclusive); колонку повернув. БД user prefs окремо не читав — запит перевірено
  shot: screens/r1/tc12.png
- TC13 — PASS: Exclusive і одразу Sale → два GET (exclusive, sale), кінцево чип «Lead type: Sale», 29 лідів лише Sale (мережа не була повільною)
- TC14 — PASS: у All є 17 лідів без типу (колонка порожня), у Exclusive/Sale їх нема (types лише відповідний)
- TC15 — PASS: Sale на сторінці 2 → Exclusive: GET …page=1&lead_status=exclusive, 16 лідів, ?page=1
  shot: screens/r1/tc15.png
- TC16 — PASS: 390×844: кнопка «Lead type» над картками, меню All✓/Exclusive/Sale, після Sale меню закрите, кнопка --active, чип «Lead type: Sale», 24 картки лише Sale Lead; GET …lead_status=sale
  shot: screens/r1/tc16.png
- TC17 — PASS: з Exclusive → Board: чипа нема, фінальний GET /api/orders/kanban без lead_status; назад у List — All lead types, GET /api/orders/all без lead_status. Нотатка: перед цим пішов один kanban-запит з lead_status=exclusive, його скасовано (ERR_ABORTED), результат правильний
  shot: screens/r1/tc17.png
Консоль: помилки лише не з фічі (favicon :4200, Optibase, adora-cdn, 404 api root).
### Вердикт: PASS

## round 2 · 2026-11-05T09:40:00Z · tree f7ed8d7bc90bd9c73f7691e2cac44ea3c8ce2bae
Макет: screens/design-filter-menu.png. Покупець ilya-wholesaler, сторінка /my-leads, 62 ліди.
- TC1 — FAILED (код): відкрив фільтр у заголовку Lead type → меню збігається з макетом (картка, заголовок «Filter by lead type», All lead types з галочкою і блідо-синім рядком, Exclusive, Sale; запиту при відкритті нема), але іконка в блідо-синьому квадраті — це «sliders» (символ `filter` з lucide-icons.svg: два повзунки), а в макеті лійка (funnel). Очікувалось: лійка.
  shot: screens/r2/tc1.png (crop іконки: screens/r2/icon.png)
- TC2 — PASS: All lead types, чипа нема, іконка не активна, 62 ліди обох типів (+Raw); GET /api/orders/all без lead_status
- TC3 — PASS: Exclusive → меню закрилось, GET …lead_status=exclusive&limit=24, 16 лідів, усі «Exclusive Lead», чип «Lead type: Exclusive», «16 leads»
  shot: screens/r2/tc3.png
- TC4 — PASS: Sale → 24 рядки лише «Sale Lead», 29 leads; сторінка 2 → GET page=2&lead_status=sale, 5 рядків Sale Lead
  shot: screens/r2/tc4.png
- TC5 — PASS: у БД ордер 6a8ebdeb…28c9 має lead_status=exclusive (лід вже sale, за r1 таких 4 ордери); під Exclusive 16 лідів, під Sale 29, обидва запити з lead_status. Окремо id у відповідях цього раунду не звіряв (покладаюсь на r1, лічильники ті самі)
- TC6 — PASS: під Exclusive є refunded-рядки (3), виглядають як без фільтра; запит lead_status=exclusive
  shot: screens/r2/tc6.png
- TC7 — PASS: Exclusive → Sale: іконка активна (заповнена синя), один чип «Lead type: Sale», запити exclusive, потім sale
  shot: screens/r2/tc7.png
- TC8 — PASS: «×» на чипі → чип зник, іконка неактивна, 62 ліди; GET без lead_status
  shot: screens/r2/tc8.png
- TC9 — PASS: Sale → All lead types: чип зник, 62 ліди, GET без lead_status
  shot: screens/r2/tc9.png
- TC10 — PASS (mocked: відповідь lead_status=exclusive підмінена порожньою через page.route, бо в покупця є обидва типи): «No leads match this filter.», «Clear filter», чип і підсвітка є; Clear filter → повідомлення і чип зникли, 62 ліди, GET без lead_status
  shot: screens/r2/tc10.png
- TC11 — PASS: з Exclusive F5 → All lead types, без чипа, 62 ліди, GET без lead_status; у local/sessionStorage ключів фільтра нема; PATCH /api/users лише завантажувальний {"cc_premium_comb":false}, не від фільтра
  shot: screens/r2/tc11.png
- TC12 — PASS: Customize Columns → зняв Lead type: іконки і чипа нема, 62 ліди, GET без lead_status; PUT /api/v2/user/table-preferences/my_crm_leads {"hidden_columns":[…,"lead-type"]} без полів фільтра. Після повторного вмикання колонка і фільтр «All lead types» (Exclusive не відновився); колонку повернув. user prefs у БД окремо не читав
  shot: screens/r2/tc12.png
- TC13 — PASS: Exclusive і одразу Sale → GET exclusive, GET sale, кінцево чип «Lead type: Sale», 29 лідів Sale (мережа не повільна)
- TC14 — PASS: під All є «Raw Lead» (і ліди без типу); під Exclusive/Sale типи лише відповідні, Raw нема
- TC15 — PASS: Sale, сторінка 2 → Exclusive: GET page=1&lead_status=exclusive, 16 лідів, ?page=1
  shot: screens/r2/tc15.png
- TC16 — PASS: 390×844: кнопка «Lead type» над картками, меню All✓/Exclusive/Sale (блідо-синє виділення), після Sale меню закрите, кнопка активна, чип «Lead type: Sale», 24 картки лише Sale Lead; GET lead_status=sale. Перший тап по testid не відкрив меню, повторний відкрив (ймовірно гонка тесту)
  shot: screens/r2/tc16.png
- TC17 — PASS: з Exclusive → Board: чипа нема, фінальний GET /api/orders/kanban без lead_status; назад у List — 62 ліди, All lead types, GET без lead_status. Нотатка: перед цим пішов kanban із lead_status=exclusive, скасований (ERR_ABORTED), кінцевий результат правильний
  shot: screens/r2/tc17.png
Консоль: помилки не з фічі (як у r1).
### Вердикт: FAIL (1 код)

## round 3 · 2026-11-05T09:50:00Z · tree 97ef0180e3d9cba7856962ee47ef6a7d0a2ceee5
- TC1 — PASS: MyCRM (/my-leads, list) → іконка біля «Lead type» тепер лійка (символ `filter-funnel`), як у макеті design-filter-menu.png; клік відкриває меню «Filter by lead type» з трьома radio: All lead types (✓), Exclusive, Sale; кількість запитів /api/orders/all до і після відкриття однакова (5 → 5), нового запиту нема
  shot: screens/r3/tc1.png
### Вердикт: PASS
