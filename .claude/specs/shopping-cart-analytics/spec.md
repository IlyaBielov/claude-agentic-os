# Capability: Shopping cart analytics
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7399. **Scope note:** this spec covers only the cart checkout's `purchase` event.
The eight pre-existing `event_category: 'cart'` events (incl. `cart_start_checkout_click`) and the
single-lead Buy-now `purchase` (`event_category: 'checkout'`) are deployed but not yet described here.
Certify was user-skipped for ISTL-7399, so no unit spec files exist — every requirement below was
certified by runtime dataLayer capture instead.

## Requirements

### Requirement: Cart purchase event on thank-you ready
The cart checkout SHALL push exactly one `purchase` custom_event to the dataLayer when the thank-you
page's data loads successfully (`status: 'ready'`), carrying top-level aggregates (`transaction_id` =
cartId, `price` = summary.chargedTotal, `purchase_type: 'lead_purchase'`, `product_name: 'lead'`,
`event_category: 'cart'`, `coupon_name`, payment-method split) plus a `products[]` array — never N
per-lead events.

#### Scenario: Multi-lead cart purchase pushes one aggregated event
- Given a thank-you DTO for cart `c1` with 2 purchased items, `chargedTotal: 76`, and applied coupon `SAVE10`
- When the thank-you store transitions to `ready`
- Then exactly one dataLayer event is pushed with `event_name: 'purchase'`, `transaction_id: 'c1'`, `price: 76`, `purchase_type: 'lead_purchase'`, `product_name: 'lead'`, `event_category: 'cart'`, `coupon_name: 'SAVE10'`, and `products.length === 2`

#### Scenario: Multiple applied coupons are joined into one dimension
- Given a thank-you DTO whose `summary.appliedCouponCodes` is `['SAVE10', 'CCLUB5']`
- When the purchase event is pushed
- Then `coupon_name` is `'SAVE10, CCLUB5'`
- And given `appliedCouponCodes` is empty, `coupon_name` is null

#### Scenario: Payment method split derived from summary.take_from
- Given a thank-you DTO whose `summary.take_from` is `{ balance: 20, card: 56, balances: { balance_bonus: 20, balance_card: 0 } }`
- When the purchase event is pushed
- Then it carries `payment_method: 'balance, card'`, `payment_method_balances: 'bonus'`, `balance_payment: 20`, `card_payment: 56`
- And given `take_from` is null, `payment_method` and `payment_method_balances` are null

#### Scenario: Failed/pending/error loads push nothing
- Given the thank-you load ends `pending` (425 budget exhausted) or `failed` (404)
- When the store settles
- Then no `purchase` event is pushed

_Provenance:_ ISTL-7399 · verify · `/cart/thank-you?cartId` dataLayer capture (FE-stubbed cart service)

### Requirement: Products array carries purchased lines only
The `purchase` event's `products[]` SHALL contain one element per cart line with `purchaseResult ===
'purchased'` — shaped `{ lead_id, lead_location, lead_type, lead_provider, deal_score, price,
quantity: 1, order_id }` with `lead_location` formatted state-first (`"UT, Layton"`) to match the
deployed single-lead purchase event — excluding skipped, failed, and pending lines; and when no line is
purchased (or `successCount === 0`) the event SHALL not be pushed at all.

#### Scenario: Skipped and pending lines are excluded
- Given a thank-you DTO with items: one `purchased`, one `skipped`, one `pending`
- When the purchase event is pushed
- Then `products` has exactly 1 element, for the purchased line, with its `lead_id`, `order_id`, `quantity: 1`

#### Scenario: Lead location is state-first
- Given a purchased item with `state: 'UT'` and `city: 'Layton'`
- When the purchase event is pushed
- Then that product element has `lead_location: 'UT, Layton'`

#### Scenario: Discounted line reports the charged price
- Given a purchased item with `price: 255`, `couponPrice: 155`, `discount: 100`
- When the purchase event is pushed
- Then that product element has `price: 155`
- And a purchased item with `discount: 0` reports its base `price`

#### Scenario: Null deal score passes through
- Given a purchased item whose `predictorRate` is absent
- When the purchase event is pushed
- Then that product element has `deal_score: null` and the event still fires

#### Scenario: Zero purchased lines pushes nothing
- Given a thank-you DTO with `successCount: 0` and no purchased items
- When the store transitions to `ready`
- Then no `purchase` event is pushed and the once-per-cart guard is NOT consumed

_Provenance:_ ISTL-7399 · verify · `/cart/thank-you?cartId` dataLayer capture (FE-stubbed cart service)

### Requirement: Purchase event fires once per cart per session
The cart purchase event SHALL be deduplicated per `cartId` within the browser session
(sessionStorage, accessed via `DOCUMENT`), so reloading, back-navigating to, or deep-linking
`/cart/thank-you?cartId` does not re-report the transaction.

#### Scenario: Reload of the thank-you page does not re-fire
- Given the purchase event already fired for cart `c1` in this session
- When the thank-you data for `c1` loads `ready` again
- Then no second `purchase` event is pushed

#### Scenario: A different cart still fires
- Given the purchase event fired for cart `c1`
- When the thank-you data for cart `c2` loads `ready` with purchased lines
- Then a `purchase` event for `c2` is pushed

_Provenance:_ ISTL-7399 · verify · `/cart/thank-you?cartId` reload round-trip (sessionStorage guard)

### Requirement: AppsFlyer forwarder compatibility
The cart purchase payload SHALL carry top-level `price` (= `summary.chargedTotal`) and top-level
`lead_id` (= `firstSuccessLeadId`) so the existing `event_name === 'purchase'` AppsFlyer forwarding
(`trackPurchase({ revenue, contentId })`) receives defined values without modification.

#### Scenario: Top-level scalars present alongside products
- Given a thank-you DTO with `firstSuccessLeadId: 'L1'` and `chargedTotal: 76`
- When the purchase event is pushed
- Then top-level `lead_id === 'L1'` and top-level `price === 76` (in addition to the `products[]` array)

_Provenance:_ ISTL-7399 · verify · `/cart/thank-you?cartId` dataLayer capture (AppsFlyer forwarder path)

### Requirement: Cart events carry the top leads snapshot
The cart `cart_page_view` and `cart_start_checkout_click` events SHALL carry `cart_leads` — the up to three active cart lines with the highest `list_price`, read synchronously from the cart store at the moment the event fires, each exactly `{ lead_id, lead_location, lead_type, deal_score, list_price, amount_due, hold_extra, verification }` built from the cart snapshot alone (no lead fetch, no provider fields) — while `cart_leads_count` and every existing property stay unchanged.

#### Scenario: П'ять лідів дають три в масиві і п'ять у лічильнику
- Given завантажений кошик із 5 активними рядками з `base_price` 119, 212, 314, 150, 90 · When фаєриться `cart_page_view` (після завершення loadCart, `leads-cart.component.ts:101-114`) · Then `event_properties.cart_leads.length === 3`, `cart_leads[0].list_price === 314`, `[1] === 212`, `[2] === 150`, `cart_leads_count === 5`, `page_name === 'shopping_cart'`, `cart_total`, `cart_subtotal`, `cart_membership_charge` присутні як раніше; у Network жодного `GET /api/leads/id/:id`

#### Scenario: Один лід дає масив з одного елемента
- Given кошик з 1 рядком · When натиснуто «Continue to checkout» (`leads-cart-summary.component.ts:140-143`) · Then `cart_start_checkout_click` має `cart_leads.length === 1` і `cart_leads_count === 1`

#### Scenario: Три і чотири ліди на межі зрізу
- Given кошик із 3 рядками (119, 212, 314) · When `cart_page_view` · Then `cart_leads.length === 3`, `cart_leads_count === 3`, порядок 314, 212, 119; And Given кошик із 4 рядками (119, 212, 314, 150) · Then `cart_leads.length === 3` без 119, `cart_leads_count === 4`

#### Scenario: Рівні ціни зберігають порядок кошика
- Given 4 рядки з `base_price` 200 (A), 200 (B), 200 (C), 150 (D) у такому порядку · When `cart_page_view` · Then `cart_leads` = A, B, C (стабільне сортування, D відкинуто)

#### Scenario: Порожній кошик шле порожній масив
- Given кошик без рядків (загрузка завершена, `cart !== null`) · When `cart_page_view` · Then `cart_leads` дорівнює `[]`, `cart_leads_count === 0`, подія йде (як і раніше для порожнього кошика)

#### Scenario: Елемент масиву описує лід як рядок кошика
- Given рядок `{ lead: 'L1', city: 'Layton', state: 'UT', lead_status_snapshot: 'exclusive', predictor_rate: 'A+', phone_verified: true, provider_name: 'Investor Network Group', source: 'facebook' }` · When `cart_page_view` · Then елемент має рівно 8 ключів: `lead_id: 'L1'`, `lead_location: 'Layton, UT'`, `lead_type: 'exclusive'`, `deal_score: 'A+'`, `list_price`, `amount_due`, `hold_extra`, `verification: 'phone_verified'`; ключів `provider_name`, `provider_type`, `lead_source` немає; рядок без `predictor_rate` дає `deal_score: null` (DB: 82/210 active без грейду)

#### Scenario: Неактивні рядки не потрапляють у масив
- Given кошик із 2 `active` і 1 `removed` рядком · When `cart_page_view` · Then `cart_leads.length === 2`

#### Scenario: Клік чекауту несе стан кошика на момент кліку
- Given `cart_page_view` пішов з 3 рядками (A 314, B 212, C 150), потім користувач видалив A (store перезавантажив `items`) і переключив холд B на 666 · When натиснуто «Continue to checkout» · Then `cart_start_checkout_click.cart_leads` = B (з `hold_extra` для 666), C; `cart_leads_count === 2`; `cart_amount_due` = новий `payableTotal()`; `cart_page_view` повторно не йде

#### Scenario: Перевірка телефону береться зі знімка кошика
- Given два рядки: `{ phone_verified: true }` і `{ phone_verified: false }` (у знімку немає `summary`, тож `double_verified` недосяжний — `cart.model.ts:61-66`) · When `cart_page_view` · Then перший елемент має `verification: 'phone_verified'`, другий — `verification: ''`; інших значень `verification` у `cart_leads` не буває

_Provenance:_ ISTL-7923 · `cart-datalayer.service.spec.ts` · unit · ISTL-7923 · `cart.helpers.spec.ts` · unit · ISTL-7923 · `UI-CART_CHECKOUT-FLOW-01` · e2e · ISTL-7923 · `UI-CART_CHECKOUT-FLOW-02` · e2e · ISTL-7923 · `UI-CART_CHECKOUT-FLOW-03` · e2e

### Requirement: Cart events carry the amount due
Each `cart_leads` element SHALL split the line's payable price into `amount_due` (what the buyer pays for the lead at the 1-hour tier after a Coupon Club or manual coupon) and `hold_extra` (the surcharge of the hold or buyout option currently selected), with `amount_due + hold_extra` equal to the price the cart row shows, `list_price` equal to the lead's base price; and both events SHALL carry `cart_amount_due` equal to the cart's "Estimated total".

#### Scenario: Без купона сума до сплати є базовою ціною, а холд окремо
- Given рядок `{ price: 133, base_price: 119, hold_total_time: 48, discount: 0, hold_pricing_snapshot: { hold_1h_price: 119, hold_48h_price: 133, hold_exclusive_price: 152 } }` (DB-зразок) · When `cart_page_view` · Then елемент має `list_price: 119`, `amount_due: 119`, `hold_extra: 14`

#### Scenario: Unlimited hold без купона
- Given рядок `{ price: 242, base_price: 189, hold_total_time: 666, discount: 0, hold_pricing_snapshot: { shared_price: 189, hold_48h_price: 212, hold_exclusive_price: 242 } }` (DB-зразок) · When `cart_page_view` · Then `list_price: 189`, `amount_due: 189`, `hold_extra: 53`

#### Scenario: Тариф 1 Hour дає нульову доплату
- Given рядок `{ price: 119, base_price: 119, hold_total_time: 1, discount: 0 }` · When `cart_page_view` · Then `amount_due: 119`, `hold_extra: 0`

#### Scenario: Buyout на sale-ліді є доплатою за опцію
- Given sale-рядок `{ price: 278, base_price: 129, buyout: true, hold_total_time: 0, discount: 0, hold_pricing_snapshot: { shared_price: 129, buyout_price: 278 } }` · When `cart_page_view` · Then `list_price: 129`, `amount_due: 129`, `hold_extra: 149`; той самий рядок із `buyout: false`, `price: 129` → `hold_extra: 0`

#### Scenario: Ручний купон при buyout знижує лише базу
- Given sale-рядок `{ price: 278, base_price: 129, buyout: true, coupon_price: 184, discount: 94, applied_coupon_source: 'manual', hold_pricing_snapshot: { buyout_price: 278 } }` (`coupon-pricing.util.ts:67-72`: 35 + 149) · When `cart_page_view` · Then `amount_due: 35`, `hold_extra: 149`, сума = 184

#### Scenario: Учасник Coupon Club платить плоску ціну і холд безкоштовний
- Given рядок `{ price: 330, base_price: 295, coupon_price: 155, discount: 175, applied_coupon_source: 'cclub_global', hold_total_time: 48 }` (DB-зразок; купон `EXCLUSIVE` 99% + `lead_min_price 155`) · When `cart_page_view` · Then `amount_due: 155`, `hold_extra: 0`, `list_price: 295`

#### Scenario: Не-клемпнутий CClub-купон не піднімає amount_due над list_price
- Given рядок `{ price: 330, base_price: 295, coupon_price: 310, discount: 20, applied_coupon_source: 'cclub_personal', hold_total_time: 666 }` (відсотковий купон без `lead_min_price`, гіпотетичний конфіг) · When `cart_page_view` · Then `amount_due: 295`, `hold_extra: 15`, сума = 310

#### Scenario: CClub-locked рядок 48 після ISTL-7911
- Given рядок `{ hold_total_time: 48, coupon_locked_by_hold: true, applied_coupon_source: 'cclub_personal', price: 330, base_price: 295, coupon_price: 155, discount: 175 }` і `HOLD_OPTIONS` без 48 (`origin/dev:cart-options.constants.ts`) · When `cart_page_view` · Then `amount_due: 155`, `hold_extra: 0`, `list_price: 295` — без throw, без `NaN`

#### Scenario: Ручний купон ділиться пропорційно до тарифу
- Given рядок `{ price: 133, base_price: 119, coupon_price: 40, discount: 93, applied_coupon_source: 'manual', hold_total_time: 48 }` · When `cart_page_view` · Then `amount_due: 36`, `hold_extra: 4` і `amount_due + hold_extra === 40`

#### Scenario: Фіксований ручний купон ділиться пропорційно
- Given рядок `{ price: 133, base_price: 119, coupon_price: 113, discount: 20, applied_coupon_source: 'manual', hold_total_time: 48, hold_pricing_snapshot: { hold_1h_price: 119, hold_48h_price: 133 } }` (фіксований купон −$20; `amount_type` у рядку відсутній — `cart-item.dto.ts:135-210`) · When `cart_page_view` · Then `amount_due: 101`, `hold_extra: 12`, `amount_due + hold_extra === 113` (BE-істина 99 + 14 недосяжна без `amount_type` — Decisions)

#### Scenario: Невідомий тариф холду дає нульову доплату
- Given рядок з `hold_total_time: 1` або `hold_pricing_snapshot: null` · When `cart_page_view` · Then `hold_extra: 0`, `amount_due` дорівнює ціні рядка (`coupon_price` при `discount > 0`, інакше `price`)

#### Scenario: Сума кошика є підсумком «Estimated total»
- Given `summary.total_charge: 300`, `summary.payable_total: 389` (членство в апселі) · When `cart_page_view` і `cart_start_checkout_click` · Then обидві події мають `cart_amount_due: 389` і `cart_total: 300`; без `payable_total` → `cart_amount_due === total_charge`

#### Scenario: Доплата за холд у кліку опції не змінюється
- Given рядок з `hold_total_time: 666`, `hold_pricing_snapshot: { shared_price: 119, hold_exclusive_price: 152 }` · When `holdOptionClick(item)` · Then `cart_lead_hold_option_click.hold_price === 33` (як до змін: `cart-datalayer.service.ts:249-254`)

#### Scenario: Legacy 48-рядок на dev, подія після авто-перемикання
- Given змержене з `dev` дерево (ISTL-7911), кошик із рядком 48 без CClub-лока · When `/cart` завантажено і PATCH 48→666 у польоті (`holdSwitchingIds` непорожній) · Then `cart_page_view` ще не пішов; після відповіді PATCH подія йде один раз з `hold_total_time`-значеннями після перемикання, `amount_due + hold_extra` = ціна рядка, яку показує кошик

_Provenance:_ ISTL-7923 · `cart-datalayer.service.spec.ts` · unit · ISTL-7923 · `cart.helpers.spec.ts` · unit · ISTL-7923 · `UI-CART_CHECKOUT-FLOW-01` · e2e · ISTL-7923 · `UI-CART_CHECKOUT-FLOW-02` · e2e · ISTL-7923 · `UI-CART_CHECKOUT-FLOW-03` · e2e · ISTL-7923 · verify · running app `/cart` під `ilya-*` акаунтом-учасником CClub, змержене з `origin/dev` дерево , `/cart` під свіжим користувачем з рядком 48 і throttling мережі

## Known gaps (deliberate, not yet derivable)
- `refund_policy` and `page_number` are not derivable from `ICartThankYouItem` (needs BE `listed` per
  line) and are therefore absent from `products[]`.
- The canonical tracking plan (`Events ISTL - Events Platform.csv`, row 72 `payments · purchase`)
  documents zero cart events; `event_category: 'cart'` was chosen per its Dynamic-surface rule.
