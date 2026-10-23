---
ticket: ISTL-7684
type: Task
generated: 2026-10-14T06:17:48+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7684 — Remove inactive lead sources from filters and clean them up in saved filters

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7684

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-09-25  |  **Updated:** 2026-10-14  |  **Labels:** Reopen, script

## Description

Context

The Source filter offers a hardcoded list (ispeedtolead-fe/src/app/shared/classes/sources.ts): Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads. Some of these no longer bring new leads. Saved filters that contain only such sources never match anything. Per analytics, ~120 saved filters consist only of inactive sources.

The backend keeps its own list (ispeedtolead-be/config/appConfig.js SOURCES, served via GET /api/settings/enums). The FE does not use it. 

ISTL-7651
Done

is adding SMS as a new source.

Scope

- FE: take the Source options from the backend (/api/settings/enums  enums.lead_sources) instead of the hardcoded list.

- Get actual lead sources from backend

- One-off script in ispeedtolead-be/scripts/: remove inactive sources from user_filters.query.source. What to do with filters that become empty: TBD.

Acceptance criteria

1. The Source filter shows only active sources on LeadFeed and MyCRM.

2. Adding a source on the backend (e.g. SMS from 

ISTL-7651
Done

) makes it appear in the filter without an FE change.

3. After the script runs, no saved filter references an inactive source; the number of affected filters is logged.

Related

ISTL-7683
Done

, 

ISTL-7651
Done

.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### 🟠🛠️ Notes for DEV
Start script: node modules/user_filters/scripts/removeInvalidSourcesFromUserFilters.js

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
Yevhenii Lohinov

### Assigned BE
Vladimir Timonin

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **пов'язаний** `ISTL-7683` — Lead filters return false empty results; filter_applied over-reports zero results *(Done)*

## Development (PRs / branches — Jira dev panel)

- **#890** `MERGED` — ISTL-7684 - Remove inactive lead sources from filters and clean them up in saved filters
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/890  ·  `feature/ISTL-7684/remove-inactive-lead-sources-from-filters` → `dev`  ·  updated 2026-10-06
- branch `feature/ISTL-7684/remove-inactive-lead-sources-from-filters` — iSpeedToLead/ispeedtolead-be

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **🟠🛠️ Notes for DEV** edited by Vladimir Timonin *(2026-10-06)*
  - before: Start script: {{node scripts/removeInvalidSourcesFromUserFilters.js}}
  - after:  Start script: {{node modules/user_filters/scripts/removeInvalidSourcesFromUserFilters.js}}
- **🟠🛠️ Notes for DEV** edited by Vladimir Timonin *(2026-10-01)*
  - after:  Start script: {{node scripts/removeInvalidSourcesFromUserFilters.js}}
- **description** edited by Sergey Maystrenko *(2026-10-01)*
  - before: h2. Context

The Source filter offers a hardcoded list ({{ispeedtolead-fe/src/app/shared/classes/sources.ts}}): Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads. Some of these no longer bring new leads. Saved filters that contain only such sourc
  - after:  h2. Context

The Source filter offers a hardcoded list ({{ispeedtolead-fe/src/app/shared/classes/sources.ts}}): Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads. Some of these no longer bring new leads. Saved filters that contain only such sourc
- **description** edited by Sergey Maystrenko *(2026-09-30)*
  - before: h2. Context

The Source filter offers a hardcoded list ({{ispeedtolead-fe/src/app/shared/classes/sources.ts}}): Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads. Some of these no longer bring new leads. Saved filters that contain only such sourc
  - after:  h2. Context

The Source filter offers a hardcoded list ({{ispeedtolead-fe/src/app/shared/classes/sources.ts}}): Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads. Some of these no longer bring new leads. Saved filters that contain only such sourc
- **description** edited by Sergey Maystrenko *(2026-09-30)*
  - before: h2. Context

The Source filter offers a hardcoded list ({{ispeedtolead-fe/src/app/shared/classes/sources.ts}}): Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads. Some of these no longer bring new leads. Saved filters that contain only such sourc
  - after:  h2. Context

The Source filter offers a hardcoded list ({{ispeedtolead-fe/src/app/shared/classes/sources.ts}}): Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads. Some of these no longer bring new leads. Saved filters that contain only such sourc
- 👤 assignee changed 6× — latest Vladimir Timonin → **Ilya Bielov** by Vladimir Timonin *(2026-10-13)*

_Status: 9 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7651`

## Comments (chronological, full — raw)

- **Vladimir Timonin** *(2026-10-01)*: FE: what is needed after the backend part

Backend changes (branch feature/ISTL-7684/remove-inactive-lead-sources-from-filters)

- The list of active sources is now config/appConfig.js → SOURCES. SMS was added; the active labels are: Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, YouTube Ads, Retargeting Leads, SMS.

- GET /api/settings/sources was removed.

- The source list is available in GET /api/settings/enums → lead_sources (public, already cached by SettingsService.getEnums() / getEnumsCache()). Item shape: {{
{ slug, part, source, default, fpm_friendly }
}}.

- Saved filters: a one-off script removes sources not in SOURCES from user_filters.query.source; a filter left with no valid source is deleted.

FE tasks

1. LeadFeed and MyCRM Source filter (AC1, AC2): replace LeadSources.sources (shared/classes/sources.ts) with enums.lead_sources:

2. shared/components/leads-filters/leads-filters.component.ts:158

3. modules/search-filters/components/filters-more/filters-more.component.ts:148

4. Deduplicate by source. lead_sources has 17 rows for 7 labels (e.g. Facebook has 8 rows, one per intake part), so show [...new Set(lead_sources.map(s => s.source))]. The value sent in ?source= must be the label exactly as returned, comma-joined — the search is case-sensitive and exact-match.

5. Admin → Categories (required, otherwise broken): category.component.ts:161 calls SettingsService.getSources() → /settings/sources, which now returns 404. Switch it to enums.lead_sources (same ILeadSource shape) and remove getSources() from settings.service.ts:204.

6. Optional, outside this ticket's AC: LeadSources.sources is also used in pages/admin/coupons-list/coupon-edit/coupon-edit.component.ts:87 and pages/leads/lead-edit/lead-edit.component.ts:130 — worth moving to enums.lead_sources as well so SMS appears there. LeadSources.sourcesNew (AutoMatch, subscription2-lead-sources) is a different list and is not affected.

Release order

The FE must go out before or together with the backend release: as soon as the backend is deployed, the admin Categories page loses /settings/sources.
- **Karmanov.artem0102** *(2026-10-13)*: QA по 

ISTL-7684
FE In progress

(проверено на dev)

Проверено на dev. Из 18 проверок прошли 15. Нашли один баг — в админке, на странице «Categories».

🔴 Баг: в админке на странице Categories не работает выбор источника

Простыми словами: фильтры на страницах с лидами (LeadFeed и MyCRM) переделали на новый список источников — там всё хорошо. А страницу Categories в админке переделать забыли. Она по-прежнему обращается к старому адресу GET /api/settings/sources, который удалили в PR #890, и получает ошибку 404. Из-за этого список источников на странице пустой.

Как повторить

1. Зайти под админом → открыть Categories (/categories) — список категорий открывается.

2. Открыть форму создания категории (/categories/create) → раскрыть Lead sources → открыть выпадающий список Source. (То же самое на форме редактирования существующей категории, например «Real Estate Agent».)

Ожидалось

В списке Source — 7 активных источников (включая SMS), без дублей, взятых из enums.lead_sources.

По факту

- Выпадающий список Source пустой (0 вариантов) — обязательное поле не заполнить, кнопка «Create source» не активна.

- У существующей категории «Real Estate Agent» (сохранено {{lead_sources: [
{ slug: "google-ads", ratio: 1 }
]}}) название источника пустое.

- Сеть: страница шлёт GET /api/settings/sources → 404. При этом GET /api/settings/enums → 200 и содержит правильные 7 источников, но страница их не использует.

- Консоль: Failed to load resource: 404 @ /api/settings/sources.

- Это не из-за кэша — повторяется после сброса service worker и жёсткой перезагрузки (бандл main-JJ3HAUEK.js). Подтверждено двумя независимыми прогонами.

Как починить

Перевести страницу Categories (category.component) на enums.lead_sources (с удалением дублей) — так же, как уже сделали для фильтров.

✅ Остальное работает

- AC1 / AC2 — фильтр Source на LeadFeed и MyCRM: ровно 7 активных источников, без дублей (Facebook 1 раз, а не 8), без старых значений; SMS есть и выбирается.

- AC3 — скрипт чистки реально прогнали на stl-dev на подготовленных фильтрах: dry-run ничего не пишет; частично-валидный фильтр чистится (не удаляется целиком); полностью невалидный удаляется, и перед удалением сохраняется копия в logs; старое написание переписывается в правильное; после прогона ни один фильтр не ссылается на неактивный источник; количество залогировано. 17 реальных фильтров на dev и так были чистыми. (Тестовые данные после проверки удалили.)

- AC5 — выбор источника реально возвращает лиды с точным названием; ложной пустоты нет (баг 

ISTL-7683
Done

не воспроизвёлся); выбор «SMS» не подтягивает старое «SMS Marketing».

Среда: dev. Пользователи: админ (AC4), wholesaler (остальное).

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 2/2
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 6 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 26 events, 5 content edit(s), 6 assignee move(s), 0 reopen(s), 9 status toggles
- [x] Attachments listed — 0 (download via jira-attachments.sh)
- [x] Attachment context map — 0/0 referenced in ticket text
- [x] attachments/manifest.tsv written — 0 row(s)
- [x] Informal mention scan — 1 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
