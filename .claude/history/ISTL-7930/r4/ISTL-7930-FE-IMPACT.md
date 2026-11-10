# ISTL-7930 — [Support request] [MyCRM] Add lead type filter to orders table

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-09** · PR [#997](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/997) → `dev` (follow-up to [#987](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/987), [#988](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/988) and [#992](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/992)) · branch `feature/ISTL-7930-add-lead-type-filter-orders` · commit `949b601f4`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
MyCRM users asked to filter their orders by lead type. The Lead type column header in the MyCRM orders table (/my-leads, list view) now has a funnel button that opens a single-choice menu: All lead types (default), Exclusive, Sale. Picking a type reloads the table with only matching orders across all pages (filtered on the server), shows a chip (Lead type: Exclusive or Sale) in the toolbar, and highlights the funnel. The same page serves the admin Orders list, so the filter appears there too.

**Update 2026-11-05 (PR #988):** visual follow-up. The funnel now looks like the sort icons next to Date and Source (small, gray, no background, inline with the label); the chip moved from its own row into the toolbar, left of Customize Columns, and is blue. Filtering behaviour is unchanged.

**Update 2026-11-06 (PR #992):** fix after testing. In the card layout the Lead type button with an active type had dark gray text and funnel on the blue background, hard to read. They are white now. Nothing else changed.

**Update 2026-11-09 (PR #997):** fix after testing. An old MyCRM link with `?lead_status=sale` (or `exclusive`) showed a Sale chip, Selected (1) and a badge 1 on All filters while the table listed every type. The All filters panel now ignores `lead_status` from the URL, and the page drops the key at the first navigation (page change, sort, picking a type). Old links open with All lead types and no chip. Filtering itself is unchanged.

## Why it was built this way
- **Server-side filter via `lead_status`** on `GET /api/orders/all` (BE PR #978): the filter must cover all orders, not the loaded page. The parameter is sent only when a type is picked; for All it is omitted, which the BE treats as all types.
- **The same type is passed to the New counter and to the Show N results probe** in More filters, so every number on the page describes the same set.
- **Ephemeral state, not URL or column preferences**: the ticket says the choice resets on reload. The old unused `lead_status` key was removed from the page filters object, because URL hydration would otherwise reset or persist it.
- **Old links ignored in the All filters panel too** (2026-11-09): the panel reads every URL parameter that is not on its ignore list, so removing `lead_status` from the page alone left the panel showing a chip for a filter the table did not apply. `lead_status` is now on the orders panel ignore list. Rejected: switching the orders panel to an allow-list of URL keys, which would touch every MyCRM panel filter; and applying the old link to the table, which the ticket rules out (the choice is not persisted).
- **Hidden column or Board view resets the filter to All**: no column means no filter, so a hidden filter never keeps narrowing results invisibly. The kanban request never carries `lead_status`.
- **Funnel styled like the sort icons**: the column header reads as one row of small gray icons; the pale-blue square of the first version stood out from the Date and Source sort arrows. The button keeps one 20px box in every state so the header does not shift when it gets a background.
- **Chip in the toolbar, not a row of its own**: a separate row above the table pushed the table down only while a filter was active. The chip uses the colors of the active funnel so the two read as one control. The shared chip component is untouched; the colors are scoped to this page.
- **Card layout gets a Lead type button**: below 768px of table width the table renders cards without a header row. The button above the cards opens the same menu. It is tied to the table card mode, not to the window width, so tablets around 768 to 815px wide are covered.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Default is All lead types: no chip, every order shown, including legacy Raw leads and leads without a type.
- Exclusive or Sale: menu closes, table and pagination show only that type (refunded orders included, shown as before), page resets to 1, chip in the toolbar and highlighted funnel appear.
- Chip × or All lead types: back to all orders.
- No matches: the table shows No leads match this filter. with a Clear filter button (clears only the lead type; search and other filters stay).
- An old link with `?lead_status=` opens with All lead types: no chip in the All filters panel, no badge, every type in the table. The key leaves the address at the first navigation.
- Reload, hiding the Lead type column in Customize Columns, or switching to Board: filter resets to All.
- If the filtered request fails, the empty state with No leads match this filter. is shown (the unfiltered table shows its usual empty state in the same case).

## Visual changes
- Lead type column header: label plus an 11px gray funnel inline, like the sort icons, no background. While the menu is open: gray funnel on a pale-blue 20px square. Type active: blue funnel on the pale-blue square with a small blue dot in the top-right corner.
- Menu: white card with the title Filter by lead type, three rows; the selected row is pale blue with a blue check.
- Chip in the toolbar, left of Customize Columns, while a type is active: pale-blue background, blue text and ×. Empty state with Clear filter.
- Card layout: a Lead type button in the toolbar. Idle: pale-blue background, blue text and funnel. Type active: blue background, white text and funnel (white since 2026-11-06; before that the text fell back to dark gray). Mockup: the screenshot attached to the ticket (no Figma frame).

## Risk & regressions
Confined to the MyCRM orders page (MyLeadsModule), which also renders the admin Orders list. `src/theme/stl-material-menu.scss` gets a new block scoped to `.lead-type-filter__panel`; other menus are untouched. Old bookmarks with `?lead_status=` in the URL are ignored by the table and, since 2026-11-09, by the All filters panel (`ORDERS_CONFIG.ignoredQueryParams` in the shared search-filters module, orders entity only; other panels are untouched). No feature flag. Merging into dev conflicts in `my-leads.module.ts` (imports), resolved at merge.

## How to verify
On dev, log in as a buyer with Exclusive and Sale orders, open MyCRM in list view.
1. Click the funnel next to Lead type: menu with All lead types (checked), Exclusive, Sale; no request on open.
2. Pick Exclusive: `GET /api/orders/all?...&lead_status=exclusive`, every row is Exclusive Lead, refunded rows included, chip Lead type: Exclusive.
3. Pick Sale, go to page 2: `page=2&lead_status=sale`, only Sale Lead rows.
4. Chip × or All lead types: request without `lead_status`, all orders, Raw leads visible again.
5. Reload with a type active: back to All, no `lead_status` in the URL.
6. Hide Lead type in Customize Columns: funnel and chip gone, request without `lead_status`.
7. Switch to Board with a type active: board shows all leads, `/api/orders/kanban` without `lead_status`.
8. Window 390px wide: Lead type button above the cards opens the same menu. Pick Exclusive: the button turns blue with white text and a white funnel, next to the chip Lead type: Exclusive.
9. Look at the header: idle funnel gray and inline like the Date and Source sort icons; menu open: pale-blue square; type active: blue funnel, pale-blue square, blue dot; chip blue, in the toolbar row.
10. Open `/my-leads?page=1&lead_status=sale` in a new tab, then the same with `lead_status=exclusive`: no Sale or Exclusive chip in All filters, no badge, Lead type on All, both types in the table, `GET /api/orders/all` without `lead_status`. With `&state=<a state>` added, Selected (1) and the badge count only the state; removing its chip leaves no `lead_status` in the address. Same as admin on the Orders list.
11. On `/my-leads?page=1&lead_status=sale` go to page 2: address `?page=2` without `lead_status`. Pick Exclusive: request with `lead_status=exclusive`, chip Lead type: Exclusive, no `sale` in the address.
12. `/my-leads?page=1&state=GA`: the state chip and badge 1 still appear (the panel still reads its own URL keys).
Unit suite green (component spec for the filter, 5 tests; the search-filters utils spec covers the ignored `lead_status`); tsc, lint and build pass.

## Context for whoever picks this up next
- `lead_status` must never return to the `filters` object of `MyLeadsComponent`: that object is hydrated from and written to the URL, and the ticket forbids persisting the choice. The value lives in the `leadTypeFilter` signal and is merged into the request by `withLeadType()`.
- The All filters panel (`app-search-filters`, entity orders) reads the URL on its own, by an ignore list (`ignoredQueryParams`), not by the key names it knows. A page-owned URL key the panel must not show goes on that list; a grep for the key name will not find this reader.
- Card mode is decided by `IstlTableComponent.isCardMode` (container width under 768px), not by a media query; anything that must appear only in card mode should read that signal.
- Color tokens: use the ones declared in `src/assets/css/_variables.scss` (white is `--color-white`). A `var()` of an undeclared token without a fallback silently drops the declaration, which is how the active button lost its white text.
- The menu panel renders in the CDK overlay, so its styles live globally in `src/theme/stl-material-menu.scss`, next to the table sort menu.
- Orders with legacy `lead_status` values (`raw`, `active`) or none match only All lead types, by BE design.

## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
- `src/app/pages/my-leads/my-leads.component.ts:161` — `MyLeadsComponent` (`app-my-leads`) · shown on `/my-leads`
- `src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.ts:32` — `LeadTypeFilterComponent` (`app-lead-type-filter`)
- `src/app/pages/my-leads/my-leads.module.ts:113` — `MyLeadsModule`
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:204` — `LEADS_COMBINED_LOCATION_CONFIG`

## Files changed
- **Added (4):** `lead-type-filter.component.html`, `lead-type-filter.component.scss`, `lead-type-filter.component.spec.ts`, `lead-type-filter.component.ts`
- **Modified (7):** `search-filters-schema.constant.ts`, `search-filters.utils.spec.ts`, `my-leads.component.html`, `my-leads.component.scss`, `my-leads.component.ts`, `my-leads.module.ts`, `stl-material-menu.scss`

<details><summary>diffstat</summary>

```
 .../constants/search-filters-schema.constant.ts    |  3 +-
 .../utils/search-filters.utils.spec.ts             |  1 +
 .../lead-type-filter.component.html                | 52 +++++++++++++++
 .../lead-type-filter.component.scss                | 78 ++++++++++++++++++++++
 .../lead-type-filter.component.spec.ts             | 65 ++++++++++++++++++
 .../lead-type-filter/lead-type-filter.component.ts | 39 +++++++++++
 src/app/pages/my-leads/my-leads.component.html     | 38 ++++++++++-
 src/app/pages/my-leads/my-leads.component.scss     | 23 +++++++
 src/app/pages/my-leads/my-leads.component.ts       | 52 +++++++++++++--
 src/app/pages/my-leads/my-leads.module.ts          |  4 ++
 src/theme/stl-material-menu.scss                   | 41 ++++++++++++
 11 files changed, 387 insertions(+), 9 deletions(-)
```
</details>
