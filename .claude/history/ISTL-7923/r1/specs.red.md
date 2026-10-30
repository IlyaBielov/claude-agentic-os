## round 1 · 2026-10-30T11:45Z
Compile-only stubs (implementer replaces): `cart.helpers.ts` (`holdSurcharge`, `cartLineAmounts`, `topCartLeads`, `ICartLeadEvent`), `shared/utils/lead-card-event-fields.ts` (`leadCardEventFields`, `ILeadCardEventFields`).

- `shopping-cart/leads-cart/cart.helpers.spec.ts` (AC1, AC2, AC4 rows) — red: stubs throw "not implemented".
- `shopping-cart/cart-datalayer.service.spec.ts` (new describe) — AC1 empty cart, 4 lines, click-time state: red, `cart_leads` undefined. Hold-option click `hold_price: 33`: guard, green (behavior exists on main).
- `lead-checkout/features/analytics.feature.spec.ts` (AC3, real LeadCheckoutStore with faked services, price responses driven by Subjects) — red on assertions: no `amount_due`/`charged_to_card`, event fires before the repriced response, no `user_added_coupon`; getCouponById error leaves isInitialLoading true. Variant B also at feature level (minimal signalStore). Plan's HttpTestingController replaced by LeadsService/CouponsService fakes.
- `shared/utils/lead-card-event-fields.spec.ts` (AC4) — red: stub throws.
- `upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.spec.ts` (AC4) — red: no amount_due / card fields.

## round 2 · 2026-10-30T13:00Z
- `shopping-cart/leads-cart/cart.helpers.spec.ts` (AC1 · Елемент масиву…): city/state null → `lead_location` 'UT'/'Layton'. Red: got 'null, UT'.
- `lead-checkout/features/analytics.feature.spec.ts` (AC3): (a) price refetch fails after manual coupon → no `user_added_coupon` (red: 1 event with stale amount_due); (b) store state has no `popupViewTracked`/`trackedCouponId` (red: keys present); (c) «Відхилений купон події не дає» rewritten: after the rejected code a valid NEXT70 must give exactly one `user_added_coupon` — red on origin/main (no event), prove-new green.
- `upsells-offer/...-upsells-datalayer.service.spec.ts` (AC4): `coupon_price: null` → `amount_due` 118. Red: got null.
- AC4 deep-relative-import item: not specced (import path, no runtime behavior; lint/review).

## round 3 · 2026-10-30T14:00Z
- `lead-checkout/features/analytics.feature.spec.ts` (AC3, block «Ручний купон дає одну подію із сумою після купона», new `When the price refetch fails and the same coupon is entered again`): popup $118 -> NEXT70 -> price 500 -> NEXT70 again -> price 200 {35}; expects exactly one `user_added_coupon` with amount_due 35. Red on assertion: got 0 events (failed-price coupon counted as seen by distinctUntilChanged).

## round 4 · 2026-10-30T15:00Z
- `lead-checkout/features/analytics.feature.spec.ts` (AC3, block «Ручний купон дає одну подію із сумою після купона», new `When the URL coupon price refetch failed before the popup event and the user then enters another coupon`): URL NEXT70 -> price 118 -> price 500 -> popup event -> OTHER -> price 50; expects exactly one `user_added_coupon`. Red on assertion: got 0 events (first user coupon eaten by skip(1)).
