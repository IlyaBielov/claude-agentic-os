# QA-кейси — ISTL-7958 (r2, фікс-раунд: повернення QA Karmanov Artem 09.11, коментар 37883)
Джерела: опис · AC-3 (TC-3.4, TC-3.6), AC-6, AC-8 (TC-8.6) · рішення research gate 09.11 (усі чотири дефекти) · retro-1 § Регресійний QA-кейс · макети design/target-titanium-1280.png (QA RETEST control-plain) · BE controllers/affiliations.js:236

Примітка: лише FE, BE без змін. Кожне посилання відкривається в чистому профілі (без localStorage і sessionStorage), спершу дослівно, потім з параметрами. TITANIUM на dev має номер 743708. Бонус «$100» у варіантах не перевіряємо (питання до Natalia).

## TC1 · P1 · AC3 — /titanium з utm_source / fbclid / gclid відкриває сторінку RJ
- Хто: гість, чистий профіль, dev
- Кроки: 1. Відкрити /titanium — еталон. 2. Новий чистий профіль: /titanium?utm_source=test. 3. Те саме з /titanium?fbclid=test. 4. Те саме з /titanium?gclid=test. 5. /titanium?utm_source=qa&fbclid=qa7958.
- Екран: у всіх випадках сторінка RJ як у design/target-titanium-1280.png (фото RJ Bates, «Recommended by most trusted wholesalers on the planet», «Sign up and get a $100 bonus»), не стара сторінка-конструктор; CTA веде на signup.
- Запит: GET /api/affiliations/code/titanium (код без хвоста «?…»)
- БД: —

## TC2 · P1 · AC6 — у полі «Referral code» тільки код, без UTM
- Хто: гість, чистий профіль
- Кроки: 1. Відкрити /QA7437?utm_source=test&utm_medium=cpc. 2. Натиснути CTA. 3. На кроці 2 signup подивитись поле «Referral code». 4. Повторити для /titanium?utm_source=test. 5. Подивитись localStorage stl-auth-promocode.
- Екран: у полі «Referral code» лише QA7437 (для п.4 — titanium), без «?utm_…»; UTM не втрачаються як рекламні теги (sessionStorage stl-advertising-tags містить utm_source/utm_medium).
- Запит: GET /api/affiliations/code/QA7437 (без query у шляху); POST /api/auth/registration — promocode = QA7437, без «?utm_…»
- БД: user.promocode / affiliate-код = QA7437 без хвоста; localStorage stl-auth-promocode.code = QA7437

## TC3 · P1 · AC3 — числове посилання RJ відкриває сторінку RJ
- Хто: гість, чистий профіль; потрібен номер афіліата TITANIUM (743708 на dev)
- Кроки: 1. Відкрити /743708. 2. Новий чистий профіль: /homepage?affiliation=743708. 3. /743708?utm_source=test. 4. Для порівняння /homepage?aff=TITANIUM.
- Екран: у п.1–3 така сама сторінка RJ, як у п.4 і в target-titanium-1280.png, не стара сторінка; номер чужого афіліата без hero (інший афіліат) RJ не показує.
- Запит: GET /api/affiliations/code/743708 (BE шукає за номером) → 200 з афіліатом TITANIUM
- БД: —

## TC4 · P1 · AC8 — chunk варіанта A/B не завантажився: звичайний банер з CTA
- Хто: гість у варіанті A, потім у B (форсувати ?ab=a / ?ab=b на dev або мок GrowthBook features через page.route); у запиті заблокувати chunk варіанта (page.route abort або 404 на chunk aff-header-a / aff-header-b)
- Кроки: 1. Відкрити /homepage?aff=<код без hero>&ab=a із заблокованим chunk. 2. Те саме для ab=b. 3. Натиснути CTA.
- Екран: замість порожнього блоку .aff-header-reserve ~700px — стандартний банер (те, що @defer замінює) з видимою кнопкою CTA; CTA веде на /auth/signup; сторінка не порожня і не стрибає; без блокування chunk варіант показується як раніше.
- Запит: запит chunk — failed/404; інших нових запитів нема
- БД: —

## TC5 · P2 · AC3 — регістр і повторний вхід
- Хто: гість, у localStorage вже є stl-auth-promocode зі старого відвідування (застарілі дані: код із хвостом «titanium?utm_source=old»)
- Кроки: 1. Підкласти stl-auth-promocode.code = «titanium?utm_source=old». 2. Відкрити /homepage. 3. Відкрити /TITANIUM?utm_source=x.
- Екран: п.2 — не падає і не зависає; п.3 — сторінка RJ (регістр не важливий); у полі «Referral code» на signup немає «?utm_…».
- Запит: GET /api/affiliations/code/<код без хвоста>
- БД: —

## Питання
- ❓ стан: /homepage зі збереженим старим кодом із хвостом «?utm_…» — застарілі дані — тікет не каже, чи чистити вже збережений у localStorage код із хвостом (TC5 п.2 без очікуваного результату щодо очищення)
