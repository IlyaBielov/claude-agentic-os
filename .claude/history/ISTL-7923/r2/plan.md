# План — ISTL-7923
Смуга: S — 0–2 файли (`cart.helpers.ts` + його spec лише у варіанті Natalia), без нового екрана; r1 (#975) уже на dev

## Розуміння
- Що змінюється для користувача: нічого на екрані. Листи Customer.io про покинутий кошик/чекаут отримують з подій `cart_page_view` / `cart_start_checkout_click` топ-3 ліди (`cart_leads`) і суму «Estimated total» (`cart_amount_due`), а з `payment_popup_view` — реальну суму до сплати (`amount_due`, `charged_to_card`) і 20 полів картки ліда. Усе це вже в dev з 30.10 (PR #975, `dev-v1882`); цей раунд лише закриває, що лишилось: поля картки в кожному елементі `cart_leads` (AC4) — рішення гейту 03.11: лишаємо 8 ключів зі знімка (Nane), коду в цьому раунді нема.
- Чого не робимо: не відновлюємо `payment_popup_view` для апсел/add-on ліда на order-complete і не додаємо `amount_due`/поля картки в `addon_offer_shown`/`addon_purchased` — Nane 03.11 (`research.md` user-context: UF-003A бере лише `purchase_type = lead_purchase`, `product_name = lead`; `lead_id`, `price`, `normal_price` там уже є); не додаємо ознаку add-on в події; не підмержуємо `origin/ISTL-7816` у гілку (git flow — лише `origin/main`); не чіпаємо `hold_extra` під 7911 (у main ще HOLD_OPTIONS 1/48/666 — `cart-options.constants.ts:14-18`).
- Суперечності: Natalia Dirieieva (опис, правка 29.10, AC4) — кожен лід у `cart_leads` несе 13 полів картки; Nane Davtyan (Slack DM 30.10, бізнес-власник тікета) — для листів кошика досить полів зі знімка, без внутрішнього імені провайдера, решта — окремою BE-таскою. r1 зробив за Nane (`cart.helpers.ts:250-260` — 8 ключів), у Jira цього рішення нема.

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `GET /cart` (cart-service) | читає `items[].base_price, price, coupon_price, discount, applied_coupon_source, hold_total_time, buyout, hold_pricing_snapshot, predictor_rate, phone_verified, city, state, lead_status_snapshot, lead, status`; `summary.payable_total ?? total_charge` | віддає всі ці поля зі знімка рядка; `payable_total` = ліди + членство | `istl-monorepo/libs/common/src/dto/cart/cart-item.dto.ts:53-125, 142-217, 274-323`; `cart-summary.dto.ts:68,96`; FE `cart.store.ts:77-82`, `cart.helpers.ts:284-316` |
| `GET /cart` — чого у знімку НЕМА | provider level/rank, `lead_details`/`premium_details`, `listed`, `buyers_in_*`, summary | не зберігає й не віддає — 8 з 13 полів AC4 для `cart_leads` з цього запиту взяти неможливо | `cart-item.model.ts:20-75` (лише `source`, `provider_name`, `predictor_rate`, `phone_verified`, `sale_price`); `cart-item.dto.ts:266-323` |
| dataLayer `cart_page_view` / `cart_start_checkout_click` | шле `cart_leads` (топ-3 за `list_price`), `cart_amount_due`, решта як було | BE не бере участі — GTM (GTM-MLSZKJV) → Customer.io | `cart-datalayer.service.ts:112-122, 166-175`; тригер `leads-cart.component.ts:101-114` |
| `/leads/price` (legacy BE) → `payment_popup_view` | читає `sale_price` → `amount_due`, `take_from.card` → `charged_to_card`, `originalPrice` → `price` | `sale_price` рахує `leadPrice.getPriceSync` (`controllers/leads.js:4016`); звідки саме в відповіді `take_from.card` — не перевірено (у FE тип `ILeadPrices.take_from.card`, `leads.model.ts:319-321`) | `analytics.feature.ts:140-155`; подія йде раз після settle ціни `lead-checkout.store.ts:1295-1303` |
| лід (`ILead`) → 20 полів картки | `provider`, `lead_details`, `premium_details`, `summary`, `listed`, `source`, `buyers_in_city/county`, `coupon_price` | у r1 (на dev, QA-кейси #975 пройдено); BE цього раунду не чіпаємо — не перевірено повторно | `lead-card-event-fields.ts:58-97` |
| 7816 — add-on рядок у кошику | `cartLineAmounts` дасть `amount_due` = те, що рядок платить (через `base_price`/`coupon_price`), `list_price = base_price` | як cart-service кладе add-on ціну в рядок (`price`/`base_price` чи `coupon_price`+`discount`) — не перевірено: у локальних чекаутах `istl-monorepo` і `ispeedtolead-be` згадок `addon` нема (0 файлів) | `cart.helpers.ts:284-299` — сума `amount_due + hold_extra` завжди = ціна рядка |

## Кроки
### AC1 · AC2 · AC3 · AC5 — уже в r1, код не змінюється
- `cart.helpers.ts:302-316` `topCartLeads` (топ-3, лише `active`), `:284-299` `cartLineAmounts`; `cart-datalayer.service.ts:115-119, 169-172`; `analytics.feature.ts:140-155, 183-191` — лишаються як є; раунд підтверджує їх на dev QA-кейсами.
### AC4 — `payment_popup_view`: в r1; `cart_leads`: 8 ключів (рішення гейту 03.11 — Nane)
- Обрано варіант Nane (гейт 03.11): коду нема — `cart_leads` лишає 8 ключів (`cart.helpers.ts:250-260`).
- Відкинуто — варіант Natalia: `cart.helpers.ts` — в `ICartLeadEvent`/`topCartLeads` додати лише те, що є у знімку: `provider_type`/`provider_name` з `item.provider_name` через `INTERNAL_PROVIDER_NAME` (`@shared/utils/provider-view.ts:3`; внутрішнє ім'я → `''`, як просила Nane), `lead_source` з `item.source` (винести `leadSource` з `lead-card-event-fields.ts:36-41` в експорт), `coupon_club_price`/`discount_pct` з `coupon_price` + `base_price` коли `applied_coupon_source` починається з `cclub_`; `cart.helpers.spec.ts:129-176` — оновити тест «exactly the eight snapshot keys». Решта 8 полів (`provider_level`, `provider_rank`, `off_market`, `seller_motivation`, `selling_urgency`, `occupancy`, `repair_scope`, double-verification) — лише після BE-зміни cart-service (BE-1 у FE-Impact), поза цим тікетом.
### Апсел-залишки — без коду
- `lead-checkout-order-complete-upsells-datalayer.service.ts:65-88` `upsaleLeadPopupView` на гілці лишається (виклик `upsells-offer.component.ts:294` у main живий); spec знято комітом `37f633565`; на dev 7816 видаляє блок — конфлікт вирішує `merge-to-dev.sh`.

## Тести
- AC1 ★ unit: `cart.helpers.spec.ts:56-115` — топ-3 за `list_price`, 4-й відкидається (є) | QA: кошик із 5 лідів → 3 у `cart_leads`, `cart_leads_count: 5`; 1 лід → 1
- AC2 ★ unit: `cart.helpers.spec.ts:214-340` — `amount_due + hold_extra` = ціна рядка (є) | QA: `cart_amount_due` = Estimated total на `/cart`
- AC3 ★ QA: `payment_popup_view` для члена Coupon Club / з купоном `/leads?coupon=` / без — `amount_due` = Lead Price у попапі (unit `analytics.feature.spec.ts` уже покриває `amount_due`)
- AC4 ★ QA: in-house і partner лід → `provider_type`, `provider_name` (`''` для in-house), `provider_level`; `cart_leads` — 8 ключів (Nane) або 13 (Natalia; тоді + unit на нові ключі в `cart.helpers.spec.ts`)
- AC5 ★ QA: activity log Customer.io тестового акаунта — потрібен доступ до Customer.io; verify-агент без нього → `BLOCKED (середовище)`, перевіряє Nane
- 7816 ★ QA (dev, не unit): add-on рядок у кошику → `amount_due` = add-on ціна з картки, `cart_amount_due` = Estimated total; зафіксувати, що пішло в `list_price`

## Рішення
- Апсел/add-on події не відновлюємо і не розширюємо — Nane 03.11 (user-context); `addon_offer_shown` уже несе `lead_id`, `price`, `normal_price`.
- Add-on рядок — звичайний рядок кошика в `cart_leads`, без `is_addon`: `amount_due` за описом = «що людина заплатить зараз», а `cartLineAmounts` бере саме це з рядка.
- У варіанті Natalia FE додає лише 5 полів зі знімка; решта — BE-таска, щоб не тягнути `GET /leads/id/:id` на кожен лід кошика (відкинуто ще в r1).
- Гілка `feature/ISTL-7923-add-lead-list-amount-due` продовжується (`git.md` CONTINUE); 7816 у неї не мержимо.

## Measurement
measure: not needed — лише payload подій у хелперах кошика, поза first-load шляхом

## Open questions
- AC4 для `cart_leads`: Natalia Dirieieva (опис 29.10) хоче 13 полів картки в кожному ліді, Nane Davtyan (Slack 30.10) — досить 8 полів зі знімка, решту окремою BE-таскою. Рекомендую Nane: коду нема, тікет іде на тест. Інакше FE додає 5 полів зі знімка зараз, а 8 (рівень/ранг провайдера, off_market, мотивація, терміновість, зайнятість, ремонт, double-verified) чекають BE-зміни cart-service — окремим тікетом чи тримати 7923 відкритим до нього?
- `list_price` для add-on ліда (7816): якщо cart-service кладе add-on ціну в `base_price`, лист покаже «ціна ліда $39» замість звичайної $118 із закресленням. Чи це прийнятно для листів кошика (UF-003C), чи `list_price` має бути звичайна ціна? (BE 7816 у локальних чекаутах нема — перевіримо на dev.)
- Статус: r1 на dev з 30.10, а тікет «FE In progress» без асайні. Якщо варіант Nane — перевести в «Ready for test on dev» і сказати Natalia, що рішення про 8 полів у `cart_leads` зафіксоване в тікеті?

## Рішення гейту 03.11
- `cart_leads` — 8 ключів зі знімка (Nane); решта полів картки — окрема BE-таска поза тікетом.
- `list_price` add-on ліда — як дасть кошик; на dev фіксуємо значення і кажемо Nane.
- Рішення Nane в Jira і перехід у «Ready for test on dev» — у FE-Impact на кроці Push.
