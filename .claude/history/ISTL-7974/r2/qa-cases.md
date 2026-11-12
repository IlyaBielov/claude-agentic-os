# QA-кейси — ISTL-7974
Джерела: опис · AC1–AC10 · коментар Oleksii Vasylenko 2026-11-09 · retro-1 (регресійний кейс) · макетів нема (еталон — Classic-режим /leads)

## TC1 · P1 · AC3 — регрес: Status з AI-відповіді доходить до поля, чипа, запиту й URL
- Хто: покупець (wholesaler) на dev, AI-режим увімкнено; /leads без параметрів і без saved filter. Те саме під адміном.
- Кроки: 1. Відкрити /leads, перемкнути на AI Search. 2. Ввести «exclusive leads in Florida», Enter. 3. Окремо: «new leads in Texas», Enter. 4. Окремо: відкрити /leads?status=sale, в AI ввести «exclusive leads in Florida», Enter.
- Екран: кроки 2–3: чипи Florida, Exclusive, Search: Florida (для Texas — Texas, New) — у рядку State і Status ті самі значення (Status = Exclusive / New). Крок 4: Sale зникає, лишається Exclusive.
- Запит: POST /api/ai_searches {user_input} → filters {"state":"FL","status":"exclusive"}; далі POST /api/leads/all з state=FL і status=exclusive; після нього немає другого /api/leads/all без status.
- БД: ai_searches (stl-dev, лише читання) — останній запис містить filters.status = "exclusive"; еталон для звірки. Нічого не пишемо.

## TC2 · P1 · AC1 — AI-режим без пошуку: рядок фільтрів видно
- Хто: покупець на dev, /leads, AI-режим.
- Кроки: 1. Відкрити /leads, увімкнути AI. 2. Нічого не вводити.
- Екран: під AI-полем (і saved filters) видно State / County / Status і «More Filters», як у Classic; порожньої білої картки нема.
- Запит: нових запитів на фільтри нема (лише початковий POST /api/leads/all).
- БД: —

## TC3 · P1 · AC2 — перезавантаження з фільтрами в URL
- Хто: покупець, AI-режим збережено (istl-search-mode).
- Кроки: 1. Відкрити /leads?state=FL&status=exclusive. 2. Reload (F5).
- Екран: рядок видно, State = Florida, Status = Exclusive, чипи Florida і Exclusive.
- Запит: POST /api/leads/all з state=FL, status=exclusive; URL не змінюється.
- БД: —

## TC4 · P1 · AC4/AC5 — відповідь лише з search, Clear all, «All leads»; ручна зміна значення
- Хто: покупець, AI-режим.
- Кроки: 1. В AI ввести «Houston» (відповідь {"search":"Houston"}). 2. Натиснути Clear all. 3. Виконати AI-пошук з фільтрами, натиснути піл «All leads». 4. Застосувати AI-пошук, потім у рядку вручну змінити State на Texas.
- Екран: після кроків 1–3 рядок лишається видимим; на кроці 4 чипи оновлюються, текст в AI-полі не змінюється.
- Запит: на кроці 4 новий POST /api/leads/all з state=TX (і збереженим status); URL оновлюється.
- БД: —

## TC5 · P1 · AC6/AC8 — More Filters і перемикання AI/Classic
- Хто: покупець, /leads.
- Кроки: 1. В AI-режимі відкрити «More Filters», задати значення, Apply. 2. Закрити drawer без Apply — перевірити скрол сторінки. 3. Перемкнути AI → Classic → AI.
- Екран: значення з Apply потрапляють у рядок і чипи; рядок не ховається й не скидається при перемиканні, порожньої картки над пошуком нема; сторінка скролиться (без overflow: hidden на body), у консолі нових помилок нема (AC10).
- Запит: після Apply один POST /api/leads/all з обраними значеннями.
- БД: —

## TC6 · P1 · AC7 — compact bar на десктопі та плаваюча піла на ≤767 px
- Хто: покупець, AI-режим, достатньо лідів для скролу.
- Кроки: 1. Десктоп: проскролити /leads — з вибраним статусом. 2. Ширина 375 px: те саме; повторити пункт «exclusive leads in Florida».
- Екран: десктоп — compact bar з кнопкою Filters і коректним лічильником (збігається з числом чипів). 375 px — замість нього плаваюча піла Filters, умови як у Classic; після AI-відповіді Status у рядку й чипі лишається.
- Запит: як TC1 (status=exclusive у /api/leads/all).
- БД: —

## TC7 · P2 · AC9 — Orders / MyCRM без змін
- Хто: покупець з доступом до /my-leads.
- Кроки: 1. Відкрити /my-leads. 2. Перейти на /saved-leads, потім назад на /leads з відкритим More Filters.
- Екран: /my-leads виглядає як до змін; на наступній сторінці drawer закритий і скрол працює.
- Запит: —
- БД: —

## Питання
- ❓ стан: /leads AI-режим — помилка BE POST /api/ai_searches — ні тікет, ні коментарі не кажуть, що має бути з рядком і чипами
