
## round 1 · 2026-11-09 · tree 25158165cc37f1400a47e1a20489bb087b8d6737
- TC1 — PASS: AI-режим без пошуку: під AI-полем State & County / Status / All filters (назви як у Classic), порожньої картки нема; окрім завантаження стрічки (POST leads/all) запитів нема
  shot: screens/r1/tc1.png
- TC2 — PASS: /leads?state=FL&status=sale після reload: контроли «Florida»/«Sale», чипи Selected (2); POST leads/all з state=FL, status=sale
  shot: screens/r1/tc2.png
- TC3 — PASS: AI «leads in Texas, Houston» → POST ai_searches, далі leads/all; контроли Texas/Sale = чипи, текст в AI-полі лишився, чип «Search: Houston»
  shot: screens/r1/tc3.png
- TC4 — PASS: search-only {"search":"Houston","filters":{}} — рядок на місці; Clear all — рядок на місці, URL без фільтрів; saved filter → пілюля «All leads» — рядок на місці, фільтри скинуті
  shot: screens/r1/tc4.png
- TC5 — PASS: у рядку обрано Exclusive → чипи Texas/Exclusive/Sale, URL status=exclusive,sale, текст AI-поля без змін, нового POST ai_searches нема
  shot: screens/r1/tc5.png
- TC6 — PASS: All filters відкривається, Listed → «Show 8 results» → URL lead_details[listed], чип і контрол оновлені, POST leads/all; після закриття body без no-scroll, overflow visible
  shot: screens/r1/tc6.png
- TC7 — PASS: після скролу закріплена панель з кнопкою «Filters» і бейджем «2»
  shot: screens/r1/tc7.png
- TC8 — PASS: 390px, AI-режим: плаваюча пілюля «Sort By | Filter» є; клік Filter відкриває лист, пілюля зникає, no-scroll на час листа; після закриття скрол працює; у compact-панелі кнопки «Filters» нема
  shot: screens/r1/tc8.png
- TC9 — PASS: Classic → AI → Classic зі state=TX,status=sale: рядок і значення збережені; з порожніми фільтрами рядок є у всіх режимах; AI-запит при перемиканні не шлеться
  shot: screens/r1/tc9.png
- TC10 — PASS: /my-leads: пошук + State / Contract status / All filters, як на before-знімку
  shot: screens/r1/tc10.png
- TC11 — FAILED (код): відкрив All filters (AI-режим), перейшов на /saved-leads (SPA-посилання) не закриваючи → document.body.className = "no-scroll", overflow: hidden на новій сторінці (у Classic так само; history.back теж лишає no-scroll). Консоль: лише сторонні помилки (adora-cdn, Optibase, favicon :4200, api 404 settings), нових нема. Очікувалось: без no-scroll/overflow hidden на новій сторінці
  shot: screens/r1/tc11.png
- TC12 — PASS: saved filter ilya-7573-tmp у AI-режимі: state=GA&filter=<id>, контрол і чип Georgia, блок Saved filters видно, POST leads/all
  shot: screens/r1/tc12.png
- TC13 — PASS: гість на /get-leads: перемикача режимів і AI-поля нема, рядок State/Status/All filters як у Classic
  shot: screens/r1/tc13.png
### Вердикт: FAIL (1 код)

## round 2 · 2026-11-09 · tree 9f80a3c6b4b6a6ea62a90d9c665da2c6e1e7652b
- TC11 — PASS: у AI-режимі консоль без нових помилок від застосунку (лише 404 settings, favicon :4200, сторонні скрипти Optibase/adora); відкрив «All filters» (body.no-scroll), перейшов у /saved-leads → body без класу no-scroll, overflow visible.
  shot: screens/r2/tc11.png
- TC6 — PASS: у AI-режимі «All filters» відкриває панель; вибір «Not listed» + «Show 771 results» → POST /api/leads/all 200, URL з lead_details[listed], чип «Not listed», бейдж 1 на кнопці; після закриття body без overflow:hidden, сторінка скролиться. (Кнопка зветься «All filters», не «More Filters».)
  shot: screens/r2/tc6.png
- TC8 — PASS: 390 px, AI-режим, після скролу з'являється пілюля «Sort By | Filter»; тап відкриває лист «All filters», пілюлі в DOM нема; після закриття пілюля повернулась, body без no-scroll, скрол працює (1204 → 1504); окремої кнопки «Filters» у compact-панелі на телефоні нема.
  shot: screens/r2/tc8.png
### Вердикт: PASS
