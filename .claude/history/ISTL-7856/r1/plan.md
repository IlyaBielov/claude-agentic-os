## Plan: ISTL-7856 · Миттєві підказки пошуку в лід-фіді без мигання панелі

### Scope
- Files to modify:
  - `src/app/core/services/search-suggestions.service.ts` — in-memory кеш відповідей (ключ: користувач + premium + нормалізований запит), без TTL (`state.md` research settled)
  - `src/app/core/services/search-suggestions.service.spec.ts` — новий spec сервісу (кеш, нормалізація, помилка не кешується, межа + LRU-переставлення, ключ по користувачу)
  - `src/app/shared/ui/form/istl-search/istl-search.component.ts` — без `debounceTime`, рядки не скидаються на кожен ввід, секція Recent Searches більше не залежить від запиту (видима під час завантаження і коли підказок немає — Sergey, Slack DM 2026-10-22), гейт Enter на застарілому активному рядку, захист від дубля запиту на фокус, `clear()` лишає фокус у полі і показує Recent Searches (plan gate — user)
  - `src/app/shared/ui/form/istl-search/istl-search.component.html` — прибрати `animate.enter` з рядків підказок і recent-рядків
  - `src/app/shared/ui/form/istl-search/istl-search.component.scss` — панель enter 100 мс / leave 80 мс, прибрати каскад рядків (`search-row-enter`, `@for … animation-delay`)
  - `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts` — нові `Scenario:`-блоки + переписані сім наявних тестів, що фіксують поведінку, яку тікет змінює: `:733`, `:775`, `:1094`, `:1116`, `:1135`, `:1161`, `:1328` (plan gate — user: переписувати тести, що фіксують змінювану поведінку); решта файлу не чіпається
  - e2e repo (`e2e-tests/.worktrees/ISTL-7856/`): `pages/shared-sections/leads-list/search-filters.section.ts` (локатори панелі за `data-testid`, кнопка ×), новий `tests/ISTL/UI/LeadFeed page/search-suggestions-instant.spec.ts`, Subsystem Map лід-фіду (reconcile у тому ж коміті — `rules/e2e-repo.md`)
- Files to read for context:
  - `src/app/core/store/user.store.ts:51-80` (`user()._id`, `isPremiumSubscriber` `:61` — складові ключа кешу)
  - `src/app/modules/search-filters/components/filters-search/filters-search.component.html:85-93` (хост лід-фіду: `recentsKey`, `suggestionsEnabled`) і `filters-search.component.ts:151-162` (власний `debounceTime(500)` на запит фіду під час набору)
  - `src/app/modules/search-filters/search-filters.component.html:4-41` (один живий екземпляр `app-filters-search`: `isCompact()` / `!isCompact()` взаємовиключні — при pin/unpin компонент перемонтовується)
  - `src/app/pages/leads/leads-list/leads-list.component.ts:681-697` (гість отримує фід через `getPublic` → `POST /leads/public`, `leads.service.ts:1248`; залогінений — `/leads/all`, `:1224`)
  - `src/app/shared/ui/form/istl-select/components/istl-select-mobile/istl-select-mobile.component.html:23-30` (`[suggestionsEnabled]="false"` — панелі там немає)
  - `src/app/shared/ui/form/classes/abstract-material-control-value-accessor.ts:57-59, 122-135` (`control` = NgControl хоста, тож `control.setValue()` іде через `writeValue`; `onFocus`/`onBlur`)
  - `src/app/core/services/logout.service.ts:57-67` (не змінюється — ключ кешу вже містить користувача)
  - `.claude/specs/search-suggestions/spec.md` (живий спек — базова лінія дельти)
- Acceptance criteria:
  - AC1 «Набір при фокусі не закриває і не перевідкриває панель» → this round: `istl-search.component.ts` `onInput` більше не робить `suggestions.set([])` (рядки минулого запиту лишаються до відповіді); секція Recent Searches видима завжди, коли є історія (`recentSearches` більше не залежить від `hasQuery` / `isLoadingSuggestions`); `@if (showDropdown())` лишається true між натисканнями — панель не перемонтовується, `animate.enter` не повторюється
  - AC2 «Панель закривається лише на втрату фокуса, Escape або застосування» → this round: наявні шляхи `onControlFocusOut` / Escape / `selectSuggestion` / `selectRecentSearch` / `onSearch` (`istl-search.component.ts:249-255, 324-333, 366-378, 439-442`) не змінюються; `clear()` (`:431-437`) перестає закривати панель — × лишає фокус у полі і показує Recent Searches (plan gate 2026-10-22 — user); набраний текст без підказок НЕ закриває панель — вона показує Recent Searches, як на фокус у порожнє поле (Sergey Maystrenko, репортер, Slack DM 2026-10-22; без історії панелі немає, як сьогодні); доводиться e2e + unit
  - AC3 «Повторний запит — одразу без мережі; новий — рядки ≤ ~100 мс після відповіді» → this round: кеш у `search-suggestions.service.ts` (synchronous `of(hit)`), `debounceTime(300)` прибрано (keystroke→запит ≤ ~50 мс), рендер після відповіді — один `markForCheck` (відповідь→рендер ≤ ~50 мс); два інтервали зафіксовано у `state.md` (`research settled`); e2e асертить СУМУ двох інтервалів ≤ 100 мс (ticket.md:75)
  - AC4 «Анімація відкриття лише при першому відкритті, ≤ ~100 мс, без каскаду рядків» → this round: `istl-search.component.scss` `suggestions-enter 100ms` / `suggestions-leave 80ms`, `animate.enter` знято з рядків підказок і recent-рядків (`.html:111, 157`), `search-row-enter` і `@for`-затримки видалено; «перше відкриття» = кожне монтування панелі (Decisions)
  - AC5 «Те саме на iOS Safari та Android Chrome без додаткової затримки» → this round: мобільна версія в браузері — e2e `UI-LEAD_AUTOCOMPLETE-FLOW-05` (375×667, `hasTouch`, `tap()`) + verify у WebKit (iPhone) і Chromium (Pixel) емуляції (user, 2026-10-22: «перевіримо мобільну версію, що все працює, а QA вже перевірить на девайсах»); реальні пристрої — QA на stage, FE-Impact каже це явно
  - AC6 «Клавіатура, Recent Searches, Combined-Enter і наявні тести проходять» → every commit: `fe-check.sh ISTL-7856 suite` у Check-стадії Implement; наявні specs клавіатури/Recent/Combined (`istl-search.component.spec.ts:286-460, 814-1090, 1204-1325`) не змінюються; сім тестів, що фіксували старе мигання, правило ISTL-7398 «без збігів — без панелі» або артефакт fake (`:733`, `:775`, `:1094`, `:1116`, `:1135`, `:1161`, `:1328`), переписуються під нову поведінку (plan gate 2026-10-22 — user, Decisions), решта файлу не чіпається
- Out of scope: бекенд `/v2/search/lead-suggestions`, ранжування, візуальний редизайн панелі (ticket.md:53-57) — блок «No results» (варіант B) не потрібен після відповіді Sergey; `istl-select-mobile` — код не змінюється: там `[suggestionsEnabled]="false"` (`istl-select-mobile.component.html:26`), панелі й запитів немає (живий спек «Non-lead-search hosts run without suggestions»), тож зміна для нього інертна; скидання рядків при програмному `setValue` (`writeValueInternal`, `.ts:454-458`) лишається як є (тримає живий спек «A programmatic value write never leaves rows from a previous query clickable»); анімація згортання recent-рядка на Remove / Clear all (`recent-row-leave 160ms`) і `prefers-reduced-motion`-блок лишаються; `istl-select.component.html` (змінений на dev) не чіпається; клік мишею по рядку попереднього запиту під час завантаження (Decisions); перевірка на реальних пристроях (AC5 → later, QA на stage).

### Steps
#### Foundation
1. Хелпер `typeKey(text)` у `istl-search.component.spec.ts`: `host.componentInstance.control.setValue(text, { emitModelToViewChange: false }); inputEl().value = text; inputEl().dispatchEvent(new Event('input'))` — `istl-search.component.spec.ts` — відтворює шлях `DefaultValueAccessor` (view→model без `writeValue`), бо `control.setValue()` за конвенцією файлу (`:524-525`) іде через `writeValueInternal` (`.ts:454-458`), яке й далі чистить рядки — нові RED-specs AC1/AC2 інакше лишилися б червоними і після коду; наявні тести з `control.setValue` не чіпаються

#### AC1 — Набір при фокусі не закриває і не перевідкриває панель
2. `onInput`: прибрати гілку `else { this.suggestions.set([]) }` (`istl-search.component.ts:278-280`); re-seed з `cachedSuggestions` для `trimmed === cachedQuery` лишити — `istl-search.component.ts` — рядки попереднього запиту видимі до нової відповіді (ticket.md:43); `activeIndex` далі скидається, щоб підсвітка не «переїхала» на інший рядок
3. `recentSearches` computed (`istl-search.component.ts:110-115`) спростити до `this.recentsKey() ? this.recentSearchesStore.entries() : []` — прибрати `hasQuery()` / `isLoadingSuggestions()` / `suggestions().length` з умови, коментар `:107-109` переписати (секція історії не залежить від запиту) — `istl-search.component.ts` — відповідь Sergey (Slack DM 2026-10-22) робить панель лише з Recent Searches для набраного тексту без збігів легітимною, тож єдина причина для окремого прапорця `keepHistoryWhileLoading` (не відкривати Recent-only панель на кожне натискання після порожньої відповіді) зникла: Recent видимі, поки є історія, — під час завантаження, після порожньої відповіді, після помилки; панель між натисканнями не перемонтовується, бо `showDropdown()` лишається true; хост без історії (або без `recentsKey`) після порожньої відповіді закриває панель один раз, як сьогодні (`showDropdown` `:149-154` не змінюється); `hasQuery` лишається — його читає Escape (`:328`)
4. У `switchMap` пайплайну додати гілку: `query === this.cachedQuery && this.cachedSuggestions.length > 0` → `return EMPTY` без `isLoadingSuggestions.set(true)` — `istl-search.component.ts:213-227` — текст повернувся до останнього розвʼязаного запиту: рядки вже свіжі, а перемикання на `EMPTY` скасовує старіший запит у польоті (без цього без debounce `isLoading` ставало б true і Enter-гейт `:309` падав би у raw-text, що ламає наявний spec `:504-546`)
5. Гейт Enter на застарілому активному рядку: в `onInputKeydown` гілка `if (active >= 0 && active < items.length)` (`.ts:301-302`) стає `if (active >= 0 && active < items.length && !this.isLoadingSuggestions())`; активний рядок підказки під час завантаження падає в останню гілку (`closeSuggestions(); emitSearch()` — пошук набраного тексту) — `istl-search.component.ts` — після кроку 2 старі рядки видимі, поки запит у польоті, і ArrowDown + Enter застосував би рядок чужого запиту (ticket.md:67); `isLoadingSuggestions` — єдина ознака «рядки належать не цьому тексту»: після кроку 4 повернення до `cachedQuery` ставить його false, помилка — теж false з `items = []`; recent-рядки (`active >= items.length`) завжди актуальні — гілка без змін; Enter без активного рядка над Recent-only панеллю падає в ту саму останню гілку (`combined` null) — пошук набраного тексту, ніколи не recent
6. Spec `istl-search.component.spec.ts`: нові `describe('Scenario: …')` для рядків AC1 зі Spec map через `typeKey()`; `:1161` («hide the panel again for a new query») переписується під «Набір над відкритою панеллю не перемонтовує її», `:1135` («keep the panel closed until the response») — під «Focus into a typed query shows history at once» — `istl-search.component.spec.ts` — обидва фіксують поведінку, яку тікет прибирає (ticket.md:41,43); правка затверджена на plan gate 2026-10-22 (user)

#### AC2 — Панель закривається лише на втрату фокуса, Escape або застосування
7. Шляхи закриття не чіпаємо: `onControlFocusOut` (`.ts:249-255`), Escape (`.ts:324-333`), `selectSuggestion`/`selectRecentSearch`/`onSearch` (`.ts:366-378, 439-442`) лишаються; нові unit-рядки: «набір НЕ закриває» (позитивний контроль через `typeKey()`), «порожня відповідь не перемонтовує панель» (з історією: той самий вузол, Recent видимі, наступні символи не блимають), «порожня відповідь без історії закриває панель один раз» (парний негатив); переписати чотири наявні тести, що асертять відсутність панелі для набраного тексту з історією: `:1094` → «A typed query with no suggestions shows Recent Searches» (Recent видимі, ArrowDown іде на recent-рядок, Enter без активного рядка шукає текст), `:1116` → «Clearing the text brings history back» (Given — панель уже з Recent), `:1328` → «A failed request shows Recent Searches like an empty response» (рядків немає, підсвітки немає, Recent видимі, стрім живий), `:775-810` → form-driven `'aus'` із рядками показує Instant Results, `'zzz'` без рядків лишає Recent-only панель, `''` — Recent — `istl-search.component.spec.ts` — кожне «тільки» потребує парного позитиву (`verify-design.md`); рішення Sergey (Slack DM 2026-10-22), правка тестів — plan gate 2026-10-22 (user)
8. `clear()` (`istl-search.component.ts:431-437`): прибрати `this.closeSuggestions()`; лишити `patchValue('')` (через `writeValueInternal` скидає рядки і шле `searchInput$.next('')`), `cachedSuggestions = []`, `cachedQuery = ''`, `searchInput$.next('')`; додати `this.suggestions.set([]); this.activeIndex.set(-1); this.activeBySource.set(null)`, потім `this.inputRef()?.nativeElement.focus()` і `if (this.recentSearches().length) { this.measurePanelMaxHeight(); this.panelOpen.set(true); }` — `istl-search.component.ts` — plan gate 2026-10-22 (user): × очищає поле, фокус лишається, панель показує Recent Searches; `focus()` потрібен, бо Chrome переносить фокус на кнопку при mousedown (`.html:48`), а після `value=''` кнопка зникає з `@if (value)` і фокус впав би на `body` → `focusout` з `relatedTarget=null` закрив би панель; явний `panelOpen.set(true)` потрібен, бо коли фокус уже в полі (Safari не фокусує кнопки на клік) `focus()` не фаєрить `onFocus`, а після Escape `panelOpen` false; хост без `recentsKey` → `recentSearches()` порожній → панелі немає, як сьогодні

#### AC3 — Повторний запит одразу без мережі; новий ≤ ~100 мс після відповіді
9. `search-suggestions.service.ts`: `inject(UserStore)`; `private readonly cache = new Map<string, ISearchSuggestionsResponse>()`, `CACHE_LIMIT = 50`; `getSuggestions(q)`: `key = \`${user?._id ?? 'guest'}|${this.userStore.isPremiumSubscriber() ? 1 : 0}|${q.trim()}\``; hit → переставити в кінець Map (LRU: `delete` + `set`) і `return of(hit)`; miss → `this.get(...).pipe(tap(res => remember(key, res)))`, при переповненні видалити перший ключ Map; помилка не кешується (`tap` лише на next); без TTL — запис живе до перезавантаження сторінки — `src/app/core/services/search-suggestions.service.ts` — відповідь є функцією (`q`, права, premium) — BE contract (`lead-suggestions.service.ts:46-49`); premium-складова — `isPremiumSubscriber` (`user.store.ts:61`), паритет із BE `userClientService.isPremium` не доведений (Risks); ключ із користувачем робить непотрібним `clearCache()` у `LogoutService` і покриває логін гостя без перезавантаження; `size` у ключ не входить — сервіс його не шле (`.ts:13-17`); «до перезавантаження» — `state.md` research settled
10. Новий `search-suggestions.service.spec.ts`: `provideHttpClient()` + `provideHttpClientTesting()`, `UserStore` → `Pick<InstanceType<typeof UserStore>, 'user' | 'isPremiumSubscriber'>` із `signal()`; сценарії зі Spec map, зокрема LRU-переставлення — `src/app/core/services/search-suggestions.service.spec.ts` — файлу досі не було (scout: «no spec»)
11. Пайплайн: прибрати `debounceTime(300)` (`istl-search.component.ts:211`), лишити `distinctUntilChanged()` + `switchMap` — `istl-search.component.ts` — keystroke→запит стає ~1 мс; скасування через `switchMap` і кеш — єдиний захист BE (Decisions); імпорт `debounceTime` прибрати
12. `onFocus`: гілку `else { isLoading.set(true); getSuggestions… }` (`.ts:481-504`) виконувати лише коли `!this.isLoadingSuggestions()` — `istl-search.component.ts` — після `writeValueInternal` пайплайн уже надіслав запит для цього ж тексту синхронно, і фокус робив би дубль у мережу (сьогодні його ховали 300 мс debounce)
13. Spec `:733-770` («late response for an earlier query»): другому виклику fake дати окремий `Subject` (як `:707`), стара `.next()` на першому має нічого не відрендерити — `istl-search.component.spec.ts` — без debounce другий ввід робить власний запит, і спільний Subject у fake віддав би «пізню» відповідь новому запиту (артефакт fake, не поведінки); правка затверджена на plan gate 2026-10-22 (user)
14. Коментарі `:140-143, :481-483, :1469-1472` і хелпер `waitPastDebounce` — лишити хелпер (чекати довше не шкодить), коментарі про `debounceTime(300)` оновити — `istl-search.component.spec.ts` — щоб spec не описував прибраний механізм

#### AC4 — Анімація відкриття лише раз, ≤ ~100 мс, без каскаду
15. `istl-search.component.scss:118-124`: `suggestions-enter 100ms ease-out`, `suggestions-leave 80ms ease-in`; видалити `&--enter` у `&__suggestion-item` (`:177-187`) і `&__recent-row` (`:314-322`), keyframes `search-row-enter` (`:463-472`), відповідні селектори у `prefers-reduced-motion` (`:494, :496`) — `istl-search.component.scss` — AC4: ≤ ~100 мс і «no cascade delay» (ticket.md:77); `recent-row-leave` (`:325-327`, Remove / Clear all) лишається
16. `istl-search.component.html:111` і `:157`: зняти `animate.enter="istl-search__suggestion-item--enter"` та `animate.enter="istl-search__recent-row--enter"`; `animate.leave` на recent-рядку (`:158`) і обидва на панелі (`:86-87`) лишити — `istl-search.component.html` — рядки підказок оновлюються на місці (`track $index` перевикористовує `li`), recent-рядки з `track query` зберігають вузли між відповідями, перше відкриття анімує сама панель

#### e2e
17. У `e2e-tests/.worktrees/ISTL-7856`: `SearchSection` (`search-filters.section.ts:19-37`) + `suggestionsPanel = getByTestId('search-suggestions')`, `suggestionItems = getByTestId('search-suggestion-item')`, `recentItems = getByTestId('recent-search-item')`, `clearButton = getByRole('button', { name: 'Clear' })`, метод `typeSlowly(text)` = `searchInput.pressSequentially(text, { delay: 120 })`; новий `tests/ISTL/UI/LeadFeed page/search-suggestions-instant.spec.ts` з `UI-LEAD_AUTOCOMPLETE-FLOW-01…06` (`@unauth` — ендпоінт публічний, `public-routes.ts:18`; гість на `/leads` має `recentsKey`, `filters-search.component.html:89`; фід гостя — `POST /leads/public`, `leads-list.component.ts:691`), `page.route('**/api/v2/search/lead-suggestions**')` з фіксованими items і керованою затримкою (для `q` без збігів — `{ items: [] }`), лічильник запитів за значенням `q`; Subsystem Map лід-фіду reconcile — e2e repo — авторить verify-агент у Review (leg 2), `rules/e2e-repo.md`

### Decisions
- Debounce прибрано повністю, не вкорочено — chose «без `debounceTime`» over `debounceTime(30–50)`: за кадансу набору 80–200 мс між клавішами 30-мс debounce нічого не склеює і лише додає затримку, а 100+ мс ламає бюджет ≤ ~50 мс (`state.md` settled); BE захищають `switchMap`-скасування і кеш (BE contract: throttling немає) · B повернув би 30–50 мс до кожної відповіді й кеш-хіта і не зменшив би кількість запитів
- Кеш — у root-сервісі, обмежений, до перезавантаження сторінки, без TTL (`state.md` research settled) — наслідок: лічильник «N leads» у рядку може відставати від BE, поки сторінку не перезавантажили; тікет дозволяє кеш і про свіжість лічильників мовчить (ticket.md:45) · TTL додав би таймер і повторні запити без запиту тікета
- `Map` LRU на 50 записів, ключ `userId|premium|trim(q)`, premium = `UserStore.isPremiumSubscriber()` (`user.store.ts:61`) — chose «ключ містить користувача» over «`clearCache()` у `LogoutService.clearSession()`»: ключ покриває і logout, і логін гостя без перезавантаження, і зміну premium (BE contract: `userPermissions`/`userIsPremium` змінюють `allowedFields`), без правки `logout.service.ts` та його spec `CLEAR_SESSION_ORDER` · B потребувала б ще й виклику на логіні; хіт переставляється в кінець Map, щоб витіснявся справді найдавніше вживаний запис, не найдавніше доданий
- Нормалізація ключа — лише `trim()`, без `toLowerCase()`: BE робить `@Trim()` (`lead-suggestions-request.dto.ts:14-18`), регістронезалежність парсера не перевірена (BE contract) · lower-case дав би хибний кеш-хіт, якби BE розрізняв регістр
- «Перше відкриття» (ticket.md:47 «plays only when the panel first opens, not on every update») = кожне монтування `@if (showDropdown())`: панель, закрита Escape / втратою фокуса / застосуванням / порожньою відповіддю на хості без історії, при наступному відкритті анімується знову (одна enter-анімація ≤ 100 мс), а між натисканнями всередині однієї відкритої панелі — ніколи; без окремого прапорця `firstOpen` — chose це over «прапорець + `[class]`-перемикач»: `animate.enter` спрацьовує тільки на вставку елемента, тож незмінний `showDropdown()` сам гарантує відсутність анімації на оновлення · B дублював би стан і вимагав ручного скидання при закритті, а «одна анімація за фокус-сесію» зробила б повторне відкриття після Escape стрибком без переходу
- Секція Recent Searches не залежить від запиту (крок 3) — chose «`recentSearches = recentsKey ? entries : []`» over «прапорець `keepHistoryWhileLoading` + умова на `isLoadingSuggestions`/`suggestions().length`» (попередній план): прапорець існував лише щоб не відкривати Recent-only панель для набраного тексту без збігів (правило ISTL-7398), а Sergey (Slack DM 2026-10-22) саме цю панель і просить; без прапорця немає стану, який треба скидати, і фокус у поле з текстом показує історію одразу (`:1135` переписується) · B лишив би два джерела істини для одного рядка умови і «панель чекає відповіді» на фокус — суперечність із «клікаєш на серч — бачиш останні запити»
- Шлях помилки запиту = порожня відповідь: після 500 `items = []` → панель показує Recent Searches (переписує `:1328`), підсвітка скидається, стрім живий — chose це over «закривати панель на помилку»: для користувача «сервер не відповів» і «збігів немає» виглядають однаково (блоку помилки в шаблоні немає, тікет його не просить), а окрема гілка «помилка → закрити» повернула б мигання на нестабільній мережі · наслідок: помилка далі не кешується (крок 9), наступне натискання робить новий запит
- `:775-810` (formControlName-хост) переписується під нове правило, але живий сценарій «The search box works when bound through formControlName» не MODIFIED: його Then («panel gating reacts to the form-driven value») лишається правдою — form-driven `'aus'` із рядками дає Instant Results, `''` — лише Recent; змінюється лише проміжний ассерт про `'zzz'` (`:798-802`), який фіксував правило ISTL-7398
- Enter на активному рядку підказки під час завантаження — пошук набраного тексту (крок 5), chose «гейт на Enter» over «не давати стрілкам ходити по застарілих рядках»: один умовний оператор поруч із наявним гейтом Combined (`.ts:305-311`), індексація `suggestions().length + r` у шаблоні не змінюється · B вимагала б зміщення стартового індексу стрілок і окремої карти індексів; підсвітка, на якій Enter не спрацює, живе ≤ часу відповіді
- Клік мишею по рядку попереднього запиту під час завантаження застосовує цей рядок — так і задумано: тікет свідомо показує попередні рядки (ticket.md:43) і гейтить лише Enter (ticket.md:67); вказівник на видимий рядок — явний вибір користувача
- Кнопка × при фокусі (user, plan gate 2026-10-22): очищає поле, фокус лишається, панель показує Recent Searches — реалізація (крок 8): `clear()` без `closeSuggestions()`, явний `inputRef().focus()` + `panelOpen.set(true)` за наявності історії — chose це over `(mousedown)="$event.preventDefault()"` на кнопці: preventDefault тримає фокус у полі лише в Chrome-шляху і не відкриває панель після Escape (`panelOpen` false), а явний фокус + прапорець працюють однаково для Chrome (фокус на кнопці) і Safari (фокус уже в полі) · наслідок: живий сценарій «Clearing the text brings history back» (видалення тексту клавіатурою) змінює лише Given (панель уже з Recent); × стає другим шляхом до того самого стану
- Сім наявних тестів переписуються (user, plan gate 2026-10-22: переписувати тести, що фіксують змінювану поведінку): `:1161` і `:1135` — під MODIFIED-сценарії AC1 (крок 6), `:733` — окремий `Subject` на другий виклик fake (крок 13), `:775`, `:1094`, `:1116`, `:1328` — під правило Sergey «без збігів → Recent» (крок 7); решта `istl-search.component.spec.ts` не чіпається — буквальний AC6 («existing unit tests still pass») для цих семи несумісний з AC1/AC2, і репортер це розвʼязав на гейті та в Slack
- AC5 → later (user, plan gate 2026-10-22): QA перевіряє iOS Safari / Android Chrome на stage після мерджу, FE-Impact каже це явно; телефонний e2e `UI-LEAD_AUTOCOMPLETE-FLOW-05` лишається як доказ поведінки simple mode у Spec map («Поза AC»), не як ★ AC5 — сценарій «Реальні iOS Safari та Android Chrome» з дельти знято, щоб у живий спек не потрапив недоведений рядок
- Каскад рядків прибрано повністю (і для підказок, і для recent), не вкорочено — chose це over «`search-row-enter` 60 мс без затримки»: AC4 «Row updates have no cascade delay», а `track $index` перевикористовує `li`, тож анімація спрацьовувала б лише на «додаткових» рядках — непослідовно · `recent-row-leave` (Remove / Clear all) не про оновлення, лишається; recent-рядки з `track query` не перемонтовуються при зміні підказок, а секція Recent під час набору не ховається (крок 3), тож `animate.leave` на них не спрацьовує при оновленні
- Тривалості: enter 100 мс / leave 80 мс (AC4 ставить межу лише на відкриття; leave вкорочено, бо тікет просить «Shorten the panel enter/leave», ticket.md:47) · 150 мс leave відчувався б довшим за відкриття
- «A capped panel keeps the design chrome» доводиться e2e-кроком у FLOW-04 (1366×768, мок із 12 рядками + історія: `scrollHeight > clientHeight`, `borderRadius 12px`, тінь, enter ≤ 100 мс), не ручним оглядом — chose це over `verify·manual`: усе, що змінює тікет у цій панелі, — тривалості й клас анімації, і це читається з `getAnimations()` / `getComputedStyle` детерміновано; Figma-порівняння лишається evidence під AC4
- e2e мокає `/api/v2/search/lead-suggestions` через `page.route` — chose мок over живі дані: поведінка під тестом повністю FE (персистентність панелі, кеш, таймінги), мок дає керовану затримку (щоб побачити «старі рядки під час завантаження»), порожню відповідь для тексту без збігів, лічильник запитів за значенням `q` (AC3 «без мережі») і не стверджує нічого про спільні дані (`e2e-repo.md` § Data) · живі дані робили б AC3-тест залежним від індексу dev
- AC3-таймінги міряє e2e через `performance.now()`-мітки в сторінці (keystroke → `page.on('request')`, `route.fulfill` → рядки видимі), не DevTools руками; поріг тесту — сума двох інтервалів ≤ 100 мс (ticket.md:75: «time from keystroke to request start + time from response to render»); ≤ ~50 мс на кожен — ціль (`state.md` settled), не поріг
- Набір в e2e — посимвольно (`pressSequentially`, 120 мс між клавішами) з ассертом після кожного натискання — `fill` дає одну подію `input` і доводить лише paste (L-010)
- FLOW-02 під `@unauth` чекає `POST /leads/public` і матчить відповідь за `postData().search === display рядка` (і `=== 'zzzq'` для кроку без збігів): `filters-search.component.ts:160-162` шле власні запити фіду з набраним текстом через 500 мс, тож «перша-ліпша» відповідь — не та
- Наявні e2e лід-фіду (`UI-LEADFEED-FLOW-03/04/05`) регресом для `fill` + Search не служать: вони червоні на seed до кроку пошуку (`LOCAL-1/e2e-known-red.txt:2-4`, `ISTL-7706/e2e-known-red.txt:1-3` — `verifyLead 400 «Publish window is closed»`), тож `### e2e to check: none`, а шлях `fill` + клік Search без очікування підказок — власний рядок FLOW-06
- Dev DB не читаю: поведінка залежить від форми відповіді, яку дав BE contract (`lead-suggestions-response.dto.ts:5-36`), жодного поля/enum, що впливає на план, немає
- `verify·manual` для AC4 (плавність) — лише evidence під критерієм, ★ e2e міряє тривалості через `getAnimations()`

### Risks
- `istl-search.component.html` змінений на `origin/dev` і відсутній у `main` (freshness hot) → конфлікт при `merge-to-dev.sh`; мітигація: правка шаблону мінімальна (зняти два `animate.enter`-атрибути, структуру не чіпати), конфлікт розвʼязується в merge-коміті, після мерджу прогнати `UI-LEAD_AUTOCOMPLETE-FLOW-01` на verified merged tree
- Більше запитів до BE за символ (без debounce кожен keystroke = запит, скасований `switchMap`; сервер усе одно виконує OpenSearch-пошук) → кеш гасить повтори, throttling на gateway немає (BE contract); якщо BE поскаржиться — `debounceTime(50)` один рядок у межах «The developer picks the exact approach» (ticket.md:45), бюджет AC3 ще тримається
- Premium-складова ключа — FE `isPremiumSubscriber` (`user.store.ts:61`), а BE обчислює `userIsPremium` через `userClientService.isPremium` (BE contract) — паритет формул не доведений: якщо вони розходяться, кеш-хіт у межах сесії міг би віддати рядки з іншим `allowedFields` → ключ усе одно містить `_id`, тож розбіжність можлива лише при зміні premium-статусу того самого користувача без перезавантаження (рідкісний шлях: оплата підписки на тій же сесії); мітигація: запис живе до перезавантаження, а checkout підписки перезавантажує стан користувача — приймаємо
- Таймінг-ассерт e2e (сума ≤ 100 мс) на навантаженій машині може фліпати → міряти в сторінці (`performance.now()`), не з боку Playwright; тест прогнати двічі перед PASS
- Синхронний `of(hit)` у `switchMap`: підписка спрацьовує всередині обробника `input` → `isLoadingSuggestions` true→false в одному таку; `cdr.markForCheck()` у subscribe уже є (`.ts:240`) → CD після обробника
- Підсвітка recent-рядка, поставлена ArrowDown, поки запит для набраного тексту ще у польоті, скидається, коли приходить відповідь (`activeIndex.set(-1)` у subscribe, `.ts:238` — індекс один на підказки ++ recent, і нові рядки зсунули б його) → вікно ≤ часу відповіді (~100 мс з кешем/моком), повторний ArrowDown повертає підсвітку; те саме сьогодні для рядків підказок — приймаємо, без коду
- jsdom не фаєрить `animationend`: `animate.enter` на панелі лишає клас `--enter` висіти у specs → unit-рядки не асертять клас, лише ідентичність вузла і `[role=option]`; тривалості — e2e
- jsdom не переносить фокус на кнопку при `click()` → unit-тест кроку 8 спершу робить `clearBtn.focus()` (імітує mousedown у Chrome), інакше ассерт «фокус у полі» був би зеленим і без `focus()` у `clear()`; реальний перенос фокуса доводить крок × у FLOW-02 (`toBeFocused()`)
- Pin/unpin sticky-бару перемонтовує єдиний живий `app-filters-search` (`search-filters.component.html:8, 39-40`): новий `istl-search` стартує з порожнім `cachedQuery`, store повертає текст через `writeValueInternal` → `searchInput$.next` → root-кеш віддає ті самі рядки синхронно без мережі; панель при цьому закрита (фокус втрачено на перемонтуванні) → без змін у коді, покрито unit-рядком «Повторний запит не йде в мережу»

### Уроки
- L-004 → інвентар знятого: `suggestions.set([])` в `onInput` також гарантував, що клавіатура не застосує старі рядки — крок 5 + сценарій «ArrowDown + Enter під час завантаження…» повертають цю гарантію; умова `recentSearches` (`.ts:110-115`) гарантувала «без збігів — без панелі» для набраного тексту, помилки запиту і form-driven запису — свідомо знято за рішенням Sergey (крок 3), парні контролі: хост без історії після порожньої відповіді панелі не має, Enter без активного рядка над Recent-only панеллю шукає набраний текст; `closeSuggestions()` у `clear()` гарантував закриту панель після × — свідомо знято за рішенням user (крок 8), парний контроль: хост без `recentsKey` після × панелі не має; решта знятого: debounce (кроки 4, 12, 13), `animate.enter` рядків (крок 16, `animate.leave` лишається), `istl-select-mobile` інертний (`suggestionsEnabled=false`), дві копії `app-filters-search` взаємовиключні (`search-filters.component.html:4, 39`)
- L-007 → мигання для запиту без збігів — не Risk: знято дизайном (крок 3 — Recent видимі, поки є історія, панель не перемонтовується), а вибір про панель на порожню відповідь спитано у Sergey і вирішено (Amendments); лишилась одна гонка (підсвітка recent-рядка під час завантаження) — названа у Risks з вікном і наслідком
- L-010 → FLOW-01/02/05 набирають `pressSequentially` з ассертом після кожного натискання; unit-рядки — `typeKey()` по одному символу
- L-023 → правка семи наявних тестів проти буквального AC6 — винесена як Open question до репортера і вирішена особою на plan gate 2026-10-22 (переписати тести, що фіксують змінювану поведінку) та в Slack DM 2026-10-22 (правило «без збігів → Recent»), зафіксована як Decision з тегом user, не як наше рішення

### Measurement
measure: not needed — `perf.sh` міряє перше завантаження (bundle · vitals · net); діф не торкається `index.html`, `angular.json`, маршрутів чи залежностей, а числа AC3/AC4 — інтервали взаємодії всередині одного компонента, які міряють e2e-рядки (`performance.now()`-мітки, `getAnimations()`), не Lighthouse
modules: none
routes: —
expect: —

### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7856/scenarios.md

### Open questions (block implementation until answered)
- none — питання про панель для тексту без збігів вирішив Sergey Maystrenko (Slack DM 2026-10-22, Ilya підтвердив): показувати Recent Searches, як на клік у порожнє поле (Amendments)

### Amendments
- 2026-10-22 — user (manual test): × очищає поле І одразу скидає застосований пошук (список лідів і `search` в URL), не чекаючи втрати фокуса; панель лишається відкритою з Recent (AC2).
- 2026-10-22 — user: набір у полі пошуку більше не оновлює список лідів у реальному часі (знято debounced `setSearchResult` у `filters-search`); пошук застосовується лише на втрату фокуса, Escape або застосування — кнопка Search, Enter, рядок підказки чи Recent (AC2).
- 2026-10-22 — user (manual test): while the request for a typed text is in flight and there are no rows for it yet, the panel opens at once and shows skeleton rows under «Instant Results» (Recent Searches below them as usual); rows replace the skeleton in place; a panel already showing rows keeps them (AC1).
- 2026-10-22 — user (manual test): Recent row highlight covers the full row width incl. the remove ×; the × is a white chip on the tinted row (pre-existing CSS, fixed in this ticket on the person's report).
- 2026-10-22 — user: AC5 перевіряється цього раунду мобільною емуляцією в браузері; реальні пристрої — QA
- 2026-10-22 — Sergey (Slack DM): текст без збігів показує Recent Searches — замість варіанта A

## Brief

- **Orientation:** `work/ISTL-7856/research.md` — `digest` (що затверджено на Research) · `user-context` (рішення гейтів, останнє — plan gate 2026-10-22: AC5 → later, три тести переписати, × лишає Recent). Відкрите питання до Sergey — `plan.md ### Open questions`.
- **Binding rules:** `rules/angular-conventions.md` · `rules/async-signals.md` · `rules/typescript.md` · `rules/forms-data.md` · `rules/component-patterns.md` · `rules/accessibility.md` · `rules/naming-structure.md` · `rules/scss-bem.md` · `rules/figma.md` · `rules/e2e-repo.md` (e2e-тест) · `rules/tdd-bdd.md` · `rules/verify-design.md`.

### Index

Scout map for ISTL-7856 (index is origin/main; all rows confirmed in the worktree). Line numbers come from worktree greps, not the index.

**Component: istl-search**
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:41` — `IstlSearchComponent` class (selector `istl-search`); injects ChangeDetectorRef, DOCUMENT, DestroyRef, ElementRef, RecentSearchesStore, SearchSuggestionsService
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:149` — `showDropdown` computed; the panel mounts/unmounts on this
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:196` — `activeOptionId` (aria-activedescendant source)
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:200` — `cachedQuery` field, the stale-row guard
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:211` — `debounceTime(300)` in the suggestions pipeline
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:217` — `suggestions.set([])` clears rows while a request is in flight
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:232-234` — results set to `suggestions`, then `cachedQuery = query`
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:262` — `onInput()` handler
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:273-279` — `onInput` cache-hit branch (restores `cachedSuggestions`) and clear branch
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:289` — `onInputKeydown()`; `:294` open-gate on `showDropdown()`; `:310` Enter guard on `cachedQuery`; `:324` Escape handling
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:417-435` — clear path; cache restore and `cachedQuery = ''` reset
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:453-460` — `writeValueInternal` drops or restores rows depending on `cachedQuery`
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:479-497` — cache-hit short-circuit, request, and `cachedQuery` set on response
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:507` — comment on focusout ownership (closing is in the container)
- `src/app/shared/ui/form/istl-search/istl-search.component.html:5` — `(focusout)="onControlFocusOut($event)"` on the container
- `src/app/shared/ui/form/istl-search/istl-search.component.html:29-33` — `aria-expanded`, `aria-activedescendant`, `keydown`, `input` bindings
- `src/app/shared/ui/form/istl-search/istl-search.component.html:81` — `@if (showDropdown())` wraps the panel (unmounts on keystroke today)
- `src/app/shared/ui/form/istl-search/istl-search.component.html:86-87` — `animate.enter` / `animate.leave` on the panel
- `src/app/shared/ui/form/istl-search/istl-search.component.html:111` — `animate.enter` on suggestion rows
- `src/app/shared/ui/form/istl-search/istl-search.component.html:157-158` — `animate.enter` / `animate.leave` on Recent Searches rows
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:119` — `animation: suggestions-enter 200ms` (panel open)
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:123` — `animation: suggestions-leave 150ms` (panel close)
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:154` — `transition:` block on panel (value to confirm on Read)
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:178` / `:184` — `search-row-enter 140ms` row cascade, `(row-1)*16ms` stagger
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:315` / `:319` — recent-row enter, same 140ms and 16ms stagger
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:326` — `recent-row-leave 160ms`
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:441-502` — `@keyframes` block (suggestions-enter, suggestions-leave, search-row-enter, recent-row-leave); `:501-502` reduced-motion override
- `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts:141` — spec comment on sidestepping the debounce via focus path
- `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts:481-483` — spec for cache recovery after a keystroke burst
- `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts:645-648` — spec for `cachedQuery` gate via programmatic write
- `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts:835` / `:858` / `:876-917` — Escape specs (Combined row, open dropdown, closed-panel guard)
- `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts:1393` / `:1409` — focusout specs (relatedTarget inside vs outside)
- `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts:1469` / `:1552` — real 300ms debounce timer specs

**Service**
- `src/app/core/services/search-suggestions.service.ts:7` — `@Injectable({ providedIn: 'root' })`
- `src/app/core/services/search-suggestions.service.ts:8` — `SearchSuggestionsService extends ApiService`; no cache exists here today
- `src/app/core/services/search-suggestions.service.ts:17` — `get('/search/lead-suggestions', { params }, 'v2')` (the HTTP call)
- `uses SearchSuggestionsService` → injected only by `IstlSearchComponent` (`istl-search.component.ts`)

**Hosts**
- `src/app/modules/search-filters/components/filters-search/filters-search.component.ts` — `FiltersSearchComponent` (lead feed host); imports and renders `istl-search` in its template
- `src/app/modules/search-filters/components/filters-search/filters-search.component.html` — renders `<istl-search>`
- `src/app/modules/search-filters/components/filters-search/filters-search.component.scss` — host styles (not checked for animation rules)
- `src/app/modules/search-filters/components/filters-search/filters-search.component.spec.ts` — host spec
- `src/app/modules/search-filters/components/filters-search/filters-search.utils.ts` — `buildSearchHint`, `hasAiFilters`, `AiSearchResult`
- `src/app/shared/ui/form/istl-select/components/istl-select-mobile/istl-select-mobile.component.ts:27` — `IstlSelectMobileComponent` (selector `app-istl-select-mobile`); imports and renders `IstlSearchComponent`; injects MAT_DIALOG_DATA, MatDialogRef, DestroyRef; no index users
- `src/app/shared/ui/form/istl-select/components/istl-select-mobile/istl-select-mobile.component.html` — renders `<istl-search>`
- `src/app/shared/ui/form/istl-select/components/istl-select-mobile/istl-select-mobile.component.scss` — mobile host styles

**Other dependencies**
- `RecentSearchesStore` — injected only by `IstlSearchComponent` (index; the store's file was not located in this scout pass)
- `IstlSearchComponent` — imported by `FiltersSearchComponent` and `IstlSelectMobileComponent`; rendered in both templates

Not located: a store file for RecentSearchesStore and the `search-filters.component.ts` host (indexed, but not confirmed here).

### Тести поруч

**Unit**

## Unit specs next to ISTL-7856 code (worktree, read-only)

**Spec presence**
- `istl-search.component.ts` → `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts` (exists)
- `istl-search.component.html/.scss` → no spec of their own (template and styles are covered through the .ts spec)
- `core/services/search-suggestions.service.ts` → none
- `core/store/recent-searches.store.ts` (RecentSearchesStore, located here) → none
- `filters-search.component.ts` → `src/app/modules/search-filters/components/filters-search/filters-search.component.spec.ts` (exists)
- `istl-select-mobile.component.ts` → none

**istl-search spec, describe/it rows** (line numbers from the grep)
- `:98` IstlSearchComponent root describe. `beforeEach` at `:102-115` clears localStorage and provides `SearchSuggestionsService` with `FakeSearchSuggestionsService` via `useValue`. Host is `HostComponent` (`:94`, `[formControl]`, `recentsKey="test-scope"`).
- `:196` given 600px viewport, host bottom 200px → panel max-height 380px on focus with suggestions and history.
- `:211` given 300px viewport → max-height floors at 200px.
- `:226` given no `defaultView` → no inline max-height.
- `:240` given 380px cap → re-measures to 680px on resize.
- `:262` given page scroll → re-measures on window scroll.
- `:286` given a suggestion → mousedown emits display text and closes the dropdown.
- `:310` given ArrowDown on first suggestion → Enter emits that suggestion's display value.
- `:333` given a single suggestion → label above value plus count pill.
- `:356` given a combined row first → combined row marked, single rows unmarked.
- `:369` / `:379` count 3847 → "3,847 leads"; count 1 → "1 lead".
- `:388` given suggestions showing → "Instant Results" header, footer hint, one option per suggestion.
- `:418` Combined row, no active row → Enter applies Combined.
- `:444` Search button → raw typed text is searched.
- `:466` Combined shown, text corrected back to same query → panel stays open and Enter still applies Combined. Body: two `control.setValue` + `input` events with no response wait, to cover the debounce and distinctUntilChanged swallow. Recovery comes from `onInput` alone via cache (`:481-490`).
- `:505` re-seeded Combined row with an older request in flight → Enter applies it.
- `:549` trailing whitespace on resolved query → no new request; Enter still applies Combined.
- `:586` no `recentsKey`, Combined row present → Enter never applies it; searches typed text.
- `:630` Combined from a previous query, text moved on to a pending query → not applied on Enter.
- `:664` programmatic `control.setValue('texas')` with no input event → rows dropped, `combinedSuggestion()` null, no `aria-activedescendant`; restored on matching write. Body at `:665-687`.
- `:692` programmatic write while a request is in flight → stale response does not render rows.
- `:733` late response for earlier query after more typing → Enter uses typed text, not the stale Combined.
- `:775` `formControlName` host → renders; panel gating reacts to form-driven value. Uses `FormGroupHostComponent` (`:39-54`).
- `:814` input "illinois", only single suggestions → Enter searches typed text.
- `:836` Combined shown, Escape pressed → Enter searches typed text.
- `:859` open dropdown, Escape → native clear prevented.
- `:880` closed panel with text, Escape → still prevented, so Recent Searches does not reopen.
- `:901` closed empty input, Escape → default not prevented.
- `:952` search run → stored under RECENT SEARCHES and persisted.
- `:965` history, nothing typed → only recent rows, no Instant Results header.
- `:980` recent row → mousedown puts it in control and emits.
- `:998` remove one recent row → only that row dropped, dropdown stays open. `:1021` Clear all removes section.
- `:1037` one suggestion plus one recent → ArrowDown reaches recent row, Enter emits it. `:1062` ArrowDown scrolls active row into view, not on hover.
- `:1094` history plus zero-result query → no panel at all. `:1116` text cleared → Recent Searches shown.
- `:1135` history plus query in flight → panel stays closed until suggestions arrive. `:1161` new query after success → panel hidden again.
- `:1184` six searches → keeps five newest, newest first.
- `:1204` pointer highlight then leave → pointer active row cleared, keyboard active row kept.
- `:1233` keyboard-highlighted suggestion, query cleared → highlight dropped, not remapped to a recent row.
- `:1257` no `recentsKey` → never writes history nor opens panel on empty focus.
- `:1292` focus leaves and returns → panel stays open.
- `:1312` Remove button via keyboard → focus returns to input.
- `:1328` request fails → rows cleared, highlight dropped, later keystrokes still served. Uses `fail = true` on the fake.
- `:1363` same search in different case → one entry, moved to front.
- `:1381` focus tabs to suffix button → panel stays open. `:1402` focus leaves whole control → closes.
- `:1480` describe `suggestionsEnabled input`: `:1482` false → never calls `getSuggestions` on typing; `:1501` false → none on focus with text; `:1520` false → Enter still emits `searchClick`.
- `:1538` default → suggestions requested and rendered while typing.
- `:1565` flips true→false after rendering → dropdown hidden, keyboard disarmed.
- `:1604` describe hint popover; `:1606` `?` opens dialog, second click closes.

**Fakes and helpers used**
- `FakeSearchSuggestionsService` (`istl-search.component.spec.ts:61-81`) implements `Pick<SearchSuggestionsService, 'getSuggestions'>`. Fields: `items`, `fail`, `pending: Subject`, `calls`.
- Stubs: `scrollIntoView` file-wide (`:23-33`); `stubPanelViewport` (`:169`) and `stubDefaultView` (`:190`) use `Object.defineProperty`. Restored in `afterEach` (`:121-130`).
- Imports: `render`/`screen` from `@testing-library/angular` (`:13`) and `userEvent` (`:14`) are imported, but the bodies read so far use `dispatchEvent`.
- Real 300ms debounce: the spec comment at `:140-143` says the focus path sidesteps `debounceTime(300)`. The task's `:1469`/`:1552` debounce specs are actually at `:1482` and `:1538` in this file.

**filters-search spec describe/it rows**
- `filters-search.component.spec.ts:110` per-entity `suggestionsEnabled` wiring: `:112` orders → never calls `getSuggestions`, no listbox; `:129` leads → calls `getSuggestions` with the typed query.
- `:143` role-aware hint: `:155` AutoMatch user without subscriptions_list → program name only; `:166` admin with subscriptions_list → all admin fields; `:184` Issues customer → ticket fields only; `:195` issues_list admin → owner and tag fields.
- `:215` phone/tablet boundary: `:231` 1024→768px keeps advanced box with prefix Search button; `:244` 768→767px → simple box; `:261` first render at 767px → simple box.

**Living specs citing these spec files** (`.claude/specs`)
- `search-filters/spec.md:392` cites `istl-search.component.spec.ts` (ISTL-7700). `:1571` and `:1616` cite `filters-search.component.spec.ts` (ISTL-7691, ISTL-7767).
- `search-suggestions/spec.md` cites `istl-search.component.spec.ts` at `:16`, `:29`, `:51`, `:66`, `:81`, `:91`, `:160`, `:199`, `:213`, `:227`, `:238`, `:261`, `:320`, `:330`. Cites `filters-search.component.spec.ts` at `:29` and `:278`.

**Not covered by any unit spec**
- `search-suggestions.service.ts` (no spec)
- `recent-searches.store.ts` (no spec, so no sibling method to compare)
- `istl-select-mobile.component.ts` (no spec)

**e2e**

## E2E map for ISTL-7856 (read only)

**Not reached by any test:** `istl-search` suggestions panel, Recent Searches, `aria-activedescendant` and keyboard flow, the 300 ms debounce, Escape and focusout, and the `app-istl-select-mobile` host. Nothing in `pages/**` or `tests/ISTL/UI/**` references them. Also no test reaches `IstlSelectMobileComponent` (`app-istl-select-mobile`) or `RecentSearchesStore`.

**Selectors reached (via `app-filters-search` / `app-search-filters`)**
- `app-search-filters>section`: `pages/shared-sections/leads-list/leads-list.section.ts:14`
- `app-filters-search>section`: `pages/shared-sections/leads-list/search-filters.section.ts:13`
- Search input, located as `getByRole('combobox')`: `pages/shared-sections/leads-list/search-filters.section.ts:34`
- Search button, located by text `Search` (exact): `pages/shared-sections/leads-list/search-filters.section.ts:35`
- `data-testid` in these Page Objects: none. A grep of `pages/**` for `search` found no `getByTestId` on the search path.

**Page Object methods**
- `pages/lead-feed/leads-feed.page.ts:97-102` `buyLeadBySearch(query, city)`: fills `searchInput`, clicks `searchButton`, then opens checkout. Zip is used as the query (comment at :91-93).

**UI specs that use the search section**
- `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:7` `UI-HOMEPAGE-READ-01` (tags `@unauth @prod`): user lands on the home page unauthenticated. Asserts `searchInput` and `searchButton` are visible (:36-37). Does not type or submit.
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:175` (inside `openCheckoutForSeededLead`, around :156-182): logs in as a new user, searches the seeded lead's zip, and asserts checkout opened for that city. Used by the four tests below.
  - `UI-LEADFEED-FLOW-03` (:231): refused charge shows the processor message. `@user @negative`.
  - `UI-LEADFEED-FLOW-04` (:262): payment failure stays readable, one per failure shape. `@user @negative`.
  - `UI-LEADFEED-FLOW-05` (:292): pay control is usable again after a refused payment. `@user @negative`.
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16` `UI-LEADFEED-FLOW-01` and `:42` `UI-LEADFEED-FLOW-02`: these use the feed and Buy, not the search section. Listed only because they sit on the same host page.

**API spec on the autocomplete endpoint (not UI, listed for context)**
- `tests/ISTL/API/crud/leads/search-filter/autocomplete.spec.ts:13` calls `GET /api/v2/search/lead-suggestions`.

**Test-id vocabulary** (`scripts/test-id-registry.json`)
- Domains: `LEAD_SRCH` (:10), `LEAD_AUTOCOMPLETE` (:13), `LEAD_AI` (:12), `LEADFEED` (:26), `HOMEPAGE` (:29), `LEAD` (:8).
- Groups: `SEARCH` (:40), `FILTER` (:41), `READ` (:35), `PAGE` (:42), `FLOW` (:46).
- Existing ids: `UI-LEADFEED-FLOW-01`/`-02` at :1895/:1901; `API-LEAD_AUTOCOMPLETE-SEARCH-01…07` at :761-797.
- `UI-HOMEPAGE-READ-01` is in use, but I did not confirm its registry entry.

**API client methods for arranging data**
- `getLeadSuggestions`: `utils/clients/http/ispeedtolead/routes/api/v2/search/search.ts:60-71` (GET `/api/v2/search/lead-suggestions`).
  - Request type `GetLeadSuggestionsRequest`: `routes/api/v2/search/requests.ts:35-38`. Its query type `LeadSuggestionsQueryParams` (:26-29) has only `q` and `size`. It has no sort, filter, or recent-search fields.
- `getPublicLeads`: `utils/clients/http/ispeedtolead/routes/api/leads/leads.ts:118-120` (GET `/api/leads/public`). This is the feed the search results come from.
- `getLeadById`: `leads.ts:134-137`. `updateLead`: `leads.ts:316`. `deleteLead`: `leads.ts:342`.
- No POST create-lead builder exists in `leads.ts`. The UI spec seeds through `seedPublishedLead` at `tests/ISTL/API/crud/leads/search-filter/search-filter-helpers.ts:117-144`, which calls `leadCreationHelper.createLeadAndManuallyPublish(adminClient, body)` (:144). I did not locate that helper's file.
- Body-type gaps: I did not check the lead create body against the lead fields the search uses (`zip`, `city`), so I cannot state which are missing.

**Limits**
- Scout Bash could not chain commands, so I did not read each UI spec body. Test behaviour above comes from titles and tags plus the Page Object lines. The homepage and checkout assertions were checked against the spec lines named.
