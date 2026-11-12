
## round 1 · 2026-11-10 · tree 8b0a4eef1e05d8e8f7f0ea9fa2c14c35d5bce695
- TC1 — PASS: «exclusive leads in Florida» → POST /api/ai_searches {user_input}, відповідь filters {state:FL,status:exclusive}; чипи Florida, Exclusive, State=Florida, Status=Exclusive; один POST /api/leads/all з state=FL, status=exclusive, URL ?state=FL&status=exclusive. «new leads in Texas» → BE (недетермінована) повернув status=exclusive + search=Texas; FE показав Texas, Exclusive, Search: Texas — узгоджено з відповіддю (у БД ai_searches так само). /leads?status=sale + Florida → лишився лише Exclusive (sale зник).
  shot: screens/r1/tc1.png
- TC2 — PASS: AI-режим без пошуку — під AI-полем і saved filters видно State & County / Status / All filters, порожньої картки нема; нових запитів на фільтри нема.
  shot: screens/r1/tc2.png
- TC3 — PASS: /leads?state=FL&status=exclusive + reload → рядок видно, Florida/Exclusive, чипи Florida і Exclusive, POST /api/leads/all з state=FL, status=exclusive (URL лише доповнено page/unholded).
  shot: screens/r1/tc3.png
- TC4 — PASS (mocked ai_searches → {"search":"Houston"}): рядок лишається, чип Search: Houston; Clear all — рядок лишається; піл «All leads» — рядок видно; ручна зміна State (додано Texas) → POST /api/leads/all state=FL,TX, status=exclusive, URL оновився, текст AI-поля не змінився.
  shot: screens/r1/tc4.png
- TC5 — PASS: More Filters (All filters) → Apply (sell_fast=1 month) → чип «1 month», один POST /api/leads/all з lead_details[sell_fast]; після закриття drawer без Apply body overflow visible; AI→Classic→AI рядок і чипи (4) збережені. Нових помилок у консолі від дій нема (лише сторонні: favicon-test :4200, Optibase, adora).
  shot: screens/r1/tc5.png
- TC6 — PASS: десктоп — compact bar з кнопкою Filters, лічильник 4 = 4 чипи; 375 px — плаваюча піла Sort By | Filter з маркером; після AI-відповіді на 375 px у запиті status=exclusive, чипи Florida, Exclusive.
  shot: screens/r1/tc6.png
- TC7 — PASS: /my-leads без змін; /leads з відкритим All filters → /saved-leads → /leads: drawer закритий (visibility hidden), скрол працює.
  shot: screens/r1/tc7.png
### Вердикт: PASS
