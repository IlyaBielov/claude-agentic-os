---
ticket: ISTL-7918
type: Task
generated: 2026-11-12T06:40:28+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7918 — Add new pagination to istl-table pages and the lead feed

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7918

**Type:** Task  |  **Status:** Dev test  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-10-28  |  **Updated:** 2026-11-12  |  **Labels:** reopen

## Description

#### Context

The new tables (istl-table, 48 pages with pagination: 46 admin pages, MyCRM my-leads and issues) and the lead feed (app-leads-list) still use the stock ngx-pagination 6.0.3 <pagination-controls> with the old look from src/styles.scss (lines 1488–1642). The design (pagination.pen (https://app.pen.dev/s/oM8sx1CY0YRavxxLl3QkckcMXQuJ7MvRdgO7MhmNE0k), "Pagination — Dev Handoff") replaces it with a bottom bar: result range, page list with Previous / Next and a Go to page field.

What is missing today:

- Only 5 of the 48 tables keep ?page in the URL, so a refresh or a shared link opens page 1.

- There is no result range and no way to jump to a far page except clicking through the list.

- The lead feed shows 7 slots on every screen (paginationMaxSize = 7 in both branches, leads-list.component.ts:910–915), wipes the cards when a request fails (errorLeadsFound, leads-list.component.ts:779) and shows an empty state when ?page is above the last page.

Once done, all 48 tables and the lead feed get the same pagination: sticky to the bottom on desktop and tablet, the current range always visible, and page state in the URL so links, refresh and Back work.

#### Changes

FE — ispeedtolead-fe

The sub-sections below map 1:1 to separate PRs, in execution order.

##### 1. Shared pagination component

- New istl-pagination in src/app/shared/ui/pagination/, built on ngx-pagination's pagination-template directive (custom markup, the library's page math).

- Look and states exactly as in the handoff: page 36×36 radius 8, current #FDEEEE / border #F5B8B8 / text #D90000 600, hover #F5F7FA, focus ring 2px #1D5FD1 (:focus-visible only), Previous / Next as 36×36 arrow buttons with tooltips "Previous page" / "Next page", disabled at 40% opacity, ellipsis 28×36 not clickable, Poppins, lucide icons.

- Range text "Showing 
{from}
–

{to}
of 

{total}

{items}" with thousands separators and an en dash; {{{items}
}} comes from an input per table (e.g. users, coupons), leads on the lead feed.

- Go to page field: digits only, Enter or the arrow button submits, 0 / empty / above last shows the error state and sends no request, the error clears on the next keystroke.

- Hide rules: one page → range only; 0 results → no bar.

- Responsive: ≥ 1280 everything; 768–1279 no Go to page; < 768 range above the pager, 44px tap targets, max 5 slots, no Go to page.

- Accessibility: <nav aria-label="Pagination">, aria-current="page", aria-disabled on Previous / Next, ellipsis aria-hidden, range aria-live="polite".

##### 2. Switch the 48 tables

- Replace <pagination-controls> with istl-pagination in all 48 istl-table pages.

- Sync ?page with the URL: changing filters, search or sort resets to page 1 and drops page; on load read it from the URL, and if it is above the last page, open the last page (pageBoundsCorrection).

- Page click: highlight the new page right away, show the table skeleton, scroll to the top of the table.

- Request fails: keep the current rows and page, show the toast "Couldn't load page N. Try again.", put the previous page back in the URL.

- Desktop and tablet: the bar is sticky to the bottom of the content area, 68px, white, 1px top border #E2E4E9, the page gets 68px bottom padding. Lift istl-table-bulk-bar above the bar when both are shown.

- Below 768px: not sticky, the bar is the last block after the table, fully visible above app-bottom-nav.

##### 3. Switch the lead feed

- Replace <pagination-controls> in leads-list.component.html with istl-pagination; max 7 slots on ≥ 768, 5 below.

- Same behaviour as step 2: reset to page 1 on filter / lead type / sort / search change, out-of-range page → last page, failed request keeps the cards with a toast instead of errorLeadsFound clearing them.

- Sticky bar only where the feed is the page (/leads); homepage2, get-leads, bookmarks and leadfeed-frame get the new look in the flow.

- Below 768px: not sticky, after the last card; the feed bottom padding = bottom menu height + safe-area inset.

#### Out of scope

- The Per page picker (12 · 24 · 48 · 96) and saving the page size per user — not now; the page size stays 24 (ApiService.PAGE_LIMIT, leadsPerPage in leads.service.ts:416).

- The other 23 templates that still use <pagination-controls> (properties pages and others) keep the old look; the global .pagination .ngx-pagination styles in src/styles.scss stay for them.

#### Technical notes

- ngx-pagination's createPageArray returns exactly the slots of the handoff's reference logic for maxSize 7 (1–5 … last / 1 … c−1 c c+1 … last / 1 … last−4…last) and 5 (1 2 3 … last / 1 … c … last / 1 … last−2…last), so the page math is not rewritten.

- Without Per page the right group holds only Go to page, and on tablet it is empty; the pager stays centered.

- Not sticky below 768px is the task owner's decision: app-bottom-nav is fixed there (bottom-nav.component.scss:16) and two fixed bars would cover ~150px. Tablet has no bottom nav, so it stays sticky like desktop.

- istl-table-bulk-bar is position: fixed; bottom: 16px (istl-table-bulk-bar.component.scss:2) and would sit on top of the sticky bar.

- Design conflicts resolved by the handoff: Previous / Next are arrow buttons without text (the feed screen mockup shows "Previous" / "Next" labels); the phone shows page numbers as in the examples, not only a page counter.

#### Dependencies

- None.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned FE
Ilya Bielov

### Acceptance criteria
1. At 1440px on /leads, Admin → Users, Lead Hub and MyCRM the bar is sticky to the bottom and matches the handoff: range on the left, pager in the center, Go to page on the right.

2. Page list with 2,005 pages: page 1 shows 1 2 3 4 5 … 2,005 with Previous disabled; page 250 shows 1 … 249 250 251 … 2,005; page 2,005 shows 1 … 2,001 2,002 2,003 2,004 2,005 with Next disabled. With ≤ 7 pages every page is shown with no ellipsis.

3. At 1024px the bar is sticky and Go to page is hidden. At 375px the bar is not sticky, sits after the last row / card fully above the bottom menu, shows at most 5 slots and hides Go to page.

4. Go to page with 0, empty or a number above the last page shows the red error state and sends no list request (Network tab); a valid number opens that page and sets ?page=N.

5. Refreshing on page 3 of Admin → Users opens page 3 again; Back after going 3 → 4 returns to page 3.

6. Opening a table or /leads with ?page=999999 opens the last page, not an empty state.

7. With the list request blocked in DevTools, clicking a page keeps the current rows and highlight, shows "Couldn't load page N. Try again." and puts the previous page back in the URL.

8. Changing a filter, search or sort resets to page 1 and removes page from the URL.

9. With one page only the range is shown; with 0 results the bar is hidden.

10. With rows selected, the bulk bar sits above the sticky pagination and does not cover it.

11. Keyboard: Tab goes Previous → pages → Next → Go to page; the current page has aria-current="page"; axe reports 0 violations for the bar.

12. grep -l "<pagination-controls" over the 48 istl-table templates and leads-list.component.html returns nothing.

13. npm run lint, npm test and npm run build:prod pass.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **блокує** `ISTL-7988` — Add Game Mode landing, LeadFeed banner, first-visit popup and plan landing blocks *(Ready for FE)*

### `ISTL-7988` — Add Game Mode landing, LeadFeed banner, first-visit popup and plan landing blocks

**блокує**  |  Task  |  Ready for FE  |  пріоритет Medium  |  Andrii Malamuzh

#### Context

Game Mode (practice calls with AI sellers) is now included for free with Coupon Club and active AutoMatch — see ISTL-7962. Users don't know about it: today Game Mode has no menu entry for users without access, no promo on LeadFeed, and the Coupon Club and AutoMatch landings don't mention it.

We want to tell every existing user about Game Mode. Each touchpoint shows a version that matches the user's state:

- Locked — the user has no Game Mode access. We offer the free trial and mention that it is free with Coupon Club or AutoMatch.

- Included — the user has an active Coupon Club or AutoMatch. We tell them Game Mode is already in their plan and send them straight into it. …

## Development (PRs / branches — Jira dev panel)

- **#1009** `MERGED` — [ISTL-7918] fix(pagination): QA return follow-up for the new pagination
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1009  ·  `feature/ISTL-7918-add-new-pagination-istl-table` → `dev`  ·  updated 2026-11-11
- **#980** `MERGED` — [ISTL-7918] feat(pagination): new istl-pagination on table pages, lead feed and AutoMatch
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/980  ·  `feature/ISTL-7918-add-new-pagination-istl-table` → `dev`  ·  updated 2026-11-05
- branch `feature/ISTL-7918-add-new-pagination-istl-table` — iSpeedToLead/ispeedtolead-fe

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34469` ISTL-7918_F1.png — image/png — 309193 B — comment by Karmanov.artem0102 (2026-11-11) #1
- `34470` ISTL-7918_F2.png — image/png — 67567 B — comment by Karmanov.artem0102 (2026-11-11) #2
- `34471` ISTL-7918_F3.png — image/png — 67900 B — comment by Karmanov.artem0102 (2026-11-11) #3
- `34472` ISTL-7918_F4.png — image/png — 186829 B — comment by Karmanov.artem0102 (2026-11-11) #4
- `34473` ISTL-7918_F5.png — image/png — 182808 B — comment by Karmanov.artem0102 (2026-11-11) #5
- `34474` ISTL-7918_F6.png — image/png — 216965 B — comment by Karmanov.artem0102 (2026-11-11) #6
- `34475` ISTL-7918_F7.png — image/png — 206424 B — comment by Karmanov.artem0102 (2026-11-11) #7
- `34476` ISTL-7918_F8.png — image/png — 140407 B — comment by Karmanov.artem0102 (2026-11-11) #8
- `34477` ISTL-7918_F9.png — image/png — 213733 B — comment by Karmanov.artem0102 (2026-11-11) #9
- `34478` ISTL-7918_V1.png — image/png — 69708 B — comment by Karmanov.artem0102 (2026-11-11) #10
- `34479` ISTL-7918_V2.png — image/png — 37798 B — comment by Karmanov.artem0102 (2026-11-11) #11
- `34480` ISTL-7918_V3.png — image/png — 31017 B — comment by Karmanov.artem0102 (2026-11-11) #12
- `34481` ISTL-7918_V4.png — image/png — 45697 B — comment by Karmanov.artem0102 (2026-11-11) #13
- `34482` ISTL-7918_V5.png — image/png — 46584 B — comment by Karmanov.artem0102 (2026-11-11) #14
- `34483` ISTL-7918_V6.png — image/png — 48576 B — comment by Karmanov.artem0102 (2026-11-11) #15
- `34484` ISTL-7918_V7.png — image/png — 30701 B — comment by Karmanov.artem0102 (2026-11-11) #16
- `34485` ISTL-7918_V8.png — image/png — 46271 B — comment by Karmanov.artem0102 (2026-11-11) #17
- `34486` ISTL-7918_V9.png — image/png — 59332 B — comment by Karmanov.artem0102 (2026-11-11) #18
- `34487` ISTL-7918_V10.png — image/png — 45165 B — comment by Karmanov.artem0102 (2026-11-11) #19
- `34488` ISTL-7918_V11.png — image/png — 41875 B — comment by Karmanov.artem0102 (2026-11-11) #20
- `34500` ISTL-7918-FE-IMPACT.md — application/octet-stream — 19422 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Dmytro Ovcharenko *(2026-10-28)*
  - before: h2. Context

The new tables ({{istl-table}}, 48 pages with pagination: 46 admin pages, MyCRM {{my-leads}} and {{issues}}) and the lead feed ({{app-leads-list}}) still use the stock {{ngx-pagination}} 6.0.3 {{<pagination-controls>}} with the old look from {{src/styles.scss}} (lines 1488–1642). The de
  - after:  h2. Context

The new tables ({{istl-table}}, 48 pages with pagination: 46 admin pages, MyCRM {{my-leads}} and {{issues}}) and the lead feed ({{app-leads-list}}) still use the stock {{ngx-pagination}} 6.0.3 {{<pagination-controls>}} with the old look from {{src/styles.scss}} (lines 1488–1642). The de
- **Acceptance criteria** edited by Dmytro Ovcharenko *(2026-10-28)*
  - after:  # At 1440px on {{/leads}}, Admin → Users, Lead Hub and MyCRM the bar is sticky to the bottom and matches the handoff: range on the left, pager in the center, Go to page on the right.
# Page list with 2,005 pages: page 1 shows {{1 2 3 4 5 … 2,005}} with Previous disabled; page 250 shows {{1 … 249 250
- **description** edited by Dmytro Ovcharenko *(2026-10-28)*
  - after:  h2. Context

The new tables ({{istl-table}}, 48 pages with pagination: 46 admin pages, MyCRM {{my-leads}} and {{issues}}) and the lead feed ({{app-leads-list}}) still use the stock {{ngx-pagination}} 6.0.3 {{<pagination-controls>}} with the old look from {{src/styles.scss}} (lines 1488–1642). The de
- 👤 assignee changed 6× — latest Karmanov.artem0102 → **Ilya Bielov** by Automation for Jira *(2026-11-11)*

_Status: 13 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Karmanov.artem0102** *(2026-11-11)*: ##### QA: дефекты по 

ISTL-7918
Dev test

Проверено на dev (dev.is2l.net): прогон на FE-сборке ac532b7a1 с PR #980, скриншоты сняты 11.11 на текущей dev-сборке — все дефекты воспроизводятся. Найдено 9 функциональных и 11 визуальных дефектов. По каждому ниже: что не так, как повторить, как должно быть и скриншот. Важность в скобках — оценка QA, предлагаю обсудить.

###### Функциональные дефекты (9)

1. На широком экране у кнопок «Previous» / «Next» есть текст, а должны быть только стрелки (Medium)

На десктопе (например, при ширине окна 1440px) кнопки перелистывания показываются как широкие кнопки со словами «Previous» и «Next». В задаче прямо сказано: это квадратные кнопки 36×36 только со стрелкой, а подсказка «Previous page» / «Next page» появляется при наведении. Проблема на всех 48 таблицах и в ленте лидов.

Как повторить:

1. Зайти под админом, окно 1440×900.

2. Открыть Admin → Users, страницу 3 (/users?page=3).

3. Посмотреть на кнопки слева и справа от номеров страниц.

Ожидается: квадратные кнопки 36×36 со стрелками, без текста.

Фактически: кнопки 120×36 с текстом «Previous» / «Next».

Для разработчика: istl-pagination.component.html:24,53 (pagination__arrow-label) и istl-pagination.component.scss:281-284 (min-width: 120px); текст прячется только когда полоса уже 1040px.

2. В ленте на телефоне пагинация в конце списка прячется под нижним меню (High)

На телефоне в ленте лидов, когда долистываешь до конца и нижнее меню видно, полоса пагинации оказывается под этим меню. Номера страниц и стрелки закрыты, нажать на них нельзя — только если снова прокрутить вниз, чтобы меню спряталось. В таблицах (например, Users) такой проблемы нет: там полоса стоит над меню.

Как повторить:

1. Зайти под обычным пользователем (wholesaler), окно 375×812 (телефон).

2. Открыть LeadFeed (/leads).

3. Долистать до самого конца ленты, потом немного прокрутить вверх, чтобы появилось нижнее меню.

Ожидается: пагинация стоит после последней карточки и целиком видна над нижним меню.

Фактически: пагинация уходит под нижнее меню (примерно на 68px), кнопки страниц перекрыты.

Для разработчика: leads-list.component.scss:2213-2215 — margin-bottom: calc(-70px - env(safe-area-inset-bottom)).

3. На телефоне пагинация «прилипает» к низу экрана посреди списка (Medium)

По задаче на телефоне пагинация не должна быть закреплённой: она появляется только в самом конце списка. Сейчас, как только при прокрутке вниз прячется нижнее меню, пагинация выезжает и висит внизу экрана поверх карточек и строк. Проблема в ленте и во всех таблицах.

Как повторить:

1. Окно 375×812, открыть /leads (или Admin → Users).

2. Прокрутить список вниз — нижнее меню спрячется.

Ожидается: посреди списка пагинации на экране нет, она видна только после последней карточки.

Фактически: пагинация закреплена внизу экрана и закрывает контент.

Для разработчика: istl-pagination.component.scss:50-52 — правило :host-context(body.bars-hidden) ... bottom: 0 (добавлено в c99668902). В shared/ui/table/README.md:329 при этом написано, что на телефоне sticky выключен.

4. Ссылка на очень дальнюю страницу ленты показывает «No leads found» (Medium)

По задаче, если открыть ссылку с номером страницы больше последней (например, ?page=999999), должна открыться последняя страница. В Users, MyCRM и Issues так и работает. А в ленте лидов и в QualityHub (Lead Hub) открывается пустой экран «No leads found».

Как повторить:

1. Под wholesaler открыть /leads?page=999999.

2. Под админом открыть /lead-hub?page=999999.

Ожидается: открывается последняя страница, номер в адресе исправляется на последний.

Фактически: «No leads found», пагинации нет, в адресе остаётся page=999999.

Почему: сервер поиска (search-service) на такой номер отвечает ошибкой 400 («Result window is too large … 60000»), а фронт исправляет номер страницы, только если пришёл успешный пустой ответ. С ?page=100 всё работает. Нужно решить, где чинить: фронт обрабатывает ответ 400 или бэкенд ограничивает номер страницы.

5. MyCRM: нечисловой номер страницы в ссылке ломает пагинацию (Low)

Если в ссылке на MyCRM указать нечисловую или нулевую страницу, вместо первой страницы показывается сломанная пагинация. В других таблицах (например, Users) такие значения правильно превращаются в страницу 1.

Как повторить:

1. Под админом открыть /my-leads?page=abc.

2. Затем открыть /my-leads?page=0.

Ожидается: открывается страница 1, внизу «Showing 1–24 of …», номера страниц на месте.

Фактически: для abc запрос уходит с page=NaN, внизу «Showing – of 17,746 orders», номеров страниц нет, в поле Go to page написано NaN. Для 0 — «Showing -23–0 of …».

Для разработчика: my-leads.component.ts:466-469, 1097, 1103 — +queryParams.page без проверки (в остальных таблицах это делает readPageParam).

6. После ошибки загрузки кнопка «Назад» в браузере первый раз ничего не делает (Low)

Если при переходе на другую страницу случилась ошибка загрузки, пагинация правильно возвращается на прежнюю страницу и показывает сообщение. Но в истории браузера остаётся лишняя запись, и первое нажатие «Назад» ничего не меняет — работает только второе.

Как повторить:

1. Admin → Users, перейти на страницу 2, потом на страницу 3.

2. В DevTools заблокировать запрос users/all и нажать страницу 4 — появится «Couldn't load page 4. Try again.», останется страница 3.

3. Снять блокировку и нажать «Назад» в браузере.

Ожидается: открывается страница 2.

Фактически: остаётся страница 3 (?page=3), на страницу 2 ведёт только второе нажатие «Назад».

Для разработчика: при клике адрес пишется через push (?page=4), а при откате — через replace (?page=3); в истории получается …, ?page=2, ?page=3, ?page=3.

7. MyCRM: после фильтра Lead type в адресе остаётся page=1 (Low)

По задаче при смене фильтра пагинация сбрасывается на первую страницу, а параметр page убирается из адреса. В MyCRM для фильтра Lead type страница сбрасывается правильно, но в адресе остаётся ?page=1. Остальные фильтры MyCRM работают правильно.

Как повторить:

1. Под админом открыть /my-leads?page=3.

2. В колонке Lead type выбрать фильтр Exclusive.

Ожидается: страница 1, в адресе нет page.

Фактически: страница 1, но адрес /my-leads?page=1.

Для разработчика: my-leads.component.ts:1744-1751 — onLeadTypeChange пишет page: 1; остальные 5 сбросов в этом файле уже переведены на page: null.

8. В ленте во время загрузки видна неверная строка «Showing 49–1 of 1 leads» (Medium)

Пока лента загружается, пагинация уже показана с неверными цифрами: на 3-й странице — «Showing 49–1 of 1 leads», на первой — «Showing 1–1 of 1 leads». Это видно примерно секунду при каждой обычной загрузке ленты, а при медленном интернете дольше. После загрузки цифры становятся правильными.

Как повторить:

1. Под wholesaler открыть /leads?page=3 (для наглядности замедлить сеть в DevTools).

2. Смотреть на нижнюю полосу до появления карточек.

Ожидается: пока данных нет, неверные цифры не показываются.

Фактически: «Showing 49–1 of 1 leads».

Для разработчика: стартовое totalItems: 1 (leads-list.component.ts:214), пагинация рисуется до первого ответа (leads-list.component.html:119). По коду такое же стартовое значение у Lead Hub, Issues и ещё 12 таблиц — в браузере проверена только лента.

9. Ссылка на ленту с фильтром Status открывает не ту страницу (Medium)

Если открыть или обновить ленту по ссылке, где есть фильтр Status и номер страницы, показывается первая страница, хотя в адресе остаётся page=3. Адрес не совпадает с тем, что на экране, и поделиться ссылкой на конкретную страницу не получится. Без фильтра (только ?page=3) всё работает.

Как повторить:

1. Под wholesaler открыть /leads?unholded=true&status=sale&page=3 (или выбрать Status = Sale, перейти на страницу 3 и обновить страницу).

Ожидается: открыта страница 3.

Фактически: в адресе page=3, а показана страница 1 («Showing 1–24 of 332 leads»).

Для разработчика: появилось в коммите 910626c94: сброс страницы перенесён в leads-list.onFiltersChanged до debounce, и восстановление фильтра из адреса считается его сменой. В ленте нет проверки «фильтры не изменились», которая есть в Lead Hub (sameLeadHubFilters), Issues и MyCRM.

###### Визуальные дефекты (11)

Сравнение с дизайном pen.dev «Pagination — Dev Handoff». Всё это в общем компоненте istl-pagination.component.scss, поэтому видно на всех 48 таблицах и в ленте. На скриншотах слева дизайн, справа — как сейчас на dev.

1. У полосы пагинации есть тень (Low)

В дизайне у полосы нет тени — только тонкая серая линия сверху (в токенах: «No shadows except the open menu»). Сейчас над полосой видна тень.

Как повторить: Admin → Users, окно 1440×900, прокрутить таблицу до середины и посмотреть на верхний край нижней полосы.

Ожидается: без тени, линия 1px #E2E4E9.

Фактически: тень 0 -12px 12px -12px rgba(10,13,20,.16) (на десктопе и планшете, на телефоне — когда полоса прилипает).

Для разработчика: istl-pagination.component.scss:20 и :52.

2. Отступ между стрелкой и номерами страниц 16px вместо 12px (Low)

Между кнопкой-стрелкой и первым/последним номером страницы промежуток больше, чем в дизайне.

Как повторить: Admin → Users, окно 1440×900, посмотреть на пагинацию.

Ожидается: 12px между стрелкой и номером, 4px между номерами.

Фактически: 16px между стрелкой и номером (между номерами 4px — правильно).

Для разработчика: margin-right/left: 12px у стрелок (:212, :220) плюс gap: 4px у списка (:109).

3. Многоточие «…» шире и жирнее, чем в дизайне (Low)

Как повторить: Admin → Users, окно 1440×900, посмотреть на «…» между 5 и последней страницей.

Ожидается: место под «…» 28×36, шрифт 14px обычный (400); на телефоне 20×44.

Фактически: 36×36, шрифт полужирный (500); на телефоне 36×36.

Для разработчика: &__ellipsis — padding: 0 10px; font-weight: 500 (:346-354) и ширина из правил digits-N.

4. Когда страниц больше тысячи, все кнопки растягиваются до 56px (Low)

Если номер последней страницы четырёхзначный (например, 2,005 в Admin → Transactions), все кнопки — даже «1»–«5» и «…» — становятся шириной 56px. Пагинация получается заметно шире, чем в дизайне. В дизайне номера 36×36, а длинный номер просто шире по размеру текста.

Как повторить: Admin → Transactions (/transactions), окно 1440×900.

Ожидается: «1»–«5» по 36×36, «2,005» по ширине текста с отступами 10px.

Фактически: все кнопки 56×36.

Для разработчика: правило digits-4 задаёт width: 56px; min-width: 56px (:151-154), а у &__page стоит padding: 0 (:266-267).

5. На телефоне кнопки пагинации слишком маленькие для пальца (Medium)

В описании задачи для телефона прямо указаны кнопки 44px, чтобы по ним было удобно попадать пальцем. Сейчас на телефоне все кнопки такие же, как на десктопе — 36×36.

Как повторить: окно 375×812, открыть /leads или Admin → Users, прокрутить к пагинации.

Ожидается: стрелки 44×44, номера не меньше 40×44, «…» 20×44.

Фактически: все кнопки 36×36.

Для разработчика: в @media (max-width: 767px) заданы min-width: 36px; height: 36px (:245-247, комментарий «square 36px slots, as on desktop»).

6. Поле «Go to page»: шрифт подсказки и введённого числа не как в дизайне (Low)

Серая подсказка в пустом поле (номер текущей страницы) показана стандартным браузерным стилем, а введённое число — другим размером и толщиной.

Как повторить: Admin → Users, окно 1440×900, посмотреть на пустое поле Go to page, потом ввести «3».

Ожидается: подсказка 13px цвет #A0A3BD; введённое число 13px полужирное (500).

Фактически: подсказка 14px цвет #757575 (стандарт браузера); число 14px обычное (400).

Для разработчика: у &__goto-input стоит font-size: 14px (:389-396), нет стиля ::placeholder и font-weight.

7. На кнопке «Go» нарисован уголок «›» вместо стрелки «→» (Low)

Как повторить: Admin → Users, окно 1440×900, посмотреть на кнопку справа от поля Go to page.

Ожидается: стрелка «→» (lucide arrow-right).

Фактически: маленький залитый уголок «›».

Для разработчика: istl-pagination.component.html:85 — <app-icon name="arrow-right">; в спрайте приложения этот значок нарисован уголком.

8. При наведении кнопки пагинации бледнеют (Minor)

В дизайне при наведении меняется только фон кнопки (светло-серый #F5F7FA). Сейчас кнопка ещё и становится полупрозрачной: цифры, стрелки и рамки бледнеют.

Как повторить: Admin → Users, окно 1440×900, навести мышь на номер страницы «2» или на кнопку Next.

Ожидается: меняется только фон, текст остаётся тёмным (#1B2132).

Фактически: к кнопке применяется opacity: .8, всё содержимое бледнеет.

Для разработчика: общее правило button:hover с opacity: .8 (src/styles.scss:385), компонент его не перекрывает.

9. Неактивная стрелка реагирует на наведение (Low)

На первой странице кнопка «назад» неактивна (полупрозрачная). Но при наведении на неё всё равно появляется серая заливка и подсказка, как будто на неё можно нажать.

Как повторить: Admin → Users, страница 1, окно 1440×900, навести мышь на левую стрелку.

Ожидается: никакой реакции на наведение, кнопка остаётся белой.

Фактически: серая заливка #F5F7FA и подсказка.

Для разработчика: &:hover (:251) не исключает кнопки с aria-disabled="true" (:260).

10. Сообщение об ошибке «Enter 1–N» прижато к полю (Low)

Как повторить: Admin → Users, окно 1440×900, в поле Go to page ввести номер больше последней страницы и нажать Enter.

Ожидается: красная подпись «Enter 1–647» над полем с отступом 6px.

Фактически: подпись стоит вплотную к полю, без отступа.

Для разработчика: у &__goto-error стоит position: absolute; top: 4px (:439-441).

11. На планшете текст «Showing …» меньше, чем в дизайне (Low)

Как повторить: Admin → Users, окно 1024×768, посмотреть на текст «Showing 1–24 of … users».

Ожидается: 13px, как на остальных ширинах.

Фактически: 12px при ширине окна от 768 до 1279px.

Для разработчика: @media (min-width: 768px) and (max-width: 1279px) с font-size: 12px (:94-95).

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 2 PR(s), 1 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 58 events, 3 content edit(s), 6 assignee move(s), 0 reopen(s), 13 status toggles
- [x] Attachments listed — 21 (downloaded after the parse)
- [x] Attachment context map — 20/21 referenced in ticket text
- [x] attachments/INDEX.md written — 20 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 21 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
