---
ticket: ISTL-7896
generated: 2026-11-05T14:23:02+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-05T14:02:35+00:00_

ISTL-7896 · Task · Ready to test on prod · Sergey Maystrenko → Karmanov.artem0102
parse: DELTA (8 changes)
title: Налаштування warm transfer для AutoMatch — прибрати підказку під полем «Price»
body: Тікет уже на проді; нова вимога зі Slack — прибрати текст-підказку під полем «Price» у глобальних налаштуваннях AutoMatch → Warm transfer, бо ціну тепер рахують інакше (BE, Oleksii).
   - Статус: Ready to test on prod (було Test on dev) · епік ISTL-7895 Ready for Release · реліз ISTL-7954 (18.28.0) · фікс одразу на прод · FE-частину тікета вже зроблено раніше, за ключем у git слідів немає.
   - Критерії приймання: 1) адмін задає загальну ціну warm transfer у налаштуваннях AutoMatch · 2) решта 15 AC і UX-критеріїв без змін; AC про вікно дзвінків переписано 02.11 (години AutoConnect покупця).
   - Проблема: підказка «Total the buyer pays for a lead with a live transfer. The fee is total minus lead price; it is returned when no transfer happens. 0 turns warm transfer off for all programs.» описує стару модель ціни.
   - Рішення: **Sergey Maystrenko: чи прийнятний мовчазний пропуск ліда поза вікном дзвінків** → Sergey Maystrenko: «Хай буде» · **Вікно дзвінків** → Sergey Maystrenko 02.11: AC переписано під години AutoConnect покупця.
   - Пул реквести: [#119](https://github.com/iSpeedToLead/istl-monorepo/pull/119) — BE-маршрут годин AutoConnect покупця, змерджено в dev 01.11.
   - Коментарі: Karmanov 31.10: не про AC (QA FAIL, 7 пунктів) · Karmanov 01.11: ретест 54 PASS, 3 FAIL по вікну дзвінків · Sergey 02.11: змінює AC (вікно дзвінків) · Anna Kurkotova 02.11: не про AC (фінальний звіт).
context: 2 note(s) honored — 05.11: обсяг FE зведено до видалення однієї підказки; 31.10: коментар для Oleksii не публікую (read-only), лишаю основному циклу → research.md § analysis ### 🆕 Context judgment 2026-11-05T14:10:00Z
🔴 signals: —
❓ uncertainties: 3
   1. Опис (Copy, приклад $120+$180) описує стару модель ціни — чи міняти решту копі, чи лише одну підказку? (default: прибрати лише названу підказку, решту не чіпати до підтвердження Artem/Sergey)
   2. Підказка містить «0 вимикає warm transfer для всіх програм» — чи ця поведінка лишається? (default: FE не чіпає логіку, підтвердити в Oleksii)
   3. Де FE-код цього тікета, якщо git.md каже «комітів немає» (decision NEW), а тікет на проді? (default: знайти змердженим під іншим ключем/гілкою перед планом, база main)
design: мокапа немає (Figma 0), 6 QA-скріншотів зі старих FAIL
PR: #119 MERGED → dev (monorepo, BE)
completeness: all green
gate: NEEDED (3 відкриті невизначеності)
artifacts: work/ISTL-7896/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-05T14:23:02+00:00_

### 2026-10-31T18:58:00+02:00 — user context
Slack, Karmanov Artem (31.10, 18:31): накидав у коментах тікета; коли FE-частину зроблено — описати в коментарі Jira, що треба від Олексія (BE), щоб він теж дофіксив.

### 2026-11-05T16:01:38+02:00 — user context
Slack, Karmanov Artem 05.11 15:58 (DM): ціна за warm transfer має рахуватись інакше, ніж у тікеті — логіку списання переробляє Oleksii (BE), FE її не чіпає. FE: лише прибрати підказку під полем «Price» у Settings → AutoMatch → Warm transfer (текст «Total the buyer pays for a lead with a live transfer. The fee is total minus lead price; it is returned when no transfer happens. 0 turns warm transfer off for all programs.»). Таска вже на проді — фікс одразу на прод, коли буде готово.

### 2026-11-05T16:16:25+02:00 — user context
Slack, Oleksii Tupota 05.11 16:15 (відповідь на питання FE): warm_transfer_total_price тепер — НАДБАВКА поверх ціни ліда, як надбавка за hold на лідах. Приклади: лід 150 + wt 200 = 350; лід 222 + wt 111 = 333. Обсяг FE: прибрати підказку під «Price» в адмінці І переписати текст для покупця під нову модель (картка програми, редагування програми, вікно умов, результат warm transfer, приклад, «Lead price not below the total»). Чи 0 і далі вимикає warm transfer для всіх — Oleksii не відповів.

### 2026-11-05T16:23:02+02:00 — plan gate answers
Ціна 0: прибрати рядки про «0 вимикає warm transfer для всіх» (priceOff, хвіст priceRequired) — 0 тепер звичайна надбавка $0. Реліз: мерж у dev звичайним потоком. Опис тікета (стара модель): коментар у Jira на push-гейті «ціна тепер надбавка (Oleksii 05.11)».

## section: analysis
_updated: 2026-11-05T14:02:35+00:00_

### 3.1 Критичні сигнали
🔴 QA FAIL від Karmanov.artem0102 (31.10, активний, <7 днів): два коментарі, 6 скриншотів — QA каже «Кроме окна звонков … остались ещё 3 бага». Тікет має мітку `Reopen`, статус «Ready for FE», асайні перекинуто на Ilya Bielov 31.10.
- 🔴 AC 22/23 (вікно дзвінків): глобального налаштування вікна немає, в адмінці лише «Price». Адмін у ⓘ бачить захардкоджений текст «8:00 AM – 9:00 PM … (AutoConnect default)», `[callingHours]` у форму не прокинуто. Покупець бачить свої реальні години AutoConnect («9:00 AM – 6:00 PM ET, Mon–Fri») з підказкою «Change them in Profile → AutoConnect» — тобто може сам змінити вікно, що суперечить AC.
- 🔴 AC 9 (префіл телефону): адмінський `GET /api/subscriptions/id/:id` віддає замість телефону власника слово "locked" (`middlewear/lockUserInResponse.js`, право `users_list`). FE не може підставити номер — префіл у повноцінного адміна не працює ніколи.
- 🔴 AC 20 (UX 4, «збій не показується як збережений»): при вимкненні warm transfer FE не надсилає телефон; форма показує новий +12055550144, а в базі лишається +18135550142.
- 🔴 AC 20: збереження двома запитами — звичайні поля (Phone Number Verified, Daily budget) записуються, а запит warm transfer падає з «Another warm-transfer program of this buyer already uses this phone.»; адмін думає, що нічого не збережено.
- 🟡 Вікно публікації лідів (час штату ліда) і вікно дзвінків (години AutoConnect покупця + правила штату продавця) можуть не збігатися: лід поза вікном дзвінків іде без warm transfer мовчки (`outcome: 'skipped'`, `reason: 'outside_calling_window'`). QA окремо зазначає, що це вирішується не налаштуванням, а узгодженням вікон або відкладенням лідів.

### 3.2 Конфлікти скоупу
- Конфлікт «AC 23 проти задуму розробника»: QA пише, що за задумом реалізації години AutoConnect покупця і є вікном дзвінків, а AC 23 / D5 кажуть: вікно платформне, покупець його не змінює. Людина має вирішити, яке джерело істини.
- Тікет сам відсилає реалізацію вікна до ISTL-7897 («saved and used by new sales (ISTL-7897)»), але додаткові AC 22/23 у цьому тікеті вимагають глобальне налаштування й показ у формах. Межа FE/BE між 7896 і 7897 неясна.
- Нумерація AC: у описі «Additional acceptance criteria» мають номери 1–3, а QA посилається на AC 22/23 (наскрізна нумерація: 16 AC + 5 UX + додаткові). Відповідність: AC 20 = UX 4, AC 22 = додаткове 1, AC 23 = додаткове 2.
- Описові «Copy»: «fee for an attempted transfer is not refunded» — лише запропонована формулювання, не затверджена; фінальний текст має збігатися з комерційними умовами.

### 3.3 Декларація невизначеностей
❓ Чи вікно дзвінків — окреме глобальне налаштування (AC 22), чи години AutoConnect покупця — (QA: вони суперечать одне одному). Recommendation: за описом (Update 26 Oct (2) wins) — глобальне налаштування; прибрати підказку «Change them in Profile → AutoConnect» у блоці покупця; уточнити в Sergey/Ivan.
❓ Хто виправляє "locked" для телефону власника (BE змінює маскування для цього ендпоінта чи FE бере телефон з іншого джерела)? — (причина в `lockUserInResponse.js`, BE-частина, Assigned BE: Oleksii Tupota). Recommendation: BE віддає `user.phone` без маскування (або окреме поле префілу) для адмін-форми програми.
❓ Відсутність у FE вікна дзвінків, чи це FE-тікет або BE (ISTL-7897)? — (ISTL-7897 згадано лише неформально, у зв'язаних не підтягнуто). Recommendation: звірити ISTL-7897 перед планом.
❓ Збереження програми двома запитами не атомарне — «Another warm-transfer program of this buyer already uses this phone.» — (QA бачить часткове збереження). Recommendation: на FE надсилати одним запитом або спершу warm-transfer, і на помилці не показувати «updated»; вирішити з BE.
❓ Розбіжність вікон публікації й дзвінків (мовчазний пропуск) — (коментар QA, п. 1). Recommendation: винести в BE/продукт окремо, не блокує FE-виправлення AC 9/20/22/23.
❓ Дев-панель порожня, а git.md каже «комітів тікета немає» (decision: NEW), хоча QA вже тестує реалізацію на тестовому — (швидше за все, робота змерджена під іншим ключем/гілкою). Recommendation: перед планом знайти, де живе код warm transfer (FE), не створювати дубль.
❓ Жодного Figma/макета немає, UI-тікет — (Design links: 0). Recommendation: орієнтуватися на copy-розділ і скріншоти QA.

### 3.4 Де живе контент
`## Custom fields` порожні (лише Assigned BE/FE, Epic Link, шаблонний Requirements). Уся суть — в описі: Scope, Technical notes, 16 AC, UX acceptance (5), «Update 26 Oct (2)» з 3 додатковими AC (має пріоритет над попереднім). Реальні дефекти — лише в двох коментарях QA; скриншоти `ISTL-7896_AC-{9,20,22,23,7}_…_FAIL.png` — це самі вимоги/докази (AC-7 TC-7.3 — блок покупця; читає jira-captions).

### 3.5 Передісторія
Дочірній до епіка ISTL-7895 (Warm transfer v1, статус QA). Опис кілька разів переписано Sergey Maystrenko / Ivan Rieka 25–29.10: спершу контроль у покупця, 26.10 — лише адмін. ISTL-7793 (Done) переписав create/update у `autobuy.controller.js` — warm-transfer поля йдуть тими ж хендлерами. Суміжні: ISTL-7897 (вікно дзвінків), ISTL-7898 (sms_status = failed). Раніше FE-частину вже реалізовано (QA тестує), тож зараз це доробка за QA FAIL.

### 🆕 Delta judgment 2026-11-02T07:39:17Z
- Нове: ретест QA (Karmanov.artem0102, 01.11) — 58 кейсів: 54 PASS, 3 FAIL, 1 лише за кодом. Статус «Ready for FE» → «Test on dev», асайні знову на Sergey Maystrenko. У дев-панелі з'явився PR #119 (MERGED, monorepo): «[ISTL-7895] Admin route for a buyer's AutoConnect hours» — це BE-маршрут, що знімає "locked" для AC 9.
- Закрито (PASS після фіксів): AC 9/10/11 (префіл телефону), UX 4 — телефон при вимкненні та порядок збереження (спершу warm transfer, при збої решта не зберігається, є повідомлення про часткове збереження), UX 2 (однакові години в адміна й покупця). Тобто 🔴 про AC 9 і AC 20 зі 3.1 більше не активні.
- Не закрито: лише вікно дзвінків — TC 22.1, 23.1, 7.3 (AC 22/23, D5). Лишається 🔴-конфлікт скоупу: опис вимагає глобальне вікно й заборону змін покупцем, dev робить «години AutoConnect покупця».
- Суперечність з домовленістю 01.11: НЕ суперечить по суті — QA сам пише, що dev збігається з домовленістю 01.11, а опис не переписано (AC 22/23 + D5 застарілі). Нюанс джерела: QA посилається на коментар Oleksii в ISTL-7895, у workspace зафіксовано рішення Sergey (01.11) — авторство розходиться, не вирішую. QA ставить рішення Sergey: варіант 1 (переписати AC → 3 FAIL стають PASS) або 2 (глобальне вікно + заборона покупцю).
- Нове питання QA (не блокує): лід поза вікном дзвінків іде без warm transfer мовчки — чи прийнятно для v1.
- Нічого не перевідкрито; сам опис не змінювався.

### 🆕 Delta judgment 2026-11-05T14:10:00Z
- Закрито: 02.11 Sergey Maystrenko переписав AC (опис змінено), коментар «Хай буде» приймає мовчазний пропуск ліда поза вікном дзвінків для v1. Вікно дзвінків = години AutoConnect покупця — конфлікт скоупу про AC 22/23 і D5 знято, 🔴 про нього більше немає. Три FAIL (TC 22.1, 23.1, 7.3) стали неактуальними.
- Статус «Test on dev» → «Ready to test on prod», епік ISTL-7895 → «Ready for Release», реліз ISTL-7954 (18.28.0) «Ready to test on prod». Тобто код уже на проді. Додано фінальний звіт QA `34373_ISTL-7896-final-report.md` (Anna Kurkotova) — не мій зріз.
- Нове (з Slack 05.11, див. context): модель ціни warm transfer міняється, логіку списання переробляє Oleksii (BE). Для FE цього тікета — лише прибрати підказку під полем «Price» у Settings → AutoMatch → Warm transfer. Це нова вимога, у тікеті її немає; опис (Copy: «Warm-transfer total … Includes the lead price», приклад «$300 = $120 + $180») описує стару модель і тепер застарілий.
- Розбіжність: копі для адміна/покупця в описі («Warm-transfer total», умови повернення) може теж суперечити новій моделі; у Slack сказано прибрати лише одну підказку — решту не чіпати без підтвердження.

### 🆕 Context judgment 2026-11-05T14:10:00Z
- Нотатка Slack, Karmanov Artem 05.11 15:58: «ціна за warm transfer має рахуватись інакше … FE лише прибрати підказку під полем Price … фікс одразу на прод». Висновок: обсяг FE — одне видалення тексту «Total the buyer pays for a lead with a live transfer. The fee is total minus lead price; it is returned when no transfer happens. 0 turns warm transfer off for all programs.»; поле, валідацію й логіку не чіпати. Підказка «0 вимикає warm transfer» теж зникає — це зміна поведінки-документації, а не самої поведінки; варто підтвердити, що 0 далі працює.
- Нотатка Slack 31.10: «коли FE-частину зроблено — описати в коментарі Jira, що треба від Олексія». Цей шар лише читає Jira: коментар не публікую; чернетку для людини підготує основний цикл (/dev-push під gate).

## section: slack-sweep
_updated: 2026-11-05T14:02:21+00:00_

searched: 2026-11-05T16:05:00+02:00
queries: "ISTL-7896" · "warm transfer AutoMatch"
results: 30 (10 за ключем, 20 за назвою)
threads: 1
### Згадки (нові → старі)
- ~ 2026-11-05 · DM: Artem ↔ Ilya · **Karmanov Artem**: «в адмінці: Settings → AutoMatch → Warm transfer → поле «Price»» (де саме текст під полем, який треба прибрати)
- ~ 2026-11-05 · DM: Artem ↔ Ilya · **Karmanov Artem**: «виявилось що ціна за Варм трансфер має інакше рахуватись» (не так, як у тасці); текст під полем у глобал сетінгах прибрати
- ~ 2026-11-05 · #99-technical · **Oleksandr Kasianov**: відкрите питання по стейджу: без WARM_TRANSFER_RETELL_AGENT_ID усі перевірки WT = agent_not_configured, продажі йдуть як звичайні (ISTL-7898)
- 2026-11-01 · DM: Ilya ↔ Oleksii Tupota · **Ilya Bielov**: «зробив фікси і оновив імпакт файлик»; просить глянути коменти Артема в ISTL-7896
- 2026-10-31 · DM: Artem ↔ Ilya · **Karmanov Artem**: шле лінк на ISTL-7896 (QA-коменти в тікеті)
- 2026-10-30 · #99-technical · **Ilya Bielov**: ISTL-7895 можна брати на тест, імпакт-файл у тікеті
- 2026-10-29 · DM: Ilya ↔ Oleksii Tupota · **Ilya Bielov**: номер WT — у тікеті (D8) список, BE зберігає один номер; у треді Oleksii: «хай вже так і буде», Ilya: «+»
- 2026-10-29 · DM: Ilya ↔ Oleksii · **Ilya Bielov**: AC1 — провайдери списком у глобальних налаштуваннях vs тогл «Warm transfer friendly» (домовленість із Sergey 28.10)
- ~ 2026-10-26 · #istl-grooming · **Sergey Maystrenko**: грумінг ISTL-7895 о 16:00

## section: summary
_updated: 2026-11-05T14:02:35+00:00_

→ Тікет уже на проді; всі QA-FAIL закриті переписаними AC (02.11), лишилась нова вимога: прибрати підказку під «Price», бо ціну тепер рахує BE інакше.

## section: description
_updated: 2026-11-05T14:02:35+00:00_

→ Опис (Copy, приклад $120+$180) застарів щодо моделі ціни; AC про вікно дзвінків переписано 02.11, решті довіряти.

## section: comments
_updated: 2026-11-05T14:02:35+00:00_

→ Сергій 02.11 переписав AC і погодив мовчазний пропуск ліда, тож QA-FAIL 31.10–01.11 вже неактуальні.

## section: dev-panel
_updated: 2026-11-02T07:39:17+00:00_

→ PR #119 (monorepo, MERGED, → dev) — BE-маршрут годин AutoConnect покупця; закриває "locked" з AC 9, FE-PR у панелі немає.

## section: attachments
_updated: 2026-11-05T14:02:20+00:00_

→ Усі 6 QA-шотів FAIL: вікно дзвінків у тексті модалок суперечить глобальному адмін-вікну з опису; звіт (#7) фіксує це як неузгоджене REQ-2, рішення за PO.

Шот №3: глобальні налаштування мають лише Price, без вікна дзвінків. Шоти №1–2: текст про години (хардкод 8–9 / AutoConnect) у модалці.

## section: related
_updated: 2026-11-05T14:02:09+00:00_

→ Усі зв'язки закриті, а ціну/копію вже відкрито заново (requirements_changed) — ризик у розбіжності між тасками і реальним розрахунком Варм трансферу.

## section: related:ISTL-7793
_updated: 2026-11-05T14:02:09+00:00_

→ Блокер Done: target-area guard у autobuy.controller.js уже в main, warm-transfer поля додаються поверх нього, конфлікту немає.

## section: related:ISTL-7895
_updated: 2026-11-05T14:02:09+00:00_

→ Епік-батько: ціну warm transfer і умови копії задає він, але комерційні умови там ще 'proposed', тож текст під полем у settings може бути застарілим.

## section: related:ISTL-7954
_updated: 2026-11-05T14:02:09+00:00_

→ Релізний тікет 18.28.0 уже включає цей тікет; Ready to test on prod, тож правка тексту/ціни йде як фікс після релізу.

## section: overall
_updated: 2026-11-05T14:03:27+00:00_

→ Не лише підказка: фронт показує покупцю налаштування ціни як «загальну ціну з лідом» — якщо бекенд зробить його надбавкою, покупець побачить неправду.

- Artem (Slack, 05.11 15:58): ціну рахують інакше, логіку списання переробляє Oleksii; фронту — лише прибрати підказку під «Price» у Settings → AutoMatch → Warm transfer. Таска на проді, фікс одразу на прод.
- Oleksii (Slack, 05.11 16:01): налаштування публічне; якщо веб чи мобілка показують його як ціну warm transfer, після релізу там буде надбавка замість загальної ціни — просить FE перевірити.
- Код (origin/main): warm_transfer_total_price читає settings.service; копі покупця «Warm-transfer total: $X per eligible lead. Includes the lead price.», приклад «$X total = lead + fee», «Lead price not below the total», підпис «Warm-transfer fee» — у картці програми, редагуванні програми, поп-овері умов, результаті warm transfer і в адмінці.
- Відкрито: яка нова модель (надбавка поверх ціни ліда чи інше) і чи змінюється назва/зміст налаштування; без неї обсяг FE — лише підказка, а решта копі покупця лишиться під старою моделлю.
- Гілка: NEW від origin/main — код warm transfer уже в main (реліз 18.28.0), окремих комітів під 7896 немає; це правильна база для фіксу на прод.

## section: git
_updated: 2026-10-31T16:47:53+00:00_

→ код тікета вже є, але в гілці ISTL-7895 (у dev, не в main); нова гілка від main не містить нічого з того, що треба лагодити

- git.md: NEW — гілок і комітів із ключем ISTL-7896 немає.
- feature/ISTL-7895-warm-transfer-v1-ai-calls: 79 файлів / +5408 рядків над origin/main, серед них admin/settings/fpm-settings/warm-transfer-settings, providers/provider-warm-transfer, settings.service — саме те, що QA повернув.
- 7895 змерджено в dev (40159fb0b), у main його немає.
- worktree-setup.sh приймає лише гілки з ключем 7896: WORKTREE_BRANCH=гілка 7895 → ERROR.
- Варіанти: доробка в гілці ISTL-7895 (вести як ISTL-7895) або нова гілка від main з перенесенням усього коду 7895 — PR 7896 тоді тягне весь епік.

## section: slack
_updated: 2026-11-02T07:39:16+00:00_

→ нових рішень поза Jira з 31.10 немає: 01.11 Ilya передав Oleksii фікси й імпакт-файл, QA-коменти Артема лишаються в тікеті

- Номер для warm transfer: тікет (D8) — список номерів, BE (Oleksii) — один номер; озвучено 29.10.
- AC1: провайдери списком у налаштуваннях (тікет) vs тогл на картці провайдера (домовленість Ilya з Sergey 28.10).
