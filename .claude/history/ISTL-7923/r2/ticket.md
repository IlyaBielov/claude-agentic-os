---
ticket: ISTL-7923
type: Task
generated: 2026-11-03T08:10:59+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7923 — Add the lead list and amount due to the cart and checkout events (for abandoned-cart emails)

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7923

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Highest
**Assignee:** Unassigned  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-29  |  **Updated:** 2026-11-03  |  **Labels:** —
**Parent:** `ISTL-7860` — Lead alert emails: unsubscribe fix, reader groups and daily cap

## Description

Raised by: Marketing (Nane) · For: front-end · Size (per marketing): small · Needed for: the abandoned-cart emails (UF-003C) and, for amount_due, the abandoned-checkout emails (UF-003A) · Source doc: Dev ticket 2 lead list and amount due on the cart and checkout events (https://docs.google.com/document/d/1mRqqpS1NPyeyaPfyBtf3dFcD-ozCZ0YG/edit) · Plan: Checkout & Payment Recovery Flow Plan (https://drive.google.com/file/d/1xYj1DS8C2BE4TxU87L03J5ED8nUQ3nNs/view?usp=drivesdk)

Priority: top priority

Updated Oct 29: new section 3 adds the new lead card's fields (provider, verification, seller details, Coupon Club price and discount) to payment_popup_view and to each lead in cart_leads. Event data only: the new card already shows them.

Check before estimating: 

ISTL-7911
Ready for Deploy on STG

(Ready for FE) removes the 48-hour hold and A/B tests new hold options, which changes what hold_extra should contain. 

ISTL-7853
Ready for test on STG

(new checkout purchase flow, Ready for Deploy on STG) may change the checkout popup that payment_popup_view comes from. Build on top of whichever lands first.

#### Context

Customer.io can only use the data of the event that starts an email flow. Today the cart events (cart_page_view, cart_start_checkout_click) carry only counts and totals (cart_leads_count, cart_total, cart_subtotal, cart_membership_charge), not the leads in the cart, so a cart reminder can't show them.

Also, the price in our events is the list price, but Coupon Club members pay far less ($29, $39 or $199 for exclusive leads), so an email quoting it would show a price the person never pays. Examples: members saw list prices of 199, 118 and 211 and paid $29; a non-member with coupon NEXT70 saw 118 and paid $35; exclusive leads pre-select a paid hold, so the card shows $256 and checkout charges $287.

We want the emails to show the person's own leads and the amount they would actually pay.

About 67% of the people are Coupon Club members; 58% of abandoned carts hold 2+ leads and 44% hold 3+, so the stacked layout matters.

#### Scope

##### 1. cart_leads array on the cart events

Add to cart_page_view and cart_start_checkout_click: the top 3 leads in the cart (highest price first), each with:

Property
Meaning

lead_id
The lead's ID

lead_location
As the lead card shows it

lead_type
Exclusive or Sale

deal_score
The DealPredictor grade

list_price
The lead's list price

amount_due
What the person would pay now, after their Coupon Club price or any coupon, before any hold option

hold_extra
The cost of the hold option currently selected in the cart (for example $31 for the 48-hour hold; see 

ISTL-7911
Ready for Deploy on STG

)

Also add cart_amount_due for the cart's "Estimated total". Keep cart_leads_count, cart_total and all existing properties.

##### 2. amount_due on payment_popup_view (single-lead checkout)

Same meaning as above (the checkout already computes "Charged to card today"), so the abandoned-checkout emails show the real amount for members, coupon holders and non-members alike.

##### 3. New lead card fields (added Oct 29)

Add these to payment_popup_view and to each lead in cart_leads. The new card already shows them, so this is only event data.

Property
Meaning

provider_type
in_house (iSpeedToLead, "Guaranteed Fresh") or partner

provider_name
The partner's name, e.g. Investor Network Group (empty for in-house leads)

provider_level
elite, strong, reliable, under_performer or new

provider_rank
The rank among providers, e.g. top_25

verification
double_verified, phone_verified, or empty

off_market
true when the card shows "Off Market / Not on MLS"

lead_source
As the card shows it, e.g. "Facebook Generated" or "Triple Verified Call Leads Generated"

seller_motivation
E.g. "Relocating; No longer renting out"

selling_urgency
E.g. "ASAP"

occupancy
Who's living in the property, e.g. "Vacant" or "Tenant occupied"

repair_scope
E.g. "No renovation needed: move-in ready"

coupon_club_price
The Coupon Club price on the card, e.g. 199

discount_pct
The % off shown next to it, e.g. 35

Nice to have, if it's easy: beds, baths, sqft_range, property_type, buyers_in_city, buyers_in_county, orders_count.

The list price is already covered: list_price in cart_leads, and the existing price on payment_popup_view.

#### Out of scope

Freshness after the event: the array reflects the moment of the event; leads added, removed or sold later aren't reflected. The emails link to the live cart and say "when you last looked". A backend cart_updated event on every change is a possible later option.

Already works without dev changes: cart emails skip empty carts by filtering on cart_leads_count, and exit when someone empties the cart (cart_remove_lead_click with cart_leads_count = 1, because that event is sent just before the removal). The /cart link exists, and a sold lead is removed from the cart with a clear message.

#### Acceptance criteria

1. A test cart with 5 leads sends 3 leads in cart_leads and cart_leads_count = 5; a 1-lead cart sends 1.

2. amount_due and cart_amount_due match what the cart and checkout show.

3. The same holds on payment_popup_view for a Coupon Club member, a non-member with a coupon, and a non-member without one.

4. payment_popup_view and each lead in cart_leads carry the 13 new card fields from section 3, matching what the lead card shows, for both an in-house and a partner lead.

5. The events appear in Customer.io's activity log with the new properties.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
nane.d

### Story point estimate
3.0

### Assigned FE
Ilya Bielov

### Epic Link
ISTL-7860


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **батьківський** `ISTL-7860` — Lead alert emails: unsubscribe fix, reader groups and daily cap *(Dev in Progress)*
- · **пов'язаний** `ISTL-7911` — [FE] Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B) *(Ready for Deploy on STG)*
- · **пов'язаний** `ISTL-7853` — New checkout purchase flow *(Ready for test on STG)*
- · **пов'язаний** `ISTL-7924` — [FE][Mobile] Browser events from inside the mobile app webview don't reach Customer.io *(To Do)*
- · **блокує** `ISTL-7816` — [Upsell] Add-on leads in the shopping cart: older same-county leads at add-on price *(Ready for test on dev)*

### `ISTL-7860` — Lead alert emails: unsubscribe fix, reader groups and daily cap

**батьківський**  |  Epic  |  Dev in Progress  |  пріоритет Highest  |  Unassigned

#### Context

Lead alert emails are the platform's biggest email stream and the main cause of our damaged sending reputation. In March they were turned back on for everyone: volume rose to 24.7M a month, delivery fell to 24% in May, and the damage spread to all our email (open rates down from 25–36% to 10–12%, email sales from $70–80K a month to about $15K).

Volume is now 680,633 alerts in the 30 days to Oct 18, with two problems left:

- Unsubscribes and bounces are ignored. 264 people who unsubscribed or bounced received 188,002 alerts in 30 days (28% of volume). Legal risk (CAN-SPAM) and a Gmail/Yahoo compliance risk. …

### `ISTL-7911` — [FE] Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B)

**пов'язаний**  |  Task  |  Ready for Deploy on STG  |  пріоритет Medium  |  Danylo Lozenko

Type: A/B Test · Component: FE (lead-checkout, shopping-cart) · Backend: not required (see "Why no BE")

Design: checkout.pen on pen.dev (https://app.pen.dev/s/PODX2KomgX3iRf-pu10wIQgs7ZXQw2KVTdgWcThO7q8). Frames: S0Uc0W (Variant A · 1-hour or Unlimited hold), xoeBE (Variant B · Payment first, Unlimited hold opt-out)

#### Context

Checkout for an exclusive lead (authenticated user) today has 2 steps:

1. Lead hold (lead-checkout-select-hold) — 3 radio options from HOLD_TIME:

No hold / 1 Hour (premium) — base price · 48-hour hold — Recommended, preselected · Unlimited hold (666)

2. Payment …

### `ISTL-7853` — New checkout purchase flow

**пов'язаний**  |  Task  |  Ready for test on STG  |  пріоритет Medium  |  Oleksii Vasylenko

Design: checkout.pen 

#### Context

When a user buys a lead, the checkout doesn't clearly say where the money comes from. Balance is already taken first, but the screen still looks like a regular "pick a card and pay" form — when the balance covers the whole order, the card list stays active and selectable, and users can't tell whether their card will be charged.

The new checkout makes the charge explicit: how much comes from the balance, how much goes to which card or wallet, and how much balance is left after the order. It also keeps the rule that every account needs a card on file, even when the balance pays for everything. …

### `ISTL-7924` — [FE][Mobile] Browser events from inside the mobile app webview don't reach Customer.io

**пов'язаний**  |  Task  |  To Do  |  пріоритет Medium  |  Natalia Dirieieva

Raised by: Marketing (Nane) · For: front-end / mobile · Size: unknown, diagnosis first · Affects: every Customer.io flow that reads browser events, incl. abandoned checkout (UF-003A) and abandoned cart (UF-003C) · Source doc: Dev ticket 3 browser events from inside the mobile app should reach Customer.io (https://drive.google.com/file/d/1y9T43axxzoZfa-PphBJuSHRSfomAY-A-/view?usp=drivesdk)

Priority: lower priority per Nane (Ticket 3 of 4). Doesn't block the abandoned-checkout or abandoned-cart emails from launching, but they'll miss about 16% of checkouts until it's fixed. Please estimate (at least the diagnosis).

#### Context …

### `ISTL-7816` — [Upsell] Add-on leads in the shopping cart: older same-county leads at add-on price

**блокує**  |  Story  |  Ready for test on dev  |  пріоритет Medium  |  Unassigned

##### Goal

Almost every checkout has older unsold leads in the same county, and from day 15 only ~2% of them ever sell. Offer them in the cart at a lower price: extra revenue from leads that would otherwise die, without discounting fresh leads. Source: Final lead price card, section 5 (https://claude.ai/artifact/Se12bdqQfo5ghL14r9YHCr).

##### Acceptance criteria — BE

1. Endpoint returns add-on leads for the current cart using the rules below.

2. Adding an add-on to the cart keeps the add-on price; the price is re-checked at payment (lead still available, rules still true). …

## Development (PRs / branches — Jira dev panel)

- **#975** `MERGED` — [ISTL-7923] feat(analytics): lead list and amount due in cart and checkout events
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/975  ·  `feature/ISTL-7923-add-lead-list-amount-due` → `dev`  ·  updated 2026-10-30
- branch `feature/ISTL-7923-add-lead-list-amount-due` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7923`; context+captions: `attachments/INDEX.md`)

- `34351` ISTL-7923-FE-IMPACT.md — application/octet-stream — 11695 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Natalia Dirieieva *(2026-10-30)*
  - before: *Raised by:* Marketing (Nane) · *For:* front-end · *Size (per marketing):* small · *Needed for:* the abandoned-cart emails (UF-003C) and, for {{amount_due}}, the abandoned-checkout emails (UF-003A) · *Source doc:* [Dev ticket 2 lead list and amount due on the cart and checkout events|https://drive.g
  - after:  *Raised by:* Marketing (Nane) · *For:* front-end · *Size (per marketing):* small · *Needed for:* the abandoned-cart emails (UF-003C) and, for {{amount_due}}, the abandoned-checkout emails (UF-003A) · *Source doc:* [Dev ticket 2 lead list and amount due on the cart and checkout events|https://docs.go
- **description** edited by Natalia Dirieieva *(2026-10-29)*
  - before: *Raised by:* Marketing (Nane) · *For:* front-end · *Size (per marketing):* small · *Needed for:* the abandoned-cart emails (UF-003C) and, for {{amount_due}}, the abandoned-checkout emails (UF-003A) · *Source doc:* [Dev ticket 2 lead list and amount due on the cart and checkout events|https://drive.g
  - after:  *Raised by:* Marketing (Nane) · *For:* front-end · *Size (per marketing):* small · *Needed for:* the abandoned-cart emails (UF-003C) and, for {{amount_due}}, the abandoned-checkout emails (UF-003A) · *Source doc:* [Dev ticket 2 lead list and amount due on the cart and checkout events|https://drive.g
- 👤 assignee changed 4× — latest Ilya Bielov → **—** by Automation for Jira *(2026-11-02)*

_Status: 8 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 5/5 deep
- [x] Custom fields scanned — 6 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 36 events, 2 content edit(s), 4 assignee move(s), 0 reopen(s), 8 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
