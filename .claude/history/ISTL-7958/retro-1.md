---
key: ISTL-7958
retro: 1
returns: R1, R2, R3, R4
round: r1
date: 2026-11-09
verdict: mixed
---
# ISTL-7958 · ретро 1 — посилання RJ з параметрами (і числове) відкриває стару сторінку TITANIUM; без chunk варіанта — порожній блок

## Що повернули
- R1 · jira · Karmanov Artem · 2026-11-09 — `/titanium?utm_source=test` (так само `?fbclid=`, `?gclid=`) у чистому вікні: очікувалась сторінка RJ Bates (фото RJ, «Recommended by most trusted wholesalers on the planet», «Sign up and get a $100 bonus»), як на `/titanium` без параметрів; фактично стара сторінка TITANIUM з конструктора, у полі «Your referral code» `titanium?utm_source=…`. Medium, блокує приймання.
- R2 · jira · Karmanov Artem · 2026-11-09 — `/743708` або `/homepage?affiliation=743708` (номер TITANIUM на dev): очікувалась RJ, фактично стара сторінка. Low.
- R3 · jira · Karmanov Artem · 2026-11-09 — chunk варіанта A/B не завантажився (заблокований або 404 після деплою): очікувався звичайний банер з кнопкою, фактично назавжди порожній блок ~700px без CTA, NG0750, а відвідувач уже в експерименті. Low.
- R4 · jira · Karmanov Artem · 2026-11-09 — `/QA7437?utm_source=…`: у полі «Referral code» код разом із хвостом параметрів. Low, було й до тікета.

## Чиє це
Mixed. Відтворюється на тому, що в dev: обидва коміти PR #991 (`cc06ff0fe`, `6bea5addc`) — предки `origin/dev` (мерж `a23cf31f3`), пізніших правок `aff-header-variant.ts` на dev нема.
- R1 — наше. Сирий код із хвостом query зберігав і раніше `not-found.component.ts:35-36` (`router.url.slice(1)` → `split('/')[0]`; файл у PR #991 не змінювався, останній коміт `7f69af1f7` ISTL-5828), і доти це було нешкідливо: BE отримує `GET /affiliations/code/titanium?utm_source=test`, бачить `code=titanium` і знаходить афіліата. Наш `isRjAffiliateCode` (`aff-header-variant.ts:64-66`) порівнює сирий рядок строго з `TITANIUM` → `homepage-banner.component.ts:78` не повертає `'rj'`.
- R2 — наше: BE шукає і за кодом, і за номером (`ispeedtolead-be/controllers/affiliations.js:235-236`, `orArray.push({number: +req.params.code})`), FE-перевірка — лише за словом.
- R3 — наше: `homepage-banner.component.html:13-26` — `@defer` з `@placeholder`, без `@error`.
- R4 — не наше: та сама поведінка `not-found.component.ts` до тікета; фікс R1 її закриє.

## Втеча 1 · plan · QA-кейси перевіряли RJ через внутрішній еквівалент `/homepage?aff=TITANIUM`, а не через посилання з тікета
- де мали зловити: Plan — QA-кейси, на тому, що тікет сам називає вхід RJ посиланням-шляхом, а інший AC того ж тікета кладе на сторінку UTM-параметри
- доказ: `r1/ticket.md:45` — «for example, RJ Bates: app.ispeedtolead.com/titanium»; `r1/ticket.md:63` — «The affiliate code and UTM parameters from the page URL are kept when the user goes to signup.»
- доказ: `r1/verify.md` round 1, TC1 — «?aff=, ?affiliation=, ?aff=titanium та лише localStorage `stl-auth-promocode` → RJ»; `r1/qa-cases.md` TC8 — «відкрити /homepage?aff=TITANIUM»; у `review.md` і `fix-list.md` усі відтворення RJ — `/homepage?aff=TITANIUM`
- доказ: `r1/research.md:111` — питання до Natalia «чи /titanium редирект на /homepage?aff=<код>. Відповіді не знайдено» — відповідь була в коді (`app-routing.module.ts:251` `'**'` → `NotFoundComponent`), ніхто її не прочитав
- чому пропустили: кейси перевіряли вхід, яким користувалися ми (query-параметр, який `homepage2.component.ts:72-78` читає вже чистим), а не той, яким приходить відвідувач; шлях `/titanium` іде через інший компонент, і саме він зберігає код з хвостом. Кейс з посиланням з тікета і з UTM з AC6 впав би на першому прогоні verify. Кейси r1–r3 перезаписані дельтою r4; що в них було, видно лише з `verify.md`.
- тип: gap
- урок: кожне посилання, яке називає тікет, відкривається в кейсі дослівно, а потім ще раз з URL-параметрами, які називають інші AC; інший маршрут до того самого екрана його не замінює
- зміна: replace · `.claude/agents/qa-cases.md` § Read 1 і § Write — історію в дужках і зайвий рядок прибрано, правило стоїть поруч із правилом про `Запит`/`БД` · −4 B (−138 / +134)
  ```diff
  @@ § Read 1 (рядки 21-23)
  -   or an objection in Slack is a source like a comment: who, when); where it disagrees with a newer gate note, the
  -   note wins (ISTL-7895: research said «global window», the person later chose the buyer's
  -   AutoConnect hours).
  +   or an objection in Slack is a source like a comment: who, when); where it disagrees with a newer gate note, the
  +   note wins.
  @@ § Read 5 (рядок 35)
  -   No such file → nothing to add.
  @@ § Write (після рядка 68)
     - `Запит` and `БД` are filled whenever the feature saves or loads anything.
  +- `Кроки` open the ticket's link as written, then with the URL params its ACs name — not another route to that screen (L-126).
  ```
  rationale → `.claude/rationale/qa-cases.md` § `## L-126`: ISTL-7958 r1 — тікет назвав вхід RJ `app.ispeedtolead.com/titanium`, AC6 — UTM у URL; кейси і verify ходили через `/homepage?aff=TITANIUM`; шлях іде через `NotFoundComponent`, що зберігає `titanium?utm_source=…`, строга перевірка не впізнала TITANIUM. Туди ж — історія ISTL-7895 («global window» → години AutoConnect покупця), прибрана з § Read 1.
- спрацювало б: так — кейс «`/titanium`, потім `/titanium?utm_source=…`» на дереві r1 показав би стару сторінку (банер вирішує `'rj'` за збереженим сирим кодом ще до відповіді API, тож мок афіліата нічого не змінює) → FAILED (код) до push
- існуючий урок: L-122 (кожен список приймання — AC) — про те, які AC потрапляють у кейси, а не про те, яким входом кейс користується; L-005 — про URL, які код починає писати, тут код лише читав

## Втеча 2 · plan · RJ визначається за рядком з URL, а BE знаходить афіліата ще й за номером
- де мали зловити: Plan — рядок контракту для `GET /api/affiliations/code/:code`, на якому тримається нова гілка `'rj'`
- доказ: `r1/plan.md` § Контракт FE↔BE — «`POST /api/auth/registration`, Wistia, `GET /api/affiliations/code/:code` | без змін проти r3 | без змін»; `r1/review.md:111` — «TITANIUM (будь-який регістр) → 'rj' навіть під час завантаження»
- чому пропустили: гілку RJ навмисно вирішували до відповіді API (щоб не блимала), тобто за сирим введенням, а не за афіліатом, якого повернув BE; що BE приймає як `:code` (код без регістру або `number`), у плані ніхто не виписав
- тип: gap
- урок: немає — тікет не називає числових посилань, і QA пише, що такі посилання на застосунок ніде не видаються; кейс на це був би кейсом на поведінку, якої тікет не називає. Фікс R1 у раунді 2 (визначати RJ за афіліатом, якого повернув BE, або нормалізувати код) закриває і R2
- зміна: —
- спрацювало б: ні → урок не пропоную
- існуючий урок: немає

## Втеча 3 · implement · `@defer` для A/B без `@error` — chunk не завантажився, лишився порожній резерв
- де мали зловити: Implement — правило шаблонів, яке читають саме тоді, коли пишуть `@defer`
- доказ: `.worktrees/ISTL-7958/src/app/pages/homepage2/homepage2-banner/components/homepage-banner/homepage-banner.component.html:13-26` — `@defer { <app-aff-header-a /> } @placeholder { <div class="aff-header-reserve"></div> }`, `@error` нема; `r1/fix-list.md` round 4 R1 — «@defer з @placeholder тієї ж висоти»
- чому пропустили: правило називає лише `@placeholder` / `@loading` (`.claude/rules/code-component-patterns.md:17`), і пункт фікс-раунду повторив його дослівно; рев'ю дивилося на висоту резерву (`review.md:91, 124`), а не на те, що буде, коли chunk не прийде
- тип: gap — `.claude/rules/code-component-patterns.md:17`
- урок: `@defer` разом з `@placeholder` дає `@error`, який показує те, що блок замінює
- зміна: replace · `.claude/rules/code-component-patterns.md` § Control flow — дужку `(with @placeholder / @loading)` замінено на `@error`-fallback, рядок про `@empty` стиснуто · −8 B
  ```diff
  -- Give lists an `@empty { }` block instead of a separate `@if (items.length === 0)`.
  -- Use `@defer` (with `@placeholder` / `@loading`) for heavy or below-the-fold blocks. It code-splits only in a
  +- Lists get `@empty { }`, not `@if (items.length === 0)`.
  +- Use `@defer` + `@placeholder` for heavy or below-the-fold blocks, `@error` rendering what it replaces. It code-splits only in a
  ```
  rationale → `.claude/rationale/component-patterns.md` § `## L-127`: ISTL-7958 — без `@error` заблокований або видалений після деплою chunk варіанта A/B лишав порожній резерв 700px без CTA, а відвідувач уже був в експерименті.
- спрацювало б: так, з середньою певністю — правило вантажиться за `paths: **/*.html` саме на правці `homepage-banner.component.html`, і пункт фікс-раунду, який його переписав, отримав би `@error` разом із `@placeholder`
- існуючий урок: L-039 (той самий рядок, про NgModule-хост) — інша тема, не спрацьовував тут

## Втеча 4 · not-ours · код афіліата з хвостом UTM у полі «Referral code»
- де мали зловити: —
- доказ: `not-found.component.ts` не входить у diff PR #991 (`git diff origin/main...HEAD --name-only`), останній коміт файлу — `7f69af1f7` ISTL-5828; QA: «Нет, было и раньше»
- чому пропустили: не наше — поведінка до тікета; рішення research gate 09.11 — лагодимо в раунді 2 тим самим фіксом, що й R1
- тип: —
- урок: немає — не наша втеча
- зміна: —
- спрацювало б: ні → урок не пропоную
- існуючий урок: немає

## Регресійний QA-кейс для фіксу
- Кроки: чистий профіль, без входу. 1. `https://dev.is2l.net/titanium?utm_source=test`, потім те саме з `?fbclid=test` і `?gclid=test`. 2. `/743708` і `/homepage?affiliation=743708`. 3. `/QA7437?utm_source=test&utm_medium=affiliate&utm_campaign=test` → CTA → крок 2 реєстрації. 4. `/homepage?affiliation=QA7437&affiliate-headers=0`, заблокувати chunk варіанта A (DevTools → Block request URL), перезавантажити; те саме для B.
- Екран: 1–2 — сторінка RJ Bates (фото RJ, «Recommended by most trusted wholesalers on the planet», «Sign up and get a $100 bonus»), немає «QA7958 TITANIUM OLD CONSTRUCTOR PAGE»; 3 — у «Referral code» лише `QA7437`; 4 — стандартний банер з кнопкою реєстрації, не порожній блок, у консолі нема NG0750 без обробки.
- Запит: `GET /api/affiliations/code/titanium` (або `/743708`) — без хвоста query у шляху; для 1–2 немає експозиції `affiliate-headers`; UTM лишаються в sessionStorage `stl-advertising-tags`.
- БД: — (форму не відправляємо; якщо відправити — `registrations.form.referralId` = код без параметрів). localStorage `stl-auth-promocode` = `titanium` / `QA7437` без `?…`.
