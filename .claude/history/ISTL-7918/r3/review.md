## round 1 · tree dc68440bdfc3e737cabc877462bf69c9d79e354b · two lenses · logic — codex · ui — claude

### logic — codex

#### Blocking
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918/src/app/pages/admin/lead-hub/lead-hub.component.ts:238` — Збій повторного запиту після корекції меж очищає збережені рядки й показує «No leads found» без тоста. Повторний getLeads() уже отримує from === null, бо pendingFrom скинуто першим запитом. Це порушує AC7. — відтворення: У Lead Hub завантажити сторінку 3 при totalDocs=74. Натиснути 4 після зменшення списку до 72 записів: запит сторінки 4 повертає 200 з docs=[] і totalDocs=72. Повторний запит сторінки 3 завершується помилкою. Результат: leads=[], totalItems=0, пагінація зникає, тоста немає. Відтворено оригінальним RxJS-потоком у пам’яті. — fix: Зберігати контекст початкового переходу й попередні рядки до завершення всього ланцюжка корекції. Якщо повторний запит падає, виконувати відкат із тостом. Аналогічний виклик із втратою контексту є в my-leads.component.ts:730.

#### Notes (not blocking)
- F7 відкладено до мержу в dev за вказівкою, зазначеною в implement.md; відповідного обробника в цьому дереві немає.
- Нові запити-лічильники звірено з FE-серіалізацією та BE origin/dev. Повний Angular suite і браузерну перевірку не запускав; файлів не змінював.

## Review: ISTL-7918, раунд після повернення QA R2 (F1–F9, без F7)

Що дивився: дельту, яку ще не закомічено (34 файли, tree dc68440), на тлі `origin/main...HEAD`. Звіряв з `plan.md` (Розуміння, Контракт) і `implement.md` (Пастки, НЕ ЗРОБЛЕНО).

### Fix-round check
`fix-list.md` містить лише заголовок `## plan`, раунду `## round` у ньому нема, тож перевіряти нема чого. F7/AC8 (TC8) за рішенням людини має стан BLOCKED, а не дефект коду: обробника Lead type на гілці нема.

### Blocking
- `src/app/pages/leads/leads-list/leads-list.component.ts:440` — дедуплікація F9 рахує ключ через `queryKey`, а `queryKey` навмисно викидає `date_published_start` / `date_published_end` (`search-filters.store.ts:52`, VOLATILE_DEFAULT_KEYS). Тому, коли міняється лише Publish Date, ключ той самий, і `onFiltersChanged` робить `return`. Запит не йде, сторінка не скидається.
  - Відтворення: адмін → `/leads` → у нижній панелі «Publish Date» (видна, коли `isAdmin() && !hidePublishDate()`) вибрати діапазон або зняти чип дати → нового `POST /api/leads/admin` нема, список не змінився. До правки така емісія перезапитувала стрічку.
  - Fix: порівнювати ключем, у якому дати лишаються. Якщо треба й далі гасити перерахунок дефолтного адмінського вікна, виключати дати лише тоді, коли вони дорівнюють дефолту. Додати unit-тест, де друга емісія відрізняється лише датою.

### Notes (not blocking)
- `src/app/shared/ui/pagination/page-query-sync.service.ts:117` (`backKeepingScroll`) — прокрутку після `Location.back()` відновлює підписка на `Scroll`, а сам стрибок на екрані не міряли (так написано й в implement.md). Якщо в роутері нема `withInMemoryScrolling`, подія `Scroll` не приходить, і підписка просто знімається через 3 с. Витоку нема, але й перевірки, що прокрутка справді відновлюється, теж нема.
- `src/app/pages/my-leads/my-leads.component.ts:934` — тепер `page=1` і `page`, якого нема, вважаються одним станом. Проте `Location.back()` веде на запис історії, зроблений до кліку. Якщо його параметри відрізнялися від `queryParams()` не лише сторінкою, сторінка сприйме це як зовнішню зміну і зробить ще один `getOrders`. Це зайвий запит без втрати стану. TC7 перевіряли на Users, а на MyCRM на екрані — ні.
- `leads-list.component.ts:806` (`restoreLastPage`) — після відновлення сторінки звіт `filter_applied` для першого завантаження не шлеться: `filterAppliedPending` уже витратив перший `getLeads`. Це стосується аналітики, не екрана.
- `lead-hub.component.ts:347` (`showListFailed`) — `lastLoaded` стає 999999 після того, як упали й лічильник, і остання сторінка. Наступний невдалий клік відкотить URL на 999999. Це крайній випадок, дефекту QA про нього нема.
- Старі місця, що вже ламались:
  - ISTL-7706: у доданих рядках спеків нема ключів тікета й нема `as unknown as ILeadsResponse`. Каст `as unknown as StoreLike` у `page-url-sync.ts` не новий, рядок лише переїхав через відступ.
  - ISTL-7691: `search-filters.component.ts` у цьому раунді не змінено.
  - ISTL-7707 (NG02955 у lead-hub.html): файл не змінено.
  - ISTL-7711: за `check.md` lint і tsc PASS.

### Verified OK
- **F1 / AC1:** `.pagination__arrow-label` прибрано. Стрілки мають `padding: 0` і `min-width: 36px`, правило стоїть після телефонного `padding: 0 6px`, тож виходить 36×36 на всіх ширинах. `aria-label` і `matTooltip` «Previous page» / «Next page» на місці, `@container` разом із `container-type` прибрано.
- **F3 / F2 / AC3:** на ≤767 бар має `position: static`. Правило `bars-hidden`, від'ємний margin стрічки, телефонний блок bulk-бару та правило чату / «+ Add» прибрано, десктопне sticky лишилося. README оновлено.
- **F4 / AC6, стрічка:** лічильник іде тим самим `getLeadsServiceMethod` з `page: 1`, `itemsPerPage: 1` і поточним `search`. Далі `correctedPage`, `replace` і один `getLeads(true)`. Скелетон тримається весь ланцюжок. Якщо остання сторінка теж упала, третього запиту нема. Гостьова воронка виключена. Запит скасовують наступний `getLeads` і destroy.
- **F4 / AC6, Lead Hub:** `restoreSubscription` знімається на кожному fetch. Back / Forward після першої відповіді лічильник не запускає.
- **F5:** `readPageParam` у трьох місцях MyCRM. `abc`, `0` і `-2` дають сторінку 1.
- **F6 / AC7:** `write` / `registerPush` запам'ятовує пару. `revert` кличе `back()` лише тоді, коли збігаються шлях, from і to. Пару скидає popstate. Два швидкі кліки, як і раніше, відкочуються через replace. Луна popstate збігається з поточною сторінкою, тому в сторах, на стрічці й у Lead Hub другого запиту нема.
- **F8 / AC9:** у 16 місцях стартове `totalItems: 0`, бар ховається через `isHidden`. Шаблонів, які показували б порожній стан за `totalItems === 0`, нема.
- **F9:** перша емісія запам'ятовує ключ і йде в запит. Однакова повторна емісія не скидає deep-link сторінку. Інший ключ, як і раніше, скидає на сторінку 1. Виняток — дати, див. Blocking.
- `PageQuerySyncService` бере `ActivatedRoute` ліниво. У root-сервісі це той самий кореневий route, тож поведінка `changes$` не змінилась.

## round 2 · tree 1059b81501c4aadcddafaf9bab6e71375e621286 · fix delta

## Review: ISTL-7918 — fix round 1 (delta dc68440 → 1059b81)

Робоче дерево збігається з деревом 1059b81: `git diff 1059b81 -- src` порожній. Три зачеплені spec-файли (lead-hub, leads-list, my-leads) проходять: 56/56, `ng test --no-watch --include …`.

### Fix-round check
- R1 — fixed. У `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918/src/app/pages/admin/lead-hub/lead-hub.component.ts:239` гілка корекції тепер ставить `this.pendingFrom = from` перед `getLeads()`. `fetch$.next` синхронно доходить до switchMap, а там `from` читається і одразу скидається. Тому значення не «висить» до наступної, сторонньої дії (фільтр, Refresh). У повторному запиті `from !== null`, отже рядки не стираються (`if (from === null) this.leads = []`). Його збій іде в `rollBackFailedPage(from)`: сторінка повертається на `from`, URL відновлюється через `revert`, бо `push.to` не збігається з живою сторінкою і спрацьовує `navigate(from, replace)`. Тост показується, `tableLoad = false`. Новий unit покриває саме сценарій R1: сторінки [3, 4, 3], рядки `p3`, `isNotFound=false`. У `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918/src/app/pages/my-leads/my-leads.component.ts:731` та сама правка, і `getOrders` теж читає `pendingFrom` синхронно на вході. Стрічку (`leads-list`) я перевірив окремо, і твердження implement.md підтвердилося: `pendingFrom` живе до успіху або `noFoundLeads`, а `correctOutOfRangePage` викликається раніше за `noFoundLeads`. Правка там не потрібна.
- R2 — fixed. `feedFiltersKey` (`/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918/src/app/pages/leads/leads-list/leads-list.component.ts:133`) бере `queryKey` і додає до нього день `date_published_start` та день `date_published_end`. Що це дає:
  - вибір діапазону в `istl-data-range`: значення — локальні півночі, різні дні дають різний UTC-день, тому ключ новий → сторінка 1 і запит;
  - зняття чипа дати: обидва значення стають null, а дефолт адміна має числа → ключ новий;
  - дефолт адміна (`Date.now() - 60d` / `+1d`), перештампований того ж дня: ключ той самий, тож глибоке посилання на сторінку F9 не ламається.

  Обидва випадки покриті unit-тестами. Я перебрав часові пояси (US, UTC+3), шукаючи, чи може datepicker дати той самий денний ключ, що й дефолт. З `minDate = now - 59d` початок завжди потрапляє в інший UTC-день, ніж дефолтний `now - 60d`.
- TC8 / F7 / AC8 — поза цією гілкою за рішенням людини (виправляється в merge-коміті `/dev-merge`). Це не дефект коду, тут не оцінюю.

### Blocking
Немає.

### Notes (not blocking)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918/src/app/pages/admin/lead-hub/lead-hub.component.ts:364` (те саме в `my-leads.component.ts:519`). Після відкату в R1 лишається старий `totalItems`: 74 замість 72, які BE повернув у порожній відповіді. Тому пагінація далі пропонує сторінку 4, і повторне натискання знову проходить корекцію. Це поведінка, що була до дельти, і ситуацію вона не погіршує.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918/src/app/pages/my-leads/my-leads.component.ts:731`. Для R1 у MyCRM немає unit-тесту, логіку перевірено лише читанням коду.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918/src/app/pages/leads/leads-list/leads-list.component.ts:122`. `feedFiltersKey` — другий, локальний ключ поруч зі спільним `queryKey`. Коментар у сторі прямо застерігає від розбіжних реалізацій ключа. Ключ рахує дні в UTC (`Math.floor(ms / DAY_MS)`), тож межа UTC-півночі між першою емісією та її перештампованим відлунням (рідкісний випадок) скине глибоку сторінку на 1. Варто подумати, чи не винести цей ключ у стор поруч із `queryKey`.

### Verified OK
- Lead Hub: `pendingFrom` повністю використовується всередині синхронного `fetch$.next`, на інші запити він не протікає. При `from === null` (зміна фільтра, перший запит) поведінка не змінилася.
- `changes$` після `replace(lastPage)` і після відкату нічого не дає: сторінка дорівнює `currentPage`, тож зайвого запиту немає.
- Стрічка: ланцюжок корекції вже зберігав `pendingFrom`, тому твердження implement.md щодо стрічки правдиве.
- R2: вибір і зняття Publish Date дають новий ключ, а перештампований дефолт того ж дня — ні. Відлуння від `followUrl` / hydrate з тими самими значеннями дає той самий ключ.
- Тести: 3 файли, 56/56 пройшли.

## round 3 · tree c4413beb0a22b716afa938f88552b2a6cb7c7872 · reviewer

## Review: ISTL-7918: повна зміна (`origin/main...HEAD` плюс незакомічена дельта з 12 файлів поверх `034f3eee7`)

### Fix-round check
Останній розділ `fix-list.md` має заголовок `## plan · 2026-11-11T17:43:35`, розділу `## round` у ньому нема, тож пунктів для перевірки нема. Раунд 1 (R1 і R2) закрито ще на `1059b81`, наступне рев'ю дало PASS.

Обов'язкове рішення людини від 18:20 (на телефоні номери й стрілки 36×36, «…» 20×36, вимогу 44px знято) у коді вже виконано:
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918/src/app/shared/ui/pagination/istl-pagination.component.scss:148-163` — у телефонному media нема правил, які перебивають розмір: `min-width: 36px; height: 36px` діє на всіх ширинах.
- `:213-231` — «…» має `width: 28px`, на телефоні `20px`, висота 36.
- Спек `istl-pagination.component.spec.ts:238-255` перевіряє 36/36/20×36.
- На телефоні 44px не задано ніде, тож «квадрат 40×44» зі скриншота `ctx-1.png` на цьому коді не виникне.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/pages/leads/leads-list/leads-list.component.scss:1153` (`bottom: calc(113px + 16px)`) і `src/styles.scss:4140` (`bottom: 129px`). Число 113 — висота смуги на телефоні, яку implement поміряв ще з пейджером 44px. Зі слотами 36×36 смуга нижча приблизно на 8px (≈105). Тому чат, «+ Add» і пілюля «Show N new leads» при `bars-hidden` стоять приблизно за 24px над смугою, а не за 16, як у плані. Перекриття нема, це лише відступ. Коментарі з «113» тепер вводять в оману. Краще перемірити на 375 і виправити число.
- `.claude/work/ISTL-7918/implement.md` — рядок V5 («стрілки 44×44, номери 40×44, «…» 20×44») і знімок `screens/impl/tc7.png` застаріли після правки на 36×36. На верифікації TC7 треба перезняти. Висоту смуги 113 у `### Нотатки` теж треба переміряти.
- `src/app/core/services/hide-on-scroll.service.ts:134`. `bars-near-end` перераховується лише на scroll, resize і `NavigationEnd`. Якщо висота документа змінюється без прокрутки, клас лишається застарілим до першої прокрутки. Приклади:
  - короткий список стає довгим після зміни фільтра без зсуву scrollY: смуга лишається докованою над меню посеред списку;
  - відкат після невдалого кліку через `location.back()` повертає ту саму позицію прокрутки: клас уже знято, і докована смуга в зоні 280px з'їжджає за екран.
  Це триває до першого руху пальцем. На екрані я цього не відтворював, тому не блокую.
- Смуга липне на 375 (AC3 у тікеті каже «At 375px the bar is not sticky», дефект 3 Artem каже те саме). Це свідоме рішення Ilya на plan gate 11.11. Разом зі знятою вимогою 44px (V5, рішення 18:20), відступом «меню + пілюля + 8px» і V11 (12px на планшеті) це має потрапити у FE-Impact. FE-Impact не входить у diff, тож перевірити це я не можу.
- Кнопка чату (Intercom) на телефоні стоїть на 75px. На таблицях (там нема `--pagination-dock-gap`) у зоні `bars-near-end` з показаним меню докована смуга займає приблизно 70–175px від низу, і чат заходить на стрілку Next. План це прийняв («лишається»), але тепер так буде всі 280px зони, а не лише в самому кінці списку.
- Чого не бачили на екрані (за словами implement): `/my-leads` з вибраним рядком на 375 (bulk-bar над смугою в станах `bars-hidden` і `bars-near-end`), пілюлю «new leads» і чат при схованому меню, а також Tab у смугу, яка посеред списку стоїть за екраном (`bottom: -140px`). Це лишається для verify.
- F7 (Lead type у MyCRM лишає `page=1`) за рішенням plan gate відкладено в коміт мержу в dev. На гілці обробника нема, решта скидань у `my-leads.component.ts` уже `page: null`.

### Verified OK
- Обгортку ShadowCss перевірено реальним `encapsulateStyle` з `@angular/compiler` 22.1.6:
  - `:host-context(body.bars-near-end) :host(.pagination--sticky)` компілюється в `body.bars-near-end .pagination--sticky[_nghost]`;
  - правило `bars-hidden` іде після нього з тією ж специфічністю, тож перемагає;
  - `:host-context(body.bars-hidden:has(istl-pagination.pagination--sticky))` у пілюлі компілюється коректно і за специфічністю перебиває старе правило з `translate`;
  - правила bulk-bar з дескендантом усередині `:host-context` — теж коректно.
- `HideOnScrollService`:
  - `setNearEnd` викликається до всіх ранніх `return`;
  - клас знімається на `NavigationEnd` і в `onDestroy` (`classList.remove(BODY_CLASS, NEAR_END_CLASS)`);
  - на ≥1200 і у webview клас не ставиться;
  - `toggle` спрацьовує лише при зміні значення;
  - `NEAR_END_DISTANCE` експортовано для спеки.
- Спек `hide-on-scroll.service.spec.ts`: новий окремий `describe` з 5 різними `it`, дублів `it.each` нема (ISTL-7711).
- Телефонні правила `bars-near-end` і `bars-hidden` лише в `max-width: 767px`. На планшеті клас ставиться, але правил під нього нема.
- Hover:
  - `:hover:not([aria-disabled='true'])` з `opacity: 1` перебиває глобальне `button:hover { opacity: .8 }`;
  - неактивна стрілка лишається з `opacity: 0.4` і білим фоном;
  - поточна сторінка на hover лишається #FDEEEE (додано селектор тієї ж специфічності, він стоїть пізніше).
- Тултип на неактивних Previous і Next вимкнено через `[matTooltipDisabled]`, `aria-label` і `aria-disabled` лишились.
- Go to page:
  - поле й помилка в обгортці `__goto-field`;
  - помилка має `bottom: 100%; margin-bottom: 6px; left: 0`;
  - `aria-describedby` і `aria-live` на місці;
  - логіку Enter і кнопки Go не змінено, запитів не додано (контракт FE↔BE: дельта запитів не чіпає).
- Іконка: новий символ `arrow-right` є лише в `lucide-icons.svg`, `icons.svg#arrow-right` для шести інших місць не змінено. `ICONS_TS` піднято, у спеках нема жорстко прописаного `ts=` (ISTL-7787).
- `:focus-visible` на стрілках, сторінках і кнопці Go збережено, глобальний outline не змінено (ISTL-7958).
- `styles.scss`: нові глобальні правила діють лише при `body.bars-hidden:has(istl-pagination.pagination--sticky)` на телефоні. Інші екрани вони не зачіпають (ISTL-7708).
- closer-program: на телефоні `__footer` має `display: contents`, `margin-top` перенесено на смугу. На ≥768 як і було: футер sticky.
- Ширина слотів:
  - номер 36 без padding, від 1000 — `--wide` з `padding 0 10px` (на телефоні `0 6px`);
  - «…» 28 / 20, вага 400;
  - кроки шрифту для 5–6 цифр на ≤1279 збережено;
  - найширший ряд на 375 («1 … 1,003 … 2,005») ≈ 288px у 343px.
- Відступ від стрілки до першого номера: 8 + 4 = 12 на ≥1280, 12 + 4 = 16 на планшеті, 12 на телефоні.
- У коді (`page-query.ts`, `page-query-sync.service.ts`, `readPageParam` у my-leads) виправлення F1–F9 з PR #1009 на місці. Їхню логіку вже прийняли два попередні рев'ю й verify r2.
