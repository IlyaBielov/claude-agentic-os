# ISTL-7974 — Always show the classic filter row in LeadFeed AI Search mode

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-10** · PR [#1000](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1000) → `dev` · branch `feature/ISTL-7974-always-show-classic-filter-row` · commit `2cb8f238f`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
In LeadFeed (/leads) AI Search mode the filter row (State / County / Status and More Filters) used to stay hidden until an AI answer brought filters back (ISTL-7589). Users read that as filters disappearing during AI search. Now the row is always on screen in AI mode, exactly as in Classic mode, together with the Filters button of the pinned compact bar and, on phones, the floating Sort/Filter pill.

Update 2026-11-10 (follow-up PR #1000): after the first PR (#998) reached dev, an AI search such as exclusive leads in Florida showed only the Florida chip; the status from the AI answer did not reach the Status field, the chips, the URL or the leads request (prod was fine). Fixed: every value of the AI answer is applied again, and an AI answer replaces the previous filters as before (a status selected earlier does not survive an answer without one).

## Why it was built this way
- The row is rendered unconditionally instead of tuning the old condition: every remaining branch of it (AI answer with filters, drawer open) only existed to hide the row, and each was a source of empty-card and scroll-lock edge cases. With the row always mounted the filter card can never be empty, so its own visibility condition and the empty-card style were removed as dead code.
- No mockup: the reference look is the current Classic mode, as the ticket says.
- The phone pill uses the same conditions as in Classic (phone width, compact bar pinned, the page opted in, All filters not open); only the AI-mode exclusion was dropped.
- The State and County field (combined-state-county-filter flag) is not a form control: it resolves the raw state of an AI answer itself and emits it. With the row always mounted, that emit can come while the form still holds the previous filters (the form syncs from the store one pass later), so writing the whole form from it put the stale values over the answer. The field now writes only its own state and county keys to the store and patches the form silently. Restoring the old conditional rendering to fix the order of updates was rejected as fragile.
- The filters store is application-wide, so an open All filters drawer used to survive navigation and reopen, with the page locked, on the next page that shows filters (for example /saved-leads, or back to /leads). The filter row now closes the drawer when it is destroyed.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- AI mode, before any AI search: the row and More Filters are visible under the AI field.
- After an AI answer with filters the row controls, the chips, the URL and the leads request carry the values of that answer (state, status, search); a status chosen before is replaced, not kept; after an answer with search only, Clear all or the All leads pill the row stays.
- Changing a control by hand reruns the lead list and updates chips and URL; the AI prompt text is not touched.
- Switching AI and Classic neither hides nor resets the row; the row no longer animates in on the switch because it never leaves.
- Leaving a page with All filters open no longer leaves the next page unscrollable.

## Visual changes
LeadFeed /leads in AI mode, desktop and phone (390 px): the filter row appears under the AI field and Saved filters, styled as in Classic. Orders and MyCRM (/my-leads) are unchanged. No Figma frame.

## Risk & regressions
Limited to the shared search-filters module. Pages without AI search (MyCRM, Orders, AutoMatch, Issues, Lead Hub) never entered the AI branch, so for them the row is as before. The drawer-close-on-leave change touches every page that hosts the filters: an unapplied All filters selection is kept across close as before. No feature flag.

## How to verify
Log in as a buyer (wholesaler) on dev, open /leads and switch to AI Search mode.
- Before any search: the State / County / Status row and More Filters are visible.
- Reload /leads?state=TX in AI mode: the State control is prefilled.
- From a clean /leads (no saved filter) run the AI search exclusive leads in Florida: Status shows Exclusive in the field, as a chip and in the URL, and the leads request carries status=exclusive. Start from /leads?status=sale and run an AI search without a status: Sale is gone. At 375 px the Exclusive chip and the request are the same.
- Run an AI search that returns filters: controls match the chips; change State by hand: the list reloads, chips and URL update, the AI text stays.
- Scroll: the compact bar shows Filters with the counter; at 390 px the floating Sort/Filter pill appears.
- Open All filters, then follow a menu link to Saved leads without closing it: the new page scrolls and no drawer is open.
- /my-leads looks as before. The full unit suite passes.

## Context for whoever picks this up next
- SearchFiltersStore is provided in root for /leads, /saved-leads and /my-leads (pages like Issues, AutoMatch and Lead Hub provide their own instance), so its state, including the drawer flag isOpen, outlives a page. Anything a page opens in that store must be closed when the page goes.
- The AI/Classic mode is persisted in localStorage (istl-search-mode) for signed-in users; aiModeActive in the component also requires the page config to allow AI search, so pages without it are always Classic.
- An AI answer is written to the store in the middle of a render pass; the filter row form catches up one pass later. Any control that emits on its own (not through the form) must write only its own keys to the store, or it will put the stale form over the answer.
- The All filters drawer and the body no-scroll class are owned by the filter row component; the class is removed both by its effect and on destroy.



## Entry points
- `src/app/modules/search-filters/search-filters.component.ts:66` — `SearchFiltersComponent` (`app-search-filters`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/modules/search-filters/components/filters/filters.component.ts:74` — `FiltersComponent` (`app-filters`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/modules/search-filters/store/search-filters.store.ts:62` — `queryKey`

## Files changed
- **Modified (7):** `filters.component.spec.ts`, `filters.component.ts`, `search-filters.component.html`, `search-filters.component.scss`, `search-filters.component.spec.ts`, `search-filters.component.ts`, `search-filters.store.ts`

<details><summary>diffstat</summary>

```
 .../components/filters/filters.component.spec.ts   | 59 ++++++++++++++++++++
 .../components/filters/filters.component.ts        | 18 +++---
 .../search-filters/search-filters.component.html   | 65 ++++++++++------------
 .../search-filters/search-filters.component.scss   |  9 ---
 .../search-filters.component.spec.ts               | 48 +++++++++++++++-
 .../search-filters/search-filters.component.ts     | 40 ++-----------
 .../search-filters/store/search-filters.store.ts   | 15 +----
 7 files changed, 150 insertions(+), 104 deletions(-)
```
</details>
