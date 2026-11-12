---
key: ISTL-7918
retro: 1
returns: R1
round: r1
date: 2026-11-04
verdict: mixed
---
# ISTL-7918 · ретро 1 — рев'ю PR #980 від Дмитра: AC9, стрибок скролу, зайвий getLeads, AC8 на двох сторах, README

## Що повернули
- R1 · jira (рев'ю в GitHub PR #980) · Dmitrovich2022 (Дмитро Овчаренко, репортер тікета) · 2026-11-03T14:11:45Z —
  https://github.com/iSpeedToLead/ispeedtolead-fe/pull/980
  1. Одна сторінка: очікувалось «Showing 1–18 of 18 leads» без пейджера і без Go to page (AC9), а бару немає зовсім (`istl-pagination.component.ts:98`).
  2. Клік по сторінці, а також сорт, пошук і фільтр на store-сторінках: очікувалось, що вікно прокрутиться до верху таблиці, а воно стрибає на самий верх (`page-url-sync.ts:54` і `page-query-sync.service.ts:57` викликають `router.navigate` без `scroll: 'manual'`).
  3. /leads, сторінка ≥ 2, зміна фільтра: очікувався один запит з новими фільтрами, а йде ще один, зайвий `getLeads` page=1 зі старими фільтрами. Якщо він впаде, з'явиться тост «Couldn't load page 1», а в URL лишиться `?page=5` (`leads-list.component.ts:263`).
  4. AC8: `referrals.store.ts:315` `sortIn` і `game-mode-subscription-list.store.ts:162` `clearFilters` не скидають сторінку.
  5. `README.md:329` (shared/ui/table): неправильно описано, як піднімається bulk-бар.
  - Необов'язкові 6–9 (`pendingPage` після `resetPage`; `aria-live` всередині `@if`; Back після фільтра на auto-match; видалення останнього рядка сторінки N) окремими втечами тут не розбираю.

## Чиє це
Пункти 2–5 наші. На HEAD воркт-рі `c99668902` (rebase на origin/main) код той самий: у `page-url-sync.ts` немає `scroll: 'manual'`, на `referrals sortIn` і `game-mode clearFilters` немає `resetPage`, обробник `changes$` у `leads-list.component.ts:263` не змінився. На origin/main ні `sortIn`, ні `clearFilters` сторінку теж не скидали, але AC8 — вимога саме цього тікета. Пункт 1 — не дефект коду, а суперечність двох людей. Ілля на review gate 02.11 вирішив: «якщо немає пагінації то її взагалі не показувати». Дмитро в AC9 і в рев'ю 03.11 хоче, щоб лишався діапазон. Цей пункт розв'язує гейт, а не фікс-раунд.

## Втеча 1 · review · відхід від AC9 вирішили вільним текстом на гейті, репортера не спитали до коду
- де мали зловити: review gate раунду 10 (02.11). Людина вільним текстом відійшла від правила, яке написав репортер. Рев'юер цей відхід назвав, але його лише описали у FE-Impact, вже після push.
- доказ: `r1/state.md:163` — «note: review gate: Other — «якщо немає пагінації то її взагалі не показувати»: одна сторінка → бару нема (відхід від AC 9 «range only»)»; `r1/review.md:186` — «`isHidden = total <= itemsPerPage` відходить від тікета: AC9 … Dmytro про це треба сказати окремо»; `r1/qa-cases.md:110` — «TC16 … (рішення людини 2026-11-02, перекриває AC9)»
- чому пропустили: § 5 правила фаз каже для вільного тексту «do what it asks if it is within this phase». Правило § 3 («a ticket departure» — це спір) спрацьовує на плані й на результаті, але не на відповіді самої людини на гейті. Тому система не показала людині наслідок: AC9 написав Дмитро, і він же рев'юїть PR. У цьому тікеті так сталося вже вдруге. «Пагінація на всю ширину завжди» скасував Дмитро ще в r1 (`r1/round.md` — «Дмитро відповів що треба на ширину контейнера а не на всю. Я помилився»). Липкий бар на телефоні, теж відхід від тікета, поки стоїть.
- тип: adherence — `.claude/rules/flow-phase-report.md:111` (§ 3 ticket departure) не читається в момент, коли діє `:148–149` (§ 5)
- урок: якщо вільний текст на гейті відходить від правила людей тікета, це спір § 3 — першою опцією йде `Спитати <reporter>`
- зміна: replace · `.claude/rules/flow-phase-report.md` § 3 і § 5 — відхід від тікета через відповідь на гейті веде до § 3; рядок «Only a bare … launches» дублює § 2 «a typed next command IS the approval», тож його прибрано · −5 B
  ```
  - - **a ticket departure** — the result cannot meet a rule the ticket's people wrote, or the plan departs from one;
  + - **a ticket departure** — a plan, result or gate answer breaks a rule the ticket's people wrote;
  - do what it asks if it is within this phase, and present the same selector again. Only a bare
  - `/dev-<skill> <KEY>` launches. A note on a picked option amends that option.
  + do what it asks within this phase unless it departs from the ticket (§ 3: `Спитати <reporter>` first),
  + then the same selector. A note on a picked option amends that option.
  ```
  Історія — у `.claude/rationale/flow-phase-report.md` § L-<nnn>.
- спрацювало б: так, з умовою. На гейті 02.11 о 12:42 першою опцією було б «Спитати Дмитра» з текстом у preview. L-119 тримає таке питання відкритим до відповіді, тож push о 13:32 чекав би на Дмитра. Він відповів за добу, і AC9 лишився б як у першому коміті `afc7e1510`. Відпали б правка, переписані спеки і абзац у FE-Impact, а тепер ще й відкат. Умова: людина могла відхід підтвердити й без Дмитра. Але тоді це було б її свідоме рішення, а не наслідок, якого система не показала.
- існуючий урок: L-023 (`planner.md` Hard rules: відхід від правила людей тікета — Open question репортеру) не спрацював: він стосується лише планувальника, а цей відхід прийшов вільним текстом на гейті рев'ю.

## Втеча 2 · review · стрибок скролу назвав CodeRabbit, але знахідку поклали в «non-blocking», і її ніхто не взяв
- де мали зловити: рев'ю раунду 1 (28.10). Знахідка з тим самим файлом, механізмом і фіксом, що в Дмитра, вже була.
- доказ: `r1/review.md:39` (розділ «🟡 Non-blocking (optional — recorded, fixed only if the gate picks it; NOT adversarially refuted)») — «CodeRabbit (minor): Add `scroll: 'manual'` to the `writePageToUrl` navigation … so this navigation can scroll the viewport to the top … `PageQuerySyncService.navigate` … has the same omission»; `r1/round.md` — «review gate: Виправити» (виправили лише blocking). Другий промах: `r1/verify.md:761` — «TC10 — PASS: 3+Enter → ?page=3, aria-current 3, «Showing 49–72» …», хоча кейс вимагав «скрол до верху таблиці» (`r1/qa-cases.md:71`), а скрол ніхто не вимірював.
- чому пропустили: стара панель рев'ю (до 2026-11-01) клала мінорні знахідки CodeRabbit у кошик non-blocking без спростування. Гейт «Виправити» брав тільки blocking, і за правилом «no non-blocking nit fixes» поведінковий дефект пішов разом із дрібницями.
- тип: gap
- урок: немає. Механізм прибрали 2026-11-01 (`e093463`): у новому циклі немає CodeRabbit і кошика non-blocking, а за `.claude/agents/reviewer.md:33` blocking — це все, що користувач відтворить кроками, а тут кроки є. Хибний PASS у TC10 закриває урок втечі 3.
- зміна: —
- спрацювало б: ні → урок не пропоную
- існуючий урок: немає

## Втеча 3 · verify · TC15 «скидання сторінки» отримав PASS, хоча прогнали лише пошук на Users; /leads не відкривали
- де мали зловити: verify раунду 9 (02.11). Кейс TC15 прямо називав /leads і фільтр зі сторінки 3.
- доказ: `r1/qa-cases.md:104` — «Хто: адмін Users; /leads (фільтр, тип ліду, сорт, пошук); /auto-match»; `r1/verify.md:769` — «TC15 — PASS (пошук на Users): … Фільтр/сорт/ /leads не гонив»; там само «TC11 — PASS (лише Users)», «TC6 — PASS (частково)», «TC18 — PASS (частково)», а TC7 і TC17 (обидва P1) — NOT-RUN. Раунд 9 закінчився FAIL, раунд 10 прогнав лише `TC8`, `TC13` → «review gate: approved … auto — PASS» (`r1/state.md`).
- чому пропустили: (а) у verify немає визначення PASS, тому кейс, пройдений частково, рахується як PASS, а `review-flow.js:91` бачить PARTIAL тільки за явним `NOT-RUN`; (б) якщо раунд закінчився FAIL, то за `skills/dev-review/SKILL.md:31` фікс-раунд проганяє лише TC з пунктів фіксу. Кейси з NOT-RUN раунду FAIL більше ніхто не запускає, і авто-гейт PASS пропускає їх до push.
- тип: gap
- урок: кейс отримує PASS, лише коли пройдено кожну сторінку, роль і дію, які він називає. Пропущена частина дає NOT-RUN, і такий кейс іде в наступний фікс-раунд.
- зміна: replace · `.claude/agents/verify.md` § Verdict + § Write, `.claude/skills/dev-review/SKILL.md` § 1 (`cases`), коментар `.claude/workflows/review-flow.js:12` · −43 B
  ```
  verify.md
  - session, the logins, the round number and which cases to run (all, or on a fix round only the failed ones and
  - the ones the fix touched).
  + session, the logins, the round number and which cases to run.
  - - `PASS`
  + - `PASS` — every page, role and action the case names was done
  - PARTIAL. PARTIAL only when a case the prompt put in scope was not run at all (`NOT-RUN` — the turn cap, the serve
  - died mid-round). Report only the cases in scope; a case outside it is not listed.
  + PARTIAL. PARTIAL only when a case the prompt put in scope was not run in full (`NOT-RUN` — the turn cap, the serve
  + died, a page / role / action of it left out: name it).
  skills/dev-review/SKILL.md:31
  - `cases` = the TC ids of the round's `- TC<n>` items when
  + `cases` = the round's `- TC<n>` ids + the last verify round's NOT-RUN when
  workflows/review-flow.js:12
  - '<TC ids, comma-separated — a fix round: the failed ones and the ones the fix touched>'
  + '<TC ids, comma-separated — a fix round: its items + the last NOT-RUN>'
  ```
  Історія — у `.claude/rationale/verify.md` § L-<nnn>.
- спрацювало б: так. TC15 у раунді 9 отримав би NOT-RUN («/leads фільтр, сорт не прогнано»), раунд 10 прогнав би його повністю, і на /leads зі сторінки 3 зміна фільтра показала б два POST /leads/all (page=1 зі старим фільтром і з новим). Ще один P1-кейс, що не пройшов, — це PARTIAL і рішення людини, а не авто-PASS. Ступінь певності середній: рядок `Запит` («GET без page або page=1») не каже «рівно один», тож уважність verify до другого запиту не гарантована. TC10 з тієї ж причини мав би виміряти скрол, і це прикрило б втечу 2.
- існуючий урок: немає. Коміт `50fd8e9` (повний раунд після PARTIAL) не покриває раунд FAIL, у якому лишилися NOT-RUN.

## Втеча 4 · plan · AC8 «скидання сторінки» сплановано за старими місцями скидання, а не за кожним обробником сорту, пошуку, фільтра й очищення
- де мали зловити: план, крок 17. Перелік того, де треба `resetPage()`, склали з місць, де сторінку вже скидали. `referrals sortIn` і `game-mode clearFilters` на origin/main сторінку не скидали ніде, тому в перелік не потрапили.
- доказ: `r1/plan.md:62` — «Прямі скидання сторінки в обхід хелперів → `resetPage()`: … `game-mode-subscription-list.store.ts:148,155,168`, … `referrals.store.ts:286-326`». У цьому діапазоні `sortIn` на main — `store.updateSort(sort); store.getAll();`, без скидання. Той самий клас рев'ю r1 знаходило чотири рази поспіль і щоразу закривало списком за іменами (`r1/review.md:15–18`: «5 ручних сторах», «Lead Hub і /issues», «11 компонентних адмін-сторінках», «MyCRM»), а TC15 перевіряв лише Users, /leads і /auto-match.
- чому пропустили: інвентаризацію робили grep-ом старої поведінки (`updatePage(1)`). Обробник, у якому поведінки не було, у такий grep не потрапляє. Рядки «Removal inventory» і «Changed shared method» у планувальнику описують лише два випадки: прибрану умову і змінений метод. Випадку «поведінка, яку тікет хоче на кожній сторінці» серед них немає.
- тип: gap
- урок: якщо тікет хоче поведінку на кожній сторінці, план перелічує grep-ом кожен обробник цієї дії на кожній сторінці, а не старі місця виклику
- зміна: replace · `.claude/agents/planner.md` § Do 4–5 — два рядки інвентаризації злито в один, і він покриває третій випадок · −38 B
  ```
  - 4. **Removal inventory** — removing or replacing a guard, flag, input or condition: list every caller that
  -    relied on it and keep or drop each on purpose.
  - 5. **Changed shared method** — grep every call site; each keeps working or the change is opt-in.
  + 4. **Inventory by grep** — a removed guard, flag or input, a changed shared method, a behavior every page must
  +    get: list every caller / every page's handler of that action (not the old call sites), each on purpose.
  ```
  (Наступні пункти Do треба перенумерувати.) Історія — у `.claude/rationale/planner.md` § L-<nnn>.
- спрацювало б: так. grep `sortIn|startSearch|changeFilter|clearFilters` по 48 сторінках Scope дав би таблицю, де є `referrals.store.ts sortIn` і `game-mode-subscription-list.store.ts clearFilters`. Обидва пішли б у кроки, і чотири раунди рев'ю «AC8 ще на N сторінках» теж відпали б.
- існуючий урок: немає

## Втеча 5 · implement · README `shared/ui/table` описує підйом bulk-бару неправильно
- де мали зловити: implement. План узяв README в Scope і описав підйом бару як `:host-context(:has(.pagination--sticky))`; механізм потім змінили у фікс-раундах, а README лишився з першою версією.
- доказ: рев'ю R1, п. 5 — «`README.md:329` … bulk-бар піднімається лише коли вкладений в istl-pagination (`:host-context`), опис неправильний»; `r1/plan.md:41` — «`:host-context(:has(.pagination--sticky)) { bottom: calc(16px + 68px); }` — бар піднімається сам».
- чому пропустили: документацію не перевіряє ні verify, ні рев'юер (для рев'юера це не те, що відтворить користувач).
- тип: bug
- урок: немає. Ціна — один рядок тексту, а перевірка README стала б новим кроком, якого ми не додаємо.
- зміна: —
- спрацювало б: ні → урок не пропоную
- існуючий урок: немає

## Регресійний QA-кейс для фіксу
- Кроки: 1. /leads (покупець, > 5 сторінок), перейти на сторінку 5 кліком у барі, бар унизу вьюпорту; змінити фільтр (тип ліду), потім сорт. 2. Admin → Referrals `?page=3`, клік по заголовку колонки. 3. Admin → Game Mode subscriptions `?page=3` з фільтром, Clear filters. 4. Admin → Users, сторінка 1, прокрутити до бару, клік «3». 5. Admin → Users, фільтр на ≤ 24 результати.
- Екран: 1–3 — підсвічено сторінку 1, «Showing 1–24 of …», тосту «Couldn't load page …» немає. 4 — верх таблиці під хедером, вікно не на `scrollY 0`. 5 — «Showing 1–N of N users» без пейджера і без Go to page (якщо гейт лишить AC9 як у тікеті).
- Запит: 1 — рівно один POST /leads/all на кожну дію, `page: 1` з НОВИМ фільтром/сортом; другого запиту зі старими фільтрами немає. 2–3 — один GET списку з `page=1`. У URL на 1–3 немає `page`.
- БД: — (пагінація лише читає)
