# ISTL-7895 · План ручної перевірки

Тікет: Warm transfer v1: AI телефонує продавцю після продажу в AutoMatch і з'єднує з покупцем
Сервер: http://localhost:4201 · джерело: verify.md, раунд 13 (2026-10-30 12:50) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 Buyer sees a read-only warm transfer block · Блок у коробці картки, як сусідні ряди
- Роль: wholesaler
- Сторінки: http://localhost:4201/auto-match
- Що перевірено (перевірено в раунді 6): /auto-match?wt_mocks=1 під ilya-wholesaler; блок «WARM TRANSFERS: ON» у сірій рамці всередині картки, на ширині контенту картки (1280: x 343–1212; 390: x 47–338, збігається з батьківським контейнером, горизонтального скролу немає). ⓘ-кнопка 24px центрована по заголовку (центри по Y: 641/641 на 1280, 974/973.5 на 390), align-items:center.

### 2. 🟢 Warm transfer outcome badge on the order · Бейдж в одній лінії з іконкою
- Роль: не названа у verify
- Сторінки: http://localhost:4201/my-leads
- Що перевірено (перевірено в раунді 8): на вкладці Warm transfer ордера (?wt_mocks=1, /my-leads?open_order=<id>) виміряно бейдж для трьох тонів: progress («Calling now»), fail («Seller declined»), warning («Client didn't answer»). У всіх висота 28.5px, align-items center, центр іконки (svg 14px) по Y збігається з центром бейджа (232.34) і з центром тексту (232.09, різниця 0.25px).

### 3. 🟢 Price split shows lead price and fee state · Рядки в адмінському списку транзакцій
- Роль: не названа у verify
- Сторінки: http://localhost:4201/transactions/all · http://localhost:4201/transactions
- Що перевірено (перевірено в раунді 6): `/transactions` → «Warm transfer fee returned … Top-up $180 … Completed» і «Warm transfer fee … Top-up -$180 … Completed».

### 4. 🟢 Admin orders list filters by warm transfer · Фільтр у запиті та URL
- Роль: не названа у verify
- Сторінки: http://localhost:4201/my-leads · http://localhost:4201/orders/all · http://localhost:4201/orders/count
- Що перевірено (перевірено в раунді 12): адмін на /my-leads → All filters → «Needs review»: probe `/orders/all?limit=1&…&warm_transfer=needs_review`, «Show 7 results» = мок; після Apply `/orders/all?limit=24&warm_transfer=needs_review`, URL `?page=1&warm_transfer=needs_review`; друга вибірка «Outside calling hours» зняла перший (checked лише outside_calling_window), запит `warm_transfer=outside_calling_window`, URL так само, чіп «Outsid…

### 5. 🟢 Admin orders list filters by warm transfer · Deep link, reload і Back
- Роль: не названа у verify
- Сторінки: http://localhost:4201/my-leads · http://localhost:4201/orders/all
- Що перевірено (перевірено в раунді 6): goto `/my-leads?warm_transfer=outside_calling_window` → перший `/orders/all` вже з `warm_transfer=outside_calling_window`, «Selected (1): Outside calling hours»; chip × → `?page=1`; Back → `?page=1&warm_transfer=needs_review` з чіпом; Forward → `?page=1`.

### 6. 🟢 Admin orders list filters by warm transfer · Секція лише для адміна і лише для orders
- Роль: wholesaler
- Сторінки: http://localhost:4201/leads · http://localhost:4201/auto-match · http://localhost:4201/my-leads
- Що перевірено (перевірено в раунді 6): `filters-field-warm_transfer` count 0 на адмінському /leads (LeadFeed) і /auto-match та в All filters покупця (wholesaler, `/my-leads`; «Warm transfer» у діалозі нема).

## Без сторінки (код, скрипти, збірка)

- 🟢 Warm transfer global settings · Збереження ціни — PASS (e2e: UI-AUTOMATCH-UPDATE-07) (перевірено в раунді 12)
- 🟢 Warm transfer global settings · Ціна видима покупцю через публічний список — PASS (e2e: UI-AUTOMATCH-READ-03) (перевірено в раунді 12)
- 🟢 Warm transfer global settings · Межі ціни — PASS (e2e: UI-AUTOMATCH-UPDATE-07) (перевірено в раунді 12)
- 🟢 Warm transfer global settings · Порожнє поле ціни не зберігається — PASS (e2e: UI-AUTOMATCH-UPDATE-07) (перевірено в раунді 12)
- 🟢 Warm transfer global settings · Нуль вимикає warm transfer для всіх — PASS (e2e: UI-AUTOMATCH-UPDATE-07) (перевірено в раунді 12)
- 🟢 Warm transfer global settings · Відмова BE під полем Price — PASS (e2e: UI-AUTOMATCH-UPDATE-07) (перевірено в раунді 12)
- 🟢 Warm transfer global settings · Тогл провайдера Warm transfer friendly — тест зелений у прогоні round 6 (verify-e2e-ticket.log) (перевірено в раунді 6)
- 🟢 Admin program form controls warm transfer · Увімкнення з телефоном і Top-up only зберігається — PASS (e2e: UI-AUTOMATCH-UPDATE-08) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Збережене видно після reload на сторінці програми — PASS (e2e: UI-AUTOMATCH-UPDATE-08) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Стару програму без дотику до WT збережено без другого запиту — PASS (e2e: UI-AUTOMATCH-UPDATE-08) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Ціна й умови видно до збереження, решта за іконкою — PASS (e2e: UI-AUTOMATCH-UPDATE-08) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Ціна і приклад ідуть від налаштування — PASS (e2e: UI-AUTOMATCH-READ-03) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Копі оплати залежить від Top-up only — PASS (e2e: UI-AUTOMATCH-UPDATE-08) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Підказка біля телефону — PASS (e2e: UI-AUTOMATCH-UPDATE-08) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Поля SMS-номера немає — PASS (e2e: UI-AUTOMATCH-UPDATE-08) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Coupon Club форма без warm transfer — PASS (e2e: UI-AUTOMATCH-UPDATE-11) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Видалення під час звільнення номера — PASS (e2e: UI-AUTOMATCH-UPDATE-13) (перевірено в раунді 12)
- 🟢 Warm transfer needs a valid US phone when enabled · Порожній номер блокує збереження — PASS (e2e: UI-AUTOMATCH-UPDATE-09) (перевірено в раунді 12)
- 🟢 Warm transfer needs a valid US phone when enabled · Помилка під час набору зникає на десятій цифрі — тест зелений у раунді 8 (дерево 15ed46b), 16 passed (перевірено в раунді 8)
- 🟢 Warm transfer needs a valid US phone when enabled · Відмова BE під полем телефону — PASS (e2e: UI-AUTOMATCH-UPDATE-09) (перевірено в раунді 12)
- 🟢 Warm transfer needs a valid US phone when enabled · Відмова BE під тоглом — тест зелений у раунді 8 (дерево 15ed46b), 16 passed (перевірено в раунді 8)
- 🟢 Warm transfer needs a valid US phone when enabled · Вимкнення лишає телефон і підставляє його знову — PASS (e2e: UI-AUTOMATCH-UPDATE-09) (перевірено в раунді 12)
- 🟢 Warm transfer needs a valid US phone when enabled · Набраний номер переживає off→on у сесії — тест зелений у раунді 8 (дерево 15ed46b), 16 passed (перевірено в раунді 8)
- 🟢 Buyer sees a read-only warm transfer block · Блок увімкненої програми на картці — PASS (e2e: UI-AUTOMATCH-READ-03) (перевірено в раунді 12)
- 🟢 Buyer sees a read-only warm transfer block · Вимкнена або без поля, нічого — тест зелений у прогоні round 6 (verify-e2e-ticket.log) (перевірено в раунді 6)
- 🟢 Buyer sees a read-only warm transfer block · Власні години на картці покупця — PASS (e2e: UI-AUTOMATCH-READ-03) (перевірено в раунді 12)
- 🟢 Buyer sees a read-only warm transfer block · Попередження про запис дзвінків у панелі умов — PASS (e2e: UI-AUTOMATCH-READ-03) (перевірено в раунді 12)
- 🟢 Admin program form controls warm transfer · Години власника в адмін-діалозі — PASS (e2e: UI-AUTOMATCH-UPDATE-08) (перевірено в раунді 12)
- 🟢 Buyer sees a read-only warm transfer block · Години не запитуються без WT-програми і не показуються адміну на картці — PASS (e2e: UI-AUTOMATCH-READ-03) (перевірено в раунді 12)
- 🟢 Buyer sees a read-only warm transfer block · У wizard покупця немає WT-контролів — PASS (e2e: UI-AUTOMATCH-READ-03) (перевірено в раунді 12)
- 🟢 Buyer sees a read-only warm transfer block · Збереження бюджету покупцем лишає блок — PASS (e2e: UI-AUTOMATCH-READ-03) (перевірено в раунді 12)
- 🟢 Receiving phone prefills once from the owner's profile · Профільний телефон підставляється і редагується — PASS (e2e: UI-AUTOMATCH-UPDATE-10) (перевірено в раунді 12)
- 🟢 Receiving phone prefills once from the owner's profile · Збережений номер важливіший за профільний — PASS (e2e: UI-AUTOMATCH-UPDATE-10) (перевірено в раунді 12)
- 🟢 Receiving phone prefills once from the owner's profile · Порожній або не-US профіль не підставляється — PASS (e2e: UI-AUTOMATCH-UPDATE-10) (перевірено в раунді 12)
- 🟢 Warm transfer outcome badge on the order · Скасований трансфер показано як Client didn't answer — PASS (e2e: UI-AUTOMATCH-READ-04) (перевірено в раунді 10)
- 🟢 Warm transfer outcome badge on the order · Outcome оновлюється після повторного відкриття — тест зелений у раунді 8 (дерево 15ed46b), 16 passed (перевірено в раунді 8)
- 🟢 Admin sees the warm transfer details on the order · Адмін бачить той самий лейбл outcome — PASS (e2e: UI-AUTOMATCH-READ-06) (перевірено в раунді 9)
- 🟢 Price split shows lead price and fee state · Розбиття і стан fee — тест зелений у раунді 8 (дерево 15ed46b), 16 passed (перевірено в раунді 8)
- 🟢 Price split shows lead price and fee state · Адмін бачить джерела fee, покупець ні — тест зелений у раунді 8 (дерево 15ed46b), 16 passed (перевірено в раунді 8)
- 🟢 Price split shows lead price and fee state · Рядки в білінгу покупця — тест зелений у прогоні round 6 (verify-e2e-ticket.log) (перевірено в раунді 6)
- 🟢 Call analysis is shown for every outcome · Блок є навіть без з'єднання — PASS (e2e: UI-AUTOMATCH-READ-04) (перевірено в раунді 12)
- 🟢 Call analysis is shown for every outcome · Magic question лише адміну — PASS (e2e: UI-AUTOMATCH-READ-04) (перевірено в раунді 12)
- 🟢 Call analysis is shown for every outcome · Skipped для покупця як звичайне замовлення — PASS (e2e: UI-AUTOMATCH-READ-05) (перевірено в раунді 12)
- 🟢 Call analysis is shown for every outcome · AutoConnect-банер не дублює WT-дзвінок — PASS (e2e: UI-AUTOMATCH-READ-04) (перевірено в раунді 10)
- 🟢 Admin sees the warm transfer details on the order · Деталі warm-transfer замовлення — PASS (e2e: UI-AUTOMATCH-READ-06) (перевірено в раунді 12)
- 🟢 Admin sees the warm transfer details on the order · Таблиця спроб: нуль, три, триває, без транскрипту — PASS (e2e: UI-AUTOMATCH-READ-06) (перевірено в раунді 12)
- 🟢 Admin sees the warm transfer details on the order · Години покупця на момент дзвінка — PASS (e2e: UI-AUTOMATCH-READ-06) (перевірено в раунді 12)
- 🟢 Admin sees the warm transfer details on the order · needs_review показує стан — PASS (e2e: UI-AUTOMATCH-READ-06) (перевірено в раунді 9)
- 🟢 Admin sees the warm transfer details on the order · Skipped для адміна лише причина — PASS (e2e: UI-AUTOMATCH-READ-05) (перевірено в раунді 12)
- 🟢 Admin sees the warm transfer details on the order · Ендпоінт деталей недоступний або 404 — PASS (e2e: UI-AUTOMATCH-READ-06) (перевірено в раунді 9)
- 🟢 Admin sees the warm transfer details on the order · Покупець не бачить адмінських деталей — PASS (e2e: UI-AUTOMATCH-READ-04) (перевірено в раунді 10)
- 🟢 Admin resolves a needs_review order · Resolve як Connected — PASS (e2e: UI-AUTOMATCH-UPDATE-12) (перевірено в раунді 12)
- 🟢 Admin resolves a needs_review order · Seller opted out потребує підтвердження — PASS (e2e: UI-AUTOMATCH-UPDATE-12) (перевірено в раунді 9)
- 🟢 Admin resolves a needs_review order · Помилки resolve — PASS (e2e: UI-AUTOMATCH-UPDATE-15) (перевірено в раунді 9)
- 🟢 Admin resolves a needs_review order · Fees у картках Income дашборду — тест зелений у прогоні round 6 (verify-e2e-ticket.log) (перевірено в раунді 6)
- 🟢 Admin orders list filters by warm transfer · Лічильник футера збігається зі списком — PASS (e2e: UI-AUTOMATCH-FILTER-01) (перевірено в раунді 10)
- 🟢 Orders More Filters modal section set · Секція Warm transfer в адмін-блоці — `filters-field-warm_transfer` стоїть нижче Refund Status, одна `radiogroup` (single-select, 0 combobox), чіпи без дубля вибору; у покупця (wholesaler) діалог All filters відкривається, секції WT нема. РОЗБІЖНІСТЬ З ТЕКС… (перевірено в раунді 12)
- 🟢 Chips label MyCRM values with human labels · Чіп WT з людським лейблом — deep link `?warm_transfer=` → чіпи «Needs review» (needs_review), «Client didn't answer» (buyer_missed), «Top-Up too low (Top-Up only)» (topup_short), «Outside calling hours» (outside_calling_window). (перевірено в раунді 12)
- 🟢 Call analysis is shown for every outcome · Замовлення без warm transfer без змін — PASS (e2e: UI-AUTOMATCH-READ-05) (перевірено в раунді 10)
