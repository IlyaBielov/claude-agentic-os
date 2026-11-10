## round 1 · tree d7293e9d243188eb9aef29dae4d8234ced572282 · reviewer

## Review: ISTL-7958, A/B-тест хедера афіліатної сторінки + RJ.zip для TITANIUM (r3, повний раунд)

Діапазон: `origin/main...HEAD` порожній, бо комітів на гілці нема. Уся зміна лежить у робочому дереві: 2 tracked-файли змінено, 25 файлів нових і staged. Після останнього check PASS (round 2, 15:40:39) жоден файл у `src/` не змінювався.

### Blocking
Нема.

### Notes (not blocking)
- `homepage-banner.component.html:12-21` + `homepage-banner.component.ts:76-86`: афіліат без свого hero (context `default`) спершу бачить стандартний банер. Поки GrowthBook не відповів, `variant()` дорівнює `CONTROL`, тож `headerKind` = `'default'`. Коли варіант приходить (до 5 с), банер підміняється на A/B через `@defer`, і плейсхолдера на цей час нема. Так зроблено ще в r1, цей раунд цього не чіпав. Проте у 50/50 тесті це видимий стрибок контенту і CLS. Варто подумати про `@placeholder` або skeleton, поки `resolve()` не завершився.
- `aff-watch-overview.component.html:9`: `<a href="#">` при `<base href="/">` резолвиться в `/#`. Якщо Wistia-скрипт ще не завантажився або його заблоковано (adblock), клік веде на `/`, тобто зі сторінки афіліата. Патерн 1:1 скопійовано з `/get-leads`, де він уже на проді, тому це лише нотатка. Можна додати `(click)="$event.preventDefault()"` або взяти `<button>`.
- `aff-header-rj.component.html:110-117`: мобільного фото `rj-bates-hero-m.webp` з zip нема, на ≤980px вантажиться десктопне фото 879×885 (35 KB). План це свідомо прийняв.
- `homepage-banner.component.ts:78`: адмін на `/homepage?aff=TITANIUM` бачить конструктор, а не RJ, бо в `isEditPage()` є лише перевірка ролі, без перевірки маршруту. Це в плані («Рішення»). Відвідувачів не стосується.
- AC3 / атрибуція: `stl-auth-promocode` зберігається в localStorage, тому після одного візиту з `?aff=TITANIUM` будь-який наступний `/homepage` без коду показує RJ. План так і задумував, але для QA це пастка: стандартний банер треба перевіряти в чистому профілі.
- AC5: подія `cta_click_signup_banner` у RJ/A/B не несе варіант. Атрибуція йде через `trackingCallback` (`ab-test-id`) і погоджена на research gate. Зауваження до коду нема.

### Як подивитись усі три локально (на запит користувача, `npm start`, порт 4200)
- **RJ (TITANIUM)**: `http://localhost:4200/homepage?aff=TITANIUM` (або `?aff=titanium`). Прапорець і запис у БД не потрібні: гілка вмикається за кодом ще до відповіді API. Для адміна не показується, тож дивитись треба розлогіненим.
- **Стандартний банер**: `http://localhost:4200/homepage` у чистому профілі або після видалення `stl-auth-promocode` з localStorage, інакше підтягнеться збережений TITANIUM.
- **A і B**: у коді нема override через URL. Гілка A/B вмикається лише коли збігаються дві умови: (1) `?aff=<код афіліації з hero_active=false>`, тоді context = `default`; (2) GrowthBook `aff-header-variant` = `0` (A) або `1` (B). Локально `enableDevMode: true` (`environment.ts:23`), тож значення фічі можна задати через розширення GrowthBook DevTools. Без цього A і B готовим лінком не відкриються. Щоб мати прямі лінки, потрібен тимчасовий dev-only query-параметр, якого в diff нема.

### Verified OK
- Контракт: для TITANIUM `resolve()` не викликається (умова в `effect` + unit-кейси), тож експозиції в GrowthBook і `ab-test-id` нема. `GET /affiliations/code/:code` іде без змін, гілка `'rj'` його не чекає. `POST /api/leads/public` лише в A/B (`aff-live-leads`), у RJ його нема.
- AC2: афіліат з власним hero (context `affiliate`/`public`) потрапляє в `'hero'`, розмітка конструктора перенесена в `@default` без змісту-змін, лише змінилися відступи.
- AC3: `isRjAffiliateCode` не залежить від регістру, перевіряється першою (до skeleton і контексту), рендер без `@defer`, фото `rj-bates-hero.webp` байт у байт з RJ.zip (879×885, `priority`). Тексти (бейдж, h1, lede, перки, CTA, галочки, підпис) збігаються з `RJ/index.html`.
- Стандартний банер: 4 файли `homepage-default-banner.*` не змінені проти origin/main, обгортка `<div class="homepage-banner">` для `'default'` повернута.
- AC6: усі CTA ведуть через `routerLink="/auth/signup"`, як наявна кнопка «Create your account». Код іде через `stl-auth-promocode`, UTM через глобальний `attribution.service`.
- RxJS / signals: `AffHeaderVariantService` бере `take(1)` + `takeUntilDestroyed`, захищений від повторного виклику (`started`), таймаут 5 с поза зоною. `aff-live-leads` тримає `toSignal` з `catchError`, вкладених subscribe і витоків нема. Wistia-скрипти знімаються в `ngOnDestroy`.
- Іконки перків: явні `width/height: 34px` в RJ/A/B перебивають глобальний `img {width:auto}`. SCSS у px, BEM, без Tailwind, `::ng-deep` і `!important`. `innerHTML`, небезпечних URL і секретів нема.
- Тести: `homepage-banner.component.spec.ts` (RJ при null/loading/affiliate/public/default, без `resolve`), `aff-header-variant.service.spec.ts` (`isRjAffiliateCode`). Check round 2 PASS (tsc/lint/suite/build) на поточному дереві.
## round 2 · tree 907708401a3ea48ae0b1337ab1c2255dda98bc9f · fix delta

## Review: ISTL-7958, фікс-раунд 1 (delta d7293e9 → 9077084)

### Fix-round check
- **TC12: still failing (частково).** Власна модалка зроблена близько до `aff-page/index.html`: тригер став `<button>`, `<a href="#">` прибрано, тож перехід на `/` зник. Збігаються iframe `fast.wistia.net/embed/iframe/xqs0agu3ee?autoPlay=true`, фон `rgba(5,8,16,.86)`, бокс 16:9 `min(1000px,100%,(100dvh-88px)*16/9)`, radius 12px, кругла кнопка 42px над правим верхнім кутом, hover і focus-visible `#e3121a`. Esc (document і сама модалка) та клік поза боксом закривають, body блокується, фокус іде на ×, компонент один спільний для RJ, A і B. Але `z-index: 1000` нижчий за фіксований хедер сторінки (`99999`) і кнопку телефону (`9999999`), тож хедер досі не затемнений. Деталі в Blocking.
- **TC10: fixed.** `__visual` тепер має `align-self:end; justify-self:end; width:min(100%,560px); margin-bottom:calc(-1*clamp(32px,3.8vw,56px))`. Контейнер отримав `padding: clamp(28px,3.4vw,52px) clamp(16px,4.2vw,84px) clamp(32px,3.8vw,56px)`, від'ємний margin точно гасить нижній padding, і фото стоїть упритул до низу. На ≤980px: `justify-self:center; width:min(100%,440px); margin-top:8px`, margin-bottom успадковується, як у `RJ/index.html:47,74`. Caption `bottom: clamp(28px,4vw,56px)` теж як у zip (`:49`). A і B: у їхніх zip телефон або фід не заходять нижче контейнера (від'ємного margin нема), тож правки там не потрібні.
- **R1: fixed.** `forcedVariant()` читає `?ab=` без урахування регістру лише при `environment.production === false`, і `resolve()` виходить до GrowthBook, тож експозиція не шлеться. Без параметра або з невідомим значенням усе працює як раніше. Unit-тести покривають `a`, `B`, prod-ігнор і невідоме значення. `environment.dev/qa/staging/local` мають `production: false`, на dev параметр працює. SSR у проєкті нема, тож `document.location` безпечний.

### Blocking
- `aff-watch-overview.component.scss:51`: оверлей має `z-index: 1000`, а `.homepage-header` має `z-index: 99999` (`homepage2.component.scss:18`), `.homepage-phone-button` має `z-index: 9999999` (`:140`). Модалка перенесена під `<body>`, тому обидва фіксовані шари малюються поверх затемнення. Відтворення: `/homepage?aff=TITANIUM`, клікнути «Watch quick overview». Хедер (Login / Create Free Account) яскравий і клікабельний, червона кнопка телефону поверх відео. На вікні 1280×600 кнопка × опиняється на y≈12..54, під 80-px хедером, і її не натиснути. Fix: `z-index` вище за 9999999 (наприклад 10000000) або CDK Overlay чи MatDialog.

### Notes (not blocking)
- `aff-watch-overview.component.ts`: після закриття фокус не повертається на тригер, focus trap нема, тож Tab виводить фокус на сторінку під оверлеєм. У zip цього теж нема, тому це лише доступність.
- `aff-watch-overview.component.ts:68`: `removeStyle(body,'overflow')` знімає будь-який інлайн `overflow` з body, навіть якщо його поставив хтось інший. На цій сторінці такого не бачу.
- `aff-header-b.component.scss:16`: `padding: 48px 60px` проти zip `clamp(30px,3.6vw,56px) clamp(16px,4.2vw,84px) clamp(34px,4vw,60px)`. Розбіжність стара, цей delta її не чіпав.
- `aff-header-variant.service.spec.ts`: тест мутує `environment.production` і відновлює його в `afterEach`. Працює, але цей стан спільний для всього файлу.

### Verified OK
- R1: превʼю `?ab` діє тільки там, де викликається `resolve()` (context `default` + код афіліата, не TITANIUM). Prod його ігнорує. GrowthBook і `trackingCallback` при форсованому варіанті не викликаються.
- Модалка: `afterNextRender` переносить її під body, і `_ngcontent`-стилі там лишаються. У `ngOnDestroy` body розблоковується, вузол видаляється. iframe монтується лише при `isOpen()`, тож відео зупиняється при закритті. `bypassSecurityTrustResourceUrl` застосовано лише до константи, `innerHTML` і користувацьких URL нема. Скрипти Wistia більше не вантажаться.
- Подвійний Esc (host `document:keydown.escape` + `keydown.escape` на модалці) безпечний, бо `close()` має guard `if (!isOpen())`.
- Клік по iframe або по боксу модалку не закриває: `target !== currentTarget`.
- Check round 3 на дереві 9077084: tsc, lint, suite і build PASS.
## round 3 · tree f331f9744e99756f5552f272a0c08ed463100b86 · fix delta

## Review: ISTL-7958, fix-раунд (дельта 9077084 → f331f97)

Блокерів немає. Пункт TC11 з останнього раунду виправлено. Фікс z-index для модалки з round 2 теж є в цій дельті, він працює.

### Fix-round check
- **TC11 — fixed.**
  - **A і RJ:** у `aff-header-a.component.scss:183-197` та `aff-header-rj.component.scss:237-251` на ≤980px `::before` тепер квадрат. Він задається так: `top: auto`, `bottom: -8%`, `right: -25%`, `width: 110%`, `height: auto`, `aspect-ratio: 1`. Градієнт тепер `radial-gradient(circle closest-side, …)`. Оскільки top auto, висоту дає aspect-ratio, і пляма виходить круглою, а не розтягнутою на всю висоту хедера.
  - **Положення плями:** вона прив'язана до низу праворуч. `__visual` у DOM стоїть після `__copy`, тож на одноколонковій розкладці світіння лягає за вікна лідів у A і за фото в RJ.
  - **≤620px:** окремого правила немає, діє правило з ≤980px. При ширині 390px це квадрат приблизно 429px, видима частина має радіус близько 160px.
  - **B:** у `aff-header-b` псевдоелемента світіння немає, тож міняти нічого не треба.
- **Round 2 R1/TC12 (z-index модалки, є в цій дельті) — fixed.**
  - `.aff-video-modal` має `z-index: 10000000`.
  - Це вище за `.homepage-header` (99999), `.homepage-back-button` (100000), `.homepage-phone-button` (9999999) та Intercom (999999 !important).
  - Модалка через `afterNextRender` переноситься під `<body>`, тобто вона в кореневому stacking context. Атрибут емульованої інкапсуляції лишається на елементі, тож стилі застосовуються.
  - Хедер тепер затемнений і не клікабельний. На 1280×600 кнопка × над боксом (y≈12..54) малюється поверх хедера.

### Blocking
Немає.

### Notes (not blocking)
- `aff-header-a.component.scss:188`, `aff-header-rj.component.scss:242`: `width: 110%` рахується від ширини хедера. Тому в діапазоні 620–980px квадрат дуже великий: при 980px це близько 1078px, а видиме коло має діаметр близько 800px. Пляма кругла, але на планшетній ширині вона заходить і на правий бік тексту. Варто переглянути на 768–980px. Як варіант, обмежити розмір, наприклад `width: min(110%, 640px)`. Це питання дизайну, не баг.
- Блок світіння в A і RJ скопійовано один в один. Його можна винести в спільний mixin, але це лише стиль.

### Verified OK
- Дельта зачіпає лише 3 SCSS-файли, TS і шаблонів не міняє. Десктопні стилі (>980px) не змінено.
- `pointer-events: none` у `::before` збережено. `__container` має `z-index: 1`, тож світіння лишається під контентом. `overflow: hidden` на хедері обрізає все, що виходить за межі.
- У проєкті немає інших фіксованих шарів, які були б вищими за модалку на /homepage. Значення 2147483647 у timepicker та 99999999999999 у `.property--loader` стосуються інших сторінок і оверлеїв.
## round 4 · tree 8b117af44f3fff4a4bd01142c20bd3ffb1b8969a · two lenses

## Review: ISTL-7958 — A/B хедер афіліатної сторінки (A — вікно лідів, B — телефон, RJ для TITANIUM), лінза: логіка · контракт FE↔BE · RxJS/стан

### Fix-round check
Останній закритий раунд — round 5, перед ним round 4.
- R4 (round 4) — fixed: `headerKind === 'pending'` показує `.aff-header-reserve` з висотою з `_aff-header-height.scss` (700 / ≤980 1200 / ≤620 1530). У `@defer` для A/B є `@placeholder` того ж блоку, A і B мають той самий `min-height`. Що лишається: поки `isLoading`, видно старий skeleton гілки 'hero', бо до відповіді store контекст невідомий, і цього не уникнути. Коли GrowthBook за 5 с не відповів і прийшов CONTROL, резерв 700px змінюється нижчим стандартним банером. Чи поміщається контент A/B у 700px на 981–1200px, видно лише в браузері.
- R5 (round 5) — fixed: `?ab=` і `forcedVariant` з сервісу прибрані, кейси зі спеків теж.

### Blocking
Немає. Знахідки з відтворенням, від якої користувач чи BE отримав би хибний результат, не знайшов.

### Notes (not blocking)
- `components/aff-phone-feed/aff-phone-feed.component.ts:99`: `leads[(i * 4) % leads.length]` скопійовано з zip дослівно. Коли кількість лідів, що пройшли фільтр, кратна 4, телефон B крутить мало різних лідів: при 4 лідах щоразу той самий, при 8 — два, при 24 — шість. Наприклад, `/leads/public` повертає рівно 4 придатні ліди → кожні 3,4 с приходить «now» з тим самим містом, а резюме друкується знову. Fallback (6 лідів) дає 0→4→2. Варто брати крок, взаємно простий із `len`, або `i % len`. Це відхилення від макета, тож рішення за людиною.
- `components/aff-live-leads/aff-lead.ts:915` `stripHtml` декодує лише ` ` і `&`. Якщо в `summary.summary` прийдуть `'`, `"`, `<`, вони надрукуються в картці як є. Чи приходять такі сутності з BE, не перевіряв.
- `components/aff-watch-overview/aff-watch-overview.component.ts`: модалка фокусує кнопку закриття, але фокус не замкнений усередині і після закриття не повертається на «Watch quick overview». `code-accessibility.md` вимагає trap/restore. Подвійний Esc (на модалці й на `document:keydown.escape`) нешкідливий, бо `close()` має guard.
- `aff-feed-window.component.ts:54-59`, `aff-phone-feed.component.ts:68-73`, `homepage-banner.component.ts` `constructor`: `effect` запускає `play()` або `resolve()`, а ті синхронно пишуть у сигнали (`total`, `list`, `cardPhase` до першого `await`; `_variant` і `_resolved`, якщо GrowthBook уже готовий). Angular 22 таке дозволяє, lint пройшов, але це розходиться з правилом «effect не пише сигнали». Можна винести старт у `untracked` + `queueMicrotask` або в `afterNextRender`.
- `aff-feed-window.component.html:2`: тост «New seller in …» без `aria-live`. Він декоративний, тому це на розсуд.
- `aff-feed-motion.ts:749`: id завершених rAF не видаляються з `frames`. За 1600 мс це близько 100 записів на один `countUp`, і викликається він один раз, тож без наслідків.
- Скоуп тесту: у A/B потрапляє лише `context === 'default'` з кодом, тобто афіліат із `hero_active=false`, який зараз бачить банер з фото RJ (`homepage-default-banner`). Афіліати з `hero_active=true` без власних налаштувань ідуть у 'public'/'affiliate' і в тест не потрапляють. Це відповідає AC1/AC2 і рішенню з research/review, просто фіксую.
- Код афіліата береться також із localStorage (`homepage2.component.ts:74-78`). Відвідувач, який колись прийшов за афіліатним лінком, при наступних візитах на `/homepage` знову бачить A/B або RJ. Це узгоджено з AC4, проте вибірка тесту включає й повторні візити без `?aff`.

### Verified OK
- Контракт `POST /api/leads/public`: `getPublic(1, null, 24)` → `leadsListBody` = `{page:1, limit:24, sortField:'published_date', sortValue:'desc'}`. BE `publicSelect` (`controllers/leads.js:1040-1085`) віддає все, що читає `toAffLead`: `status`, `summary`, `predictor_rate`, `predictor_summary`, `lead_details`, `goal`, `source`, `city_details`, `state`, `_id`. `totalDocs` = total пошукового сервісу. Фільтр `status === 'exclusive'` не відкине всіх лідів через відсутність поля.
- Стан даних — дискримінований `AffFeed` (`loading | ready`). Помилка запиту → `catchError` → fallback (6 лідів, total 0 → «40,000+»). Менше 4 придатних лідів → fallback. `toSignal` з `initialValue`, голого subscribe нема.
- `AffHeaderVariantService`: `race(ready$, timer(5000))` + `take(1)` + `takeUntilDestroyed`, поза зоною з поверненням у зону на запис. Прапорець читається один раз (`started`), лише для default-контексту з кодом не TITANIUM. Отже експозиція GrowthBook (`trackingCallback` → `ab-test-id` в Amplitude/dataLayer) іде тільки з учасників тесту (AC5). Мапінг 0→A, 1→B, решта→CONTROL покритий спеком, ключ `affiliate-headers` перевіряється літералом.
- `headerKind`: TITANIUM (будь-який регістр) → 'rj' навіть під час завантаження, але не для адміна. Власний hero → 'hero'. Default без коду → стандартний банер, `resolve()` не викликається. Default з кодом → 'pending' → A/B/CONTROL.
- Таймери і rAF у `createFeedMotion` працюють поза зоною і скасовуються на destroy. Після destroy `wait` не резолвиться, тож цикли `for(;;)` «засинають» і не пишуть у знищені компоненти. Reduced motion (і jsdom без `matchMedia`) дає явний `return` після першого кадру, `cycleHint` і тост не стартують.
- Ключі `@for` стабільні: `track row.id` у вікні дублікатів не дає, бо лідів ≥ 4, а рядків 2 і кожен новий лід відрізняється від двох попередніх; `track note.key` у телефоні — монотонний лічильник. Стос тримає максимум 5 нотаток, 5-та має opacity 0. `afterRenderEffect` не зациклюється: його залежності `notes()` і `noteElements()`, а `offsets` він лише пише.
- Модалка відео: перенесення під `<body>`, `z-index` над хедером (раунд 2), блокування/розблокування прокрутки body, iframe монтується лише коли модалка відкрита, `ngOnDestroy` прибирає вузол і знімає блок. URL Wistia — константа через `bypassSecurityTrustResourceUrl`, `innerHTML` нема.
- AC6: CTA ведуть на `/auth/signup` так само, як наявний банер. Код афіліата лишається в localStorage (`setCodeToLocalStorage`), UTM зберігає `AttributionService` для всього застосунку. Регресії проти поточної поведінки нема.


## Review: ISTL-7958, повний раунд (r4: анімації A/B з макетів, ключ `affiliate-headers`, резерв висоти, без `?ab`)

Діапазон: `origin/main...HEAD` порожній, бо HEAD = origin/main (`edd0b80`) і комітів на гілці нема. Зміна — staged, unstaged і untracked файли в `src/app/pages/homepage2/homepage2-banner/**` та `src/assets/img/aff-header/**`.

### Fix-round check (закриті раунди 4–5 з fix-list, звірені по дереву)
- R1 (round 5, мок `?ab`): **fixed**. `forcedVariant` і читання `?ab` у `src/app/pages/homepage2` не знайдено. `resolve()` іде лише через GrowthBook, spec без `?ab`-кейсів.
- R1 (round 4, стрибок хедера): **fixed у межах fix-list**. `headerKind = 'pending'` → `.aff-header-reserve` (700 / 1200 / 1530px), `@defer` A/B має `@placeholder` тієї ж висоти, A і B мають `min-height` через той самий mixin. Залишковий стрибок описаний у нотатках.

### Blocking
- `aff-watch-overview.component.ts:58` — після закриття відео фокус не повертається на «Watch quick overview», і всередині модалки нема focus trap. Tab виводить фокус на сторінку під оверлеєм, хоча стоїть `aria-modal="true"`. Відтворення: Tab → Enter на «Watch quick overview» → Esc; далі фокус на `<body>`, наступний Tab іде з шапки сайту. Fix: запам'ятати тригер у `open()`, повернути на нього фокус у `close()`; `cdkTrapFocus` на `.aff-video-modal__box`.
- `aff-watch-overview.component.scss:1` — у кнопки «Watch quick overview» нема видимого фокусу, бо глобальні `body *:focus { outline: none }` (`src/styles.scss:316`) його прибирають, а власного `:focus-visible` нема. Відтворення: Tab від CTA до цієї кнопки в A, B або RJ — візуально нічого не змінюється. Fix: `&:focus-visible { outline: 2px solid …; outline-offset: 4px }`, окремий колір для `--light`.

### Notes (not blocking)
- `homepage-banner.component.ts:76-81` — поки `GET /affiliations/code/:code` не відповів, `isDefaultContext()` = false, тож `headerKind` = `'hero'` і показується skeleton старого банера (~550px). Потім він змінюється на резерв 700 / 1200 / 1530px, а потім на A/B. На 390px і Slow 4G (`/homepage?aff=0gjL`) контент нижче стрибає на ~900px ще до резерву. За текстом round 4 це поза скоупом («default-контекст + код афіліата»), але людина просила саме «прибрати стрибок». Варто спитати, чи показувати резерв і тоді, коли є не-TITANIUM код, а `context() === null`.
- `homepage-banner.component.ts:86` + `_aff-header-height.scss` — якщо варіант CONTROL (таймаут 5 с, нема фічі на prod, GrowthBook недоступний), афіліат бачить порожній темний блок 1530px на мобільному, а потім стандартний банер значно нижчої висоти. Поки на prod нема фічі `affiliate-headers`, так буде в кожного афіліатного відвідувача без hero. Це ще одна причина не мержити до прапорця на prod.
- `homepage-banner.component.scss:5` — резерв темний (`#343d51`) для обох варіантів, а B має світлий фон. Половина відвідувачів побачить спалах темний → білий.
- `aff-feed-window.component.html:133-145` — тост сховано лише через `opacity: 0`. Скрінрідер постійно читає «New seller · Asked for a cash offer · just now», також під reduced motion, коли тост не показується взагалі. Варто `aria-hidden="true"` на тост або `@if (toastOn())`. Так само `aff-phone-feed.component.html:136` — 5-та нотатка з `opacity: 0` лишається в дереві доступності.
- `aff-feed-window` / `aff-phone-feed` — контент оновлюється безкінечно і не має кнопки паузи (WCAG 2.2.2). `prefers-reduced-motion` враховано, тому лише нотатка. Розгляньте `aria-hidden` на всю декоративну «демо»-сцену або хоча б на рядки, що змінюються.
- `aff-feed-window.component.html:219`, `aff-phone-feed.component.html:170` — `<h4>` одразу після `<h1>`, пропущено рівні заголовків. Для декоративної сцени краще `<p>`/`<b>`.
- `aff-feed-window.component.html:343` — до відповіді `/leads/public` рядків під карткою нема, вони з'являються (2 × ~36px) лише після `ready`. На desktop це гасить `min-height`; на ≤980px, де висота хедера може бути більша за резерв 1200px, можливий невеликий зсув. Можна зарезервувати висоту `__rows`.
- SCSS-правило «без нових em/rem/calc»: нові `em` у `aff-feed-window.component.scss` (`9.3em`, `1em`) і `aff-phone-feed.component.scss` (`7.75em`, `1em`), нові `calc()` у `aff-watch-overview.component.scss:63,85` і `aff-header-rj.component.scss:45`. План частину з цього явно дозволив як «дослівне значення zip». Це стиль, не поведінка.
- `aff-feed-window.component.ts:54-59`, `homepage-banner.component.ts:161-166` — `effect` синхронно запускає код, що пише сигнали (`play()` → `total/list/cardPhase`, `resolve()` → `_variant/_resolved`). Lint пропускає, працює, але `code-async-signals.md` таке не любить.
- `aff-phone-feed.component.ts:99` — `leads[(i*4) % len]` з fallback-набором (6 лідів) крутить лише 3 різні ліди (0, 4, 2), і в стосі з'являються дублікати міста. Так само в zip.
- `aff-feed-motion.ts:327` — id завершених rAF-кадрів не видаляються з `frames`. `countUp` викликається один раз, тож росте лише на ~100 чисел. Не витік, але неохайно.
- `aff-watch-overview.component.ts:69` — `removeStyle(body, 'overflow')` знімає і чужий inline `overflow` (вже було в нотатках раунду 2).
- Контекст тесту (не з цього раунду): афіліат із `hero_active=true` без власних налаштувань потрапляє в `'affiliate'` або `'public'`, а отже в `'hero'`, і в A/B не бере участі, хоча «своєї сторінки» в нього фактично нема. Варто підтвердити з Natalia, якщо таких кодів багато.

### Verified OK
- AC1: `headerKind` дає `ab-a`/`ab-b` лише для `default`-контексту з не-TITANIUM кодом. Значення 0 → A, 1 → B, усе інше (включно з boolean/null/'1'/2) → стандартний банер. Ключ `'affiliate-headers'` перевіряє spec літералом.
- AC2/AC3: власний hero → `@default` (розмітка конструктора без змін за змістом). TITANIUM → `'rj'` до завантаження контексту, `resolve()` не викликається, тож експозиції нема.
- AC4/AC5: `resolve()` викликається один раз (`started`), `take(1)` + `takeUntilDestroyed`, таймаут поза зоною. Експозиція йде через `getFeatureValue` → `trackingCallback`.
- AC6: усі CTA (A, B, RJ) — `routerLink="/auth/signup"`. Код афіліата зберігається в localStorage (`homepage2.component.ts:73-88`), UTM — глобальний `attribution.service`.
- Стани фіду: `loading` → порожня оболонка вікна або телефона з «—», помилка або < 4 лідів → 6 fallback-лідів (`catchError`), `totalDocs = 0` → «40,000+». `toAffLead` відкидає не-exclusive ліди, ліди без summary або з grade C.
- Reduced motion: `wait`/`type`/`countUp` миттєві, цикл виходить після першого ліда, тост і перемикання підказки не запускаються. У CSS `animation`/`transition: none`. Spec перевіряє, що після кінцевого кадру нових рядків і нотаток нема.
- Таймери і rAF поза NgZone і скасовуються на destroy. Після destroy `wait` не резолвиться, цикл зависає без записів. `@for` трекається за `id`/`key`, дублікатів id у рядках при ≥ 4 лідах нема.
- Безпека: `innerHTML` нема. `stripHtml` лише чистить текст для інтерполяції. `bypassSecurityTrustResourceUrl` застосовано лише до константи Wistia, секретів нема.
- Декоративні елементи: іконки `aria-hidden`, `alt=""` на перках і лого нотаток, `ngSrc` скрізь. Кнопка «Search» `aria-hidden`, `__hood` `aria-hidden`. Без Tailwind і template-driven форм, BEM-блоки.
- Unit: spec є на `aff-feed-window`, `aff-phone-feed`, `aff-live-leads`, `aff-feed-motion`, `aff-watch-overview`, `aff-header-variant.service` і `'pending'` у `homepage-banner`. Останній check (round 8) — PASS.

## round 5 · tree 0304238eb7f6ad82b0c0b7b24c89bed642799b55 · fix delta

## Review: ISTL-7958 — fix round 6 (delta 8b117af..0304238)

Блокує одне: пастка фокусу в модалці відео досі не працює (R1, друга половина).

### Fix-round check (fix round only)
- **R1 — still failing (частково).**
  - **Повернення фокусу виправлено.** `close()` після `isOpen.set(false)` фокусує `#trigger`. Це працює для Esc, × і кліку по фону, бо всі три шляхи йдуть через `close()`. Spec на Esc додано.
  - **Trap не працює.** `CdkTrapFocus` чіпляє якорі в `ngAfterContentInit`, коли модалка ще в хості компонента. Потім `afterNextRender` переносить під `<body>` лише `.aff-video-modal`, а якорі лишаються в банері. Shift+Tab або Tab із модалки й далі ведуть на елементи сторінки під затемненням. Деталі в Blocking.
- **R2 — fixed.** Додано `.aff-watch-overview:focus-visible` (outline 2px #fff, offset 4px) і `--light:focus-visible` (#151a26). Специфічність (0,2,0) перебиває глобальне `body *:focus` (0,1,1) у `src/styles.scss:316`, `!important` там нема.
- **R3 — fixed.** `leads[i % leads.length]` проходить по колу всі ліди за будь-якої довжини.

### Blocking
- `aff-watch-overview.component.html:103` — пастка фокусу не тримає фокус у модалці.
  - Причина: якорі CdkTrapFocus вставляються сусідами `.aff-video-modal` під час першого CD (`@angular/cdk` 22.1.6, `_a11y-module-chunk.mjs:217-218`, `402-403`). Перенос модалки під body в `aff-watch-overview.component.ts:45-47` відбувається пізніше, тож якорі лишаються в банері поряд із тригером.
  - Відтворення: /homepage?aff=TITANIUM, Tab до «Watch quick overview», Enter, потім Shift+Tab. Фокус іде на останній tabbable-елемент сторінки під оверлеєм. Tab з × іде в iframe, далі за межі документа, потім на Login / Create Free Account у шапці.
  - Fix: поставити `[cdkTrapFocus]` на `.aff-video-modal__box`, щоб якорі були всередині модалки й переїхали разом із нею. Друге рішення: після переносу пере-атачити focusTrap. Додати spec, що `.cdk-focus-trap-anchor` лежать у `.aff-video-modal`.

### Notes (not blocking)
- **Дубль ліда в телефоні B** (`aff-phone-feed.component.ts:99`).
  - Звідки: стартовий список показує `leads[1..3]` як «4m/8m/12m ago`, а цикл тепер іде з `leads[0]`, `leads[1]`, … Тож на другій ітерації «now» отримує `leads[1]`, який ще видно нижче як «4m ago» (VISIBLE_NOTES=4). Один і той самий лід (місто й текст) двічі в стосі.
  - Як прибрати: почати цикл з індексу, що йде за засіяними (наприклад `leads[(i === 0 ? 0 : i + 3) % len]`) або засівати хвіст масиву.
  - Чому не блокує: до правки при 4 лідах повторювалась одна й та сама картка, тож це не регресія від вимоги fix-list.
- **Esc при фокусі в iframe** (`aff-watch-overview.component.ts:25`). Коли фокус у крос-доменному iframe Wistia, `keydown.escape` у документ не доходить, і модалка не закривається. Це не з цього delta.
- **Spec на trap.** Spec перевіряє лише повернення фокусу. Тесту, що trap справді тримає фокус у модалці, нема, тож проблема з якорями лишилась непоміченою.

### Verified OK
- Повернення фокусу на тригер для Esc / × / кліку по фону. Повторні виклики `close()` (host-слухач `document:keydown.escape` і `(keydown.escape)` на модалці) захищені `if (!this.isOpen()) return`.
- `viewChild.required('trigger')` не падає: кнопка в шаблоні завжди є.
- Focus ring для dark і light тем перебиває глобальні `outline: none`.
- `CdkTrapFocus` імпортовано як standalone-директиву в `imports`.
- Ротація лідів `i % len` покриває всі ліди.

## round 6 · tree 0059cc388731f2c284e2c4fd04139e02230505a7 · fix delta

## Review: ISTL-7958, фікс-раунд 7 (дельта 0304238..0059cc3)

### Fix-round check
- **TC3 — fixed.** У B Shift+Tab з × фокусує start-якір. Тепер якір лежить усередині `.aff-video-modal` перед `.aff-video-modal__box`, і його listener викликає `focusLastTabbableElement`. CDK не вважає iframe tabbable (`_a11y-module-chunk.mjs:41`), тому останнім tabbable лишається ×, і фокус вертається на нього. Tab із вмісту iframe Wistia потрапляє на end-якір, а той віддає фокус на ×. Цикл × ↔ iframe не випускає фокус на сторінку під модалкою.
- **TC1 — fixed.** Для A працює той самий механізм: `AffWatchOverviewComponent` спільний для A, B і RJ.
- **R1 — fixed.** `[cdkTrapFocus]` перенесено з `.aff-video-modal` на `.aff-video-modal__box` (`aff-watch-overview.component.html:108`). У `ngAfterContentInit` (cdk 22.1.6, рядки 402-403) якорі стають сусідами бокса всередині `.aff-video-modal`. Потім `afterNextRender` переносить модалку під `<body>`, і якорі їдуть разом із нею. Новий spec перевіряє, що в `body > .aff-video-modal` два `.cdk-focus-trap-anchor`, а в хості компонента їх нема. Проганяв цей spec, він проходить.
- **R2 — fixed.** `aff-phone-feed.component.ts:93-97`: засів тепер `leads.slice(1).slice(-3).reverse()`, тобто L[N-1], L[N-2], L[N-3] з мітками 4m/8m/12m. Цикл стартує з L[0]. На ітерації k у видимих 4 слотах стоять L[k], L[k-1], L[k-2], L[k-3] (mod N), і при N ≥ 4 вони різні. Менше 4 лідів не буває: `toFeed` підставляє FALLBACK_LEADS, якщо лідів < `AFF_MIN_FEED_LEADS` (= 4). Новий spec перевіряє засів із хвоста.

### Blocking
Немає.

### Notes (not blocking)
- `aff-watch-overview.component.scss:57-67`: у `.aff-video-modal` стоїть `display: grid; place-items: center`, тож якорі тепер діти grid. На розкладку це не впливає: CDK сам підвантажує стилі `.cdk-visually-hidden` (`_VisuallyHiddenLoader`, рядок 345), і якорі з `position: absolute` випадають із потоку. Навіть без цих стилів середній рядок grid лишився б по центру.
- Проганяв `ng test --include` для `aff-watch-overview` і `aff-phone-feed`: 2 файли, 8 тестів, усі зелені. Сам Tab / Shift+Tab у браузері не клікав, висновок про пастку фокусу зроблено з коду CDK.

### Verified OK
- Повернення фокусу на тригер у `close()` і фокус на × в `open()` через `afterNextRender` у цій дельті не змінювались і працюють.
- `ngOnDestroy` видаляє модалку разом із якорями, бо вони тепер її нащадки. У хості банера сирітських якорів не лишається.
- Дельта не чіпає ні запитів, ні контракту FE↔BE, ні стану завантаження.
## round 7 · tree d1fbf3a312451d1867a0aaa701ced277fee54703 · fix delta

## Review: ISTL-7958 — fix round 8 (delta 0059cc3..d1fbf3a)

### Fix-round check (fix round only)
- round 8 / fe-check `should return focus to the trigger button after Escape` — **fixed**. У `aff-watch-overview.component.ts:58-63` колбек `afterNextRender` з `open()` тепер має умову `if (this.isOpen())`. Раніше закриття через Esc до першого рендера (як у спеку: click, потім одразу Esc, потім `detectChanges`) повертало фокус на тригер, а відкладений колбек одразу переводив його на ×. Тепер, коли модалку вже закрито, колбек нічого не робить, і фокус лишається на тригері. Перевірив запуском: `ng test --no-watch --include=…/aff-watch-overview/**/*.spec.ts` дає 1 файл і 5/5 тестів зелені.

### Blocking
Немає.

### Notes (not blocking)
- Нотаток немає. Перевірив ще один сценарій: модалку відкрили, закрили й знову відкрили до рендера. Перший колбек спрацьовує, коли `isOpen() === true`, і фокусує ×, а це очікувана поведінка для відкритої модалки, тож регресії немає.

### Verified OK
- Дельта — один файл, +6/−1, зачіпає лише `open()`. Робоче дерево worktree збігається з деревом `d1fbf3a`.
- Сценарій користувача: якщо модалку відкрили і швидко закрили (Esc, × або клік по фону), фокус лишається на «Watch quick overview». Якщо модалку відкрили й не закривали, фокус, як і раніше, ставиться на ×.
- Інші кейси спеку проходять: відкриття (iframe і блок прокрутки body), закриття через Esc, клік поза боксом, якорі cdkTrapFocus усередині `.aff-video-modal` після переносу під body.
## round 8 · tree 7760a1c288f62721d7f7e28bd1b0f8ddcb3b5be2 · reviewer

## Review: ISTL-7958, раунд 2 (повернення QA 09.11), незакомічена дельта над PR #991

Я не знайшов жодного дефекту, який можна відтворити. Чотири змінені spec-файли проходять: `ng test --include …` дав 4 файли і 42 тести, усі зелені. ESLint видає 0 помилок, лишається одне старе попередження `prefer-inject` у `affiliations.service.ts:48`. Prettier зауважень не має.

### Fix-round check (fix round only)
Не застосовується. Останній `## round 8` у `fix-list.md` закритий 05.11, а нового `## round` після `## plan · 2026-11-09` нема. Тому це повне рев'ю дельти проти плану та регресійного кейсу з `retro-1.md`.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/pages/homepage2/stores/hero-settings.store.ts:48` і `homepage2.component.ts:60-67` — візьмемо числове посилання RJ (`/743708`). На кожен `NavigationEnd` у межах homepage (наприклад, пагінація лідів через `?page=`) викликається `heroStore.reset()`, і `isRjAffiliate` падає в `false`. Поки не повернуться обидва `getByCode`, на місці шапки RJ стоїть legacy-скелетон, потім `app-aff-header-rj` монтується заново, і анімації стартують спочатку. Для `/titanium` такого нема, бо там RJ визначається за кодом синхронно. Решта афіліатів з hero теж показують скелетон при кожній навігації, тож поведінка узгоджена, а план прямо приймає короткий скелетон («QA: Low, таких посилань не видають»). Якщо захочеться прибрати: не скидати `isRjAffiliate` у `reset()`, коли код не змінився, або кешувати `_id` TITANIUM у store.
- `hero-settings.store.ts:63-68` — для кожного числового коду, навіть не RJ, тепер іде другий запит `GET /api/affiliations/code/TITANIUM`. Так і задумано в плані (Д2, FE-only), але `_id` TITANIUM можна закешувати на сесію. Альтернатива з BE (`code` у select) лишається в Open questions.
- `src/app/shared/components/not-found/not-found.component.ts:38` — `snapshot.url[0].path` повертає декодований сегмент, а старий `router.url` давав закодований. Наприклад, для `/QA%207437` раніше виходив `QA%207437`, тепер `QA 7437`. HTTP-запит фактично той самий, бо браузер знову закодує пробіл. Різниця можлива лише для коду з `%2F` у шляху. Таких кодів не буває, тому це лише зауваження.
- `src/app/core/services/affiliations.service.ts:161-162` — коли нормалізований код порожній, `setCodeToLocalStorage('')` тепер нічого не робить, а раніше перезаписував уже збережений код порожнім рядком. Вже збережений валідний код тепер не губиться. Це покращення, просто фіксую, що поведінка змінилася.
- Тест `@error` (`homepage-banner.component.spec.ts`, `DeferBlockState.Error`) доводить лише шаблон. Реальну поведінку з заблокованим chunk, без NG0750 у консолі, має довести QA (крок 4) або `page.route` у verify. Angular 22 (`_debug_node-chunk.mjs:13297`) кидає `DEFER_LOADING_FAILED` тільки тоді, коли `errorTmplIndex === null`, тобто з `@error` помилки в консолі не буде.

### Verified OK
- **Д1 / AC3, `/titanium?utm_source=…`, `?fbclid=`, `?gclid=`.** Маршрут `'**'` (`app-routing.module.ts:251`) лінивий, тому `ActivatedRoute` у `NotFoundComponent` є саме цим маршрутом, а `snapshot.url[0].path` приходить без query і fragment. У `getByCode` і `setCodeToLocalStorage` іде `titanium`, далі `navigate(['/'])`. На homepage `affiliateCode` дорівнює `titanium`, `isRjAffiliateCode` спрацьовує, і `headerKind` стає `'rj'`. Запит `GET /api/affiliations/code/titanium` іде без хвоста. Шлях `/titanium/xyz` дає той самий перший сегмент, що й раніше.
- **Д2 / AC3, `/743708` і `/homepage?affiliation=743708`.**
  - Store запускає `forkJoin` на `743708` і `TITANIUM`, порівнює `_id`, і лише після цього відбувається будь-який `patchState` контексту чи `loading: false`.
  - `isRjAffiliate` патчиться в тому ж синхронному ланцюжку, що й `context`/`loading`. Тому effect у банері (`:166-171`) ніколи не бачить `isDefaultContext() === true` разом з `isRjAffiliate === false` для RJ. Експозиції `affiliate-headers` нема, і для `hero_active: true`, і для `false`.
  - Якщо `TITANIUM` повертає null або 5xx, `catchError` віддає `of(null)`, і поведінка лишається як сьогодні.
  - Якщо падає основний запит, спрацьовує вже наявний `catchError` з public-налаштуваннями.
  - `switchMap` скасовує попередню пару запитів при новому коді.
  - Адмін іде через `loadHeroSettingsForEdit`, `isEditPage` дає конструктор.
- **Д3 / AC8, chunk A/B не завантажився.** `@error` в обох `@defer` рендерить `.homepage-banner > app-homepage-default-banner` (компонент уже в `imports`) замість порожнього `.aff-header-reserve`. Це покриває крок 4 кейсу QA.
- **Д4 / AC6, «Referral code».** `normalizeCode` (`trim` і обрізання від `?`/`#`) працює і на запис, і на читання. Отже, усі шість читачів `getCodeFromLocalStorage` (signup-referral, signup-account-main-info ×2, homepage2, property-view, property-single, not-found) отримують чистий код. Вже збережений `titanium?utm_source=…` лікується при читанні, а при наступному заході homepage2 його перезаписує. Нерядкове значення в localStorage дає `null`, падіння нема. UTM не губляться, бо їх ловить `index.html` до Angular. FE цього не змінює.
- **Контракт FE↔BE.**
  - `GET /affiliations/code/:code` тепер іде без query у шляху.
  - `POST /auth/registration` отримує `referralId` з localStorage уже очищеним.
  - BE не змінюється.
- **Spec-моки.** `HeroSettingsStore` мокається лише в `homepage-banner.component.spec.ts`, туди додано `isRjAffiliate`, інших споживачів мока нема.
- **Безпека.** `innerHTML`, небезпечних URL і секретів у дельті нема. Tailwind і template-driven forms теж нема, а нові RxJS-підписки не створюються.
