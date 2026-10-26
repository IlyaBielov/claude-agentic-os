## round 1 · 2026-10-22T09:18:37.121Z · tree 239244178ae978383f69b99b800feefe96184d42
<!-- opened by ac-ledger.sh: drive 11 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Panel stays open · Набір над відкритою панеллю не перемонтовує її — PASS (e2e: UI-LEAD_AUTOCOMPLETE-FLOW-01); вручну: /leads (wholesaler, мок lead-suggestions із затримкою 300 мс); "aus" → тег на вузол панелі, далі посимвольно "t","i","n" — після кожного той самий вузол, aria-expanded=true, ті самі 3 рядки "aus", getAnimations()=0, `--enter` немає; після відповіді рядки замінились на місці ("austin")
- [x] Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають — PASS (e2e: UI-LEAD_AUTOCOMPLETE-FLOW-02); вручну: після набору панель відкрита; Escape → панель закрита, текст "austin" лишився; дописаний символ → відкрита; клік поза → закрита (aria-expanded=false); refocus → відкрита; клік по рядку → панель закрита, POST /leads несе search="Austin"
- [x] Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель — PASS (e2e: UI-LEAD_AUTOCOMPLETE-FLOW-02); вручну: "aus" (рядки+Recent) → "ausz" (items:[]) той самий вузол, 0 рядків, заголовок лише Recent Searches, aria-expanded=true → "auszz" у польоті той самий вузол, Recent видимі → відповідь: Instant Results + Recent, той самий вузол
- [x] Recent (MODIFIED) · The Clear button keeps focus and brings history back — PASS (e2e: UI-LEAD_AUTOCOMPLETE-FLOW-02); вручну: клік Clear (aria-label) при відкритій панелі і після Escape → value="", фокус у полі, панель лише Recent Searches (без Instant Results), нових запитів lead-suggestions 0; після Clear all (історії немає) → value="", фокус у полі, панелі немає
- [x] Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді — PASS (e2e: UI-LEAD_AUTOCOMPLETE-FLOW-03); вручну: "rav"→"e" (по 1 запиту на r, ra, rav, rave), Backspace → рядки "rav" за 0.2 мс (rAF), третього запиту q=rav немає (лічильник 1); новий символ: keydown→початок запиту 1.1 мс, response→рядки ≈10 мс (keyToRows 310 мс при мок-затримці 300) — сума ≪ 100 мс
- [x] Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій — PASS (e2e: UI-LEAD_AUTOCOMPLETE-FLOW-04); вручну: перше відкриття — рівно 1 анімація suggestions-enter, duration 100; після Escape+символ — remount з 1 анімацією 100; після кліка поза і refocus — remount з 1 анімацією 100, запитів 0 (кеш); оновлення рядків: panel і всі item getAnimations()=0 (8 вибірок за 480 мс), recent-вузли ті самі
- [x] Panel motion · Згортання recent-рядка лишається тільки на Remove — PASS (e2e: UI-LEAD_AUTOCOMPLETE-FLOW-04); вручну: при 3 recent-рядках клік Remove → animationstart рівно один `recent-row-leave` на рядку (решта події — skeleton фіда, не панель); панель і інші рядки без анімацій; рядків 3→2
- [x] Visual design (MODIFIED) · A capped panel keeps the design chrome — PASS (by hand; частина рамки/скролу також в e2e: UI-LEAD_AUTOCOMPLETE-FLOW-04) (judgment, без Figma-PNG у design.md — вузол 57818:17717 не порівнювався): 1366x768, 14 рядків + 5 recent → панель 281 px, scrollHeight 501 > clientHeight 279, overflow-y auto, border-radius 12px, border 1px rgb(226,228,233), shadow `0 8px 32px rgba(10,13,20,.09)`, рядок підказки 56 px, recent 44 px, ellipsis задано; 1920x1080 (3 рядки+5 recent) scrollHeight=clientHeight=501, скролу немає; headless-скролбар overlay, тож «скролбар усередині рамки» оглянуто лише скріншотом (/tmp/.../scratchpad/cap1366*.png); enter — одна анімація 100 мс (див. Panel motion)
- [x] Panel motion · Перше відкриття (плавність, reduced motion) — PASS: з emulateMedia reducedMotion=reduce панель монтується (порожній фокус, після набору, після Escape+символ) без жодної анімації (getAnimations()=[] на mount); плавність відкриття без reduce — 1 анімація 100 мс (інший рядок), візуальна плавність оцінена лише за таймінгом, не оком
- [x] Phone layout · Телефонний вʼюпорт повторює десктопний потік — PASS (viewport 375x667 без hasTouch — клік замість тапу): "aus"→"t"→Backspace: панель той самий вузол після кожного кроку, запити a/au/aus/aust по 1, Backspace → рядки "aus" за 0.2 мс без нового запиту; клік по рядку → панель закрита, value="S1", feed POST /leads/all 200; повторне відкриття + клік поза контролом → панель закрита
- [x] Pipeline (MODIFIED) · The Search button always searches the typed text — PASS (e2e: UI-LEAD_AUTOCOMPLETE-FLOW-06); вручну: відкрита панель з Combined-рядком, активного рядка немає (aria-activedescendant null), клік кнопки Search → POST фіда з search="aus" (не Combined display), поле лишилось "aus"
### Console / network
- чисто щодо фічі: помилки лише шум середовища (404 api.dev.is2l.net/ і /settings/slug/custom_html_banner_active, favicon-test.png на :4200, ipwhois 403, Optibase/«Snippet included twice»); lead-suggestions запити — 200 (мок), feed POST /leads/all 200
- автентифікація: токен wholesaler з збереженого стану :4207 перенесено на origin :4206 (state-save-файл `.claude/browser/.state/localhost-4206/wholesaler.json`); гість на /leads редіректить на /auth/signup (не 'works for guests')
- recent-історія у цьому UI не в localStorage (зберігається в сторінковому сторі); частина історії залишилась у сесії браузера
- Enter одразу після набору при миттєвій відповіді застосовує Combined (очікувано); це не дефект
- A11y: клавіатурний потік Enter/Escape/Clear працював; повний a11y-прохід (focus ring, aria-live) не робився — лише aria-expanded/aria-activedescendant
### e2e suite
- own: 6 passed / 0 failed · red: none (UI-LEAD_AUTOCOMPLETE-FLOW-01…06, `tests/ISTL/UI/LeadFeed page/search-suggestions-instant.spec.ts`; FLOW-05 перезапущено один раз після виправлення мобільного шляху логіну — `LoginPage(page, true)`)
- planned: 0 passed / 1 failed · UI-HOMEPAGE-READ-01: не регрес цього diff — тест шукає `app-leads-list app-guarantee-bonner>div`, але `<app-guarantee-bonner>` не використовується в жодному шаблоні ні на цьому дереві, ні на origin/main (`git grep` порожній); diff ISTL-7856 не чіпає банер
- known-red: UI-HOMEPAGE-READ-01 — stale-awaiting-heal — банер «21 Days Guarantee» (`app-guarantee-bonner`) вже не рендериться на home у main; Page Object `leads-list.section.ts:15` застарілий, не цього тікета. Також checkout-payment-error.spec.ts — env: ENV-SKIP (вікно публікації закрите до 14:00 Kyiv)
- authored: +6 tests in e2e-tests (UI-LEAD_AUTOCOMPLETE-FLOW-01…06 → `tests/ISTL/UI/LeadFeed page/search-suggestions-instant.spec.ts`) · map: `Documentation/subsystems/ui-leadfeed.md` (last_touched, boundary_paths, Gotcha) · PO: `pages/shared-sections/leads-list/search-filters.section.ts` (локатори за data-testid + page-side проби). Відхилення від плану: замість `@unauth` усі тести `@user` — гість на /leads редіректить на /auth/signup (виявлено вручну); DOMAIN `LEAD_AUTOCOMPLETE` і група `FLOW` вже є в test-id-registry — реєстр не змінювався
- не автоматизовано: візуальна відповідність Figma (немає PNG), скролбар «усередині рамки» (headless overlay), плавність на око
- lint-fix після зауваження: Page Object переписано без DOM-типів (локальні `PageElement`/`PageGlobals`, page-side стан `probe_state`/`mounts_state`/`starts_state`); `e2e.sh lint ISTL-7856` → PASS (tsc + eslint + test ids; 1 warning у `slack-notifier.ts` — чужий файл). `e2e.sh run own --key ISTL-7856` після правки: 8 passed / 1 failed — 6/6 UI-LEAD_AUTOCOMPLETE-FLOW-01…06 + UI-LEADFEED-FLOW-01/02 зелені; червоний лише UI-HOMEPAGE-READ-01 (той самий known-red, банер `app-guarantee-bonner`; потрапляє в `own`, бо спільний Page Object `leads-list` зачеплено)
- changed: none
- red-proof: не виконувався (final-eligible: no — попереду fix-раунд)
### Verdict: PASS (11/11 criteria tested, own e2e 6/6; planned UI-HOMEPAGE-READ-01 red = known-red, not this ticket)

## round 2 · 2026-10-22T10:12:20.216Z · tree d92a85d9ac73a72a2e23f354433910b266ec9f06
<!-- opened by ac-ledger.sh: drive 11 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Panel stays open · Набір над відкритою панеллю не перемонтовує її — PASS: ті самі кроки/значення, що в раунді 1 (мок 300 мс): після "t","i","n" той самий вузол, aria-expanded=true, ті самі рядки "aus", getAnimations()=0, `--enter` немає; потім рядки замінено на місці
- [x] Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають — PASS: Escape → закрита, текст "austin" лишився; символ → відкрита; клік поза → закрита; refocus → відкрита; клік по рядку → закрита, POST /leads search="Austin"
- [x] Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель — PASS: "aus"→"ausz"(порожня)→"auszz": той самий вузол, 0 рядків, лише Recent Searches, aria-expanded=true; відповідь — Instant Results + Recent на місці
- [x] Recent (MODIFIED) · The Clear button keeps focus and brings history back — PASS: Clear при відкритій панелі і після Escape → value="", фокус у полі, лише Recent Searches, 0 нових запитів; після Clear all → value="", фокус у полі, панелі немає
- [x] Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді — PASS: "rav"→"e": по 1 запиту; Backspace → рядки "rav" за 0.1 мс, запиту q=rav повторно немає; новий символ: keydown→запит 1.3 мс, відповідь→рядки ≈18 мс (318.6 при мок-затримці 300)
- [x] Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій — PASS: перше відкриття — 1 анімація suggestions-enter 100 мс; після Escape+символ і після blur+refocus — remount з 1 анімацією 100 мс (refocus без запиту); оновлення рядків: panel і всі рядки getAnimations()=0, recent-вузли ті самі
- [x] Panel motion · Згортання recent-рядка лишається тільки на Remove — PASS: при 3 recent клік Remove → рівно один animationstart `recent-row-leave`; панель і решта рядків без анімацій; 3→2
- [x] Visual design (MODIFIED) · A capped panel keeps the design chrome — PASS (judgment, без Figma-PNG): 1366x768 панель 281 px, 14 рядків + 5 recent, overflow-y auto, radius 12px, border 1px rgb(226,228,233), shadow 0 8px 32px rgba(10,13,20,.09), рядок 56 px, recent 44 px; 1920x1080 scrollHeight=clientHeight (скролу немає); скролбар у headless overlay — лише за метриками
- [x] Panel motion · Перше відкриття (плавність, reduced motion) — PASS: reducedMotion=reduce → панель монтується (порожній фокус, після набору, після Escape+символ) без анімацій
- [x] Phone layout · Телефонний вʼюпорт повторює десктопний потік — PASS (375x667 без hasTouch, клік замість тапу): "aus"→"t"→Backspace: той самий вузол панелі, запити a/au/aus/aust по 1, Backspace → рядки "aus" за 0.1 мс без запиту; клік по рядку → закрита, value="S1", feed POST; reopen + клік поза → закрита
- [x] Pipeline (MODIFIED) · The Search button always searches the typed text — PASS: відкрита панель з Combined, активного рядка немає → клік Search → POST фіда search="aus", не Combined
- [x] [extra] Пізня відповідь не відкриває панель знову після закриття (Escape / blur / вихід Tab-ом) — PASS: мок: запит q=…x (порожній), Backspace → новий q із затримкою 700 мс, закриття до відповіді; Escape → панель закрита і через 1.5 с лишилась закритою (rows 0); клік поза контролом → так само закрита; Tab з поля лише переносить фокус на Clear/Clear all/Remove/Search усередині контролу — панель по задуму лишається відкритою (після відповіді показує 2 рядки, фокус у контролі); Tab, що виводить фокус за межі контролу (на `All leads`) → панель закрита і через 1.5 с лишилась закритою
- [x] [extra] Без історії: порожня відповідь → Enter → новий символ показує Recent — PASS: після Clear all історії немає; "zzz" (порожня відповідь) — панелі немає; Enter → пошук "zzz" записано; дописано "q" (порожня відповідь) → панель відкрита, aria-expanded=true, 0 рядків підказок, Recent: ["zzz"]
- [x] [extra] Enter застосовує лише рядки для поточного тексту — PASS: "zz" після Backspace з уже закешованою відповіддю → Enter застосував Combined "Zed" (рядки для поточного тексту, кеш); для незакешованого "tab"/"esc" Enter не перевірявся окремо (покрито unit-спеками) — спостереження, не критерій
### Console / network
- чисто щодо фічі (шум середовища ті ж: 404 api.dev.is2l.net/, favicon-test.png на :4200, ipwhois 403, Optibase); токен wholesaler той самий state-файл :4206
- спостереження: Tab з поля не закриває панель, бо фокус іде на кнопки всередині контролу (Clear → Clear all → Remove → Search); закриває лише вихід за межі контролу — відповідає «втрата фокуса з контролу», не дефект
### e2e suite
- own: 8 passed / 0 failed (UI-LEAD_AUTOCOMPLETE-FLOW-01…06 + UI-LEADFEED-FLOW-01/02) · red: none — `e2e.sh run ticket` на дереві d92a85d9…, UI-HOMEPAGE-READ-01 виключено як known-red
- planned: 0 passed / 0 failed (UI-HOMEPAGE-READ-01 пропущено як known-red)
- known-red: UI-HOMEPAGE-READ-01 — stale-awaiting-heal — банер `app-guarantee-bonner` не рендериться на home у main (не цього тікета); checkout-payment-error.spec.ts — env (вікно публікації)
- authored: нічого нового (author: no) — тести з раунду 1 зелені на цьому дереві
- changed: none
- red-proof: не виконувався (final-eligible: no)
- відомий залишок для наступного фіксу: `closedByEmptyResponse` не скидається після застосованого пошуку (після `zzz` (порожня) → Enter видалення тексту не показує Recent до відповіді/refocus) — е2е-тестами не покрито
### Verdict: PASS (11/11 criteria + 3 extra by hand; own e2e 8/8 green on d92a85d9…)

## round 3 · 2026-10-22T10:24:19.557Z · tree 0cfdc6cd3e540a49dde237ddb05279c3a6e8a03f
<!-- opened by ac-ledger.sh: drive 11 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Panel stays open · Набір над відкритою панеллю не перемонтовує її — PASS: мок 300 мс; після "t","i","n" той самий вузол, aria-expanded=true, ті самі рядки, getAnimations()=0, без `--enter`; e2e FLOW-01 зелений на цьому дереві
- [x] Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають — PASS: Escape → закрита, текст лишився; символ → відкрита; клік поза → закрита; refocus → відкрита; клік по рядку → закрита, POST /leads search="Austin"; e2e FLOW-02 зелений
- [x] Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель — PASS: "aus"→"ausz"(порожня)→"auszz": той самий вузол, 0 рядків, лише Recent, aria-expanded=true; потім рядки на місці
- [x] Recent (MODIFIED) · The Clear button keeps focus and brings history back — PASS: Clear (відкрита / після Escape) → value="", фокус у полі, лише Recent, 0 запитів; без історії → фокус у полі, панелі немає
- [x] Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді — PASS: Backspace → рядки за 0.1 мс без повторного запиту (q=rav лишився 1); keydown→запит 1.3 мс, відповідь→рядки ≈18 мс; e2e FLOW-03 зелений
- [x] Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій — PASS: перше відкриття і remount (після Escape, після blur+refocus без запиту) — 1 анімація suggestions-enter 100 мс; оновлення — 0 анімацій на панелі й рядках; e2e FLOW-04 зелений
- [x] Panel motion · Згортання recent-рядка лишається тільки на Remove — PASS: клік Remove → рівно один `recent-row-leave`, решта без анімацій; e2e FLOW-04
- [x] Visual design (MODIFIED) · A capped panel keeps the design chrome — PASS (judgment, без Figma-PNG): 1366x768 панель 281 px, radius 12px, рядок 56 px; 1920x1080 503 px без скролу; e2e FLOW-04 перевіряє radius/scroll/56 px
- [x] Panel motion · Перше відкриття (плавність, reduced motion) — PASS: reducedMotion=reduce → панель монтується без анімацій (така сама перевірка, як у раундах 1–2, повторена на цьому дереві)
- [x] Phone layout · Телефонний вʼюпорт повторює десктопний потік — PASS (375x667, клік замість тапу вручну; e2e FLOW-05 з hasTouch+tap зелений): той самий вузол, запити по 1, Backspace без запиту, клік по рядку закриває, клік поза закриває
- [x] Pipeline (MODIFIED) · The Search button always searches the typed text — PASS: клік Search при відкритій панелі з Combined → POST search="aus"; e2e FLOW-06 зелений
- [x] [extra] Спорожнене поле з історією відкриває Recent одразу навіть після порожньої відповіді — PASS: Clear all (історії немає), "zzz" (порожня відповідь) → панелі немає; Enter → історія ["zzz"]; Ctrl+A + Delete → панель відкрита одразу (0 мс і через 500 мс), aria-expanded=true, лише `Recent Searches` з ["zzz"], фокус у полі
### Console / network
- чисто щодо фічі (той самий шум середовища: 404 api.dev.is2l.net/, favicon-test.png на :4200, ipwhois 403, Optibase)
### e2e suite
- own: 8 passed / 0 failed (UI-LEAD_AUTOCOMPLETE-FLOW-01…06 + UI-LEADFEED-FLOW-01/02) · red: none — `e2e.sh run ticket` на дереві 0cfdc6cd3…, UI-HOMEPAGE-READ-01 виключено як known-red
- planned: 0 passed / 0 failed (UI-HOMEPAGE-READ-01 пропущено як known-red)
- known-red: UI-HOMEPAGE-READ-01 — stale-awaiting-heal — банер `app-guarantee-bonner` не рендериться на home у main (не цього тікета); checkout-payment-error.spec.ts — env (вікно публікації)
- authored: нічого нового (author: no) · changed: none
- red-proof: UI-LEAD_AUTOCOMPLETE-FLOW-01 ✓ (у `onInput` гілку відкриття панелі замінено на `panelOpen.set(false)` — тест став RED «Rows for "aus" should be shown»; після відновлення файл побайтово ідентичний, tree_id до і після = 0cfdc6cd3e540a49dde237ddb05279c3a6e8a03f, FLOW-01 знову зелений; перша спроба з додатковим `panelOpen.set(false)` перед наявним відкриттям нічого не ламала — його скасовано одразу)
### Verdict: PASS (11/11 criteria + 1 extra; own e2e 8/8 green, red-proof FLOW-01 ✓)

## round 4 · 2026-10-22T10:45:48.129Z · tree 5eb3cdd094efc31db508842cb916543844d0b2e4
<!-- opened by ac-ledger.sh: drive 11 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Panel stays open · Набір над відкритою панеллю не перемонтовує її — PASS: мок 300 мс; "t","i","n" — той самий вузол, aria-expanded=true, ті самі рядки, getAnimations()=0, без `--enter`
- [x] Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають — PASS: Escape/клік поза/refocus/клік по рядку (POST search="Austin") — див. окремі [extra] рядки за кожним шляхом нижче
- [x] Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель — PASS: "aus"→"ausz"(порожня)→"auszz": той самий вузол, лише Recent, aria-expanded=true; потім рядки на місці
- [x] Recent (MODIFIED) · The Clear button keeps focus and brings history back — PASS: Clear → value="", фокус у полі, лише Recent, 0 запитів (також після Escape); без історії — панелі немає, фокус у полі
- [x] Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді — PASS: Backspace → рядки за 0.2 мс, повторного запиту q=rav немає; keydown→запит 1.1 мс, відповідь→рядки ≈14 мс (314 мс при мок-затримці 300)
- [x] Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій — PASS: перше відкриття і remount (після Escape; після blur+refocus без запиту) — 1 анімація suggestions-enter 100 мс; оновлення рядків — 0 анімацій на панелі й рядках
- [x] Panel motion · Згортання recent-рядка лишається тільки на Remove — PASS: при 3 recent клік Remove → animationstart рівно один `recent-row-leave`, решта без анімацій; 3→2
- [x] Visual design (MODIFIED) · A capped panel keeps the design chrome — PASS (judgment, без Figma-PNG): 1366x768 панель 281 px, radius 12px, border 1px, shadow без змін, рядок 56 px, recent 44 px; 1920x1080 503 px без скролу
- [x] Panel motion · Перше відкриття (плавність, reduced motion) — PASS: reducedMotion=reduce → панель монтується без анімацій (порожній фокус, після набору, після Escape+символ)
- [x] Phone layout · Телефонний вʼюпорт повторює десктопний потік — PASS: 375x667 (кліком) і повний емуляційний прогін iPhone 13/WebKit та Pixel 7/Chromium з tap — див. [extra] AC5 нижче; той самий вузол, Backspace без запиту, тап по рядку застосовує й закриває, тап поза закриває
- [x] Pipeline (MODIFIED) · The Search button always searches the typed text — PASS: клік Search при відкритій панелі з Combined → POST search="aus"; також як окремий шлях закриття нижче
- [x] [extra] AC2 · Escape закриває і лишає текст — PASS: playwright-cli, мок lead-suggestions, "aus" (3 рядки + 5 recent); панель зникла, aria-expanded=false, value="aus" лишився; leave 80 мс (suggestions-leave:80), висота панелі стала 535 px до зникнення, 0 анімацій на рядках; зникла на 168 мс; семплінг покадровий (rAF)
- [x] [extra] AC2 · клік поза контролом закриває — PASS: playwright-cli, мок lead-suggestions, "aus" (3 рядки + 5 recent); панель зникла, aria-expanded=false, value="aus"; одна leave 80 мс, висота 535 px стала, 0 анімацій на рядках; семплінг покадровий (rAF)
- [x] [extra] AC2 · Tab, що виводить фокус за межі контролу, закриває — PASS: playwright-cli, мок lead-suggestions, "aus" (3 рядки + 5 recent); Tab ×N (Clear → Clear all → Remove → Search → All leads) — панель зникла лише після виходу з контролу; одна leave 80 мс, висота 535 px стала, 0 анімацій на рядках; семплінг покадровий (rAF)
- [x] [extra] AC2 · вибір підказки закриває — PASS: playwright-cli, мок lead-suggestions, "aus" (3 рядки + 5 recent); value="S1", панель зникла; одна leave 80 мс, висота 535 px стала; на клікнутому рядку лише CSSTransition background-color/box-shadow 120 мс (hover/active), жодної CSSAnimation, recent-row-leave немає; семплінг покадровий (rAF)
- [x] [extra] AC2 · вибір recent закриває — PASS: playwright-cli, мок lead-suggestions, "aus" (3 рядки + 5 recent); value="S1", панель зникла; одна leave 80 мс, висота 535 px стала; на рядку лише CSSTransition background-color/box-shadow 120 мс, жодної CSSAnimation, recent-row-leave немає; семплінг покадровий (rAF)
- [x] [extra] AC2 · кнопка Search закриває — PASS: playwright-cli, мок lead-suggestions, "aus" (3 рядки + 5 recent); панель зникла, value="aus"; одна leave 80 мс, висота 535 px стала, 0 анімацій на рядках; семплінг покадровий (rAF)
- [x] [extra] AC2 · Enter закриває — PASS: playwright-cli, мок lead-suggestions, "aus" (3 рядки + 5 recent); Enter застосував Combined (value="Combined aus"), панель зникла; одна leave 80 мс, висота 535 px стала, 0 анімацій на рядках; семплінг покадровий (rAF)
- [x] [extra] AC2 · набір не закриває, повторний фокус відкриває — PASS: набір "t","i","n" над відкритою панеллю — той самий вузол; Escape → клік поза → клік у поле → панель відкрита знову зі значенням "aus" (refocus, 0 запитів)
- [x] [extra] AC4 · закриття панелі — рівно одна leave-анімація без блимання — PASS: для Escape / клік поза / Tab / вибір підказки / вибір recent / Search / Enter: panel.getAnimations() = [suggestions-leave:80] (одна), висота панелі за кожен кадр = 535 px до зникнення (heights=[535]), рядки без CSSAnimation (лише hover-CSSTransition 120 мс на клікнутому рядку), recent-row-leave при закритті немає; Remove одного recent-рядка — як і раніше рівно одна `recent-row-leave` лише на ньому (рядок «Згортання recent-рядка»)
- [x] [extra] AC5 · iPhone 13 / WebKit (device profile, hasTouch, tap; WebKit build 2215 замість очікуваного 2311 — запущено через executablePath) — PASS: 390x664; фокус на порожньому полі → Recent; "aus" → "t" посимвольно: панель той самий вузол, 3 рядки; Backspace → рядки "aus" за 0 мс, нових запитів 0 (aus=1, aust=1); новий символ: keydown→запит 3 мс, keydown→рядки 43 мс (мок без затримки); tap по рядку → POST /leads/all search="Austin 1", панель закривається (aria-expanded=false); повторний tap у поле → відкрита; tap поза (header) → закрита
- [x] [extra] AC5 · Pixel 7 / Chromium (device profile, hasTouch, tap) — PASS: 412x839; той самий потік: той самий вузол при наборі, Backspace 0.1 мс без запиту (aus=1), keydown→запит 1.1 мс, keydown→рядки 31.9 мс; tap по рядку → POST search="Austin 1", панель закрита; reopen → tap поза → закрита. Реальні iOS/Android пристрої — QA на stage
### Console / network
- чисто щодо фічі (шум середовища той самий); історія акаунта на :4206 створювалась пошуками "texas"/"ohio" тощо під час прогону
### e2e suite
- own: 8 passed / 0 failed (UI-LEAD_AUTOCOMPLETE-FLOW-01…06 + UI-LEADFEED-FLOW-01/02) · red: none — `e2e.sh run ticket` на дереві 5eb3cdd09…, UI-HOMEPAGE-READ-01 виключено як known-red
- planned: 0 passed / 0 failed (UI-HOMEPAGE-READ-01 пропущено як known-red)
- known-red: UI-HOMEPAGE-READ-01 — stale-awaiting-heal — банер `app-guarantee-bonner` не рендериться на home у main (не цього тікета); checkout-payment-error.spec.ts — env (вікно публікації)
- authored: нічого нового (author: no) · changed: none
- red-proof: не виконувався (final-eligible: no)
- відомий залишок (фікс наступним): Clear all / Remove останнього recent без рядків підказок згортає рядок, поки вся панель демонтується — панель згасає 80 мс і з'являється знову ~80 мс; e2e це не покриває (у раунді 4 вручну: Remove при 3 recent — рівно одна `recent-row-leave`, але випадок «останній recent без рядків підказок» окремо не драйвився)
### Verdict: PASS (11/11 criteria + 11 extra by hand: AC2 per path, AC4 close animation, AC5 iPhone/WebKit + Pixel/Chromium; own e2e 8/8 green on 5eb3cdd09…; open: last-recent Remove/Clear all blink, fix follows)

## round 5 · 2026-10-22T11:31:55.905Z · tree 6b9eb3f7f2485e23c3795354ea0ff2abab0efb78
<!-- opened by ac-ledger.sh: drive 12 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Recent · A highlighted recent row is tinted across its full width — PASS: hover і ArrowDown (×2) на recent-рядку — фон рядка rgb(246,248,250) від x=321 до 1033 при панелі 320–1034 (на всю ширину, у межах 1px рамки); × (remove) rgb(255,255,255); tint переходить між рядками разом з ArrowDown
- [x] Panel stays open · Набір над відкритою панеллю не перемонтовує її — PASS: мок 300 мс, 3 recent; 'aus'+'t','i','n' — той самий вузол (isConnected, same=true), aria-expanded=true, 3 рядки, animationstart 0, getAnimations(subtree)=[]
- [x] Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають — PASS: набір не закриває; Escape → панелі нема, aria-expanded=false, value лишився; клік поза/вибір рядка (aria-expanded=false)/Enter/Search закривають (POST по кожному — див. [extra] нижче); повторний набір після Escape відкриває знову
- [x] Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель — PASS: 'aus'→'ausz'→'auszz' (порожні відповіді, 3 recent): той самий вузол, rows=0, recent=3, aria-expanded=true, анімацій 0 (лише skeleton-shimmer на час запиту)
- [x] Recent (MODIFIED) · The Clear button keeps focus and brings history back — PASS: Clear → value="", activeElement=input, панель лишилась з 3 recent, rows=0, запиту lead-suggestions на сам Clear нема (наступний запит лише від набраного 'q')
- [x] Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді — PASS: 'rave'→Backspace→'rav' — рядки 'rav' за 1.7 мс, запитів rav=1 (без повторного); desktop і 375px (aust: 1→1); новий текст: keydown→запит ≈8 мс (разом з накладними Playwright); рядки з'являються після відповіді (мок 100/300 мс)
- [x] Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій — PASS: перше відкриття фокусом — рівно один animationstart suggestions-enter; після Escape + символ — знову suggestions-enter; refocus після blur — знову; оновлення рядків (набір/порожня відповідь/Backspace) — 0 анімацій на панелі й рядках (shimmer лише у skeleton)
- [x] Panel motion · Згортання recent-рядка лишається тільки на Remove — PASS: Remove 3→2 і 2→1 — recent-row-leave лише на видаленому рядку (панель on весь час, жодної suggestions-leave); Remove останнього recent без рядків підказок — тільки suggestions-leave на панелі (131 мс до зникнення), recent-row-leave 0, панель не повертається; Clear all (3 recent) — те саме: лише suggestions-leave (156 мс), 0 recent-row, панелі нема, фокус у полі. Спостереження: animationstart для recent-row-leave приходить двічі з різними іменами (_ngcontent…recent-row-leave і recent-row-leave) на одному <li> — подвійна реєстрація keyframes, візуально один рядок
- [x] Visual design (MODIFIED) · A capped panel keeps the design chrome — PASS (judgment, без Figma-PNG): 1366x768 — висота 281 px (max-height 281), radius 12px, border 1px solid, shadow rgba(10,13,20,.09) 0 8px 32px, overflow-y auto, рядок 56 px, recent 44 px; 1920x1080 — 710 px (14 рядків, скрол), ті ж chrome-значення
- [x] Panel motion · Перше відкриття (плавність, reduced motion) — PASS: reducedMotion=reduce — фокус на порожньому, набір 'aus', Escape+символ: animationstart 0, панель монтується (count=1)
- [x] Phone layout · Телефонний вʼюпорт повторює десктопний потік — PASS: 375x667 (click): 5 recent при фокусі; 'aus'+'t','i' — той самий вузол, 3 рядки; Backspace — рядки одразу, без нового запиту; hscroll 370<375; панель 314x289 в межах екрана; клік по рядку → POST search="Baust", aria-expanded=false; повторний клік у поле → true; клік поза → false
- [x] Pipeline (MODIFIED) · The Search button always searches the typed text — PASS: 'tulsa' при відкритій панелі з Combined → POST /leads/all search="tulsa" (рівно 1, не Combined); те саме у sticky-барі ('provo' → 1); blur після — 0
- [x] [extra] Fix-list r5-7 · Remove/Clear all останнього recent без рядків підказок — PASS: одна suggestions-leave (131/156 мс), recent-row-leave 0, панель не з'являється знову (спостереження 900 мс, rAF); Remove одного з двох/трьох — згортається лише цей рядок
- [x] [extra] Fix-list r5-7 · Skeleton — PASS: мок затримки 3 с, свіжий 'zqx': панель одразу (той самий вузол), заголовок «Instant Results», 3 `[data-testid=search-suggestion-skeleton]`, у кожного 2 смуги (408x12 і 238x12, gradient rgb(226,228,233…)), backgroundPosition 0.008% → -127.768% за 300 мс (shimmer), Recent (3) нижче; після відповіді skeleton 0, rows=2 у тому ж вузлі. Скрін: /tmp/claude-1000/-home-ilya-WebstormProjects-ispeedtolead/407e2ce1-c8fe-4191-aee4-9a894d24c081/scratchpad/skeleton.png
- [x] [extra] AC2 amendment · Search on blur, лічильник POST /api/leads/all — PASS: набір 'aus' + 2 с → 0; клік поза → 1 (search "aus"); набір + Escape → 1 ("austin"), наступний blur → 0 додаткових; вибір підказки → рівно 1, blur після → 0; Enter (Combined) → 1, blur після → 0; Search → 1, blur після → 0
- [x] [extra] AC2 amendment · те саме у sticky/compact барі (scrollY 841, input top=100) — PASS: 'aus'+2 с → 0; клік поза → 1; Escape → 1, blur → 0; вибір підказки → 1, blur → 0; Enter → 1, blur → 0; Search → 1, blur → 0
### Console / network
- чисто щодо фічі; шум середовища: ERR_CONNECTION_REFUSED favicon-test.png на :4200, 404 api.dev.is2l.net/ і settings/slug/custom_html_banner_active, Optibase
- історія акаунта на :4206 створена пошуками texas/ohio/utah через UI; lead-suggestions мокались page.route (BE контракту не змінено)
- Спостереження для e2e: гіпотеза про зламані існуючі specs (homepage-ui-elements, lead-feed-smoke, checkout-payment-error, search-suggestions-instant) не перевірялась у leg 1 — suite біжить окремо
### e2e suite
- own: 8 passed / 0 failed (UI-LEAD_AUTOCOMPLETE-FLOW-01…06 + UI-LEADFEED-FLOW-01/02) · red: none
- planned: lead-feed-smoke, homepage specs — passed; жоден наявний пошуковий тест не потребував blur/Enter
- known-red: UI-LEADFEED-FLOW-03/04/05 (checkout-payment-error.spec.ts) — env — панель помилки платежу не з'являється (timeout :232); у e2e-known-red.txt за стійким правилом людини, не цього тікета
- authored: нічого (author: no)
- changed: none
- red-proof: не виконувався (final-eligible: no)
### Verdict: PASS (12/12 criteria + 4 extra by hand; e2e 12 passed / 3 known-red env; відкрито: code review 🔴 — активний рядок підказки втратив сірий фон, фікс-раунд далі)

## round 6 · 2026-10-22T12:02:44.012Z · tree dc358e5f44b0a36441148092f7d8050e8a5769b2
<!-- opened by ac-ledger.sh: drive 12 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Recent · A highlighted recent row is tinted across its full width — PASS: hover і ArrowDown (×2) — фон рядка rgb(246,248,250) left 464 → right 1445 при панелі 463–1446 (на всю ширину); × rgb(255,255,255); тінт переходить між рядками
- [x] Panel stays open · Набір над відкритою панеллю не перемонтовує її — PASS: 'aus'+t,i,n — той самий вузол (same=true), aria-expanded=true, animationstart 0, анімацій на панелі 0 (shimmer лише скелетону)
- [x] Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають — PASS: набір не закриває; Escape → панелі нема, aria-expanded=false, value 'austin' лишився; blur → 'aus' 1 POST; Escape → 1; вибір підказки → 1; Enter → 1; Search → 1 (по одному, blur після — 0)
- [x] Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель — PASS: 'ausz'→'auszz' (порожні відповіді, 3 recent): той самий вузол, rows=0, recent=3, aria-expanded=true, animationstart 0
- [x] Recent (MODIFIED) · The Clear button keeps focus and brings history back — PASS: Clear → val='', activeElement=input, панель лишилась з recent=5, rows=0, запиту на сам Clear нема (далі лише 'q' від набору)
- [x] Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді — PASS: 'rave' (по символу з паузою 700 мс) → Backspace: рядки 'rav' за ≤40 мс, нових запитів 0; новий символ 'z' → запит 'ravz' за ≤100 мс. Примітка: при швидкому наборі (50 мс) 'rav' ще не відповів і був скасований → при Backspace повторний запит — очікувано (не закешовано). Телефон 375px: bsReq 1→1, keyToReq 8 мс
- [x] Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій — PASS: фокус → один suggestions-enter; Escape+символ → знову suggestions-enter; refocus після Clear → знову; оновлення рядків (набір/порожня відповідь) — 0 анімацій на панелі
- [x] Panel motion · Згортання recent-рядка лишається тільки на Remove — PASS: Remove 5→4→3→2 — лише recent-row-leave (подвійна реєстрація імені як і раніше), панель on; Clear all — лише suggestions-leave (125 мс до зникнення), панелі нема, фокус у полі
- [x] Visual design (MODIFIED) · A capped panel keeps the design chrome — PASS (judgment): 1366x768 — 281 px (max-height 281), radius 12px, border 1px solid, shadow rgba(10,13,20,.09) 0 8px 32px, overflow-y auto, рядок 56, recent 44; 1920x1080 — 710 px, ті ж chrome-значення
- [x] Panel motion · Перше відкриття (плавність, reduced motion) — PASS: reducedMotion=reduce — фокус, набір 'aus', Escape+символ: animationstart 0, панель монтується (count=1)
- [x] Phone layout · Телефонний вʼюпорт повторює десктопний потік — PASS: 375x667: recent=3 при фокусі; набір — той самий вузол, 3 рядки; Backspace без нового запиту; hscroll 370<375; панель 314x289 в екрані; клік по рядку → POST 'Baust', aria-expanded=false; reopen true; клік поза false
- [x] Pipeline (MODIFIED) · The Search button always searches the typed text — PASS: Search з відкритою панеллю → POST search='tulsa' (рівно 1) і у sticky-барі 'provo' (1); blur після — 0
- [x] [extra] Fix-list r8 · Активний рядок підказки: 'aus' + ArrowDown — PASS: перший рядок bg rgb(246,248,250) + box-shadow rgb(217,0,0) 3px inset (червона смуга), інші прозорі; ArrowDown на recent-рядок — повна ширина тінту, × білий (див. перший рядок). Скрін: /tmp/claude-1000/-home-ilya-WebstormProjects-ispeedtolead/407e2ce1-c8fe-4191-aee4-9a894d24c081/scratchpad/active.png
- [x] [extra] Fix-list r8 · × скидає пошук — PASS: 'іва'+Enter → URL ?page=1&search=іва, POST search="іва"; клік × → одразу val='', URL ?page=1 (без search), рівно 1 POST без search у тілі, aria-expanded=true, recent=5, фокус у полі
- [x] [extra] Fix-list r8 · × потім blur — PASS: після × клік поза → URL ?page=1, додаткових POST 0; reload → поле порожнє, URL без search
- [x] [extra] Fix-list r8 · Пошук на blur досі працює — PASS: 'aus' + 2 с → 0 POST; клік поза → 1 (search "aus"); так само у sticky-барі
- [ ] [extra] Fix-list r8 · × після заходу за URL (fresh load) — FAILED: goto /leads?page=1&search=іва → поле 'іва', POST search="іва"; клік × → поле порожнє, один POST без search, АЛЕ URL лишається `?page=1&search=%D1%96%D0%B2%D0%B0`; клік поза → URL той самий, 0 POST; reload → поле знову 'іва' (пошук повертається)
  repro: `playwright-cli -s=ISTL-7856 goto "http://localhost:4206/leads?page=1&search=%D1%96%D0%B2%D0%B0"` → click × (button aria-label Clear) → read URL → click outside → read URL → reload → read field value
  expect: після × URL `?page=1` без `search`, після blur те саме, після reload поле порожнє (як у шляху через Enter, де це PASS)
  swept: 2 шляхи входу (Enter — PASS, пряме посилання — FAILED); причина за повідомленням координатора: search лишається у filters slice після hydrate (`search-filters.component.ts:473`), не перевіряв код
### Console / network
- чисто щодо фічі; шум середовища той самий; lead-suggestions частково мокались page.route
### e2e suite
- own: 8 passed / 0 failed · red: none (`e2e.sh run ticket`, за повідомленням координатора)
- planned: known-red payment specs не запускались
- known-red: checkout-payment-error.spec.ts — env
- authored: нічого (author: no) · changed: none
- red-proof: не виконувався (final-eligible: no)
### Verdict: FAIL (12/12 criteria PASS + 4 extra PASS, 1 extra FAILED: × після входу за URL лишає search в URL і повертає його після reload; e2e 8/8)

## round 7 · 2026-10-22T12:17:07.225Z · tree 95049fe819b8ce29604d421fb10a50f47da7ff46
<!-- opened by ac-ledger.sh: drive 0 · carry 12 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Recent · A highlighted recent row is tinted across its full width — PASS (carried from round 6 — no touched file)
- [x] Panel stays open · Набір над відкритою панеллю не перемонтовує її — PASS (carried from round 6 — no touched file)
- [x] Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають — PASS (carried from round 6 — no touched file)
- [x] Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель — PASS (carried from round 6 — no touched file)
- [x] Recent (MODIFIED) · The Clear button keeps focus and brings history back — PASS (carried from round 6 — no touched file)
- [x] Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді — PASS (carried from round 6 — no touched file)
- [x] Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій — PASS (carried from round 6 — no touched file)
- [x] Panel motion · Згортання recent-рядка лишається тільки на Remove — PASS (carried from round 6 — no touched file)
- [x] Visual design (MODIFIED) · A capped panel keeps the design chrome — PASS (carried from round 6 — no touched file)
- [x] Panel motion · Перше відкриття (плавність, reduced motion) — PASS (carried from round 6 — no touched file)
- [x] Phone layout · Телефонний вʼюпорт повторює десктопний потік — PASS (carried from round 6 — no touched file)
- [x] Pipeline (MODIFIED) · The Search button always searches the typed text — PASS (carried from round 6 — no touched file)
- [x] [extra] Fix-list r8 · × після заходу за URL (fresh load) — PASS: goto ?page=1&search=іва → поле 'іва'; клік × → поле порожнє, URL `?page=1` одразу, рівно 1 POST leads/all без search; клік поза → URL той самий, 0 нових POST; reload → поле порожнє, URL без search; 'tulsa'+Enter → URL `?page=1&search=tulsa` → × → `?page=1`
- [x] [extra] Search chip після заходу за URL — PASS: ?search=іва → чіп «Search: іва» → Remove → URL `?page=1`, після reload поле порожнє, URL без search
- [x] [extra] URL contract smoke — PASS: State CA → `?page=1&state=CA`; +'aus' Enter → `&state=CA&search=aus`; reload → поле 'aus', чіп «Search: aus», state=CA; Back → `?page=1&state=CA`, поле порожнє; Forward → `...&search=aus`, поле 'aus'; ?page=1&state=CA без search → поле порожнє
- [x] [extra] Saved filter — PASS (часткове): збережений 'ilya-7573-tmp' → URL `?page=1&state=GA&unholded=true&filter=6aabac539b764ca48f83b28a`, чіп Georgia, поле порожнє; пошуку у збереженого фільтра нема, тож × не перевірявся
### Console / network (round 7)
- у консолі ті ж шуми середовища (5 errors, 3 warnings при завантаженні), нових щодо фічі не бачив
### Verdict: PASS (12 carried + 4 re-driven rows; round-6 FAILED row now PASS)

## round 8 · 2026-10-23T10:47:36.582Z · tree 95049fe819b8ce29604d421fb10a50f47da7ff46
<!-- opened by ac-ledger.sh: drive 6 · carry 6 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Recent · A highlighted recent row is tinted across its full width — PASS: playwright-cli, 1920 вʼюпорт, 2 recent; hover на рядку 0 і ArrowDown×2 на рядку 1 — фон li rgb(246,248,250) від x=463.5 до 1444.5 при панелі 462.5–1445.5 (на всю ширину в межах 1px рамки, разом із кнопкою ×); × — білий чип rgb(255,255,255); неактивний рядок прозорий
  shot: screens/r8/row1-1.png — Навів курсор і стрілкою вниз виділив рядок історії: тло залите на всю ширину, × білий
  clip: screens/r8/row1.webm — Навів курсор на рядки історії та пройшов стрілкою вниз → тло виділеного рядка на всю ширину
- [x] Panel stays open · Набір над відкритою панеллю не перемонтовує її — PASS: playwright-cli, мок lead-suggestions 300 мс, 2 recent; "aus" + "t","i","n" по одному — після кожного той самий вузол (позначений __m), isConnected, aria-expanded=true, рядки попереднього запиту видимі до відповіді, 2 recent на місці, getAnimations(subtree) без shimmer = 0, класу --enter немає
  shot: screens/r8/row2-1.png — Дописав «austin» до «aus»: панель не зникла, підказки лишились на місці
  clip: screens/r8/row2.webm — Набираю «aus» → дописую «t», «i», «n» по літері → панель не блимає і не зникає
- [x] Panel stays open · Набір не закриває панель, а Escape, втрата фокуса і застосування закривають — PASS: playwright-cli, мок 100 мс; набір "t","i" — панель відкрита (aria-expanded=true); Escape → панелі нема, aria-expanded=false, value="austi" лишився; клік у поле + "n" → відкрита; клік поза (5,300) → закрита; знову відкрита → mousedown по рядку "austin One" → панель закрита, POST /leads/all search="austin One"
  shot: screens/r8/row3-1.png — Дописав «austi»: панель відкрита, перед натисканням Escape
  clip: screens/r8/row2.webm — Набираю «aus» і дописую літери → Escape закриває панель → клік поза нею → вибір рядка закриває її
- [x] Session cache · Backspace до вже баченого запиту показує рядки одразу + Запит для нового тексту стартує одразу і рядки зʼявляються одразу після відповіді — PASS: playwright-cli, мок 100 мс, свіжий кеш (reload); "aus"→"aust" (лічильник aus=1, aust=1); Backspace → рядки "Combined aus…" через 1.8 мс після keydown, запитів aus лишилось 1 (третього нема); новий символ "z": keydown→старт запиту 5.6 мс, fulfill→рядки в DOM 2.1 мс (сума ≈ 8 мс ≤ 100; мітки performance.now() у сторінці, route-мітка містить CDP-накладні)
  shot: screens/r8/row4-1.png — Стер літеру до «aus»: підказки «aus» з’явились одразу, без звернення до сервера
  shot: screens/r8/row4-2.png — Дописав «z» до «aus»: підказки для нового тексту з’явились одразу після відповіді
  clip: screens/r8/row4.webm — Набираю «aus» → стираю літеру → дописую «z»: підказки показуються одразу
- [x] Panel motion · Перше відкриття ≤ 100 мс + Повторне відкриття після закриття анімується знову + Оновлення рядків не запускає анімацій — PASS: playwright-cli, мок 100 мс, 2 recent; перше відкриття фокусом: panel.getAnimations() = рівно одна suggestions-enter, duration 100; оновлення рядків ("aus"→"aust" з відповіддю): panel.getAnimations()=0, на рядках підказок і recent 0, recent-вузли ті самі (isConnected); Escape + символ + відповідь: рівно один animationstart suggestions-enter; клік поза → фокус у поле з тим самим текстом: знову одна enter-анімація duration 100, нового запиту нема (кеш)
  shot: screens/r8/row5-1.png — Клікнув у порожнє поле: панель підказок відкрилась і плавно з’явилась
  shot: screens/r8/row5-2.png — Натиснув Escape і дописав літеру: панель відкрилась знову і плавно з’явилась
  shot: screens/r8/row5-3.png — Клікнув поза полем і знову у поле з тим самим текстом: панель відкрилась без звернення до сервера
  clip: screens/r8/row5.webm — Клік у поле → дописую літери → Escape → літера → клік поза → клік у поле: панель щоразу відкривається
- [x] Phone layout · Телефонний вʼюпорт повторює десктопний потік — PASS (click замість tap: сесія playwright-cli без hasTouch, maxTouchPoints=0; touch-профілі iPhone/Pixel — у round 4 [extra]): 375x667, мок 100 мс; "aus"+"t" — панель той самий вузол, aria-expanded=true, 3 рядки; Backspace → 3 рядки одразу, нового запиту нема; hscroll 370<375, панель 314x289 в межах екрана; клік по рядку → POST /leads/all search="aus One", панель закрита; повторний клік у поле → відкрита; клік поза → закрита
  shot: screens/r8/row6-1.png — Екран телефона 375×667: після стирання літери панель підказок вміщується в екран
  shot: screens/r8/row6-2.png — Екран телефона 375×667: клік поза полем закрив панель підказок
  clip: screens/r8/row6.webm — Телефон: набираю «aus» → стираю літеру → клікаю підказку → відкриваю поле → клік поза закриває панель
- [x] Panel stays open · Порожня відповідь для нового тексту не перемонтовує панель — PASS (carried from round 7 — no touched file)
- [x] Recent (MODIFIED) · The Clear button keeps focus and brings history back — PASS (carried from round 7 — no touched file)
- [x] Panel motion · Згортання recent-рядка лишається тільки на Remove — PASS (carried from round 7 — no touched file)
- [x] Visual design (MODIFIED) · A capped panel keeps the design chrome — PASS (carried from round 7 — no touched file)
- [x] Panel motion · Перше відкриття (плавність, reduced motion) — PASS (carried from round 7 — no touched file)
- [x] Pipeline (MODIFIED) · The Search button always searches the typed text — PASS (carried from round 7 — no touched file)
### Console / network
- чисто щодо фічі; lead-suggestions мокались page.route (контракт BE не змінено); діалоги/помилки 4xx не перевірялись окремо поза шумом середовища
### e2e suite
- не запускався (suite: not running, e2e-wait: none); нічого не авторизовано
### Verdict: PASS (6/6 driven criteria by hand; 6 carried)
