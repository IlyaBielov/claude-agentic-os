
## round 1 · 2026-11-05 · tree b393feab780e54ae1977a42d08c4d6dd477dd160
- TC1 — PASS: іконка 20×20, колір rgb(82,88,102) як у кнопок сортування, фон прозорий, рамка 0, висота шапки 49px; запит без lead_status
  shot: screens/r1/tc1.png
- TC2 — PASS: клік відкриває меню (All lead types / Exclusive / Sale, обраний All), відкрита іконка на світло-синій підкладці; Exclusive → меню закрилось, 16 рядків усі "Exclusive Lead", GET /orders/all?lead_status=exclusive&page=1&limit=24, запиту на збереження нема
  shot: screens/r1/tc2.png
- TC3 — PASS: Sale → іконка синя на rgb(235,241,255) з крапкою, чип "Lead type: Sale" у тулбарі перед Customize Columns (світло-синій, 8px), 29 leads; "×" → запит без lead_status, 62 leads, іконка сіра, чипа нема; All lead types з меню так само
  shot: screens/r1/tc3.png, screens/r1/tc3b.png
- TC4 — PASS: Sale, сторінка 2 → GET ...lead_status=sale&page=2, 5 рядків "Sale Lead" (24+5=29 = лічильник). Кейс «Exclusive, що став sale» / Raw на цьому акаунті не перевірити (дані), значення беруться з БД сервера
  shot: screens/r1/tc4.png
- TC5 — PASS (mocked порожня відповідь для lead_status=sale: у акаунта є обидва типи): "No leads match this filter." + "Clear filter"; після кліку запит без lead_status, 62 leads, іконка сіра, чипа нема
  shot: screens/r1/tc5.png
- TC6 — PASS: reload з Exclusive → іконка сіра, чипа нема, запит без lead_status; зняття колонки Lead type → іконки/чипа нема, запит без lead_status, 62 leads; повернення → іконка сіра, All
  shot: screens/r1/tc6.png
- TC7 — PASS: на 390px у шапці таблиці нема іконки; окрема мобільна кнопка "Lead type" (синій текст, світло-синій фон, рамка 1px — не нова сіра іконка), меню працює, Sale → GET ...lead_status=sale, чип "Lead type: Sale". Порівняти з «до змін» не було з чим (стилі лише в цій гілці)
  shot: screens/r1/tc7.png
### Вердикт: PASS
