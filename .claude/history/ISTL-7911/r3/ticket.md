---
ticket: ISTL-7911
type: Task
generated: 2026-11-10T13:09:32+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7911 — [FE] Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B)

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7911

**Type:** Task  |  **Status:** Done  |  **Priority:** Medium
**Assignee:** Danylo Lozenko  |  **Reporter:** Yevhenii Lohinov
**Created:** 2026-10-27  |  **Updated:** 2026-11-09  |  **Labels:** A/B_Testing, Reopen

## Description

Type: A/B Test · Component: FE (lead-checkout, shopping-cart) · Backend: not required (see "Why no BE")

Design: checkout.pen on pen.dev (https://app.pen.dev/s/PODX2KomgX3iRf-pu10wIQgs7ZXQw2KVTdgWcThO7q8). Frames: S0Uc0W (Variant A · 1-hour or Unlimited hold), xoeBE (Variant B · Payment first, Unlimited hold opt-out)

#### Context

Checkout for an exclusive lead (authenticated user) today has 2 steps:

1. Lead hold (lead-checkout-select-hold) — 3 radio options from HOLD_TIME:

No hold / 1 Hour (premium) — base price · 48-hour hold — Recommended, preselected · Unlimited hold (666)

2. Payment

We remove the 48-hour hold and the current hold step itself. There is no control group: every eligible user gets A or B. The buyer's only choice is a free 1-hour hold (1) or a paid Unlimited hold (666). We test two ways to present that choice. 48h is also hidden in the multi-lead cart, which is not part of the A/B.

 
Current (removed)
Variant A (S0Uc0W)
Variant B (xoeBE)

Steps
Lead hold → Payment
Lead hold → Payment (2 steps)
Payment only (1 step, stepper hidden)

Options
No hold / 48h / Unlimited
1-hour hold (Free) / Unlimited hold (+$X)
Checkbox "Add unlimited hold"

Default
48h preselected
Nothing preselected — user must pick
Checked (opt-out)

Price shown
Absolute price per option
Delta: "Free" / "+$X"
Delta: "+$X"

Primary CTA
Go to payment
Continue to payment
Pay $N … (existing payment CTA)

$X = hold_time_exclusive_price − sale_price from the existing /leads/price response (coupon already applied). Never hard-code $58.

#### A/B test data

GrowthBook feature
Type
Value
Variant

checkout_exclusive_variant
boolean (default false)
false
A — 1-hour or Unlimited hold (S0Uc0W)

checkout_exclusive_variant
boolean (default false)
true
B — Payment first, Unlimited hold opt-out (xoeBE)

No value / not loaded in time → Variant A (fallback, AC 4).

#### Acceptance criteria

##### Assignment & scope

1. The GrowthBook feature flag checkout_exclusive_variant (boolean: false = A, true = B, 50/50, see "A/B test data") is added to GrowthBookService following the buyoutCheckout pattern. Assignment is sticky per logged-in user id. There is no control group: the current 3-option hold step is removed for every eligible user.

2. The A/B test applies only to authenticated single-lead checkout of leads with status === 'exclusive'. Guest checkout and active/sale (buy-out) checkout are unchanged. The multi-lead cart is not in the A/B test, but 48h is hidden there too (see "Multi-lead cart").

3. Users with is_hold_period_hide = true (running 

PB-195
Done

test) are excluded: they keep the current behaviour (no hold step, exclusive at base price) and are not counted in this experiment.

4. If the flag hasn't loaded within the existing GrowthBook timeout, or returns any other value, the user gets Variant A (fallback). These users are not counted as exposed. To end the test, the flag is set to the winning value for 100% of users.

5. In variants A and B, hold_time / hold_total_time sent to /leads/price and payment is only ever 1 or 666. 48 is never sent.

##### Variant A — "1-hour or Unlimited hold" (S0Uc0W)

6. The stepper shows 1 Lead hold → 2 Payment with "Step 1 of 2".

7. Title "How long should this lead be yours only?", subtitle "While your hold is active, no other buyer can purchase this lead."

8. Two option cards, side by side on desktop, stacked on mobile:

- 1-hour hold: price "Free", bullets "No one else can buy it for 1 hour" · "Then other buyers can buy it" · "Goes back to the marketplace". Selecting it sets hold_time = 1.

- Unlimited hold: price "+$X", "Recommended" badge, bullets "Yours only — with no time limit" · "Removed from the marketplace" · "Work the lead at your own pace". Selecting it sets hold_time = 666.

9. No option is preselected on open. The order summary shows the base price until a choice is made.

10. Clicking "Continue to payment" with nothing selected shows the inline error "Please select one option to continue" (existing hold_time_selected_error) and does not advance.

11. Selecting an option refetches prices (existing setHoldTime → getLeadPrice); the order summary shows an "Unlimited hold +$X" line only when Unlimited hold is selected; Total updates. Price skeleton shows while loading.

12. "Cancel order" closes the checkout (existing behaviour). Going back from Payment restores the selected option.

##### Variant B — "Payment first, Unlimited hold opt-out" (xoeBE)

13. Checkout opens directly on Payment; the stepper is hidden (single step).

14. Above the payment block: checkbox "Add unlimited hold", a "Recommended" badge, "+$X" on the right, and the helper text "No one else can ever buy this lead. Without it, you get a free 1-hour hold — after that, other buyers can buy it too."

15. The checkbox is checked by default → initial hold_time = 666. Unticking sets hold_time = 1, ticking sets 666; each change refetches prices, and the order summary, Total, payment breakdown and the Pay button amount ("Pay $N …") update.

16. The Pay button is disabled while the price refetch is in flight (no payment at a stale amount).

17. The secondary button is "Cancel order" (it is the first step — the "Go back" in the mock is a design slip; confirm with design).

18. The payment block itself (cards, Google/Apple Pay, balance, breakdown) stays the current payment component. The balance-first layout in the mock ("Your balance covers this order", backup card) is the separate "Balance covers the full order" design and is not part of this ticket.

##### Coupons (A and B)

19. If the applied coupon is restricted (lead_hold_time) and the user switches to an option it doesn't allow, the existing warning dialog is shown ("Your coupon … is not valid for …"); confirm removes the coupon and applies the option, cancel keeps the previous option / checkbox state. Dialog wording uses "Unlimited hold" / "1-hour hold".

20. Coupon Club discount, URL ?coupon=, and the summary coupon block keep working in both variants.

##### Premium users

21. The non-unlimited option is labelled "1-hour hold" for every user and sends hold_time = 1. ⚠️ The BE keeps the 1-hour hold only for active premium users (orders.js:2317 drops hold_total_time ≤ 1 when premium_end has passed). See open question 3.

##### Analytics

22. Experiment exposure is tracked through the existing GrowthBook tracking callback when the checkout opens for an eligible user.

23. Existing events keep firing with new values: hold_type / product_name ∈ exclusive_hold, no_hold (never 48_hours_hold in A/B).

24. Variant A: checkout_lead_hold_step_view fires on the Lead hold step; option click fires cart_lead_hold_option_click.

25. Variant B: new event checkout_exclusive_toggle with {{
{ checked: boolean, price_delta: X }
}} on every tick/untick.

26. The purchase event carries checkout_variant (A / B / fallback) and the final hold value, so the Unlimited-hold attach rate and conversion can be split by variant.

##### Regression

27. The old step is removed: lead-checkout-select-hold (3 options) and the 48h entry in HOLD_TIME are no longer used in single-lead checkout. Nothing in single-lead checkout preselects or sends 48h. Leftover code is deleted or left unreachable.

28. Guest, buy-out (active/sale) and 

PB-195
Done

users are unchanged.

29. Mobile (≤ 768px): both variants render without horizontal scroll; A's cards stack vertically.

##### Multi-lead cart — hide 48h for everyone (FE only, not part of the A/B)

30. HOLD_OPTIONS (shopping-cart/constants/cart-options.constants.ts) shows only two options: 1 Hour (1) and Unlimited hold (666). The 48-hour option is hidden, and the "Recommended" badge moves to Unlimited. The default for an exclusive lead in the cart is 666 (Unlimited hold). The user can still switch to 1 Hour.

31. cart-service still adds exclusive leads with hold_total_time = 48 (cart.service.ts:975). Whenever the FE gets a cart item with 48 (after add-to-cart, on cart load, or for legacy items), it immediately switches the item to 666 (Unlimited hold), the agreed cart default, through the existing setItemOptions → item-options PATCH. The user never sees 48h and never pays for it.

32. While the switch is in flight, the item shows a price skeleton, and the cart checkout button is disabled until every exclusive item has hold_total_time ≠ 48. Nobody can check out a 48h line.

33. If the switch fails, the item shows the existing cart item error, and checkout stays blocked for that item until a retry succeeds.

34. The mini-cart, cart summary and thank-you page never show "48-hour hold". The datalayer HOLD_TYPE_BY_VALUE keeps the 48: '48h_hold' mapping so that old orders still report correctly. The automatic switch does not fire cart_lead_hold_option_click, because that event is for user clicks only.

35. Cart checkout (cart-orders-create) with 1 / 666 works exactly as before, including coupons, Coupon Club and buyout.

#### Why no BE

- /leads/price already returns sale_price and hold_time_exclusive_price → both deltas are computed on FE.

- Payment already accepts hold_total_time 1 and 666; FE simply stops sending 48.

- Variant assignment uses GrowthBook (already in the FE), not a user field like PRDT-372's is_hold_period_hide.

- The hold_time_48h_* settings and price fields stay in the API untouched (they are needed to price legacy lines).

- Cart: cart-service still defaults new exclusive items to 48h, but the existing item-options PATCH accepts 666 / 1, so the FE switches these items itself (AC 31). Changing the cart-service default later is an optional clean-up that removes the extra PATCH call; it doesn't block this ticket.

#### Open questions (need an answer before dev starts)

1. Coupons restricted to 48h only: any active coupon with lead_hold_time = [48] becomes unusable in A/B. Need a quick DB check of active coupons before launch.

2. PRDT-372 (is_hold_period_hide): still running? If it's finished, AC 3 can be dropped.

3. "Free 1-hour hold" for non-premium users: the new copy promises a 1-hour hold to everyone, but the BE gives it only to users with an active premium_end (orders.js:2317). If every buyer is premium (the 2036 bulk grant), there's nothing to do. Otherwise, either new or expired users get premium, or the BE stops requiring premium for hold_time = 1. That last option would be the only BE change.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Fix versions
18.27.0

### Status category
Done

### Resolution
Done

### Resolved
Friday 8:34 AM

### Story point estimate
2.0

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **блокує** `ISTL-7853` — New checkout purchase flow *(Done)*
- ✓ **пов'язаний** `ISTL-7923` — Add the lead list and amount due to the cart and checkout events (for abandoned-cart emails) *(Done)*
- · **блокує** `ISTL-7937` — Update lead card ui in cart *(Ready for FE)*
- ✓ **depend** `ISTL-7949` — Release 18.27.0 *(Done)*

### `ISTL-7853` — New checkout purchase flow

**блокує**  |  Task  |  Done  |  пріоритет Medium  |  Oleksii Vasylenko  |  резолюція: Done

Design: checkout.pen 

#### Context

When a user buys a lead, the checkout doesn't clearly say where the money comes from. Balance is already taken first, but the screen still looks like a regular "pick a card and pay" form — when the balance covers the whole order, the card list stays active and selectable, and users can't tell whether their card will be charged.

The new checkout makes the charge explicit: how much comes from the balance, how much goes to which card or wallet, and how much balance is left after the order. It also keeps the rule that every account needs a card on file, even when the balance pays for everything. …

### `ISTL-7923` — Add the lead list and amount due to the cart and checkout events (for abandoned-cart emails)

**пов'язаний**  |  Task  |  Done  |  пріоритет Highest  |  Oleksii Vasylenko  |  резолюція: Done

Raised by: Marketing (Nane) · For: front-end · Size (per marketing): small · Needed for: the abandoned-cart emails (UF-003C) and, for amount_due, the abandoned-checkout emails (UF-003A) · Source doc: Dev ticket 2 lead list and amount due on the cart and checkout events (https://docs.google.com/document/d/1mRqqpS1NPyeyaPfyBtf3dFcD-ozCZ0YG/edit) · Plan: Checkout & Payment Recovery Flow Plan (https://drive.google.com/file/d/1xYj1DS8C2BE4TxU87L03J5ED8nUQ3nNs/view?usp=drivesdk)

Priority: top priority …

### `ISTL-7937` — Update lead card ui in cart

**блокує**  |  Task  |  Ready for FE  |  пріоритет Medium  |  Dmytro Ovcharenko

#### Context

The cart (/cart) renders each line with app-leads-cart-item (shared/components/shopping-cart/leads-cart-item): status and DealPredictor badges, city, "

{provider}
lead from 

{source}
", price with a coupon strike and tag, and a meta row with date, orders, Phone Verified and Delete. Per-lead promo codes (leads-cart-item-promos) sit under it, and the hold choice — two radio options "1 Hour" / "Unlimited hold" since 

ISTL-7911
Done

— sits in a right column (leads-cart-item-options). The same app-leads-cart-item is also rendered in the "Added to cart" toast on /leads. …

**Acceptance criteria:**
1. GET /api/v2/cart, PUT /api/v2/cart/cclub-upsell, PATCH /api/v2/cart/items/:id/options and PUT /api/v2/cart/items/:id/coupon (updatedLine) return lead_details, premium_details, listed and type (normal / listing / buyer) on each line, read live from the lead, with no contact or tracking fields; a line whose lead is gone has [], [], null, null. A new exclusive line is created with hold_total_time: 666. provider, category and lead fields on POST /api/v2/cart/coupon / DELETE /api/v2/cart/coupon/:code are not done. …

### `ISTL-7949` — Release 18.27.0

**depend**  |  Task  |  Done  |  пріоритет Medium  |  Unassigned  |  резолюція: Done

STG:

RC analysis report on STG:

Autotest run report on STG:

Go/No-Go Verdict: GO :green_circle: 

PROD:

QA Release report:

Scripts: Yes (ISTL-7823 - прогалина для старих ордерів, бекфіл не запустили на прод*)*

Settings: Yes

Notes

- ✨ Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B) …

## Development (PRs / branches — Jira dev panel)

- **#971** `MERGED` — [ISTL-7911] fix(lead-checkout): address QA findings on hold, analytics and thank-you (follow-up to #961)
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/971  ·  `feature/ISTL-7911-checkout-cart-remove-48-hour` → `dev`  ·  updated 2026-10-30
- **#961** `MERGED` — [ISTL-7911] feat(lead-checkout): replace the 48-hour hold with 1 hour or Unlimited and A/B test the hold step
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/961  ·  `feature/ISTL-7911-checkout-cart-remove-48-hour` → `dev`  ·  updated 2026-10-28
- branch `feature/ISTL-7911-checkout-cart-remove-48-hour` — iSpeedToLead/ispeedtolead-fe

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34344` ISTL-7911-FE-IMPACT.md — application/octet-stream — 16516 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Ilya Bielov *(2026-10-27)*
  - before: *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) · *Backend:* not required (see "Why no BE")
*Design:* [checkout.pen on pen.dev|https://app.pen.dev/s/PODX2KomgX3iRf-pu10wIQgs7ZXQw2KVTdgWcThO7q8]. Frames: {{S0Uc0W}} (Variant A · 1-hour or Unlimited hold), {{xoeBE}} (Variant B · Payme
  - after:  *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) · *Backend:* not required (see "Why no BE")
*Design:* [checkout.pen on pen.dev|https://app.pen.dev/s/PODX2KomgX3iRf-pu10wIQgs7ZXQw2KVTdgWcThO7q8]. Frames: {{S0Uc0W}} (Variant A · 1-hour or Unlimited hold), {{xoeBE}} (Variant B · Payme
- **description** edited by Yevhenii Lohinov *(2026-10-27)*
  - before: *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) · *Backend:* not required (see "Why no BE")
*Design:* Pencil {{checkout.pen}} — {{S0Uc0W}} (Variant A · 1-hour or Unlimited hold), {{xoeBE}} (Variant B · Payment first, Unlimited hold opt-out)

h2. Context

Checkout for an *exclusive*
  - after:  *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) · *Backend:* not required (see "Why no BE")
*Design:* [checkout.pen on pen.dev|https://app.pen.dev/s/PODX2KomgX3iRf-pu10wIQgs7ZXQw2KVTdgWcThO7q8]. Frames: {{S0Uc0W}} (Variant A · 1-hour or Unlimited hold), {{xoeBE}} (Variant B · Payme
- **description** edited by Yevhenii Lohinov *(2026-10-27)*
  - before: *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) · *Backend:* not required (see "Why no BE")
*Design:* Pencil {{checkout.pen}} — {{S0Uc0W}} (Variant A · Exclusive or not), {{xoeBE}} (Variant B · Payment first, exclusive opt-out)

h2. Context

Checkout for an *exclusive* lead (authen
  - after:  *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) · *Backend:* not required (see "Why no BE")
*Design:* Pencil {{checkout.pen}} — {{S0Uc0W}} (Variant A · 1-hour or Unlimited hold), {{xoeBE}} (Variant B · Payment first, Unlimited hold opt-out)

h2. Context

Checkout for an *exclusive*
- **description** edited by Yevhenii Lohinov *(2026-10-27)*
  - before: *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) + BE (cart-service) · *Backend:* only for the cart (see "Backend")
*Design:* Pencil {{checkout.pen}} — {{S0Uc0W}} (Variant A · Exclusive or not), {{xoeBE}} (Variant B · Payment first, exclusive opt-out)

h2. Context

Checkout for an *
  - after:  *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) · *Backend:* not required (see "Why no BE")
*Design:* Pencil {{checkout.pen}} — {{S0Uc0W}} (Variant A · Exclusive or not), {{xoeBE}} (Variant B · Payment first, exclusive opt-out)

h2. Context

Checkout for an *exclusive* lead (authen
- **description** edited by Yevhenii Lohinov *(2026-10-27)*
  - before: *Type:* A/B Test · *Component:* FE (lead-checkout) · *Backend:* not required (see "Why no BE")
*Design:* Pencil {{checkout.pen}} — {{S0Uc0W}} (Variant A · Exclusive or not), {{xoeBE}} (Variant B · Payment first, exclusive opt-out)

h2. Context

Checkout for an *exclusive* lead (authenticated user) t
  - after:  *Type:* A/B Test · *Component:* FE (lead-checkout, shopping-cart) + BE (cart-service) · *Backend:* only for the cart (see "Backend")
*Design:* Pencil {{checkout.pen}} — {{S0Uc0W}} (Variant A · Exclusive or not), {{xoeBE}} (Variant B · Payment first, exclusive opt-out)

h2. Context

Checkout for an *
- 👤 assignee changed 10× — latest — → **Danylo Lozenko** by Danylo Lozenko *(2026-11-06)*

_Status: 17 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `PB-195`
- `PRDT-372`

## Comments (chronological, full — raw)

- **Ilya Bielov** *(2026-10-28)*: QA note: please test carefully with a Coupon Club member.

Checkout (exclusive lead, both A and B):

- Unlimited hold shows Included instead of +$X when the price does not change; summary and Total match the Pay amount.

Cart:

- A line with a coupon (Coupon Club included) shows the hold options without amounts (no +$X, no Free); the line price and Estimated total are the source of truth.

- Cart and checkout charge the same price for Unlimited.

- A line pinned to 48 hours by a Coupon Club coupon stays on 48 and does not block checkout.

- A legacy 48-hour line without such a coupon switches to Unlimited by itself on cart load.

Please also run the same paths with a non-Coupon Club account to compare.
- **Danylo Lozenko** *(2026-10-28)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) . Що знайшов:

1. Non-premium покупець бачить "No hold" і один закреслений буллет замість "1-hour hold" з трьома буллетами (AC8/AC21); підказка у B теж інша — "this lead is available for immediate purchase by other users" замість тексту з AC14. Це збігається з BE (замовлення 6ae1e91957bcb90c50d163e1: hold_total_time null, лід одразу повернувся в sale), тож потрібне рішення по open question 3 — міняти copy чи BE.

2. Buy-out (sale) checkout тепер шле hold_time=1 у /leads/price і purchase attempts, а purchase-подія віддає product_name "lead" замість "48_hours_hold" (store.ts:323/334, analytics.feature.ts:116/197). За AC28 buy-out має лишитися без змін — так задумано?

3. Лічильник "Step 1 of 2" прихований на ширині ≤991px (в AC6 винятку для мобілки нема) — уточнити з дизайном?

4. cart_lead_hold_option_click на будь-якому ліді шле hold_price 50 для Unlimited і 0 для 1h: hold-choice передає статичний запис HOLD_TIME замість store.holdTime() з реальними цінами.

5. Purchase-подія для non-premium покупця шле hold_total_time 1, хоча в замовленні null (fallback на вибраний hold).

6. На thank-you у Coupon Club для Unlimited hold написано "Free" (у checkout було "Included"), ціна ліда $235 проти $155 у checkout.

7. Помилки при Apply купона досі зі старими назвами: "hold time of 1 Hour" / "of Exclusive" замість "1-hour hold" / "Unlimited hold".

8. ?coupon= в URL (AC20): /leads?...&coupon=X відкриває checkout без купона, і запит на купон не відправляється. З якої точки входу має приходити цей параметр?

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 2/2
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 2 PR(s), 1 branch(es)
- [x] Related tickets fetched — 4/4 deep
- [x] Custom fields scanned — 6 kept, 4 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 52 events, 5 content edit(s), 10 assignee move(s), 0 reopen(s), 17 status toggles
- [x] Attachments listed — 1 (downloaded after the parse)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 2 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
