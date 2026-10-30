# ISTL-7923 — Add the lead list and amount due to the cart and checkout events (for abandoned-cart emails)

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-30** · PR [#975](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/975) → `dev` · branch `feature/ISTL-7923-add-lead-list-amount-due` · commit `0092765e2`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Customer.io starts the abandoned-cart and abandoned-checkout emails from our browser events, and those events carried only counts, totals and the list price. Now:

- `cart_page_view` and `cart_start_checkout_click` carry `cart_leads` — up to 3 active cart lines, highest list price first, each `{ lead_id, lead_location, lead_type, deal_score, list_price, amount_due, hold_extra, verification }` — plus `cart_amount_due` (the cart's Estimated total). `cart_leads_count` and all existing properties are unchanged.
- `payment_popup_view` (single-lead checkout, including `/buy-lead/:id` and the upsell lead on the order-complete screen) carries `amount_due` (price after Coupon Club or coupon, before hold and balance), `charged_to_card` (the Charged to card today amount for the pre-selected hold, after balance) and 20 lead card fields: `provider_type`, `provider_name`, `provider_level`, `provider_rank`, `verification`, `off_market`, `lead_source`, `seller_motivation`, `selling_urgency`, `occupancy`, `repair_scope`, `coupon_club_price`, `discount_pct`, `beds`, `baths`, `sqft_range`, `property_type`, `buyers_in_city`, `buyers_in_county`, `orders_count`. `price` stays the list price. The event now fires once, after the automatic coupon and its price request have settled.
- `user_added_coupon` is sent again (it had no caller): once per coupon the user enters in the checkout, after the new price arrives, with `coupon_code`, `coupon_name`, `lead_id` and `amount_due` after the coupon. Automatically applied coupons do not send it.

ISTL-7924 (events from the mobile app webview) shipped in the same PR: the web part emits the same events inside the webview session; see Context.

## Why it was built this way
- **`cart_leads` uses only the cart snapshot.** `GET /cart` stores a snapshot per line without provider level, seller details or an in-house flag, and the provider name of an in-house lead is its real internal name. Marketing asked to ship the snapshot fields now and to send no provider fields at all rather than an internal name; the remaining card fields for the cart need a cart-service change (separate ticket). Loading every cart lead from `GET /leads/id/:id` was considered and dropped.
- **Two amounts on the checkout event.** Charged to card today includes the selected hold and subtracts balance (a member with a $29 lead and $50 balance is charged $0), so it cannot be the lead price in an email. `amount_due` keeps the cart's meaning; `charged_to_card` is the card charge, read from the same `/leads/price` response the popup renders.
- **`payment_popup_view` waits for the price.** For a Coupon Club member or a URL coupon the first price is replaced by a second `/leads/price` call; firing at popup open would send the pre-coupon price. The event fires once when the initial coupon check and its price request are both done; a failed price request still sends it with the last known price.
- **`user_added_coupon` only after a priced coupon.** A coupon whose price request failed is not counted, so entering it again (or the next successful price) still sends one event with the right amount. The coupon present when the popup settles is the baseline and never sends.
- **Shared helpers.** `getProviderView`, `isDoubleVerifiedLead`, `splitCallSummary` and `transformParamText` moved from the lead card feature to `src/app/shared/utils` so the event fields are computed exactly as the card renders them.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
None — event data only; nothing on screen changes.

## Visual changes
None.

## Risk & regressions
- `payment_popup_view` now fires after the price settles, not at popup open: a session closed before the price arrives sends no event (before, it sent one with the pre-coupon price).
- A first `/leads/price` failure leaves the checkout loading and no popup analytics is sent — as before.
- Merge into `dev`: `lead-checkout.store.ts`, `lead-item-presentation.feature.ts` and `cart-datalayer.service.spec.ts` also changed on `dev` (ISTL-7911, ISTL-7853). On `dev` the cart auto-switches legacy 48-hour lines to Unlimited on load; `cart_page_view` should wait for that switch so the event carries the final hold.
- The cart split of `amount_due` / `hold_extra` for a fixed-amount manual coupon is proportional (the cart line does not say whether the coupon is fixed or percentage); the sum always equals the line price.
- No feature flag. Cart events need the cart feature enabled, as before.

## How to verify
On `dev`, with GTM Preview or the browser console (`window.dataLayer`):

1. Wholesaler with 5 leads in the cart → open `/cart` → the last `cart_page_view` has 3 `cart_leads` in descending `list_price`, `cart_leads_count: 5`, `cart_amount_due` equal to Estimated total; each line's `amount_due + hold_extra` equals its price in the cart.
2. Coupon Club member → Buy on a lead → one `payment_popup_view` with `amount_due` = the flat member price, `price` = the crossed-out list price, `charged_to_card` = Charged to card today.
3. Non-member, open `/leads?coupon=<public coupon>` → Buy → `amount_due` = the price after the coupon, `price` = the price before it.
4. In the checkout, type a coupon → exactly one `user_added_coupon` with `coupon_code`, `lead_id` and `amount_due` = the new Lead Price.
5. In-house lead → `payment_popup_view` has `provider_type: in_house`, `provider_name` empty, `provider_level` null; partner lead → its name, level and rank.
6. App (or iOS UA) via `/buy-lead/<id>?token=<jwt>&platform=ios` → `user_initialize` with `user_id` comes before `payment_popup_view`.
7. Customer.io activity log of the test account shows the new properties on these events.

Unit suite green; new browser tests UI-CART_CHECKOUT-FLOW-01…03 and UI-LEADFEED-FLOW-06…08.

## Context for whoever picks this up next
- The Customer.io tag lives in GTM (GTM-MLSZKJV), not in this repo. It identifies people by `user_id` and fires only for events with `event_properties` and a logged-in user, so guest events never reach Customer.io.
- **ISTL-7924 (app webview):** the app's lead feed and Buy button are native; the webview opens directly on `/buy-lead/:id?token&platform=ios|android`, which logs in, pushes `user_initialize` and opens the checkout on `/leads`. `lead_buy_click`, `leadfeed_page_view` and `lead_view` from the app therefore never come from the web — they need the app to send them (Customer.io SDK or API). In the webview session the web part emits `user_initialize` before `payment_popup_view`, with `user_id`, and the app blocks no scripts. Why app checkouts did not reach Customer.io is not explained by the web part; next places to look are the GTM tag and the Customer.io identify in the webview's separate cookie jar.
- From app 2.0.8 the webview opens on `app.ispeedtolead.co` instead of `.com`; GTM and Customer.io settings must not be bound to `.com`.
- Stripe is being connected to Customer.io (Sync customers from Stripe), which matches by email and writes the Stripe customer id into the person `id`; the web tag uses `user_id` as `id`, so the workflow should write the Stripe id into a separate attribute to avoid duplicate profiles.
- `cart_leads` / `amount_due` helpers: `cart.helpers.ts` (`topCartLeads`, `cartLineAmounts`, `holdSurcharge`); lead card fields: `lead-card-event-fields.ts`. Keep them in step with the lead card when the card changes.

## Entry points
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:197` — `LEAD_CHECKOUT_INITIAL_DATA`
- `src/app/shared/components/shopping-cart/cart-datalayer.service.ts:47` — `CartDatalayerService`
- `src/app/shared/components/upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.ts:14` — `LeadCheckoutOrderCompleteUpsellsDatalayerService`
- `src/app/shared/utils/lead-card-event-fields.ts:58` — `leadCardEventFields`
- `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:64` — `holdBasePrice`
- `src/app/shared/components/lead-checkout/features/analytics.feature.ts:34` — `withAnalyticsFeature`
- `src/app/pages/leads/leads-list/lead-item/features/lead-item-presentation.feature.ts:93` — `withLeadItemPresentation`
- `src/app/shared/utils/lead.utils.ts:24` — `filterLeadParams`
- `src/app/shared/components/lead-checkout/features/coupon.feature.ts:32` — `couponInitialState`
- `src/app/shared/utils/double-verified.ts:4` — `isDoubleVerifiedLead`
- `src/app/shared/utils/call-summary-parts.ts:63` — `splitCallSummary`
- `src/app/shared/utils/provider-view.ts:3` — `INTERNAL_PROVIDER_NAME`

## Files changed
- **Added (5):** `analytics.feature.spec.ts`, `cart.helpers.spec.ts`, `lead-checkout-order-complete-upsells-datalayer.service.spec.ts`, `lead-card-event-fields.spec.ts`, `lead-card-event-fields.ts`
- **Modified (10):** `lead-item-presentation.feature.ts`, `analytics.feature.ts`, `coupon.feature.ts`, `lead-checkout-features.md`, `lead-checkout.store.ts`, `cart-datalayer.service.spec.ts`, `cart-datalayer.service.ts`, `cart.helpers.ts`, `lead-checkout-order-complete-upsells-datalayer.service.ts`, `lead.utils.ts`
- **Renamed (6):** `call-summary-parts.spec.ts`, `call-summary-parts.ts`, `double-verified.spec.ts`, `double-verified.ts`, `provider-view.spec.ts`, `provider-view.ts`

<details><summary>diffstat</summary>

```
 .../features/lead-item-presentation.feature.ts     |  21 +-
 .../features/analytics.feature.spec.ts             | 650 +++++++++++++++++++++
 .../lead-checkout/features/analytics.feature.ts    |  23 +-
 .../lead-checkout/features/coupon.feature.ts       |   3 +
 .../features/lead-checkout-features.md             |   2 +-
 .../lead-checkout/lead-checkout.store.ts           |  32 +-
 .../shopping-cart/cart-datalayer.service.spec.ts   | 186 +++++-
 .../shopping-cart/cart-datalayer.service.ts        |  18 +-
 .../shopping-cart/leads-cart/cart.helpers.spec.ts  | 435 ++++++++++++++
 .../shopping-cart/leads-cart/cart.helpers.ts       |  69 +++
 ...rder-complete-upsells-datalayer.service.spec.ts | 129 ++++
 ...out-order-complete-upsells-datalayer.service.ts |   8 +
 .../utils}/call-summary-parts.spec.ts              |   0
 .../utils}/call-summary-parts.ts                   |   0
 .../utils}/double-verified.spec.ts                 |   0
 .../utils}/double-verified.ts                      |   2 +-
 .../shared/utils/lead-card-event-fields.spec.ts    | 236 ++++++++
 src/app/shared/utils/lead-card-event-fields.ts     |  98 ++++
 src/app/shared/utils/lead.utils.ts                 |  14 +
 .../utils}/provider-view.spec.ts                   |   0
 .../utils}/provider-view.ts                        |   0
 21 files changed, 1885 insertions(+), 41 deletions(-)
```
</details>
