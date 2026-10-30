# ISTL-7858 — [AutoMatch] Show admin custom Lead price in setup and lock Lead price field

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-28** · PR [#965](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/965) → `dev` (follow-up to [#951](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/951)) · branch `feature/ISTL-7858-show-admin-custom-lead-price` · commit `556f19baf`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
On step 03 (Price & Budget) of the AutoMatch setup, a program that has an admin custom price (`use_custom_price: true` with `custom_price` > 0) no longer shows the standard minimum. The Lead price field shows the custom price, is disabled and carries a grey lock icon. The title reads «Lead price» without «(min. $…)», and the hint under it reads «Your lead price is a custom rate set by our team, so it can't be changed here. Contact us if you have questions.» The Setup Summary, Leads/month and the launch confirmation use the same custom price. Monthly budget and Weekend lead delivery stay editable. When the admin changes or removes the custom price, the next open of the setup shows the new price locked, or the regular editable field with its minimum.

**2026-10-28 update (PR #965, after QA):** the question-mark icon and the priority tooltip next to the Priority level are removed entirely, for every user (custom price or not). The block now shows only the «Priority» label, the three boxes and the level.

## Why it was built this way
- **The program's own `use_custom_price` + `custom_price` drive the lock, not the category.** The admin sets the custom price on the program, and the AutoMatch list card already reads the same pair, so the card and the setup step always agree.
- **A custom price below the program's minimum shows priority Low, never none.** The ticket says a low custom price can show low priority, and the mockup shows $100 → Low. The thresholds (low / medium / high from settings) are unchanged; only the «below minimum → none» branch is skipped for a locked price.
- **The locked price is not validated against the minimum and is never sent by the step.** Saving the budget returns the program with a recalculated `final_lead_price`; the step ignores it for a locked program, otherwise the field and the priority would jump to that number.
- **The launch request still carries the stored `final_lead_price` and no custom keys.** The backend charges the custom price for a locked program and clamps `final_lead_price` to the program's minimum on save, so the field is harmless; sending the custom price as `final_lead_price` was rejected because it would overwrite the seller's own price once the admin removes the custom one.
- **The priority tooltip is removed entirely, with its question-mark icon, for every user.** The BA asked for it in the ticket comment «Remove tooltip entirely» (2026-10-23, screenshot of a regular program with the tooltip crossed out). PR #951 removed only its last sentence; QA failed that on 2026-10-28 and PR #965 removes the whole tooltip.
- **The lock is an SVG sprite icon (`app-icon`, `lucide-icons` → `lock`), not Font Awesome.** The self-hosted Font Awesome subset has no lock glyph, and Font Awesome is being removed from the app.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — `PATCH /api/subscriptions/:id` (monolith `modules/autobuy/autobuy.controller.js`, the owner/non-admin branch around the admin-only field strip): `custom_price` and `use_custom_price` are not stripped from a non-admin body, so a program owner can set their own custom price through the API (for example $1 per lead). The FE locks the field and never sends these keys, but cannot prevent a direct API call; they should be dropped like `custom_rate` / `price_rate` / `rate` for callers without the admin credential.

## Behaviour for the user
- Program with a custom price: Lead price field locked at the custom price with a lock icon, custom-rate hint, no minimum in the title, priority from the custom price (Low when below the minimum), no question-mark icon and no tooltip. Continue works; a budget below the custom price still shows «Lead price exceeds monthly budget…».
- Custom price of 0, null, or `use_custom_price: false`: unchanged editable field with the minimum.
- Fractional or very high custom prices are shown as they are, with no min/max validation error.
- Regular programs: unchanged, except the priority block: no question-mark icon and no tooltip.
- Guest setup: unchanged (a guest draft never has a custom price).

## Visual changes
Step 03 Price & Budget of `/auto-match/:id` and `/auto-match-signup`: the locked Lead price field (grey background, lock icon inside on the right) and its title/hint, desktop and mobile. The mockup is attached to the ticket; its lock is a yellow emoji, the app uses the grey outline lock of the icon set.

## Risk & regressions
- Scope is the Price & Budget step, the shared AutoMatch input component (new opt-in `locked` state, other usages untouched) and the priority badge.
- `dev` already has ISTL-7824 (lead price follows the minimum both ways) in the same files (`with-pricing`, the price-budget step and its spec); the merge into `dev` resolves those conflicts, and both behaviours must survive it.
- PR #965 removes the icon that `dev` already renders as an `app-icon` (ISTL-7708); the merge into `dev` drops it on both sides.
- No feature flag. No API contract change on the FE side.

## How to verify
On `dev`, as an admin set a custom price on a wholesaler's AutoMatch program (admin program settings: use custom price on, custom price 100). Log in as that wholesaler, open the program → Edit → step 03 Price & Budget:
1. Lead price shows 100, disabled, with a lock; title «Lead price» without «(min. $…)»; the custom-rate hint is shown; Setup Summary shows $100.
2. Priority shows Low for a price at or below the low threshold, also when the custom price is below the program minimum (for example 75 at a minimum of 150). There is no question-mark icon next to Priority, and hovering the block shows no tooltip; the same holds for a program without a custom price.
3. Change Monthly budget and Weekend delivery, Continue, launch: the program card shows $100.
4. As admin remove the custom price, reopen the setup: the field is editable with «Lead price (min. $…)».
Unit suite green (2115 tests).

## Context for whoever picks this up next
- The single source of the lock is `hasCustomPrice` / `lockedLeadPrice` in `withPricing`; the step, the summary, Leads/month, the confirm dialog and the priority read it — do not add a second check elsewhere.
- In the step's sync effect the locked branch must stay FIRST with an early return: any PATCH response rewrites the store's `final_lead_price`, and the unlocked branches would copy it into the field.
- A disabled form control reports `valid === false`, so «can continue» checks treat a locked price as valid explicitly.
- `final_lead_price` is not the charged price for a locked program; the backend charges `custom_price`.
- A fast budget edit followed by a Weekend toggle can race the budget PATCH response (seen once in browser tests, not reproduced by hand); the store overwrite on response predates this ticket.

## Entry points
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.ts:57` — `AutoMatchSubscriptionPriceBudgetComponent` (`app-auto-match-subscription-price-budget`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-input/auto-match-subscription-input.component.ts:26` — `AutoMatchSubscriptionInputComponent` (`app-auto-match-subscription-input`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts:19` — `AutoMatchSubscriptionPriorityComponent` (`app-auto-match-subscription-priority`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/pages/auto-match-subscription/features/with-pricing.feature.ts:44` — `withPricing`

## Files changed
- **Added (3):** `auto-match-subscription-priority.component.spec.ts`, `with-pricing.feature.spec.ts`, `auto-match-subscription-price-budget.component.spec.ts`
- **Modified (11):** `auto-match-subscription-input.component.html`, `auto-match-subscription-input.component.scss`, `auto-match-subscription-input.component.ts`, `auto-match-subscription-priority.component.html`, `auto-match-subscription-priority.component.scss`, `auto-match-subscription-priority.component.ts`, `auto-match-subscription-save-button.component.spec.ts`, `with-pricing.feature.ts`, `PRICE_BUDGET_LOGIC.md`, `auto-match-subscription-price-budget.component.html`, `auto-match-subscription-price-budget.component.ts`

<details><summary>diffstat</summary>

```
 .../auto-match-subscription-input.component.html   |  11 +
 .../auto-match-subscription-input.component.scss   |   7 +-
 .../auto-match-subscription-input.component.ts     |   5 +-
 ...auto-match-subscription-priority.component.html |   1 -
 ...auto-match-subscription-priority.component.scss |   6 -
 ...o-match-subscription-priority.component.spec.ts | 118 +++++
 .../auto-match-subscription-priority.component.ts  |   7 +-
 ...atch-subscription-save-button.component.spec.ts |  39 +-
 .../features/with-pricing.feature.spec.ts          | 156 ++++++
 .../features/with-pricing.feature.ts               |  16 +-
 .../PRICE_BUDGET_LOGIC.md                          |  10 +
 ...-match-subscription-price-budget.component.html |  32 +-
 ...tch-subscription-price-budget.component.spec.ts | 532 +++++++++++++++++++++
 ...to-match-subscription-price-budget.component.ts |  18 +-
 14 files changed, 931 insertions(+), 27 deletions(-)
```
</details>
