---
ticket: ISTL-7796
type: Task
generated: 2026-11-03T08:48:27+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7796 — Clean up dead parameters in saved lead filters and stop saving new ones

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7796

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-10-08  |  **Updated:** 2026-11-03  |  **Labels:** —

## 🆕 Delta

- 🆕 **new comment** by Ilya Bielov *(2026-11-03)*
- 🔀 status: Ready for FE → **FE In progress**
- ✏️ **field edited: Status category**

## Description

#### Context

A report on saved Lead Feed filters (user_filters) showed that many filters return 0 leads. We checked it against production data (2026-10-08, 59,190 filters, leads since 2026-01-01).

Most rows in the report are not broken data: the filter is just narrow (counties with few leads, Land, strict Deal Predictor grades). But a real part of the filters contains parameters or values that no lead can match any more. Users with such filters see an empty feed, or get no notifications, without any hint why.

These leftovers piled up because every past cleanup only touched the one parameter of its own ticket (ISTL-7380 – SMS Marketing/Direct e-mail, ISTL-7575 – owner, lot size migration – only the | format). Renames and removed fields were never migrated in user_filters. Some dead values are still offered by the UI today, so new broken filters keep appearing (latest ones are from 2026-09-30).

#### What is dead (prod numbers)

Query keys are stored flat, e.g. query["lead_details[goal]"].

- Retired sources in source: YouTube Ads (902 filters), Retargeting Leads (430), Google Discovery (67), Bing Search (61), Tik Tok Ads, Local Facebook Groups, Call, Predictive AI Data Call, Follow Up PPC Lead (highest contract conversion rate). No lead in 2026 has any of them. 1,045 filters contain at least one; 153 contain only retired sources and always return 0.

- source saved in a wrong format: 8 filters like Google Ads Ppc;Google Search Seo (wrong case, ; instead of ,).

- Removed keys: lead_details[source] (17), lead_details[property_conditions] (16), lead_details[predictor_rate] (9), lead_details[owner] (3, left after 

ISTL-7575
Done

), lead_details[mortgage] (2). source and predictor_rate live as top-level keys now.

- Renamed goal: Selling a vacant/non-occupied house → Selling a vacant/non-occupied property (203 filters).

- Old property types in lead_details[multifamily]: Attached, Detached, Semi-detached, Manufactured, Recreational, Development, Industrial, Office, Storage (~65 values in total).

- Old lot_size_range formats: 0 - 1 acre (3), 1,5;5,inf (1, created on 2026-09-17, i.e. after the lot size migration).

- Broken values: lead_details[sell_fast]=[object Object] (1); county_slugs that don't exist in counties: prince-george-s-md, richmond-city-va, st-mary-s-md, dade-fl, empty slugs, and one list separated by ;.

- Junk keys copied from the URL: utm_*, _gl, page, sort_field, sort_direction, open_lead, bookmark, amp;status, amp;state.

SMS is a new live source. It must stay, even though no leads have it yet.

#### Scope

FE (ispeedtolead-fe)

- Remove YouTube Ads and Retargeting Leads from src/app/shared/classes/sources.ts, and from the AutoMatch and subscription2 source lists. Keep SMS.

- Check whether 2-story should stay in the property type options (core/services/leads.service.ts, shared/constants/lead-params-ab.ts). It is used in 2,027 filters, but no lead in the last 90 days has this value.

- Find where lot_size_range is still saved in the old 1,5;5,inf format, and where [object Object] gets into sell_fast, and fix both.

- Save only filter parameters into a saved filter, not the whole URL query (no utm_, page, sort_, etc.).

BE (ispeedtolead-be)

- Validate query when a filter is created or updated (controllers/userFilters.js): allowed keys only, known values for enum-like keys (source, lead_details[*], predictor_rate, lot_size_range, county_slugs).

- Remove YouTube Ads from categories.ressurected_sources if it is not needed any more (confirm with product first).

- Fix value matching for options that end with {} in the legacy Mongo query builder (controllers/leads.js, _query$, around lines 458–467). {} is replaced with . and the value is wrapped in \b…\b, so 50+ (owned years) and 5000+ (square) never match. Prod has 5,588 leads with owned_years=50+ and 2,602 with square=5000+. This builder is used by count, many, getPublic and provider. The Lead Feed itself goes through OpenSearch and is not affected.

One-time migration script (ispeedtolead-be/modules/user_filters/scripts/, with --dry-run), following the removeDirectEmailSmsMarketingSources.js pattern:

- Drop retired sources from source. Normalize ; → , and fix the case of known source names.

- Delete the removed lead_details[*] keys and junk keys.

- Rename ...non-occupied house → ...non-occupied property. Drop dead multifamily values.

- Convert 0 - 1 acre and 1,5;5,inf to the new ranges. Drop [object Object].

- Fix or remove non-existing county slugs and ;-separated lists.

- If removing a key leaves the filter with no values for it (for example, it had only retired sources), keep the rest of the query and turn off notifications, so the digest does not suddenly widen. If nothing is left in the query, delete the filter.

- Log every changed filter (id, before, after).

#### Out of scope

- Filters that are valid but too narrow (few leads in the chosen counties, Land, strict grades). We don't change user choices.

- Free-text search values. The report checked them against the legacy logic (city, goal, answers). The OpenSearch feed also searches county and state names, so these need a separate check before any action.

- The empty-results analytics in filter_applied — covered by ISTL-7683.

#### Technical notes

- Model: ispeedtolead-be/models/UserFilter.js, query is a free-form Object, no validation today.

- Collection user_filters is exported to BigQuery through the updateMany hook. Update by pre-collected {{_id}}s, as in the 

ISTL-7380
Done

script.

- Notification matching lives in modules/user_filters/user_filter.matcher.js (exact ;-list intersection). The cleaned values must still match there.

- Read-only analysis scripts used for the numbers above can be shared on request.

#### Acceptance criteria

1. The source picker in Lead Feed filters, AutoMatch and subscription2 no longer shows YouTube Ads and Retargeting Leads; SMS is still shown.

2. Saving a filter with an unknown key, a retired source, or an unknown value for an enum-like key is rejected or the value is dropped. This is covered by a unit test.

3. A newly saved filter contains no utm_, gl, page, sort, open_lead or amp;* keys.

4. Saving a lot size filter from the UI stores lot_size_range only in the new format (0-0.25;0.25-0.5;…).

5. After the migration on prod, no filter contains: a retired source, ; inside source or county_slugs, the keys lead_details[source|property_conditions|predictor_rate|owner|mortgage], the value Selling a vacant/non-occupied house, [object Object], or an old-format lot_size_range. Verified by a read-only query.

6. Filters whose only source values were retired keep the rest of their query and have notifications turned off. Filters that end up with an empty query are deleted. The script log lists them.

7. SMS stays untouched in all filters.

8. In the legacy query builder, a filter with lead_details[owned_years]=50+ returns leads that have owned_years=50+, and the same works for square=5000+. Covered by a unit test.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Mobile development
Yes

### Requirements
Business
Stakeholder
Solution

### Assigned BE
Stanislav Chernov

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **пов'язаний** `ISTL-7683` — Lead filters return false empty results; filter_applied over-reports zero results *(Done)*
- ✓ **блокує** `ISTL-7684` — Remove inactive lead sources from filters and clean them up in saved filters *(Done)*
- ✓ **блокує** `ISTL-7893` — Add Call Verified SMS, Facebook and Google lead sources *(Done)*

### `ISTL-7684` — Remove inactive lead sources from filters and clean them up in saved filters

**блокує**  |  Task  |  Done  |  пріоритет Medium  |  Karmanov.artem0102  |  резолюція: Done

#### Context

The Source filter offers a hardcoded list (ispeedtolead-fe/src/app/shared/classes/sources.ts): Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads. Some of these no longer bring new leads. Saved filters that contain only such sources never match anything. Per analytics, ~120 saved filters consist only of inactive sources.

The backend keeps its own list (ispeedtolead-be/config/appConfig.js SOURCES, served via GET /api/settings/enums). The FE does not use it. 

ISTL-7651
Done

is adding SMS as a new source.

#### Scope …

**🟠🛠️ Notes for DEV:**
Start script: node modules/user_filters/scripts/removeInvalidSourcesFromUserFilters.js

### `ISTL-7893` — Add Call Verified SMS, Facebook and Google lead sources

**блокує**  |  Task  |  Done  |  пріоритет 🔥 Hot Feature  |  Oleksii Vasylenko  |  резолюція: Done

#### Context

We want to sell call-verified leads as separate products: SMS, Facebook and Google leads where the seller was also reached and confirmed on a phone call. Buyers should be able to see, filter and subscribe to them separately from regular SMS / Facebook / Google Ads leads, and we want to price them per source.

Today there are no such sources. If a provider sends a string like "Call Verified Facebook Leads" in form_source, source detection resolves it to plain Facebook (and "Call Verified SMS Leads" to SMS).

Same pattern as ISTL-7651 (SMS source) and the existing Triple Verified Call Leads source.

#### How a lead gets its source today …

## Development (PRs / branches — Jira dev panel)

- **#943** `MERGED` — ISTL-7796: validate saved lead filter queries, retire dead sources, f…
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/943  ·  `feature/ISTL-7796-saved-filter-query-cleanup` → `dev`  ·  updated 2026-10-29
- branch `feature/ISTL-7796-saved-filter-query-cleanup` — iSpeedToLead/ispeedtolead-be

## Change history (relevant edits — raw facts, judge freshness in analysis)

- 👤 assignee changed 3× — latest Stanislav Chernov → **Ilya Bielov** by Stanislav Chernov *(2026-11-02)*

_Status: 9 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7380`
- `ISTL-7575`

## Comments (chronological, full — raw)

- **Ilya Bielov** *(2026-11-03)*: Yevhen Chernyshov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=62cbd160bb346bdf82f9e753), у тікеті стоїть Mobile development: Yes. Веб-частину роблю я (ispeedtolead-fe). Подивись, будь ласка, мобільний клієнт на те саме:

- чи показує він джерела YouTube Ads і Retargeting Leads (їх прибираємо, SMS лишаємо);

- чи не кладе він у збережений фільтр зайві параметри (utm_, page, sort_, open_lead);

- чи пише lot_size_range у новому форматі (0-0.25;0.25-0.5;…).

Бек (PR #943) уже на dev і відкидатиме невідомі ключі та зняті джерела.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 3/3 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 22 events, 0 content edit(s), 3 assignee move(s), 0 reopen(s), 9 status toggles
- [x] Attachments listed — 0 (download via jira-attachments.sh)
- [x] Attachment context map — 0/0 referenced in ticket text
- [x] attachments/manifest.tsv written — 0 row(s)
- [x] Informal mention scan — 2 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — 3 change(s) vs the previous fetch
