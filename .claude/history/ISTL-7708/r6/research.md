---
ticket: ISTL-7708
generated: 2026-10-28T10:21:10+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-28T10:21:10+00:00_

ISTL-7708 · Task · FE In progress · Dmytro Ovcharenko → — (assignee знято автоматикою Jira 2026-10-28; Assigned FE: Ilya Bielov)
parse: FULL (first parse)
title: Одна система іконок: єдиний sprite, заміна mat-icon / FontAwesome / app-svg-icons, lint-правило
body: Звести 14 sprite в один версіонований icons.svg, замінити app-svg-icons, mat-icon і FontAwesome на app-icon, прибрати шрифти й додати lint-правило. Після шипу кроку 5 (PR #958) QA дала фейл-лист.
   - Статус: Кроки 1–5 і lint-правило змерджені в dev п'ятьма PR, у main ще ні. 2026-10-28 Anna Kurkotova повернула тікет (лейбл Reopen). Передісторія: ISTL-7705 (admin boundary, PR #920), ISTL-7699 (шрифти). Повернення: Anna Kurkotova 2026-10-28 — цитата `\f10d` лишилась CSS-псевдоелементом `blockquote:before` (`styles.scss:460–476`), а іконки check-circle `\f058` нема ніде, бо PR #956 видалив `.subscription-description` і `SubscriptionsService.description`.
   - Критерії приймання: 1) 0 `file=` у app-icon, 1–2 файли sprite · 2) Весь набір 120–180 KB (за коментарем 10-26 тепер ≤290 KB, AC не оновлено) · 3) Один запит icons.svg за сесію · 4) Кожне name= має symbol, кожен symbol використано · 5) 0 app-svg-icons · 6) 0 mat-icon, немає Material Icons у index.html · 7) Lighthouse без fonts.googleapis.com/icon · 8) 0 FA-класів поза *-old, немає assets/fontawesome · 9) У Network немає FA-файлів · 10) Мапа fa-* → symbol закомічена · 11) ng build --stats-json: чанки менші · 12) <svg> і file= дають warning, правило в CLAUDE.md · 13) Смоук усіх екранів · 14) lint, test, build:prod зелені.
   - Рішення: **Ilya Bielov: норма sprite** → Dmytro Ovcharenko: ≤290 KB, один файл (231 506 B на гілці, ≈243 KB на dev); порядок із ISTL-7715: крок 5 першим.
   - Пул реквести: [#922](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/922) — перший PR: один sprite з хешем у назві · [#938](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/938) — крок 2: app-svg-icons на app-icon · [#941](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/941) — крок 3: mat-icon на app-icon · [#956](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/956) — крок 4: FA у user-facing коді · [#958](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/958) — крок 5: FA з admin і старої картки, lint-правило
context: 1 note(s) honored → research.md § analysis ### 🆕 Context judgment 2026-10-28 (файл Anna прочитано й зіставлено з AC і коментарем 10-26)
🔴 signals: Anna Kurkotova 2026-10-28 — фейл-лист після шипу, лейбл Reopen; реальні дефекти: `\f10d` лишився CSS-гліфом, `\f058` зник; зайві зміни в lead-detail-old (PR #938) і scss shared admin (PR #958)
❓ uncertainties: 7
   1. href `./media/icons-<hash>.svg#name` і відсутність `?v=<hash>` (пп. 1–2 Anna): порушення чи еквівалент? (default: прийняти хеш в імені, оновити формулювання кроку 1)
   2. Symbol `year` відсутній, шаблон використовує `lead-year`, AC4 вимагає «кожен symbol використано» (default: не додавати, виправити перелік кроку 2)
   3. Розмір sprite 243 KB проти AC2 120–180 KB (default: оновити AC2 до ≤290 KB за коментарем 10-26, пункт закрити)
   4. `\f10d` у `blockquote:before` і check-circle `\f058`: не підтверджено в браузері, FA-шрифт, ймовірно, уже прибрано (default: замінити на app-icon або прибрати свідомо; перевірити, чи `.subscription-description`/`description` справді мертві, інакше повернути)
   5. Зміни понад межі: `iconName`/`LEAD_DETAIL_ICON`/`lead-detail.icons.ts` у lead-detail-old, `word-break` і видалені правила для `i` у `selected-user-selection.component.scss` (default: відкотити до механічної заміни; пункт 7 Anna про ISTL-7705 — застарілий виняток, не дефект)
   6. REQ-номери Anna не з AC тікета (там пункти 1–14), імовірно з FE-IMPACT/тест-плану (default: вважати орієнтиром)
   7. Assignee знято автоматикою, власник повернення не визначений (default: Ilya Bielov)
design: мокапа немає, 0 QA-скріншотів (вкладення: фейл-лист md та FE-IMPACT md)
PR: #958 MERGED → dev · #956 MERGED → dev · #941 MERGED → dev · #938 MERGED → dev · #922 MERGED → dev
completeness: all green
gate: NEEDED (🔴 повернення від QA, 7 відкритих невизначеностей, конфлікт скоупу: опис/AC застарілі проти коментаря 10-26 і реалізації)
artifacts: work/ISTL-7708/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-28T10:19:03+00:00_

### 2026-10-28T10:19:03Z — user context
Перевір файл від Anna Kurkotova

## section: analysis
_updated: 2026-10-28T10:20:07+00:00_

### 3.1 Критичні сигнали
🔴 Anna Kurkotova, 2026-10-28 (<7д): список фейлів для дева (`ISTL-7708-fails-for-dev.md`) — 5 невідповідностей вимогам і 3 «понад межі». Лейбл `Reopen`, статус «FE In progress». Це повернення після шипу 2026-10-27 (PR #958): тікет не готовий.
Повернення за змістом: (а) glyph цитати `\f10d` лишився CSS-псевдоелементом `blockquote:before` (`styles.scss:460–476`); (б) іконки check-circle (`\f058`) більше нема ніде — видалено разом зі стилем `.subscription-description` і полем `SubscriptionsService.description` (PR #956).
Інших стоп-слів у коментарях немає. Slack-огляду немає.

### 3.2 Конфлікти скоупу
Скоуп конфліктує сам із собою, і людина має вирішити, що з цього «правда».
- Опис і AC не оновлені після домовленості 2026-10-26 з Dmytro. AC2 каже 120–180 KB, коментар — ≤290 KB (231 506 B на гілці, ≈243 KB на dev). Літерально норма виконана, QA бачить суперечність через застарілий AC.
- «Out of scope» опису: *-old файли (6 FA) лишаються недоторканими до A/B-рішення. Коментар 2026-10-26 прямо включає «the old lead card» у крок 5, тож зміни `lead-card-old`, `lead-buy-button-old`, `lead-status-old` (пункт 6 Anna) покриті домовленістю, але `lead-detail-old` з `iconName = computed(...)`, мапою `LEAD_DETAIL_ICON` і новим `lead-detail.icons.ts` (PR #938) — вже не «механічна заміна». Це перевищення навіть над домовленістю.
- Коментар 10-26 обіцяє, що в shared admin-компонентах для ISTL-7715 змінюються лише рядки `<i>` → `<app-icon>`. Пункт 8 Anna (імпорт `IconComponent`, `word-break: break-word` і видалені правила для `i` у `selected-user-selection.component.scss`) цьому суперечить — зауваження обґрунтоване.
- Пункт 7 Anna (hot-jar-mode, offers, property-inquiries, property-subscription-list, order-edit, PR #956) не є дефектом: ISTL-7705 змерджений (PR #920, 2026-10-14), винятки в кроці 4 застаріли. Потрібне лише оновлення тексту тікета.

### 3.3 Декларація невизначеностей
❓ Чи є `href` = `./media/icons-<hash>.svg#name` порушенням REQ-4 і відсутність `?v=<hash>` порушенням REQ-5 (пункти 1–2 Anna)? Крок 1 називає `/assets/icons/icons.svg#…` і `?v=<hash>` як механізм, але AC1/AC3 (один файл, один запит, кеш) виконані хешем в імені файлу (PR #922, spec `icon.component.spec.ts:33` це свідомо перевіряє). Recommendation: прийняти хеш в імені як еквівалент, оновити формулювання кроку 1; не додавати `?v=`.
❓ Чи потрібен symbol `year` (пункт 3)? Крок 2 перелічує 8 назв, але шаблон `leads-filters.component.html:842` використовує `lead-year`, а AC4 вимагає, щоб кожен symbol був використаний. Recommendation: не додавати `year`, виправити перелік у кроці 2.
❓ Розмір sprite (пункт 4) — Recommendation: оновити AC2 до ≤290 KB за коментарем 2026-10-26 і закрити пункт.
❓ Glyph `\f10d` (quote-left) і check-circle (пункт 5) — найважливіше: крок 4 каже замінити всі 3 CSS-гліфи до видалення шрифту, AC8 вимагає 0 згадок. Якщо шрифт уже прибрано, цитата в `blockquote` показує порожній квадрат. У браузері не підтверджено (на досяжних сторінках немає `blockquote`, `/learning` дає 404). Recommendation: замінити `blockquote:before` на `<app-icon>` або явно прибрати гліф; для `\f058` перевірити, чи `.subscription-description`/`description` справді мертві (видалення поля сервісу виходить за вимоги кроку 4), інакше повернути.
❓ Пункти 6 і 8 (код понад межі) — Recommendation: відкотити `iconName`/`lead-detail.icons.ts` до механічної заміни; з `selected-user-selection.component.scss` прибрати `word-break`, лишити тільки заміну `<i>`.
❓ Чи правильно Anna привʼязала REQ-номери (REQ-4.1, REQ-11.8, REQ-35.1 тощо)? Вони не з тікета (AC пронумеровані 1–14), а з FE-IMPACT/тест-плану — звірити. Recommendation: вважати орієнтиром, а не вимогою тікета.
❓ Assignee знято автоматикою Jira 2026-10-28 — власник повернення не визначений. Recommendation: повернути Ilya Bielov (Assigned FE).

### 3.4 Де живе контент
Опис великий і містить повний план із 6 кроків; AC — у полі `Acceptance criteria` (14 пунктів). `Requirements` порожнє (лише заголовки). Свіжі вимоги живуть у коментарі Ilya 2026-10-26 (норма sprite, порядок мерджу з ISTL-7715) і у вкладенні Anna (`34322`). `34315` ISTL-7708-FE-IMPACT.md — наш власний артефакт.

### 3.5 Передісторія
Робота спиралась на ISTL-7705 (admin boundary, Done, PR #920), ISTL-7699 (self-host fonts, PR #885 — дозволив прибрати `<link>` шрифтів), ISTL-7707 (assets). Реалізація — 5 PR із однієї гілки: #922 (спрайт) → #938 (svg-icons) → #941 (mat-icon) → #956 (крок 4, FA у user-facing) → #958 (admin, старі картки, lint-правило), усі в dev. Коміт `095a5b3e7` додає lint-warning на inline svg. Блокує ISTL-7717 і інші; ISTL-7715 (OnPush) чекає на мердж кроку 5.

### 🆕 Context judgment 2026-10-28
Нотатка: «Перевір файл від Anna Kurkotova». Прочитано `attachments/34322_ISTL-7708-fails-for-dev.md` і зіставлено з AC 1–14 та коментарем 2026-10-26 про 290 KB.
- Пункт 4 (розмір): не дефект, AC2 лише застарів — треба оновити текст.
- Пункти 1–3: невідповідності кроку/назви, а не AC (див. ❓ у § 3.3), рекомендація — прийняти й виправити формулювання.
- Пункт 5: реальний пропуск кроку 4 / AC8 (`\f10d`; `\f058` зник разом із фічею).
- Пункти 6–8: 6 і 8 — реальні відхилення від «лише заміна» й обіцянки в коментарі; 7 — застарілий виняток.

## section: slack-sweep
_updated: 2026-10-28T10:19:42+00:00_

searched: 2026-10-28T10:25:00Z
queries: "ISTL-7708" · "sprite icon"
results: 39 (19 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-26 · DM: Ilya ↔ Dmytro Ovcharenko · **Ilya Bielov**: просить поправити AC2 на «≤ 290 КБ» (спрайт ~290 КБ на dev) і змержити адмінку до ISTL-7715 (OnPush)
- 2026-10-26 · DM: Ilya ↔ Yevhenii Lohinov · **Ilya Bielov**: «десь за хв 30 віддам це на тест»
- 2026-10-14 · DM: Ilya ↔ Dmytro Ovcharenko · **Ilya Bielov**: просить глянути першу частину, PR #922
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план — 7708 починати лише після мержу ISTL-7705 (ті самі файли); в адмінці спершу 7715 OnPush, потім 7708
### Деплої (#alerts-product-dev)
- 2026-10-27 · DEV · ispeedtolead-fe — деплой з ISTL-7708 (PR #958); також 2026-10-26 ×2, 2026-10-20 ×2

## section: summary
_updated: 2026-10-28T10:20:07+00:00_

→ Повернення від QA 2026-10-28: реальні лише `\f10d` у `blockquote:before` і зниклий `\f058`; інші пункти — застарілі формулювання, не код.

Пункти 1–4 і 7 — розбіжність тексту тікета з рішенням (хеш в імені файлу, 290 KB, ISTL-7705 змерджений); 6 і 8 — зайві зміни в lead-detail-old та scss shared admin.

## section: description
_updated: 2026-10-28T10:20:07+00:00_

→ Опис застарів: 120–180 KB, ?v=hash і "*-old недоторкані" розійшлися з реалізацією та коментарем 10-26; оновити перед повторним QA.

## section: custom-fields
_updated: 2026-10-28T10:20:07+00:00_

→ AC2 (120–180 KB) суперечить коментарю ≤290 KB; AC8 вимагає 0 FA-згадок, а CSS-гліф `\f10d` ще є; Requirements порожнє.

## section: comments
_updated: 2026-10-28T10:20:07+00:00_

→ Два коментарі: Ilya 10-26 змінив норму sprite на ≤290 KB і скоуп; Anna 10-28 — фейл-лист. Обіцянка «нічого, крім <i>» порушена в scss.

## section: dev-panel
_updated: 2026-10-28T10:20:07+00:00_

→ 5 PR (#922 · #938 · #941 · #956 · #958) змерджені в dev; ні з main, ні відкритих PR нема, повернення піде комітами на ту ж гілку.

## section: changelog
_updated: 2026-10-28T10:20:07+00:00_

→ Після 2026-09-29 AC і опис правили Dmytro/Anna, але AC2 не оновлено після домовленості 10-26; assignee знято автоматикою 10-28.

## section: attachments
_updated: 2026-10-28T10:19:42+00:00_

→ QA-фейли 1–3 FE-IMPACT пояснює як свідоме рішення; реальний борг — фейл 5 (quote-left, check-circle) і застарілий AC2 (120–180 KB).

- Фейл 4: FE-IMPACT дає ≤290 KB за коментарем 37402, а AC2 в описі досі 120–180 KB; QA мірив 243 KB на dev.
- Фейл 5: quote-left лишився CSS-маскою в styles.scss, check-circle видалено разом з description; QA бачить це як неповну заміну на <app-icon>.
- Фейл 3: symbol year нема, є input-year і lead-year; перевірте, чи REQ-11.8 не застарів.
- Пп. 6–8: REQ-23.6 застарів (ISTL-7705 змерджено 2026-10-14); пп. 6 і 8 — розширення скоупу в PR #938/#958.
- FE-IMPACT: рядок 134 обірваний, зламаний заголовок «## Entry points».

## section: related
_updated: 2026-10-28T10:19:41+00:00_

→ Ключовий звʼязок - 7705 Done зробив виняток кроку 4 застарілим (QA слушно); 7717 чекає на нас; нові тікети 7853/7854/7893 додають іконки поза планом.

Прогалини слайсу: тексти 7853/7854/7893 обрізані, висновки про їхні іконки - припущення.

## section: related:ISTL-7699
_updated: 2026-10-28T10:19:40+00:00_

→ Done: шрифти вже self-host, тож видалення Material Icons link (index.html:79) і FA link більше нічим не заблоковане.

## section: related:ISTL-7705
_updated: 2026-10-28T10:19:40+00:00_

→ Блокер Done: 9 файлів user-name/offers/order-edit тощо вже в pages/admin, тож виняток у кроці 4 застарів - це і є «obsolete» від QA.

Крок 4 виключав ці файли як «належать 7705»; після git mv вони під pages/admin і йдуть кодемодом кроку 5. Якщо в них лишились fa-* поза admin-кодемодом, це прогалина покриття, а не чужий скоуп.

## section: related:ISTL-7707
_updated: 2026-10-28T10:19:40+00:00_

→ Done: ті самі html (ngSrc) вже в dev; конфліктів не лишилось, лише ризик регресій на спільних шаблонах.

## section: related:ISTL-7715
_updated: 2026-10-28T10:19:40+00:00_

→ Dev Backlog: OnPush на 31 спільних admin-компонентах перетинається з кодемодом кроку 5 - домовитись про порядок чи одну гілку.

## section: related:ISTL-7717
_updated: 2026-10-28T10:19:40+00:00_

→ Не блокує нас, а чекає на нас: styles.scss переписується лише після кроку 4 (CSS-гліфи \f10d/\f058/\f00c); Dev Backlog, тож конфлікту поки нема.

## section: related:ISTL-7853
_updated: 2026-10-28T10:19:40+00:00_

→ Новий checkout у Test on dev: свіжі шаблони могли додати власні іконки/FA/mat-icon поза 14 спрайтами - перевірити на пропущені символи.

## section: related:ISTL-7854
_updated: 2026-10-28T10:19:40+00:00_

→ Ready for FE і чіпає user-name (shared, раніше винятковий для 7708): нова іконка Game Mode має йти через app-icon з icons.svg, не через FA.

## section: related:ISTL-7893
_updated: 2026-10-28T10:19:41+00:00_

→ Done: нові джерела лідів (Call Verified SMS/Facebook/Google) могли додати іконки в старі спрайти; після злиття перевірити, що символи є в icons.svg.

## section: git
_updated: 2026-10-28T10:19:50+00:00_

→ продовжуємо feature/ISTL-7708-one-icon-system-single-sprite: усі 5 PR (#922…#958) у dev, не в main — фікси QA лягають новим раундом на ту ж гілку.

- 8 комітів поверх main; останній — lint-правило 2026-10-27 (PR #958).
- У гілці також коміт ISTL-7857 (Andrii) — лише через dev-історію, не наш.

## section: slack
_updated: 2026-10-28T10:19:50+00:00_

→ поза Jira лише наш запит до Dmytro послабити AC2 до ≤290 КБ (26.10) — це відповідає п. 4 Анни: у Jira дозволили, а опис AC2 не оновили.

- План #istl-fe (29.09): 7708 після ISTL-7705 — Анна в п. 7 визнає це обмеження застарілим.
- Звіту Анни в Slack немає — лише коментар і файл у Jira 28.10.

## section: overall
_updated: 2026-10-28T10:20:58+00:00_

→ QA-повернення R1: справжній дефект лише п. 5 (цитата й check-circle без app-icon); пп. 1–4 — погоджені рішення, AC2 у Jira не оновили; пп. 6–8 — питання скоупу.

1. Фікс-раунд на тій самій гілці: цитата `blockquote:before` → іконка зі спрайту; check-circle — довести, що блок справді мертвий, інакше повернути.
2. Відповідь Анні по пп. 1–4 (хеш в імені файлу замість ?v=, lead-year, ≤290 KB) + попросити Dmytro оновити AC2.
3. Пп. 6–8 (lead-detail-old, scss shared admin, файли 7705): лишити й пояснити, або відкотити — рішення людини.
4. Перед планом — /dev-retro ISTL-7708 --return: чому п. 5 пройшов 5 раундів verify.
