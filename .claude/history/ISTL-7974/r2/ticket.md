---
ticket: ISTL-7974
type: Task
generated: 2026-11-10T07:07:59+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7974 — Always show the classic filter row in LeadFeed AI Search mode

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7974

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Hot Feature
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-11-09  |  **Updated:** 2026-11-10  |  **Labels:** reopen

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

## Development (PRs / branches — Jira dev panel)

- **#998** `MERGED` — [ISTL-7974] fix(search-filters): always show the classic filter row in AI mode
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/998  ·  `feature/ISTL-7974-always-show-classic-filter-row` → `dev`  ·  updated 2026-11-09
- branch `feature/ISTL-7974-always-show-classic-filter-row` — iSpeedToLead/ispeedtolead-fe

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34457` ISTL-7974-FE-IMPACT.md — application/octet-stream — 6207 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- 👤 assignee changed 7× — latest Oleksii Vasylenko → **Ilya Bielov** by Automation for Jira *(2026-11-09)*

_Status: 8 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Oleksii Vasylenko** *(2026-11-09)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

Баг: на dev Status з AI-відповіді губиться (на prod працює)

Середовище: dev (dev.is2l.net (http://dev.is2l.net), PR #998 змерджено, merge-коміт 562662406). На prod той самий запит працює коректно.

Кроки відтворення

1. Залогінитись, відкрити LeadFeed /leads, увімкнути AI Search mode.

2. Ввести exclusive leads in Florida і натиснути Enter.

3. Подивитись на чипи Selected і на поле Status у рядку фільтрів.

Очікувано (як на prod): чипи Florida, Exclusive, Search: Florida; у полі Status — Exclusive.

Фактично (dev): лише чип Florida; поле Status порожнє; список лідів не відфільтровано за статусом.

Докази

- AI-відповідь містить статус: POST /api/ai_searches → {{
Unknown macro: {"filters"} 

}}. Так само для інших запитів, напр. new leads in Texas → {{

{"state":"TX","status":"exclusive"}
}}; ці відповіді є в ai_searches (stl-dev).

- Наступний запит POST /api/leads/all іде без status, а URL стає ?state=FL&search=Florida (без status).

- Контрольна перевірка: якщо status приходить через URL (/leads?state=FL&status=exclusive, перезавантаження або Back у браузері), поле Status і чип Exclusive відновлюються правильно. Губиться він лише на шляху AI-відповіді.

- Відтворюється під wholesaler і під адміном, на desktop і на ширині 375 px.

Де шукати (гіпотеза, не підтверджено)

applyAiFilters (search-filters.store.ts:549) і handleFiltersFromApi пропускають status без змін, тобто значення губиться вже після того, як потрапило в store.

Що змінилось з ISTL-7974: в AI-режимі класичний рядок (app-filters) тепер змонтований завжди, тож AI-відповідь потрапляє в живу форму, а не в щойно змонтовану:

- effect у FiltersComponent → updateForm() (form.reset + patchValue);

- istl-select для Status відновлює рядкове значення асинхронно (writeValue → pendingInit → _onChange), а form.valueChanges → store.setFilters(...) записує його назад.

До PR перша AI-відповідь із фільтрами монтувала рядок з нуля (patchValue у конструкторі з emitEvent: false), можливо, тому на prod статус зберігається.

Примітка: на prod немає й інших свіжих комітів dev, тож іншу зміну на dev повністю не виключено.

Пов'язані вимоги: Scope «Застосування AI-відповіді працює як зараз: її фільтри потрапляють у контроли рядка і в чіпи»; AC3.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 2/2 deep
- [x] Custom fields scanned — 3 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 24 events, 0 content edit(s), 7 assignee move(s), 0 reopen(s), 8 status toggles
- [x] Attachments listed — 1 (downloaded after the parse)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
