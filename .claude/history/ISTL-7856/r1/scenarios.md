**Capability: search-suggestions** (spec: `.claude/specs/search-suggestions/spec.md`)
Already true (living spec — gate context, not re-certified): вибір підказки/Recent застосовує display і закриває панель; рядки з label + count-pill; header/footer поза listbox; клавіатура Arrow/Escape/Enter, Combined-Enter лише на `recentsKey`-хості, гейт `cachedQuery` проти застарілих рядків; Recent Searches ≤ 5, лише для лід-пошуку; обмеження висоти панелі з внутрішнім скролом; `suggestionsEnabled` opt-out (мобільний select, MyCRM, auto-match без панелі).

Also touches: search-filters — цитує `istl-search.component.spec.ts` лише за «Classic search tooltip copy» (`search-filters/spec.md:392`, попап `?`); жодна його вимога не змінюється: `hintHtml`/`hintOpen` і `app-hint-popover` не чіпаються.

## ADDED Requirements
### Requirement: The suggestions panel stays open and updates in place while the user types
The lead-search suggestions panel SHALL stay mounted while the input keeps focus and there is content to show (suggestion rows, or stored history on a `recentsKey` host), SHALL keep the previous query's rows and the Recent Searches section on screen until the next response arrives and then swap the rows in place without re-running the panel enter animation, SHALL keep showing the Recent Searches section when the response for the typed text carries no suggestions, SHALL never apply a previous query's row on Enter while the current text's response is pending, and SHALL close only when focus leaves the search control, on Escape, or when a suggestion, a recent search or a search is applied.

#### Scenario: Набір над відкритою панеллю не перемонтовує її
- Given панель відкрита з рядками для "aus" і фокус в полі · When користувач дописує "t", "i", "n" по одному символу і відповідь для кожного тексту ще не прийшла · Then після КОЖНОГО натискання елемент `[data-testid="search-suggestions"]` — той самий DOM-вузол, `aria-expanded` лишається `true`, рядки "aus" (`[role=option]`, той самий текст) видимі, клас `istl-search__suggestions--enter` повторно не зʼявляється

#### Scenario: Нова відповідь міняє рядки на місці
- Given панель показує рядки для "aus" і запит "aust" у польоті · When приходить відповідь для "aust" · Then `[role=option]` містить рівно нові items, панель не перемонтована, підсвітки немає (`aria-activedescendant` відсутній), bare Enter застосовує Combined із НОВОЇ відповіді

#### Scenario: Enter під час підміни шукає набраний текст
- Given панель показує Combined "Illinois, Vacant" для "illinois vacant", користувач дописав "x" і відповідь для "illinois vacantx" ще не прийшла (рядки старого запиту ще на екрані) · When Enter без активного рядка · Then `searchClick` емітить "illinois vacantx", поле не змінюється, у Recent нічого зі старого запиту не записано

#### Scenario: ArrowDown + Enter під час завантаження не застосовує рядок попереднього запиту
- Given панель показує рядки для "illinois vacant" (Combined "Illinois, Vacant"), користувач дописав "x" і відповідь для "illinois vacantx" у польоті · When ArrowDown (підсвічує перший старий рядок), потім Enter · Then `searchClick` емітить "illinois vacantx" verbatim, `control.value` лишається "illinois vacantx", панель закрита, у Recent записано лише "illinois vacantx" · When натомість ArrowDown іде на recent-рядок і Enter · Then recent-рядок застосовується, як і сьогодні (recent завжди актуальні)

#### Scenario: Історія лишається поруч із рядками під час завантаження
- Given збережена історія, панель показує рядки для "aus" і секцію Recent Searches · When користувач дописує символ і запит у польоті · Then секція Recent Searches не зникає, її рядки — ті самі DOM-вузли, панель лишається відкритою

#### Scenario: Перший символ над відкритою історією не закриває панель
- Given збережена історія, поле порожнє, панель відкрита з Recent Searches · When користувач вводить "a" і запит у польоті · Then панель — той самий вузол, Recent Searches видимі, над ними заголовок `INSTANT RESULTS` і 3 skeleton-рядки (Amendment 2026-10-22) · When відповідь приносить рядки · Then обидві секції на місці, панель не перемонтована

#### Scenario: Набір не закриває панель, а Escape, втрата фокуса і застосування закривають
- Given панель відкрита з рядками · When користувач дописує 3 символи по одному · Then панель на екрані після кожного · When Escape · Then панель закрита, текст у полі лишається · When панель знову відкрита і фокус іде за межі контролу (клік поза ним) · Then панель закрита · When панель знову відкрита і користувач клікає рядок підказки · Then панель закрита і запит лідів несе display цього рядка

#### Scenario: Порожня відповідь для нового тексту не перемонтовує панель
- Given збережена історія, панель показує рядки для "aus" і секцію Recent Searches · When відповідь для "ausz" — `{ items: [] }` · Then `[data-testid="search-suggestions"]` — той самий DOM-вузол, рядків підказок немає, заголовка `INSTANT RESULTS` немає, Recent Searches видимі, `aria-expanded` = `true` · When користувач дописує "z" ("auszz") і запит у польоті · Then той самий вузол, Recent Searches видимі, панель не блимає · When відповідь для "auszz" приносить рядки · Then рядки зʼявляються на місці під `INSTANT RESULTS`, Recent Searches під ними, панель не перемонтована

#### Scenario: Порожня відповідь без історії закриває панель один раз
- Given історії немає (або хост без `recentsKey`), панель показує рядки для "aus" · When відповідь для "ausz" — `{ items: [] }` · Then панель відсутня, `aria-expanded` = `false`, Enter емітить "ausz" · When користувач дописує "z" ("auszz") і запит у польоті · Then панель лишається закритою · When відповідь для "auszz" приносить рядки · Then панель монтується один раз

#### Scenario: A typed text with no rows yet shows skeleton rows at once
- Given the field is focused on a lead-search host and no suggestion rows are shown for the text · When the user types a text whose suggestions are not cached and the request is in flight · Then the panel opens at once with the «Instant Results» header and 3 skeleton rows (Recent Searches below them when history exists), and when the response arrives the rows replace the skeleton in the same panel with no close and no enter animation; an empty response removes the skeleton (Recent stays, or the panel closes once with no history); a panel already showing rows for the previous text keeps them instead of a skeleton

#### Scenario: A highlighted recent row is tinted across its full width
- Given the Recent Searches section is shown · When a recent row is hovered or keyboard-active · Then the tint covers the whole row to the panel's right edge including the remove button, and the remove button is a white chip on the tinted row


#### Scenario: Typing does not re-run the lead search; blur, Escape or apply runs it
- Given the lead feed with the classic search box · When the user types a text and pauses for any time with focus in the field · Then no lead list request is sent for the typed text; and when the user then leaves the field, presses Escape, presses Enter, clicks the Search button, picks a suggestion or a recent search, the lead list is searched once with the applied text; leaving or Escape with the text equal to the already applied search sends no request; and when the user clicks the × clear button over an applied search, the text is cleared and the lead list is searched once with no text at once (the `search` URL param removed), focus stays in the field
### Requirement: Suggestions for a query already fetched in the session are served from memory
The suggestions service SHALL keep an in-memory cache of responses keyed by the current user (id and premium state) and the trimmed query, SHALL answer a repeated query synchronously without an HTTP request, SHALL not cache a failed request, SHALL keep at most 50 entries (least recently used evicted) until the page reloads, and the search input SHALL issue the request for a new text immediately on input, without a debounce, and SHALL not issue a second request on focus while the same text is already in flight.

#### Scenario: Повторний запит не йде в мережу
- Given `getSuggestions('aus')` вже відповів `{ items: [Austin, TX] }` через один GET `/search/lead-suggestions?q=aus` · When `getSuggestions('aus')` викликано знову · Then спостережуваний емітить ті самі items синхронно і `HttpTestingController.expectNone` для `/search/lead-suggestions`

#### Scenario: Пробіли по краях не створюють окремого запису
- Given "aus" закешовано · When викликано `getSuggestions(' aus ')` · Then GET не надсилається, відповідь та сама (збігається з `@Trim()` на BE)

#### Scenario: Помилка не кешується
- Given перший `getSuggestions('boom')` завершився 500 · When `getSuggestions('boom')` викликано знову · Then надсилається новий GET

#### Scenario: Кеш належить користувачу
- Given гість отримав рядки для "aus" · When `UserStore.user()` стає залогіненим користувачем і `getSuggestions('aus')` викликано · Then надсилається новий GET (ключ змінився), а після повернення до гостя "aus" знову з кешу · When у залогіненого `isPremiumSubscriber()` перемикається з false на true і `getSuggestions('aus')` викликано · Then надсилається новий GET

#### Scenario: Кеш обмежений 50 записами
- Given 50 різних запитів закешовано · When кешується 51-й · Then повтор найстарішого з 50 надсилає новий GET, повтор 51-го — ні

#### Scenario: Повторне звернення оновлює місце запису в черзі витіснення
- Given 50 різних запитів закешовано, `q1` — найдавніший · When `getSuggestions('q1')` викликано знову (хіт), а потім кешується новий 51-й запит · Then витіснено `q2` (його повтор надсилає новий GET), а повтор `q1` досі без GET

#### Scenario: Backspace до вже баченого запиту показує рядки одразу
- Given користувач набрав "aus" (1 запит), потім "aust" (2 запити), обидві відповіді прийшли · When Backspace повертає текст до "aus" · Then третього запиту до `/lead-suggestions` немає (лічильник за `q=aus` лишається 1), рядки "aus" видимі не пізніше ніж за 100 мс після keystroke

#### Scenario: Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді
- Given панель відкрита · When користувач набирає новий символ · Then (keystroke → старт запиту `/lead-suggestions?q=<текст>`) + (`route.fulfill` → рядки видимі) у сумі ≤ 100 мс за мітками `performance.now()` у сторінці (ціль — ≤ ~50 мс на кожен інтервал)

#### Scenario: Ввід без debounce викликає сервіс синхронно
- Given поле порожнє · When подія `input` з текстом "aus" · Then `getSuggestions` викликано рівно раз із "aus" без очікування таймера; `input` із "aus " (лише пробіл) не додає виклику

#### Scenario: Фокус не дублює запит, що вже у польоті
- Given хост записав "aus" програмно і запит для "aus" ще не відповів · When поле отримує фокус · Then `getSuggestions` викликано рівно раз; коли відповідь приходить — рядки рендеряться

### Requirement: Panel motion is short and plays once per open
The suggestions panel SHALL animate in for at most 100 ms each time it mounts (a panel re-opened after Escape, a focus loss, an apply, or an empty response on a host with no history mounts again and animates once) and out for at most 80 ms when it unmounts; suggestion rows and recent rows SHALL have no enter animation and no cascade delay on any update, and the recent-row leave animation SHALL play only when a row is removed or the history is cleared.

#### Scenario: Перше відкриття анімується не довше 100 мс
- Given панель щойно змонтувалась · When читаємо `panel.getAnimations()` · Then рівно одна анімація з `effect.getTiming().duration` ≤ 100

#### Scenario: Повторне відкриття після закриття анімується знову, один раз
- Given панель відкрита з рядками · When Escape, потім користувач дописує символ і приходить відповідь з рядками · Then панель змонтована знову з рівно однією enter-анімацією ≤ 100 мс · When клік поза контролом (панель закрилась), потім фокус у поле з тим самим текстом · Then панель змонтована знову з рівно однією enter-анімацією ≤ 100 мс, запиту в мережу немає (кеш)

#### Scenario: Оновлення рядків не запускає анімацій
- Given панель відкрита з рядками і секцією Recent Searches · When користувач дописує символ і приходить нова відповідь · Then `panel.getAnimations()` порожній, для кожного `[data-testid="search-suggestion-item"]` і кожного `[data-testid="recent-search-item"]` `getAnimations()` порожній, recent-рядки — ті самі DOM-вузли

#### Scenario: Згортання recent-рядка лишається тільки на Remove
- Given панель відкрита з історією · When клік по Remove одного recent-рядка · Then цей рядок має рівно одну анімацію (`recent-row-leave`, ≤ 160 мс), решта рядків і панель — без анімацій

#### Scenario: Reduced motion лишається без анімацій
- Given `prefers-reduced-motion: reduce` · When панель відкривається · Then анімацій немає (як до тікета)

### Requirement: The phone layout gets the same instant panel
On a phone-width viewport (simple mode) the same panel SHALL stay open across key-by-key typing, swap rows in place, serve cached queries without a request, apply a row on tap and close on a tap outside the control, with no extra delay against desktop.

#### Scenario: Телефонний вʼюпорт повторює десктопний потік
- Given `/leads` у 375×667 з `hasTouch` · When той самий потік: "aus" → "t" → Backspace, посимвольно · Then панель не перемонтовується після кожного натискання, Backspace не робить запиту, рядки видимі ≤ 100 мс після відповіді · When тап по рядку підказки · Then панель закрита і фід запитано з display рядка · When панель знову відкрита і тап поза контролом · Then панель закрита

## MODIFIED Requirements
### Requirement: Query pipeline and keyboard interaction (pre-existing, preserved)
The search input SHALL issue the suggestions request immediately on input (no debounce) with stale-request cancellation and de-duplication of a repeated trimmed text, SHALL support ArrowUp/ArrowDown row navigation and Escape-to-close, and on Enter SHALL apply an active suggestion row only when the rows belong to the CURRENT text (no request pending), SHALL always apply an active recent row, and with no active row SHALL apply the open dropdown's Combined suggestion when one is present for the CURRENT text on the lead search (a `recentsKey` host) — never on other hosts — otherwise run a search with the typed text (also when the open panel shows only Recent Searches).
_Was: the request was held by a ≥250 ms debounce before being sent (the scenario "Debounced, cancelable fetch" is replaced by "Immediate, cancelable fetch" below; "A whitespace-only edit is not a new query" and "A programmatic value write supersedes the pending request for the old text" no longer wait for a debounce); an active suggestion row was applied on Enter unconditionally (the rows of a previous query were cleared on every keystroke, so none could be active)._

#### Scenario: Immediate, cancelable fetch
- Given користувач швидко набирає багатослівний запит · When кожне натискання · Then запит для нового тексту стартує одразу, попередній у польоті скасовується (`switchMap`), і панель відбиває відповідь на останній текст; повернення тексту до останнього розвʼязаного запиту скасовує проміжний запит без нового звернення

#### Scenario: Enter with no active row applies the Combined suggestion
- Given the dropdown is open with `{ type: 'combined', display: 'Illinois, Vacant' }` first and single rows after it, and no row is active · When the user presses Enter · Then the input value becomes "Illinois, Vacant", `searchClick` emits "Illinois, Vacant" exactly once, "Illinois, Vacant" is stored in recent searches, and the dropdown closes

#### Scenario: Enter with no active row and no Combined row searches the typed text
- Given the input holds "illinois" and the open dropdown shows only `type: 'single'` rows · When the user presses Enter · Then `searchClick` emits "illinois" verbatim, the input value is unchanged, and the dropdown closes

#### Scenario: Enter after Escape ignores the Combined suggestion
- Given a Combined row was showing and the user pressed Escape · When the user presses Enter · Then `searchClick` emits the typed text, not the Combined display

#### Scenario: The Search button always searches the typed text
- Given the dropdown is open with a Combined row and no row is active · When the user activates the Search button · Then `searchClick` emits the typed text verbatim (only Enter targets the Combined row)

#### Scenario: Keyboard navigation still works after the redesign
- Given the redesigned dropdown is open on the leads list with dev data (`q=illinois vacant`) · When the user presses ArrowDown/ArrowUp, Escape, and Enter with no active row · Then the active row cycles with visible highlight, Escape closes the dropdown, bare Enter on an open multi-category dropdown issues the leads request with `search=Illinois, Vacant`, and bare Enter on a single-category dropdown issues it with the typed text

#### Scenario: Escape closes the panel but keeps the typed text
- Given the input holds "illinois vacant" (dropdown open or closed) · When the user presses Escape · Then any open dropdown closes, the keydown's default action is prevented (so the browser's native `type="search"` Escape-clear does not fire), the input still holds "illinois vacant", and Recent Searches do not open; with an EMPTY input the keydown default is left to the browser

#### Scenario: Enter never applies a Combined suggestion from a previous query
- Given the dropdown showed a Combined row for "illinois vacant" and the user replaced the text with "texas" whose suggestions have not arrived yet · When the user presses Enter with no active row · Then `searchClick` emits "texas", the input still holds "texas", and nothing from the previous query is stored in recent searches

#### Scenario: Correcting the text back to the same query re-shows the cached suggestions
- Given the dropdown is open with a Combined row for "illinois vacant" and the request for an intermediate text has not yet resolved (the last RESOLVED query is still "illinois vacant"; once the intermediate response lands it becomes the cached query and this scenario no longer applies) · When the user edits the text and corrects it back to "illinois vacant" · Then the cached rows for that query render again without a new request, the panel is not marked loading, no row is highlighted (`aria-activedescendant` absent), and a bare Enter applies "Illinois, Vacant"

#### Scenario: A whitespace-only edit is not a new query
- Given the dropdown is open with rows for "illinois vacant" · When the user appends or removes trailing whitespace · Then no additional suggestions request is issued, the rows and Recent Searches stay rendered, and a bare Enter still applies the Combined row

#### Scenario: Enter on a non-lead-search host never applies a Combined row
- Given `istl-search` is mounted without `recentsKey` (mobile select filter, auto-match user search) and the response happens to carry a `type: 'combined'` row · When the user presses Enter with no active row · Then `searchClick` emits the typed text verbatim and the input value is unchanged

#### Scenario: A programmatic value write never leaves rows from a previous query clickable
- Given the dropdown is open with a Combined row for "illinois vacant" · When the host writes a different value programmatically (`setValue`/`patchValue`, no `input` event) · Then the previous query's rows are gone (`[role=option]` count 0, `combinedSuggestion()` null, no active row) so a pointer click can no longer apply them; a programmatic write of the SAME trimmed text as the cached query keeps the cached rows

#### Scenario: A programmatic value write supersedes the pending request for the old text
- Given the user typed "illinois vacan" and its suggestions request has not resolved yet · When the host writes "texas" programmatically (no `input` event) and the old response then arrives · Then the old rows are not rendered under the new text (`[role=option]` count 0, `combinedSuggestion()` null) — the write re-keys the pipeline so the stale response is dropped

#### Scenario: A late response for an earlier query never drives the implicit Combined on Enter
- Given користувач набрав "illinois vacant", потім дописав "x" до відповіді на "illinois vacant"; запит для "illinois vacant" скасовано, запит для "illinois vacantx" у польоті · When Enter без активного рядка · Then `searchClick` емітить "illinois vacantx" verbatim, поле не змінюється; відповідь, що прийшла б на скасований запит, нічого не рендерить

### Requirement: The lead search SHALL remember recent searches for that search box only
The lead search SHALL remember recent searches for that search box only, and SHALL show the Recent Searches section whenever the panel is open and history exists: on an empty focus, right after the Clear button emptied the input (focus kept in the input), while a typed query is loading, alongside live suggestions, and as the panel's only content when the typed query's response carries no suggestions or its request failed; a typed query with no suggestions on a host with no history opens no panel. Over a Recent-only panel Enter with no active row SHALL search the typed text, and ArrowDown SHALL walk into the recent rows.
_Was: the section showed only when the input was empty or live suggestions were also showing — never as the sole content of the panel for a typed query, and it was hidden the whole time a typed query was loading, so the panel unmounted on every keystroke and re-mounted on the response (the scenario "A typed query with no suggestions opens no panel" is replaced by "A typed query with no suggestions shows Recent Searches" below, "History stays hidden while a typed query is loading" by "History stays visible while a typed query is loading", and "Clearing the text brings history back" keeps its name with a new Given — the panel is already showing Recent Searches; decided by the reporter, Slack DM 2026-10-22); the Clear button closed the panel and let focus fall to the body (`clear()` called `closeSuggestions()`, `istl-search.component.ts:431-437`)._

#### Scenario: A run search is remembered
- Given the lead search box · When the user runs a search (Enter, the Search button, or picking a suggestion) · Then that text is stored newest-first, de-duplicated case-insensitively, capped at 5

#### Scenario: Recent searches are shown on an empty focus
- Given stored history · When the user focuses the empty input · Then the panel opens showing only `RECENT SEARCHES` — no `INSTANT RESULTS` header

#### Scenario: A typed query with no suggestions shows Recent Searches
- Given збережена історія і поле містить "zzzznonmatch" · When відповідь на підказки — `{ items: [] }` · Then панель відкрита лише з `RECENT SEARCHES` (без `INSTANT RESULTS`), `aria-expanded` = `true`, рядків підказок немає · When Enter без активного рядка · Then `searchClick` емітить "zzzznonmatch", панель закрита · When натомість ArrowDown, потім Enter · Then перший recent-рядок підсвічений (`aria-activedescendant` вказує на нього) і Enter застосовує його

#### Scenario: History stays visible while a typed query is loading
- Given збережена історія, панель відкрита з рядками для "au" · When користувач вводить наступний символ і запит у польоті · Then панель показує і рядки "au", і Recent Searches; коли відповідь приносить ≥1 підказку — рендеряться нові рядки під `INSTANT RESULTS` і `RECENT SEARCHES` під ними, панель не перемонтована

#### Scenario: Focus into a typed query shows history at once
- Given збережена історія і поле містить "aus" без кешу · When поле отримує фокус і запит у польоті · Then панель відкрита одразу лише з `RECENT SEARCHES`; відповідь з рядками додає `INSTANT RESULTS` над ними, порожня відповідь лишає панель з `RECENT SEARCHES`

#### Scenario: A failed request shows Recent Searches like an empty response
- Given збережена історія, панель відкрита з рядками і підсвіченим рядком · When запит для нового тексту "boom" завершується помилкою · Then рядків підказок немає, підсвітки немає, панель показує лише `RECENT SEARCHES`; наступна успішна відповідь знову рендерить рядки (стрім живий)

#### Scenario: The Clear button keeps focus and brings history back
- Given збережена історія, фокус у полі з текстом "aus" (панель відкрита з рядками або закрита після Escape) · When клік по кнопці × (`aria-label="Clear"`) · Then поле порожнє, `document.activeElement` — поле пошуку, панель показує лише `RECENT SEARCHES` (без `INSTANT RESULTS`), запиту до `/lead-suggestions` немає · When історії немає (або хост без `recentsKey`) · Then поле порожнє, фокус у полі, панелі немає

#### Scenario: History accompanies live suggestions
- Given stored history · When a typed query returns ≥1 suggestion · Then the panel shows the suggestion rows under `INSTANT RESULTS` and the history rows under `RECENT SEARCHES`, and ArrowDown walks suggestions first, then history

#### Scenario: Clearing the text brings history back
- Given збережена історія і набраний запит, чия відповідь була `{ items: [] }` (панель показує лише `RECENT SEARCHES`) · When користувач видаляє текст, і поле стає порожнім · Then панель — той самий вузол, далі показує лише `RECENT SEARCHES`, підсвітки немає

#### Scenario: Selecting a recent search runs it
- Given a recent row · When the user clicks it or highlights it with the arrows and presses Enter · Then the input takes that text, the panel closes, and the search runs

#### Scenario: One row can be removed without running it
- Given two or more recent rows · When the user activates a row's Remove · Then only that entry disappears, the panel stays open, no search runs, and focus returns to the input

#### Scenario: Clear all empties the section
- Given stored history · When the user activates `Clear all` · Then every entry and the whole section disappear and the namespace is cleared from storage

#### Scenario: History belongs to one search box
- Given `istl-search` is also mounted on the mobile select filter and the auto-match user search · When a search is run in either of those · Then nothing is written to history and focusing them empty opens no panel

#### Scenario: History does not survive a logout
- Given stored history · When the user logs out · Then every recent-search namespace is removed from local storage

### Requirement: Dropdown visual design
The dropdown SHALL match Figma node `57818:17717`: detached panel (4px below the input, radius 12, 1px soft-200 border, 0 8px 32px shadow), 56px rows, combined value SemiBold vs single Medium, red count pill (`#FCE6E6`/`#D90000`) on combined vs neutral pill on singles, first separator `soft-200` and subsequent separators `neutral-100`, neutral header/footer bands; when the content exceeds the viewport-derived cap the panel SHALL scroll vertically inside its rounded frame with the header and footer staying in flow, and when the content fits it SHALL render with no scrollbar; the panel enter animation SHALL last 100 ms and the leave 80 ms, rows SHALL render with no enter animation.
_Was: panel enter 200 ms / leave 150 ms, rows cascaded in at 140 ms with a 16 ms stagger; "A capped panel keeps the design chrome" asserted the enter-leave animation unchanged against the pre-ISTL-7632 render._

#### Scenario: Multi-category dropdown matches the mockup
- Given a query that parses into 3+ categories on dev data
- When the dropdown opens
- Then the rendered panel matches node `57818:17717` in geometry, typography weights, the two separator colors, and both pill color variants

#### Scenario: Single-category dropdown has no combined row
- Given a query that parses into exactly one category
- When the dropdown opens
- Then only the header, one 56px row, and the footer render (node `57818:16029`) with no combined row and no dark separator

#### Scenario: A capped panel keeps the design chrome
- Given a panel whose content exceeds the cap at 1366x768 · When it opens and is scrolled · Then the scrollbar sits inside the 12px-radius frame, border/shadow are unchanged, the panel enter is the single 100 ms animation, rows keep their 56px/44px heights and ellipsis, and the same panel at 1920x1080 (content fits) shows no scrollbar and matches node `57818:17717`

## Spec map

### e2e to check: none
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts` (`UI-LEADFEED-FLOW-03/04/05`) користується `buyLeadBySearch` (`pages/lead-feed/leads-feed.page.ts:97-103`, `fill` + клік Search), але падає на seed до кроку пошуку (`verifyLead 400 «Publish window is closed»`, `LOCAL-1/e2e-known-red.txt:2-4`, `ISTL-7706/e2e-known-red.txt:1-3`) — регресом не служить; шлях `fill` + Search покриває власний `UI-LEAD_AUTOCOMPLETE-FLOW-06`.
- `UI-HOMEPAGE-READ-01` лише перевіряє видимість поля — поза списком.

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Panel stays open · A typed text with no rows yet shows skeleton rows at once | AC1 · user — manual test 2026-10-22: skeleton while loading | unit | `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts` (component) | `pending` Subject: typeKey on an empty panel → panel present, header «Instant Results», 3 `[data-testid="search-suggestion-skeleton"]`, no `[role=option]` suggestion rows; response → skeleton gone, same panel node, rows present; empty response → skeleton gone; with old rows on screen → no skeleton, old rows kept | `src/app/shared/ui/form/istl-search/**` |
| Recent · A highlighted recent row is tinted across its full width | AC4 · user — manual test 2026-10-22: recent row tint | verify·manual | `:4206/leads` Recent-only panel | hover / ArrowDown on a recent row: the tinted box spans the row to the panel right edge (getBoundingClientRect of the tinted element right == panel right − border), the remove button background is white | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Typing does not re-run the lead search; blur, Escape or apply runs it | AC2 · user — 2026-10-22: search on blur, Escape or apply | unit | `src/app/modules/search-filters/components/filters-search/filters-search.component.spec.ts` (component) | type text + advance fake timers 2 s → `setSearchResult` not called; blur / Escape / Enter / Search button / suggestion pick → called once with the text; blur with the text unchanged since the last apply → not called | `src/app/modules/search-filters/components/filters-search/**` · `src/app/shared/ui/form/istl-search/**` · `src/app/modules/search-filters/search-filters.component.ts` |
| Panel stays open · Набір над відкритою панеллю не перемонтовує її | AC1 | ★ verify·e2e | `new UI-LEAD_AUTOCOMPLETE-FLOW-01` · `pages/shared-sections/leads-list/search-filters.section.ts` (`suggestionsPanel`, `suggestionItems`, `typeSlowly`) | `page.route` з 300 мс затримкою; `pressSequentially('tin', { delay: 120 })` — після КОЖНОГО натискання: `elementHandle` панелі `isConnected` і той самий, що до набору, `aria-expanded="true"`, старі рядки "aus" видимі, `panel.getAnimations()` = `[]`, клас `--enter` відсутній | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Набір над відкритою панеллю не перемонтовує її | AC1 — plan gate: переписати `:1161` під нову поведінку (user) | unit | `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts` (component; переписує `:1161`) | ввід через `typeKey()` (крок 1 — `control.setValue(v, { emitModelToViewChange: false })` + `inputEl().value = v` + `dispatchEvent(new Event('input'))`, без `writeValue`); три `typeKey` підряд із `pending` Subject: `querySelector('[data-testid="search-suggestions"]')` === збережений вузол після кожного, `optionEls()` ті самі тексти, `aria-expanded` `true` | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Нова відповідь міняє рядки на місці | AC1 | unit | `istl-search.component.spec.ts` (component) | ввід через `typeKey()`; `pending.next({items: нові})` → `optionEls()` = нові тексти, той самий вузол панелі, `aria-activedescendant` null, Enter → `searchClick` = новий Combined display | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Enter під час підміни шукає набраний текст | AC1 · own — гейт `cachedQuery` (ticket.md:67) тепер працює при видимих старих рядках | unit | `istl-search.component.spec.ts` (component) | ввід через `typeKey()`; `searchClickValues` = `['illinois vacantx']`, `control.value` незмінний, localStorage recent без старого запиту | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · ArrowDown + Enter під час завантаження не застосовує рядок попереднього запиту | AC1 · own — старі рядки тепер видимі під час запиту, Enter на них = рядок чужого запиту (ticket.md:67, L-004) | unit | `istl-search.component.spec.ts` (component) | `typeKey('illinois vacantx')` з `pending`; `keydown ArrowDown` → `aria-activedescendant` вказує на `-option-0`; `keydown Enter` → `searchClickValues` = `['illinois vacantx']`, `control.value` = `'illinois vacantx'`, панель null, localStorage recent = `['illinois vacantx']`; окремий `it`: з історією ArrowDown до recent-рядка + Enter → `searchClickValues` = `[<recent>]` | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Історія лишається поруч із рядками під час завантаження | AC1 | unit | `istl-search.component.spec.ts` (component) | ввід через `typeKey()` із `pending`: `textContent` містить "Recent Searches" і "Instant Results", `recentEls()` — ті самі вузли (`toBe` поелементно) | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Перший символ над відкритою історією не закриває панель | AC1 | unit | `istl-search.component.spec.ts` (component) | з історією: focus на порожньому полі → панель з Recent; `typeKey('a')` з `pending` → той самий вузол панелі, "Recent Searches" є, "Instant Results" немає; `pending.next(rows)` → обидва заголовки, той самий вузол | `src/app/shared/ui/form/istl-search/**` |
| Recent (MODIFIED) · History stays visible while a typed query is loading | AC1 | unit | `istl-search.component.spec.ts` (component) | з історією, панель відкрита на "au" (рядки), `typeKey('aus')` + `pending`: панель є, обидва заголовки, `optionEls()` ще з текстами "au"; `pending.next(rows)` → нові тексти, обидва заголовки, той самий вузол панелі | `src/app/shared/ui/form/istl-search/**` |
| Recent (MODIFIED) · Focus into a typed query shows history at once | AC1 — plan gate: переписати `:1135` під нову поведінку (user) | unit | `istl-search.component.spec.ts` (component; переписує `:1135`) | з історією, `control.setValue('aus')` + `pending`, focus → панель не null, `textContent` містить "Recent Searches", без "Instant Results"; `pending.next(rows)` → обидва заголовки, той самий вузол; другий `it`: `pending.next({items: []})` → панель є, лише "Recent Searches" | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають | AC2 | ★ verify·e2e | `new UI-LEAD_AUTOCOMPLETE-FLOW-02` · `search-filters.section.ts` | позитивний контроль: `pressSequentially` 3 символи, після кожного панель `isConnected` і `aria-expanded="true"`; `Escape` → панель відсутня, `inputValue` збережено; клік по `body` → відсутня; клік по рядку → відсутня і `waitForResponse(r => r.url().includes('/leads/public') && JSON.parse(r.request().postData()).search === <display>)` (гість → `/leads/public`, `leads-list.component.ts:691`; `filters-search` шле власні debounced-запити фіду, `filters-search.component.ts:160-162`, тому матч по body) | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Набір не закриває панель (позитивний контроль) | AC2 | unit | `istl-search.component.spec.ts` (component) | три `typeKey()` підряд із `pending` → `[data-testid="search-suggestions"]` не null після кожного; Escape / focusout поза хостом / `selectSuggestion` → null (reuse `:836-900`, `:1402-1415`, `:286-308` — наявні, зелені) | `src/app/shared/ui/form/istl-search/**` |
| Recent (MODIFIED) · A typed query with no suggestions shows Recent Searches | AC2 · user — Sergey (Slack DM 2026-10-22): без збігів → Recent (переписує `:1094`) | unit | `istl-search.component.spec.ts` (component; переписує `:1094`) | з історією `openDropdownWith([], 'zzzznonmatch')` → панель не null, `aria-expanded` `'true'`, `querySelectorAll('[data-testid="search-suggestion-item"]').length` 0, `recentEls().length` 1, `textContent` без "Instant Results"; `keydown Enter` (без активного рядка) → `searchClickValues` = `['zzzznonmatch']`, панель null; другий `it`: `keydown ArrowDown` → `aria-activedescendant` = id recent-рядка, `[aria-selected="true"]` рівно 1 (recent), `keydown Enter` → `searchClickValues` = `['Los Angeles County']` | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель | AC2 · user — Sergey (Slack DM 2026-10-22): без збігів → Recent | unit | `istl-search.component.spec.ts` (component) | з історією, панель на "aus" (рядки): `typeKey('ausz')` з `pending`, `pending.next({items: []})` → той самий вузол панелі, `search-suggestion-item` 0, без "Instant Results", `recentEls().length` 1, `aria-expanded` `'true'`; `typeKey('auszz')` з новим `pending` → той самий вузол; `pending.next(rows)` → `optionEls()` з новими текстами, той самий вузол | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель | AC2 · user — Sergey (Slack DM 2026-10-22): без збігів → Recent (у браузері, на хості лід-фіду) | verify·e2e | `UI-LEAD_AUTOCOMPLETE-FLOW-02` (той самий spec, окремий крок після кроку ×) · `search-filters.section.ts` (`recentItems`, `suggestionItems`) | після × (поле порожнє, Recent видимі, `elementHandle` панелі збережено) `typeSlowly('zzzq')`, мок віддає `{ items: [] }` для `q=zzzq` → після кожного натискання панель `isConnected` і той самий вузол, `suggestionItems.count() === 0`, `recentItems.count() ≥ 1`, тексту "Instant Results" немає; `Enter` → панель відсутня, `waitForResponse` `/leads/public` з `search === 'zzzq'` | `src/app/shared/ui/form/istl-search/**` |
| Panel stays open · Порожня відповідь без історії закриває панель один раз | AC2 · own — парний негатив: хост без історії не тримає порожню панель | unit | `istl-search.component.spec.ts` (component) | без `seedRecent`: панель на "aus" (рядки), `typeKey('ausz')` з `pending`, `pending.next({items: []})` → панель null, `aria-expanded` `'false'`, Enter → `searchClickValues` = `['ausz']`; `typeKey('auszz')` з новим `pending` → панель null; `pending.next(rows)` → панель є | `src/app/shared/ui/form/istl-search/**` |
| Recent (MODIFIED) · Clearing the text brings history back | AC2 · user — Sergey (Slack DM 2026-10-22): без збігів → Recent (переписує `:1116`) | unit | `istl-search.component.spec.ts` (component; переписує `:1116`) | з історією `openDropdownWith([], 'zzzznonmatch')` → панель не null, лише "Recent Searches" (вузол збережено); `control.setValue('')` → той самий вузол, лише "Recent Searches", `[aria-selected="true"]` 0 | `src/app/shared/ui/form/istl-search/**` |
| Recent (MODIFIED) · A failed request shows Recent Searches like an empty response | AC2 · user — Sergey (Slack DM 2026-10-22): без збігів → Recent (шлях помилки, переписує `:1328`) | unit | `istl-search.component.spec.ts` (component; переписує `:1328`) | з історією, рядки + ArrowDown; `fail = true`, `control.setValue('boom')` + focus → `search-suggestion-item` 0, `[aria-selected="true"]` 0, панель не null, `textContent` містить "Recent Searches", без "Instant Results"; `fail = false`, `openDropdownWith([row])` → `search-suggestion-item` 1 | `src/app/shared/ui/form/istl-search/**` |
| Host binding · The search box works when bound through formControlName | AC2 · user — Sergey (Slack DM 2026-10-22): без збігів → Recent (переписує `:775-810`, живий сценарій не змінюється) | unit | `istl-search.component.spec.ts:775-810` (component; переписує ассерт `:798-802`) | з історією на `FormGroupHostComponent`: focus → панель є; `items = [row]`, `form.controls.search.setValue('aus')` → "Instant Results" і "Recent Searches"; `items = []`, `setValue('zzz')` → панель є, лише "Recent Searches"; `setValue('')` → панель є, лише "Recent Searches" | `src/app/shared/ui/form/istl-search/**` |
| Recent (MODIFIED) · The Clear button keeps focus and brings history back | AC2 · user — plan gate: × лишає Recent відкритими | unit | `istl-search.component.spec.ts` (component) | з історією і `openDropdownWith(rows, 'aus')`: `clearBtn = querySelector('[aria-label="Clear"]')`, `clearBtn.focus()` (імітує mousedown у Chrome), `clearBtn.click()`, `detectChanges` → `inputEl().value === ''`, `document.activeElement === inputEl()`, панель не null, `recentEls().length` = історія, `textContent` без "Instant Results", `fakeSuggestionsService.calls` без приросту; другий `it`: після Escape (панель закрита) той самий клік → панель з Recent; третій `it`: без історії → панель null, фокус у полі | `src/app/shared/ui/form/istl-search/**` |
| Recent (MODIFIED) · The Clear button keeps focus and brings history back | AC2 · user — plan gate: × лишає Recent відкритими (реальний перенос фокуса на кнопку) | verify·e2e | `UI-LEAD_AUTOCOMPLETE-FLOW-02` (той самий spec, окремий крок після кліку по рядку) · `search-filters.section.ts` (`clearButton`) | після застосування рядка (історія є) `typeSlowly('aus')` (кеш, лічильник без приросту) → `clearButton.click()` → `expect(searchInput).toBeFocused()`, `inputValue === ''`, `suggestionsPanel` видима, `recentItems.count() ≥ 1`, тексту "Instant Results" немає, лічильник `/lead-suggestions` без приросту | `src/app/shared/ui/form/istl-search/**` |
| Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді | AC3 | ★ verify·e2e | `new UI-LEAD_AUTOCOMPLETE-FLOW-03` · `search-filters.section.ts` | лічильник `page.on('request')` для `/lead-suggestions`, ключ — `new URL(url).searchParams.get('q')`: після "aus" → `{aus: 1}`, після "aust" → `{aus: 1, aust: 1}`, Backspace → без змін (жодного нового ключа, `aus` лишається 1); рядки "aus" видимі ≤ 100 мс після keystroke (`performance.now()` у сторінці); для нового тексту "austi": мітка keystroke (`keydown` listener у сторінці) → мітка старту запиту (`route` handler) = t1, мітка `route.fulfill` → `MutationObserver` на появу нових `[role=option]` = t2; ассерт `t1 + t2 ≤ 100` | `src/app/shared/ui/form/istl-search/**`, `src/app/core/services/search-suggestions.service*` |
| Session cache · Повторний запит не йде в мережу | AC3 | unit | `src/app/core/services/search-suggestions.service.spec.ts` (service, новий) | `HttpTestingController.expectOne(req => req.url.includes('/search/lead-suggestions') && req.params.get('q') === 'aus')` один раз; другий subscribe емітить ті самі items синхронно; `expectNone` | `src/app/core/services/search-suggestions.service*` |
| Session cache · Пробіли по краях не створюють окремого запису | AC3 | unit | `search-suggestions.service.spec.ts` (service) | `' aus '` після `'aus'` → `expectNone`, items ті самі; GET несе `q=aus` (trimmed) | `src/app/core/services/search-suggestions.service*` |
| Session cache · Помилка не кешується | AC3 · own — кеш не замерзає на 500 | unit | `search-suggestions.service.spec.ts` (service) | `req.flush('', {status: 500, …})` → повторний виклик → `expectOne` знову | `src/app/core/services/search-suggestions.service*` |
| Session cache · Кеш належить користувачу | AC3 · own — гість → логін без перезавантаження не отримує гостьові рядки (BE contract: `allowedFields` по правах) | unit | `search-suggestions.service.spec.ts` (service; `UserStore` fake `Pick<…, 'user' \| 'isPremiumSubscriber'>` із `signal`) | після `user.set({_id:'u1'})` → `expectOne`; після `user.set(null)` → `expectNone` для "aus"; після `isPremiumSubscriber.set(true)` для `u1` → `expectOne` | `src/app/core/services/search-suggestions.service*` |
| Session cache · Кеш обмежений 50 записами | AC3 · own — памʼять за сесію обмежена | unit | `search-suggestions.service.spec.ts` (service) | 51 різний `q` → повтор `q1` → `expectOne`; повтор `q51` → `expectNone` | `src/app/core/services/search-suggestions.service*` |
| Session cache · Повторне звернення оновлює місце запису в черзі витіснення | AC3 · own — LRU, не FIFO: хіт переставляє запис у кінець Map | unit | `search-suggestions.service.spec.ts` (service) | 50 `q` закешовано; повтор `q1` → `expectNone`; новий `q51` → `expectOne`; повтор `q2` → `expectOne` (витіснено); повтор `q1` → `expectNone` | `src/app/core/services/search-suggestions.service*` |
| Session cache · Ввід без debounce викликає сервіс синхронно | AC3 | unit | `istl-search.component.spec.ts` (component) | одразу після `typeKey('aus')` без `setTimeout`: `fakeSuggestionsService.calls === 1`; `typeKey('aus ')` → лишається 1 | `src/app/shared/ui/form/istl-search/**` |
| Session cache · Фокус не дублює запит, що вже у польоті | AC3 · own — без debounce дубль ішов би в мережу | unit | `istl-search.component.spec.ts` (component) | `control.setValue('aus')` + `pending` → `calls` 1; `focus` → `calls` 1; `pending.next(rows)` → `optionEls().length` = rows | `src/app/shared/ui/form/istl-search/**` |
| Pipeline (MODIFIED) · Immediate, cancelable fetch + A late response for an earlier query never drives the implicit Combined on Enter | AC3 · user — plan gate: переписати `:733` (окремий Subject на другий виклик fake) | unit | `istl-search.component.spec.ts:504-546` (existing, green після кроку 4) + `:733-770` (fresh Subject на другий виклик, крок 13) | `:544` `calls` лишається 2; `:733` `searchClickValues` = `['illinois vacantx']` при окремому Subject на другий виклик, стара `.next()` на першому Subject нічого не рендерить | `src/app/shared/ui/form/istl-search/**` |
| Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій | AC4 | ★ verify·e2e | `new UI-LEAD_AUTOCOMPLETE-FLOW-04` · `search-filters.section.ts` | відразу після появи панелі `evaluate(el => el.getAnimations().map(a => a.effect.getTiming().duration))` = `[≤100]`; `pressSequentially` символа і нова відповідь: панель `getAnimations()` = `[]`, кожен `search-suggestion-item` і кожен `recent-search-item` `getAnimations()` = `[]`, recent-вузли ті самі (`elementHandle` порівняння); Escape → leave ≤ 80 мс; наступний символ + відповідь з рядками → нова панель, рівно одна анімація ≤ 100; клік по `body` → закрита; фокус у поле → панель знову, рівно одна анімація ≤ 100, лічильник `/lead-suggestions` без приросту | `src/app/shared/ui/form/istl-search/**` |
| Panel motion · Згортання recent-рядка лишається тільки на Remove | AC4 · own — paired negative: `animate.leave` recent-рядка не знято | verify·e2e | `UI-LEAD_AUTOCOMPLETE-FLOW-04` (той самий spec, окремий крок) · `search-filters.section.ts` (`recentItems`, Remove-кнопка `getByRole('button', { name: /remove/i })`) | клік Remove → у цього `li` `getAnimations().length === 1` з `duration ≤ 160`, панель і решта рядків `[]` | `src/app/shared/ui/form/istl-search/**` |
| Visual design (MODIFIED) · A capped panel keeps the design chrome | AC4 · own — рамка/тінь/скрол без змін після зняття каскаду і скорочення анімацій | verify·e2e | `UI-LEAD_AUTOCOMPLETE-FLOW-04` (той самий spec, окремий крок у контексті 1366×768) · `search-filters.section.ts` | мок із 12 items + 5 recent у localStorage (ключ хоста) → панель: `scrollHeight > clientHeight`, `window.scrollY === 0`, `getComputedStyle(panel).borderRadius === '12px'`, `boxShadow !== 'none'`, `getAnimations()` рівно одна ≤ 100 на відкритті; перший `search-suggestion-item` `offsetHeight === 56`, перший `recent-search-item` `offsetHeight === 44`; у контексті 1920×1080 з 3 items → `scrollHeight === clientHeight` | `src/app/shared/ui/form/istl-search/**` |
| Panel motion · Перше відкриття (плавність, reduced motion) | AC4 | verify·manual | running app `/leads` @ 1366×768, `playwright-cli -s=ISTL-7856` з `emulateMedia({reducedMotion:'reduce'})`; Figma `57818:17717` як орієнтир (кеш `design.md` відсутній — порівняння з живим спеком) | судження: відкриття читається як коротке плавне, без «стрибка»; під reduced-motion анімацій немає; рамка/тінь/рядки виглядають як до тікета | `src/app/shared/ui/form/istl-search/**` |
| Phone layout · Телефонний вʼюпорт повторює десктопний потік | AC5 — plan amended (user): мобільна версія в браузері (емуляція iPhone WebKit + Pixel Chrome), пристрої — QA на stage (user, 2026-10-22) | ★ verify·e2e | `new UI-LEAD_AUTOCOMPLETE-FLOW-05` · `search-filters.section.ts` (`isMobile`, `devices['Pixel 5']`-подібний контекст 375×667, `hasTouch: true`) | `pressSequentially` посимвольно з ассертами FLOW-01 після кожного натискання + лічильник запитів FLOW-03 за `q` (Backspace без приросту); `suggestionItems.first().tap()` → панель відсутня, `waitForResponse` `/leads/public` з `search === display` (як FLOW-02); знову відкрити (фокус) → `page.tap('body', { position: … поза контролом })` → панель відсутня | `src/app/shared/ui/form/istl-search/**` |
| Pipeline (MODIFIED) · The Search button always searches the typed text | own — `fill` + клік Search без очікування підказок (шлях `buyLeadBySearch`, `leads-feed.page.ts:97-103`; наявні тести його не доводять — червоні на seed) | verify·e2e | `new UI-LEAD_AUTOCOMPLETE-FLOW-06` · `search-filters.section.ts` (`searchInput`, `searchButton`) | `fill('austin')` (один `input`) + одразу клік Search → панель відсутня, `waitForResponse` `/leads/public` з `search === 'austin'`, запит `/lead-suggestions` з `q=austin` було рівно 1 і він не змінив поле | `src/app/shared/ui/form/istl-search/**` |
| Recent · History belongs to one search box + Non-lead-search hosts run without suggestions | own — `istl-select-mobile` лишається без панелі після змін у спільному компоненті | unit | `istl-search.component.spec.ts:1257-1290`, `:1482-1518` (existing, green) | `getSuggestions` не викликано, панелі немає на `suggestionsEnabled=false` | `src/app/shared/ui/form/istl-search/**` |

_Unit-рядки є (component + новий service spec) — Implement пише RED-specs._
