---
ticket: ISTL-7787
type: Task
generated: 2026-10-21T11:53:40+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7787 — Add Year built filter to Leadfeed filters

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7787

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-08  |  **Updated:** 2026-10-21  |  **Labels:** Reopen, script

## Description

Lead Feed filters have no Year built filter. Add a Year built filter below Years of ownership, using the same component (Min/Max inputs plus a range slider) and the same year values as AutoMatch.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### 🟠🛠️ Notes for DEV
Script to preview: {{node modules/leads/scripts/migrateLegacyYearBucket.js --dry-run }}

Script to apply: node modules/leads/scripts/migrateLegacyYearBucket.js --apply

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
TJ@ispeedtolead.com

### Assigned BE
Vladimir Timonin

### Assigned FE
Ilya Bielov

### Acceptance criteria
- A Year built filter appears in Leadfeed filters directly below Years of ownership, styled the same way.

- The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.

- The inputs and range slider behave exactly like the Years of ownership filter.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **блокує** `ISTL-7681` — OpenSearch-backed live filter counts for the Lead Feed *(Ready for FE)*

### `ISTL-7681` — OpenSearch-backed live filter counts for the Lead Feed

**блокує**  |  Task  |  Ready for FE  |  пріоритет Medium  |  Dmytro Ovcharenko

Context

The research in ISTL-7630 confirmed that the redesigned More Filters modal can be built on OpenSearch in istl-monorepo. The interactive prototype is attached to ISTL-7630 (more-filters-clean.html, all numbers in it are synthetic).

Today the user picks filters blind and only sees the result after applying them. In the new modal every option shows a live count of leads, and that count reacts to all other active filters. The user sees what each option adds or removes before applying anything, and gets a way back when the result is small or empty.

This ticket covers the backend endpoint and the frontend modal. It follows the prototype, with the changes listed under Scope.

Scope …

**Acceptance criteria:**
1. POST /search/leads/filter-counts returns the total, per-group and per-option counts and the state → county tree in one response.

2. For any selection, total equals the number of leads the Lead Feed returns for the same filter object.

3. When search-bar text is sent, q_count equals the feed result for that text alone, and it does not change when modal filters are toggled.

4. For a non-premium user, premium groups are absent from the response and their selection does not affect any count.

5. For seller motivation, selecting two values and then adding a third changes the total by exactly the delta shown on the third value. …

## Development (PRs / branches — Jira dev panel)

- **#936** `MERGED` — [ISTL-7787] test(search-filters): guard the Year built clamp at the edges (follow-up)
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/936  ·  `feature/ISTL-7787-add-year-built-filter-leadfeed` → `dev`  ·  updated 2026-10-19
- **#918** `MERGED` — [ISTL-7787] fix(search-filters): type years key by key and keep edge buckets in the Year built filter
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/918  ·  `feature/ISTL-7787-add-year-built-filter-leadfeed` → `dev`  ·  updated 2026-10-14
- **#909** `MERGED` — [ISTL-7787] feat(search-filters): add Year built range filter to LeadFeed
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/909  ·  `feature/ISTL-7787-add-year-built-filter-leadfeed` → `dev`  ·  updated 2026-10-09
- **#101** `MERGED` — ISTL-7787 - Add Year built filter to Leadfeed filters
  - https://github.com/iSpeedToLead/istl-monorepo/pull/101  ·  `feature/ISTL-7787/add-year-built-filter` → `dev`  ·  updated 2026-10-15
- **#100** `DECLINED` — ISTL-7787 - Add Year built filter to Leadfeed filters
  - https://github.com/iSpeedToLead/istl-monorepo/pull/100  ·  `feature/ISTL-7787/add-year-built-filter` → `dev`  ·  updated 2026-10-15
- **#926** `MERGED` — ISTL-7787 - Add Year built filter to Leadfeed filters
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/926  ·  `feature/ISTL-7787/add-year-built-filter` → `dev`  ·  updated 2026-10-19
- **#920** `MERGED` — ISTL-7787 - Add Year built filter to Leadfeed filters
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/920  ·  `feature/ISTL-7787/add-year-built-filter` → `dev`  ·  updated 2026-10-16
- branch `feature/ISTL-7787-add-year-built-filter-leadfeed` — iSpeedToLead/ispeedtolead-fe
- branch `feature/ISTL-7787/add-year-built-filter` — iSpeedToLead/istl-monorepo

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7787`; context+captions: `attachments/INDEX.md`)

- `34081` image-20261008-075636.png — image/png — 39539 B — Acceptance criteria #1
- `34185` ISTL-7787-FE-IMPACT.md — application/octet-stream — 10461 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **🟠🛠️ Notes for DEV** edited by Vladimir Timonin *(2026-10-15)*
  - after:  Script to preview: {{node modules/leads/scripts/migrateLegacyYearBucket.js --dry-run }}
Script to apply: {{node modules/leads/scripts/migrateLegacyYearBucket.js --apply}}
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-10-08)*
  - before: * A {{Year built}} filter appears in Leadfeed filters directly below {{Years of ownership}}, styled the same way.
* The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.
* The inputs and range slider behave exactly like the Years of ownership filter.
  - after:  * A {{Year built}} filter appears in Leadfeed filters directly below {{Years of ownership}}, styled the same way.
* The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.
* The inputs and range slider behave exactly like the Years of ownership filter.

!image-20261008-075636.pn
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-10-08)*
  - after:  * A {{Year built}} filter appears in Leadfeed filters directly below {{Years of ownership}}, styled the same way.
* The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.
* The inputs and range slider behave exactly like the Years of ownership filter.
- **description** edited by Natalia Dirieieva *(2026-10-08)*
  - after:  Lead Feed filters have no Year built filter. Add a {{Year built}} filter below {{Years of ownership}}, using the same component (Min/Max inputs plus a range slider) and the same year values as AutoMatch.
- 👤 assignee changed 7× — latest — → **Ilya Bielov** by Oleksii Vasylenko *(2026-10-21)*

_Status: 13 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Oleksii Vasylenko** *(2026-10-21)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

1. Max усередині останнього скінченного бакета не включає відкритий бакет

Years of ownership:

1. Відкрити https://dev.is2l.net/leads без параметрів у URL.

2. Натиснути All filters і прокрутити до Years of ownership.

3. Під слайдером без фільтра видно 832 leads in range.

4. Клікнути в Max years, ввести 40 і натиснути Tab.

5. У полі Max з'являється 50, а права ручка стоїть на одну позицію лівіше від 50+.

6. На кнопці внизу видно Show 818 results. Натиснути її.

7. Перевірити результат:

8. чип: Years of ownership: 0 - 50;

9. URL: lead_details[owned_years]=0-1;2-5;6-9;10-14;15-19;20-29;30-50 — 50+ немає.

Lot size (той самий ефект):

1. /leads → All filters → Lot size.

2. Min 1, Tab, Max 15, Tab. Поле Max стає 20, права ручка не на 20+.

3. Show results → URL lot_size_range=1-2;2-5;5-10;10-20, 20+ немає.

1. після «Reset all filters» у Min Years of ownership лишається 0

1. Відкрити https://dev.is2l.net/leads → All filters → Years of ownership.

2. Клікнути в Min years, ввести 10 і натиснути Tab. Поле показує 10, ліва ручка зсувається.

3. Виділити текст у Min years (потрійний клік), натиснути Delete, потім Tab. Поле показує 0, ліва ручка на 0.

4. Натиснути Reset all filters унизу модалки. (задізейблено)

5. Перевірити поле Min years.

6. Очікувано: поле порожнє, видно плейсхолдер Min years.

7. Фактично: у полі лишається 0.

8. Клікнути в Min years і ввести 2, потім 5.

9. Фактично: поле показує 02, потім 025.

10. Натиснути Tab. Поле стає 20: значення 25 знеплене до бакета 20-29.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 7 PR(s), 2 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 7 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 41 events, 4 content edit(s), 7 assignee move(s), 0 reopen(s), 13 status toggles
- [x] Attachments listed — 2 (download via jira-attachments.sh)
- [x] Attachment context map — 1/2 referenced in ticket text
- [x] attachments/INDEX.md written — 2 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 2 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
