---
ticket: ISTL-7706
generated: 2026-10-20T07:30:07+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-20T06:55:37+00:00_

ISTL-7706 · Task · FE In progress · Dmytro Ovcharenko → Ilya Bielov
parse: DELTA (5 changes)
title: Менше запитів на /leads: кеш провайдерів, count-ендпоінти, websocket-first транспорт і чистка слухачів
body: Зменшити запити при вході на /leads: прибрати зайвий refreshUser, закешувати список провайдерів на сесію, перейти на websocket-first сокет і замінити limit=1-проби на count-ендпоінти.
   - Статус: PR #923 OPEN (45e09ba0e, fix round 4), 5 комітів · ISTL-7697 тепер Done · ISTL-7701 Ready for test on STG (уже в dev) · вкладення 34190 FE-impact — наш власний аплоад · опис по суті не змінювався з 2026-09-29.
   - Критерії приймання: 1) XHR до першого рендеру і лише один providers/getAll за сесію, без users/me-подібного оновлення · 2) Розмір providers/getAll записаний у тікеті (у Datadog розміру немає; p95 0,44 с) · 3) Смоук: фільтр провайдерів, пошук, оновлення балансу після покупки · 4) Одне WS-з'єднання, перший фрейм по websocket без polling · 5) Блокування WS → fallback на polling · 6) Бейджі issues/чат оновлюються, 3 входи на /issues → один набір слухачів · 7) Один count-запит замість leads?limit=1, число збігається з totalDocs, те саме на /my-leads · 8) lint і npm test зелені.
   - Рішення: **Контракт count** → POST /leads/count та GET /orders/count (крок 3 внесено в цей тікет 2026-10-14) · **/my-leads під company-акаунтом** → лишається limit=1-проба.
   - Пул реквести: [#923](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/923) — єдиний PR (4 раунди фіксів): кеш провайдерів, count-ендпоінти, websocket-first, чистка слухачів.
context: none
🔴 signals: —
❓ uncertainties: 2
   1. Чи пропускає CloudFlare/балансувальник websocket-транспорт на prod (AC5 на dev known-red через CORS на polling до ws.dev, BE-6) (default: перевірити на stage/prod до релізу, fallback лишити)
   2. Три конфлікти мерджу з dev: leads-list.component.ts і два spec-файли (default: вирішити в /dev-merge, ребейз після ISTL-7701)
design: мокапа немає, 0 QA-скріншотів (рефакторинг, не UI-тікет)
PR: #923 OPEN → dev
completeness: all green
gate: NEEDED (2 відкриті невизначеності: CloudFlare/WS на prod і 3 конфлікти мерджу)
artifacts: work/ISTL-7706/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-20T07:30:07+00:00_

### 2026-10-08T10:31:59+03:00 — research gate
Черга: workspace і план зараз, Implement лише після мержу ISTL-7701 (Andrii, leads-filters) і ребейзу на origin/main.
Скоуп: кроки 1–2 зараз; крок 3 (count) у плані як заблокований BE, дороблюється пізніше на тій самій гілці.
WS: transports ['websocket'] з fallback на polling, перевірка dev/test/stage на Verify; 400 на /api/sockets/messenger/unsubscribe записати в baseline.

### 2026-10-08T11:04:19+03:00 — plan gate decisions
Крок 3: лишається відкладеним (BE-ендпоінти існують, але робимо пізніше на цій гілці).
Мертві leads-filters і header-messenger: правити за тікетом (кроки 8–9), доказ — лише unit.
Розмір providers з prod: агент перевірив Datadog — розміру немає в телеметрії; 229 викликів limit=10000/7 днів, p50 0,25 с, p95 0,44 с.

### 2026-10-13T09:43:25+03:00 — implement entry, base moved
Гілку перемотано на origin/main 1949e62c0 (+74). Крок 8 плану вже на main (ISTL-7697) — header-messenger специ стають контролями. Red-специ filters-more і issues переписуються у версії з main (старі копії: specs.red/files + stash@{0}); інші 4 spec-файли лишаються як є. Після re-certify — /dev-implement без ребейзу; 7701 лише в dev.

### 2026-10-14 — scope decision before push
AC7 (step 3, count endpoint) is added to THIS ticket before push — supersedes «Лишити на потім» (2026-10-08). Branch rebased onto origin/main d53170f17; round 1 stays as verified.

### 2026-10-14T13:24:11+03:00 — plan gate decisions (round 2)
e2e domain for /my-leads: MYCRM · /leads count-vs-totalDocs parity probed by the main loop BEFORE /dev-implement (unequal → /leads keeps limit-1, only /my-leads switches) · /my-leads under a company account keeps the limit-1 probe

### 2026-10-14T13:33:51+03:00 — /leads switches to count (user)
«Давай все зробимо правильно /leads/count» — /leads uses POST /leads/count as well; the list's totalDocs (search-service, stale index) is not the reference; the BE explanation goes to the user and FE-impact.

### 2026-10-20T09:58 — рев'ю Dmytro на PR #923 (2026-10-19, «поки не мержити»)
1 конфлікт leads-list з ISTL-7681 (probeFeedCount) · 2 /leads/count ≠ список (Mongo vs OpenSearch) · 3 /orders/count ≠ список (DealPredictor, admin tag search) · 4 LeadsFiltersComponent мертвий — FE-Impact виправити · 5 коментар про websocket хибний, tryAllTransports: true

### 2026-10-20T10:00 — рішення на гейті Research (за рев'ю Dmytro)
- /leads: лишити probeFeedCount із dev (ISTL-7681); /leads/count на FE не вживаємо до BE-фіксу; AC7 для /leads — поза тікетом
- /orders: сорт DealPredictor і orders_list+пошук → запит списку limit=1, інакше /orders/count
- LeadsFiltersComponent: зміни і спек відкотити з PR; FE-Impact виправити
- Websocket: transports ['websocket','polling'] + tryAllTransports: true; everConnected-відкат прибрати; коментар виправити

### 2026-10-20T10:30:07+03:00 — plan gate decisions
- AC7 /leads звужено за рев'ю Dmytro; /my-leads лишає /orders/count з 2 відкатами
- Websocket: tryAllTransports + вузький перемикач на polling лише на 'timeout' до першого connect
- AC5: доказ = unit + трейс PERF-04, ★ на remote dev 🟤 env (BE-6)

## section: analysis
_updated: 2026-10-20T06:55:00+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів немає, сигнальних слів немає. Статус «FE In progress», оновлення опису 2026-09-29 — лише уточнення.

### 3.2 Конфлікти скоупу
Немає прямого конфлікту. Суміжний ризик: файли `leads-filters.component.ts`, `leads-list.component.ts`, `sidebar.component.ts`, `header-messenger` перетинаються з ISTL-7697, ISTL-7701, ISTL-7709, ISTL-7712, ISTL-7715 (усі «Ready for FE») — паралельно не редагувати, ребейзити перед мерджем.

### 3.3 Декларація невизначеностей
❓ Контракт BE count-ендпоінта (`/leads/count` + `/orders/count` чи total у полегшеній відповіді) — «Open question: BE …». Recommendation: крок 3 робити останнім, лише після готового BE; кроки 1–2 — одразу.
❓ Чи дозволений websocket-транспорт через CloudFlare / балансувальник на всіх середовищах, зокрема prod — «Open question: infra / BE». Recommendation: перевірити на dev/test/stage до зміни; fallback на polling при `connect_error` залишити.
❓ Розмір `providers/getAll` (limit 10000) невідомий — «if it is hundreds of KB, open a BE task». Recommendation: виміряти до змін і записати в тікет (AC 2).
❓ Дублювання issues/sidebar — «either issues reacts to the sidebar's / a shared store's signals, or keeps its own listeners». Recommendation: перевикористати сигнали сайдбара, якщо порядок ініціалізації це дозволяє.
❓ Після видалення `refreshUser()` — чи оновлюється користувач після покупки/поповнення деінде. Recommendation: перевірити checkout/balance, за потреби лишити refresh лише там.
❓ Тікет описує «окремі PR за кроками», а BE-залежність блокує крок 3. Recommendation: 3 PR у порядку 1 → 2 → 3, останній лише за готового BE.

### 3.4 Де живе контент
Опис порожнім не є — повний план у `## Description`; AC (8 пунктів) у кастомному полі `Acceptance criteria`. Поле `Requirements` містить лише заголовки (Business/Stakeholder/Solution) без тексту. Вкладень і Figma немає (рефакторинг, мокап не потрібен).

### 3.5 Передісторія
Окремого тікета-джерела немає; посилається на «plan» (розділи 2.2, 3.5) поза Jira. Суміжні: ISTL-7697 (shell, header-messenger), ISTL-7701 (таймери/підписки), ISTL-7709, ISTL-7712, ISTL-7715. Гілок і комітів для ISTL-7706 немає (git.md: NEW).

### 🆕 Delta judgment 2026-10-20
- Опис: змін у змісті немає (остання правка автора 2026-09-29, зміна лише у відображенні залежностей). Вкладення 34190 `ISTL-7706-FE-IMPACT.md` — наш власний аплоад (FE-impact для команди), як вимога тікета не читається.
- PR #923 OPEN → `dev` (коміт 45e09ba0e, 5 комітів, fix round 4): тікет уже реалізовано, включно з кроком 3 (count для /leads і /my-leads) — рішення 2026-10-14 розширило скоуп AC7 на цей тікет. Невизначеність щодо контракту BE count закрита: `POST /leads/count`, `GET /orders/count`.
- ISTL-7697 → Done: суміжний конфлікт по header-messenger/sidebar знято, крок 8 плану вже на main.
- ISTL-7701 → Ready for test on STG: у dev уже змержено (2026-10-13), перетин по leads-filters/leads-list лишається ризиком.
- 🟠 Мердж-ризик: сухий прогін мерджу в dev дає 3 конфлікти (leads-list.component.ts, spec filters-more, spec leads-filters) — вирішує /dev-merge.
- 🟠 AC5/PERF-04 (WS fallback на dev) known-red: polling до ws.dev не відповідає через CORS (BE-6). Відкрите питання про CloudFlare/websocket лишається частково відкритим для prod.
- Решта невизначеностей з 3.3 (розмір providers — у Datadog не знайдено, p95 0,44 с; дубль issues/sidebar — виконано злиттям слухачів) закриті реалізацією. Коментарів у Jira немає, тому повернень нема.

## section: slack-sweep
_updated: 2026-10-20T06:54:52+00:00_

searched: 2026-10-20T09:56:00+03:00
queries: "ISTL-7706" · "providers cache websocket"
results: 24 (4 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план розподілу задач між Ilya та Andrii (7697+7693 однією гілкою, 7701 паралельно…), 7706 у списку
### Прод-помилки (#production-errors, звіт 2026-10-20)
- `500` ×3/24 год · monolith `POST /api/leads/all` — ендпоінт списку /leads; фон, наша зміна ще не в проді
- `400` ×11/24 год · monolith-websocket `GET /api/socket.io` — транспорт сокета; після websocket-only варто стежити за цим рядком

## section: summary
_updated: 2026-10-20T06:55:00+00:00_

→ Тікет уже реалізований у PR #923 (45e09ba0e), лишилось змерджити: 3 конфлікти з dev та CORS ws.dev (BE-6) для AC5.

## section: description
_updated: 2026-10-20T06:55:00+00:00_

→ Опис без змін по суті з 2026-09-29; count-контракт з відкритого питання став реалізованим (/leads/count, /orders/count).

## section: custom-fields
_updated: 2026-10-08T07:25:51+00:00_

→ AC із 8 пунктів вимагає вимірювань до/після (розмір providers/getAll, XHR на /leads) — зафіксувати baseline до змін.

## section: comments
_updated: 2026-10-08T07:25:51+00:00_

→ Коментарів немає, обговорення рішень (контракт count, CloudFlare) ще не відбулося.

## section: dev-panel
_updated: 2026-10-20T06:55:00+00:00_

→ PR #923 OPEN у dev, 5 комітів, оновлено 2026-10-19; сухий мердж дає 3 конфлікти.

## section: changelog
_updated: 2026-10-08T07:25:51+00:00_

→ Лише правки опису/AC 2026-09-29 та передача Ilya Bielov; скоуп стабільний.

## section: attachments
_updated: 2026-10-20T06:54:51+00:00_

→ Єдине вкладення — наш власний FE-Impact звіт від /dev-push (PR #923), не дизайн і не QA-шот; сам по собі нових вимог не додає.

## section: git
_updated: 2026-10-20T06:54:57+00:00_

→ Гілку продовжуємо: 5 комітів уже в PR #923 → dev (OPEN), реалізація завершена, чекає рев'ю Dmytro і мержу з 3 конфліктами.

- Ні в dev, ні в main гілки ще немає — далі /dev-merge, не нова реалізація.
- Останній коміт 45e09ba0e (2026-10-19) — fix round 4, force-push після rebase на origin/main.

## section: slack
_updated: 2026-10-20T06:54:57+00:00_

→ Поза Jira тікет згадано лише в плані розподілу задач від Dmytro (29.09); нових рішень у Slack немає, деплоїв за ключем нема.

- Прод-фон: 500 ×3 на POST /api/leads/all і 400 ×11 на GET /api/socket.io — до нашої зміни; після websocket-first стежити за другим рядком.

## section: overall
_updated: 2026-10-20T06:56:22+00:00_

→ Не мерж: Dmytro 19.10 написав «поки не мержити» — /leads/count і /orders/count рахують не як список, треба фікс-раунд до /dev-merge.

1. Рев'ю Dmytro (PR #923, 2026-10-19 17:19) прийшло ПІСЛЯ відкриття fix round 4 і в state.md не потрапило — «чекаємо рев'ю» застаріло.
2. 🔴 /leads/count = Mongo countDocuments, список = OpenSearch: розходиться на /saved-leads, текстовому пошуку, Refund Sold Out, сорті Lead price. На dev ISTL-7681 уже має probeFeedCount (limit=1) — він пропонує лишити його.
3. 🔴 /orders/count розходиться при сорті DealPredictor і адмінському пошуку по тегу.
4. LeadsFiltersComponent ніде не рендериться — прибраний refreshUser нічого не економить; FE-Impact у Jira треба виправити.
5. Коментар «skips the polling handshake» хибний; альтернатива — tryAllTransports: true.
6. 3 конфлікти з dev лишаються; leads-list — не механічний (ISTL-7681).
