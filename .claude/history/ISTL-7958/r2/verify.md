
## round 1 · 2026-11-05 · tree d7293e9d243188eb9aef29dae4d8234ced572282
Прапорець `aff-header-variant` на dev не створений: варіанти форсувались моком відповіді GrowthBook (page.route); TITANIUM замокано (GET /api/affiliations/code/TITANIUM). Форму реєстрації не відправляв.
- TC1 — PASS (mocked TITANIUM): ?aff=, ?affiliation=, ?aff=titanium та лише localStorage `stl-auth-promocode` → RJ (PARTNER INVITE, заголовок, RJ Bates III); текст «CONSTRUCTOR» мокового hero не з'являвся; GET /api/leads/public (вікно лідів) для RJ не йде, лише POST списку лідів самої сторінки
  shot: screens/r1/tc1.png
- TC2 — PASS (mocked): флаг 0 / 1 / не заданий → завжди RJ; у dataLayer немає `aff-header-variant` для RJ-візиту
- TC3 — PASS: FAMILY при флаг 0 / 1 / вимк → hero конструктора (app-affiliate-code), не A/B/RJ
  shot: screens/r1/tc3.png
- TC4 — BLOCKED (середовище: флаг/експеримент на dev не створений; розподіл 50/50 і sticky-бакетинг не перевірити). Рендер при 0 → A (aff-page, вікно лідів, 2 POST /api/leads/public), при 1 → B (телефон + картка AI Call Summary) підтверджено моком
  shot: screens/r1/tc4-a.png, screens/r1/tc4-b.png
- TC5 — PASS: /homepage без коду та флаг вимк / GrowthBook недоступний → HomepageDefaultBanner одразу (не порожній екран). Невалідний ?aff=ZZZ дає старий банер «750+ verified leads daily… Create your account» — так само, як на origin/main (гілка isDefaultContext без змін), A/B не вмикається
  shot: screens/r1/tc5.png, screens/r1/tc5b.png
- TC6 — PASS (mocked experiment): CTA у A/B веде на /auth/signup; з мок-правилом-експериментом `cta_click_signup_banner` має `ab_test_id: "first-coupon:1, aff-header-variant:1"`; для RJ ідентифікатора `aff-header-variant` нема. При простому значенні флага (без правила експерименту) ідентифікатора в події нема — атрибуція залежить від того, що флаг на dev буде експериментом
  shot: screens/r1/tc6-a.png, tc6-b.png, tc6-rj.png
- TC7 — PASS: для A, B, RJ після CTA `stl-auth-promocode` = код афіліата, utm_source/utm_campaign у sessionStorage `stl-advertising-tags`, на /auth/signup поле Referral code; до POST /api/auth/registration не доходив (6-кроковий funnel, форму не відправляв)
  shot: screens/r1/tc7.png
- TC8 — PASS: одна картка 2x2 з малими іконками, на мобільному один стовпець як у zip
  shot: screens/r1/tc8-mobile.png
- TC9 — PASS: корал, стрілка в CTA, Watch quick overview з play, зелені галочки, Poppins, градієнт. Примітка: при 1920px заголовок в нашому контейнері (649px) переноситься на 3 рядки, у zip (653px) — на 2; різниця 4px, не вважаю дефектом
- TC10 — PASS: червоне сяйво, темна картка-підпис на лівому нижньому куті фото
  shot: screens/r1/tc1.png
- TC11 — PASS: A і B візуально збігаються з aff-page / aff-page-c (перки 2x2, стрілка, галочки)
- TC12 — PASS: Wistia-плеєр відкривається по кліку (запит medias/xqs0agu3ee лише після кліку), Esc закриває, відео на паузі, URL не змінився
  shot: screens/r1/tc12.png
- TC13 — PASS: localStorage TITANIUM + ?aff=FAMILY → виграє URL: hero FAMILY, `stl-auth-promocode` перезаписано на FAMILY
- TC14 — PASS (mocked hero_active=false): ?aff=TITANIUM → RJ
### Вердикт: PASS

## round 2 · 2026-11-05 · tree 907708401a3ea48ae0b1337ab1c2255dda98bc9f
- TC2 — PASS: /homepage?aff=TITANIUM&ab=a і &ab=b → в обох RJ-сторінка (RJ Bates III), у dataLayer і запитах немає експозиції/ab-id aff-header-variant (є лише чужий first-coupon:1)
  shot: screens/r2/tc10.png
- TC10 — PASS: червоне радіальне сяйво за RJ, темна заокруглена картка «Recommended… / RJ Bates III / Titanium Investments» накладена на нижній лівий кут фото, фото впритул до низу hero; збігається з еталоном :4290/RJ/RJ/ (мобільний не дивився, лише 1440)
  shot: screens/r2/tc10.png
- TC11 — PASS: A (?ab=a) — перки однією карткою 2x2 з малими іконками, CTA зі стрілкою, галочки; B (?ab=b) — перки 2x2 без картки, стрілка, галочки — як в aff-page / aff-page-c. Без експозиції. Дрібниця: у B немає годинника/нотча телефону і ліній-малюнка на тлі (поза межами кейсу)
  shot: screens/r2/tc11a.png, screens/r2/tc11b.png
- TC12 — FAILED (код): TITANIUM, клік «Watch quick overview» → модалка відкрилась (16:9 ~1000px, закруглення, кругла кнопка закриття над правим кутом, Esc і клік поза закривають, body overflow hidden), АЛЕ темний оверлей не накриває шапку сайту: Login / Create Free Account / Book a Demo лишаються яскравими; в еталоні :4290/aff-page/aff-page/ шапка затемнена (очікувалось: оверлей над усім, включно з хедером)
  shot: screens/r2/tc12.png (еталон: screens/r2/ref-modal.png)
### Вердикт: FAIL (1 код)

## round 3 · 2026-11-05 · tree f331f9744e99756f5552f272a0c08ed463100b86
- TC10 — PASS: RJ на 1440, 620 і 390 — округле червоне сяйво за фото, не вертикальна смуга; темна заокруглена картка «Recommended by… / RJ Bates III / Titanium Investments» накладена на нижній лівий кут фото. B без сяйва, A — м'яке кругле сяйво.
  shot: screens/r3/tc10.png (ще rj390f.png, rj620f.png, a390f.png, a620f.png, b390f.png)
- TC11 — PASS: A і B на 1440 — перки 2x2 з малими іконками, CTA зі стрілкою →, галочки перед fine print. Порівняно візуально, без піксельного diff із zip (4290 не знімав).
  shot: screens/r3/tc11.png (b1440.png)
- TC12 — PASS: клік «Watch quick overview» відкриває Wistia-модалку (запити fast.wistia.com лише після кліку); оверлей (z=10000000) накриває хедер і червону кнопку телефону на 1440x900 і 1280x600; × видно і клікабельний (elementFromPoint = кнопка). Закриття × / Esc / клік поза вікном — модалка закривається, плеєр знімається з DOM, URL лишається /homepage.
  shot: screens/r3/tc12-1440.png, tc12-1280.png
### Вердикт: PASS

## round 4 · 2026-11-05 · tree 8b117af44f3fff4a4bd01142c20bd3ffb1b8969a
- TC1 — PASS: aff=0gjL на чистому профілі дає A (affiliate-headers=0): вікно app.ispeedtolead.com/leadfeed, «Live feed», підказка пошуку крутиться City/County/State/ZIP, grade змінюється (B+→A→A+→B), три кроки з галочками, AI Call Summary, рядки під карткою; цикл безперервний. `?ab=b` на A-профілі нічого не форсує (лишився A, також після 3 reload і в новій вкладці). Запит публічних лідів — POST /api/leads/public (не GET, як у кейсі), 2 на завантаження, на циклах нових нема.
  shot: screens/r4/tc1.png
- TC2 — PASS: 200 → реальні картки; 500 і `[]` (page.route) → вікно з fallback-даними (McCordsville…), без порожнього вікна; у консолі лише мережеві записи самого 500.
- TC3 — PASS: B (affiliate-headers=1): дата/годинник, стос із 4–5 сповіщень по одному, картка AI Call Summary слідує за найновішим лідом (McCordsville→Glastonbury→South Bradenton), без розсинхрону.
  shot: screens/r4/tc3.png
- TC4 — PASS: CTA → /auth/signup → go-back, двічі для A і B: кількість мутацій DOM у вікні за 12 с після повернення = до виходу (A ~180–191, B 250), тобто без подвоєння; помилок нема.
- TC5 — PASS: reduced-motion: 0 мутацій за 8 с; A — три галочки, summary, grade видно; B — 4 сповіщення + картка видно.
  shot: screens/r4/tc5-a.png, tc5-b.png
- TC6 — PASS (mocked значення фічі через page.route на GrowthBook features): 0 → A, 1 → B; false, null, "a", 2, true, фіча відсутня → стандартний банер, без aff-header-*; для false у exp_id нема `affiliate-headers`. Реальна фіча dev: 50/50 по anonymous_id (8 чистих профілів: 5×A, 3×B). У коді лише ключ `affiliate-headers`.
  shot: screens/r4/tc6.png
- TC7 — PASS: 3 reload — той самий варіант (A і B); клік CTA → /auth/signup, dataLayer `cta_click_signup_banner` з `ab_test_id: "first-coupon:0, affiliate-headers:0"` (A) / `…affiliate-headers:1` (B), utm_source/utm_campaign у event_properties; aff і utm зберігаються в localStorage `stl-auth-promocode` / sessionStorage `stl-advertising-tags` (URL CTA без query — так само, як у CONTROL-банера).
- TC8 — PASS (mocked значення 0/1/false): aff=TITANIUM → завжди RJ (за кодом, TITANIUM на dev нема); aff=FAMILY → свій hero; A/B не показуються, `affiliate-headers` у exp_id нема.
- TC9 — PASS: світіння A/RJ на 980/800/700/620/600 — коло 640×640, на 390 — 423px; горизонтального скролу нема на жодній ширині (A, RJ, B); на 1200 — як раніше (еліпс 741px по ширині); B без світіння (radial відсутній).
  shot: screens/r4/tc9-a-980.png
- TC10 — PASS: 390px — без горизонтального скролу (документ), вікно A і телефон B вміщуються, CTA клікабельна (→ /auth/signup) і до, і після прокрутки.
  shot: screens/r4/tc10-a.png, tc10-b.png
- Нотатка (не кейс): зсув макета при троттлінгу GrowthBook (відповідь features +2.5 с). Резерв висоти тримається: банер 700/1200/1530px (≥980 / ≤980 / ≤620), після появи варіанту висота не змінюється; залишок усередині вікна/телефона: A 0.022+0.012, B мобільний 0.030. Але є зсув ~1.3 с (до відповіді GrowthBook) через `homepage__wrap`: 0.093 (1440) / 0.249 (800) / 0.320 (500) — з'являється резервований блок під уже відмальований search-filters. У контролі без aff того ж замірy: 0.019 / 0.098. Не FAILED (кейс це не називає), для уваги.
### Вердикт: PASS

## round 5 · 2026-11-05 · tree 0304238eb7f6ad82b0c0b7b24c89bed642799b55
- TC1 — FAILED (код): A (affiliate-headers=0, aff=0gjL, чистий профіль): вікно leadfeed анімується (підказка State/ZIP/City/County, картки Memphis→Glastonbury→Rockville→South Bradenton, «40,000+ leads found», три кроки, AI Call Summary), POST /api/leads/public ×2 на завантаження; видимий фокус-ринг на «Watch quick overview» (solid 2px білий) є; Enter відкриває модалку, фокус на × (aria-label «Close video»); Tab вперед лишається в модалці (× → iframe); Esc / × повертають фокус на кнопку. АЛЕ Shift+Tab з × виходить з модалки на сторінку під оверлеєм («Next page» → «page 46» …) — focus trap не замкнений назад.
  shot: screens/r5/tc1.png, tc1-focus-a.png
- TC3 — FAILED (код): B (affiliate-headers=1): видимий фокус-ринг на «Watch quick overview» (solid 2px), Enter → фокус на ×, Tab вперед у межах × ↔ iframe, Esc / × повертають фокус на тригер. Телефон B за 70 с перебрав усі 6 лідів по колу (Memphis, Glastonbury, Rockville, South Bradenton, Eustis, McCordsville), без повтору на кожному тіку — ОК. АЛЕ Shift+Tab з × (діалог role=dialog aria-modal=true, inert нема) переходить на посилання пагінації сторінки під оверлеєм («Next page», «page 46»): така сама діра в trap.
  shot: screens/r5/tc3.png, tc3-focus-b.png, tc3-modal-b.png, tc3-shifttab-leak.png
- Нотатка: Esc, коли фокус усередині Wistia-iframe, не закриває модалку (подія не йде на сторінку) — кейс це не вимагає, не FAILED.
### Вердикт: FAIL (2 код)

## round 6 · 2026-11-05 · tree 0059cc388731f2c284e2c4fd04139e02230505a7
- TC1 — PASS: A (aff=0gjL, чистий профіль): вікно leadfeed (`Live feed`, `leads found`) анімується, POST /api/leads/public ×2 на завантаження. Фокус-trap: Tab до «Watch quick overview», Enter → фокус на × (Close video); Tab/Shift+Tab 9 разів — фокус лише × ↔ iframe, на сторінку під оверлеєм не виходить; Esc і × повертають фокус на тригер.
  shot: screens/r6/tc1.png, tc1-focus-a.png
- TC3 — PASS: B (affiliate-headers=1): ті самі перевірки trap (Tab ×4, Shift+Tab ×6 з ×) — фокус лише × ↔ iframe, dlg=true завжди; × і Esc повертають фокус на тригер. Телефон: 60 вибірок за ~90 с — у стосі сповіщень жодного дубля ліда (dup=0), ліди йдуть по колу.
  shot: screens/r6/tc3.png, tc3-modal-b.png
### Вердикт: PASS

## round 7 · 2026-11-05 · tree d1fbf3a312451d1867a0aaa701ced277fee54703
- TC1 — PASS (лише дельта фіксу, фокус модалки Watch quick overview; цикл анімації з TC1 не дивився): відкрив «Watch quick overview» → фокус на «Close video» (×); Tab×5 і Shift+Tab лишаються в модалці (далі фокус у Wistia-iframe, Esc з iframe до сторінки не доходить — особливість кросдоменного iframe); Esc із фокусом на × → модалка зникла з snapshot, фокус на тригері; швидке відкриття+закриття (click, Esc, Close в тому самому тіку) → фокус лишається на тригері, × не краде фокус.
  Зауваження: у DOM лишається прихований елемент `aff-video-modal` (display:none) після закриття — на екрані його нема.
  shot: screens/r7/tc1.png
### Вердикт: PASS

## round 8 · 2026-11-09 · tree 7760a1c288f62721d7f7e28bd1b0f8ddcb3b5be2
Гість, чистий профіль на кожен перехід (localStorage/sessionStorage очищені). Форму реєстрації не відправляв (POST /api/auth/registration не йшов, у БД нічого не писав).
- TC1 — PASS: /titanium, ?utm_source=test, ?fbclid=test, ?gclid=test, ?utm_source=qa&fbclid=qa7958 → усюди сторінка RJ (RJ Bates, «Recommended by most trusted wholesalers on the planet», CTA «Sign up and get a $100 bonus» → /auth/signup); запит завжди GET /api/affiliations/code/titanium без хвоста «?…»; utm_source/fbclid лежать у sessionStorage `stl-advertising-tags`.
  shot: screens/r8/tc1.png
- TC2 — PASS (без POST реєстрації): /QA7437?utm_source=test&utm_medium=cpc → GET /api/affiliations/code/QA7437; localStorage `stl-auth-promocode.code` = QA7437; sessionStorage `stl-advertising-tags` = utm_source/utm_medium; CTA → /auth/signup, поле «Referral code» = QA7437. Для /titanium?utm_source=test поле = titanium. Перевірку user.promocode у БД та POST /api/auth/registration не робив (створення акаунта на dev).
  shot: screens/r8/tc2.png
- TC3 — PASS: /743708, /homepage?affiliation=743708, /743708?utm_source=test → сторінка RJ як у /homepage?aff=TITANIUM; GET /api/affiliations/code/743708 → 200 (далі GET …/TITANIUM → 200); `stl-auth-promocode` = 743708.
  shot: screens/r8/tc3.png
- TC4 — PASS (mocked): GrowthBook features замокано (affiliate-headers = 0 → A, 1 → B), код без hero QA7437. У dev-збірці deps @defer інлайнені в чанк маршруту (блок чанка ламає весь застосунок, не лише банер), тому відмову підвантаження змоделював підміною DepsFn на Promise.reject. Результат і для A, і для B: замість .aff-header-reserve — стандартний банер (app-homepage-default-banner, 400px, без резерву), CTA «GET MOTIVATED LEADS» → /auth/signup; без підміни — A (774px) і B (700px) показуються як раніше.
  shot: screens/r8/tc4-v0.png, tc4-v1.png
- TC5 — PASS: підкладений stl-auth-promocode.code=«titanium?utm_source=old» → /homepage не падає, GET /api/affiliations/code/titanium (без хвоста), код у сховищі перезаписано на «titanium», сторінка RJ; /TITANIUM?utm_source=x → RJ, сховище titanium, поле «Referral code» на signup = titanium без «?utm_…».
  shot: screens/r8/tc5.png
- Нотатка (не кейс): консольні помилки лише середовищні (favicon-test.png на :4200, GSI/FedCM, 404 на корінь api).
### Вердикт: PASS
