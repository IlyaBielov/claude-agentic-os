# План — ISTL-7918 (повернення R1: рев'ю Dmytro у PR #980, 03.11)
Смуга: M — ~18 файлів (15 коду + 3 спеки), але всі правки точкові, нового екрана нема; це раунд повернення, та з інвентаризацією AC8 по 48 сторінках стеля S (1 год) замала.

## Розуміння
- Що змінюється для користувача:
  - клік по сторінці, сорт, пошук, фільтр на таблицях і AutoMatch більше не кидають вікно на самий верх — воно стає на верх таблиці/карток, одразу під хедером;
  - на /leads зміна фільтра чи сорту зі сторінки ≥ 2 дає рівно один запит з новими фільтрами; зайвого запиту зі старими (і фантомного тосту «Couldn't load page 1» з `?page=5` в URL) немає;
  - сорт у Referrals, Clear filters у Game Mode і Clear у 5 адмін-таблицях повертають на сторінку 1 (AC8) одним запитом;
  - README `shared/ui/table` описує підйом bulk-бару так, як він насправді працює;
  - дрібне: скидання сторінки під час незавершеного переходу на іншу сторінку більше не відкочує на стару сторінку, якщо новий запит упаде (побажання 6).
- Чого не робимо:
  - побажання 7 (`aria-live` поза `@if`): після рішення по AC9 бар зникає лише при 0 результатів, де оголошувати нічого; окремий прихований live-контейнер дублював би текст діапазону — не вартий правки;
  - побажання 8 (Back після фільтра на AutoMatch / Issues): залежить від того, які ключі search-filters зберігає в URL при Back (`search-filters.component.ts:513-546`); AC5 визначає Back лише для переходу сторінка → сторінка. Не в цьому раунді;
  - побажання 9 (видалення останнього рядка на сторінці N): порожня відповідь із total > 0 уже перекидає на останню сторінку при кожному перезапиті — `get-items.ts:95-102`, `page-url-sync.ts:210-221`, `issues.component.ts:189-200`, `closer-program-admin.store.ts:111-117`. Сторінки, що видаляють рядок локально без перезапиту, — не перевірено;
  - `leads-list.component.ts:628-640` (власна навігація стрічки при кліку по сторінці без `scroll:'manual'`): має власне відновлення `scrollY` + `scrollToLeads`, Dmytro її не називав — не чіпаємо;
  - `auto-match-list.store.ts:246` `sortIn` без `resetPage` — метод мертвий (жодного виклику в `auto-match-list/`), сорт AutoMatch іде через search-filters → `applyFilters` (:231-244), де сторінка скидається; не чіпаємо.
- Суперечності: **AC9, одна сторінка** — Ilya на review gate 02.11: «якщо немає пагінації то її взагалі не показувати» (одна сторінка → бару нема; так зараз у коді `istl-pagination.component.ts:97-98` і спеках `:767-795`) vs Dmytro (репортер) в AC9 тікета 28.10 і в рев'ю PR 03.11: одна сторінка → лише «Showing 1–18 of 18 leads», без пейджера і Go to page (як у першому коміті afc7e1510). README `shared/ui/table/README.md:327` уже описує варіант Dmytro. Не вирішую — Open questions.

## Контракт FE↔BE
BE не змінюється: жоден пункт рев'ю не торкається запитів, лише коли FE їх шле й що пише в URL. Контракт сторінки той самий, що в затвердженому плані r1 (BE повторно не перевірено).

| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `POST /leads/all` (стрічка) | після зміни фільтра/сорту зі сторінки ≥ 2 — ОДИН запит `page: 1` з новими фільтрами; `pendingFrom = null` | як і раніше — повертає сторінку (не перевірено повторно) | зараз два: `leads-list.component.ts:263-269` (URL → `getLeads(true)` зі старими фільтрами) + `:460-507` (`applyFilters` через debounce 150 мс `:295-297`); порядок у search-filters: emit `:229` → navigate `:234` |
| `GET` список Referrals / Game Mode / Providers / Coupon Club / Affiliations / Autobuy CC / Texts | після сорту / Clear — `page=1`, `?page` знято з URL | без змін | `referrals.store.ts:315-318` (сорт без reset), `game-mode-subscription-list.store.ts:162-167` (Clear без reset), `providers.store.ts:209-218`, `coupon-club-list.store.ts:208-217`, `affiliations.store.ts:308-317`, `autobuy-coupon-club-list.store.ts:223-232`, `email-sms-templates.store.ts:232-241` (Clear навігує на голий маршрут, але `currentPage` у стані лишається N → `getAll` з N, потім `syncPageFromUrl` → ще один `getAll` з 1) |
| URL `?page` (без BE) | `router.navigate([], { queryParams, scroll: 'manual' })` | — | зараз без `scroll` — `page-url-sync.ts:54-57`, `page-query-sync.service.ts:57-60`; роутер із `scrollPositionRestoration: 'enabled'` (`app-routing.module.ts:260`) скролить у [0,0]; зразок — `search-filters.component.ts:545`, `lead-hub.component.ts:329` |

## Кроки
### R1-2 — скрол до верху таблиці, не сторінки
- `src/app/core/store/helpers/page-url-sync.ts:54-57` — у `writePageToUrl` додати `scroll: 'manual'` до `router.navigate`.
- `src/app/shared/ui/pagination/page-query-sync.service.ts:57-60` — те саме в `navigate`.
- `src/app/shared/ui/table/istl-table.component.scss:1-3` — `:host { scroll-margin-top: var(--header-height); }`, у `@media (max-width: 767px)` — `var(--header-height-mobile)` (зразок `billing-transactions.component.scss:103,230`). `#table` на всіх сторінках — сам `<istl-table>` (напр. `users.component.html:135,382`), `scrollIntoView({ block: 'start' })` — `istl-pagination.component.ts:123`.
- `src/app/pages/auto-match-list/auto-match-list.component.scss:25` — `&__cards { scroll-margin-top: var(--header-height); }` + мобільний варіант; `#cards` — `auto-match-list.component.html:22,59`.

### R1-3 — стрічка: один запит при зміні фільтра зі сторінки ≥ 2
- `src/app/pages/leads/leads-list/leads-list.component.ts:427-429` — в `onFiltersChanged` (не debounced): якщо це не перша емісія (`isFirstFilterApply`, зараз споживається в `applyFilters:461-468`) — одразу `paginate.update(currentPage: 1)`. Тоді `handleRoute` у search-filters (:234, після emit :229) зніме `page` з URL, `changes$` (:263) побачить `1 === currentPage` і вийде без `getLeads`. Перенести перевірку першої емісії сюди; скидання у `applyFilters:463-468` прибрати (дублікат). `onClearSearch:453` іде через той самий `onFiltersChanged` — покрито. Сорт на /leads теж іде через search-filters (`sort_field` у `applyFilters:471-489`); `onSortChange:1426` не підключений у шаблоні — не чіпати.

### R1-4 — AC8: інвентаризація кожного обробника сорту / пошуку / фільтра / очищення
Grep по `pages/**/*.store.ts` (`sortIn|startSearch|changeFilter|clearFilters|clearSearch|resetFilters`, виклики `updateSort|updateFilters|updateSearchTerm|clearSort`) і `pages/**/*.component.ts` (ті самі імена + `onFiltersChanged|onSort|onFilterChange|onSearchSubmit`):
- 24 стори на хелперах `withListSort` / `withListFilters` / `withChangeFilter` (`list-sort.ts:30-34`, `list-filters.ts:52-85`, `change-filter.ts:36`) — `goToFirstPage` → `resetPage`; лишаються.
- 16 компонентних сторінок (issues, lead-hub `setPage(1)+drop`, my-leads `onSort:1050-1054`, subscription-conflicts, pro-plans, logs, cities, prices-category, learnings, withdraws, categories, email-tracking, tags, premiums, push-token-managing, closer-program-admin через `setFilter/setSearch/clearFilters` зі `currentPage: 1` у сторі `:48-71` + `pageUrl.drop()`) — скидають `currentPage: 1` + `pageUrl.drop()`; лишаються.
- Ручні стори зі скиданням (provider-pings, affiliations `sortIn/startSearch/changeFilter`, autobuy `sortIn/startSearch/changeFilter`, providers, email-sms-templates, coupon-club-list, referrals `startSearch/changeFilter`, game-mode `sortIn/startSearch/changeFilter`, optout-phones `startSearch:162-166`, `clearSearch:186-195`) — лишаються.
- Виправити:
  - `src/app/pages/admin/referrals/referrals.store.ts:315-318` — `sortIn`: `store.resetPage()` перед `getAll()` (`withPageUrlSync` стоїть раніше — `startSearch:326` уже кличе `resetPage`).
  - `src/app/pages/admin/game-mode-subscription-list/game-mode-subscription-list.store.ts:162-167` — `clearFilters`: `store.resetPage()` перед `getAll()` (хелпер підключено на :160).
  - `providers.store.ts:209-218`, `coupon-club-list.store.ts:208-217`, `affiliations.store.ts:308-317`, `autobuy-coupon-club-list.store.ts:223-232`, `email-sms-templates.store.ts:232-241` — у `clearFilters` додати `store.updatePaginatePage(1)` перед `getAll()` (не `resetPage`: навігація на голий маршрут уже знімає `page`, друга навігація зайва — зразок `optout-phones.store.ts:192-193`, `referrals.store.ts:311`).
- Не чіпати, названо: `upsales-list.store.ts:208-214` і `prices.store.ts:240-247` — підписка на глобальну категорію (`categoriesService.catState`) кличе `updateFilters` + перезапит без скидання сторінки; та сама підписка обслуговує перше завантаження, тож `resetPage` там зламав би deep-link `?page=3` (AC5) без окремого guard. Див. Open questions.

### R1-5 — README про bulk-бар
- `src/app/shared/ui/table/README.md:329` — переписати: бар піднімається лише коли `istl-table-bulk-bar` спроектовано всередину `<istl-pagination sticky>` (`istl-pagination.component.html:99-100`): `:host-context(.pagination--sticky)` → `position: absolute; bottom: 100%` відносно бара на ≥ 768px (`istl-table-bulk-bar.component.scss:21-33`); на телефоні — `bottom: 80px` над `app-bottom-nav`, а при `body.bars-hidden` знову над баром (`:42-55`). Згадку `calc(16px + 68px)` прибрати. Рядок :327 про одну сторінку узгодити з відповіддю на AC9.

### Побажання 6 — `pendingPage` при `resetPage`
- `src/app/core/store/helpers/page-url-sync.ts:157-160` — у `resetPage` додати `patchSlice({ pendingPage: undefined })`: інакше фільтр під час незавершеного переходу 3 → 4 при збої нового запиту піде в `pageChangeFailed` (`:92-102`, `get-items.ts:159-171`) і відкотить на сторінку 3 з `?page=3` в URL. Стрічка вже так робить (`leads-list.component.ts:551`).

### AC9 — варіант Dmytro (рішення на plan-gate 04.11)
- Варіант Dmytro: `istl-pagination.component.ts:98` `isHidden = total === 0`, новий `isSinglePage = lastPage() === 1`; у `.html:11-96` пейджер і Go to page під `@if (!isSinglePage())`; спеки `:767-795` переписати на «діапазон без пейджера»; README:327 лишається. (Варіант «бару нема» відхилено на plan-gate.)

## Тести
- R1-2 ★ unit: `src/app/core/store/helpers/page-url-sync.spec.ts` (сценарії «Клік пише сторінку…» :213-227, «resetPage знімає ключ» :263-277 — `navigate` викликано з `scroll: 'manual'`); `src/app/shared/ui/pagination/page-query-sync.service.spec.ts:93-145` — те саме для write/drop/revert/replace | QA: регресійний кейс retro-1 крок 4 (Users, сторінка 1 → клік «3» → верх таблиці під хедером, `scrollY ≠ 0`)
- R1-3 ★ unit: `src/app/pages/leads/leads-list/leads-list.component.spec.ts` — новий сценарій: сторінка 5, `onFiltersChanged(новий фільтр)`, потім URL без `page` → рівно один виклик сервісу, `page: 1`, нові фільтри; перша емісія лишає deep-linked сторінку | QA: крок 1 (/leads, сторінка 5 → фільтр, потім сорт: один POST /leads/all на дію)
- R1-4 ★ QA: кроки 2–3 (Referrals `?page=3` → сорт; Game Mode `?page=3` → Clear filters: один GET з `page=1`, `page` зник з URL) + Clear на Providers з `?page=2` (один запит, сторінка 1) — unit не потрібен, логіка в хелпері вже доведена (`page-url-sync.spec.ts:279-297`)
- R1-5 ★ рев'ю README очима (документація)
- Побажання 6 ★ unit: `page-url-sync.spec.ts` — під час незавершеного переходу 3 → 4 кличемо `resetPage`, новий запит падає → сторінка 1, `?page` відсутній, без тосту/відкату
- AC9 ★ unit: `istl-pagination.component.spec.ts:767-795` за обраним варіантом | QA: крок 5 (Users, фільтр на ≤ 24 рядки)

## Рішення
- `scroll: 'manual'` у двох спільних навігаціях (усі 48 сторінок + стрічка через них), а відступ під хедер — `scroll-margin-top` на цілі `scrollIntoView`, не JS-вирахування.
- Стрічка: скидання сторінки в синхронному `onFiltersChanged`, бо search-filters емітить до навігації (:229 → :234); `changes$`-обробник не чіпаємо (він потрібен для Back).
- Clear у 5 сторах — `updatePaginatePage(1)`, не `resetPage` (одна навігація; спека «Clear з navigateTo … navigate exactly once» :299-301 фіксує цей принцип).
- Усі правки — третім комітом на `feature/ISTL-7918-add-new-pagination-istl-table` у PR #980 (user-context 28.10: один PR).

## Measurement
measure: not needed — правки поведінки без впливу на рендер чи кількість DOM; скрол і кількість запитів доводить QA-кейс.

## Open questions
- Вирішено на plan-gate 04.11: AC9 — як у Dmytro (одна сторінка → лише діапазон, без пейджера і Go to page; 0 → бару нема). Scope AC8 — перемикач категорії Upsales / Prices лишаємо як є.
