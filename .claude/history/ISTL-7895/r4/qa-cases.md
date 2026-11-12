# QA-кейси — ISTL-7895
Джерела: опис · повернення r4 04.11 (user-context, контракт BE 3 Nov) · retro-3 (R5) · коментарі Oleksii Tupota 30.10, 01.11 · макетів немає
Примітка: у локальних BE-checkouts ендпоінт admin warm-transfer/order не знайдено (гілка не dev) — контракт взято з user-context: `GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId` → `callr_number: string`, `from_number: string|null`; до старту дзвінка 404.
AC: r4-1 = номери з admin details; r4-2 = один скрол у «Admin settings».

## TC1 · P1 · AC r4-1 — Номери в адмін-деталях беруться з admin details
- Хто: адмін; замовлення з warm transfer, дзвінок стартував (admin details повертає 200 з callr_number і from_number). Потрібні дані на dev.
- Кроки: 1. Відкрити замовлення (order-edit) з warm_transfer. 2. Розкрити блок warm transfer admin details.
- Екран: рядок номерів показує details.callr_number і details.from_number (значення з відповіді admin details), без помилки.
- Запит: GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId → 200 з callr_number, from_number; номери не читаються з order.warm_transfer.
- БД: — (лише читання)

## TC2 · P1 · AC r4-1 — Відповідь замовлення без checked_at/callr_number/from_number не ламає екран
- Хто: адмін; замовлення, де order.warm_transfer за контрактом 3 Nov не містить checked_at, callr_number, from_number.
- Кроки: 1. Відкрити order-edit і блок warm transfer. 2. Перевірити решту полів: outcome, reason, fee, total, paid_from, call, sms_*, settled_at, resolved_*.
- Екран: решта полів відображається як раніше; немає «undefined»/порожніх артефактів, помилок у консолі; checked_at ніде не показується.
- Запит: GET замовлення (order) — у warm_transfer немає трьох полів; фільтри, earnings, resolve route без змін.
- БД: —

## TC3 · P1 · AC r4-1 — Номер from_number = null
- Хто: адмін; admin details 200 з from_number = null, callr_number заповнений.
- Кроки: відкрити admin details.
- Екран: callr_number видно; для from_number — наявний порожній стан (прочерк/плейсхолдер як у v1), без «null».
- Запит: GET …/admin/warm-transfer/order/:orderId → 200, from_number: null.
- БД: —

## TC4 · P2 · AC r4-1 — 404 до старту дзвінка
- Хто: адмін; замовлення з warm transfer, дзвінок ще не стартував (admin details → 404).
- Кроки: відкрити order-edit і admin details.
- Екран: рядок номерів у наявному порожньому стані; немає error-тосту/модалки і зламаного блоку; решта order-даних відображається.
- Запит: GET …/admin/warm-transfer/order/:orderId → 404, FE не ретраїть у циклі й не показує помилку.
- БД: —

## TC5 · P1 · AC r4-2 — Один скрол у діалозі «Admin settings» на десктопі
- Хто: адмін з доступом до /auto-match; warm transfer увімкнено, з рядками помилок валідації.
- Кроки: 1. /auto-match → Settings → «Admin settings». 2. Роздільність 1280×720, потім 1440×900. 3. Прокрутити вміст до низу.
- Екран: прокручується лише один контейнер (.mat-mdc-dialog-surface або .automatch-admin-settings-dialog__content — один зі scrollHeight > clientHeight + 1); немає вкладених смуг прокрутки; Save досяжна, × видно.
- Запит: не йде запит (відкриття лише завантажує налаштування, як раніше).
- БД: —

## TC6 · P1 · AC r4-2 — Один скрол у «Admin settings» на мобільному
- Хто: той самий акаунт і стан.
- Кроки: те саме при 390×844.
- Екран: один скрол-контейнер, Save досяжна, × видно, діалог не виходить за viewport (maxHeight 90vh).
- Запит: —
- БД: —

## TC7 · P2 · AC r4-2 — Збереження з діалогу після правки скролу не зламане
- Хто: адмін, діалог «Admin settings» відкритий.
- Кроки: змінити поле, прокрутити до Save, натиснути Save.
- Екран: діалог закривається/показує успіх як раніше.
- Запит: той самий запит збереження налаштувань, що й до правки, з тими самими полями (один запит).
- БД: налаштування автометчу = нові значення.
