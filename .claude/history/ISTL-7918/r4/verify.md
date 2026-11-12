## round 1 · 2026-11-12 · tree 21142da745902f498db8e5d0dd6204957e711ee9
Раунд 4 тікета (дельта: лише src/styles.scss). Справжня кнопка Intercom на dev не з'явилась — стаб `div.intercom-lightweight-app-launcher` 48×48, fixed, right 20px (як у репетиції). Банер `.use-mobile-app` сховано в сесії. 375×812.
- TC1 — PASS: смуга 707.5–812, «Showing 1–24 of 767 leads»; кнопка чату bottom 60px (y 704–752, x 302–350), ⓘ на y 660 (x 311) — `elementFromPoint` у центрі повертає саму ⓘ, прямокутники не перетинаються. Запит: POST /api/leads/all, нових від прокрутки нема.
  shot: screens/r1/tc1.png
- TC2 — PASS: кінець стрічки, bars-hidden, смуга 579–684; Previous, 1, 2, 3, 32, Next натискаються (elementFromPoint = сама кнопка), чат y 704–752 нижче смуги.
  shot: screens/r1/tc2.png
- TC3 — PASS: смуга sticky 707.5–812, слоти 36×36 (Previous, 1, 2, 3, 32, Next), Go to page нема, жоден не закритий чатом; після прокрутки вгору на 30px меню (744–812) повертається, у його центрі elementFromPoint = app-bottom-nav. Зауваження (питання ❓ стан у qa-cases): коли меню показане, чат bottom 75px (y 689–737) і накриває ⓘ картки на y 690 — стан поза дельтою, кейс його не вимагає.
  shot: screens/r1/tc3.png (tc3b.png — з меню)
- TC4 — PASS: меню показане, смуга 579.5–684 над меню (744), усі слоти натискаються, чат 689–737 слотів не перетинає; клік «2» → aria-current=2, «Showing 25–48 of 766 leads» (на dev лідів тепер 766), URL ?unholded=true&page=2, другий POST /api/leads/all.
  shot: screens/r1/tc4.png
- TC5 — PASS: /users (admin), bars-hidden, смуга 707.5–812, «Showing 1–24 of 15,508 users», слоти 1 2 3 647 + стрілки 36×36, Go to page нема, усі натискаються, чат (704–752) смугу не перетинає. GET /api/users/all?page=1&limit=24&sortField=date_created&sortValue=desc.
  shot: screens/r1/tc5.png
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема
