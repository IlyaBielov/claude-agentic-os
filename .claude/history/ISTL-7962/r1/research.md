---
ticket: ISTL-7962
generated: 2026-11-11T08:37:04+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-11T08:05:07+00:00_

ISTL-7962 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: DELTA (5 changes)
title: Безкоштовний Game Mode для Coupon Club і активних AutoMatch-користувачів
body: Дати доступ до Game Mode безкоштовно, якщо coupon_club_end у майбутньому або є активна програма AutoMatch; FE бере рішення з поля `game_mode_included` у payload /api/auth.
   - Статус: BE і monorepo змерджені в dev (ispeedtolead-be #996, istl-monorepo #131; #130 відхилено як дубль), тікет перейшов у FE In progress на Ilya Bielov · FE ще без комітів (гілка порожня) · передісторія: правило активності з AutobuyUtils.isAutobuyProgramActive(), дрейф копій — ISTL-7545.
   - Критерії приймання: 1) Coupon Club без платного Game Mode бачить меню та банер, входить і йде в ефір без оплати · 2) активна програма AutoMatch дає той самий доступ · 3) програма на паузі, зупинена, видалена або без бюджету, картки, ціни чи geo доступу не дає · 4) дві програми, одна активна — доступ є, обидві на паузі — зникає · 5) після завершення членства меню й банер зникають, /game-mode редіректить · 6) included-користувач не бачить CTA купівлі, решта бачить поточний флоу · 7) платні підписки працюють і білляться як раніше · 8) POST user/game-mode/enter дає 200, а після завершення членства 403 · 9) нове поле в user-документі не додається.
   - Рішення: Vladimir Timonin: BE-контракт → поле `game_mode_included` у кожній /api/auth-відповіді (true лише для included, не для платного), start/upgrade для included дають 400 `game_mode_included`, enter при недоступному subscription-service дає 5xx, не 403.
   - Пул реквести: [#996](https://github.com/iSpeedToLead/ispeedtolead-be/pull/996) — BE: прапорець у /api/auth і 400 на start/upgrade (змерджено) · [#131](https://github.com/iSpeedToLead/istl-monorepo/pull/131) — monorepo: enter, demo-lead і RMQ autobuy.hasActiveProgram.v1 (змерджено) · [#130](https://github.com/iSpeedToLead/istl-monorepo/pull/130) — першa спроба тієї ж гілки (відхилено).
   - Коментарі: Vladimir Timonin 10.11: C1 вимога: setUser зберігає game_mode_included, якщо payload його не містить · C2 вимога: 400 game_mode_included з start/upgrade показує нотатку, enter 5xx — помилка/ретрай без редіректу на покупку · C3 вимога: платний підписник або тріал із included-доступом має мати змогу скасувати підписку · C4 не про AC: рекомендовано checkToken після зміни членства.
context: none
🔴 signals: —
❓ uncertainties: 3
   1. Мокапа немає, а FE має показати нотатку замість CTA — текст і місце не задані; автор (Sergey Maystrenko) ще не відповів (default: не вигадувати копі, мінімальна нотатка в наявному компоненті, вибір тексту за coupon_club_end > now).
   2. Скасування платної підписки/тріалу живе на /game-mode-subscription, яку для included ховаємо — де його лишити (default: залишити доступним для користувача з активною платною підпискою, уточнити в Sergey Maystrenko).
   3. Чи розгорнуто BE на dev — у slack-sweep деплоїв немає (default: перевірити контракт на dev перед верифікацією); відомий пробіл зі stripe_card після видалення карток — прийняти, поза QA.
design: мокапа немає, 0 вкладень
PR: #131 MERGED → dev (monorepo) · #996 MERGED → dev (be) · #130 DECLINED → dev (monorepo)
completeness: all green
gate: NEEDED (3 відкриті невизначеності)
artifacts: work/ISTL-7962/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-11T08:37:04+00:00_

### 2026-11-10T08:40:30Z — research gate
вхід у Game Mode для included: BE ще не зроблено (user-service enter досі лише для платних) — план думає лише про FE, enter на перевірці мокається
нотатка замість CTA купівлі: текст і місце питаємо в автора (Sergey Maystrenko); до відповіді — не вигадувати копі

- 2026-11-10T09:13:07Z · /dev-plan gate: людина — чекаємо готовий BE; після нього план перезвірити з контрактом на dev

### 2026-11-11T08:06:47Z — research gate
скасування платної підписки / тріалу для included-користувача: сторінка підписки Game Mode лишається доступною тим, хто має активну платну підписку або тріал (скасовують там, як зараз); ховаємо її лише тим, у кого доступ тільки безкоштовний
BE на dev (Vladimir Timonin, DM 10.11; PR #996, #131 змерджені) — план звіряє контракт на dev, мок enter більше не припущення за замовчуванням

### 2026-11-11T08:37:04Z — plan gate
оновлення доступу без перезавантаження (Sergey 06.11 ↔ Vladimir 10.11): людина — «Після перезавантаження»; користувача після купівлі Coupon Club на /coupon-club, старту / паузи / зупинки програми AutoMatch і реєстрації з купівлею НЕ перечитуємо в цьому тікеті; відсутність кнопки до перезавантаження — не дефект

## section: analysis
_updated: 2026-11-11T08:05:07+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів нема, ключових слів-сигналів в описі немає; Slack-sweep порожній.

### 3.2 Конфлікти скоупу
Немає. Відкрита неузгодженість: AC8 і розділ «Current paid subscribers» кажуть «нові покупки блокуються для користувачів із included access», але BE-пункти не називають, де саме блокується покупка (лише FE ховає CTA і лендинг). Див. невизначеність 2.

### 3.3 Декларація невизначеностей
❓ Мокапа немає, а FE має показати «нотатку, що Game Mode входить у Coupon Club / AutoMatch» замість CTA — (UI-вимога без дизайну, текст і місце не задані). Recommendation: узгодити текст і місце з автором перед реалізацією, до того — мінімальна нотатка в наявному компоненті.
❓ Чи блокує BE покупку Game Mode для користувача з included access — («Only new purchases are blocked for users who already have included access»; у BE/monorepo-пунктах цього немає). Recommendation: FE ховає CTA і лендинг, серверний захист уточнити в Vladimir Timonin.
❓ Назва поля у payload — («e.g. game_mode_included: true | false»). Recommendation: використовувати `game_mode_included`, звірити з BE-гілкою перед контрактом у плані.
❓ BE-частина ще не змерджена (немає PR, лише гілка `feature/ISTL-7962/include-game-mode-for-free`) — FE залежить від поля в payload. Recommendation: розробляти проти контракту, перевірити на dev після деплою BE.
❓ Відомий пробіл: видалення всіх карток не чистить stripe_card у програмах AutoMatch — («Such a program still counts as active»). Recommendation: прийняти як відомий, в QA-кейси не брати.

### 3.4 Де живе контент
`## Description` повний (Context, Scope, Out of scope, Technical notes, Acceptance criteria). Поле Requirements містить лише порожні заголовки Business/Stakeholder/Solution. Вкладень і Figma-лінків немає.

### 3.5 Передісторія
Неформальна згадка ISTL-7545: інлайн-копії правила активності в autobuy.controller.js роз'їхались з AutobuyUtils.isAutobuyProgramActive(). Фіча спирається на наявні Game Mode (game_mode_end), Coupon Club і AutoMatch. Комітів і PR у FE немає.

### 🆕 Delta judgment 2026-11-11
- Статус перейшов BE IN PROGRESS → FE In progress; виконавець Ilya Bielov. BE PR #996 (ispeedtolead-be) і monorepo PR #131 — MERGED у dev; #130 — DECLINED (дубль тієї ж гілки). Коментар Vladimir Timonin пише про #131 «approved, not merged yet», а dev-панель каже MERGED — довіряємо панелі, коментар застарів.
- 🔴/🟠 сигналів немає: коментар Vladimir Timonin 2026-11-10 — звіт про виконане + FE to-do, не блокер.
- Закрито раніше відкриті невизначеності: назва поля — `game_mode_included` (підтверджено коментарем); серверний захист покупки є — start/upgrade дають 400 `type: 'game_mode_included'`; BE змерджено в dev (факту деплою на dev у slack-sweep немає — перевірити перед верифікацією).
- Нові FE-вимоги з коментаря (вимоги, не scope-зміна): setUser зберігає game_mode_included, якщо payload його не містить (інакше доступ губиться після enter); обробка 400 game_mode_included як нотатки; enter: 403 → покупка, 5xx → помилка/ретрай без редіректу; рекомендовано checkToken після зміни членства.
- Нова невизначеність: де і як платний підписник/тріал з included-доступом скасовує підписку, якщо лендинг /game-mode-subscription для нього ховається. Також нотатка: текст і місце досі не погоджені (мокапа немає), текст обирати за coupon_club_end > now.
- Користувацька нотатка «enter на BE ще не зроблено, мок» застаріла: BE готовий у dev; перезвірити контракт плану на dev, як просила людина.

## section: slack-sweep
_updated: 2026-11-11T08:04:54+00:00_

searched: 2026-11-11
queries: "ISTL-7962" · "game mode" "coupon club"
results: 7 (1 за ключем, 5 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-11-10 · DM: Vladimir Timonin з Ilya Bielov · **Vladimir Timonin**: передав тікет Ilya: «Бэкенд на деве, а в тикете полезные комментарии»
- ~ 2026-11-09 · #marketing · **Andrew Vytvytskyi (Lviv)**: тижневий звіт: «Game Mode subscriptions 3 ($120)», «Auto Coupon Club buyers 19 (33 in 30 days)» — поточні платні підписки Game Mode
- ~ 2026-10-28 · #istl-rep-coach · **Rep Coach (бот, цитує дзвінок)**: Sofia продає Reggie «Game mode» у пакеті; Christopher — підтримка вручну активує Game Mode
- ~ 2026-10-20 · #istl-leads · **LeadConnector (клієнт)**: «Yuri ... mentioning that coupon clubers gets the game mode» — продажі вже обіцяють Game Mode з Coupon Club
- ~ 2026-10-14 · #istl-leads · **LeadConnector (клієнт)**: «Game Mode is now included with coupon club. Are you able to activate this on my account?» — активація поки вручну
- ~ 2026-10-05 · #marketing · **Andrew Vytvytskyi (Lviv)**: Game Mode × Element 22: $100 / 3 міс., покупці отримують 1 тиждень Coupon Club безкоштовно
- ~ 2026-10-02 · #istl-changelog · **Yevhenii Lohinov**: релізи 18.17/18.18: «Game Mode is now a paid subscription», купівля картою як Coupon Club, скасування зі сторінки Subscriptions, прогрес зберігається; авто-вмикання для REI Tech Unlocked
### Деплої (#alerts-product-dev)
- 2026-11-10 · DEV · monolith/monorepo/frontend · згадка ключа у двох постах #istl-deploy (15:32, 15:46 IST), текст поста бот не віддав; поруч dev-v1217 monolith, dev-v1928 frontend

## section: summary
_updated: 2026-11-11T08:05:07+00:00_

→ BE уже в dev (#996, #131), лишилась FE-частина: прапорець game_mode_included, нотатка замість CTA; відкрито питання, де скасовувати платну підписку.

## section: description
_updated: 2026-11-10T08:36:27+00:00_

→ Опис повний, 9 AC, але Requirements — порожні заголовки; зміна опису 06.11 не змінила суті.

## section: custom-fields
_updated: 2026-11-10T08:36:27+00:00_

→ Лише порожній шаблон Requirements (Business/Stakeholder/Solution); корисних даних у полях немає.

## section: comments
_updated: 2026-11-11T08:05:07+00:00_

→ Коментар Vladimir Timonin 10.11 дає готовий FE to-do з 7 пунктів; пункт про #131 «not merged» застарів — панель каже MERGED.

## section: dev-panel
_updated: 2026-11-11T08:05:07+00:00_

→ #996 і #131 MERGED у dev, #130 DECLINED (дубль); FE-коміти відсутні, деплой на dev не підтверджено.

## section: changelog
_updated: 2026-11-10T08:36:27+00:00_

→ Єдина змістовна правка — опис 06.11 (Sergey), далі призначено Vladimir Timonin; повернень немає.

## section: overall
_updated: 2026-11-11T08:05:42+00:00_

→ BE вже в dev (#996, #131): вхід для included і 400 на купівлю готові — FE можна планувати; відкрито: де скасувати платну підписку included-користувачу

- Блокер від 10.11 знято: Vladimir Timonin (DM 10.11) передав тікет — бекенд на dev; чи він справді розгорнутий, з #istl-deploy не видно — план перезвіряє контракт на dev.
- Нові вимоги Vladimir Timonin (коментар 10.11): setUser не губить game_mode_included, коли payload його не містить; 400 game_mode_included на start/upgrade → нотатка; помилка сервера на enter → помилка з повтором, без редіректу на купівлю; платний підписник або тріал з included-доступом має змогу скасувати підписку.
- Відкрито 1: скасування живе на сторінці підписки, яку для included ховаємо — де його лишити (питання до людини).
- Відкрито 2: текст нотатки замість CTA — Sergey Maystrenko не відповів (чекаємо з 10.11); до відповіді формулювання тікета в одній константі (вирішено на плані 10.11).
- Продажі вже обіцяють клієнтам безкоштовний Game Mode з Coupon Club (#istl-leads, жовтень) — зараз вмикають вручну через підтримку.
- Гілка та сама, порожня, підтягнута до origin/main; план від 10.11 не затверджений — /dev-plan пише його заново проти готового контракту.
