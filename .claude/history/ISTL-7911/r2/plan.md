## Plan: ISTL-7911 · fix-раунд r2 — три наші пункти з повернення QA (hold_price з /leads/price, hold_total_time з замовлення, buy-out проти AC28), решта — питання на гейт

### Scope
- Files to modify:
  - `src/app/shared/components/lead-checkout/lead-checkout.store.ts` (метод `getHoldTimeOption`; sale-дефолти + `couponHoldTotalTime` за відповіддю на питання 1)
  - `src/app/shared/components/lead-checkout/lead-checkout-enums/hold-time.ts` (`price: 50` → 0 — гігієна статичного запису)
  - `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.ts` (клік :44 і підтвердження діалогу :79-82 беруть запис зі `store.getHoldTimeOption`, не з `HOLD_TIME`)
  - `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.ts` (тогл :27 і підтвердження діалогу — те саме джерело)
  - `src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts` (`hold_total_time: order.hold_total_time ?? null`)
  - `src/app/shared/components/lead-checkout/features/analytics.feature.ts` (те саме для `trackPurchase`; sale-гілка за питанням 1)
  - `src/app/shared/components/lead-checkout/features/coupon.feature.ts` (`holdTotalTime` для sale за питанням 1, :150 і :206; обробник помилки `getCouponByCode` :178 — лише за «FE» на питання 5)
  - specs: `lead-checkout-hold-choice.component.spec.ts`, `lead-checkout-unlimited-toggle.component.spec.ts`, `lead-checkout-datalayer.service.spec.ts`, `lead-checkout.store.spec.ts`
  - лише за «так» на питання 4: `src/app/shared/components/lead-checkout/lead-checkout.component.ts:107`, `src/app/pages/lead-checkout-order-complete/lead-checkout-order-summary/lead-checkout-order-complete-summary.component.{ts,html,spec.ts}`
  - лише за «FE» на питання 5: `lead-checkout-helpers/hold-coupon-warning.ts` (спільна мапа підписів)
  - лише за «показувати» на питання 3: `lead-checkout-components/lead-checkout-steps/lead-checkout-steps.component.scss:123-125`
  - e2e (`e2e-tests/.worktrees/ISTL-7911`): `tests/ISTL/UI/LeadFeed page/checkout-variant.spec.ts`, `tests/ISTL/UI/Cart/cart-hold-options.spec.ts` (унікальні test id), `pages/lead-feed/lead-checkout.dialog.ts`
  - `work/ISTL-7911/ISTL-7911-FE-IMPACT.md` — НЕ правиться руками: його перегенерує `/dev-push`; план каже, що в ньому має змінитися (крок 10)
- Files to read for context: `lead-checkout.store.ts:280-340, 500-553, 1387-1462`, `features/hold-time.feature.ts`, `features/coupon.feature.ts:140-215, 380-407`, `lead-checkout-order-complete.component.ts` (тип `OrderSummaryData`), `modules/search-filters/search-filters.component.ts:514-547` і `utils/search-filters.utils.ts:741-795` (що переживає перший запис URL), `premiums.service.ts:205`, `ispeedtolead-be/controllers/orders.js:2351-2393`, `ispeedtolead-be/controllers/coupons.js:713-714, 950-960`, `.claude/history/ISTL-7911/retro-2.md`, `.claude/specs/lead-checkout-hold/spec.md`
- Acceptance criteria — one line per criterion, ticket order:
  - AC1 «Прапор checkout_exclusive_variant, sticky за id» → already true: r1 (#961), living spec «Checkout variant assignment», `growthbook.service.spec.ts`
  - AC2 «A/B лише для авторизованого exclusive-checkout» → already true: r1, `lead-checkout.store.spec.ts:253-281`
  - AC3 «PB-195 користувачі виключені» → already true: r1, `lead-checkout.store.spec.ts:294`
  - AC4 «Без прапора або по таймауту — A без exposure» → already true: r1, `UI-LEADFEED-FLOW-07`
  - AC5 «У A і B hold_time лише 1 або 666» → already true: r1, `UI-LEADFEED-FLOW-08`, `lead-checkout.store.spec.ts:894`
  - AC6 «Степер 1 Lead hold → 2 Payment, Step 1 of 2» → already true: r1, `UI-LEADFEED-FLOW-09`; лічильник ≤991 — поправка D6, затверджена на гейті плану (state.md:34); пункт 3 Danylo — питання 3 (умовні рядки `AC6 · user`)
  - AC7 «Заголовок і підзаголовок кроку» → already true: r1, `UI-LEADFEED-FLOW-09`
  - AC8 «Дві картки, Free / +$X, пункти» → already true: r1, `lead-checkout-hold-choice.component.spec.ts:88`; текст для не-premium — research gate (state.md:5)
  - AC9 «Нічого не обрано на відкритті» → already true: r1, `UI-LEADFEED-FLOW-09`
  - AC10 «Continue без вибору — інлайн-помилка» → already true: r1, `UI-LEADFEED-FLOW-10`
  - AC11 «Вибір перезапитує ціни, рядок Unlimited у summary» → already true: r1, `UI-LEADFEED-FLOW-10`
  - AC12 «Cancel order закриває, Go back відновлює вибір» → already true: r1, `UI-LEADFEED-FLOW-11`
  - AC13 «B відкривається на Payment без степера» → already true: r1, `UI-LEADFEED-FLOW-06`
  - AC14 «Блок чекбокса Add unlimited hold з підказкою» → already true: r1, `UI-LEADFEED-FLOW-06`; підказка для не-premium — рішення гейту (research.md:52)
  - AC15 «Чекбокс checked, tick/untick перезапитує ціни» → already true: r1, `UI-LEADFEED-FLOW-12`
  - AC16 «Pay вимкнений під час перезапиту» → already true: r1, `UI-LEADFEED-FLOW-12`
  - AC17 «Другорядна кнопка Cancel order» → already true: r1, `UI-LEADFEED-FLOW-06`
  - AC18 «Платіжний блок без змін» → already true: r1 (ISTL-7853 база), `lead-checkout-payment.component.spec.ts`
  - AC19 «Діалог купона з назвами Unlimited hold / 1-hour hold» → this round: діалог уже r1 (`UI-LEADFEED-FLOW-13` — ★ reuse); текст помилки Apply (пункт 7) — за відповіддю на питання 5
  - AC20 «Coupon Club, ?coupon=, блок купона працюють у A і B» → this round: `?coupon=` з іншими параметрами в URL (пункт 8) не доведено жодним тестом — новий ★ `UI-LEADFEED-FLOW-20` + діагностика першого запису URL фідом; thank-you для Coupon Club (пункт 6) — за питанням 4
  - AC21 «Не-unlimited опція шле hold_time 1» → already true: r1, `lead-checkout.store.spec.ts:803-832`; підпис «No hold» для не-premium — research gate (state.md:5), на гейті плану не переспитано (state.md:10); copy-чи-BE — settled, не питається
  - AC22 «Exposure через tracking callback» → already true: r1, `UI-LEADFEED-FLOW-06`
  - AC23 «hold_type / product_name без 48_hours_hold у A/B» → already true: r1, `lead-checkout-datalayer.service.spec.ts:108`
  - AC24 «checkout_lead_hold_step_view і cart_lead_hold_option_click у A» → this round: `hold_price` із запису `store.holdTime()` (репрайснутого з `/leads/price`), не 50 з `HOLD_TIME` (retro-2, втеча 2)
  - AC25 «checkout_exclusive_toggle у B» → already true: r1, `lead-checkout-unlimited-toggle.component.spec.ts:109`
  - AC26 «purchase несе checkout_variant і фінальний холд» → this round: `hold_total_time` = те, що зберіг BE (null для не-premium, 0 для buy-out), без фолбеку на вибір (retro-2, втеча 3)
  - AC27 «Старий крок і 48 прибрані» → already true: r1, check «No leftovers»
  - AC28 «Гість, buy-out і PB-195 без змін» → this round: buy-out (`sale`/`active`) — відповідь на питання 1 (AC27 проти AC28); гість і PB-195 — r1
  - AC29 «Мобільний без горизонтального скролу» → already true: r1, `UI-LEADFEED-FLOW-16`
  - AC30 «Кошик: лише 1 Hour і Unlimited» → already true: r1, `UI-CART-UPDATE-06`
  - AC31 «48 у кошику перемикається на 666» → already true: r1, `cart.store.spec.ts:189-475`
  - AC32 «Скелетон і заблокований checkout під час перемикання» → already true: r1, `UI-CART-UPDATE-07`
  - AC33 «Невдале перемикання блокує checkout» → already true: r1, `UI-CART-UPDATE-08`
  - AC34 «Minicart/summary/thank-you без 48, мапа 48h_hold лишається» → already true: r1, `cart-datalayer.service.spec.ts:156`
  - AC35 «Cart checkout з 1/666 як раніше» → already true: r1, `UI-CART_CHECKOUT-FLOW-01`
- Out of scope: кошик (AC30–35) — жодного зауваження QA; BE (`orders.js`, `coupons.js`, `leadPrice.js`, cart-service) — тікет каже «Backend: not required», Ілля: «в задачі написано не трогать бекенд»; адмін-редактор купонів (гейт 27.10); «Step 1 of 2» на 769–991 — лише якщо питання 3 скаже «показувати»; PB-195 і гість — без змін (r1, `UI-GUESTBUY-FLOW-01`); повернення «1-hour hold» для не-premium (AC21 дослівно) — settled на research gate (state.md:5), не в цьому раунді.

### Steps
#### AC19 — Діалог і помилка купона з новими назвами
1. (лише якщо питання 5 → «FE») Обробник помилки `getCouponByCode` у `coupon.feature.ts:178` (і `applyCouponWithCallback`): коли тіло 403 має `status === 'coupon_lead_hold_time'` (`coupons.js:957-959`), список підписів у `message` (BE: `coupon.lead_hold_time.map(h => h===0?'No Hold':h===1?'1 Hour':h===48?'48 Hours':h===666?'Exclusive':h+' Hours').join(', ')`, `coupons.js:958`) перекладається по токенах через одну мапу в `lead-checkout-helpers/hold-coupon-warning.ts`: `No Hold` → «No hold», `1 Hour` → «1-hour hold», `48 Hours` → «48-hour hold», `Exclusive` → «Unlimited hold», `N Hours` → «N-hour hold»; роздільник `, ` лишається. Підпис `1 Hour` для не-premium НЕ стає «No hold» (BE переписує його `hold_total_time '1'` → `'0'`, `coupons.js:713-714`, тож купон `[1]` на його картці і так 403 — текст має назвати холд, якого купон вимагає, а не той, що він обрав; формулювання — питання 5) — `src/app/shared/components/lead-checkout/features/coupon.feature.ts`, `…/lead-checkout-helpers/hold-coupon-warning.ts` — чому: AC19 обіцяє нові назви, текст формує BE, а BE не чіпаємо.
#### AC20 — Coupon Club і ?coupon= у обох варіантах
2. Діагностика пункту 8 (без зміни коду, поки тест не червоний): e2e `UI-LEADFEED-FLOW-20` відкриває `/leads?state=TX&coupon=<код фікстури>` (той самий вигляд, що в Danylo, ticket.md:363) у A і B з реальним `/coupons/code/*`. Премісa, яку тест перевіряє: фід при монтуванні переписує URL через `router.navigate([], {queryParams, replaceUrl})` (`search-filters.component.ts:545`); чи `coupon` (не фільтр, `URL_NEVER_FILTER_KEYS` + `ignoredQueryParams: []`, `search-filters.utils.ts:766`, `search-filters-schema.constant.ts:180`) переживає цей запис до моменту, коли checkout читає `_route.snapshot.queryParams['coupon']` (`coupon.feature.ts:396`), — не доведено. Червоний тест → фікс у `search-filters.utils.ts` (ключі поза схемою зберігаються при записі) — `src/app/modules/search-filters/**` — чому: L-015 — не відкладати пункт, не перевіривши URL з іншими параметрами.
3. (лише якщо питання 4 → «так») `lead-checkout.component.ts:107`: `OrderSummaryData` отримує від store ті самі значення, що показував checkout summary — `leadPrice` (`isCouponClubActive() ? leadPrice() : originalPrice() || leadPrice()`, store :539-542), `holdPriceLabel: store.unlimitedHoldPriceLabel()`, `discount: store.discountValue()`, `totalPrice` — `src/app/shared/components/lead-checkout/lead-checkout.component.ts` — чому: thank-you показує $235 / «Free» (оригінал до CClub), checkout показував $155 / «Included»; Ілля (ticket.md:330): «summary and Total match the Pay amount».
4. (лише якщо питання 4 → «так») thank-you рендерить готові значення замість власних: `holdTimePriceDiff` (:16-24) і `discountValue = leadPrice − totalPrice` (:27-34) зникають; рядок холду — лише для Unlimited з `holdPriceLabel` (як checkout summary: «Choosing 1-hour has no summary line», living spec), для 1-hour рядка нема; Discount = `discount` зі store, тож лід + холд − Discount = Order Total і з купоном — `src/app/pages/lead-checkout-order-complete/lead-checkout-order-summary/**` — чому: власна формула thank-you дає від'ємну знижку (321 − 370 < 0 → 0) і $321 + $90 ≠ $370.
#### AC24 — Події кроку A з живою ціною холду
5. Store: метод `getHoldTimeOption(value: HoldTimeValue): IHoldTime | null`, що шукає у `store.holdTime()` (репрайснутому з `pricesForHoldTime` — `originalPrices` без CClub, поточна відповідь для CClub, :518-525), а не в статичному `HOLD_TIME` — `src/app/shared/components/lead-checkout/lead-checkout.store.ts` — чому: обидва компоненти кроку мають одне джерело запису з ціною.
6. Усі чотири продюсери запису → `store.getHoldTimeOption(...)`: клік по картці (`lead-checkout-hold-choice.component.ts:44` → :70-71), підтвердження coupon-діалогу в A (:79-82, `setHoldTimeAndClearCoupon(holdTime)` + `cartLeadHoldOptionClick(holdTime)`), тогл B (`lead-checkout-unlimited-toggle.component.ts:27`) і підтвердження діалогу в B; імпорт `HOLD_TIME` з обох компонентів зникає — `…/lead-checkout-hold-choice/**`, `…/lead-checkout-unlimited-toggle/**` — чому: `cartLeadHoldOptionClick(holdTime)` бере `hold_price: holdTime.price` (`lead-checkout-datalayer.service.ts:73`) — зараз це 50 для будь-якого ліда на кожному з чотирьох шляхів (L-006).
7. `hold-time.ts:44` `price: 50` → `0` — `src/app/shared/components/lead-checkout/lead-checkout-enums/hold-time.ts` — чому: гігієна — 50 є хардкодом старого Exclusive, якого ніхто не читає з UI (картки й тогл рендеряться лише після `isInitialLoading` = false, `lead-checkout.component.html:32-54`, прапор знімається після першої відповіді, store :1483-1485); жодного твердження про «вікно кліку» — невдалий рефетч лишає `holdTime` репрайснутим (store :548 скидає тільки `leadPrices`).
#### AC26 — purchase несе холд, який зберіг BE
8. `lead-checkout-datalayer.service.ts:193-194` і `analytics.feature.ts:207`: `hold_total_time: order.hold_total_time ?? null` — фолбек на `selectedHoldTime` прибрано — `src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts`, `…/features/analytics.feature.ts` — чому: BE для не-premium видаляє поле (`orders.js:2353-2357`; замовлення зберігає `null` — stl-dev `6ae1e91957bcb90c50d163e1`), для ліда з `bought_count > 0` (buy-out) ставить `0` (`orders.js:2383-2385`); подія мусить казати те, що зберегли, а не вибране 1. FE рахує premium так само, як BE (`premiums.service.ts:205` проти `orders.js:2353-2355`: `premium_end < now`) — розбіжність лише у вікні, коли premium спливає між відкриттям checkout і оплатою: картка показує «1-hour hold», BE холд прибирає, подія після кроку 8 каже null (правда замовлення).
9. `product_name` / `hold_type` у purchase лишаються з `selectedHoldTime` (`no_hold` для 1 — те, що й сталося) — без змін коду, лише spec-рядок — `…/lead-checkout-datalayer.service.spec.ts`.
10. FE-IMPACT (перегенерується в `/dev-push`, руками не правиться): рядок «The backend silently turns a 1-hour hold into 0 for non-premium buyers» (:71) замінити на «BE прибирає `hold_total_time` з замовлення не-premium покупця (orders.js:2353-2357); замовлення зберігає null, purchase-подія віддає null; buy-out зберігається як 0 (orders.js:2383-2385)»; рядки :18 «sale / buy-out … keep their current flow» і :46 «sale checkout now prices with hold_time=1» привести до відповіді на питання 1 (зараз вони суперечать один одному); факт для пункту 1 Danylo: не-premium бачить «No hold» (research gate 27.10), BE холд для нього не зберігає.
#### AC28 — Buy-out (sale/active): AC28 дослівно (plan gate 2026-10-28)
11. (варіант 1 — рекомендований) для не-exclusive статусу (`sale` і `active` — store.spec:266/:281 окремі рядки r1): `lead-checkout.store.ts:323-337` `priceFilter.hold_time` = `SALE_LEGACY_HOLD_TIME` (48, константа поруч із `UNLIMITED_HOLD`, не в `HoldTimeValue`); computed `couponHoldTotalTime` = `selectedHoldTime()?.holdTimeValue ?? (isExclusive ? undefined : SALE_LEGACY_HOLD_TIME)`, який `coupon.feature.ts:150` і `:206` передають у `getByCode` замість `selectedHoldTime()?.holdTimeValue` (до тікета sale слав `hold_total_time=48` — `selectedHoldTime` був записом 48 `isDefault`, 97ff5b41 `lead-checkout.store.ts:292-294`; перевірка `coupons.js:957` від статусу не залежить); `couponHoldTimeMatches` (:385) для sale порівнює з 48; `analytics.feature.ts:116` purchase-attempts віддає `"48"`, `:197` `product_name` для sale = `'48_hours_hold'` (константа, не ключ `HOLD_ANALYTICS_TYPE`) — `src/app/shared/components/lead-checkout/lead-checkout.store.ts`, `…/features/coupon.feature.ts`, `…/features/analytics.feature.ts` — чому: AC28 «unchanged» дослівно для всіх чотирьох читачів старого передвибору (L-004); BE для sale ціну від `hold_time` не змінює (`leadPrice.js:149` гейт на exclusive). (варіант 2) нічого не міняти — r1 лишається, рядки `lead-checkout.store.spec.ts:952/969` уже зелені; купон із `lead_hold_time: [666]` на sale-ліді приймається.
#### AC6 — лічильник на планшеті — 🟤 не будується (питання 3 settled: лишаємо ≤991, state.md:34)
12. `lead-checkout-steps.component.scss:123-125`: `max-width: 991px` → `max-width: 768px` (AC29 визначає mobile як ≤768, ticket.md:186) — `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-steps/**` — чому: лічильник рендериться для будь-якого checkout з кількох кроків (`lead-checkout-steps.component.ts:33`, spec :69 «Step 2 of 3»), тож на 769–991 з'явиться і в гостя, і в buy-out — це наслідок, який питання 3 називає.
#### e2e
13. У `e2e-tests/.worktrees/ISTL-7911`: кожному тесту — власний id (хук репозиторію відхилив коміт: 9 id по 2–4 тести, state.md:105): нові тести цього раунду — FLOW-17/18/19/20 (+21 умовно, таблиця нижче); дублікати в `checkout-variant.spec.ts` (FLOW-06 ×4, 07 ×2, 09 ×2, 10 ×2, 11 ×3, 12 ×2, 15 ×2, 16 ×4) і `cart-hold-options.spec.ts` (CART-UPDATE-06 ×3) перенумерувати з `UI-LEADFEED-FLOW-22` / `UI-CART-UPDATE-10` вгору за граматикою `test-id-registry.json`; PO `lead-checkout.dialog.ts` уже має `readDataLayerEvents`, локатори карток і `payWithNewCard`; FLOW-19 ставить статус через `adminClient.updateLead` (`leads.ts:90`, `leads.ts:316`) і чекає, поки `/public` поверне `sale` (задокументований шлях, `Documentation/subsystems/leads.md:221-225`; `bulkUpdateLeadStatus` лишає індекс на старому статусі — ISTL-7597, `leads.md:224-225`); Subsystem Map переузгодити в тому ж коміті.

### Decisions
- `hold_price` у `cart_lead_hold_option_click` = `price` запису зі `store.holdTime()` — абсолютна `hold_time_exclusive_price` з `originalPrices` (перша відповідь `/leads/price` без купона; з купоном ціна запису НЕ міняється), для CClub — з поточної відповіді, для 1 — 0 (store :518-525) — обрав відновлення того, що слав старий `select-hold` (97ff5b41 `lead-checkout-select-hold.component.html:7` `@for (holdTime of store.holdTime())`), а не надбавку як у кошику (`cart-datalayer.service.ts:253-254`) — чому: Danylo просить саме «store.holdTime() з реальними цінами», і дашборди читали абсолютну ціну до тікета · надбавка змінила б значення поля для всіх старих звітів.
- `HOLD_TIME[1].price` 50 → 0 (крок 7) — гігієна статичного запису, без твердження про досяжний стан UI — обрав прибрати хардкод над «лишити» — чому: 50 — ціна старого Exclusive, що нічого не описує · лишити — ще одне місце, де читач бачить вигадану ціну.
- `product_name` у purchase і далі з `selectedHoldTime` (`no_hold` для 1), лише `hold_total_time` береться з замовлення — обрав над «обидва з замовлення» — чому: замовлення не має словника типу холду; `no_hold` збігається з тим, що BE зробив · виводити тип із `order.hold_total_time` дало б `null`-гілку без назви.
- Premium, що спливає з відкритим checkout (Q2.3): FE і BE рахують `isPremium` однаково (`premiums.service.ts:205`, `orders.js:2353-2355`), вікно — хвилини між відкриттям і оплатою; FE не перевіряє premium повторно перед оплатою — обрав «подія каже правду замовлення» (null) над повторним запитом premium перед Pay — чому: це і є фікс AC26 · повторний запит — нова поведінка поза тікетом.
- Фікс thank-you (кроки 3–4) передає готові значення store (`leadPrice`, `holdPriceLabel`, `discount`, `totalPrice`) у `OrderSummaryData`, а не прапорець CClub — обрав над дублюванням логіки `Included/Free/+$X` і знижки у thank-you — чому: FE-IMPACT уже обіцяє один підпис для картки, тогла і summary; Ілля (ticket.md:330) — рядки мають сходитися з Pay.
- Рядок холду на thank-you для 1-hour — відсутній, як у checkout summary (living spec «Choosing 1-hour has no summary line») — обрав над «No hold · Free» (сьогоднішній рендер `selectedHoldTime.title`, `.html:14-27`) — чому: два екрани однієї покупки мають показувати одне · «No hold · Free» для premium ще й бреше (його холд — 1-hour).
- ★ AC28 — e2e на sale-ліді: фікстура `seedPublishedLead` + `adminClient.updateLead` → `sale` з очікуванням `/public` = `sale` (`leads.md:221-223`; адмін може поставити будь-який статус — `rules/domain-knowledge.md` § Lead statuses) — обрав над unit-★ — чому: запит `/leads/price`, тіло `getByCode` і purchase-attempts видно в браузері.
- Не-premium бачить «No hold» (+ description), premium — «1-hour hold» Free — settled: research gate (state.md:5), на гейті плану не переспитано (state.md:10); AC21 дослівно і open question 3 тікета (copy чи BE) — не питаються; Danylo отримує факт через FE-IMPACT (крок 10).
- AC19/AC20-thank-you цього раунду без нового коду, якщо питання 4 і 5 скажуть «ні»: ★ AC19 — існуючий `UI-LEADFEED-FLOW-13` (reuse), рядки `· user` знімаються.

### Risks
- Spec-рядки, що пінять `price 50` для запису 666 у фейках `holdTime` (`lead-checkout.store.spec.ts:362-393` беруть «+$25» із `leadPrices`, але фейки без репрайсу можуть читати `HOLD_TIME`) → spec-author проганяє `fe-check ac 24` до правки коду; падіння на «50» — контракт, що описував хардкод. `holdTimePriceDiff` зі store (`hold-time.feature.ts:40`) ніхто не читає — єдиний читач однойменного computed — thank-you (`lead-checkout-order-complete-summary.component.ts:16`, `.html:21-22`), і той зникає за кроком 4.
- Форма відповіді `/payment`: критик цитує `orders.js ~:3211-3219` (origin/dev) — BE віддає повний `createdOrder`, гаманець емітить ту саму відповідь (stripe.js ~:2920-2928), `Order.hold_total_time` має default null (`models/Order.js:212-215`); у FE `IOrder.hold_total_time?: number` (`orders.service.ts:100`) → `?? null` покриває і відсутнє поле, і `null`; e2e FLOW-18 мокає відповідь без поля, verify-драйвер робить одну реальну покупку не-premium акаунтом і читає `dataLayer` та документ `orders`.
- Варіант 1 для AC28 повертає 48 у `priceFilter.hold_time` і `getByCode` для sale/active: check «No leftovers» (`rg "holdTimeValue: 48|48-hour hold|…"`) не зачіпає константу `SALE_LEGACY_HOLD_TIME`, але `lead-checkout.store.spec.ts:894` «every path sends 1 or 666» треба звузити до exclusive → у таблиці як MODIFIED.
- Пункт 7: шлях `/leads/price` → 404 `{message}` без `status` (`leadPrice.js:69-72`) мапа кроку 1 не покриває — лише 403 від `getByCode`; FE шле `coupon` у `/leads/price` тільки після успішного `getByCode` (`coupon.feature.ts:160-162`), тож 404-гілка з UI недосяжна, але не доведено на всіх шляхах — драйвер verify перевіряє Apply у A і B.
- Пункт 8: якщо FLOW-20 зелений і з параметрами — наші докази не відтворюють Danylo; тоді лишається тільки його URL (питання 6).
- Файли, які origin/dev змінив проти main (`growthbook.service.ts`, `next-purchase-coupon.model.ts`, `coupon-club-checkout-b.component.ts`) — план їх не чіпає; гілка вже стоїть на `c7672a431` у dev, конфліктів не очікую.
- e2e: перенумерація id (крок 13) змінює title кожного тесту; `e2e-runs.tsv` і `verify.md` r1 посилаються на старі id — Review r2 читає нові; living spec Provenance оновиться в `/dev-close`.

### Measurement
measure: n/a — зміни в payload аналітики, одному методі store і тексті; бандл і vitals не рухаються.

### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7911/scenarios.md

### Open questions (block implementation until answered)
- [x] **Питання 1 — ✅ відповідь гейту 2026-10-28: AC28 дослівно (Ілля може переглянути після дзвінка з Yevhenii — розширене питання в work/ISTL-7911/buyout-question.md).**  до Yevhenii Lohinov (reporter): buy-out (sale/active) — AC28 чи AC27?** Ваші два правила від 2026-10-27 суперечать для buy-out-ліда: AC28 (ticket.md:179) «Guest, buy-out (active/sale) and PB-195 users are unchanged» і AC27 (ticket.md:177) «Nothing in single-lead checkout preselects or sends 48h». Рекомендую AC28 дослівно (варіант 1): buy-out знову шле `/leads/price?hold_time=48`, перевіряє купон як `hold_total_time=48`, purchase-attempts `"48"`, purchase-подію з `product_name "48_hours_hold"` — усі чотири місця, що читали старий передвибір 48; покупець бачить те саме (крок Buy out lead, та сама ціна — BE для sale ціну від `hold_time` не змінює, `leadPrice.js:149`); у звітах розриву нема: r1 стоїть лише на dev, у проді досі `48_hours_hold`. Варіант 2: лишити r1 — `hold_time=1`, attempts `"1"`, `product_name "lead"`, купон без `hold_total_time`; тоді з виходом у прод sale-покупки в GA перейдуть під `lead`, а купон «лише для Unlimited» (`lead_hold_time: [666]`) на buy-out-ліді, який до тікета BE відхиляв 403 (`coupons.js:957` від статусу не залежить), прийматиметься. Приклад: Danylo купує sale-лід за $119 — у варіанті 1 Looker бачить `48_hours_hold` і купон-для-Unlimited відхилено, у варіанті 2 — `lead` і купон прийнято; у вікні checkout різниці нема. Те, що r1 написав варіант 2, — причина спитати, не рекомендація.
- [x] **Питання 3 — settled (state.md:34, поправка D6 на гейті плану 27.10): лишаємо приховано на ≤991, Danylo відповідаємо; умовні рядки FLOW-21 / «Counter …» не будуються.** Було: «Step 1 of 2» на ширині 769–991 показувати? Зараз лічильник схований на ≤991 (`lead-checkout-steps.component.scss:123-125`) — поправка D6, затверджена на гейті плану 27.10 (state.md:34), дизайн на mobile лічильника не має (design.md:27); AC6 винятку не описує, Danylo (ticket.md:349) питає. Рекомендую лишити як затверджено й відповісти Danylo. Альтернатива: показувати на 769–991 (медіа-запит 991 → 768, межа за AC29 «mobile ≤ 768px», ticket.md:186) — тоді на планшеті біля степера з'являється «Step 1 of 2», і не лише у A: лічильник спільний для всіх багатокрокових checkout (`lead-checkout-steps.component.ts:33`), тож гість побачить «Step 1 of 3», buy-out — «Step 1 of 2», хоча AC28 каже «unchanged»; степер на цих ширинах уже стиснутий (`scss:117-130`, `width: 20px`), тож є ризик, що лічильник налізе на нього — рядки FLOW-21 це перевірять.
- [x] **Питання 4 — ✅ відповідь гейту 2026-10-28: лагодимо тут.**  Ілля: лагодити thank-you для Coupon Club у цьому тікеті (пункт 6 Danylo)?** Дефект є на main (ISTL-7129 `598a1f48b`, `lead-checkout.component.ts:107`, thank-you без гілки CClub), r1 його не чіпав, але після r1 checkout показує «Included» і $155, а thank-you — «Free» і $235; той самий thank-you без CClub з купоном на Unlimited показує рядки, що не сходяться ($321 + $90 ≠ $370), а для 1-hour — «No hold · Free» навіть premium. Рекомендую лагодити тут (кроки 3–4, два файли + spec): thank-you бере ті самі значення, що checkout summary, — $155 / «Included», знижка у рядку, без рядка холду для 1-hour. Альтернатива — лишити як є і сказати Danylo «старе, поза тікетом»; тоді QA бачить розбіжність між двома екранами однієї покупки.
- [x] **Питання 5 — ✅ відповідь гейту 2026-10-28: мапа на FE.**  Ілля / Yevhenii: текст помилки Apply купона (пункт 7) — мапити на FE чи просити BE?** Текст формує BE зі списку холдів купона (`coupons.js:958`: `No Hold` / `1 Hour` / `48 Hours` / `Exclusive` / `N Hours`, через кому); AC19 про нові назви говорить для діалогу (він їх має). Рекомендую FE-мапу по токенах (крок 1): «No hold» / «1-hour hold» / «48-hour hold» / «Unlimited hold» / «N-hour hold» — BE не чіпаємо. Приклад: premium вводить купон лише для Unlimited на 1-hour — зараз «…hold time of Exclusive.», після мапи «…hold time of Unlimited hold.»; купон `[1, 666]` → «…of 1-hour hold, Unlimited hold.». Окремий випадок — не-premium на картці «No hold» з купоном лише для 1-hour: BE перевіряє його як холд 0 (`coupons.js:713-714`) і відповідає «…of 1 Hour.»; мапа покаже «…of 1-hour hold.» — чесно (купон вимагає холд, якого в нього нема), але не «No hold», бо це суперечило б його вибору. Альтернатива: один рядок у BE (`coupons.js:959`) через Oleksii — тоді FE без змін, але це BE-зміна всупереч «Backend: not required».
- [x] **Питання 6 — ✅ відповідь гейту 2026-10-28: написати Danylo зараз (надіслано Іллею).**  до Danylo Lozenko (QA): повний URL для `?coupon=` (пункт 8) — писати зараз?** Наш єдиний доказ — ручний прогін r1 на голому `/leads?coupon=TEST20` із замоканими `/coupons/code/*` і `/leads/price` (r1/verify.md:106); жоден e2e `?coupon=` не покриває (`UI-LEADFEED-FLOW-14` — це «Summary lines add up with a percent discount», без `coupon=` в URL). Danylo відтворює `/leads?...&coupon=X` (ticket.md:363), а фід при монтуванні переписує URL (`search-filters.component.ts:545`) — чи виживає `coupon` поруч із фільтрами, не перевірено, тому цей раунд перевіряє сам (крок 2, FLOW-20 у A і B з реальним купоном); червоний тест → фікс у фіді як `AC20`. Рекомендую повідомлення Danylo зараз: «перевіряємо URL з фільтрами; скинь, будь ласка, повний URL, варіант (A/B), акаунт (CClub чи ні) і статус ліда» — щоб, якщо FLOW-20 зелений, лишився його кейс. Альтернатива: чекати результату FLOW-20 і писати лише якщо він зелений — на один цикл довше.
## Brief

**Orientation:** `work/ISTL-7911/research.md` — `digest` (що людина затвердила на Research) · `user-context` (рішення з гейтів r1, регресійний сценарій retro-2); повернення: `.claude/history/ISTL-7911/retro-2.md`.

**Binding rules:** `rules/tdd-bdd.md` · `rules/verify-design.md` · `rules/angular-conventions.md` · `rules/typescript.md` · `rules/async-signals.md` · `rules/forms-data.md` · `rules/naming-structure.md` · `rules/signal-store.md` (`*.store.ts`) · `rules/component-patterns.md` · `rules/accessibility.md` · `rules/figma.md` (`*.component.ts` / `*.html`) · `rules/domain-knowledge.md` (checkout · coupon · order) · `rules/e2e-repo.md` (e2e-tests) · `rules/scss-bem.md` (лише якщо крок торкнеться `.scss`).

### Index

Worktree line map for ISTL-7911 (indexed the worktree at sha 2bb98509; the cart.service 48 default is not in the worktree, see last note).

**Single-lead checkout store, services and flags**
- `src/app/core/services/growthbook.service.ts:22` — `CHECKOUT_EXCLUSIVE_VARIANT_FLAG` const ('checkout_exclusive_variant')
- `src/app/core/services/growthbook.service.ts:25` — `CHECKOUT_VARIANT_RESOLUTION_TIMEOUT_MS` InjectionToken (fallback timeout)
- `src/app/core/services/growthbook.service.ts:34` — `GrowthBookService` class
- `src/app/core/services/growthbook.service.ts:188` — `checkoutVariantTimeoutMs` inject
- `src/app/core/services/growthbook.service.ts:203` — timer() timeout branch of the lazy variant resolve
- `src/app/core/services/growthbook.service.ts` — `CheckoutVariant` type (line not captured; index lists it)
- `src/app/core/services/growthbook.service.spec.ts:234-238` — spec for the lazy flag resolve
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:41,45` — imports of HOLD_TIME and `withHoldTimeFeature`
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:66` — HOLD_TIME lookup helper
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:91` — `checkoutVariant` state field
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:175` — `holdTime: HOLD_TIME` initial state
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:180` — `hold_time_selected_error` state
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:289-334` — price and hold init (`hold_time: 1` at :311; default selection at :322-334)
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:521` — HOLD_TIME map on update
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:626` — `withHoldTimeFeature()` registration
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:841` — 'Please select one option' error set
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:959` — `hold_total_time` sent on one request (purchase path)
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1026` — `hold_total_time` sent on a second request
- `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1387-1456` — variant block: 1387 comment, 1393 hold delta, 1422 HOLD_TIME map, 1440 B hint text, 1456 UNLIMITED_HOLD priceFilter
- `src/app/shared/components/lead-checkout/features/hold-time.feature.ts:20` — `withHoldTimeFeature`
- `src/app/shared/components/lead-checkout/features/analytics.feature.ts:34` — `withAnalyticsFeature`
- `src/app/shared/components/lead-checkout/features/analytics.feature.ts:44` — `checkoutVariant` store dep
- `src/app/shared/components/lead-checkout/features/analytics.feature.ts:127-129,181-183` — popup name `leadfeed-lead-checkout-select-hold-time`
- `src/app/shared/components/lead-checkout/features/analytics.feature.ts:206` — `checkout_variant` on the purchase event
- `src/app/shared/components/lead-checkout/features/coupon.feature.ts:396` — `?coupon=` read from route snapshot (AC 20)
- `src/app/shared/components/lead-checkout/lead-checkout-helpers/hold-coupon-warning.ts:2` — `holdCouponWarningText`

**Hold enums and datalayer**
- `src/app/shared/components/lead-checkout/lead-checkout-enums/hold-time.ts:20` — `HOLD_TIME` (48 entry is gone in worktree)
- `src/app/shared/components/lead-checkout/lead-checkout-enums/hold-time.ts:33` — `holdTimeValue: 1` entry
- `src/app/shared/components/lead-checkout/lead-checkout-enums/hold-time.ts:46` — `holdTimeValue: 666` entry
- `src/app/shared/components/lead-checkout/lead-checkout-enums/hold-time.ts:52` — `HOLD_ANALYTICS_TYPE`
- `src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts:14` — `LeadCheckoutDatalayerService` class
- `src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts:38` — `checkout_lead_hold_step_view`
- `src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts:67` — `cart_lead_hold_option_click` (from checkout)
- `src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts:162` — `checkout_exclusive_toggle` (B only)

**Checkout components (worktree)**
- `src/app/shared/components/lead-checkout/lead-checkout.component.ts:70` — `LeadCheckoutComponent` host (dialog, `:73` dialogRef)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.ts:27` — `LeadCheckoutHoldChoiceComponent` (variant A cards; new)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.ts:18` — `LeadCheckoutUnlimitedToggleComponent` (variant B checkbox; new)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-buy-out-lead/lead-checkout-buy-out-lead.component.ts:13` — `LeadCheckoutBuyOutLeadComponent` (buy-out, AC 28)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-coupon-warning/lead-checkout-coupon-warning.component.ts:18` — `LeadCheckoutCouponWarningComponent` (AC 19 dialog)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-steps/lead-checkout-steps.component.ts` — stepper ("Step 1 of 2", AC 6)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-payment/lead-checkout-payment.component.ts` — payment block (kept per AC 18)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary.component.ts` — order summary (+$X line)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary-coupon/lead-checkout-order-summary-coupon.component.ts` — summary coupon block
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary-breakdown/lead-checkout-order-summary-breakdown.component.ts` — breakdown
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary-total/lead-checkout-order-summary-total.component.ts` — Total
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-select-hold/lead-checkout-select-hold.component.ts` — on origin/main only; removed in worktree (old 3-option step, AC 27)

**Cart (worktree)**
- `src/app/shared/components/shopping-cart/constants/cart-options.constants.ts:10` — comment: 48h legacy removed from options
- `src/app/shared/components/shopping-cart/constants/cart-options.constants.ts:15` — `HOLD_OPTIONS` (1 and 666 only)
- `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:63` — `holdBasePrice`
- `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:75` — `UNLIMITED_HOLD = 666`
- `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:77-83` — `item.hold_total_time === 48` check (legacy line predicate)
- `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:87,98` — CClub-pinned 48 line and checkout-block comments (AC 32)
- `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:171,196,448,491` — `updateItemOptions(… UNLIMITED_HOLD …)` auto-switch 48 → 666 (AC 31)
- `src/app/shared/components/shopping-cart/leads-cart/features/with-cart-options.feature.ts:24` — `withCartOptions`
- `src/app/shared/components/shopping-cart/leads-cart/features/with-cart-options.feature.ts:50` — `safeHold` for exclusive items
- `src/app/shared/components/shopping-cart/leads-cart-item-options/leads-cart-item-options.component.ts:26` — `LeadsCartItemOptionsComponent` class
- `src/app/shared/components/shopping-cart/leads-cart-item-options/leads-cart-item-options.component.ts:66` — `holdOptions = HOLD_OPTIONS`
- `src/app/shared/components/shopping-cart/cart-datalayer.service.ts:24-29` — hold_type map; `48: '48h_hold'` at :29 (keep per AC 34)
- `src/app/shared/components/shopping-cart/cart-datalayer.service.ts:247` — `HOLD_OPTIONS.find` in hold analytics
- `src/app/shared/components/shopping-cart/cart-datalayer.service.ts:255` — `cart_lead_hold_option_click` push (clicks only)

**Openers and related specs**
- `src/app/pages/leads/leads-list/lead-item/features/lead-item-actions.feature.ts:233` — opens LeadCheckoutComponent dialog
- `src/app/pages/leads/leads-list/lead-item/features/lead-item-actions.feature.ts:352` — second open site
- `src/app/pages/leads/leads-list/leads-list.component.ts:1055` — third open site

**Reverse deps (from worktree index)**
- `LeadCheckoutStore` — injected by 18 components, incl. LeadCheckoutHoldChoiceComponent and LeadCheckoutUnlimitedToggleComponent, LeadCheckoutBuyOutLeadComponent, LeadCheckoutPaymentComponent, LeadCheckoutOrderSummary* (7), LeadCheckoutStepsComponent, LeadCheckoutComponent
- `LeadCheckoutDatalayerService` — injected by 10 (hold-choice, unlimited-toggle, buy-out, payment, coupon, set-password, header, google-pay, components)
- `GrowthBookService` — injected by 41, incl. LeadCheckoutStore, LeadParamsABTextPipe, SaleStatusABService, CouponClubCheckoutComponent, LeadsListComponent, MyLeadsComponent; the checkout-only consumer is LeadCheckoutStore
- `LeadCheckoutComponent` — imported and templated by `LeadCheckoutSelectHoldComponent`, `LeadCheckoutHoldChoiceComponent`, `LeadCheckoutUnlimitedToggleComponent` (per the uses rows)
- `LeadsCartItemOptionsComponent` — imported and templated by `LeadsCartComponent` (`leads-cart.component.ts`)
- `HOLD_OPTIONS` — no reverse rows (uses returned 0 in the origin/main index; the worktree find shows only cart-datalayer and item-options as consumers)

**Styles (worktree)**
- `src/app/shared/components/lead-checkout/_lead-checkout-radius.scss` — shared radius tokens
- `src/app/shared/components/lead-checkout/lead-checkout.component.scss` — checkout shell
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.scss` — A cards (AC 29 stacking)
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.scss` — B checkbox

**Notes**
- `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts` is the only cart-side check for the 48 predicate; `grep '48'` on `src/app/core/services/cart.service.ts` returns nothing in the worktree, so the ticket's `cart.service.ts:975` default is not present here.
- Reseeded worktree index: `/home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7911/project.db`.

### Тести поруч

**Unit:**

Unit-test map for the ISTL-7911 worktree. Rows are the spec's own titles, which I read as the behavior. I read bodies only for growthbook.spec.ts:237-410, lead-checkout.store.spec.ts:1-220 and 849-888, and the fake wiring cited below. The worktree specs already carry the post-change titles (for example "Price and discount no longer know 48"), so "today" here means the worktree tree, not origin/main.

## growthbook.service.ts (`/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/core/services/growthbook.service.ts`)
Spec: `.../src/app/core/services/growthbook.service.spec.ts`
- Fakes: `AmplitudeFake`, `CookieFake`, `SessionStorageFake`, `DeviceFake` as `Mocked<Pick<…>>` (spec:29-32). Providers at spec:43-55, with `UserStore` as `{}` (spec:52). The real `GrowthBook` class is spied on its prototype (spec:253, 311, 398). Fake timers at spec:261.
- spec:271 "should not read the flag until sessionAttributesApplied flips, then read it exactly once" → flag read once, after attributes apply; variant `A` for `false`.
- spec:292 "should read the flag on each open and keep the same arm" → two opens = two reads; both `B`; `checkoutExclusiveVariant()` = `B`.
- spec:310 "should not evaluate checkout_exclusive_variant" (bulk `loadAllFeatureFlags`) → flag absent from evaluated keys (more than 20 keys checked).
- spec:331 "should resolve fallback and never evaluate the flag" → no readiness by 5000 ms → `fallback`, zero reads.
- spec:347 "should evaluate the flag and resolve its arm" → readiness at 4999 ms → read and `B`.
- spec:364 "should keep fallback and not evaluate the flag" → readiness at 7 s, after fallback, is ignored.
- spec:382 (`describe.each([null, 2, 'B'])`) "should resolve fallback" → any non-boolean value gives `fallback`; string `'B'` included.
- spec:397 "should resolve fallback and fire no tracking side effects" → `init` rejects; `console.error` silenced; `window.dataLayer` swapped and restored (spec:402-407).
- spec:64, 84, 126, 214 are the cold-cache, renderer and `setAttributes` cases. They sit outside the checkout block and pin `cc-landings-new`, not the checkout flag.
- Sibling method the ticket changes: `resolveCheckoutExclusiveVariant` (spec:243 `collectVariants`, `becomeReady` at spec:247).
- Living spec citing it: `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/lead-checkout-hold/spec.md:49`.

## lead-checkout.store.ts (`.../src/app/shared/components/lead-checkout/lead-checkout.store.ts`)
Spec: `.../src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts`
- Fakes (spec:107-186): `LeadsService.getLeadPrice` as `vi.fn` returning `of(prices)` or a manual `Subject` (spec:108-114). `GrowthBookService` fake with `buyoutCheckout` signal and `resolveCheckoutExclusiveVariant` (spec:115-118). `CouponsService.getByCode` and `getById` (spec:119-122). `CouponClubService`, `PurchaseAttemptsService.upsert`, `DatalayerEventsService.setEvent`, `StripePaymentState` signals, storage (spec:123-137). `ActivatedRoute` snapshot with `?coupon=` (spec:166-174). `UserStore`, `PremiumsService`, `SettingsService` inline (spec:146-158).
- Helpers: `makeLead`, `makePrices`, `makeCoupon`, `setup()` returning `respond(i, price)` (spec:198-201) and `requests` (spec:107). `purchaseEventProperties` (spec:210-218).
- Rows (describe/it at the line in the title column):
  - :225 flag `A` → opens hold step, nothing selected, base price requested.
  - :237 destroyed before flag resolves → late answer ignored.
  - :253 guest → flag not read, account step.
  - :266, :281 sale and active leads → flag not read, buy-out steps, no hold.
  - :294 `is_hold_period_hide` user → flag not read, unlimited kept, no hold step.
  - :312 initial `/leads/price` carries the variant's hold (1 or 666).
  - :326 "should price the 1-hour hold at sale_price and the unlimited hold at its own price".
  - :341 same price keys before and after coupon.
  - :362-393 unlimited delta: no label when unknown; `+$25`; `Free`; `Included` for Coupon Club.
  - :404 nothing preselected before and after the answer.
  - :419 Continue with no choice → error, stays on hold step.
  - :434 error clears on choice and stays cleared after Back.
  - :456 percent coupon → lead, hold delta and discount sum to total.
  - :479 choosing unlimited in A → loads 666 price.
  - :500 rapid 1→666→1 keeps the last answer only.
  - :521-556 delta unknown until answer; failed request keeps Continue; never below zero.
  - :569 flag `B` opens on payment, stepper hidden.
  - :586 fallback opens lead-hold step with stepper, no hold chosen.
  - :603 hidden-hold user keeps stepper, no toggle.
  - :614, :624 hint copy premium vs non-premium.
  - :637, :653 wallet amount follows toggle; rapid toggle settles.
  - :676, :691, :708, :730, :746, :764 coupon checks per variant; 48-only coupon accepted with no discount and invalid for 1/666; 403 shows backend text.
  - :785 Coupon Club on unlimited → `Included`.
  - :803 1-hour card → `hold_time 1` request.
  - :818, :832 premium and non-premium copy; non-premium still sends `hold_time 1`.
  - :853 flag resolved exactly once per open.
  - :864 first purchase attempt has `hold_total_time` null; :879 later attempts report 1 / 666 / 1 (sale).
  - :894, :911 every path sends 1 or 666 on `hold_total_time`; Continue blocked with no choice.
  - :921 reopen after Cancel → fresh store.
  - :938 hold type vocabulary.
  - :952, :969 buy-out prices with hold 1, `product_name` lead, no variant.
  - :984 guest prices with no 48 key.
  - :999 buy-out payment sends no `hold_total_time`.
- Living specs citing it: `.claude/specs/lead-checkout-hold/spec.md` lines 49, 66, 74, 136, 174, 188, 211, 269, 288.

## lead-checkout-datalayer.service.ts (`.../src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts`)
Spec: `.../src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.spec.ts`
- Fakes: `DatalayerEventsFake = Mocked<Pick<DatalayerEventsService,'setEvent'>>` (spec:29). Providers: `LeadCheckoutStore` store (spec:70), `DatalayerEventsService` (spec:71), `ActivatedRoute` stub (spec:72), `PremiumsService` `isPremium: true` (spec:73), `UserStore` (spec:74).
- :92 "Hold type vocabulary": :93 hold card click; :108 "should know only the 1-hour and the unlimited hold, never 48".
- :114 Variant B toggle: :119 "should push checkout_exclusive_toggle with the state and the price delta".
- :134 Purchase carries variant: :138 "should send checkout_variant with the purchase".
- :151 no stored hold: :152 sends selected hold as `hold_total_time`; :161 sends null when nothing selected.
- :171 stored hold wins: :173 "should report the stored 0, not the selected 1".
- :183 no hold field: :184 falls back to selected 1.
- Living spec: `.claude/specs/lead-checkout-hold/spec.md:269`.

## LeadCheckoutHoldChoiceComponent (`.../lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.ts`)
Spec: `.../lead-checkout-hold-choice/lead-checkout-hold-choice.component.spec.ts`
- Fakes: `render` and `screen` from `@testing-library/angular` (spec:3), `userEvent` (spec:4). Providers: `LeadCheckoutStore` `storeFake` (spec:68), `LeadCheckoutDatalayerService` `datalayerFake` (spec:69), `DialogService` `dialogFake` (spec:70).
- :88 two cards with copy, nothing preselected. :105 Unlimited click selects it. :118 keyboard focus ring is declared on the radio.
- :132 Total row next to Continue on mobile; :141 follows store total.
- :152 Cancel order reports the click and asks the dialog to close.
- :165 step view fires once. :173 clicking a non-selected card fires the hold click for that hold. :186 clicking the selected card again refetches nothing and fires nothing.
- :201 restricted coupon on No hold warns with the No hold label and clears on confirm. :220 cancel changes nothing.
- :238 coupon allowing every hold selects without asking.
- Living specs: `.claude/specs/lead-checkout-hold/spec.md:136, 211, 269`.

## LeadCheckoutUnlimitedToggleComponent (`.../lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.ts`)
Spec: `.../lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.spec.ts`
- Providers: `storeFake` (spec:47), `datalayerFake` (spec:48), `dialogFake` (spec:49). Same testing-library imports as hold-choice.
- :66 keyboard focus ring declared on the checkbox.
- :80 unticked then ticked → selects unlimited. :93 ticked then unticked → selects 1-hour.
- :109 each change reports the new state and price delta. :118 zero delta while price unknown.
- :130 variant B conflict: coupon not valid for unlimited → warns, box stays unticked, no toggle event. :150 confirm drops the coupon and selects the hold.
- :167 unticked with a coupon that only allows unlimited (behavior in body, not read).
- :191 Coupon Club member sees `Included`, not `+$0`.
- Living specs: `.claude/specs/lead-checkout-hold/spec.md:174, 211, 237`.

## Stepper, payment, order summary (components in the checkout tree)
- `lead-checkout-steps/lead-checkout-steps.component.spec.ts`: :49 first step active and counted; :56 earlier steps done; :63 no counter with one step; :69 compact with three steps; :76 not compact with two. No `inject` fakes used (not read). No living spec cites it.
- `lead-checkout-payment/lead-checkout-payment.component.spec.ts`: :107 E2 processing block: :113 Pay button and no hint before paying; :124 step locked while paying; :138 "still working" after 30 s; :153 slow hint reset; :169 Pay disabled while cards busy; :178 wallet buttons held during reload; :194 split caption hidden while paying; :207 guest funnel unchanged. :218 E1 declined: :223 error in E1 alert with try-again; :238 guest error line unchanged. No living spec cites it.
- `lead-checkout-order-summary/lead-checkout-order-summary.component.spec.ts`: provider `storeFake` (spec:106). :113 1-hour shows no hold line; :131 unlimited line with price after coupon; :144 `Included` for Coupon Club; :160 Discount row from summary arithmetic, not raw hold discount; :174 no Discount row when summary discount is 0. Living spec: `.claude/specs/lead-checkout-hold/spec.md:136`.
- `lead-checkout-order-summary-pay-with/...pay-with.component.spec.ts`: :58 total always shown; :64 balance pays, card uncharged in A; :74 card on file in A2; :80 split in B; :90 wallet logo; :97 full amount without balance in C; :104 new card saved on file in C3.

## Source files with no unit spec
- Lead-checkout: `lead-checkout.component.ts` (dialog host); `lead-checkout-buy-out-lead/…buy-out-lead.component.ts`; `lead-checkout-coupon-warning/…coupon-warning.component.ts`; order-summary `-breakdown`, `-total`, `-coupon` sub-components. None.
- `lead-checkout-helpers/hold-coupon-warning.ts`, `is-coupon-acceptable.ts`, `lead-checkout-enums/hold-time.ts`. None (helpers beside them have specs, not these).
- `features/hold-time.feature.ts`, `features/analytics.feature.ts`, `features/coupon.feature.ts`. None.
- `lead-checkout-select-hold.component.ts` is removed in the worktree. None.
- `shopping-cart/constants/cart-options.constants.ts`. None.
- `leads-cart/cart.helpers.ts` (the `48` predicate). None.
- `leads-cart/features/with-cart-options.feature.ts`. None.
- `leads-list/lead-item/features/lead-item-actions.feature.ts` and `leads-list/leads-list.component.ts`. None.

## CartStore (`.../shopping-cart/leads-cart/cart.store.ts`)
Spec: `.../shopping-cart/leads-cart/cart.store.spec.ts`
- Fakes: `CartService` (spec:153), `MatSnackBar` (:154), `DialogService` (:155), `MinicartStore` (:156), `CartToastStore` (:157), `UserStore` (:158), `SaleStatusABService` rename stub (:159), `Router` (:160), `WebviewService` (:162).
- :189 "CartStore legacy 48-hour hold" block:
  - :194 cart load switches only active exclusive 48 lines to unlimited.
  - :225 add-to-cart patches to 666 at once, toast from that answer; :267 failed patch still toasts, stays silent.
  - :309-376 one PATCH per line, no loop, waiting line locked, removed line skipped, user's 1-hour pick not overwritten, one patch per id.
  - :414 500 is not retried; :426 waits for coupon apply, then switches once.
  - :452 user picks 1 Hour, backend stores 0 → no second switch.
  - :475 lines already at 1, 666 or 0 → no patch.
  - :495-606 manual-coupon 48 line: release, switch, re-apply; 422 messages; release chain stops on error.
  - :638 CClub-locked 48 line left alone, not blocked.
  - :662-717 webview waits for switch; out-of-order answers total the last answer.
  - :759 failed switch keeps checkout blocked.
- Sibling method the ticket changes (AC 31 auto-switch): these rows are the ones that move.
- Living spec: `.claude/specs/lead-checkout-hold/spec.md:337`.

## LeadsCartItemOptionsComponent (`.../leads-cart-item-options/leads-cart-item-options.component.ts`)
Spec: `.../leads-cart-item-options/leads-cart-item-options.component.spec.ts`
- Fakes: `CartStore` `storeFake` (spec:40), `CartDatalayerService` `datalayerFake` (spec:41), `SettingsService` (spec:43).
- :55 CClub with unlimited coupon price does not label Unlimited from pre-coupon snapshot. :75 percentage coupon: no tier amounts. :99 CClub on 1 Hour: no tier amounts. :123 no coupon: snapshot difference kept.
- :143 exclusive line on unlimited → offers 1 Hour and Unlimited only, Recommended on Unlimited.
- :157 picking 1 Hour asks store for hold 1.
- :172 store auto-switch 48→666 fires no click event, no 48 label.
- :187 CClub lock explains with the 48 Hours name.
- Living specs: `.claude/specs/lead-checkout-hold/spec.md:299, 351`.

## CartDatalayerService (`.../shopping-cart/cart-datalayer.service.ts`)
Spec: `.../shopping-cart/cart-datalayer.service.spec.ts`
- Fakes: `DatalayerEventsService` `{ setEvent }` (spec:63, 137), `CartStore` (:65, :139), `MinicartStore` `{}` (:68), `UserStore` (:69), `PremiumsService` `{}` (:70), `Router` `{}` (:71).
- :52 purchase: :77 first lead's provider level; :83 each lead its own; :98 event-level from first successful lead.
- :120 "Old order reports 48h_hold": :156 legacy 48 line reports `48h_hold`; :164 unlimited reports `unlimited_hold`.
- Living specs: `.claude/specs/lead-checkout-hold/spec.md:351`.

**e2e:**

## E2E reach for ISTL-7911 (e2e-tests read-only; no verdicts)

**Selectors and labels the FE files render**

- `app-lead-checkout` (host, lead-checkout.component.ts:70): `pages/lead-feed/lead-checkout.dialog.ts:31` `dialogLocator`. Used by UI-LEADFEED-FLOW-02, UI-GUESTBUY-FLOW-01 and checkout-payment-error.
- `app-lead-checkout-select-hold` (removed in worktree, AC27): `pages/lead-feed/lead-checkout.dialog.ts:32` `holdStepLocator`. The PO still targets it; `proceedToPayment` waits on `holdStepLocator.or(paymentStepLocator)` at `:80-81`.
- Button "Go to payment" (no FE label in the file list; the name lives in the old step): `pages/lead-feed/lead-checkout.dialog.ts:33`, clicked in `proceedToPayment` at `:83-84`.
- `app-lead-checkout-payment`, `app-lead-checkout-payment-stripe` (kept, AC18): `pages/lead-feed/lead-checkout.dialog.ts:34-35`.
- Buttons "Pay Now" / "Save card": `pages/lead-feed/lead-checkout.dialog.ts:36-37` `payButton`.
- "Add new card": `pages/lead-feed/lead-checkout.dialog.ts:41`.
- `app-lead-checkout-error` (payment step, last match): `pages/lead-feed/lead-checkout.dialog.ts:46`.
- `app-payment-error .form-error`: `pages/lead-feed/lead-checkout.dialog.ts:48`.
- `app-lead-checkout-account-step`, `label[for="lead-checkout-ph-consent"]`, `app-input[label=…]` (Full Name, Email, Phone Number, Code): `pages/lead-feed/lead-checkout.dialog.ts:50-57`.
- `app-lead-checkout-set-password-step`, heading "Set your password": `pages/lead-feed/lead-checkout.dialog.ts:59`, `:265`.
- `app-lead-checkout-skeleton` (waited hidden): `pages/lead-feed/lead-checkout.dialog.ts:70`.
- `.lead-checkout-order-summary__lead--geo` (order-summary component, class-based): `pages/lead-feed/lead-checkout.dialog.ts:39-40`. Read by checkout-payment-error at `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:181`.
- `app-lead-card, app-lead-item` and "Buy lead now": `pages/lead-feed/leads-feed.page.ts:21-22`, `:113`.
- Feed filter switch 'Hide "on hold" and "sold out"': `pages/shared-sections/leads-list/search-filters.section.ts:87-88`.
- Route `/leads`: `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:29`, `:50`.
- No `data-testid` / `getByTestId` use in `pages/**` or `tests/ISTL/UI/**`. Everything is role, label or class.

**No test reaches (grep of `tests/ISTL/UI`, `pages`, `data-providers`):**
- Hold labels "48-hour hold", "1 Hour", "No hold", unlimited hold: no test reaches it.
- Buy-out / "Skip buyout" / "Buy out lead": no test reaches it.
- Stepper "Step 1 of 2", hold-choice cards (`app-lead-checkout-hold-choice`), unlimited toggle (`app-lead-checkout-unlimited-toggle`): no test reaches it.
- Coupon warning dialog (`app-lead-checkout-coupon-warning`) and `?coupon=` checkout entry: no test reaches it.
- "Charged to card today", order-summary total/breakdown/+$X line: no test reaches it (only the geo class above).
- "Please select one option", "Your order is complete": no test reaches it.
- `app-lead-checkout-buy-out-lead`, `app-lead-checkout-order-summary*` (beyond the geo class): no test reaches it.

**UI specs and what they do today**

- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16` UI-LEADFEED-FLOW-01: login, hide on-hold/sold-out, a card and "Buy lead now" are visible. Does not reach checkout.
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:42` UI-LEADFEED-FLOW-02: exclusive buy opens checkout, `proceedToPayment` (`dialog.ts:80`) clicks "Go to payment" if shown, then asserts payment step, Stripe host and Pay enabled (`:56-61`). Depends on the hold step being `app-lead-checkout-select-hold` or payment, which the ticket removes (see risks).
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:209` (`@ui-smoke @payments`, Desktop Chrome only at `:216`): opens checkout for a seeded lead (`:162-185`, geo check at `:181`), then `payWithNewCard` (`:236`, `:273`, `:303`), asserts payment step stays visible (`:240`), the error surface shows the processor message verbatim (`:252-256`), and the fallback text is not shown (`:195`).
- `tests/ISTL/UI/Guest Buy/guest-buy-smoke.spec.ts:17` UI-GUESTBUY-FLOW-01: guest account fill, SMS send/confirm, payment step visible, `fillCardAndPay`, set password (`:39-54`).

**Test-id vocabulary**

- `scripts/test-id-registry.json:3` grammar `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.
- Domains that fit: `CART` (`:5`), `CART_CHECKOUT` (`:7`), `LEADFEED` (`:26`), `GUESTBUY` (`:31`). `LEAD` (`:8`) for lead-level.
- Groups that fit: `ACTION` (`:39`), `FLOW` (`:46`), `READ` (`:35`), `PAGE`/`SEC` (`:42-43`) by convention.
- No checkout-variant or hold domain exists. A new hold/variant test needs a new domain or group, a vocabulary change to name at the gate.
- Aliases already map `C7434-01/02` to `UI-LEADFEED-FLOW-01/02` (`:1899-1904`) and `C7434-03` to `UI-GUESTBUY-FLOW-01` (`:381-386`).

**API client methods for arranging checkout data**

- `utils/clients/http/ispeedtolead/routes/api/v2/cart/cart.ts:80` `addCartItem` (POST `/api/v2/cart/items`, body `AddCartItemBody`).
- `cart.ts:96` `updateCartItemOptions` (PATCH `…/options`, `BuyoutHoldOptionsBody`); this is the only cart client path that sets `hold_total_time`.
- `cart.ts:104` `getBalancePreview`; `cart.ts:147` `startCheckoutSession`; `cart.ts:156` `checkout`; `cart.ts:165` `getThankYou`; `cart.ts:64` `getCartSummary`; `cart.ts:56` `getCart`.
- `utils/clients/http/ispeedtolead/routes/api/payment/payment.ts:61` `buyLead` (body `BuyLeadBody`, `payment/requests.ts:13`).
- `utils/clients/http/ispeedtolead/routes/api/purchase-attempts/purchase-attempts.ts:13` `upsertPurchaseAttempt` (body `UpsertPurchaseAttemptBody`, `purchase-attempts/requests.ts:4`).
- `utils/clients/http/ispeedtolead/routes/api/leads/leads.ts:166` `getLeadPrice` (query `LeadPriceQueryParams`, `leads/requests.ts:101-102`).
- `utils/clients/http/ispeedtolead/routes/api/leads/leads.ts:80` `unpublishLead`, `:248`-area `resurrectLead` and `takeLead` (`:268`), used for lead arrangement.

**Body types and fields they lack**

- `AddCartItemBody` (`cart/requests.ts:50-56`): has `leadId`, `buyout`, `company`. No `hold_total_time`, so a cart line cannot be created with a hold option.
- `BuyoutHoldOptionsBody` (`cart/requests.ts:62-65`): `hold_total_time?: number` is untyped to the set {1, 666}, and `48` is not excluded by type. No `checkout_variant` or variant field.
- `CheckoutCartBody` (`cart/requests.ts:36-45`): no hold or variant field.
- `UpsertPurchaseAttemptBody` (`purchase-attempts/requests.ts:4-14`): has `hold_total_time`, no status field.
- `LeadPriceQueryParams` (`leads/requests.ts:101-102`): `hold_time?: string`, while the other hold fields are numbers.
- Response side: `leads/responses.ts:248-249` `hold_time_48h_price` and `hold_time_exclusive_price`; `cart/responses.ts:279` `lead_hold_time: number[] | null`.

**Data provider and API specs that pin hold values**

- `data-providers/cart-data-provider.ts:16` `validHoldTimes = [1, 48, 666]`, `:49` `provideHoldOptions`, `:65` cast `as unknown as BuyoutHoldOptionsBody`.
- `tests/ISTL/API/crud/cart/cart-items-crud.spec.ts:263-278` API-CART-UPDATE-02: sets every valid hold time including 48 and asserts it is persisted. API specs are not run locally (`rules/e2e-repo.md`).
- `cart-items-crud.spec.ts:248` API-CART-UPDATE-01 and `:308` API-CART-UPDATE-05: out-of-set hold values rejected with 400.

**Risks visible from the index (facts, not verdicts)**

- `lead-checkout.dialog.ts:32` and `:80-81` depend on `app-lead-checkout-select-hold`, which the worktree removes (AC27). Any new first step will fail the wait unless the PO changes.
- `cart-data-provider.ts:16` and `cart-items-crud.spec.ts:263` still treat 48 as a valid hold value, the value the ticket removes from options.

**Limits**

- The index pins the FE to sha 2bb98509 for the worktree; line numbers are from the e2e main checkout and the worktree was not re-read.
- Coupon-club and other UI specs were not reviewed for checkout use.

### Amendments
- r2 · «Legacy hold step removal» → MODIFIED (було без блоку, зміна жила лише в рядку spec-map): перевірка залишків читає тільки джерела (`-g '!**/*.spec.ts'`) — літерал «48-hour hold» є лише в заголовках тестів для sale-константи, джерело будує підпис через `${hours}-hour hold` (`hold-coupon-warning.ts:13`); попередня команда з `\|` узагалі не альтернувала (Rust-regex: літеральна риска) · spec.md:271-277 замінюється при `/dev-close`.
- r2 · search-filters «Each entity declares the query keys it owns» → MODIFIED: діагностичний рядок r2 був червоний, фікс — `URL_PAGE_OWNED_KEYS = ['coupon']` (`search-filters.utils.ts:750`, deny :768-772, carry :798); новий сценарій «A URL coupon stays page-owned on the feed» + новий `it` на `hydrateUrlFilters` у `search-filters.utils.spec.ts`; рядок `Also touches: search-filters` замінено блоком `**Capability: search-filters**`.
