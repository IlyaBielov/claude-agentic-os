# Capability: Lead checkout analytics
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: Payment popup view carries the amount due
The single-lead checkout `payment_popup_view` SHALL carry `amount_due` — the lead's price at the 1-hour tier after the automatically applied coupon or Coupon Club price, before any hold — and `charged_to_card` — the amount the card is charged for the pre-selected hold after balances, as the "Charged to card today" row shows it at that moment (`null` when the price response failed); keep `price` equal to the list price; and SHALL fire exactly once, when the initial coupon check and its price refetch have settled (`isInitialLoading` and `holdTimeLoading` both false).

#### Scenario: Не-учасник без купона бачить базову ціну
- Given `/leads/price` відповів `{ sale_price: 256, hold_time_48h_price: 287 }`, купон не застосовано (`checkAndApplyCoupon` → `setIsInitialLoading(false)`, `coupon.feature.ts:406`) · When попап відкрито · Then у `window.dataLayer` рівно одна `payment_popup_view` з `amount_due: 256`, `price: 256`, решта полів (`popup_name`, `lead_id`, `lead_type`, `deal_score`) як раніше

#### Scenario: Учасник Coupon Club бачить плоску ціну, а price лишається list price
- Given перша відповідь `/leads/price` `{ sale_price: 256 }` (`originalPrice` = 256), після автокупона CClub (`getCouponByCouponClub` → `getCouponById` → `getCouponByCode` → `getLeadPrice`) друга відповідь `{ sale_price: 29, hold_time_48h_price: 29 }` · When купон застосовано і друга відповідь прийшла · Then єдина `payment_popup_view` має `amount_due: 29` і `price: 256`; між `setIsInitialLoading(false)` (:172-174) і другою відповіддю подія не фаєрилась (`holdTimeLoading` true з `:431`)

#### Scenario: Варіант B (dev, ISTL-7853), перший запит із холдом 666
- Given стан store після першого `/leads/price` з `selectedHoldTime` 666: `leadPrices: { sale_price: 256, hold_time_exclusive_price: 320, take_from: { balance: 0, card: 320 } }`, `leadPrice: 320` · When settle-умова виконана · Then єдина `payment_popup_view` має `amount_due: 256` (1-годинний тариф, не 320), `price: 256`, `charged_to_card: 320` (преселект 666 — `leadPrice.js:391`)

#### Scenario: Купон з URL не-учасника врахований
- Given `?coupon=NEXT70`, `getCouponByCode` прийняв купон, `/leads/price` → `{ sale_price: 35 }` при базі 118 · When друга відповідь прийшла · Then `amount_due: 35`, `price: 118`

#### Scenario: Кожна кінцева гілка автокупона дає рівно одну подію
- Given одна з гілок: URL-купон «not acceptable» (:163-166) · URL-купон 4xx (:176-184) · CClub personal прийнято · CClub без купона для статусу → global coupon знайдено · global список порожній (:293-298) · `getCouponById` повернув купон без `code` (:264-269) · `getCouponById` error (:272-275, після фіксу) · When гілка завершилась · Then `setEvent('payment_popup_view')` викликано рівно один раз; `amount_due` = `leadPrices.sale_price` на момент події

#### Scenario: Помилка повторного запиту ціни не глушить подію
- Given купон прийнято, другий `/leads/price` впав (`leadPrices: null`, `holdTimeLoading: false`, `lead-checkout.store.ts:477-479`) · When помилка оброблена · Then `payment_popup_view` іде один раз з `amount_due` = `leadPrice()` (останнє відоме), `charged_to_card: null`, і не кидає

#### Scenario: Купон, введений у попапі, не повторює подію
- Given `payment_popup_view` уже пішов · When користувач вводить код у полі купона (`lead-checkout-payment.component.ts:236` або `lead-checkout-order-summary-coupon.component.ts:90` → `getCouponByCode` → `getLeadPrice`, `holdTimeLoading` true→false) · Then другого `payment_popup_view` немає (`popupViewTracked`), `user_added_coupon` як раніше

#### Scenario: Гість отримує подію без очікування
- Given гостьовий чекаут (`isGuest`, FIRST90, `lead-checkout.store.ts:1302-1307`) · When store ініціалізовано (`setIsInitialLoading(false)` :1305) · Then `payment_popup_view` іде одразу один раз з `amount_due` = `guestLeadPrices.sale_price` і `charged_to_card` = `guestLeadPrices.take_from.card` (:265, = `coupon_price ?? price`), без падіння — гард коду; у Customer.io гостьова подія не йде (`user_id: null`, Pavlo 30.10)

#### Scenario: Charged to card today потрапляє в charged_to_card
- Given `/leads/price` відповів `{ sale_price: 256, hold_time_48h_price: 287, take_from: { balance: 0, card: 287 } }`, преселект холду 48h, купона немає · When попап відкрито · Then єдина `payment_popup_view` має `amount_due: 256`, `price: 256`, `charged_to_card: 287` — число рядка «Charged to card today» (`...-breakdown.component.ts:16-18`)

#### Scenario: Баланс покриває ціну, з картки нічого
- Given `/leads/price` → `{ sale_price: 256, hold_time_48h_price: 287, take_from: { balance: 287, card: 0 } }` · When попап відкрито · Then `charged_to_card: 0`, `amount_due: 256`

#### Scenario: Частина з балансу, решта з картки
- Given `take_from: { balance: 100, card: 187 }` при `hold_time_48h_price: 287` (`leadPrice.js:389`) · When попап відкрито · Then `charged_to_card: 187`; для учасника CClub з другою відповіддю `{ sale_price: 29, hold_time_48h_price: 29, take_from: { balance: 0, card: 29 } }` → `amount_due: 29`, `charged_to_card: 29`, `price: 256`

_Provenance:_ ISTL-7923 · `analytics.feature.spec.ts` · unit · ISTL-7923 · `UI-LEADFEED-FLOW-06` · e2e · ISTL-7923 · `UI-LEADFEED-FLOW-07` · e2e · ISTL-7923 · `UI-LEADFEED-FLOW-08` · e2e · ISTL-7923 · verify · running app `/leads` під `ilya-*` акаунтом-учасником CClub, running app `/leads` під `ilya-*` акаунтом з ненульовим Money Balance

### Requirement: Payment popup view carries the lead card fields
Every lead-purchase `payment_popup_view` (checkout from the feed, from `/buy-lead/:id`, and the upsell lead popup) SHALL carry the twenty lead card fields — the thirteen required ones and `beds`, `baths`, `sqft_range`, `property_type`, `buyers_in_city`, `buyers_in_county`, `orders_count` — derived from the lead exactly as the new lead card renders them, `null` where the lead has no data.

#### Scenario: Partner-лід з усіма полями картки
- Given лід `{ provider: { _id, name: 'Investor Network Group', is_internal: false, quality_score: { level: 'strong', rank: 'top_25', orders_count: 10 } }, source: 'Facebook', phone_verified: true, listed: false, lead_details: [{ field: 'goal', value: 'Relocating; No longer renting out' }, { field: 'sell_fast', value: 'ASAP' }, { field: 'occupied', value: 'Vacant' }, { field: 'repairs', value: 'No renovation needed: move-in ready' }, { field: 'bedrooms', value: '3 Bedroom' }, { field: 'bathrooms', value: '1.5 Bathroom' }, { field: 'square', value: '1000 - 1500' }, { field: 'multifamily', value: 'Single family' }], buyers_in_city: 42, buyers_in_county: 120, price: 306, coupon_price: 199 }` · When `payment_popup_view` · Then подія має 20 ключів: 13 як раніше (`provider_type: 'partner'` … `discount_pct: 35`) і `beds: '3'`, `baths: '1.5'`, `sqft_range: '1000 - 1500'`, `property_type: 'Single family'`, `buyers_in_city: 42`, `buyers_in_county: 120`, `orders_count: 10`

#### Scenario: In-house лід з подвійною перевіркою
- Given лід `{ provider: { _id, is_internal: true, name: 'QA provider (do not remove, DL)', quality_score: null }, phone_verified: true, summary: { summary: '<p>Seller said…</p>' }, source: 'Triple Verified Call Leads', listed: true }` (BE для внутрішнього провайдера завжди `quality_score: null` — `provider_score.service.js:64`) · When `payment_popup_view` · Then `provider_type: 'in_house'`, `provider_name: ''`, `provider_level: null`, `provider_rank: null`, `verification: 'double_verified'`, `lead_source: 'Triple Verified Call Generated'`, `off_market: false` і `orders_count: null` (`quality_score: null`)

#### Scenario: Відсутні дані дають порожні значення, а не падіння
- Given лід без `provider`, без `lead_details`, `coupon_price >= price`, `phone_verified: false`, `source: 'call'` · When `payment_popup_view` · Then `provider_type: 'partner'`, `provider_level: null`, `provider_rank: null`, `verification: ''`, `lead_source: ''`, чотири seller-поля `null`, `coupon_club_price: null`, `discount_pct: null`; partner-провайдер з `quality_score: null` дає `provider_level: null` (картка показує «Not rated yet», `provider-view.ts:26`) і `beds`, `baths`, `sqft_range`, `property_type`, `buyers_in_city`, `buyers_in_county`, `orders_count` дорівнюють `null`

#### Scenario: Старі й нові назви полів форми дають одні й ті самі beds/baths/property_type
- Given лід A з `lead_details: [{ field: 'bedrooms', value: '4 Bedroom' }, { field: 'bathrooms', value: '2.5 Bathroom' }, { field: 'multifamily', value: 'Multi family' }]` і лід B з `premium_details: [{ field: 'beds', value: '3' }, { field: 'baths', value: '2' }, { field: 'property_type', value: 'Townhouse' }]` (обидві форми живуть на dev: 279 проти 50 із 500) · When `leadCardEventFields` · Then A → `beds: '4'`, `baths: '2.5'`, `property_type: 'Multi family'` (`lead-params-ab.ts:95,103`); B → `beds: '3'`, `baths: '2'`, `property_type: 'Townhouse'`; лід з обома назвами бере поле картки (`bedrooms`/`multifamily`)

#### Scenario: Чекаут із /buy-lead/:id несе ті самі поля
- Given сторінка `/buy-lead/<id>` (застосунок): лід прийшов з `GET /leads/id/:id` (`leads-list.component.ts:773-775`), BE додав `provider.quality_score` (`leads.js:2413`), купонну ціну (`:2414`), `summary` (`:2375`) · When попап відкрито · Then `payment_popup_view` має всі 20 ключів зі значеннями, що збігаються з карткою того ж ліда в стрічці

#### Scenario: Апсел-лід на екрані завершення несе суму й поля картки
- Given `upsaleLeadPopupView(lead, isRecommended, orderId)` з лідом `{ price: 118, coupon_price: 29, upsale_price: undefined, provider: {...partner}, ... }` · When подія пушиться · Then `payment_popup_view` має `amount_due: 29`, `price: 118`, 20 полів картки (відсутні в апсел-ліді `lead_details`/`buyers_in_*` → `null`), і наявні `popup_name: 'leadfeed-lead-checkout-upsale'`, `purchase_type: 'lead_purchase'`, `transaction_id`, `is_recommended` без змін; з `upsale_price: 59` → `amount_due: 59`

_Provenance:_ ISTL-7923 · `lead-card-event-fields.spec.ts` · unit · ISTL-7923 · `lead-checkout-order-complete-upsells-datalayer.service.spec.ts` · unit · ISTL-7923 · verify · `new UI-LEADFEED-FLOW` · `pages/lead-feed/lead-checkout.dialog.ts`, `pages/lead-feed/leads-feed.page.ts`, `playwright-cli -s=ISTL-7923-buylead`: `/buy-lead/<id>?token=<jwt ilya-wholesaler>` на serve + Network `GET /api/leads/id/<id>`

### Requirement: Coupon added event carries the price after the coupon
The single-lead checkout SHALL push `user_added_coupon` exactly once per coupon the user enters in the popup, after the price refetch for that coupon has settled, carrying `coupon_code`, `coupon_name`, `lead_id` and `amount_due` — the 1-hour-tier price after the coupon — and SHALL NOT push it for a coupon applied automatically at popup open.

#### Scenario: Ручний купон дає одну подію із сумою після купона
- Given попап відкрито (`payment_popup_view` пішов), лід $118, `trackedCouponId === null` · When користувач вводить `NEXT70` у полі купона (`...-order-summary-coupon.component.ts:90`) або підтверджує «applied» у діалозі попередження (`lead-checkout-payment.component.ts:236`) → `getCouponByCode` → `/coupons/code` 200 → `/leads/price` → `{ sale_price: 35, take_from: {...} }` · Then рівно одна `user_added_coupon` з `coupon_code: 'NEXT70'`, `coupon_name: 'NEXT70'`, `lead_id` ліда, `amount_due: 35`; до відповіді `/leads/price` події немає (`holdTimeLoading` true з `:431`)

#### Scenario: Автокупон при відкритті не є доданим користувачем
- Given `?coupon=NEXT70` або учасник CClub: автокупон застосовано в `onInit` до settle-ефекту · When `payment_popup_view` пішов · Then `user_added_coupon` не фаєриться, `trackedCouponId` = id автокупона; `amount_due` попапу вже зі знижкою

#### Scenario: Відхилений купон події не дає
- Given попап відкрито · When введений код повертає «not acceptable» (`coupon.feature.ts:163-166`), 4xx (`:176-184`) або купон без `_id` (`:167-169`) · Then `coupon()` лишається `null`, `user_added_coupon` немає, `payment_popup_view` вдруге не йде

#### Scenario: Зняти й додати знову дає нову подію
- Given купон `NEXT70` застосовано вручну (подія пішла) · When користувач знімає купон (`removeCoupon` :114-120 → `coupon: null`) і вводить `NEXT70` знову · Then друга `user_added_coupon` з тим самим `coupon_code` і новим `amount_due`; між зняттям і повторним вводом подій немає

_Provenance:_ ISTL-7923 · `analytics.feature.spec.ts` · unit · ISTL-7923 · `UI-LEADFEED-FLOW-06` · e2e · ISTL-7923 · `UI-LEADFEED-FLOW-07` · e2e · ISTL-7923 · `UI-LEADFEED-FLOW-08` · e2e
