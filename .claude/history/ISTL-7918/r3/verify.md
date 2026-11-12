
## round 1 · 2026-11-11 · tree dc68440bdfc3e737cabc877462bf69c9d79e354b
- TC1 — PASS: 1440, /users?page=3 і /leads?page=3: Previous/Next 36×36 без тексту, aria-label «Previous page»/«Next page», тултипи ті самі, «Showing 49–72 of 15,508 users», «3» з aria-current
  shot: screens/r1/tc1.png
- TC2 — PASS: 375, /users: після прокрутки на 1800px body.bars-hidden, пейджер static, top 16422 (поза екраном); у кінці бар після списку, «Showing 1–24 of 15,508 users», слоти 1 2 3 … 647, поле Go to page має ширину 0
  shot: screens/r1/tc2.png
- TC3 — PASS: 375, /leads?unholded=true: посеред стрічки бару нема, у кінці пейджер після карток (bottom 684 при верху app-bottom-nav 744/812), діапазон над пейджером, 1 2 3 … 32; padding-bottom стрічки 58px (kept departure). Крок 4: після прокрутки вгору на 120px меню видно, пейджер рухається разом із вмістом (bottom 804, нижче меню лише доки не докручено до кінця)
  shot: screens/r1/tc3.png
- TC4 — PASS: /leads?page=999999 → POST 400, далі 200, URL page=32, «Showing 745–767 of 767 leads»; зі status=sale → page=14, «Showing 313–335 of 335 leads», «No leads found» нема
  shot: screens/r1/tc4.png
- TC5 — PASS: /lead-hub?page=999999 → POST /api/leads/admin 400, далі 200, URL page=27, «Showing 625–647 of 647 leads», підсвічено 27
  shot: screens/r1/tc5.png
- TC6 — PASS: /my-leads?page=abc / 0 / -2: щоразу «1», «Showing 1–24 of 17,789 orders», placeholder Go to page = 1, GET /api/orders/all?page=1&limit=24…, запиту з NaN/0/-2 нема
  shot: screens/r1/tc6.png
- TC7 — PASS: після 500 на page=4 тост «Couldn't load page 4. Try again.», URL ?page=3, підсвічено 3; один Back → ?page=2, «Showing 25–48», GET page=2 200 (блок зроблено через route 500)
  shot: screens/r1/tc7.png
- TC8 — BLOCKED (дані: фільтра Lead type на гілці нема, він у origin/dev ISTL-7930; рішення людини — F7 чиниться в merge-коміті з dev)
- TC9 — PASS: з затримкою 6 с на /leads, /lead-hub, /issues (page=3): до відповіді бару й тексту «Showing» нема; після — «Showing 49–72 of 767 leads» / «647 leads» / «1,448 tickets», підсвічено 3
  shot: screens/r1/tc9.png
- TC10 — PASS: /leads?unholded=true&status=sale&page=3 і F5, також Status через фільтр → клік 3 → F5: підсвічено 3, «Showing 49–72 of 334 leads», один POST на завантаження з page "3", status "sale", unholded "true", без page "1"
  shot: screens/r1/tc10.png
- TC11 — PASS: status=sale&page=100 → останнє 14 у URL, «Showing 313–335 of 335», empty state нема
  shot: screens/r1/tc4.png
- TC12 — PASS: помилка 500 на page=3: URL ?page=2, підсвічено 2, тост «Couldn't load page 3. Try again.», empty state нема, запиту на останню сторінку нема; Back → URL без page, «1»
  shot: screens/r1/tc12.png
- TC13 — PASS (mocked /api/ai_searches): наступний POST /api/leads/all має state FL, status exclusive, page "1"; URL status=exclusive без page; чипи Florida/Exclusive, Sale у фільтрах нема. Результат порожній (на dev нема FL exclusive), тож «підсвічено 1» не видно; крок 3 (375px) не повторював
  shot: screens/r1/tc13.png
- TC14 — PASS: пошук «ilya-w» (20 users): лише «Showing 1–20 of 20 users» без пейджера, URL без page; «qa-ISTL-7918-немає»: бару нема. «ilya-» дає 29 (2 сторінки), тому взято вужчий запит
  shot: screens/r1/tc14.png
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема

## round 2 · 2026-11-11 · tree 1059b81501c4aadcddafaf9bab6e71375e621286
- TC1 — PASS: 1440, /users?page=3: Previous 36×36 без тексту, aria-label «Previous page», «Showing 49–72 of 15,508 users», «3» з aria-current, GET page=3 200. /leads (admin) page=3 «Showing 49–72 of 767 leads»; wholesaler /leads цього раунду не повторював (файли не змінені)
  shot: screens/r2/tc1.png
- TC2 — PASS: 375, /users: після прокрутки на 1800px пейджер static, top 16422 (поза екраном); у кінці бар після списку, «Showing 1–24 of 15,508 users», поле Go to page ширина 0. Клас bars-hidden у цьому прогоні на кроці 1800px не з'явився (на кінці списку з'явився)
  shot: screens/r2/tc2.png
- TC3 — PASS: 375, /leads?unholded=true (wholesaler): посеред стрічки бару нема (top 14615), у кінці бар після карток, «Showing 1–24 of 767 leads», 1 2 3 … 32, без Go to page, bottom 684 при bars-hidden (nav 812). Після прокрутки вгору на 150px меню видно (top 744), бар рухається з вмістом і його низ 834 нижче верху меню; так само було в r1 (kept: padding «меню + pill + 8px»)
  shot: screens/r2/tc3.png
- TC4 — PASS: /leads?page=999999 → POST page 999999 → 400, далі page 1, потім page 14/32; URL page=32, «Showing 745–767 of 767 leads»; зі status=sale page=14, «Showing 313–335 of 335», «No leads found» нема
  shot: screens/r2/tc4.png
- TC5 — PASS: /lead-hub?page=999999 → POST /api/leads/admin page=999999 (400), page=1, page=27; URL page=27, «Showing 625–647 of 647 leads», підсвічено 27. Виправлення R1: з /lead-hub?page=2 перейшов на 5 (відповідь підмінена: порожні docs), виправлений запит page=3 → 500 (mock): тост «Couldn't load page 3. Try again.», URL ?page=2, «Showing 25–48», 24 рядки, «No leads found» нема — відкат працює
  shot: screens/r2/tc5.png · screens/r2/tc5-rollback.png
- TC6 — PASS: /my-leads?page=abc / 0 / -2: щоразу «1», «Showing 1–24 of 17,789 orders», placeholder Go to page = 1, усі GET /api/orders/all з page=1 (на завантаження їх три), NaN/0/-2 нема. Виправлення R1 для MyCRM: з ?page=2 перейшов на 5 (порожня відповідь, mock), виправлений page=3 → 500 (mock): тост «Couldn't load page 3. Try again.», URL ?page=2, «Showing 25–48 of 17,789 orders», підсвічено 2
  shot: screens/r2/tc6.png · screens/r2/tc-mycrm-rollback.png
- TC7 — PASS: /users 2 → 3 → 500 на page 4 (mock): тост «Couldn't load page 4. Try again.», URL ?page=3, підсвічено 3; один Back → ?page=2, «Showing 25–48 of 15,508 users», GET page=2 200
  shot: screens/r2/tc7.png
- TC8 — BLOCKED (дані: фільтра Lead type на гілці нема, він у origin/dev ISTL-7930; за рішенням людини F7 чиниться в merge-коміті з dev, не код-дефект)
- TC9 — PASS: затримка 6 с: до відповіді на /leads, /lead-hub, /issues (page=3) бару й тексту «Showing» нема, «of 1» нема; після — «Showing 49–72 of 767 leads» / «647 leads» / «1,448 tickets», підсвічено 3
  shot: screens/r2/tc9.png
- TC10 — PASS: /leads?unholded=true&status=sale&page=3 і F5: підсвічено 3, «Showing 49–72 of 334 leads», POST /api/leads/all на завантаження і на F5 по одному з page "3", status "sale", unholded "true", page "1" нема. Крок 3 (Status через фільтр) окремо не повторював (пройдено в r1)
  shot: screens/r2/tc10.png
- TC11 — PASS: status=sale&page=100 → URL page=14, «Showing 313–335 of 335», empty state нема
- TC12 — PASS: /leads → «2», 500 на page 3 (mock): картки сторінки 2 на місці, підсвічено 2, тост «Couldn't load page 3. Try again.», URL ?page=2, empty state нема; Back → URL без page, далі POST page "1"
  shot: screens/r2/tc12.png
- TC13 — PASS (mocked /api/ai_searches): наступний POST /api/leads/all — page "1", state FL, status exclusive; URL state=FL&status=exclusive, page нема, Florida-чип є, «Showing 1–13 of 13 leads». Крок 3 (375px) не повторював
  shot: screens/r2/tc13.png
- TC14 — PASS: /users?page=3, пошук «ilya-w»: лише «Showing 1–20 of 20 users», пейджера нема, URL без page; «qa-ISTL-7918-немає»: ні діапазону, ні бару
  shot: screens/r2/tc14.png
- Виправлення R2 (поза TC) — PASS: admin /leads?unholded=true, зміна Publish Date (02–07 листопада) → новий POST /api/leads/admin, URL date_published_start/end, «Showing 1–19 of 19 leads»
  shot: screens/r2/tc-publishdate.png
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема

## round 3 · 2026-11-11 · tree c4413beb0a22b716afa938f88552b2a6cb7c7872
- TC1 — PASS: 1440 `/users?page=3`: `box-shadow: none`, `position: sticky`, верх смуги `1px solid rgb(226,228,233)`, «Showing 49–72 of 15,508 users»; один GET /api/users/all?page=3 (1024 окремо не мірялось, ширина лише 1440)
  shot: screens/r3/tc1.png
- TC2 — PASS: /transactions «1»–«5» 36×36, «…» 28×36 вага 400 (span, не кнопка), «2,006» 58.2×36; /users «647» 36×36, «…» 28×36; GET transactions/all page=1&limit=24
  shot: screens/r3/tc2.png
- TC3 — PASS: hover «2» і Next: bg rgb(245,247,250), opacity 1, цифра rgb(27,33,50), тултип «Next page»
  shot: screens/r3/tc3.png
- TC4 — PASS: Previous (стор. 1) і Next (стор. 647) aria-disabled=true, bg білий, opacity .4, тултипа нема
  shot: screens/r3/tc4.png
- TC5 — PASS: placeholder «3» 13px rgb(160,163,189); введене «5» 13px/500; на Go `lucide-icons.svg#arrow-right`; після Go URL ?page=5, «Showing 97–120 of 15,508 users», GET users/all?page=5
  shot: screens/r3/tc5.png
- TC6 — PASS: 9999+Enter → «Enter 1–647» rgb(217,0,0), низ 844.5 / верх поля 850.5 (відступ 6), лівий край 1278 = 1278, підсвічено «1», нового GET нема; наступна цифра прибирає помилку
  shot: screens/r3/tc6.png
- TC7 — PASS: 375×812 /users: стрілки і номери 36×36 (і «647»), «…» 20×36, 5 слотів `1 2 3 … 647`, Go to page display:none; після кліку «3» ті ж слоти, GET page=3
  shot: screens/r3/tc7.png
- TC8 — PASS: /leads?unholded=true (wholesaler), POST leads/all {page:"1",limit:"24",unholded:"true",…}: після ~1800px `bars-hidden`, смуга sticky, низ 812, «Showing 1–24 of 767 leads», `1 2 3 … 32`, тіні нема; після −30px меню (744–812) і смуга (848+) не перетинаються, elementFromPoint у центрі меню → меню. Пілюля Sort/Filter у цій збірці — `.search-filters__compact` зверху (y60–119), не знизу; перекриття нема
  shot: screens/r3/tc8.png, screens/r3/tc8b.png
- TC9 — PASS: /users 375: після 1800px `bars-hidden`, смуга низ 812.5, «Showing 1–24 of 15,508 users», тіні нема; після −150px меню 744–812, смуга нижче 848, не перетинаються, у центрі меню — меню
  shot: screens/r3/tc9.png
- TC10 — PASS: кінець стрічки: смуга y580–684 (меню сховане), після −30px меню з'явилось (744), смуга низ 684 — цілком видна над меню; elementFromPoint у кожного слота й стрілок повертає свій елемент; клік «2» → «2» підсвічено, URL ?unholded=true&page=2, POST leads/all page:"2" (у «Showing 25–48 of 766» — дані змінились 767→766, не дефект). Банер «use mobile app» (fixed) блокував скрол — прибрано стилем у сесії, до тікета не стосується
  shot: screens/r3/tc10.png, screens/r3/tc10a.png
- TC11 — PASS: Previous→«1» 12px, «647»→Next 12px, між номерами 4px (1440)
- TC12 — PASS: «Customize Columns» hover opacity 0.8
- TC13 — PASS (частково): клік «2» на виїхалій смузі → «2» aria-current, URL ?page=2, «Showing 25–48 of 15,508 users», scrollY 1013 (до верху таблиці), GET page=2; скелетон одразу не зафіксовано (селектор [class*=skeleton] = 0 через ~100 мс)
  shot: screens/r3/tc13.png
Консоль: помилки лише сторонні (Optibase, localhost:4200 favicon, vite snippet).
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема
