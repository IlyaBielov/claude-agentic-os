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

## Known gaps (deliberate, not yet derivable)
- `refund_policy` and `page_number` are not derivable from `ICartThankYouItem` (needs BE `listed` per
  line) and are therefore absent from `products[]`.
- The canonical tracking plan (`Events ISTL - Events Platform.csv`, row 72 `payments · purchase`)
  documents zero cart events; `event_category: 'cart'` was chosen per its Dynamic-surface rule.
