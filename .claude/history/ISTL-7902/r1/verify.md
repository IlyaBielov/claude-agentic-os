
## round 1 · 2026-11-04 · tree 21d6adeb72355e59512bdac1be0580a40bdb88b4
- TC1 — PASS: адмін, ордер 6aea0276…, вкладка Warm transfer: блок «Call recording» з аудіоплеєром (тривалість 1:07) і транскриптом; GET /api/orders/id/<id> → 200, callr_actions[0].source = warm_transfer, є transcription_link; окремого запиту на запис нема. Вигляд покупця-власника не знімався (токен wholesaler dev відхиляє, див. TC6); плеєр стоїть поза блоком Admin.
  shot: screens/r1/tc1.png
- TC2 — PASS (mocked callr_actions під адміном: WT + proxy_phone + запис без source + другий WT): у Warm transfer лише 2 WT-плеєри; у Info → Call records proxy_phone і запис без source, WT там нема. БД: у реальних даних єдиний запис ордера має source = warm_transfer.
  shot: screens/r1/tc2.png
- TC3 — PASS: Info для 6aea0276… більше не містить блоку «Call records» (WT-запис перенесено, не продубльовано), порожнього блоку нема; нових запитів нема.
  shot: screens/r1/tc3.png (і screens/after-info-call-records.png)
- TC4 — BLOCKED (дані: потрібен webhook запису після outcome — це запис у dev БД, зробити не можна)
- TC5 — BLOCKED (дані: потрібен пізній запис і порівняння статусу/грошей/SMS — запис у dev БД)
- TC6 — BLOCKED (середовище: збережений токен ilya-wholesaler дев-API відхиляє на всі запити, навіть orders/all → 401 Unauthorized, застосунок розлогінює; ордер за прямим посиланням відкрити не вдалось, перевірити 403/404 нема чим)
- TC7 — PASS: адмін, вкладка Warm transfer: плеєр програється (duration 67.4 с), транскрипт є, у таблиці спроб лишилось посилання Transcript. Аудіо стоїть у блоці «Call recording» над таблицею, не в рядку спроби.
  shot: screens/r1/tc7.png (і screens/after-warm-transfer.png)
- TC8 — PASS (mocked: два WT-записи): обидва плеєри в Warm transfer, транскрипти не переплутані. Прив'язки запис↔спроба у UI нема (див. ❓ у qa-cases).
  shot: screens/r1/tc8.png
- TC9 — PASS (mocked: callr_actions порожній): Warm transfer без плеєра і без «Call recording», Call result і таблиця спроб на місці; помилок консолі від кейса нема (лише старі: order_notes 403, сторонні скрипти).
  shot: screens/r1/tc9.png
- TC10 — PASS: звичайний ордер 60bcc808… (адмін): вкладки Warm transfer нема, Info є, плеєрів нема (у ордера нема записів). Proxy-записи в Info підтверджено в TC2 (mock).
  shot: screens/r1/tc10.png
- TC11 — PASS: after-warm-transfer.png та after-info-call-records.png у work/ISTL-7902/screens/ (ракурс адміна; вигляду покупця нема, див. TC6)
### Вердикт: PASS
