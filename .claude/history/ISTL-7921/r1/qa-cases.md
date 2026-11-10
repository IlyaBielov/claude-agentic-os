# QA-кейси — ISTL-7921
Джерела: опис · AC1–AC4 · коментар Vladimir Timonin 2026-11-03 · скриншоти 34332, 34336 (INDEX.md) · BE PR #977 (dev)

## TC1 · P1 · AC1 — Статус із Zendesk потрапляє в ISTL і зберігається під назвою для клієнта
- Хто: тестовий тікет з рефандом (No Answer) у dev; потрібен Zendesk-тікет, який можна перевести в Awaiting 10-Day Follow-Up. Якщо вебхук на dev не шле статус, кейс BLOCKED (середовище).
- Кроки: 1. У Zendesk поставити тікету custom status «Awaiting 10-Day Follow-Up». 2. Дочекатися вебхука. 3. Відкрити My Tickets у ISTL.
- Екран: у рядку тікета статус «Action Required – Continue Follow-Up»; тексту «Awaiting 10-Day Follow-Up» ніде немає.
- Запит: GET списку тікетів My Tickets — у відповіді issue.status = 'action required – continue follow-up' (малі літери, en dash U+2013); GET settings enums — issues.status містить це значення.
- БД: issues.status = 'action required – continue follow-up'; issues.solvedAt (дата solved) порожня; значення «awaiting 10-day follow-up» ніде не записане.

## TC2 · P1 · AC2 — Користувач бачить лейбл і колір у колонці Status
- Хто: покупець (user) з тікетом у цьому статусі.
- Кроки: 1. Відкрити My Tickets. 2. Знайти тікет.
- Екран: колонка «Status» показує бейдж «Action Required – Continue Follow-Up» (title з en dash), жовтий бейдж як на скриншоті #2 (палітра Pending), того ж вигляду й розміру, що й інші статуси; не сирий ключ і не порожньо.
- Запит: GET списку тікетів — лише читання, жодних записів.
- БД: —

## TC3 · P1 · AC2 — Адмін бачить той самий лейбл
- Хто: адмін; той самий тікет.
- Кроки: 1. Відкрити My Tickets як адмін. 2. Знайти тікет, відкрити його деталі, якщо там показується статус.
- Екран: бейдж «Action Required – Continue Follow-Up» у колонці Status, той самий колір і текст, що й у користувача; назви «Awaiting 10-Day Follow-Up» немає ні в колонці, ні у фільтрі.
- Запит: GET списку тікетів (адмінський) — status = 'action required – continue follow-up'.
- БД: —

## TC4 · P1 · AC4 — Тікет не показується і не рахується як Solved - No answer
- Хто: користувач із двома тікетами: один у цьому статусі, один Solved - No answer (для порівняння).
- Кроки: 1. My Tickets без фільтра. 2. Застосувати фільтр solved (solved=true). 3. Застосувати фільтр open (solved=false). 4. Якщо є лічильники за статусами, порівняти.
- Екран: тікет зі статусом Follow-Up є серед відкритих (solved=false), у solved відсутній; лейбл «Solved - No answer» для нього ніде не з'являється; лічильник solved його не включає.
- Запит: GET списку тікетів з параметром solved=true — тікета немає; з solved=false — є.
- БД: issues.solvedAt порожня для цього тікета.

## TC5 · P1 · AC3 — Статус доступний у фільтрі за статусом
- Хто: користувач або адмін, для якого в списку є фільтр за статусом.
- Кроки: 1. Відкрити фільтр Status у My Tickets. 2. Знайти й вибрати «Action Required – Continue Follow-Up».
- Екран: пункт є в списку з title «Action Required – Continue Follow-Up»; після вибору лишаються тільки тікети з цим статусом.
- Запит: GET списку тікетів зі status = 'action required – continue follow-up' (точне значення з en dash).
- БД: —

## TC6 · P2 · AC4 — Раніше вирішений тікет переходить у цей статус
- Хто: тікет у Solved (є solved date); потрібен доступ до Zendesk.
- Кроки: 1. Перевести тікет у Awaiting 10-Day Follow-Up. 2. Оновити My Tickets, перевірити фільтри solved. 3. Потім вирішити тікет у Zendesk.
- Екран: після кроку 1 тікет зник із solved і показаний як Action Required – Continue Follow-Up серед відкритих; після кроку 3 знову у solved з відповідним лейблом.
- Запит: GET списку з solved=true/false на кожному кроці.
- БД: після кроку 1 issues.solvedAt порожня; після кроку 3 виставлена нова дата.

## TC7 · P2 · AC2 — Тікети Refunded / Rejected не змінюються
- Хто: тікети зі статусами Refunded та Rejected.
- Кроки: 1. Відкрити My Tickets. 2. Перевірити бейджі цих тікетів та інших існуючих статусів.
- Екран: лейбли й кольори без змін; новий запис не зачепив інші статуси.
- Запит: GET списку тікетів.
- БД: —
