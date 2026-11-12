# ISTL-7911 — [FE] Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B)

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-10** · PR [#1003](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1003) → `main` and [#1004](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1004) → `dev` (follow-up to [#961](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/961) and [#971](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/971)) · branch `feature/ISTL-7911-checkout-cart-remove-48-hour-2` · commit `ed29975a8`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
The 48-hour hold is gone from single-lead checkout and from the cart. An exclusive lead now has two hold options only: 1-hour (free for premium, No hold for non-premium) and Unlimited hold.

Authenticated exclusive checkout runs an A/B test on the GrowthBook flag `checkout_exclusive_variant`:
- **A** (flag false, and the fallback when GrowthBook is not ready within 5 s): a Lead hold step with two option cards before payment; Unlimited hold is preselected when the step opens (since 2026-11-10, see the update below) and adds a summary line with its price.
- **B** (flag true): checkout opens on payment with an Add unlimited hold checkbox ticked; unticking switches to the 1-hour hold and the price, Total and Pay amount follow.

Guests, sale / buy-out leads and users with the hold period hidden keep their current flow and are never counted as exposed.

In the cart, any line still on 48 hours is switched to Unlimited automatically (one request per line) and checkout stays blocked until that settles. A line pinned to 48 hours by a manual coupon has the coupon removed, the hold switched and the same coupon re-applied.

The branch is based on ISTL-7853 (new payment step, already in dev); its files appear in the lists below.

**Update 2026-10-30 (PR #971, after QA on #961):**
- Sale / buy-out checkout is back to 48 hours as AC 28 says: `/leads/price`, the coupon check, purchase attempts and the purchase `product_name` (48_hours_hold) are as before this ticket.
- `cart_lead_hold_option_click` reports `hold_price` from the current `/leads/price` answer instead of a fixed value.
- The purchase event reports `hold_total_time` the order stored (null when the order has none) and the card / balance purchase now carries `product_name` (no_hold, exclusive_hold, 48_hours_hold).
- The thank-you summary for a Coupon Club member shows the same lead price, hold line (Included) and Total as the checkout.
- Coupon error messages name the current hold options instead of the old ones.
- A `?coupon=` in the leads feed URL is no longer taken as a search filter value, so the checkout receives it.
- Unchanged on purpose: a non-premium buyer still sees No hold on the 1-hour option — the backend stores that option as 0 for non-premium buyers.

**Update 2026-11-10 (PR #1003 → main, #1004 → dev):**
- In A and in the fallback the Lead hold step now opens with Unlimited hold already selected. Before this update nothing was selected and Continue without a choice showed an error. Requested in #99-technical on 2026-11-10.
- The first `/leads/price` request in A carries `hold_time=666`; the summary shows the Unlimited hold line and the Total with it from the start, and Continue to payment works without a click.
- A coupon from the URL or from Coupon Club is now checked in A with `hold_total_time=666` when checkout opens, the same as in B.
- B, guests, sale / buy-out checkout, users with the hold period hidden, the cart and the flag itself are as before.

## Why it was built this way
- **The flag is read when checkout opens, not with the bulk feature-flag load.** Exposure must fire only for users who actually open an eligible checkout; the bulk load would count everyone.
- **The variant is resolved before the first price request.** Otherwise B would request the price twice (1, then 666) and flash A's total.
- **GrowthBook ready after 5 s is ignored** — switching A to B under an open dialog would break the step and the price.
- **One Unlimited price label for the A card, the B toggle and the summary**, taken from the current `/leads/price` answer (exclusive minus sale price). A zero difference shows Included for Coupon Club and Free otherwise, never +$0.
- **Summary lines add up to Total.** With a coupon the Unlimited line is the difference after the discount, and the Discount line is original sale minus current sale.
- **B shows Cancel order, not Go back**: B has no previous step.
- **The A preselection is set where the variant is applied, not in the step component** (2026-11-10). One price request on open (666) instead of two (1, then 666), no `cart_lead_hold_option_click` without a click, and A starts the same way B already does.
- **In A a coupon is checked with `hold_total_time=666` on open** (2026-11-10; before, it was checked without a hold until a choice was made). Checking it without a hold would show a discount on Unlimited that the payment would not give. A coupon limited to one hold still surfaces the existing confirmation dialog when the user picks the other option.
- **Cart auto-switch lives in the cart store, not in the option click handler**, so it fires no `cart_lead_hold_option_click` and no `cart_coupon_apply_click`. Lines are switched one after another; every line is locked from the start so a user choice on a waiting line is not overwritten.
- **Cart hold labels:** a line with a coupon shows the hold names without amounts — the front end knows the coupon price only for the selected hold, so any amount next to the other would be invented. Lines without a coupon show the snapshot difference as before.
- **A line pinned to 48 hours by a Coupon Club coupon stays on 48 hours and does not block checkout** — that coupon cannot be removed from the line, so the hold cannot change.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- A: the Lead hold step with a stepper (Lead hold, Payment); Unlimited hold is selected on open and Continue to payment works right away; Go back restores the choice; re-opening checkout starts on Unlimited hold again. A coupon from the URL or Coupon Club that the backend does not accept for Unlimited is not applied on open and the backend message shows under the coupon field (the same as in B).
- B: payment first, the toggle ticked; Pay is disabled while the price reloads; rapid tick / untick settles on the last state.
- A coupon valid only for one hold: picking the other option (A) or unticking (B) shows the existing dialog — cancel keeps everything, confirm removes the coupon.
- Sale / buy-out checkout: as before this ticket (48 hours in the price request, coupon check, purchase attempts and analytics) — restored on 2026-10-30.
- Coupon Club thank-you page: lead price, hold line and Total match the checkout.
- Cart: two radio options (1 Hour, Unlimited hold with Recommended); a legacy 48-hour line shows a price skeleton and a disabled checkout while it switches; if the switch fails the existing error dialog shows and checkout stays blocked until the user picks a hold. If a re-applied coupon is not valid for Unlimited, the message says it was removed from the lead.
- While a payment is processing, the checkout cannot be closed (close, Back, Esc) — from ISTL-7853.

## Visual changes
- Checkout A: new Lead hold step (two cards, Recommended badge, stepper, mobile Cancel pill, sticky Total + CTA on mobile); cards stack at ≤ 768 px.
- Checkout B: the unlimited hold block above the payment methods; on mobile the badge sits above the title.
- Cart: hold options reduced to two; price skeleton on a switching line.
- Design: `checkout.pen` frames S0Uc0W, kken8, xoeBE, S5Cdq, hufxU.

## Risk & regressions
- Flag `checkout_exclusive_variant` (GrowthBook): false = A, true = B, missing / timeout = A without exposure.
- Since 2026-11-10 both arms start on Unlimited hold; they differ by the hold step itself (A) versus the checkbox on payment (B).
- Since 2026-11-10 a buyer in A who never touches the options pays for Unlimited hold (`hold_total_time` 666, `product_name` exclusive_hold); a later purchase attempt without a click reports hold 666 instead of 1.
- The 2026-11-10 update was not run in a browser before the PRs: the dev API was not reachable from the developer machine. It is covered by unit tests only.
- Every exclusive cart line on 48 hours is switched to 666 the first time its cart opens (on dev 26 such lines at the time of writing).
- Sale / buy-out checkout still sends 48 (price request, coupon check, purchase attempts, analytics), as before this ticket.
- Analytics: `hold_price` in `cart_lead_hold_option_click`, `hold_total_time` and `product_name` in `purchase` changed values (see Update 2026-10-30).
- Shared files with other open work: `lead-checkout.store.ts` (ISTL-7711), `lead-checkout-header` (ISTL-7853, merged in).

## How to verify
On dev, log in as a premium wholesaler.
- A: force the flag to false (or block GrowthBook) → Buy an exclusive lead → Lead hold step with Unlimited hold selected, one `/leads/price` request with `hold_time=666`, summary line and Total with Unlimited → Continue to payment without a click → Pay sends `hold_total_time` 666. Pick the 1-hour option instead → price request with `hold_time=1`, the Unlimited line is gone.
- B: force the flag to true → Buy → payment first, toggle ticked → untick → price request with `hold_time=1`, Pay amount = sale price.
- Cart: add an exclusive lead (it is added on 48 hours) → open /cart → the line switches to Unlimited by itself, no 48 anywhere in the cart, minicart or summary.
- Buy-out (sale) lead → checkout → the price request carries `hold_time=48`, purchase `product_name` 48_hours_hold.
- Coupon Club member, exclusive lead → pay → the thank-you summary shows the checkout's lead price, Included and Total.
- Unit suite green. Browser e2e for the new flows are in the e2e repo branch of the same name.

## Context for whoever picks this up next
- `HoldTimeValue` is `1 | 666` for exclusive checkout; only the sale / buy-out path still sends 48 (AC 28).
- The backend silently turns a 1-hour hold into 0 for non-premium buyers; the non-premium copy (No hold) reflects that.
- `selectedHoldTime` is `null` (never `undefined`) for no choice; the guard in `nextStep()` relies on it. Since 2026-11-10 an exclusive checkout in A or the fallback always has a choice, so that guard and the inline error are kept only as a safety net.
- Cart auto-switch is idempotent through `holdSwitchingIds`; a failed switch is not retried automatically (the next cart load or a user click retries).
- The webview cart calls `store.checkout()` without a button — the 48-hour block lives in the store, not only on the button.
- The GrowthBook exposure is deduplicated per page by the SDK; two openings resolve the flag twice to the same arm.

## Entry points
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-payment/lead-checkout-payment-methods/lead-checkout-payment-methods.component.ts:77` — `LeadCheckoutPaymentMethodsComponent` (`app-lead-checkout-payment-methods`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-payment/lead-checkout-payment.component.ts:57` — `LeadCheckoutPaymentComponent` (`app-lead-checkout-payment`)
- `src/app/modules/stripe-payment/components/payment-request-button/payment-request-button.component.ts:39` — `PaymentRequestButtonComponent` (`app-payment-request-button`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-payment/lead-checkout-google-pay/lead-checkout-google-pay.component.ts:29` — `LeadCheckoutGooglePayComponent` (`app-lead-checkout-google-pay`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.ts:18` — `LeadCheckoutUnlimitedToggleComponent` (`app-lead-checkout-unlimited-toggle`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.ts:27` — `LeadCheckoutHoldChoiceComponent` (`app-lead-checkout-hold-choice`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary-pay-with/lead-checkout-order-summary-pay-with.component.ts:15` — `LeadCheckoutOrderSummaryPayWithComponent` (`app-lead-checkout-order-summary-pay-with`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-payment/lead-checkout-payment-option/lead-checkout-payment-option.component.ts:21` — `LeadCheckoutPaymentOptionComponent` (`app-lead-checkout-payment-option`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-header/lead-checkout-header.component.ts:33` — `LeadCheckoutHeaderComponent` (`app-lead-checkout-header`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-steps/lead-checkout-steps.component.ts:14` — `LeadCheckoutStepsComponent` (`app-lead-checkout-steps`)
- `src/app/shared/components/lead-checkout/lead-checkout.component.ts:70` — `LeadCheckoutComponent` (`app-lead-checkout`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-payment/lead-checkout-payment-alert/lead-checkout-payment-alert.component.ts:17` — `LeadCheckoutPaymentAlertComponent` (`app-lead-checkout-payment-alert`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-payment/lead-checkout-payment-stripe/lead-checkout-payment-stripe.component.ts:11` — `LeadCheckoutPaymentStripeComponent` (`app-lead-checkout-payment-stripe`)
- `src/app/pages/lead-checkout-order-complete/lead-checkout-order-summary/lead-checkout-order-complete-summary.component.ts:12` — `LeadCheckoutOrderSummaryComponent` (`app-lead-checkout-order-summary`)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary.component.ts:24` — `LeadCheckoutOrderSummaryComponent` (`app-lead-checkout-order-summary`)
- _+22 more changed source files — see Files changed_

## Files changed
- **Update 2026-11-10 (commit `ed29975a8`), modified (3):** `lead-checkout.store.ts` (`applyCheckoutVariant`), `lead-checkout.store.spec.ts`, `lead-checkout-hold-choice.component.spec.ts` — 83 insertions, 74 deletions. The lists below are the original work (#961, #971).
- **Added (46):** `stripe-element-style.token.ts`, `stripe-payment.service.spec.ts`, `lead-checkout-order-complete-summary.component.spec.ts`, `_lead-checkout-radius.scss`, `lead-checkout-header.component.spec.ts`, `lead-checkout-hold-choice.component.html`, `lead-checkout-hold-choice.component.scss`, `lead-checkout-hold-choice.component.spec.ts`, `lead-checkout-order-summary-pay-with.component.html`, `lead-checkout-order-summary-pay-with.component.scss`, `lead-checkout-order-summary-pay-with.component.spec.ts`, `lead-checkout-order-summary-pay-with.component.ts` _+34 more_
- **Modified (51):** `growthbook.service.spec.ts`, `growthbook.service.ts`, `search-filters.utils.spec.ts`, `search-filters.utils.ts`, `abstract-stripe-card-component.ts`, `payment-request-button.component.html`, `payment-request-button.component.scss`, `payment-request-button.component.ts`, `stripe-payment.service.ts`, `lead-checkout-order-complete.component.ts`, `lead-checkout-order-complete-summary.component.html`, `lead-checkout-order-complete-summary.component.ts` _+39 more_
- **Renamed (1):** `lead-checkout-hold-choice.component.ts`
- **Deleted (5):** `lead-checkout-footer.component.html`, `lead-checkout-footer.component.scss`, `lead-checkout-footer.component.ts`, `lead-checkout-select-hold.component.html`, `lead-checkout-select-hold.component.scss`

<details><summary>diffstat</summary>

```
 .../lead-checkout-steps.component.scss             |  180 ++-
 .../lead-checkout-steps.component.spec.ts          |   79 ++
 .../lead-checkout-steps.component.ts               |   32 +-
 .../lead-checkout-unlimited-toggle.component.html  |   23 +
 .../lead-checkout-unlimited-toggle.component.scss  |  122 ++
 ...ead-checkout-unlimited-toggle.component.spec.ts |  285 +++++
 .../lead-checkout-unlimited-toggle.component.ts    |   64 +
 .../lead-checkout-wallet-logo.component.html       |   37 +
 .../lead-checkout-wallet-logo.component.ts         |   12 +
 .../lead-checkout-datalayer.service.spec.ts        |  238 ++++
 .../lead-checkout-datalayer.service.ts             |   23 +-
 .../lead-checkout/lead-checkout-enums/hold-time.ts |   51 +-
 .../hold-coupon-warning.spec.ts                    |   71 ++
 .../lead-checkout-helpers/hold-coupon-warning.ts   |   30 +
 .../lead-checkout-helpers/payment-copy.spec.ts     |  130 ++
 .../lead-checkout-helpers/payment-copy.ts          |  106 ++
 .../lead-checkout-helpers/payment-split.spec.ts    |   87 ++
 .../lead-checkout-helpers/payment-split.ts         |   67 +
 .../lead-checkout/lead-checkout.component.html     |   29 +-
 .../lead-checkout/lead-checkout.component.scss     |   68 +-
 .../lead-checkout/lead-checkout.component.spec.ts  |  153 +++
 .../lead-checkout/lead-checkout.component.ts       |   30 +-
 .../lead-checkout/lead-checkout.store.spec.ts      | 1297 ++++++++++++++++++++
 .../lead-checkout/lead-checkout.store.ts           |  278 ++++-
 .../shopping-cart/cart-datalayer.service.spec.ts   |   54 +-
 .../constants/cart-options.constants.ts            |    6 +-
 .../leads-cart-item-options.component.spec.ts      |  211 ++++
 .../leads-cart-item-options.component.ts           |    7 +-
 .../leads-cart-item-promos.component.spec.ts       |   67 +
 .../leads-cart-item/leads-cart-item.component.html |   16 +-
 .../leads-cart-item/leads-cart-item.component.scss |    1 +
 .../leads-cart-item.component.spec.ts              |   44 +
 .../leads-cart-summary.component.html              |    3 +-
 .../leads-cart-summary.component.spec.ts           |  103 ++
 .../shopping-cart/leads-cart/cart.helpers.ts       |   47 +
 .../shopping-cart/leads-cart/cart.store.spec.ts    |  777 ++++++++++++
 .../shopping-cart/leads-cart/cart.store.ts         |  536 +++++---
 .../features/with-cart-balance.feature.ts          |   12 +-
 .../leads-cart/leads-cart.component.ts             |    6 +-
 103 files changed, 10265 insertions(+), 1082 deletions(-)
```
</details>
