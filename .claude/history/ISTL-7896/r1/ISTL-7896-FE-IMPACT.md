# ISTL-7896 — Warm-transfer settings for AutoMatch

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-05** · PR [#989](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/989) → `dev` · branch `feature/ISTL-7896-warm-transfer-settings-automatch` · commit `78f8eb340`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
The number in Settings → AutoMatch → Warm transfer → Price (`warm_transfer_total_price`) is now the warm-transfer **fee added on top of the lead price**, not the total that includes the lead (Oleksii, 05.11: lead 150 + fee 200 = 350; lead 222 + fee 111 = 333). The FE text follows that model: the hint under the admin Price field is gone, and every place that described the old total now describes the fee.

## Why it was built this way
- The charging model belongs to the backend; the FE only changes what people read. The setting slug, the form field and its validation (required, whole number ≥ 0) are unchanged, so the FE↔BE contract for saving the price is the same.
- All the copy lives in `warm-transfer.copy.ts` and two helpers in `warm-transfer.utils.ts`; the buyer's program card, the admin program form, the terms popover and the order's warm-transfer result read from there, so one change reaches every screen.
- The example keeps a sample lead price of $150 (from the BE example) and takes the fee from the setting: «$150 lead + $200 transfer fee = $350 total». It is labelled as an example, never a tariff.
- Price 0 no longer reads as «warm transfers are off for all programs»: under the fee model 0 is a $0 fee. The admin required-error is now just «Enter a price».
- The skip reason `lead_price_not_below_total` cannot happen under the fee model, but older orders may carry it, so its label stays, marked «(old pricing)».
- Internal names (`warmTransferTotalPrice`, `{total}` placeholder) still say total although they now carry the fee — renaming would touch the BE slug and ~10 files for no user-visible gain.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — `warm_transfer_total_price` (settings) charged as a fee on top of the lead price; `orders.warm_transfer.fee` = the setting, `total` = lead price + fee (in progress, Oleksii)
- [ ] BE-2 — price 0: confirm it means a $0 fee and no longer turns warm transfer off for all programs (the FE no longer says «off»)

## Behaviour for the user
- Admin, Settings → AutoMatch → Warm transfer: no hint under Price; an empty field shows «Enter a price».
- Buyer, AutoMatch program card and terms popover; admin, program form: «Warm-transfer fee: $X per eligible lead, added on top of the lead price.» Unset price: «Warm-transfer fee: not set yet».
- Terms: the fee applies even if the buyer misses the call; a failed transfer keeps the lead at its normal price and returns the fee to Top-Up; budgets count the lead price plus the fee; the lead price and the fee are collected before calling.
- Price 0: the line reads «Warm-transfer fee: $0 per eligible lead…»; no «off» message.
- Order warm-transfer result (Lead price / Warm-transfer fee / Total): as before — the amounts come from the order.

## Visual changes
None beyond the text: one hint line removed under the admin Price field.

## Risk & regressions
- Copy only; no request, form or rendering logic changed.
- Until the BE fee model is live, the text and the charge disagree: dev still charges the old way (an order with lead price 50 shows total 250, fee 200). Ship the FE together with the BE change.
- The ticket description (Copy section, «not an extra … on top», $300 = $120 + $180) still describes the old model.

## How to verify
- Admin (`ilya-admin@`): Settings → AutoMatch → Warm transfer — no text under Price; clear the field → «Enter a price».
- Buyer with an AutoMatch program that has warm transfer on: the program card's warm-transfer block and its ⓘ popover show «Warm-transfer fee: $<setting> per eligible lead, added on top of the lead price.» and the example «$150 lead + $<setting> transfer fee = $<150+setting> total».
- Admin program form (AutoMatch program with warm transfer): the same price line.
- Unit specs for the copy helpers, the settings form and the program card are green; tsc, lint and the build pass.

## Context for whoever picks this up next
- `warm_transfer_total_price` is a public setting: the web app (and possibly mobile) reads it via `GET /settings`. Its meaning changed from total to fee without a rename — any new client code must treat it as the fee.
- `priceExample()` returns `{ lead: 150, fee, total: 150 + fee }`; `exampleLine()` uses those three — the sample lead price is a constant, not the program's price.
- The order result card shows `order.price`, `warm_transfer.fee` and `warm_transfer.total` straight from the BE; it is correct under either model as long as the BE fills them as lead / fee / lead + fee.

## Entry points
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts:9` — `WARM_TRANSFER_COPY`
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts:31` — `toE164`

## Files changed
- **Modified (6):** `warm-transfer.copy.ts`, `warm-transfer.utils.spec.ts`, `warm-transfer.utils.ts`, `warm-transfer-settings.component.html`, `warm-transfer-settings.component.spec.ts`, `automatch-program-card.component.spec.ts`

<details><summary>diffstat</summary>

```
 .../services/warm-transfer/warm-transfer.copy.ts   | 21 +++++++++------------
 .../warm-transfer/warm-transfer.utils.spec.ts      | 22 +++++++++++++++-------
 .../services/warm-transfer/warm-transfer.utils.ts  | 14 ++++++++------
 .../warm-transfer-settings.component.html          |  1 -
 .../warm-transfer-settings.component.spec.ts       | 10 +++-------
 .../automatch-program-card.component.spec.ts       |  6 +++---
 6 files changed, 38 insertions(+), 36 deletions(-)
```
</details>
