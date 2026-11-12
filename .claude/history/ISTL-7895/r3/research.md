---
ticket: ISTL-7895
generated: 2026-11-01T12:14:55+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-11-01T11:57:37+00:00_

ISTL-7895 · Epic · QA · Sergey Maystrenko → Unassigned
parse: DELTA (9 changes)
title: Warm transfer v1 — AI телефонує продавцю після продажу AutoMatch і з'єднує з покупцем
body: Епік у QA, усе змерджено в dev. Повернення R1–R4 від QA (ISTL-7896) частково закрито PR #977, але повторної QA-перевірки ще немає, а вимоги до годин дзвінків змінились.
   - Статус: епік у QA, мітка requirements_changed · FE #973 (30.10) і #977 (01.11) у dev, у main нічого · BE monorepo #114/#119/#120 і ispeedtolead-be #958/#968/#969 у dev · повернення R1–R4 з ISTL-7896 (31.10) · передісторія ISTL-7831, ISTL-7793, ISTL-7373.
   - Рішення: **Ilya: де брати телефон власника при "locked" (AC 9)** → Oleksii 01.11: BE не міняє, FE викликає reveal-роут `GET /api/users/sensitive/:userId?type=phone` (виконує FE) · **Ilya: атомарне збереження програми (AC 20)** → Oleksii 01.11: не в v1, покриває FE-модалка про частково збережене, буде follow-up тікет · **Вікно дзвінків** → за словами Oleksii, домовленість 1.11: години AutoConnect покупця (без профілю 8:00–21:00 у таймзоні профілю), у тікеті це не зафіксовано.
   - Пул реквести: [#977](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/977) — QA-раунд після #973: години дзвінків і збереження програми · [#973](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/973) — перший FE-PR: warm transfer v1 · [#119](https://github.com/iSpeedToLead/istl-monorepo/pull/119) — BE-1: адмін-роут AutoConnect-годин покупця · [#120](https://github.com/iSpeedToLead/istl-monorepo/pull/120) — повернення fee при відмові Callr · [#968](https://github.com/iSpeedToLead/ispeedtolead-be/pull/968) — тести телефону при вимкненні · [#969](https://github.com/iSpeedToLead/ispeedtolead-be/pull/969) — Callr dial status у вебхук.
   - Коментарі: Oleksii 01.11: змінює AC 22/23 (години = AutoConnect покупця), не підтверджує AC 9 і AC 20 на боці BE — суперечить опису · Oleksii 30.10: свідоме відхилення від опису щодо вікна дзвінків.
context: none
🔴 signals: повернення R1: AC 22/23 в ISTL-7896 суперечать домовленості 1.11 (Oleksii 01.11), QA знову їх завалить, поки Sergey не перепише; FE-фікс #977 / `18ee1c083` ще не перевірений QA · повернення R2 (AC 9) і R3 (AC 20): BE відмовився міняти, фікс лише на FE · мітка requirements_changed.
❓ uncertainties: 4
   1. Хто фіксує домовленість 1.11 (години = AutoConnect покупця) в описі епіка й AC ISTL-7896? (default: Sergey переписує AC 22/23 і розділ Setup опису)
   2. Чи прийнятно для v1, що лід поза вікном дзвінків продається без warm transfer і покупця не повідомляють (лише `skipped / outside_calling_window`; питання Artem)? (default: прийнятно, винести в follow-up; рішення Ivan/Sergey)
   3. Чи допустимо без атомарного збереження (BE-3 не робиться), коли Callr падає і зберігається лише частина форми? (default: так, FE-модалка + follow-up тікет від BE)
   4. Відкриті продуктові питання з тесту 28.10 (дзвінок після «wrong number», запис без повідомлення в штатах із двосторонньою згодою, fee при declined/opt-out) — хто вирішує? (default: поза FE, передати Ivan)
design: мокапа немає (0 figma-лінків); вкладення istl-7895-flow.png і ISTL-7895-FE-IMPACT.md (підписи ще пишуться)
PR: FE #977 MERGED → dev, #973 MERGED → dev; BE #120, #119, #114 (monorepo) і #969, #968, #958 (be) MERGED → dev
completeness: all green
gate: NEEDED (🔴 повернення R1–R3, відкриті невизначеності, конфлікт скоупу щодо вікна дзвінків)
artifacts: work/ISTL-7895/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-01T12:14:55+00:00_

### 2026-10-31T18:50:41+02:00 — user context
доробка QA FAIL з ISTL-7896: вікно дзвінків як глобальне налаштування (AC 22/23), префіл телефону (AC 9), телефон при вимкненні та атомарне збереження (AC 20); наприкінці коментар у Jira для Oleksii
(Дослідження ISTL-7896 31.10: work/ISTL-7896/research.md — дайджест, 6 QA-скріншотів, рішення: фікси в гілці feature/ISTL-7895-warm-transfer-v1-ai-calls; «locked» телефон — BE, Oleksii; ISTL-7897 — BE-продаж, AC 22/23 у 7896.)

### 2026-10-31T19:28:15+02:00 — plan gate decisions
Вікно дзвінків: FE r2 готуємо зараз, але в dev вливаємо лише разом із BE-правкою Oleksii (вікно застосовується в продажі, BE needs № 1) — без розбіжності «показане ≠ фактичне»; решта 3 фікси чекають того ж мержу.

### 2026-11-01T13:59:09+02:00 — research gate
FE-Impact має сказати: години дзвінків = AutoConnect покупця (Sergey 01.11); AC 22/23 ISTL-7896 про глобальне вікно застарілі. Лід поза вікном без warm transfer і без повідомлення покупцю — прийнятно для v1, follow-up.

### 2026-11-01T14:06:21+02:00 — retro-2
Наступний FE-фікс — R2, маршрут розкриття телефону.
- Хто: адмін з `users_list` і `subscriptions_update`. Покупець з телефоном профілю +14774347377 і програмою без `warm_transfer.phone`. `GET /api/subscriptions/id/:id` віддає `user.phone: "locked"`.
- Кроки: 1. `/auto-match/<id>` → Settings. 2. Увімкнути «Enable warm transfers». 3. Нічого не вводити. 4. Save.
- Екран: після кроку 2 поле «Receiving phone» = «+14774347377», його можна редагувати. Слова «locked» на екрані нема. Якщо маршрут розкриття відповів помилкою, поле порожнє, а Save заблоковано до валідного номера.
- Запит: рівно один `GET /api/users/sensitive/<userId>?type=phone` → `{ value }`, і лише коли водночас: тогл on, поле порожнє, `user.phone === 'locked'` (BE-2). Для програми, у якої телефон уже збережений, запиту нема. На Save — `PATCH /api/subscriptions/<id>/warm-transfer` з `{ enabled: true, phone: '+14774347377', topup_only }`.
- БД: `subscriptions.<id>.warm_transfer.phone = '+14774347377'`, `warm_transfer.enabled = true` (читати лише на читання).

### 2026-11-01T14:14:55+02:00 — plan gate r3
Години без AutoConnect prefs — у r3, як робить бекенд: і адмін, і покупець бачать «8:00 AM – 9:00 PM (<таймзона профілю>), every day — default» замість «not set yet»; без таймзони — як BE (buyerHours, warm-transfer-window.util.ts на origin/dev).

## section: analysis
_updated: 2026-11-01T11:56:52+00:00_

### 3.1 Критичні сигнали
- 🔴 31.10 (з user-context і дайджесту ISTL-7896): QA FAIL по дочірньому ISTL-7896 після релізу в `dev` (PR #973, 30.10) — це повернення: AC 22/23 (вікно дзвінків), AC 9 (префіл телефону віддає "locked"), AC 20 (телефон при вимкненні, збереження двома запитами).
- 🔴 Мітка `requirements_changed`; опис епіка змінено 30.10 (Sergey Maystrenko) — актуальна вимога про вікно дзвінків як налаштування.
- 🟠 Коментар Oleksii Tupota 30.10 (<7 днів, без пізнішого спростування): свідоме відхилення «No warm-transfer calling-window setting», години покупця з AutoConnect звужують вікно. Суперечить опису епіка та D5 (Sergey, 26.10).
- 🟠 Відкриті питання з живого тесту 28.10 (дзвінок після «wrong number», порожній call_analysis, voicemail як людина, відсутній запис/legal-рядок) — продуктові/AI, не FE.

### 3.2 Конфлікти скоупу
- Вікно дзвінків: опис епіка та D5 кажуть «платформне налаштування, покупець не звужує, години показуються покупцеві». Oleksii (30.10) реалізував протилежне: окремого налаштування немає, години покупця звужують вікно. QA (AC 22/23) стоїть на боці опису. Людина має підтвердити джерело істини; BE-частина (ISTL-7897) може змінюватись.
- Callr: опис — номер на кожне замовлення; Oleksii — номер на програму, призначає адмін. Це BE/адмінка, але впливає на FE адмін-форми програми.
- Кількість спроб (3 по 15 хв) проти нотаток 24.10 (2 по 3–5 хв) — вирішено на користь 3×15, конфлікту немає.

### 3.3 Декларація невизначеностей
❓ Вікно дзвінків — глобальне налаштування (опис, D5, QA) чи години AutoConnect покупця (Oleksii 30.10)? — (розбіжність у коментарі та описі). Recommendation: глобальне налаштування за описом епіка; прибрати підказку «Change them in Profile → AutoConnect», узгодити з Oleksii/ISTL-7897.
❓ Хто виправляє "locked" для телефону власника (`lockUserInResponse.js`)? — (QA AC 9). Recommendation: BE (Oleksii) віддає телефон без маскування для адмін-форми.
❓ Чи правильно FE зберігає програму двома запитами? — (QA AC 20). Recommendation: один атомарний запит або не показувати «updated» при збої warm transfer; узгодити контракт із BE.
❓ Після «wrong number» дзвінки тривають — продуктове рішення? — (Oleksii, open questions). Recommendation: поза скоупом FE, передати Ivan.
❓ Запис розмов без повідомлення в штатах із двосторонньою згодою — (Oleksii 29.10). Recommendation: юридичний ризик, не FE; зазначити у звіті.
❓ Макета немає, UI-тікет — (0 figma-лінків). Recommendation: copy-розділ ISTL-7896 + QA-скріншоти.

### 3.4 Де живе контент
Епік: уся суть в `## Description` та коментарях (рішення D1–D8, відхилення Oleksii). Custom fields порожні (AC/Notes немає). Вимоги до FE — у дочірніх ISTL-7896 і ISTL-7900; цей тікет сам по собі їх не містить. Діаграма — istl-7895-flow.png, вкладення ISTL-7895-FE-IMPACT.md.

### 3.5 Передісторія
- ISTL-7831 (Done) — пріоритет за ціною в AutoMatch, на якому тримається ранжування.
- ISTL-7373 (Done) — опт-аут AutoConnect, лог якого тихо відхилявся.
- ISTL-7793 (Done, з ISTL-7896) — база адмін-налаштувань.
- FE: PR #973 MERGED у `dev` 30.10 (11 комітів, останній `2727499ce` `feat(warm-transfer): warm transfer v1 on the BE contract`); гілка `feature/ISTL-7895-warm-transfer-v1-ai-calls` ще не в `main`. BE: monorepo #114, monolith #958 MERGED 30.10.

### 🆕 Context judgment 2026-10-31T19:00:00+02:00
Нотатка: «доробка QA FAIL з ISTL-7896: вікно дзвінків як глобальне налаштування (AC 22/23), префіл телефону (AC 9), телефон при вимкненні та атомарне збереження (AC 20); наприкінці коментар у Jira для Oleksii».
- Сприйнято як скоуп раунду; перевірено проти дайджесту ISTL-7896 і коментаря Oleksii 30.10: AC 22/23 прямо суперечить його пункту 2 «No calling-window setting» — найризикованіше місце, потрібне узгодження з ним ДО коду.
- AC 9: за дайджестом причина в BE (`lockUserInResponse.js`), FE-фіксу немає; залежить від Oleksii.
- AC 20: FE-фікс (слати телефон при вимкненні, один запит) — але одразу залежить від BE-контракту атомарного збереження.
- Коментар у Jira для Oleksii: ⛔ цей шар read-only, коментар не пишу; це крок людини через `/dev-push` під гейтом. Питання до Oleksii для чернетки: (1) вікно дзвінків як глобальне налаштування і хто його додає; (2) не маскувати телефон власника; (3) атомарне збереження.

### 🆕 Delta judgment 2026-11-01
- 🔴 Нова відповідь Oleksii Tupota 01.11 (BE-1…BE-5) знімає розбіжність щодо вікна дзвінків: за «домовленістю 1.11» години дзвінків = години AutoConnect покупця (BE-5: без профілю — 8:00–21:00 у таймзоні профілю, без таймзони — без ліміту покупця; сторона продавця діє завжди). Опис епіка («адмін задає години дзвінків») і AC 22/23 в ISTL-7896 застарілі; Oleksii просить Sergey їх переписати, інакше QA знову їх завалить. Домовленість 1.11 у самому тікеті не зафіксована — лише згадана в коментарі Oleksii.
- 🔴 Повернення не закрите: PR #977 (мерж у dev 01.11) і коміт `18ee1c083` (calling hours follow the buyer AutoConnect settings) закривають R1 на боці FE, але QA-перевірки ще не було.
- BE-2 (AC 9): BE нічого не міняє, маска «locked» навмисна. FE має сам викликати `GET /api/users/sensitive/:userId?type=phone`, лише коли warm transfer вмикають, поле порожнє і `user.phone === 'locked'`. Це відхиляє моє припущення з Context judgment 31.10 («BE віддає без маскування»).
- BE-3 (AC 20): атомарного збереження не буде в v1 (Callr-призначення номера); покриття — FE-модалка про те, яка частина збережена; буде follow-up тікет. Це рішення BE, а не людини-продакта — AC 20 треба переформулювати.
- BE-4: поведінка телефону при `enabled:false` закріплена тестами (ispeedtolead-be #968). BE-1: новий адмін-ендпоінт `GET /api/v2/user/admin/auto-connect-preferences/:userId` (monorepo #119). #120 — повернення fee при відмові Callr, #969 — Callr dial status у вебхук.
- Відкрите питання від Artem (QA) до Sergey/Ivan: лід поза вікном дзвінків продається без warm transfer, покупця не повідомляють (лише `skipped / outside_calling_window` на ордері) — прийнятно для v1?
- Вкладення `ISTL-7895-FE-IMPACT.md` замінено (34350 → 34360), зміст — відповіді на BE-1…BE-5.
- Передісторія доповнена: FE #977 (QA follow-up), BE monorepo #119/#120, ispeedtolead-be #968/#969.

## section: slack-sweep
_updated: 2026-11-01T11:56:46+00:00_

searched: 2026-11-01T13:58:00+02:00
queries: "ISTL-7895" · "warm transfer"
results: 40 (20 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-11-01 · DM: Ilya ↔ Oleksii Tupota · **Ilya Bielov**: «зробив фікси і оновив імпакт файлик, де написано що бекенду треба зробити» + просить глянути коменти Артема в ISTL-7896
- ~ 2026-10-30 · #99-technical · **Karmanov Artem**: «WarmTransfer я буду тестить» (тред Yevhenii Lohinov про овертайм: «доробити Buyer Lead і WarmTransfer якнайшвидше»)
- 2026-10-30 · #99-technical · **Ilya Bielov**: «Можна брати на тест» ISTL-7895, імпакт-файл і комент BE у тікеті (4 відповіді)
- 2026-10-30 · DM: Ilya ↔ Oleksii Tupota · **Ilya Bielov**: просить скинути імпакт-файл для QA
- 2026-10-29 · DM: Ilya ↔ Sergey Maystrenko · **Ilya Bielov**: питання — Magic Question показуємо покупцю в картці ліда чи лише адміну
- 2026-10-29 · DM: Ilya ↔ Vladyslav Khoroshykh · **Ilya Bielov**: прохання додати в агента Retell поля answered_name, address_confirmed, callback_time_text; набір значень seller_contact
- 2026-10-29 · DM: Ilya ↔ Oleksii Tupota · **Ilya Bielov**: на гілці BE лише warm_transfer_enabled (70aedc490); ендпоінту годин AutoConnect для адміна і GET подій нема
- 2026-10-29 · DM: Ilya ↔ Oleksii Tupota · **Ilya Bielov**: розбіжність зі спеком Олексія — список провайдерів у глобальних налаштуваннях (ISTL-7896 AC1) проти тогла «Warm transfer friendly» на картці (домовленість із Sergey 28.10); Resolve-діалог і earnings поза тікетом
### Деплої (#alerts-product-dev)
- 2026-11-01 · DEV · 5 деплоїв 12:23–13:44 з ISTL-7895 у Tasks (тексти постів порожні; FE-мерж PR #977 о 12:18)

## section: summary
_updated: 2026-11-01T11:56:53+00:00_

→ Епік Warm transfer v1 у QA: усе змерджено в dev (FE #973, #977), але опис і AC 22/23 застарілі після домовленості 1.11 про години AutoConnect.

Слід довіряти коментарям Oleksii 30.10 і 01.11 більше, ніж розділу про налаштування годин в описі. Повторна QA-перевірка R1–R4 після #977 ще не зроблена.

## section: description
_updated: 2026-11-01T11:56:53+00:00_

→ Опис каже «адмін задає години дзвінків», а реалізовано години AutoConnect покупця (коміт 18ee1c083) — розділ «Setup» треба оновити.

## section: comments
_updated: 2026-11-01T11:56:53+00:00_

→ Oleksii 01.11: BE-2 і BE-3 відхилено (телефон через reveal-роут, без атомарного збереження) — AC 9 і AC 20 перекладено на FE.

## section: dev-panel
_updated: 2026-11-01T11:56:53+00:00_

→ П'ять BE-PR (#119, #120, #968, #969, #958) і два FE (#973, #977) змерджені в dev, у main нічого — реліз ще не починався.

## section: changelog
_updated: 2026-11-01T11:56:53+00:00_

→ Опис правили 30.10, і сама ця правка розходиться з домовленістю 1.11; мітка requirements_changed досі стоїть.

## section: attachments
_updated: 2026-11-01T11:56:37+00:00_

→ Мокап один (блок-схема), плюс FE-звіт: merge у dev чекає BE-1 (адмінський маршрут AutoConnect-годин), а BE-2…BE-5 теж відкриті.

Звіт (34360) — не мокап, а опис уже зробленого; figma-макета немає, екрани йдуть за наявними компонентами.
BE-3: без warm_transfer у PATCH /subscriptions/:id збереження лишається частковим.
BE-5: бекенд мовчки ставить 8–21, а FE показує «not set yet» — розбіжність треба підтвердити.
Блок-схема (№1) і звіт узгоджені: eligibility, до 3 спроб, повернення fee на top-up.

## section: git
_updated: 2026-11-01T11:56:56+00:00_

→ продовжуємо feature/ISTL-7895-warm-transfer-v1-ai-calls: обидва PR (#973 30.10, #977 1.11) уже в dev, у main нема — нові фікси лише комітами зверху

- Останній коміт 18ee1c083 (1.11): години дзвінків за налаштуваннями AutoConnect покупця — відповідь на R1 частково.
- Ребейз на main заборонено: коміти вже в dev.
- Відкладено з мержу 1.11: раунд «8–21 як BE», e2e-гілка не запушена, dev-smoke не запускався.

## section: slack
_updated: 2026-11-01T11:56:56+00:00_

→ поза Jira нового рішення нема: 1.11 Ilya передав Олексію оновлений імпакт і коменти Артема з ISTL-7896; QA веде Artem Karmanov

- Деплоїв dev з ISTL-7895 за 1.11 — п'ять (12:23–13:44), після мержу PR #977.
- Відкрите з 29.10: поля Retell (answered_name, address_confirmed, callback_time_text) у Владислава — відповіді в Slack не знайдено.
- Прод-помилки ендпоінтів warm transfer не зачіпають.

## section: overall
_updated: 2026-11-01T11:57:46+00:00_

→ усе в dev, але 4 повернення QA (R1–R4) відкриті й не перевірені — спершу розібрати їх /dev-retro --return; ISTL-7896 AC 22/23 досі описують глобальне вікно

- R1 (вікно): години = AutoConnect покупця — погодив Sergey (ship gate 1.11), FE 18ee1c083 у dev; але AC 22/23 ISTL-7896 (Sergey) не переписані — Artem тестує за ними і знову завалить. Потрібна дія людини: попросити Sergey оновити AC.
- R2 (AC 9 телефон): Oleksii 1.11 — BE не міняє, FE має викликати reveal-роут GET /api/users/sensitive/:userId?type=phone — у FE цього ще нема, новий обсяг для FE.
- R3/R4 (AC 20): Oleksii 1.11 — атомарності у v1 нема; FE «чесне збереження» 44f577242 уже в dev — ймовірно закрито, retro підтвердить.
- Відкрите продуктове (Artem): лід поза вікном продається без warm transfer і покупця не повідомляють — нікого з рішенням ще нема.
- Відкладено з мержу 1.11: e2e-гілка не запушена, dev-smoke не запускався; раунд закрити /dev-close перед новим планом.
