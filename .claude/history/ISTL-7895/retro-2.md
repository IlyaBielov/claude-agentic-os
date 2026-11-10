---
key: ISTL-7895
retro: 2
returns: R1, R2, R3, R4
round: r1
date: 2026-11-01
verdict: mixed
---
# ISTL-7895 · ретро 2 — QA (ISTL-7896) повернув вікно дзвінків, префіл телефону і два збої збереження програми

## Що повернули
- R1 · jira · Artem Karmanov (ISTL-7896) · 2026-10-31 — AC 22/23: очікувалось глобальне вікно дзвінків у налаштуваннях AutoMatch, яке видно адміну й покупцю. Насправді налаштування нема, адмін у ⓘ бачить захардкоджене «8:00 AM – 9:00 PM… (AutoConnect default)», а покупець бачить свої години AutoConnect з підказкою, як їх змінити.
- R2 · jira · Artem Karmanov · 2026-10-31 — AC 9: очікувалось, що після ввімкнення WT поле «Receiving phone» само заповниться телефоном покупця (+14774347377). Насправді поле порожнє, бо `GET /api/subscriptions/id/:id` для адміна з `users_list` віддає `user.phone = "locked"` (`middlewear/lockUserInResponse.js`).
- R3 · jira · Artem Karmanov · 2026-10-31 — AC 20 (UX acceptance 4): збережено +18135550142 → WT on → ввести (205) 555-0144 → WT off → Save. Показує «AutoMatch updated» з новим номером у полі, а в БД лишився старий: при off FE не шле `phone`.
- R4 · jira · Artem Karmanov · 2026-10-31 — AC 20 (UX acceptance 4): звичайне поле програми і WT з телефоном, який BE відхиляє → Save. Перший запит (поля програми) проходить, другий (WT) падає. Адмін бачить лише помилку WT, а «Phone Number Verified» / «Daily budget» уже записані.

## Чиє це
Змішано. R2, R3, R4 і частина R1 (захардкоджене 8–21 в адміна) — наші: так вирішив r1-план (`r1/plan.md` :20, :56, крок 11), так написано в коді `2727499ce`. Решта R1 (глобального вікна нема) — не наша: 29.10 Сергій вирішив брати години з AutoConnect покупця, 01.11 підтвердив, бекенд зробив так само (Oleksii 30.10, «deliberate deviations» п. 2–3). Але AC 22/23 в ISTL-7896 ніхто не переписав — 01.11 Oleksii окремо просить Сергія це зробити.

Стан на `origin/dev` (merge r2 `7cf761930`):
- R1 — вирішено на гейті й закрито кодом: `18ee1c083` прибрав глобальне вікно, години = AutoConnect покупця, рядок годин в адмін-діалозі схований. Відкрито: AC 22/23 у тексті ISTL-7896 (це Сергій). Адмінський маршрут BE-1 `GET /api/v2/user/admin/auto-connect-preferences/:userId` (istl-monorepo #119) у FE ще не підключено — на dev grep не знаходить жодного виклику.
- R2 — **відкрита FE-робота.** `44f577242` лише перестав підставляти «locked» у поле. Маршрут розкриття `GET /api/users/sensitive/:userId?type=phone` (Oleksii BE-2 01.11) на dev не викликається ніде (`git grep users/sensitive origin/dev` порожній).
- R3 — виправлено в `44f577242`: `payload()` тепер шле `phone: isUsE164(e164) ? e164 : null` завжди, раніше `...(enabled && isUsE164(e164) ? { phone: e164 } : {})`. BE-4 підтверджено тестами (ispeedtolead-be #968).
- R4 — вирішено: атомарного збереження у v1 не буде (Oleksii BE-3 01.11; `r2 state.md` — «note: research settled — AC 20 атомарність: не у v1»). У `44f577242` WT зберігається першим, а частковий збій модалка називає прямо: «Warm transfer settings were saved, but the other program fields were not: …».

## Втеча 1 · not-ours · AC 22/23 описують глобальне вікно, яке скасували 29.10 / 01.11
- де мали зловити: не в нашому процесі. Рішення Сергія 29.10 є в r1 (`r1/round.md` — `plan gate: Other — відповіді Сергія: … Q3 години — з AutoConnect юзера, один номер`), а ISTL-7896 «Additional acceptance criteria» 1–2 після цього не змінилися.
- доказ: `work/ISTL-7895/ticket.md` (Oleksii 01.11) — «The ISTL-7896 description still has AC 22/23 (a global calling-window setting). After the agreement of 1 Nov … these ACs should be rewritten, otherwise QA will keep failing them.»
- чому пропустили: рішення людини, яке відходить від AC, лишилось у нашому `state.md` і FE-Impact, а в Jira не потрапило. QA тестує за Jira.
- тип: gap
- урок: немає — оновити AC може лише PM. У r2 це вже зроблено: research gate 01.11 («Сам напишу Artem; у FE-Impact записати: … AC 22/23 ISTL-7896 про глобальне вікно застарілі»), а L-121 показує на гейті FE-Impact рішення людей і відкриті питання.
- спрацювало б: ні → урок не пропоную
- існуючий урок: L-121 (з'явився 30.10, вже після відправки r1). Ще планер, Hard rule 3 (`agents/planner.md:21-24`), і qa-cases, Read 1 (`agents/qa-cases.md:18-22`), — обидва правила прямо називають цей кейс

## Втеча 2 · plan · адмін бачить «8:00 AM – 9:00 PM» за замовчуванням, хоча маршруту для годин нема
- де мали зловити: Plan, рядок контракту «Години дзвінків (AC15)». Адмінського маршруту на години власника не існувало, і план це знав.
- доказ: `r1/plan.md` :56 — «Адмін-діалог: години **власника програми** — admin-read у BE нема … (мок у `?wt_mocks=1`, `page.route` в e2e …). `null` / помилка → речення за замовчуванням «8:00 AM – 9:00 PM»». Потім `r1/round.md` — `ship gate: Спершу виправити — зняти мок-шар (fix-list round 11 …)`. Без мока кожен адмін бачив лише речення за замовчуванням.
- чому пропустили: для маршруту, якого нема, план дав запасне значення, яке читається як справжнє. Поки був мок, екран виглядав правильно. Коли мок зняли перед push, перевірки, що саме тепер показує екран, ніхто не призначив.
- тип: gap
- урок: немає. Це той самий клас, що й «поле, якого BE не приймає», і його вже покриває `agents/planner.md:35-37` (рядок контракту, якого BE не дає → Steps або Open questions). Мок-шар як практику прибрало схуднення 01.11. `18ee1c083` зробив правильний варіант: рядок схований, поки маршрут не з'явиться.
- спрацювало б: ні → урок не пропоную (окреме правило про запасні значення було б додаванням, а не заміною)
- існуючий урок: немає

## Втеча 3 · plan · `user.phone` в адмінській відповіді замаскований «locked», а контракт і кейси вважали його справжнім номером
- де мали зловити: Plan, таблиця контракту. AC9 залежить від наявного читання `GET /subscriptions/id/:id` → `user.phone`, а маскування видно в коді BE (`lockUserInResponse.js`).
- доказ: `r1/plan.md` :25 — «AC9 «Профільний телефон → +18135550142 у полі» → this round: без змін логіки». У `r1/plan.md` § Реальний контракт (:42-57) рядка для `user.phone` нема. `r1/scenarios.md` :34 стабить відповідь сам: «`GET /subscriptions/all` з програмою без `warm_transfer` і `user: { _id, phone: '(813) 555-0142', name }`». У жодному артефакті r1 grep не знаходить `lockUser` / `locked`.
- чому пропустили: контракт описував лише нові записи й нові маршрути. Наявне поле, яке FE читає для нового AC, вважали відомим, а кейс підставив його форму сам. Verify і e2e бігли на `page.route`, тому справжньої відповіді не бачили. У r2 це ще раз списали на дані: `r2 state.md` — «implement stopped — green: AC9 — FAILED-рядок через дані dev (+11234567345 не US), не код».
- тип: adherence. Тоді правила не було, тепер воно є: `agents/planner.md:35-37` — «every field the FE sends or reads … what the BE does with it (stores, masks, ignores, validates) … A field the BE … masks («locked») … is the bug QA would find», і `agents/qa-cases.md:27-29` — «what it masks»
- урок: немає — правило з'явилося в схудненні 01.11 саме після цього повернення, і стоїть там, де його читають у потрібний момент (крок Do 3 планера, Read 4 qa-cases)
- спрацювало б: так, вже чинним правилом. Нового не пропоную
- існуючий урок: немає (правило прийшло комітом `e093463`, а не уроком)

## Втеча 4 · plan · вимкнення WT не шле телефон, хоча форма показує новий номер як збережений
- де мали зловити: Plan. AC4 («Turning warm transfer off keeps the phone») прочитали як «не слати `phone` при off». UX acceptance 4 ISTL-7896 («Validation or save failures don't show the change as saved») не потрапив у список AC плану.
- доказ: `r1/plan.md` :20 — «AC4 … FE шле `{ enabled: false, topup_only }` без `phone`». Крок 15: «тогл off → `payload()` без `phone`; контрол `phone` не очищується (disabled)». `r1/plan.md` :16 — «AC1–AC13 = ISTL-7896 п. 1–13, AC14–AC16 = ISTL-7896 «Additional» 1–3» (UX acceptance 1–5 у переліку нема). `r1/research.md` :107 — «Реальні AC — у дочірніх тікетах (7896: 13 AC …)». Кейс `r1/scenarios.md` :71 перевіряє саме тіло «без `phone`», а :73 бере набраний номер, але «без Save».
- чому пропустили: AC брали лише з нумерованого списку, тож UX acceptance (для QA це AC 17–20) лишився поза планом. Без нього ніхто не спитав, чи збігається те, що форма показує після Save, з тим, що пішло в БД. QA пронумерував UX acceptance підряд з AC і з п. 4 отримав і R3, і R4.
- тип: gap
- урок: кожен список приймання тікета (UX acceptance, Additional) — це AC у нумерації QA, і кожен його пункт отримує QA-кейс
- зміна: replace · `.claude/agents/qa-cases.md` § Read п. 2 + § Write, рядок `Запит`/`БД` — «every AC» розписано на кожен список приймання в нумерації QA; з п. 2 прибрано дужку про автора й дату, з рядка `Запит`/`БД` — хвіст з історією · −6 B
  ```
  -2. `work/<KEY>/ticket.md` — the description, every AC, and EVERY comment: a later comment that changes an AC IS
  -   the AC now (name the comment's author and date in the case). Two people who say different things → do not
  -   pick: write the case for each reading and mark it `❓ суперечність: <хто> vs <хто>` — the plan gate asks it.
  +2. `work/<KEY>/ticket.md` — the description, every acceptance list (UX acceptance, Additional — each item an AC,
  +   in QA's numbering) and EVERY comment: a later comment that changes an AC IS the AC now. Two people who say
  +   different things → do not pick: write the case for each reading and mark it `❓ суперечність: <хто> vs <хто>` — the plan gate asks it.
  @@ § Write
  -- `Запит` and `БД` are filled whenever the feature saves or loads anything — that is where QA found our bugs.
  +- `Запит` and `БД` are filled whenever the feature saves or loads anything.
  ```
  Історія — у `.claude/rationale/qa-cases.md` § L-122. Правило може закінчуватися `(L-122)`.
- спрацювало б: так. QA вивів R3 і R4 з одного пункту — UX acceptance 4. Як P1 з `Екран` + `БД` він дає кейс «збій або пропущене поле → форма не показує зміну як збережену». Кейс на номер, набраний перед off, з Save і `БД warm_transfer.phone` впирається в R3. Кейс на WT-відмову після звичайного поля з `БД` впирається в R4. Кейси пише qa-cases наосліп до плану, тож рішення плану «без `phone` при off» людина побачила б поруч із кейсом, який йому суперечить.
- існуючий урок: немає

## Втеча 5 · plan · збереження програми розбито на два запити, і частковий збій мовчить
- де мали зловити: Plan, крок 11 (план сам розбив одне Save на основний PATCH + WT-PATCH). Цей ризик назвали двічі, і обидва рази його не взяли.
- доказ: `r1/plan.md` :75 — «після успішного `update(data, id)` (:300) — … `switchMap(main => subscriptionsService.updateWarmTransfer(…))` … помилка WT-запиту → `child.setServerError(err.error)` + `showError(err.error.message)`». `r1/plan-critic.md` :84 — «AC2 · missing-scenario — Немає Then для випадку, коли адмін закриває діалог після часткового збереження. Основний PATCH уже 200, а WT-PATCH упав …». `r1/review.md` :132 (🟡 Non-blocking, не спростовувалось) — «Якщо основне збереження програми вдалося, а збереження WT впало, успішний результат main губиться …». Кейс `r1/scenarios.md` :67 записує «`PATCH /subscriptions/<id>` → 200, `PATCH …/warm-transfer` → 400 … Then модалка з цим message», але без `БД` для основних полів.
- чому пропустили: план розбив Save на два запити й описав лише помилку другого. Що станеться з першим, ніхто не спитав. Критик і рев'юер ризик назвали, але як «пропущений сценарій» і 🟡 він не став питанням до людини на гейті: «зберегти частину чи нічого» — продуктове питання, а гейт його не показав.
- тип: adherence. Тоді правила не було, тепер воно є: `agents/planner.md:38` — «One save that becomes two requests is a contract question too (what if the second fails?)», `agents/qa-cases.md:12-14` — «a save split into two requests»
- урок: немає окремого. Чинне правило (`e093463`) стоїть у кроці контракту, а зміна з втечі 4 дає P1-кейс з UX acceptance 4 з `БД` на основні поля. Це той самий механізм.
- спрацювало б: так, чинним правилом плюс заміною з втечі 4
- існуючий урок: немає

## Регресійний QA-кейс для фіксу
Наступний FE-фікс — R2, маршрут розкриття телефону.
- Хто: адмін з `users_list` і `subscriptions_update`. Покупець з телефоном профілю +14774347377 і програмою без `warm_transfer.phone`. `GET /api/subscriptions/id/:id` віддає `user.phone: "locked"`.
- Кроки: 1. `/auto-match/<id>` → Settings. 2. Увімкнути «Enable warm transfers». 3. Нічого не вводити. 4. Save.
- Екран: після кроку 2 поле «Receiving phone» = «+14774347377», його можна редагувати. Слова «locked» на екрані нема. Якщо маршрут розкриття відповів помилкою, поле порожнє, а Save заблоковано до валідного номера.
- Запит: рівно один `GET /api/users/sensitive/<userId>?type=phone` → `{ value }`, і лише коли водночас: тогл on, поле порожнє, `user.phone === 'locked'` (BE-2). Для програми, у якої телефон уже збережений, запиту нема. На Save — `PATCH /api/subscriptions/<id>/warm-transfer` з `{ enabled: true, phone: '+14774347377', topup_only }`.
- БД: `subscriptions.<id>.warm_transfer.phone = '+14774347377'`, `warm_transfer.enabled = true` (читати лише на читання).

## Без уроку
- Втеча 1 — не наша: AC може переписати лише PM, а гейт FE-Impact уже показує рішення людей (L-121).
- Втеча 2 — один випадок. Мок-шар прибрано зі схудненням 01.11, а правило контракту про відсутнє в BE поле покриває і відсутній маршрут.
- Втечі 3 і 5 — правила (маска «locked», одне Save на два запити) з'явилися в `agents/planner.md` / `agents/qa-cases.md` 01.11 після саме цих повернень. Ще одна копія тексту їх не посилить.
