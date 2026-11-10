
## round 1 · 2026-11-09 · tree 5499a59ddf2e997a1dcdc8696146514b3f75cb2b
- TC1 — PASS: іконка-лійка біля Lead type відкриває меню (radio) All lead types (вибрано) / Exclusive / Sale; початковий GET /api/orders/all без lead_status
  shot: screens/r1/tc1.png
- TC2 — PASS: Exclusive → `lead_status=exclusive`, 17 рядків усі Exclusive Lead; Sale → `lead_status=sale`, 29 leads, сторінка 2 → `page=2&lead_status=sale` (5 рядків Sale), refunded-рядки є; при зміні типу page=1. Читання orders.lead_status у БД не робив (не потрібно для екрана/запиту)
  shot: screens/r1/tc2.png
- TC3 — PASS: чип «Lead type: Sale», іконка з класом --active; «×» і «All lead types» → чип зник, 63 leads, запит без lead_status
  shot: screens/r1/tc3.png
- TC4 — PASS (mocked порожній docs для lead_status=sale; у покупця дані є обох типів): «No leads match this filter.» + «Clear filter», після кліку чип зник, 63 leads, запит без lead_status
  shot: screens/r1/tc4.png
- TC5 — PASS: Exclusive → F5: URL `/my-leads?page=1`, чипа нема, 63 leads, запит без lead_status, PUT/PATCH на фільтр не йде
- TC6 — PASS: зняв Lead type у Customize Columns → іконка і чип зникли, 63 leads, запит без lead_status, PUT table-preferences `hidden_columns` з "lead-type"; повернув (відновив) → фільтр All
  shot: screens/r1/tc6.png
- TC7 — PASS: покупець і адмін, `/my-leads?page=1&lead_status=sale|exclusive`: жодного запиту з lead_status, нема чипа і «Selected (…)», обидва типи в таблиці, 63 leads як без параметра; з `state=IL` лічить лише штат (8 leads), після зняття чипа штату URL `/my-leads?page=1`
  shot: screens/r1/tc7.png
- TC8 — PASS: Board → GET /api/orders/kanban без lead_status, чип зник; 390px: кнопка Lead type, активна синя (rgb 55,93,251) з білим текстом, меню те саме з Sale/Exclusive checked
  shot: screens/r1/tc8.png
- TC9 — PASS (mocked 500): з Sale усі запити, включно з лічильником All filters (limit=1) і New, йдуть із `lead_status=sale`; мок 500 → «No leads match this filter.» + Clear filter, чип лишається
  shot: screens/r1/tc9.png
### Вердикт: PASS
