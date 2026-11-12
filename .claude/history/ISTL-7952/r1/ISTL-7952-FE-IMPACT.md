# ISTL-7952 — [AutoMatch] Do not show Low priority for custom lead price

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-05** · PR [#986](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/986) → `dev` · branch `feature/ISTL-7952-do-not-show-low-priority` · commit `b79d223a1`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
On AutoMatch setup step 03 (Price & Budget), a program whose lead price was set by an admin (custom price, the Lead price field is locked with a lock icon) no longer shows the Priority block next to the price when that price falls in the Low band. Medium and High keep showing as before. Programs without a custom price are unchanged, Low included.

## Why it was built this way
- **Low hidden only when the price is locked.** Low next to an editable price tells the user to raise the price; with a locked custom price the user cannot act on it, so the hint only confuses. Medium and High carry no such call to action and stay.
- **The rule lives in the Priority component, not in the step template.** The component already owns the Low/Medium/High calculation and reads `hasCustomPrice` from the store; the step does not need to know the rule.
- **Removed from the DOM (`@if`), not hidden with CSS.** The block carries `role=status` with an aria-label; a CSS-hidden block would still be announced as Priority level low.
- **No new threshold.** Low is the existing band (`price <= fpm_priority_low`), so a custom price exactly at the Low threshold is hidden and one dollar above shows Medium.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Custom price in the Low band (at or below `fpm_priority_low`, 200 on dev; also a custom price below the program minimum): no Priority label, value or bars next to the locked field.
- Custom price above `fpm_priority_low`: Priority Medium or High shows as before.
- No custom price: as before.
- Continue / saving the step: as before (the locked price is still not sent).

## Visual changes
Step 03 Price & Budget, locked custom price in the Low band: the Priority block next to the Lead price field is gone. No Figma frame; the ticket screenshot shows the block crossed out.

## Risk & regressions
Small. One render condition in one component used only on step 03 (`/auto-match-signup`, `/auto-match/:id`). No requests, fields or feature flags change. The empty wrapper next to the price field stays in the DOM with no visible content.

## How to verify
On dev, as a buyer whose AutoMatch program has `use_custom_price: true` (an admin sets the custom price), open the program at step 03 Price & Budget:
- custom price 100 or 200 → the Lead price field is locked, no Priority block next to it;
- custom price 201 or 250 → Priority Medium; 350 → Priority High;
- a program without a custom price → Priority shows as before, Low included.
Unit suite green; tsc, lint and the dev build pass.

## Context for whoever picks this up next
- `hasCustomPrice` (`use_custom_price && custom_price > 0`) is the same source that locks the price field, so the block hides only when the field is actually locked.
- The priority input on a locked program is `custom_price`, not `final_lead_price`; a PATCH response must not overwrite it, or Low could flip to High after saving the budget.
- The Low boundary is shared with the priority calculation; changing the thresholds changes where the block hides.
- Step behaviour for a locked custom price is described in `PRICE_BUDGET_LOGIC.md`, section Locked custom price.

## Entry points
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts:17` — `AutoMatchSubscriptionPriorityComponent` (`app-auto-match-subscription-priority`) · shown on `/auto-match-signup`, `/auto-match/:id`

## Files changed
- **Modified (5):** `auto-match-subscription-priority.component.html`, `auto-match-subscription-priority.component.spec.ts`, `auto-match-subscription-priority.component.ts`, `PRICE_BUDGET_LOGIC.md`, `auto-match-subscription-price-budget.component.spec.ts`

<details><summary>diffstat</summary>

```
 ...auto-match-subscription-priority.component.html |  2 +-
 ...o-match-subscription-priority.component.spec.ts | 35 ++++++++++++++++++----
 .../auto-match-subscription-priority.component.ts  |  7 +++++
 .../PRICE_BUDGET_LOGIC.md                          |  1 +
 ...tch-subscription-price-budget.component.spec.ts | 16 +++++-----
 5 files changed, 46 insertions(+), 15 deletions(-)
```
</details>
