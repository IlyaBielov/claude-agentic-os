## round 1 · 2026-11-06 · tree 2ea67160c91659c357ad3a81cd0e7aa3bfe930de
- TC1 — PASS: /my-leads, 360px, Exclusive → кнопка з класом --active, color rgb(255,255,255), іконка біла, фон rgb(55,93,251); --color-white = #ffffff; GET /api/orders/all з lead_status=exclusive
  shot: screens/r1/tc1.png
- TC2 — PASS: Sale → ті самі білі текст/іконка на синьому, чіп "Lead type: Sale", GET з lead_status=sale
  shot: screens/r1/tc2.png
- TC3 — PASS: після All lead types клас --active знято, колір синій на світлому фоні (rgb(55,93,251) / rgb(235,241,255)), GET без lead_status
  shot: screens/r1/tc3.png
- TC4 — PASS: 1440px, Exclusive → trigger --active, крапка активна, чіп "Lead type: Exclusive", стилі trigger без змін; GET з lead_status=exclusive
  shot: screens/r1/tc4.png
Консоль: лише сторонні помилки (favicon :4200, vite snippet), не від дії кейсів.
### Вердикт: PASS
