---
ticket: ISTL-7691
type: Task
generated: 2026-10-12T13:47:45+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7691 — Implement new filter Design to other user pages

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7691

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-09-28  |  **Updated:** 2026-10-12  |  **Labels:** Reopen

## Description

The updated filters should replace the current design and follow the approved UI.

Scope:

- Implement the new filter layout.

- Apply it to Automatch and My Tickets, QualityHub pages.

- Keep existing filter functionality working with the new UI.

- Ensure filters work correctly on both pages.

- Make sure the design is responsive and consistent with the approved design.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
Yevhenii Lohinov

### Assigned FE
Ilya Bielov


## Development (PRs / branches — Jira dev panel)

- **#908** `MERGED` — [ISTL-7691] fix(search-filters): QA round 5 follow-up — URL sync on AutoMatch, My Tickets and QualityHub, Use ZIPs dialogs, Status in All filters
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/908  ·  `feature/ISTL-7691-implement-new-filter-design-other` → `dev`  ·  updated 2026-10-09
- **#901** `MERGED` — [ISTL-7767] fix(search-filters): keep the filter card painted under the pinned compact bar (follow-up)
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/901  ·  `feature/ISTL-7767-filters-btn-768` → `dev`  ·  updated 2026-10-08
- **#902** `MERGED` — [ISTL-7691] fix(search-filters): QA round 4 follow-up — Tags and Providers lists open inside the All filters modal
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/902  ·  `feature/ISTL-7691-implement-new-filter-design-other` → `dev`  ·  updated 2026-10-08
- **#894** `MERGED` — [ISTL-7691] fix(search-filters): QA round 3 follow-up — County follows State on AutoMatch, Use ZIPs hint, bare Yes/No on Lead Hub
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/894  ·  `feature/ISTL-7691-implement-new-filter-design-other` → `dev`  ·  updated 2026-10-07
- **#886** `MERGED` — [ISTL-7691] fix(search-filters): QA follow-up — bare Yes/No on Weekend, all My Tickets filters in All filters
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/886  ·  `feature/ISTL-7691-implement-new-filter-design-other` → `dev`  ·  updated 2026-10-05
- **#878** `MERGED` — [ISTL-7691] feat(search-filters): move AutoMatch, My Tickets and QualityHub filters onto the shared panel
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/878  ·  `feature/ISTL-7691-implement-new-filter-design-other` → `dev`  ·  updated 2026-09-30
- branch `feature/ISTL-7691-implement-new-filter-design-other` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7691`; context+captions: `attachments/INDEX.md`)

- `34038` image-20261005-101427.png — image/png — 133616 B — comment by Oleksii Vasylenko (2026-10-05) #1
- `34037` image-20261005-101653.png — image/png — 268840 B — comment by Oleksii Vasylenko (2026-10-05) #2
- `34048` image-20261006-050416.png — image/png — 146727 B — comment by Oleksii Vasylenko (2026-10-06) #1
- `34047` image-20261006-050732.png — image/png — 65762 B — comment by Oleksii Vasylenko (2026-10-06) #2
- `34046` Записування 2026-10-06 081646.mp4 — video/mp4 — 2798737 B — comment by Oleksii Vasylenko (2026-10-06) #3
- `34097` ISTL-7691-FE-IMPACT.md — application/octet-stream — 23083 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Ilya Bielov *(2026-09-30)*
  - before: The updated filters should replace the current design and follow the approved UI.

*Scope:*

* Implement the new filter layout.
* Apply it to Automatch and My Tickets pages.
* Keep existing filter functionality working with the new UI.
* Ensure filters work correctly on both pages.
* Make sure the d
  - after:  The updated filters should replace the current design and follow the approved UI.

*Scope:*

* Implement the new filter layout.
* Apply it to Automatch and My Tickets, {{QualityHub}} pages.
* Keep existing filter functionality working with the new UI.
* Ensure filters work correctly on both pages.
*
- **description** edited by Dmytro Ovcharenko *(2026-09-28)*
  - after:  The updated filters should replace the current design and follow the approved UI.

*Scope:*

* Implement the new filter layout.
* Apply it to Automatch and My Tickets pages.
* Keep existing filter functionality working with the new UI.
* Ensure filters work correctly on both pages.
* Make sure the d
- 👤 assignee changed 20× — latest — → **Ilya Bielov** by Oleksii Vasylenko *(2026-10-12)*

_Status: 32 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-6998`
- `ISTL-7687`

## Comments (chronological, full — raw)

- **Oleksii Vasylenko** *(2026-10-05)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

1. Залишити тільки yes, no

1. My Tickets - перенести в All filters інши фільтри (Product Category, Status, Autorefund)
- **Oleksii Vasylenko** *(2026-10-06)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

1. Сторінка Automatch, присутній фільтр Status, відкриємо All filters - відображається County

1. Use ZIPs, додати підказку, як це реалізовано зараз

1. Tags - Некоректне відображення випадаючого списку тегів (Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c)  - що з цим можливо придумати? Але це потрібно узгодити з дизайнером) Поточна реалізація випадаючого списку Tags у модальному вікні «All Filters» ламає верстку та створює вкрай негативний користувацький досвід. Так само це стосується випадаючого списку провайдерів на інших сторінках

1. QH

2. відсутне меню Seller response

3. відсутне меню Chat unread messages

4. відсутне меню Last message from seller

5. Trusted form record - залишити варіанти Yes, No (не потрібен детальний опис Trusted form record: Yes)

6. Abandoned - так саме не потрібен детальний опис

7. відсутне меню Resurrected
- **Oleksii Vasylenko** *(2026-10-08)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

1. AutoMatch — Status відсутній в All filters на desktop. Секція Status у модалці показується тільки на мобільних (@if (isMobile())). На My Tickets фільтри з quick bar продубльовані в модалку на всіх ширинах, на AutoMatch — ні.

2. AutoMatch — прибрано confirm-діалог при перемиканні Use ZIPs. Це регресія AC 

ISTL-6998
Done

. Раніше показувались діалоги «Switch to ZIP codes?» / «Switch back to States?» з кнопкою Cancel, тепер перемикання відбувається без підтвердження.

3. AutoMatch — втрата вибраних State/County. Кроки: All filters → вибрати State/County → увімкнути Use ZIPs → вимкнути → Show results. Результат: State/County скинуті без попередження.

4. Admin-only фільтри застосовуються клієнту через URL.

5. /auto-match?zips=… — з'являються ZIP-чипи, параметр іде в запит.

6. /auto-match?disable_reason=true — з'являється чип Disable reason, параметр іде в запит.

7. /issues?unread=true і /issues?tags=<id> — фільтр застосовується, з'являється чип. До редизайну My Tickets не читав фільтри з URL.

8. Обмеження за роллю працює тільки в модалці, а при читанні фільтрів з URL — ні.

9. QualityHub — deep link ?states=GA не фільтрує. Аліас states → state додано тільки для AutoMatch, тому на /lead-hub працює лише ?state=GA.

10. My Tickets — повернувся фільтр Rate comment. Його навмисно видалили в 

ISTL-7687
Done

разом з колонкою рейтингу, а в 

ISTL-7691
FE In progress

його знову додали в All filters. На prod цього фільтра немає.
- **Oleksii Vasylenko** *(2026-10-12)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

QualityHub (/lead-hub) відкривається користувачу без прав — не спрацьовує редірект

Середовище: dev (dev.is2l.net), після PR iSpeedToLead/ispeedtolead-fe#908 (https://github.com/iSpeedToLead/ispeedtolead-fe/pull/908) (

ISTL-7691
FE In progress

). На prod не відтворюється.

Передумова: користувач без credential leads_create (клієнт / wholesaler).

Кроки:

1. Увійти клієнтом.

2. Відкрити https://dev.is2l.net/lead-hub.

Очікувано (як на prod): доступу немає — редірект зі сторінки (на prod app.ispeedtolead.com/lead-hub → /leads?page=1&unholded=true).

Фактично: відкривається адмінська сторінка QualityHub — панель фільтрів (State, Include/Exclude hubtypes, All filters), Rejected leads, Refresh Leads, таблиця з колонками; «No leads found». URL: /lead-hub?page=1.

Ймовірна причина:

- Доступ перевіряється не guard'ом роуту, а в конструкторі LeadHubComponent (src/app/pages/admin/lead-hub/lead-hub.component.ts, ~рядок 222): if (!this.checkCredentials('leads_create')) this.router.navigate(['/404']).

- У iSpeedToLead/ispeedtolead-fe#908 (https://github.com/iSpeedToLead/ispeedtolead-fe/pull/908) з <app-search-filters entity="lead-hub"> прибрано [skipUrlSync]="true". Тепер панель після mount одразу робить свій перший запис URL (SearchFiltersComponent.handleRoute → {{router.navigate([], 
Unknown macro: { queryParams} 

)}}).

- Ця навігація стартує, поки редірект на /404 (lazy) ще не завершився, і Router скасовує його на користь нової. Тому користувач лишається на /lead-hub?page=1.

Пропозиція щодо фіксу: перенести перевірку leads_create у canActivate guard роуту lead-hub у main.routes.ts, щоб компонент і панель фільтрів взагалі не створювались без прав. Альтернатива — не рендерити app-search-filters, доки права не підтверджено.

Вплив: дані не розкриваються (бекенд адмінський список не віддає), але адмінський UI доступний клієнту. Регресія відносно prod.

1. QualityHub — провайдер із посилання ?provider= не знімається з першого разу

- Передумова: admin.

- Кроки:

1. Відкрити посилання зі сторінки провайдера https://dev.is2l.net/lead-hub?provider=69937630d00985778225f8a6 → URL стає ?provider=69937630d00985778225f8a6&page=1&providers=69937630d00985778225f8a6, чип «Provider: Hack provider».

2. Натиснути × на чипі.

- Очікувано (як на prod): з першого × фільтр знято, показуються всі ліди, провайдера в URL немає.

- Фактично: після першого × з URL прибирається тільки providers, а чип і фільтр лишаються (URL ?provider=69937630d00985778225f8a6&page=1). Фільтр знімається тільки з другого ×, але provider=… лишається в URL.

- Ймовірна причина: provider не входить в urlKeys LEAD_HUB_CONFIG, тому панель вважає його параметром сторінки і переносить у кожен запис URL (pageOwnedUrlParams), а аліас provider → providers (deepLinkAliasKeys, hydrateUrlFilters) знову підставляє провайдера, коли URL змінюється.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 4/4
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 6 PR(s), 1 branch(es)
- [x] Custom fields scanned — 4 kept, 6 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 73 events, 2 content edit(s), 20 assignee move(s), 0 reopen(s), 32 status toggles
- [x] Attachments listed — 6 (download via jira-attachments.sh)
- [x] Attachment context map — 5/6 referenced in ticket text
- [x] attachments/INDEX.md written — 6 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 6 row(s)
- [x] Informal mention scan — 2 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
