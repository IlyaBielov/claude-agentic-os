---
key: ISTL-7974
retro: 1
returns: R1
round: r1
date: 2026-11-10
verdict: ours
---
# ISTL-7974 · ретро 1 — Status з AI-відповіді не доходить до поля, чипа й запиту лідів

## Що повернули
- R1 · jira · Oleksii Vasylenko · 2026-11-09 — dev, /leads, AI-режим, запит «exclusive leads in Florida». Очікувалось (як на prod): чипи Florida, Exclusive, Search: Florida, у полі Status стоїть Exclusive. Фактично: лише чип Florida, поле Status порожнє, `POST /api/leads/all` іде без `status`, URL `?state=FL&search=Florida`. Якщо status приходить через URL (reload, Back), поле й чип відновлюються, тобто губиться він лише на шляху AI-відповіді. Відтворюється під wholesaler і під адміном, на 1280 і на 375.

## Чиє це
Наше, це #998. HEAD dev = наш merge `562662406`, пізнішого фіксу нема. Merge-коміт приносить рівно diff гілки (7 файлів, ті самі +106/−101), конфлікти злиття поведінку не змінили. На dev код `search-filters.store.ts`, `filters-search`, `ai-search.store` збігається з `origin/main` (prod). У `filters.component` та `istl-select` відрізняються тільки атрибути `file="base-icons"` в іконках. Отже змінилось лише одне: #998 прибрав `@if (showClassicFilters())`, і відповідь AI тепер лягає в уже змонтовану форму через `updateForm()` (`form.reset` + `patchValue`). Раніше перша відповідь з фільтрами монтувала рядок з нуля через `ngOnInit` → `patchValue(…, { emitEvent: false })`. Точне місце, де губиться status, ще не підтверджене, його знайде фікс-раунд (гіпотеза з коментаря: асинхронне відновлення в `istl-select`).

## Втеча 1 · plan · QA-кейс AC3 перевіряв, що два відображення одного store збігаються між собою, а не з відповіддю AI, і стартував зі статусом, який уже був вибраний
- де мали зловити: Plan, у QA-кейсі AC3. Тікет прямо називає джерело: «the AI answer is applied as a perfectly normal filter set … the leads request is filtered exactly as it would be in Classic mode» і «Applying an AI answer keeps working as now». Еталон тут — сама відповідь AI, а не чипи.
- доказ: `r1/qa-cases.md` TC3 — «Кроки: 1. Ввести AI-запит, що повертає filters (напр. «leads in Texas, Houston»). 2. Порівняти контроли рядка з чипами.» · «Запит: AI search endpoint (без змін), далі GET leads з відповідними фільтрами»
- доказ: `r1/verify.md` round 1 — «TC3 — PASS: AI «leads in Texas, Houston» → POST ai_searches, далі leads/all; контроли Texas/Sale = чипи». Перед цим TC2 лишив у сесії `state=FL&status=sale`. Запит про Texas про статус нічого не каже, а «Sale» на екрані — найімовірніше статус, що лишився від TC2. Тіло `leads/all` і відповідь `ai_searches` verify не звіряв.
- доказ: `r1/plan.md` AC3 · AC5 — «Коду не міняємо: `applyAiFilters` пише `filters` → `filters.component.ts:213-222` `updateForm()` заповнює контроли». План не помітив, що для AI-режиму це новий шлях: живу форму замість щойно змонтованої.
- чому пропустили: оракул кейсу був самоузгоджений. Чипи й контроли обидва читають один і той самий store. Коли store губить status, вони однаково залишаються рівні між собою, тож перевірка «контроли = чипи» проходить і з багом. До того ж кейс не задав стан до дії: значення, яке мала принести відповідь, могло вже стояти в контролі. Рядок `Запит` («з відповідними фільтрами») не називав жодного поля, тому verify не мав із чим звірити тіло запиту.
- тип: adherence — `.claude/agents/qa-cases.md:51` («поля, які мають піти, і їхні значення» — TC3 полів не назвав) + gap (стан до дії і джерело-еталон шаблон не вимагає)
- урок: кейс, який застосовує значення з джерела (відповідь BE, URL), стартує зі стану, де цього значення ще нема, і звіряє екран і запит із самим джерелом, а не одне відображення з іншим
- зміна: replace · `.claude/agents/qa-cases.md` § Write, шаблон кейсу, рядки `Кроки` і `Запит` · −5 B (283 → 278)
  ```
  - - Кроки: <1. … 2. … — що натиснути, що ввести, з конкретними значеннями>
  + - Кроки: <стан до дії, де очікуваного ще нема · 1. … 2. … — конкретні значення>
  - - Запит: <METHOD /path — поля, які мають піти, і їхні значення; «не йде запит» — теж очікування>
  + - Запит: <METHOD /path — поля й значення як у джерелі (відповідь BE, URL), не як на екрані>
  ```
  («не йде запит» як очікування вже визначає `agents/verify.md:33`, тому з шаблону його можна прибрати.) Історію пишемо в `.claude/rationale/qa-cases.md` під `## L-129`.
- спрацювало б: так. TC3 стартував би з /leads без фільтрів, мав би AI-запит зі статусом, а в `Запит` стояло б «`POST /api/leads/all` — `status` = `filters.status` з відповіді `POST /api/ai_searches`». Verify на дереві гілки побачив би порожній Status і тіло без `status` → FAILED (код) ще до push. Застереження: на дереві гілки я баг не відтворював. Висновок спирається на те, що код search-filters на dev і на гілці однаковий (з точністю до іконок).
- існуючий урок: немає. L-122 і L-126 стосуються покриття AC і посилань, а не оракула кейсу.

## Регресійний QA-кейс для фіксу
- Кроки: 1. Залогінитись (wholesaler), відкрити /leads без параметрів і без saved filter, увімкнути AI-режим. 2. Ввести «exclusive leads in Florida», Enter. 3. Те саме ще раз, але стартувати з `/leads?status=sale`: AI-запит зі статусом exclusive має замінити sale. 4. Повторити крок 2 на 375 px.
- Екран: чипи Florida, Exclusive, Search: Florida; у рядку State = Florida, Status = Exclusive. На кроці 3 Sale на екрані вже нема.
- Запит: `POST /api/ai_searches` → `filters` = `{"state":"FL","status":"exclusive"}`; наступний `POST /api/leads/all` несе `state=FL` і `status=exclusive` (значення ті самі, що у відповіді AI); URL містить `status=exclusive`. Нового `POST /api/leads/all` без `status` після нього нема.
- БД: `ai_searches` (stl-dev, лише читання) — останній запис для цього запиту містить `filters.status = "exclusive"`. Це еталон, з яким звіряються екран і запит.
