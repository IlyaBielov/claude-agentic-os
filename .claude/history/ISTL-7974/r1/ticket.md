---
ticket: ISTL-7974
type: Task
generated: 2026-11-09T12:32:39+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7974 — Always show the classic filter row in LeadFeed AI Search mode

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7974

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-11-09  |  **Updated:** 2026-11-09  |  **Labels:** —

## Description

#### Context

LeadFeed search has two modes: Classic (search box + filter row) and AI (natural-language prompt). In AI mode the classic filter row (State / County / Status dropdowns and the "More Filters" button) is hidden by default.

ISTL-6992 brought saved filters into AI mode. ISTL-7589 showed the classic row in AI mode, but only after an AI search that returned at least one filter. The row is still missing in AI mode in several cases:

- before the first AI search;

- after a page reload or opening a shared link: the filters from the URL are applied and the chips are shown, but the row is not;

- after an AI answer with a search term only (e.g. {{
{"search": "Houston"}
}});

- after "Clear all" or the "All leads" pill;

- on a phone, the floating Filters pill never shows in AI mode, even when the row is visible.

Users have to switch to Classic mode just to set a state or a status. The ask is to make filters always visible in AI mode, just like in Classic mode.

#### Scope

FE (ispeedtolead-fe)

- In AI mode, always render the classic filter row (app-filters) in the filter card, the same as in Classic mode.

- Show the "Filters" button with its selected-count badge in the sticky compact bar in AI mode.

- Show the mobile floating Filters pill in AI mode under the same conditions as in Classic mode.

- Applying an AI answer keeps working as now: its filters land in the row's controls and the chips. Changing a value by hand reruns the leads query and does not touch the text in the AI input.

- Remove the conditional logic from ISTL-7589 that becomes dead code: the aiFiltersApplied state slice and its resets in SearchFiltersStore. Update the related comments and unit tests.

#### Out of scope

- The AI prompt, the AI search endpoint and its response shape.

- Entities with config.aiSearch = false (Orders / MyCRM): they already always show the row.

- Merging the two modes or auto-switching between them.

#### Technical notes

- src/app/modules/search-filters/search-filters.component.ts:

- showClassicFilters is currently !aiModeActive() || store.getAiFiltersApplied() || store.getIsOpen(). It becomes unconditional, so the computed and its @if in the template can go.

- showCompactFilters, showFilterInputs and showFilterCard are built on top of it. Keep them consistent, otherwise the result is an empty white card or a filter row cut off mid-use (see the comments in the file).

- showFloatingActions excludes AI mode with !this.aiModeActive(). Drop that condition.

- src/app/modules/search-filters/store/search-filters.store.ts: aiFiltersApplied is written in applyAiFilters, clearFilters and setSavedFilters. Nothing reads it except search-filters.component.ts, so it can be removed.

- Keep the body.no-scroll cleanup in FiltersComponent from ISTL-7589: the row still unmounts when the user leaves the page.

- app-search-filters is rendered on every page that uses app-leads-list: /leads, /, /homepage2, /saved-leads, /bookmarks-leads, /leadfeed-frame, /get-leads, /get-leads-signup. The guest /get-leads forces AI mode off, so nothing changes there.

#### Acceptance criteria

1. LeadFeed (/leads), logged-in user, AI mode, no search run yet: the State / County / Status row and the "More Filters" button are visible below the AI input.

2. Reloading /leads in AI mode with filters in the URL shows the row with the controls pre-filled from the URL.

3. After an AI search that returns filters, the row's controls show the same values as the chips in the Selected filters row.

4. After an AI search that returns only a search term, and after "Clear all" or the "All leads" pill, the row stays visible.

5. Changing a value in the row reruns the leads query, updates the chips and the URL, and keeps the text in the AI input.

6. "More Filters" opens in AI mode and applies its values on Apply.

7. Scrolling down in AI mode pins the compact bar with a "Filters" button and a correct selected-count badge. On a phone (≤ 767 px) the floating Filters pill is shown instead.

8. Switching between AI and Classic mode does not hide or reset the row and does not leave an empty card above the search bar.

9. Orders / MyCRM (/my-leads): no visual changes.

10. No new console errors in either mode. The page is not left with overflow: hidden after closing "More Filters" or leaving the page.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **пов'язаний** `ISTL-6992` — [HOT FEATURE] Display saved filters in AI Search mode *(Done)*
- ✓ **пов'язаний** `ISTL-7589` — Show filter controls in LeadFeed after an AI Search is applied *(Done)*

### `ISTL-6992` — [HOT FEATURE] Display saved filters in AI Search mode

**пов'язаний**  |  Task  |  Done  |  пріоритет Medium  |  Oleksii Vasylenko  |  резолюція: Done

Currently, saved filters appear in standard search views but are not surfaced in the AI Search view. Extend the saved filters functionality so that saved filters are also displayed within the AI Search view, matching the behavior in standard search views.

**Acceptance criteria:**
- Saved filters block is visible in AI Search view

- Selecting a saved filter applies it correctly to AI Search results

### `ISTL-7589` — Show filter controls in LeadFeed after an AI Search is applied

**пов'язаний**  |  Task  |  Done  |  пріоритет Medium  |  Danylo Lozenko  |  резолюція: Done

#### Context

LeadFeed search has two modes: Classic (search box + filter row) and AI (natural-language prompt). In AI mode the whole classic filter row is hidden — State / County / Status dropdowns and the "More Filters" button — and so is the "Filters" button in the sticky compact bar.

At the same time the AI answer is applied as a perfectly normal filter set: the response {{{"filters": 

{...}
, "search": "..."}}} goes through applyAiFilters() into SearchFiltersStore, the leads request is filtered exactly as it would be in Classic mode, and the values render as chips in the Selected filters row. …

## Change history (relevant edits — raw facts, judge freshness in analysis)

- 👤 assignee changed 2× — latest Dmytro Ovcharenko → **Ilya Bielov** by Dmytro Ovcharenko *(2026-11-09)*

_Status: 2 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 0 PR(s), 0 branch(es)
- [x] Related tickets fetched — 2/2 deep
- [x] Custom fields scanned — 3 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 8 events, 0 content edit(s), 2 assignee move(s), 0 reopen(s), 2 status toggles
- [x] Attachments listed — 0 (downloaded after the parse)
- [x] Attachment context map — 0/0 referenced in ticket text
- [x] attachments/manifest.tsv written — 0 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
