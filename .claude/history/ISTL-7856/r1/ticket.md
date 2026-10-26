---
ticket: ISTL-7856
type: Task
generated: 2026-10-22T07:16:01+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7856 — Make lead feed search suggestions appear instantly and stop the panel from flickering

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7856

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-10-21  |  **Updated:** 2026-10-22  |  **Labels:** —

## Description

Context

When a user types in the lead feed search, the suggestions panel ("Instant Results") disappears on every keystroke and then animates back in. It feels slow and jumpy, even though the suggestions endpoint (GET /v2/search/lead-suggestions) responds in about 300 ms. The delay comes from the frontend, not the backend.

How the frontend handles each keystroke now:

1. onInput() clears the current suggestions (suggestions.set([])). While a request is in flight, Recent Searches are hidden too, so showDropdown() turns false and the panel unmounts with a 150 ms leave animation.

2. The request is held by debounceTime(300) and only then sent. The backend takes about 300 ms on top of that.

3. The panel mounts again with a 200 ms enter animation, and the rows cascade in (140 ms each, 16 ms stagger).

Each keystroke can take close to 1 second before results are readable, and the panel blinks the whole time.

Reference for the target behaviour: the search suggestions panel on https://rozetka.com.ua/. Once it is open, it stays open while you type and only its content updates.

Scope

FE only, ispeedtolead-fe:

1. Keep the panel open while the input has focus. Typing must not close and reopen it. The panel closes only when focus leaves the search control (current focusout logic), on Escape, or when a suggestion or search is applied.

2. Update rows in place. Keep showing the previous rows until the new response arrives, then swap them without re-running the panel enter animation.

3. Make suggestions feel instant. Cut the time from keystroke to visible results as much as possible: shorter or no debounce, caching results for recent queries, and so on. The developer picks the exact approach.

4. Faster animations. Shorten the panel enter/leave animation and the row cascade. The open animation plays only when the panel first opens, not on every update.

5. Mobile. Check the same flow on real mobile devices (iOS Safari, Android Chrome) and speed it up there too. The same component is also used in the mobile select filter (istl-select-mobile).

Out of scope

1. Backend changes to the suggestions endpoint.

2. Changes to which suggestions are returned or how they are ranked.

3. Visual redesign of the panel.

Technical notes

1. Component: ispeedtolead-fe/src/app/shared/ui/form/istl-search/ (.ts / .html / .scss). Service: src/app/core/services/search-suggestions.service.ts.

2. Main hosts: modules/search-filters/components/filters-search (lead feed) and istl-select-mobile.

3. Keep keyboard navigation, aria-activedescendant, the implicit Enter on the Combined suggestion, Recent Searches and the viewport height cap working as they do now (see ISTL-7398, ISTL-7632).

4. Stale rows must never be applied by Enter for a query they don't belong to. The existing cachedQuery guard has to keep working.

Acceptance criteria

1. With focus in the search field and suggestions visible, typing more characters does not close or reopen the panel, and there is no visible blink or enter animation between keystrokes.

2. The panel closes only when focus leaves the search control, on Escape, or after a suggestion, recent search or search is applied.

3. Suggestions for a query that was already fetched in this session (e.g. after Backspace) appear immediately, without a network request. For a new query, rows appear no later than ~100 ms after the suggestions response arrives (time from keystroke to request start + time from response to render, measured in DevTools).

4. The panel open animation runs only on the first open and lasts no more than about 100 ms. Row updates have no cascade delay.

5. The same behaviour is verified on iOS Safari and Android Chrome, with no extra delay compared to desktop.

6. Keyboard navigation, Recent Searches, the Combined-suggestion Enter and existing unit tests (istl-search.component.spec.ts) still pass.

Related

ISTL-7398 (original elastic search suggestions), ISTL-7632 (panel height cap).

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

- ✓ **пов'язаний** `ISTL-7398` — [HOT FEATURE] Improve elastic search suggestions *(Done)*
- ✓ **пов'язаний** `ISTL-7632` — [HOT FIX]Suggestions dropdown: scroll обрывается, не доходит до Recent Searches *(Done)*

### `ISTL-7398` — [HOT FEATURE] Improve elastic search suggestions

**пов'язаний**  |  Task  |  Done  |  пріоритет 🔥 Hot Feature  |  Danylo Lozenko  |  резолюція: Done

Design: https://www.figma.com/design/QzWDyvQVJulYGvVQhigxsS/iSpeedToLead-Inc.?node-id=56437-14239&t=YQGIgmlYwNGe10o9-4 

Goal

Upgrade the leads search autocomplete so a user can type a natural multi-attribute query (e.g. Los Angeles single family 2 bedrooms not listed) and get:

1. one Combined suggestion for the whole phrase,

2. the phrase split into components, each shown under the category it came from,

3. a leads count next to every suggestion.

Design reference: see attached design(San Diego, CA, Single Family, 2 Beds → Combined 847 leads / County, city 3 847 / Property Type 2 156 / Bedrooms 1 423).

Current state …

## Change history (relevant edits — raw facts, judge freshness in analysis)

- 👤 assignee changed 1× — latest — → **Ilya Bielov** by Sergey Maystrenko *(2026-10-21)*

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
- [x] Changelog scanned — 7 events, 0 content edit(s), 1 assignee move(s), 0 reopen(s), 2 status toggles
- [x] Attachments listed — 0 (download via jira-attachments.sh)
- [x] Attachment context map — 0/0 referenced in ticket text
- [x] attachments/manifest.tsv written — 0 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
