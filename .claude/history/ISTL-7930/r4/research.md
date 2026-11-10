---
ticket: ISTL-7930
generated: 2026-11-09T09:57:09+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-09T09:54:48+00:00_

ISTL-7930 · Task · Ready for FE · Natalia Dirieieva → Ilya Bielov
parse: FULL (first parse)
title: [MyCRM] Фільтр за типом ліда в таблиці замовлень
body: Додати в заголовок колонки Lead type іконку-фільтр (All lead types / Exclusive / Sale), що фільтрує всі замовлення користувача на сервері; після шипу QA знайшов залишковий читач `lead_status` з URL.
   - Статус: FE PR #987 → #988 → #992 змержені в dev (останній 2026-11-06), BE PR #978 змержений 2026-11-04 · гілка ще не в main · повернення: Danylo Lozenko 09.11 — `/my-leads?page=1&lead_status=sale` показує «Selected (1): Sale» і бейдж 1, а таблиця без фільтра (17 750 замовлень) · передісторія: ISTL-7724 (колонка Lead type)
   - Критерії приймання: 1) Іконка фільтра в заголовку Lead type відкриває дропдаун All lead types / Exclusive / Sale, одна опція · 2) За замовчуванням «All lead types» · 3) Вибір Exclusive або Sale одразу оновлює таблицю й закриває дропдаун · 4) Фільтр діє на всі замовлення користувача, не лише завантажену сторінку · 5) Значення те саме, що в колонці (тип на момент покупки) · 6) Повернені (refunded) ліди входять у результати й показуються як зараз · 7) Активний фільтр підсвічує іконку й показує чип «Lead type: <type>» над таблицею; «×» або All lead types скидає · 8) Без збігів — «No leads match this filter.» з кнопкою «Clear filter» · 9) Вибір не зберігається: після перезавантаження знову All lead types · 10) Якщо колонку Lead type приховано в Customize Columns, фільтр теж прихований і показано всі ліди
   - Рішення: Vladimir Timonin 03.11 (BE): `GET /api/orders/all?lead_status=exclusive|sale` фільтрує до пагінації по `order.lead_status`, те саме приймають /kanban і /count; невідомі форми значення ігноруються
   - Пул реквести: [#987](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/987) — перший PR: фільтр у таблиці · [#988](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/988) — follow-up: рестайлінг іконки й чипа · [#992](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/992) — білий текст активної кнопки · [#978 BE](https://github.com/iSpeedToLead/ispeedtolead-be/pull/978) — серверний фільтр lead_status
   - Коментарі: Natalia Dirieieva 30.10: не про AC · Vladimir Timonin 03.11: підтверджує AC4, AC5, AC6 · Danylo Lozenko 09.11: не про AC — порушує очікування імпакту щодо URL-параметра (повернення)
context: none
🔴 signals: Danylo Lozenko 09.11 — повернення після шипу 06.11: `?lead_status=sale` у URL показує фантомний фільтр у панелі при незафільтрованій таблиці
❓ uncertainties: 2
   1. Що робити FE з `?lead_status=` в URL (default: ігнорувати без слідів, не читати в панелі фільтрів)
   2. Чи розгорнуто BE #978 на DEV/PRODUCTION — у Jira лише MERGED (default: перевірити деплой перед QA)
design: мокапа у Figma немає (макет — посилання на claude.ai artifact), 3 вкладення-зображення (Description #1, 2 QA-скріншоти коментарів) · Figma-лінків 0
PR: #992 MERGED → dev · #988 MERGED → dev · #987 MERGED → dev · BE #978 MERGED → dev
completeness: all green
gate: NEEDED (🔴 повернення від QA 09.11 + 2 відкриті невизначеності)
artifacts: work/ISTL-7930/{ticket.md, research.md, attachments/INDEX.md}

## section: analysis
_updated: 2026-11-09T09:54:48+00:00_

### 3.1 Критичні сигнали
🔴 Danylo Lozenko (2026-11-09, <7d, QA після шипу PR #992 від 2026-11-06): старе посилання `/my-leads?page=1&lead_status=sale` показує «Selected (1): Sale» і бейдж 1 на All filters, а таблиця містить 17 750 замовлень без фільтра. Очікувалось (за імпактом): параметр ігнорується без слідів. Це повернення після шипу. Тікет у статусі Ready for FE з лейблом `reopen`.
### 3.2 Конфлікти скоупу
немає — AC узгоджені з BE-коментарем Vladimir Timonin (2026-11-03). Розбіжність лише між UI та імпактом (URL-параметр), це не конфлікт скоупу.
### 3.3 Декларація невизначеностей
❓ Що має робити FE з `?lead_status=` в URL: ігнорувати без слідів чи підхоплювати як фільтр? — QA каже «ігнорується без слідів (за імпактом)», а AC кажуть «вибір не зберігається після перезавантаження». Recommendation: ігнорувати параметр і не показувати його в панелі фільтрів.
❓ Чи розгорнуто BE PR #978 (`lead_status` на /api/orders/all) на DEV/PRODUCTION — у Jira лише `MERGED` у dev, slack-sweep відсутній. Recommendation: перевірити деплой перед QA.
### 3.4 Де живе контент
Вимоги — в `## Description` (контекст + 10 AC). Custom fields порожні за змістом. Макет — посилання на claude.ai artifact (не Figma) + `image-20261030-101532.png` (Description #1). BE-контракт — у коментарі Vladimir Timonin. Скріншот QA-повернення — `image-20261109-095152.png`.
### 3.5 Передісторія
ISTL-7724 (Done) — колонка Lead type для користувачів, з якої цей фільтр і росте. Хронологія: FE PR #987 (feat, 2026-11-05) → #988 (рестайлінг іконки/чипа) → #992 (білий текст активної кнопки, 2026-11-06); BE PR #978 (2026-11-04). Повернення 2026-11-09 — залишковий читач lead_status з URL у панелі фільтрів.

## section: slack-sweep
_updated: 2026-11-09T09:54:37+00:00_

searched: 2026-11-09T10:00:00Z
queries: "ISTL-7930" · "lead type filter orders"
results: 8 (8 за ключем, 0 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-11-09 · DM: Danylo Lozenko з Ilya Bielov · **Danylo Lozenko**: після релізу не може знайти lead type на dev: «не могу найти лид тайп на деве»; 11:52 скинув посилання на коментар Jira (focusedCommentId=37885)
- 2026-11-04 · DM: Vladimir Timonin з Ilya Bielov · **Vladimir Timonin**: передав тікет на FE, бекенд уже на Деві; деталі для фронта в коментарях Jira
### Деплої (#alerts-product-dev)
- 2026-11-06 · DEV · frontend/monorepo/monolith (dev-v1911, dev-v409, dev-v1199) — пост із ключем ISTL-7930; текст поста порожній, версію саме цього тікета не підтверджено
- 2026-11-05 · DEV · пост із ключем ISTL-7930 (dev-v1904/1190 поруч), деталі не видно
- 2026-11-04 · DEV · пост із ключем ISTL-7930 (dev-v1897/1185 поруч), деталі не видно

## section: summary
_updated: 2026-11-09T09:54:48+00:00_

→ Фільтр уже в dev (#987/#988/#992), але QA 09.11 знайшов фантомний фільтр від `?lead_status=` в URL — це повернення, а не новий скоуп.

## section: comments
_updated: 2026-11-09T09:54:48+00:00_

→ Єдиний свіжий коментар (Danylo Lozenko, 09.11) — реальний баг після шипу; BE-коментар 03.11 підтверджує серверний фільтр.

## section: dev-panel
_updated: 2026-11-09T09:54:48+00:00_

→ Три FE-PR за два дні (#987→#988→#992), останні два — лише стилі; логіку URL-параметра не торкались.

## section: attachments
_updated: 2026-11-09T09:54:34+00:00_

→ Мокап лише один (дропдаун Lead type); QA-шот №3 показує, що з фільтром Sale в списку лишається Exclusive Lead.

▲ Шот №3: чіп Sale є, але рядок «Exclusive Lead» досі видно — фільтр не застосовується до даних або панель читає lead_status з URL.
▲ Мокап показує лише десктопний дропдаун; мобільного стану немає.

## section: related
_updated: 2026-11-09T09:54:29+00:00_

→ Єдиний лінк — виконаний ISTL-7724 (колонка Lead type); блокерів і перетину скоупу немає, фільтр будується на готовому.

## section: related:ISTL-7724
_updated: 2026-11-09T09:54:29+00:00_

→ Колонку Lead type зробили видимою для юзерів у ISTL-7724 (Done); фільтр по ній — наступний крок, без блокера.

Значення фільтру = тип на момент покупки, як і в колонці (правило ISTL-7724). Приховування колонки в Customize Columns ховає й фільтр — теж з ISTL-7724.

## section: overall
_updated: 2026-11-09T09:57:09+00:00_

→ Повернення від QA: панель All filters показує ?lead_status= з URL, а таблиця його ігнорує — спершу /dev-retro --return, далі план

- Гілка: CONTINUE feature/ISTL-7930-add-lead-type-filter-orders — 3 коміти вже в dev (PR #987 → #988 → #992), ще не в main; фікс ляже комітом поверх, потім знову /dev-merge.
- BE #978 (серверний lead_status) на dev — Vladimir Timonin 04.11 у DM підтвердив; невизначеність про деплой знята.
- Danylo Lozenko 09.11 (коментар Jira + DM «не могу найти лид тайп на деве»): /my-leads?page=1&lead_status=sale → «Selected (1): Sale» і бейдж 1 на All filters, таблиця 17 750 без фільтра. FE-Impact r3 обіцяв, що старі лінки з ?lead_status= ігноруються — панель фільтрів того ключа не позбулася.
- Відкрите для плану (ніхто не сказав): прибрати ?lead_status= з панелі так само, як із таблиці (AC9 «не зберігається»), чи навпаки застосувати URL до таблиці. Danylo очікування не назвав.
- Повернення R1 (мобільна кнопка нечитабельна, 06.11 10:00+02:00) датоване ДО мержу r3 #992 (10:29+02:00) — схоже, вже закрите тим фіксом; ретро підтвердить.
- QA-шот №3 знято під адміном (Orders list рендерить той самий MyLeadsModule): чип Sale, а в списку Exclusive Lead — це і є повернення R2, не другий баг.
- Мокап лише десктопний; мобільний стан (кнопка Lead type над картками) зроблено в r2 за рішенням гейту, не за макетом — до повернення не стосується.
