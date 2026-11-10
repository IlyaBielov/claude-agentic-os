---
ticket: ISTL-7918
generated: 2026-11-04T08:00:42+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-11-04T07:28:46+00:00_

ISTL-7918 · Task · FE In progress · Dmytro Ovcharenko → Ilya Bielov
parse: DELTA (2 changes)
title: Нова пагінація istl-pagination для таблиць istl-table і стрічки лідів
body: Замінити ngx-pagination `<pagination-controls>` на спільний компонент istl-pagination у 48 таблицях і в стрічці лідів, а page-стан тримати в URL.
   - Статус: Гілка feature/ISTL-7918-add-new-pagination-istl-table, 2 коміти (afc7e1510 фіча, 428ac2721 полірування, обидва 2026-11-02). PR #980 ще OPEN → dev. Передісторії немає (Dependencies: None). Старт: ngx-pagination 6.0.3 і стилі src/styles.scss:1488–1642. Рішення власника: нижче 768px панель не sticky, бо app-bottom-nav fixed.
   - Критерії приймання: 1) Sticky-бар на 1440px у /leads, Admin → Users, Lead Hub і MyCRM: діапазон ліворуч, пейджер у центрі, Go to page праворуч · 2) Список сторінок для 2 005 сторінок (1 2 3 4 5 … 2,005; 1 … 249 250 251 … 2,005; 1 … 2,001–2,005); при ≤7 сторінок без три­крапки · 3) 1024px: sticky без Go to page; 375px: не sticky, ≤5 слотів, без Go to page · 4) Go to page з 0, порожнім або понад останню показує помилку без запиту · 5) Refresh на сторінці 3 і Back 4 → 3 працюють · 6) ?page=999999 відкриває останню сторінку · 7) При збої запиту рядки лишаються, тост «Couldn't load page N. Try again.», попередня сторінка повертається в URL · 8) Зміна фільтра, пошуку чи сортування скидає на сторінку 1 · 9) Одна сторінка: лише діапазон; 0 результатів: без бару · 10) Bulk-bar над sticky-пагінацією · 11) Клавіатура, aria-current, axe 0 помилок · 12) grep `<pagination-controls` по 48 шаблонах і leads-list нічого не знаходить · 13) lint, test, build:prod проходять.
   - Рішення: **Ilya: Previous / Next у вузькому барі з текстом чи без** → Ilya: стрілки у вузькому барі, з текстом де вміщається (Slack, DM Dmytro, 2026-10-29) · **План-gate (2026-10-28)** → один PR із трьома комітами, a не три PR · AC11 axe доводиться Lighthouse-знімком у Review.
   - Пул реквести: [#980](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/980) — перший PR: нова istl-pagination на таблицях, стрічці лідів і AutoMatch, OPEN.
   - Коментарі: у Jira коментарів немає.
context: none
🔴 signals: —
🟠 Рев'ю в PR #980 (Dmitrovich2022, 2026-11-03): на одній сторінці має показуватись діапазон (AC9), istl-pagination.component.ts:98. Це зауваження до AC9, не повернення з QA. Повернення після 2026-11-02 (reopen, QA, лінкований Bug) у Jira не знайдено: PR ще OPEN.
❓ uncertainties: 4
   1. Дизайн лежить у pen.dev (pagination.pen), а не у Figma, вкладень-мокапів немає. Context-ноти дають вузли K2KGZ та i375jR, які можуть розходитися зі значеннями з тікета (default: читати .pen лише через pencil MCP, дизайн має перевагу, розбіжності йдуть у fix-round).
   2. Які саме сторінки «Lead Hub» і «MyCRM» перевіряються в AC1 (назви не зіставлено з маршрутами) (default: звірити зі списком istl-table сторінок у коді).
   3. Локалізація «Showing … of …» і тостів не згадана (default: англійські рядки як у тікеті).
   4. Чи потрібен sticky для homepage2, get-leads, bookmarks, leadfeed-frame (default: не sticky, лише новий вигляд, як сказано в описі).
design: 0 figma-лінків, мокапа немає (є лінк на pagination.pen у pen.dev); вкладення лише FE-IMPACT.md
PR: #980 OPEN → dev
completeness: all green
gate: NEEDED (4 відкриті невизначеності; рев'ю-зауваження до AC9 ще не закрите)
artifacts: work/ISTL-7918/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-04T08:00:42+00:00_

### 2026-10-28T16:00:32+02:00 — plan gate decisions
- Один PR у dev із трьома комітами в порядку тікета (компонент → 48 таблиць → стрічка), не три PR.
- Admin → Users і MyCRM: без нових e2e-доменів і durable-тестів; ці таблиці перевіряються руками в Review (борг e2e).
- /leads на телефоні: нижній відступ = нижнє меню + пілюля Sort/Filter + 8px (≈130px), щоб бар цілком видно; інші хости стрічки — формула тікета. Якщо замір не покаже перетину — без правки.
- AC11 axe: без @axe-core/playwright у e2e-репо; доступність доводиться Lighthouse accessibility-знімком у Review (десктоп · планшет · телефон).

### 2026-10-29T09:44:31+02:00 — user context
Передививсь уважно дизайн бо у нас є розміжності великі. Node ID: K2KGZ , Node ID: i375jR

### 2026-11-04T09:40:46+02:00 — retro-1
- Кроки: 1. /leads (покупець, > 5 сторінок), перейти на сторінку 5 кліком у барі, бар унизу вьюпорту; змінити фільтр (тип ліду), потім сорт. 2. Admin → Referrals `?page=3`, клік по заголовку колонки. 3. Admin → Game Mode subscriptions `?page=3` з фільтром, Clear filters. 4. Admin → Users, сторінка 1, прокрутити до бару, клік «3». 5. Admin → Users, фільтр на ≤ 24 результати.
- Екран: 1–3 — підсвічено сторінку 1, «Showing 1–24 of …», тосту «Couldn't load page …» немає. 4 — верх таблиці під хедером, вікно не на `scrollY 0`. 5 — «Showing 1–N of N users» без пейджера і без Go to page (якщо гейт лишить AC9 як у тікеті).
- Запит: 1 — рівно один POST /leads/all на кожну дію, `page: 1` з НОВИМ фільтром/сортом; другого запиту зі старими фільтрами немає. 2–3 — один GET списку з `page=1`. У URL на 1–3 немає `page`.
- БД: — (пагінація лише читає)

### 2026-11-04T10:00:42+02:00 — plan gate
AC9: одна сторінка → лише діапазон «Showing 1–N of N …», без пейджера і Go to page; 0 результатів → бару нема (рішення Ilya 04.11, як просив Dmytro; скасовує рішення review gate 02.11).
AC8: глобальний перемикач категорії на Upsales / Prices — не фільтр, сторінку не скидає.

## section: analysis
_updated: 2026-11-04T07:27:58+00:00_

### 3.1 Критичні сигнали
Немає: коментарів нуль, тікет створено й змінено сьогодні (2026-10-28), Slack-свіпу немає.

### 3.2 Конфлікти скоупу
Немає неявних конфліктів. Зафіксовано рішення власника: нижче 768px панель не sticky (через fixed app-bottom-nav), планшет sticky. Задачу описано як 3 окремі PR (компонент → 48 таблиць → стрічка лідів), але AC плоскі й не прив'язані до PR. AC 12 («grep ... returns nothing») охоплює лише 48 таблиць і leads-list; решта 23 шаблони свідомо лишаються зі старим виглядом.

### 3.3 Декларація невизначеностей
❓ Дизайн лежить у pen.dev (pagination.pen), а не у Figma, а вкладень немає — (Design links: 0 figma, 0 attachments). Recommendation: читати .pen лише через pencil MCP, а точні значення брати з описаних у тікеті токенів.
❓ Яка саме з 48 сторінок і які саме «Lead Hub» та «MyCRM» перевіряються в AC 1 — (назви не зіставлено з маршрутами). Recommendation: звірити зі списком istl-table сторінок у коді.
❓ Одне зі «Showing {from}–{to} of {total} {items}»: переклад/локалізація тексту та тостів не згадані — («Couldn't load page N. Try again.» англійською). Recommendation: англійські рядки як у тікеті.
❓ Не вказано, чи треба вмикати перерахунок sticky для сторінок без istl-table-bulk-bar та leadfeed-frame — («homepage2, get-leads, bookmarks, leadfeed-frame get the new look in the flow»). Recommendation: не sticky, лише новий вигляд.

### 3.4 Де живе контент
Усе в Description (Context / Changes / Out of scope / Technical notes) і Acceptance criteria (13 пунктів). Requirements — порожній шаблон.

### 3.5 Передісторія
Немає: Dependencies — None, пов'язаних тікетів і PR немає. Стартова точка — ngx-pagination 6.0.3 і стилі src/styles.scss:1488–1642.

### 🆕 Context judgment 2026-10-29T09:44+02:00
Нотатка: «Передививсь уважно дизайн бо у нас є розміжності великі. Node ID: K2KGZ , Node ID: i375jR».
- Висновок: людина бачить суттєві розбіжності між pagination.pen і реалізацією (implement r1, review r1 FAIL, fix r2 відкрито). Два node id — pen.dev-вузли, не Figma: у тікеті їх немає (0 figma-лінків), у ticket.md є лише лінк на весь файл pagination.pen.
- Я цей шар read-only і .pen не читаю (шифрований, лише через pencil MCP у головному циклі). Конкретні розбіжності не перевірено — це поза моїм зрізом.
- Вплив на скоуп: значення з тікета (36×36, radius 8, #FDEEEE/#F5B8B8/#D90000, ring #1D5FD1, 40% opacity) можуть розходитись з вузлами K2KGZ та i375jR; тоді дизайн має перевагу над текстом тікета — це конфлікт, який вирішує людина.
- Рекомендація: головний цикл читає обидва вузли через pencil MCP, зводить розбіжності зі списком у fix-раунді 2 і додає їх до fix-list, перш ніж далі правити код.

### 🆕 Delta judgment 2026-11-04
- Нове в дельті: вкладення `34375_ISTL-7918-FE-IMPACT.md` (генерується dev-impact.sh, не вимога) і PR #980 (OPEN → dev, 2 коміти, останній 2026-11-02). Коментарів у Jira, reopen і QA-дефектів немає.
- 🟠 Повернення з викликом `returning: yes` не підтверджено: у Jira після 2026-11-02 немає reopen, QA-коментаря чи лінкованого Bug. PR #980 при цьому ще OPEN, тож «shipped» стосується лише пуша гілки.
- 🟠 Рев'ю в PR (Dmitrovich2022, 2026-11-03): на одній сторінці має показуватись діапазон (AC9), `istl-pagination.component.ts:98` — зауваження до AC9, а не повернення з QA; його треба закрити перед мерджем.
- Статус Jira: FE In progress, що узгоджується з відкритим PR. Скоуп і AC не змінювались (опис правили лише 2026-10-28).
- Невизначеності з 3.3 лишаються відкритими; нових немає.

## section: slack-sweep
_updated: 2026-11-04T07:28:14+00:00_

searched: 2026-11-04T09:40:00+02:00
queries: "ISTL-7918" · "pagination istl-table"
results: 6 (3 за ключем, 3 за назвою — ті самі; 3 Jira-боти відкинуто)
threads: 0
### Згадки (нові → старі)
- 2026-10-29 · DM: Ilya ↔ Sergey Maystrenko · **Ilya Bielov**: шле лінк на тікет (4 відповіді в треді, без нових після ship)
- 2026-10-29 · DM: Ilya ↔ Dmytro Ovcharenko · **Ilya Bielov**: «З текстом чи без правильно?» — про Previous / Next у вузькому барі; рішення вже в state.md
- 2026-10-28 · DM: Ilya ↔ Dmytro Ovcharenko · **Dmytro Ovcharenko**: шле лінк на тікет
Після ship (02.11) у Slack нових згадок немає; повернення прийшло рев'ю PR #980 (Dmitrovich2022, 03.11).
### Прод-помилки (#production-errors, звіт 2026-11-04)
- `500` ×1/24 год · monolith `POST /api/leads/all` — ендпоінт стрічки лідів; один запит, на проді коду тікета ще немає — фон

## section: summary
_updated: 2026-11-04T07:27:58+00:00_

→ Заміна ngx-pagination на istl-pagination у 48 таблицях і стрічці; PR #980 ще OPEN, а рев'ю 2026-11-03 вимагає виправити AC9 (діапазон на одній сторінці).

## section: description
_updated: 2026-10-28T13:03:43+00:00_

→ Опис детальний і конкретний (розміри, кольори, правила), але дизайн лише за посиланням на pen.dev без вкладень.

## section: custom-fields
_updated: 2026-10-28T13:03:43+00:00_

→ 13 перевірюваних AC покривають адаптив, URL, помилки й a11y; Requirements порожній шаблон — не шукати там нічого.

## section: comments
_updated: 2026-10-28T13:03:43+00:00_

→ Коментарів немає, тож жодних уточнень чи рішень поза описом.

## section: dev-panel
_updated: 2026-11-04T07:27:58+00:00_

→ PR #980 відкритий у dev, 2 коміти (428ac2721, afc7e1510), без мерджу; це реалізація, а не реліз, і рев'ю за AC9 не закрите.

## section: changelog
_updated: 2026-10-28T13:03:43+00:00_

→ Опис і AC відредаговано автором сьогодні, до призначення на Ilya Bielov; свіжо, застарілого немає.

## section: attachments
_updated: 2026-11-04T07:27:56+00:00_

→ Єдине вкладення — наш власний FE-IMPACT (PR #980), не вхідний мокап: джерела дизайну від замовника тут немає.

Звіт сам фіксує відхилення від тікета (липка панель на телефоні <768px, без панелі при одній сторінці — AC 9); BE-потреб немає.

## section: git
_updated: 2026-11-04T07:28:47+00:00_

→ Продовжуємо feature/ISTL-7918-add-new-pagination-istl-table: 2 коміти в PR #980 (OPEN, CONFLICTING з dev), фікс рев'ю — третім комітом на ту саму гілку.

- у dev і main гілки ще немає, тож правки йдуть у той самий PR; конфлікти з dev (41) розв'язує /dev-merge у merge-коміті.

## section: slack
_updated: 2026-11-04T07:28:47+00:00_

→ Після ship у Slack тиша; повернення прийшло не звідси, а рев'ю Dmytro у PR #980 (03.11) — 5 обов'язкових пунктів і 4 побажання.

- прод-помилки: 1× 500 на POST /api/leads/all — фон, коду тікета на проді ще немає.

## section: overall
_updated: 2026-11-04T07:28:47+00:00_

→ Повернення: рев'ю Dmytro у PR #980 — 5 дефектів (скрол угору, зайвий запит, скидання сторінки, README) і відкрита суперечність щодо AC9.

- 🟠 суперечність двох людей, не вирішена: Ilya на review-gate (до 02.11) — «одна сторінка → бару нема»; Dmytro у PR 03.11 — за AC9 лишати «Showing 1–18 of 18», без пейджера. Питається на plan-gate.
- дефекти з рев'ю: 2) router.navigate без scroll:'manual' → вікно на [0,0]; 3) стрічка: зайвий getLeads при зміні фільтра на сторінці ≥2; 4) referrals sortIn і game-mode clearFilters без resetPage (AC8); 5) README про bulk-бар.
- побажання 6–9 (pendingPage, aria-live, Back після фільтра, видалення останнього рядка) — на вибір плану.
- невизначеності дайджесту 1–4 вже закрив попередній план і раунди рев'ю — не питаються.
- далі: /dev-retro ISTL-7918 --return, потім /dev-plan; мерж у dev — після фіксу.
