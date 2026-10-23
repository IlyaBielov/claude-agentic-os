## round 1 · 2026-10-21T16:35:16+03:00 · tree 812554ee8799544d121ca62daa26a004e1942dc9 · panel

## Review (panel · 10 dimensions · bundle-based · + CodeRabbit)

CodeRabbit: `READY: coderabbit — 1 findings (0 critical, 0 major, 1 minor or less)`

### 🔴 Blocking (must fix — confirmed by an independent refuter)
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:814` — Reset all, натиснутий одразу з поля з обрізаною межею (без Tab), лишає в полі `0`: blur, який спричинив сам клік по Reset, оновлює `lastUserEditAt`, і `writeValue(null)` від Reset потрапляє у 200-мс вікно луни → У r3 `lastUserEditAt` у `onBlur` (рядок 564) перенесено ПІСЛЯ перевірки dirty. Це виправляє лише варіант зі сценарію, де Min спершу блюриться через Tab, а клік по Reset блюрить нечіпане поле Max. Якщо ж користувач набирає Min `-5` (поле переписується на `0`, `boundShown.min = true`) і одразу клацає Reset all filters, `mousedown` блюрить саме dirty-поле Min. `onBlur` ставить `lastUserEditAt = Date.now()`, а `finalize` → `writeFields(…, 'min')` знову малює `0`. Подія `click`, а з нею `resetAll()` → `updateForm()` → `form.reset` → `writeValue(null)` (filters-more.component.ts:618-662), приходить через типові ~50-150 мс між mousedown і click, тобто всередині `ECHO_WINDOW_MS = 200`. `writeValue` скидає лише `cleared`, а `boundShown.min` лишається true. Тому `parked('min', null)` у рядку 823 повертає `echo ? this.boundShown.min : false` = true, і поле після Reset показує `0` замість плейсхолдера. Повторний `updateForm` з ефекту після `clearDraftFilters()` приходить ще швидше і теж влучає у вікно. Часова евристика не відрізняє луну власного коміту від Reset, якщо Reset приходить одразу за blur-комітом. Саме це і є заявлена мета r3 («Reset right after a clamped bound blanks it»). Спек покриває лише Tab-варіант зі штучним зсувом `Date.now` на +500 мс (spec:724-760). Те саме станеться з будь-яким автоматизованим кліком (Playwright), швидшим за 200 мс після Tab. → **failing input:** Years of ownership, інший фільтр модалки вибрано (Reset увімкнений): клік у поле Min, набрати `-5` (поле показує `0`), потім, не натискаючи Tab, одразу клацнути Reset all filters (mousedown→click < 200 мс). Очікується: поле Min порожнє з плейсхолдером `Min years`. Фактично: поле Min показує `0`. → **fix:** Не визначати луну за часом. Наприклад, після коміту ставити прапорець `awaitingEcho = true` і знімати його в `setTimeout(0)` / `afterNextRender`: луна store→form приходить у тій самій macrotask, що й коміт, а `click` по Reset — окрема macrotask після `mousedown`/blur. У `writeFields` замінити `echo` на цей прапорець. Альтернатива: дати батькові явний скид, щоб `resetAll()` безумовно обнуляв `boundShown`. Додати спек: Min `-5` → blur → `writeValue(null)` через 50 мс → поле порожнє. _[correctness]_

### 🟡 Non-blocking (optional — recorded, fixed only if the gate picks it; NOT adversarially refuted)
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:482` — Новий onFocus вставлено під чужий коментар: «Deliberately does NOT touch minText» тепер висить над onFocus, а onMinInput лишився без свого коментаря → Коментар про те, що метод не чіпає minText, написаний для onMinInput. Після вставки він стоїть над onFocus (рядки 482-486), а той якраз пише minText/maxText.set('') (рядок 493). Коментар тепер суперечить коду, хоча він має пояснювати WHY (angular-conventions.md, коментарі). Це оманливий коментар у зміні. → **fix:** Перенести блок «Deliberately does NOT touch minText…» назад над onMinInput (рядок 496). Над onFocus лишити тільки один короткий рядок про причину: порожнє поле не дописується до показаної межі («0»+«2»+«5» = «025»). _[rules-conformance]_
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:532` — Коментар переказує історію баг-репорту («QA reported as clears instead of clamping») замість пояснення WHY → angular-conventions.md вимагає один короткий рядок WHY і забороняє відсилання до тікетів та історії. Кілька нових багаторядкових блоків теж розповідають про те, що було раніше. Це коментар «що було», а не причина рішення. Коментар `cleared` на рядках 246-249 у три рядки теж можна скоротити. → **fix:** Лишити суть: значення, прив'язане до межі, стає null, тому без явного показу поле б очистилося посеред набору. Без «QA reported». _[rules-conformance]_
- `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts:767` — Сценарій «Клік у поле очищує показану межу» перевіряє focus лише для Min; гілка Max у onFocus('max') не покрита. → У всіх тестах цього блоку (рядки 770-821) викликається тільки focus(ownedMin) / focus(yearMin). Компонент має симетричну гілку для Max, наприклад Year built Max 1850 затискається до показаного 1900 (тест на рядку 399). Якщо видалити обробку (focus)=onFocus('max') у html або гілку 'max' у onFocus, жоден spec не впаде. Це порушує regression contract для половини заявленої поведінки «focus clears a shown bound». → **failing input:** Year built: набрати Max 1850, blur (поле показує 1900), потім focus на Max. Очікування: поле порожнє, ручка на 1. Такого spec немає. → **fix:** Додати it у describe('Scenario: Клік у поле очищує показану межу'): mountYear, typeKeys(yearMax,'1850'), blur, focus(yearMax), далі expect(el(yearMax).value).toBe('') і handleNow(yearMaxHandle) дорівнює '1'. _[spec-quality]_
- `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts:898` — Тип-на-стелі для Years of ownership (Max рівно 50) більше не покритий після переписування тесту. → У зміненому тесті прибрано асерт «typed Max 50 → onChange(null)» на owned_years. Лишились Max 40/45 (всередині останнього відра), Max 99 (вище стелі) і Year built Max 2010 разом із Min 1950. Значення рівно на стелі без Min на закритій шкалі owned_years тепер ніхто не перевіряє. Це та сама межа, яку правило QA назвало «exactly as a typed Max on the ceiling itself». → **failing input:** Years of ownership: набрати Max 50 без Min, blur. Очікування: onChange(null), поле порожнє, ручка на 8. → **fix:** Додати Max 50 alone → toHaveBeenLastCalledWith(null), порожнє поле, handleNow(ownedMaxHandle) дорівнює '8', наприклад як ще один рядок у it.each разом з 40/45/99. _[spec-quality]_
- `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts:556` — Спільні константи й хелпери (OWNED, yearMin, yearMax, yearMaxHandle, focus, handleNow) оголошені на рядках 556-593, нижче за describe, які їх використовують (рядки 342-419). → Працює лише тому, що виконання it/beforeEach відбувається після збору describe. Для читача це пастка TDZ: константи, що стоять нижче за використання, ламають лінійне читання spec. До того ж локальний хелпер focus затіняє глобальну window.focus. → **fix:** Перенести блок констант і хелперів нагору, до першого describe, поруч з el/type/blur. Перейменувати focus на focusField. _[spec-quality]_
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.spec.ts:6` — Застарілий RED-скафолд: loose = utils as unknown as {...} і setPlannedInput у component.spec лишилися, хоча всі символи вже існують. → Це unsound-cast за typescript.md (`as unknown as`). Він відключає перевірку сигнатур: якщо withOpenEdges, snapBucketRange або formatBucketRangeLabel змінять сигнатуру, spec не перестане компілюватися, а впаде у рантаймі або пройде. Новий блок r3 (рядки 156-180) вже викликає utils.* напряму з типами, тож стиль у файлі суперечливий. Те саме в component.spec.ts:49-55: setPlannedInput проковтує помилку setInput через порожній catch, тож якщо вхід tickLabels/labelGrouping зникне, тести mountYear тихо змінять поведінку. → **fix:** Замінити loose.* на utils.* з реальними типами. У component.spec прибрати setPlannedInput і викликати fixture.componentRef.setInput напряму. _[spec-quality]_
- `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts:724` — Reset-сценарій перевіряє writeValue(null) безпосередньо і залежить від Date.now та константи вікна ECHO_WINDOW_MS (200 мс), а не від реального кліку на Reset. → Тест коректний у регресійному сенсі: стара поведінка, коли blur без редагування оновлював lastUserEditAt, дала б echo і лишила 0, тож тест впав би. Але він прив'язаний до внутрішнього механізму (час через mock Date.now, +500 мс і +1 мс) і чорним ящиком є лише частково. Реальний шлях Reset (кліок → blur → parent patchValue → writeValue) не проганяється, а контракт поза таймером (blur не є редагуванням) не зафіксований окремою перевіркою. → **fix:** Не обов'язково. Можна додати інтеграційний прогін через host з FormControl: реальний control.reset() одразу після blur і asserts на DOM. _[spec-quality]_
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.spec.ts:154` — До замороженого спека після freeze додано 3 тести (bucketSpanOfRange з max на стелі шкали), які не проходили red. → Це ADDED після freeze, тож червоний прогін їх не бачив. Вони покривають нове правило r3 (Max на стелі означає відсутність верхньої межі) і нічого не послаблюють. _[spec-tamper]_
- `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts:910` — Позначені TAMPERED перезаписані твердження (Max 2005 сам, Max 45 на Years of ownership, swap 2005/1975) виправдані зміною контракту r3, а не послабленням. → Старий очікуваний результат (звуження до 2000-2010 без відкритого відра) суперечить новому правилу QA, закріпленому в scenarios.md (рядки 37-38, 60). Нові твердження суворіші: onChange(null), порожнє поле Max і handle на відкритому краї. Тест swap перенесено в describe на рядку 910 з очікуванням Min 1970 / Max порожній і емісією через 2010-2025, тож покриття збережене. Заміна Scenario-заголовка на український відповідає тексту сценаріїв. Скіпів немає. _[spec-tamper]_
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:564` — Reset all filters не очищує обрізану межу, якщо користувач клацає Reset одразу з поля з `-5`, без Tab, хоча MODIFIED-вимога каже «Reset SHALL blank every range field, including a side that showed its clamped bound a moment before» → Крок 3 плану закриває тільки варіант, коли blur іде з НЕредагованого поля (Tab у Max, далі Reset). Якщо фокус лишається в Min, де набрано `-5`, `acceptTyped` уже показав там `0` (boundShown.min = true, :537). Mousedown по Reset спричиняє blur редагованого поля. `onBlur` бачить minDirty і ставить `lastUserEditAt = Date.now()` (:564). Далі `finalize(null, null, 'min')` → `writeFields` з boundDisplay 'min' знову ставить boundShown.min = true (:822). Click спрацьовує на mouseup, зазвичай через 50–150 мс, а це в межах ECHO_WINDOW_MS = 200. Тоді `resetAll` → `writeValue(null)` → `writeFields(null, null, null)`: echo = true, тож `parked` повертає boundShown.min = true (:823), і в полі лишається `0`. Сценарій «Reset одразу після обрізаної межі» і його unit-спека (:724-765) покривають лише шлях із Tab, тому цей варіант із тексту вимоги ніщо не стереже. Після цього поле знову показує `0`, і набір `2`, `5` дає `02`/`025`, тобто той самий симптом QA. Критерій AC3 сам по собі виконано на шляхах, які назвав QA, тому це не blocking. → **failing input:** /leads → All filters → тикнути Occupied → Owner Occupied (Reset увімкнений) → клік у Years of ownership Min → набрати -5 (поле показує 0) → НЕ натискати Tab, одразу клацнути Reset all filters → у полі Min лишається 0 замість плейсхолдера Min years → **fix:** Розрізнити blur-коміт і зовнішній reset не лише за часом. Варіант: у writeValue(null), коли контрол уже null і span не змінюється, все одно скидати boundShown, якщо значення прийшло не з власного onChange (прапорець «очікую echo», який ставить commitBucketSpan і знімає перший writeValue). Або хоча б додати unit-рядок: dirty blur на T і writeValue(null) на T+100 після нього → `''`, і погодити очікування з людиною. _[requirements]_
- `src/app/modules/search-filters/utils/search-filters.utils.ts:47` — CodeRabbit (minor): Raw-chip open edges are hardcoded and can drift from the slider. → The slider marks open edges by position. `withOpenEdges` in `filters-more.component.ts` tags the first and last enum entry. The raw-chip path matches only the literal tokens `'1800-1900'` and `'2010-2025'`. The upper bucket names a calendar year, so the backend can change it, for example to `'2010-2026'`. After such a change, the slider chip reads `Year built: 2010+`. The same selection from a saved filter or deep link then reads `Year built: 2010 - 2026`. Both paths should produce the same label, and the component comment requires this. Match the open edges by their outer boundary, not by the exact token. → **fix:** -      openEdges: { start: '1800-1900', end: '2010-2025' },
+      // Matched on the outer boundary only, so a backend bump of the last year keeps the open edge.
+      openEdges: { start: /^\s*[\d.]+\s*-\s*1900\s*$/, end: /^\s*2010\s*-\s*[\d.]+\s*$/ }, _[coderabbit]_

### Dimensions clean
- rxjs-signals, security, a11y, ui-parity, spec-delta


## round 2 · 2026-10-21T17:42:19+03:00 · tree ec59fffac33a2aedcc9e73b66e53817448b00a98 · reviewer

## Review (fix-delta · one reviewer · delta 812554ee8 → ec59fffac)

### Repro re-check
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:814` — fixed для кліку з утриманням ≥50 мс (рев'юер простежив mousedown → blur-коміт → луна в тому ж таску → таймер → click → `writeValue(null)` → `''`); браузер (verify r2) показав, що короткий клік (≤30 мс, тап тачпада) лишає `0` → FAILED-рядок verify.

### 🔴 Blocking
- Немає від рев'юера; раунд FAIL через FAILED-рядок verify «Reset одразу після обрізаної межі».

### 🟡 Non-blocking
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:259` — фікс тримається на тому, що таймер `setTimeout(0)` спрацює раніше за таск click; на короткому кліку це не так → підтверджено браузером, іде у fix-list round 3.
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:262` — `setTimeout` у зоні: зайвий `appRef.tick` на кожен input / крок повзунка → `NgZone.runOutsideAngular`.

### 🟣 Pre-existing
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:836` — після Tab з показаним `0` зміна іншого фільтра модалки гасить `0`; так було й до раунду, не чіпаємо.

## round 3 · 2026-10-21T17:57:11+03:00 · tree 48ffba1a87da94fa0f76d0cea367b961c74ed380 · reviewer

## Review (fix-delta · one reviewer · delta ec59fffac → 48ffba1a8)

### Repro re-check
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:261` — still failing: Blink виконує задачі вводу (mouseup/click) раніше за posted message, тож `awaitingEcho` ще `true`, коли приходить `writeValue(null)` від Reset; браузер підтвердив (delay 0/5/10 мс → 0/5 ок, 30 мс → 1/5, 80 мс → 5/5; Lot size теж падає).

### 🔴 Blocking
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:261` — луну власного коміту знову відрізняють від Reset за порядком задач, а не за джерелом; короткий клік/тап Reset лишає `0` → fix: див. fix-list round 4.

### 🟡 Non-blocking
- `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts:762` — спек перевіряє FIFO двох MessageChannel у jsdom, а не «ввід випереджає posted message».

## round 4 · 2026-10-21T18:27:51+03:00 · tree 914040e846842d76654e24b5e6cd08b0ac8efb0e · reviewer

## Review (fix-delta · one reviewer · delta 48ffba1a8 → 914040e84)

### Repro re-check
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:632` — fixed: Reset → `clearShownBounds()` не залежить від таймерів; браузер: delay 0/10/80 → 5/5 кожен, Lot size і Year built ок.

### 🔴 Blocking
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:819` — `parked()` тепер завжди тримає показану межу: будь-яке зовнішнє `writeValue(null)`, крім Reset (Clear all / x чіпа / збережений фільтр / AI search / зміна URL — усе поза модалкою, а модалка не розмонтовується), лишає застарілий `0`; браузер підтвердив: `-5`+Tab → Show results → відкрити модалку знову → Min `0`, хоча в URL `owned_years` нема.

### 🟡 Non-blocking
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:252` — `clearShownBounds()` гасить обидва поля незалежно від значення контролу (безпечно лише після reset).
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:252` — не скидає `minDirty`/`maxDirty` (було й раніше).
- `src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts` — guard «keep showing 0 after the commit echo» дублює перший тест.

## round 5 · 2026-10-21T18:55:11+03:00 · tree 18c845ad048410b7ec6a6c2ce017d9043460dd5f · reviewer

## Review (fix-delta · one reviewer · delta 914040e84 → 18c845ad0)

### Repro re-check
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:819` — fixed: відкриття модалки гасить лише показану межу (`blankSide`), справжнє значення (Min `10`) лишається; Reset коротким кліком (round 4) тримається; `0` після Tab у відкритій модалці лишається (AC3). Браузер підтвердив усі три.

### 🔴 Blocking
- Немає.

### 🟡 Non-blocking
- `src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts:821` — новий блок покриває лише Clear all при закритій модалці; повторне відкриття після Show results і Lot size окремо не перевірені.
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:299` — dismiss без Show results лишає draft; показаний `0` гасне, модель не змінюється; явного сценарію нема.
- e2e: Reset без Tab (`clearShownBounds()` у Reset, `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:644`) не ловить жоден e2e-тест — FILTER-09 іде Tab-first з утриманням 250 мс; тримається на unit-спеку filters-more і ручній перевірці.

### 🟣 Pre-existing
- URL `owned_years=10-19;…` → Min `20`: `10-19` не бакет, невідомі значення відкидаються (як на origin/main).

### Settled at gate (agent)
- 🔵 spec-tamper: PROVES-DEPENDENCY filters-range.component.spec.ts (переписаний блок Reset) і BENIGN filters-more.component.spec.ts → accepted.
- 🔵 UI-LEADFEED-FILTER-05 — flake (повний прогін ✘ на 6/7 кроках ручки, окремо ✓, вручну 2/2 ✓), не регресія раунду.
- 🔵 known-red: UI-LEADFEED-FLOW-03/-04 (оплата, не цього тікета) — settled by memory (failing payment e2e → known-red).
