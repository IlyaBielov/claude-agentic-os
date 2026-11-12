---
ticket: ISTL-7930
generated: 2026-11-05T08:50:51+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-05T08:34:52+00:00_

ISTL-7930 · Task · Ready for FE · Natalia Dirieieva → Ilya Bielov
parse: FULL (first parse)
title: [Support request] [MyCRM] Додати фільтр за типом ліда в таблицю замовлень
body: Додати у заголовок колонки Lead type таблиці замовлень MyCRM іконку фільтра з випадним списком (All lead types / Exclusive / Sale), що фільтрує всі замовлення користувача через BE-параметр.
   - Статус: Ready for FE · BE готовий — PR #978 змерджено в dev 04.11 · FE-гілок і комітів немає · передісторія: ISTL-7724 (колонка Lead type для користувачів, Done).
   - Критерії приймання: 1) Іконка фільтра в заголовку колонки Lead type відкриває випадний список із All lead types, Exclusive і Sale; обирається лише один варіант · 2) За замовчуванням вибрано All lead types · 3) Вибір Exclusive чи Sale одразу оновлює таблицю й закриває список · 4) Фільтр діє на всі замовлення користувача, а не лише на завантажену сторінку · 5) Фільтр використовує те саме значення, що й колонка (тип на момент покупки) · 6) Повернені (refunded) ліди входять у результат і показуються як зараз · 7) Коли фільтр активний, іконка підсвічена, над таблицею чип «Lead type: <тип>»; «×» на чипі або вибір All lead types повертає всі ліди · 8) Якщо збігів немає, таблиця показує «No leads match this filter.» із кнопкою «Clear filter» · 9) Вибір не зберігається: після перезавантаження знову All lead types · 10) Якщо колонку Lead type приховано в Customize Columns, фільтр теж прихований і показано всі ліди.
   - Рішення: **Timonin: як фільтрувати за типом на момент покупки** → Timonin: BE фільтрує за `order.lead_status` через `GET /api/orders/all?lead_status=exclusive|sale` до пагінації; без параметра або з порожнім — усі типи; також приймають `/api/orders/kanban` і `/api/orders/count`.
   - Пул реквести: [#978](https://github.com/iSpeedToLead/ispeedtolead-be/pull/978) — перший BE-PR : ISTL-7930 — фільтр за типом ліда в замовленнях, змерджено в dev.
   - Коментарі: Natalia Dirieieva 30.10: не про AC (лише скріншот) · Vladimir Timonin 03.11: підтверджує AC4, AC5, AC6 — BE готовий; ліди без типу чи з legacy Raw показуються лише під All lead types.
context: none
🔴 signals: —
❓ uncertainties: 5
   1. Мокап — лише посилання на claude.ai artifact, не Figma (default: орієнтуватися на скріншоти й AC, артефакт глянути вручну).
   2. Деплой BE #978 на DEV/PRODUCTION не підтверджений (default: перевірити перед тестом на живих даних).
   3. Таблиця може використовувати також /count і /kanban (default: передавати параметр лише там, де потрібно; для All — не передавати).
   4. Прихована колонка Lead type при активному фільтрі (default: не слати lead_status).
   5. Ліди без типу/Raw видимі лише під All lead types (default: прийняти як задумано).
design: мокап — claude.ai artifact (не Figma), 2 вкладення-скріншоти (опис і коментар Natalia) — підписи у звіті
PR: #978 MERGED → dev (BE, ispeedtolead-be)
completeness: all green
gate: NEEDED (5 відкритих невизначеностей)
artifacts: work/ISTL-7930/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-05T08:50:51+00:00_

План-гейт 05.11 (Ілля): на телефоні (картки <768px) над списком — окрема кнопка «Lead type» з тим самим меню; перемикання List → Board з активним фільтром скидає його на All.

## section: analysis
_updated: 2026-11-05T08:34:51+00:00_

### 3.1 Критичні сигнали
Немає. Коментарі: Natalia Dirieieva (30.10) — лише скріншот під заголовком «Context»; Vladimir Timonin (03.11) — «BE — done», без блокерів і відкатів.

### 3.2 Конфлікти скоупу
Немає. Критерії в описі узгоджені з коментарем BE: фільтр на сервері до пагінації, повернені (refunded) включені, значення береться з `order.lead_status` (тип на момент покупки), як і в колонці з ISTL-7724.

### 3.3 Декларація невизначеностей
❓ Мокап — це лише посилання на claude.ai artifact (не Figma) і скріншот; FE не може перевірити артефакт автоматично — (Mock-up: claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449). Recommendation: орієнтуватися на скріншоти з вкладень і AC; артефакт переглянути вручну.
❓ BE PR #978 змерджений у `dev` репозиторію ispeedtolead-be, але деплой на DEV/PRODUCTION не підтверджений — (немає slack-sweep з деплоями). Recommendation: перед перевіркою на живих даних підтвердити, що `lead_status` вже на DEV.
❓ Контракт параметра: `lead_status=exclusive|sale`, порожнє значення або відсутність = усі типи, і ті самі параметри приймають `/api/orders/kanban` та `/api/orders/count` — (коментар BE). Recommendation: для «All lead types» параметр не передавати; перевірити, чи таблиця користується також count/kanban і чи їм потрібен фільтр.
❓ Ціль AC «Колонка прихована в Customize Columns → фільтр прихований і показано всі ліди» — (AC 10). Recommendation: не передавати `lead_status`, коли колонка вимкнена, навіть якщо вибір був активний.
❓ Ліди без типу або з legacy Raw не потрапляють ні в Exclusive, ні в Sale — (коментар BE). Recommendation: прийняти як задумано, показувати лише під All lead types.

### 3.4 Де живе контент
Усі вимоги — в `## Description` (контекст, мокап, 10 критеріїв). Кастомні поля порожні (лише Assigned BE/FE). Поведінка BE — у коментарі Vladimir Timonin. Скріншоти (Description #1, коментар Natalia) — вимога/макет, їх читає jira-captions.

### 3.5 Передісторія
ISTL-7724 (Done) — колонка Lead type стала доступною користувачам; фільтр будується поверх неї, значення «на момент покупки». BE-частина: PR #978 (ispeedtolead-be), змерджена 04.11. Гілок і комітів FE немає.

## section: slack-sweep
_updated: 2026-11-05T08:34:37+00:00_

searched: 2026-11-05
queries: "ISTL-7930" · "lead type filter orders"
results: 1 (1 за ключем, 0 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-11-04 · DM: Vladimir Timonin з Ilya Bielov · **Vladimir Timonin**: передав 2 таски (ISTL-7921, ISTL-7930), «бэкенд на Деве», що робити на фронті — у коментарях Jira.

## section: summary
_updated: 2026-11-05T08:34:51+00:00_

→ Фронтова частина: фільтр колонки Lead type поверх ISTL-7724; BE (#978, `lead_status`) змерджений, FE ще не починали.

## section: description
_updated: 2026-11-05T08:34:51+00:00_

→ 10 чітких критеріїв, мокап — лише claude.ai artifact; конфліктів із коментарем BE немає.

## section: comments
_updated: 2026-11-05T08:34:51+00:00_

→ BE «done» (Timonin, 03.11) дає контракт `lead_status=exclusive|sale`; коментар Natalia — лише скріншот.

## section: dev-panel
_updated: 2026-11-05T08:34:51+00:00_

→ Лише BE-PR #978 у dev (змерджено 04.11); деплой на DEV не підтверджений, FE-гілок немає.

## section: attachments
_updated: 2026-11-05T08:34:36+00:00_

→ Мокап (#1) показує фільтр лише All lead types/Exclusive/Sale на колонці Lead type; #2 — Slack-контекст, мобільного стану немає.

## section: overall
_updated: 2026-11-05T08:35:53+00:00_

→ Чистий FE-тікет: BE (#978) уже на dev, фільтр Lead type з чипом і порожнім станом у таблиці замовлень MyCRM; нова гілка від main.

- Деплой BE підтвердив Timonin у DM 04.11 («бекенд уже на Dev») — невизначеність №2 знята.
- Ліди без типу / legacy Raw лише під All lead types — так написав Timonin 03.11, суперечностей нема.
- /count і /kanban, прихована колонка — рішення реалізації на Plan (параметр лише коли вибрано тип).
- Мокап — claude.ai artifact; два скріншоти + AC достатні для плану.
- Злиття з dev конфліктує в 3 файлах (package.json, filters-more spec, search-filters.utils spec) — розв'язується на мержі, не зараз.
