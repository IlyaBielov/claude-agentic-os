## Plan: ISTL-7911 · Checkout і кошик: прибрати 48h-холд, A/B «1 година або Unlimited» (A) проти «Спершу оплата, Unlimited за замовчуванням» (B)

### Scope
- Files to modify (усі шляхи від кореня worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/`):
  - `src/app/core/services/growthbook.service.ts` (+ `growthbook.service.spec.ts` — розширити)
  - `src/app/shared/components/lead-checkout/lead-checkout-enums/hold-time.ts`
  - `src/app/shared/components/lead-checkout/lead-checkout.store.ts` (+ новий `lead-checkout.store.spec.ts`)
  - `src/app/shared/components/lead-checkout/features/hold-time.feature.ts`
  - `src/app/shared/components/lead-checkout/features/analytics.feature.ts`
  - `src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts` (+ новий `lead-checkout-datalayer.service.spec.ts`)
  - `src/app/shared/components/lead-checkout/lead-checkout-helpers/hold-coupon-warning.ts` (новий)
  - `src/app/shared/components/lead-checkout/lead-checkout.component.ts` · `.html`
  - `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/` (новий компонент варіанта A: ts · html · scss · spec)
  - `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/` (новий компонент варіанта B: ts · html · scss · spec)
  - `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-select-hold/` — видалити `.ts` і `.html`; `.scss` перенести (`git mv`) у `lead-checkout-buy-out-lead/lead-checkout-buy-out-lead.component.scss`
  - `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-buy-out-lead/lead-checkout-buy-out-lead.component.ts` (лише `styleUrl`)
  - `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary.component.html` (+ новий `.spec.ts`)
  - `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-header/lead-checkout-header.component.html` · `.ts` · `.scss` (+ існуючий `.spec.ts` розширити)
  - `src/app/shared/components/shopping-cart/constants/cart-options.constants.ts`
  - `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts` (+ новий `cart.store.spec.ts`)
  - `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts`
  - `src/app/shared/components/shopping-cart/leads-cart/features/with-cart-balance.feature.ts` (гейт `checkout()` / `submitPayment` / `submitWalletPayment` на `isCheckoutBlockedByHold`)
  - `src/app/shared/components/shopping-cart/leads-cart/leads-cart.component.ts` (webview-ефект :124-130 читає блокування)
  - `src/app/shared/components/shopping-cart/leads-cart-item-options/leads-cart-item-options.component.ts` · `.html` (+ новий `.spec.ts`)
  - `src/app/shared/components/shopping-cart/leads-cart-summary/leads-cart-summary.component.html` (+ новий `.spec.ts`)
  - `src/app/shared/components/shopping-cart/leads-cart-item/leads-cart-item.component.html` · `.scss` (+ новий `.spec.ts`)
  - `src/app/shared/components/shopping-cart/cart-datalayer.service.spec.ts` (розширити — сам сервіс не змінюється)
  - `src/app/shared/components/lead-checkout/PRICING_LOGIC.md`, `features/lead-checkout-features.md` (документація: прибрати 48h і `holdTimePriceDiff` для exclusive)
  - e2e-репо (воркtree тікета): `pages/lead-feed/lead-checkout.dialog.ts`, новий `pages/cart/leads-cart.page.ts`, `data/ab-features.ts` (додати `checkout_exclusive_variant`), нові спеки `UI-LEADFEED-FLOW-06…` і `UI-CART-UPDATE-…`
- Files to read for context: `lead-checkout-components/lead-checkout-payment/lead-checkout-payment.component.{ts,html}` (гейт Pay на `holdTimeLoading`, :109-123), `lead-checkout-components/lead-checkout-google-pay/lead-checkout-google-pay.component.ts` (`walletAmount`, :42), `lead-checkout-components/lead-checkout-steps/*` (степер, `counter` :32-37), `features/coupon.feature.ts` (:150, :177-179, :206, :373-386, :395-407), `pages/coupon-club/coupon-club-shell.component.ts:54-105` (патерн лінивого читання прапора з таймаутом), `pages/coupon-club/coupon-club-landing-variant.ts`, `shopping-cart/leads-cart/features/with-cart-options.feature.ts`, `with-cart-mutations.feature.ts`, `with-cart-coupons.feature.ts:96-185` (`selectLineCoupon`: PUT `items/:id/coupon {code}`, неприйнятний код → revert + snackBar :142-149, `refreshCandidates` :178-182), `core/services/cart.service.ts:113-140` (`updateItemOptions`, `selectLineCoupon`), `shopping-cart/leads-cart-item-promos/leads-cart-item-promos.component.ts:28-31, :55-64, :80-85` (CClub-лінія без «No coupon»), `work/ISTL-7911/design.md`, `e2e-tests/tests/fixtures.ts:84-121` (`pageWithAB` / `abFeatureOverrides`); BE: `ispeedtolead-be/controllers/orders.js:2351-2357, :2379-2391`, `istl-monorepo/apps/cart-service/src/modules/cart/cart-pricing.util.ts:283-303, :310-325`, `cart.service.ts:1384-1396, :1434-1444, :1450-1456`, `cart-coupon.service.ts:1339-1371, :1736-1738, :1746-1764`, `cart-coupon.util.ts:53-65, :116-132`, `cart-coupon-cclub.service.ts:196-206, :411-446`.
- Acceptance criteria:
  - AC1 «Прапор checkout_exclusive_variant: false = A, true = B, sticky за user id» → this round: `growthbook.service.ts` (лінивий резолв при відкритті checkout; сигнал у сервісі поруч із `buyoutCheckout` — settled, research.md:54) + `lead-checkout.store.ts`; правило в GrowthBook — Experiment, `hashAttribute id`, 50/50, default false (settled, `gb.sh show`)
  - AC2 «A/B лише для авторизованого checkout exclusive-ліда» → this round: гейт eligibility у `lead-checkout.store.ts`; гість / sale / кошик прапора не читають
  - AC3 «Користувачі з is_hold_period_hide поза експериментом» → this round: існуючий `isHoldPeriodHidden` (store:244-245) виключає резолв прапора; PRDT-372 триває — виняток лишається (settled, research.md:54)
  - AC4 «Нема значення або запізнилось → A, без exposure» → this round: `race` з таймаутом 5 с, прапор не обчислюється по таймауту; порожні дефініції → fallback гілкою «інше значення»
  - AC5 «У /leads/price і платіж іде лише 1 або 666» → this round: `HOLD_TIME` без 48, тип `HoldTimeValue = 1 | 666`, початковий `hold_time` 1 (A, sale) / 666 (B, PB-195)
  - AC6 «A: степер 1 Lead hold → 2 Payment, Step 1 of 2» → this round: `LEAD_STEPS` і `LeadCheckoutStepsComponent` не змінюються (`counter` :32-37 дає «Step N of 2»), але степер тепер ховається у B (`isStepperHidden`) — A доводиться e2e на обох кроках
  - AC7 «A: заголовок і підзаголовок кроку» → this round: `lead-checkout-hold-choice.component.html`
  - AC8 «A: дві картки 1-hour hold / Unlimited hold, hold_time 1 / 666» → this round: `holdChoiceOptions` у store + `lead-checkout-hold-choice`
  - AC9 «A: нічого не преселектовано, summary показує базову ціну» → this round: `selectedHoldTime: null` (і після рефетчу — `?? null`, store:519-521), `priceFilter.hold_time: 1`
  - AC10 «A: Continue без вибору → помилка, крок не змінюється» → this round: існуючий `nextStep()` (store:838-843) + `app-lead-checkout-error`; помилка зникає при виборі (hold-time.feature.ts:71) і після Back (store:873)
  - AC11 «A: вибір перераховує ціни, рядок Unlimited hold +$X у summary» → this round: `unlimitedHoldDelta` + `unlimitedHoldPriceLabel` + `summaryDiscount` computed + `order-summary.component.html:20-39, :58-69`
  - AC12 «A: Cancel order закриває, Go back повертає вибір» → this round: `closeModal` + існуючий `previousStep()` (store:866-877)
  - AC13 «B: одразу Payment, степер схований» → this round: `applyCheckoutVariant('B')` + `@if (!store.isStepperHidden())`
  - AC14 «B: чекбокс Add unlimited hold, бейдж, +$X, підказка» → this round: `lead-checkout-unlimited-toggle`; підказка — `user` (research.md:54): premium — текст AC14 дослівно, не-premium — друге речення з `HOLD_TIME[0].description`
  - AC15 «B: увімкнений за замовчуванням, 666 / 1, перерахунок, суми оновлюються» → this round: `setHoldTime` (hold-time.feature.ts:64-74); summary, Total, breakdown, Pay-сума і wallet-сума читають `totalPrice`; `switchMap` (store:490) гарантує останній стан
  - AC16 «B: Pay вимкнений під час перерахунку» → this round: успадковано з `isPayDisabled` (payment.component.ts:109-123), доводиться e2e у B
  - AC17 «B: другорядна кнопка Cancel order» → this round: `isFirstStep()` (store:343-346) → payment.html:72-80 уже дає «Cancel order» (settled, research.md:54); мобільний хедер отримує «✕ Cancel»
  - AC18 «B: платіжний блок — поточний компонент» → this round: `lead-checkout-payment/**` не змінюється; тогл рендериться НАД `<app-lead-checkout-payment>`; доводиться e2e: оплата збереженою карткою після untick іде з `hold_total_time: 1` і сумою `sale_price`
  - AC19 «Купон з lead_hold_time → діалог попередження, confirm/cancel» → this round: `isCouponValidForHoldTime` (coupon.feature.ts:373-386) + `showSure` в обох нових компонентах
  - AC20 «Coupon Club, ?coupon=, блок купона працюють в обох варіантах» → this round: `checkAndApplyCoupon` (coupon.feature.ts:395-407) без змін; кожен шлях (CC, URL, ручний) має ряд в A і в B; обмежений URL-купон — існуюча помилка BE в `couponError` (coupon.feature.ts:177-179)
  - AC21 «Не-unlimited опція: підпис і hold_time = 1» → this round: наша частина — `holdTimeValue 1` обох підписів і `/leads/price?hold_time=1` після вибору (★); підписи — `user` (research.md:49): не-premium — `HOLD_TIME[0].title/description`, premium — «1-hour hold» / «Free»
  - AC22 «Exposure через GrowthBook trackingCallback при відкритті» → this round: `getFeatureValue` викликається лише в `resolveCheckoutExclusiveVariant` для eligible; правило — Experiment (settled), тож `trackingCallback` стріляє
  - AC23 «hold_type / product_name ∈ exclusive_hold, no_hold» → this round: `HOLD_ANALYTICS_TYPE` без 48 (analytics.feature.ts:57-61, datalayer:66-76); sale → `product_name 'lead'`
  - AC24 «A: checkout_lead_hold_step_view і cart_lead_hold_option_click» → this round: `lead-checkout-hold-choice` кличе існуючі методи datalayer:37, :66; step_view стріляє на кожен показ кроку (і після Back)
  - AC25 «B: checkout_exclusive_toggle {checked, price_delta}» → this round: новий метод `checkoutExclusiveToggle`
  - AC26 «purchase несе checkout_variant і фінальний hold» → this round: `checkoutSubmitPaymentSuccess` (datalayer:174-232) + `trackPurchase` (analytics.feature.ts:197-236); `hold_total_time` = те, що зберіг BE
  - AC27 «Старий крок і 48h-запис видалені або недосяжні» → this round: видалення `lead-checkout-select-hold`, 48-гілки у `totalPrice`/`discountValue`, `hold_time_48h_price` з гостьового синтезу (store:273, :279); payload 1/666 на кожному шляху
  - AC28 «Гість, buy-out, PB-195 без змін» → this round: гейт eligibility; sale без `isDefault` отримує явний початковий стан (`null` / 1) — Decisions; ★ = існуючий `UI-GUESTBUY-FLOW-01`
  - AC29 «Mobile ≤ 768: без горизонтального скролу, картки стовпчиком» → this round: scss нових компонентів + хедер; e2e на 390, 360, 768 (стовпчик) і 769 (ряд)
  - AC30 «Кошик: HOLD_OPTIONS лише 1 Hour і Unlimited hold (Recommended), default 666» → this round: `cart-options.constants.ts`; лінія з холдом 0 не чіпається (AC31 говорить лише про 48)
  - AC31 «Кошик: елемент з 48 одразу перемикається на 666 через item-options PATCH» → this round: `normalizeLegacyHolds` у `cart.store.ts` після `loadCart` і `add`; рівно один PATCH на лінію, без циклу; лінія, прибита купоном до 48 — `user` (research.md:52): FE знімає купон (PUT `coupon {code: null}`), ставить 666, повторно застосовує той самий код (BE перевіряє його для 666); CClub-прибита лінія — FE шляху не має (BE-ліміт названо в Decisions); CClub-прибита 48-лінія лишається на 48 і не блокує checkout — `user` (plan gate 2026-10-27)
  - AC32 «Кошик: під час перемикання скелетон ціни, checkout вимкнений, поки є 48» → this round: `isCheckoutBlockedByHold` + `leads-cart-summary.html:72-81` + `leads-cart-item.html:31-43` + гейт у `checkout()` / `submitPayment` / `submitWalletPayment` (webview обходить кнопку, leads-cart.component.ts:124-130)
  - AC33 «Кошик: невдале перемикання → помилка, checkout заблокований до успішного retry» → this round: існуючий `dialogService.showError` (with-cart-options.feature.ts:95-97) / `showCartError` (with-cart-coupons.feature.ts:173) + блокування; webview — retry лише наступним `loadCart`
  - AC34 «Minicart/summary/thank-you без 48-hour hold; HOLD_TYPE_BY_VALUE зберігає 48; авто-перемикання без cart_lead_hold_option_click» → this round: `cart-datalayer.service.ts:26-31` не змінюється; авто-перемикання йде через store, не через `select()` (options.component.ts:135-142); ★ — e2e: після перемикання жодного «48» у рядку, minicart і summary, `dataLayer` без події; виняток — CClub-прибита лінія показує «48 Hours» у `lockNote` (`user`, plan gate)
  - AC35 «Cart checkout з 1 / 666 працює як раніше» → already true: `with-cart-balance.feature.ts` змінюється лише гейтом на 48 (AC32), `leads-cart-payment/**` не змінюється; BE приймає 1 і 666 (BE-контракт, рядок 8); не-premium 1 → BE зберігає 0 (cart-pricing.util.ts:283-303 — до тікета, Risks); `API-CART-UPDATE-02` на stage CI
- Out of scope: BE (`cart-service` default 48 лишається, FE перемикає; CClub auto-apply, що пінить поточний холд, — BE-ліміт, Risks); «Free 1-hour hold» для не-premium на BE (контракт, рядки 2 і 5 — BE тихо скидає 1 → 0; FE-копія для не-premium за рішенням Іллі чесна); блок «Your balance covers this order» з макета B (AC18); `order-edit.component.html:864-871` і адмін-налаштування `hold_time_48h_*` (легасі-замовлення); адмін-редактор купонів `pages/admin/coupons-list/coupon-edit/coupon-edit.component.ts:136` — НЕ чіпаємо, «48 Hours» у пікері лишається (user, research.md:53); `LeadHoldTime.list` (`shared/classes/hold-time.ts:17-20`) лишається з 48 — його читають `lockNote` кошика (options.component.ts:96-100, легасі-значення) і той самий адмін-редактор; BEM-блок `lead-checkout-select` у перенесеному scss не перейменовується; 403 купонів зі `lead_hold_time = [1800000000]` на dev (легасі-значення, не торкаємось); не-premium «1 Hour» у кошику, який BE зберігає як 0 (cart-pricing.util.ts:283-303 — поведінка до тікета; з рішенням «0 → 666» такий рядок на наступному завантаженні стане Unlimited — Risks); `popup_name: 'leadfeed-lead-checkout-select-hold-time'` (analytics.feature.ts:134, :188) — значення аналітики, не перейменовується.

### Steps
#### Foundation
1. `lead-checkout-enums/hold-time.ts` — `HOLD_TIME` → два записи: `{holdTimeValue: 1, title: 'No hold', titlePremium: '1-hour hold', description (як є), bullets: [✓ No one else can buy it for 1 hour · ✕ Then other buyers can buy it · ✕ Goes back to the marketplace]}` і `{666, title: 'Unlimited hold', isRecommended: true, bullets: [✓ Yours only — with no time limit · ✓ Removed from the marketplace · ✓ Work the lead at your own pace]}`; `export type HoldTimeValue = 1 | 666` на `holdTimeValue`; `isDefault` прибрати (ніхто більше не преселектує через нього); додати `HOLD_ANALYTICS_TYPE: Record<HoldTimeValue, 'no_hold' | 'exclusive_hold'>` — одне джерело для AC23 — чому: 48 стає помилкою компіляції, а не «ще одним значенням».
2. `core/services/growthbook.service.ts` — `CHECKOUT_EXCLUSIVE_VARIANT_FLAG = 'checkout_exclusive_variant'`, `type CheckoutVariant = 'A' | 'B' | 'fallback'`, токен `CHECKOUT_VARIANT_RESOLUTION_TIMEOUT_MS` (factory 5000 — «існуючий таймаут» з `coupon-club-landing-variant.ts:68-71`), сигнал `readonly checkoutExclusiveVariant = signal<CheckoutVariant | null>(null)` (форма як `buyoutCheckout` :63), метод `resolveCheckoutExclusiveVariant(): Observable<CheckoutVariant>` — `combineLatest([sessionAttributesApplied, definitionsLoaded])` → `filter(both)` → `take(1)`, `race` з `timer(timeout)` (як `coupon-club-shell.component.ts:67-104`); по готовності `getFeatureValue<boolean | null>(FLAG, null)`: `true → 'B'`, `false → 'A'`, інше → `'fallback'`; по таймауту → `'fallback'` БЕЗ виклику `getFeatureValue`; пізня готовність після таймауту ігнорується (`take(1)` — сигнал лишається `'fallback'`, повторного обчислення нема); результат пишеться в сигнал; кожен виклик резолвить заново (повторне відкриття → повторний `getFeatureValue`; sticky bucketing :112-115 дає той самий арм). Ключ НЕ додається до `loadAllFeatureFlags` (:199-274) — чому: обчислення там = exposure для кожного залогіненого користувача (коментар :233-236), а AC22/AC4 вимагають exposure лише при відкритті checkout (settled на гейті, research.md:54).
3. `lead-checkout.store.ts` — стан `checkoutVariant: CheckoutVariant | null`; у `withState`: `isExperimentEligible = !isGuest && leadStatus === 'exclusive' && !isHoldPeriodHidden`; для eligible `selectedHoldTime: null`, `priceFilter.hold_time: 1` (базова ціна, AC9/AC5); для не-exclusive (sale/active) — теж `selectedHoldTime: null`, `priceFilter.hold_time: 1` (сьогодні `isDefault` давав їм 48 — Decisions); кроки як є; `?? 0` у :321 зникає (hold_time типу `HoldTimeValue`); у `getLeadPrice` :519-521 `selectedHoldTime: … ?? null` (бо `find` на null дає `undefined`, і «нічого не обрано» має лишатися `null` після рефетчу й при повторному відкритті); з гостьового синтезу :271-282 прибрати `hold_time_48h_price` (поле опційне, `leads.model.ts:313`). Новий метод `applyCheckoutVariant(v)`: `'B'` → `currentLeadSteps` без `lead-hold`, `activeStep: 'payment'`, `selectedHoldTime` = запис 666, `priceFilter.hold_time: 666`; `'A' | 'fallback'` → `activeStep: 'lead-hold'`. Computed: `isUnlimitedHoldSelected`, `isStepperHidden` (= `checkoutVariant() === 'B'`), `isUnlimitedToggleShown` (те саме), `unlimitedHoldDelta` (= `leadPrices.hold_time_exclusive_price − leadPrices.sale_price`, `null` поки `leadPrices` нема або запит ціни впав — store:536, clamp ≥ 0 — ticket.md:72), `unlimitedHoldPriceLabel` (одна мітка для картки A, тогла B і summary: `null` → скелетон/порожньо; `> 0` → `+$X`; `0` → `isCouponClubActive() ? 'Included' : 'Free'` — ті самі гілки, що сьогодні в order-summary.html:29-35), `summaryDiscount` (рядок Discount для exclusive = `originalPrices.sale_price − leadPrices.sale_price`, clamp ≥ 0 — щоб рядки summary сходилися з Total, Decisions; `discountValue` лишається для `coupon_value` у purchase без 48-гілки), `holdChoiceOptions` (vm карток: `value`, `title` за `isPremium()` — AC21 user, `body` = bullets для premium / один рядок `description` для не-premium, `priceLabel` = `'Free'` для 1, `unlimitedHoldPriceLabel` для 666, `recommended`, `selected`), `unlimitedToggleHint` (premium → текст AC14 дослівно; не-premium → «No one else can ever buy this lead. Without it, this lead is available for immediate purchase by other users.» — `HOLD_TIME[0].description`, user research.md:54), `checkoutVariantLabel` для аналітики. `withHooks.onInit`: eligible → `_growthBook.resolveCheckoutExclusiveVariant().pipe(take(1))` → `applyCheckoutVariant` → існуючий ланцюжок `getLeadPrice({onComplete: checkAndApplyCoupon…})` (:1404-1412); інші шляхи — без змін. Статус ліда читається раз на init (:238-240) — зміна статусу під час відкритого checkout не перемикає варіант (Decisions). Прибрати гілки `holdTime === 48` у `totalPrice` (:365-366) і `discountValue` (:601-603) — чому: AC27.
4. `features/hold-time.feature.ts` — `holdTimePriceDiff` лишається для order-complete-summary (вона рахує сама, `lead-checkout-order-complete-summary.component.ts:16-22`); summary checkout переходить на `unlimitedHoldPriceLabel` — чому: $X має бути «з купоном» (ticket.md:72), а `holdTimePriceDiff` рахує від `originalPrices` (store:507-514).
5. `lead-checkout-datalayer.service.ts` + `features/analytics.feature.ts` — `holdTimeValueMap` (:57-61) → `HOLD_ANALYTICS_TYPE`; `cartLeadHoldOptionClick` (:66-76) `hold_type` з мапи замість `title.toLowerCase()` (AC23); `trackPurchase` (:201-202): для не-exclusive `selectedHoldTime` null → `product_name 'lead'` (сьогодні sale давав `'48_hours_hold'` — Decisions); `trackPurchaseAttempt` (:121): перша спроба `null` як є, наступні — `priceFilter.hold_time` (`"1"` до вибору в A, `"666"` у B); новий `checkoutExclusiveToggle(checked: boolean, priceDelta: number)` → подія `checkout_exclusive_toggle` `{page_name: 'checkout_payment', checked, price_delta}` (AC25); `checkoutSubmitPaymentSuccess` (:174-232) і `trackPurchase` (analytics.feature.ts:197-236) додають `checkout_variant: store.checkoutVariantLabel()` і `hold_total_time: order.hold_total_time ?? selectedHoldTime?.holdTimeValue ?? null` — пріоритет у відповіді BE, бо для не-premium BE скидає 1 → 0 (orders.js:2351-2357, :2384-2391) і подія має писати те, що збереглося (AC26).
6. Видалити `lead-checkout-select-hold.component.{ts,html}`; `git mv` scss → `lead-checkout-buy-out-lead/lead-checkout-buy-out-lead.component.scss`, `styleUrl` у `lead-checkout-buy-out-lead.component.ts:10`; прибрати імпорт у `lead-checkout.component.ts:30,44` — чому: AC27; buy-out використовує той самий scss (`lead-checkout-select__*`, buy-out.html).
7. `lead-checkout-helpers/hold-coupon-warning.ts` — `holdCouponWarningText(code, label)` з текстом `select-hold.component.ts:67` (`label` = підпис, який бачить користувач: «Unlimited hold» / «1-hour hold» / «No hold») — чому: обидва нові компоненти показують один діалог (AC19).
8. Документація: `PRICING_LOGIC.md:35,48,54,81,112,210-222` і `features/lead-checkout-features.md:195-206` — прибрати 48h, описати `unlimitedHoldDelta` / `unlimitedHoldPriceLabel` / `summaryDiscount`.
#### AC1 — Прапор checkout_exclusive_variant
9. `growthbook.service.spec.ts` + `lead-checkout.store.spec.ts` — ключ не обчислюється в `loadAllFeatureFlags` (патерн :192-210); резолв чекає `sessionAttributesApplied` (id користувача, :417 — sticky за id) і `definitionsLoaded`; `true → B`, `false → A`; гість, що залогінився на тій самій сторінці: до `setAttributesForLoggedUser` прапор не читається (`anonymous_id` :110 бакет не створює, бо експеримент для гостя не обчислюється — AC2); другий виклик `resolveCheckoutExclusiveVariant` → другий `getFeatureValue`, той самий результат.
#### AC2 — Лише авторизований exclusive-checkout
10. `lead-checkout.store.spec.ts` — гість / `sale` / `active`: `resolveCheckoutExclusiveVariant` не викликається, кроки й `selectedBuyOut`-шлях як є; sale: `selectedHoldTime` null, `priceFilter.hold_time` 1.
#### AC3 — is_hold_period_hide поза експериментом
11. `lead-checkout.store.spec.ts` — `is_hold_period_hide: true` + exclusive: прапор не читається, `selectedHoldTime` 666, кроків без `lead-hold`, степер показаний (як сьогодні, :244-262, :308-310).
#### AC4 — Fallback A без exposure
12. `growthbook.service.spec.ts` — таймаут (fake timers, токен = 10 мс) → `'fallback'`, `getFeatureValue` не викликаний; готовність за 1 мс до таймауту → обчислено; готовність ПІСЛЯ таймауту → сигнал лишається `'fallback'`, `getFeatureValue` не викликаний; значення `null` / число / рядок → `'fallback'`; `init()` впав (дефініції порожні, `definitionsLoaded` true з `finally` :150-159) → `getFeatureValue` повертає `null` → `'fallback'` без `trackingCallback`; store: `'fallback'` рендерить A.
#### AC5 — Лише 1 або 666
13. `lead-checkout.store.spec.ts` — початковий `/leads/price` A: `hold_time: 1`, B: `666`, sale: `1`; `buildPaymentData` / `buildGooglePayData` (:957-958, :1024-1025): `hold_total_time` ∈ {1, 666}; тип `HoldTimeValue` робить 48 помилкою `tsc` (step 1).
#### AC6 — A: степер
14. Коду нема (`LEAD_STEPS`, `counter` :32-37 без змін) — e2e-ряди: «Step 1 of 2» на кроці холду (FLOW-09), «Step 2 of 2» на Payment (FLOW-11); `lead-checkout-steps.component.spec.ts:49-54` лишається.
#### AC7 — A: заголовок і підзаголовок
15. `lead-checkout-hold-choice.component.html` — `<h3>` «How long should this lead be yours only?» + `<p>` «While your hold is active, no other buyer can purchase this lead.»; токени design.md:27.
#### AC8 — A: дві картки
16. `lead-checkout-hold-choice.component.{ts,html,scss}` — `@for (option of store.holdChoiceOptions(); track option.value)`: `<label>` з `<input type="radio" name="holdTime" [checked]="option.selected" (click)="onOptionClick($event, option)">`, бейдж «Recommended» (absolute top −10), пункти з `app-icon file="lucide-icons" name="check" | "x"` (host `.lead-checkout-hold-choice__bullet-icon { display: inline-flex; vertical-align: middle }` — L-077), ціна з `option.priceLabel` (скелетон, поки `null`), `data-testid="checkout-hold-option-1h" | "checkout-hold-option-unlimited"`; desktop `flex-direction: row`, ≤ 768 — `column` (design.md:28-34). `onOptionClick`: ранній вихід, якщо `option.selected` (як select-hold.ts:36-39 — без зайвого `/leads/price` і повторної події); інакше гейт купона (step 7) → `store.setHoldTime(holdTime)` + `datalayer.cartLeadHoldOptionClick` (AC24).
#### AC9 — A: без преселекту
17. `lead-checkout.store.spec.ts` — A: `selectedHoldTime` null до і після відповіді `/leads/price` (`?? null`, step 3), `totalPrice` = `sale_price`; store надається компонентом (`lead-checkout.component.ts:57`) — повторне відкриття після Cancel = новий інстанс, нічого не обрано; `lead-checkout-hold-choice.component.spec.ts` — жоден radio не `checked`.
#### AC10 — A: Continue без вибору
18. `lead-checkout-hold-choice.component.{html,ts}` — кнопка «Continue to payment» (`data-testid="checkout-hold-continue"`) → `datalayer.checkoutGoToPaymentClick()` + `store.nextStep()`; `@if (store.holdTimeError()?.hold_time_selected_error)` → `<app-lead-checkout-error>`; store spec: `nextStep` без вибору → текст помилки, `activeStep` не змінився; `setHoldTime` → помилка `''` (hold-time.feature.ts:71); `previousStep` → `''` (store:873).
#### AC11 — A: перерахунок і рядок Unlimited hold
19. `lead-checkout-order-summary.component.html:20-39` — умова `store.isUnlimitedHoldSelected() && !store.isHoldPeriodHidden()`, підпис «Unlimited hold», сума з `unlimitedHoldPriceLabel` (`+$X` / «Included» / «Free»), скелетон під `holdTimeLoading` (як :26-27); рядок Discount (:58-69) для exclusive читає `summaryDiscount`; для 1-hour рядка нема. Store spec: `setHoldTime(666)` → `holdTimeLoading` true → `priceFilter.hold_time 666` → `getLeadPrice` викликаний; швидке 1 → 666 → 1: `switchMap` (store:490) скасовує проміжний запит, `leadPrices` з останньої відповіді; помилка `/leads/price` → `leadPrices` null, `unlimitedHoldPriceLabel` null (не «+$0»), `totalPrice` = `leadPrice` (:358), `nextStep` далі можливий (існуюча поведінка).
#### AC12 — A: Cancel order і Go back
20. `lead-checkout-hold-choice.component.{html,ts}` — «Cancel order» (`data-testid="checkout-hold-cancel"`) → `datalayer.checkoutCancelOrderClick()` + `closeModal.emit()`; `previousStep()` (store:866-877) не чіпає `selectedHoldTime` — повернення показує вибір (`option.selected`); компонент перемонтовується під `@switch` → `ngOnInit` → `checkout_lead_hold_step_view` удруге (Decisions).
#### AC13 — B: одразу Payment, степер схований
21. `lead-checkout.component.html:40-42` — `@if (!store.isStepperHidden()) { <div class="lead-checkout__steps"><app-lead-checkout-steps /></div> }`; store spec: `applyCheckoutVariant('B')` → `activeStep === 'payment'`, `sortedCurrentLeadSteps` = [payment], `isFirstStep` true. Для PB-195-користувача степер лишається (один крок «1 Payment», без лічильника — як сьогодні).
#### AC14 — B: блок Add unlimited hold
22. `lead-checkout-unlimited-toggle.component.{ts,html,scss}` — `<label>` з `<input type="checkbox" data-testid="checkout-unlimited-toggle" [checked]="store.isUnlimitedHoldSelected()" (click)="onToggle($event)">`, «Add unlimited hold», бейдж «Recommended», ціна з `store.unlimitedHoldPriceLabel()` праворуч (скелетон під `holdTimeLoading`/null), підказка з `store.unlimitedToggleHint()` (premium — AC14 дослівно, не-premium — `HOLD_TIME[0].description`; один текст на desktop і mobile — Decisions); токени design.md:39-42; `[attr.inert]` під `store.isPaymentProcessing()`. Рендер у `lead-checkout.component.html` під `@case ('payment')` ПЕРЕД `<app-lead-checkout-payment>` під `@if (store.isUnlimitedToggleShown())`.
#### AC15 — B: за замовчуванням 666, перемикання перераховує
23. `lead-checkout-unlimited-toggle.component.ts` — `onToggle`: ціль = `checked ? 666 : 1`; гейт купона (step 7); `store.setHoldTime(holdTime)` → `getLeadPrice`; `datalayer.checkoutExclusiveToggle(checked, store.unlimitedHoldDelta() ?? 0)`; store spec: B → `selectedHoldTime` 666 і `priceFilter.hold_time` 666 до першого запиту ціни; tick/untick/tick без очікування → три `getLeadPrice`, лише остання відповідь (666) у `leadPrices`; breakdown (`take_from`) і `walletAmount` (google-pay.component.ts:42) читають `totalPrice`/`leadPrices` — unit на `totalPrice` після `setHoldTime`.
#### AC16 — B: Pay вимкнений під час перерахунку
24. Коду нема (payment.component.ts:109-123 уже гейтить на `holdTimeLoading`; `isWalletBusy` :101-103) — лише e2e-ряд у B.
#### AC17 — B: Cancel order
25. `lead-checkout-header.component.{html,ts,scss}` — мобільна кнопка на payment-кроці: `isFirstStep()` → «✕ Cancel» (pill design.md:23, іконка `close`), інакше «← Back» як є (:13-36); та сама кнопка-pill на кроці hold-choice (A, mobile) замість голого ✕ — Decisions. Desktop: payment.html:72-80 уже рендерить «Cancel order» на першому кроці — лише e2e-ряд.
#### AC18 — B: платіжний блок як є
26. Коду нема — e2e-ряд у FLOW-15: після untick оплата збереженою карткою → `interceptLeadPurchase` body `hold_total_time: 1`, «Pay $N» = `sale_price`.
#### AC19 — Купон із lead_hold_time
27. Обидва компоненти: `if (store.coupon() && !store.isCouponValidForHoldTime(value)) { event.preventDefault(); dialogService.showSure(holdCouponWarningText(code, label)) → confirmed ? store.setHoldTimeAndClearCoupon(holdTime) : нічого }` (патерн select-hold.ts:41-47, :63-77); `preventDefault` лишає radio/checkbox у попередньому стані.
#### AC20 — Купони в обох варіантах
28. Коду нема (`checkAndApplyCoupon`, `getCouponByCode` без змін); у A без вибору `holdTotalTime` = `undefined` (coupon.feature.ts:150, 206 — `?.toString()` від null) — Decisions; обмежений URL-купон у B (`[48]` або `[1]`): BE 403 (coupons.js:957-965, контракт рядок 4) → `couponError` = текст BE як є (coupon.feature.ts:177-179), купон не застосовано, купівля йде далі без купона — Decisions; у A до вибору такий купон приймається (hold не надсилається), `/leads/price?hold_time=1` ігнорує його (leadPrice.js:234) → код у summary, рядка Discount нема (`summaryDiscount` 0), перший клік по будь-якій картці → діалог AC19 — Decisions; Coupon Club: `leadPrices = res` (store:507-508), `unlimitedHoldDelta` з пласкої ціни → `unlimitedHoldPriceLabel` «Included» при 0; store spec пінить усе це.
#### AC21 — Не-unlimited опція: hold_time = 1 і підпис за premium
29. `holdChoiceOptions` (step 3): обидва підписи мають `holdTimeValue: 1`, клік по першій картці → `setHoldTime(1)` → `/leads/price?hold_time=1` (наша частина, ★ e2e FLOW-08); `isPremium()` → «1-hour hold» + bullets; не-premium → «No hold» + `description` HOLD_TIME[0] (user, research.md:49); store spec на обидві гілки.
#### AC22 — Exposure при відкритті
30. `growthbook.service.spec.ts` — `getFeatureValue(FLAG)` викликається рівно раз після готовності на один `resolve`; `lead-checkout.store.spec.ts` — `resolveCheckoutExclusiveVariant` викликаний рівно раз на `onInit` для eligible; два відкриття = два резолви (dedup `trackingCallback` на той самий арм робить SDK — не в репо, доводиться e2e: один `ab-test-id` у `dataLayer` на два відкриття в одній сесії).
#### AC23 — Нові значення hold_type / product_name
31. `lead-checkout-datalayer.service.spec.ts` — `cartLeadHoldOptionClick(666)` → `hold_type: 'exclusive_hold'`, `(1)` → `'no_hold'`; store spec — `trackPurchase` `product_name` з тієї ж мапи, sale → `'lead'`; мапа не має ключа 48; `trackPurchaseAttempt(true)` → `hold_total_time: null`, `(false)` в A до вибору → `"1"`.
#### AC24 — A: події кроку
32. `lead-checkout-hold-choice.component.ts` — `ngOnInit` → `datalayer.checkoutLeadHoldStepView()` (на кожен показ, і після Back); клік по НЕобраній картці (після гейта купона) → `cartLeadHoldOptionClick`; клік по обраній → нічого; component spec на все три.
#### AC25 — B: checkout_exclusive_toggle
33. `lead-checkout-datalayer.service.spec.ts` — payload `{event_name: 'checkout_exclusive_toggle', checked, price_delta}`; toggle component spec — подія на кожен tick/untick, НЕ на скасований діалог (стан не змінився).
#### AC26 — purchase з checkout_variant
34. `lead-checkout-datalayer.service.spec.ts` + store spec — `checkout_variant` ∈ {A, B, fallback}, `null` для не-eligible; `hold_total_time`: з `order.hold_total_time` (0 для не-premium з холдом 1 — BE orders.js:2384/2391; шейп відповіді замовлення з цим полем не доведено, тому обидві гілки `??` у spec), інакше `selectedHoldTime`.
#### AC27 — Видалення старого кроку
35. Step 6 + step 3 (гостьовий синтез) + grep-перевірка: `rg -n "holdTimeValue: 48|48-hour hold|app-lead-checkout-select-hold|lead-checkout-select-hold\.component|lead-checkout-select-hold/|hold_time_48h_price" src/app/shared/components/lead-checkout` → 0 збігів (`popup_name 'leadfeed-lead-checkout-select-hold-time'` у analytics.feature.ts:134, :188 патерном не ловиться — значення аналітики, лишається; `leads.model.ts:313`/`leads.service.ts:336` поза текою — поля відповіді BE лишаються, ticket.md:205); store spec: payload `hold_total_time` ∈ {1, 666} для A, B, fallback і PB-195, повторне відкриття — свіжий store; `lead-checkout-steps.component.spec.ts` без змін (фікстура `'lead-hold'` — слаг живий).
#### AC28 — Гість, buy-out, PB-195 без змін
36. Коду нема понад step 3 (sale: `null`/1 замість `isDefault` 48) — ★ існуючий `UI-GUESTBUY-FLOW-01`; unit-ряди зі steps 10–11 + sale-ряд ціни/аналітики.
#### AC29 — Mobile
37. scss обох компонентів (брейкпоінт — Amendments D6): `@media (max-width: 768px)` (межа тікета ticket.md:181, не 767 з figma.md — Decisions) — картки `column`, sticky-низ з Total + CTA (патерн `lead-checkout-payment__actions--sticky`, payment.html:53-61; токени design.md:36); B: бейдж над назвою, ціна в рядку з назвою (design.md:41); жодних фіксованих ширин > 100%; e2e на 390, 360, 768 (стовпчик) і 769 (ряд).
#### AC30 — Кошик: дві опції
38. `cart-options.constants.ts:14-18` — `[{value: 1, label: '1 Hour', priceKey: 'hold_1h_price'}, {value: 666, label: 'Unlimited hold', recommended: true, priceKey: 'hold_exclusive_price'}]`; коментар :10-13 оновити; `leads-cart-item-options.component.spec.ts` — два radio, «Recommended» біля Unlimited.
#### AC31 — Кошик: авто-перемикання 48 → 666
39. `cart.helpers.ts` — `isLegacyHoldLine(item)` = `status === 'active' && lead_status_snapshot === 'exclusive' && hold_total_time === 48` (0 не ловимо: так BE зберігає не-premium «1 Hour», cart-pricing.util.ts:283-303 — авто-перемикання на платний 666 підняло б ціну без вибору користувача); `cart.store.ts` — метод `normalizeLegacyHolds()`: після `loadCart` success (:116) — для кожної `isLegacyHoldLine` не в `holdSwitchingIds`: (а) без `coupon_locked_by_hold` → `setItemOptions({cartItemId, hold_total_time: 666})` (with-cart-options.feature.ts:36-127: оптимістичний патч, lock, PATCH, candidates refetch); (б) `coupon_locked_by_hold` і `applied_coupon_source === 'manual'` → `releaseLegacyHold` (step 40); (в) `coupon_locked_by_hold` і `applied_coupon_source` ∈ {`cclub_personal`, `cclub_global`} → пропустити (BE відхиляє і зняття, і PATCH — Decisions), лінія лишається з існуючим `lockNote` (options.component.ts:83-104) і блокує checkout (AC32); ідемпотентність: `holdSwitchingIds` ставиться ДО виклику, повторний `loadCart` під час польоту лінію пропускає, після помилки повторного авто-PATCH нема (retry — клік користувача або наступний `loadCart`), `isApplyingCode` — відкласти до завершення (feature :44-46 інакше поверне `EMPTY`); кілька ліній → по одному PATCH на кожну (`mergeMap`); після `add` success (:131-136) `store.cart()` зазвичай `null` (фід), тому для незаблокованої лінії прямий `cartService.updateItemOptions(res.item._id, {hold_total_time: 666}, company)` → `minicartStore.setSummary` і `toastStore.show` з ВІДПОВІДІ PATCH (ціна вже без 48h-надбавки); для прибитої ручним купоном — той самий ланцюжок step 40 без `loadCart` у кінці (тост і minicart з останньої відповіді); помилка прямого PATCH → тост з `res.item` і тиша (сторінка /cart перемкне знову). `normalizeLegacyHolds` НЕ запускається після відповіді `setItemOptions` користувача — не-premium «1 Hour», який BE зберігає як 0, не відскакує одразу (Risks).
40. `cart.store.ts` — rxMethod `releaseLegacyHold({cartItemId, code})` (лише для `applied_coupon_source === 'manual'`): `lockItem` + `holdSwitchingIds` → `cartService.selectLineCoupon(id, null, company)` (PUT `items/:id/coupon {code: null}`; BE `clearItemCouponSelection` cart-coupon.service.ts:1339-1371: `clearCouponFields` знімає `coupon_locked_by_hold` (cart-coupon.util.ts:116-132) і ставить `auto_apply_suppressed: true` :1367-1369, без reclaim) → `concatMap` → `cartService.updateItemOptions(id, {hold_total_time: 666}, company)` (гейт cart.service.ts:1437-1444 уже не спрацьовує) → `concatMap` → `cartService.selectLineCoupon(id, code, company)` (BE перевіряє код для 666: `applied: true` → купон знову на лінії, для hold-обмеженого — знову `coupon_locked_by_hold`, тепер на 666 (cart-coupon.util.ts:53-65); `applied: false` → лінія без купона, код лишається кандидатом з причиною — snackBar НЕ показуємо, це не клік користувача) → `loadCart()` (свіжі кандидати, summary) → `unlockItem`, `holdSwitchingIds` −1; помилка на будь-якому кроці → `showCartError` (with-cart-coupons.feature.ts:173 текст), `unlockItem`, стан лінії = те, що встиг зберегти BE; наступний `loadCart` продовжує з нього (купон знято, 48 лишилось → гілка (а)). Без подій `cart_coupon_apply_click` / `cart_lead_hold_option_click` (авто-дія, як AC34). `cart.store.spec.ts`: порядок трьох викликів і їхні payload-и; `FIRST90` (`[0,1,48,666]`) повертається на лінію з 666; `personal123` (`[48]`) — не повертається, тосту нема; помилка PATCH після зняття купона → лінія 48 без купона, `isCheckoutBlockedByHold` true.
#### AC32 — Кошик: скелетон і блокування checkout
41. `cart.store.ts` — стан `holdSwitchingIds: string[]` (inc/dec навколо кожного авто-PATCH і ланцюжка step 40), computed `isCheckoutBlockedByHold = holdSwitchingIds.length > 0 || items().some(isSwitchableLegacyHold)`, де `isSwitchableLegacyHold(item)` (`cart.helpers.ts`) = `isLegacyHoldLine(item) && !(item.coupon_locked_by_hold && ['cclub_personal', 'cclub_global'].includes(item.applied_coupon_source))` — CClub-прибита 48-лінія checkout не блокує (user, plan gate); `leads-cart-summary.component.html:76` — `[disabled]="store.isCheckingOut() || !store.count() || store.isCheckoutBlockedByHold()"`, `data-testid="cart-checkout-button"`; `with-cart-balance.feature.ts` — `checkout()` (:195-199) не переходить на payment, `submitPayment` (:207-213) і `submitWalletPayment` повертають `EMPTY`, поки `isCheckoutBlockedByHold()` — чому: webview кличе `store.checkout()` сам (leads-cart.component.ts:124-130), минаючи кнопку; webview-ефект читає `isCheckoutBlockedByHold()` tracked — коли блокування впало, переходить на payment сам; `leads-cart-item.component.html:31-43` — `@if (locked()) { <span class="skeleton cart-price"> } @else { ціна }` з `min-height` рядка = висоті `.lead-price__price_ab` (парність станів, component-patterns.md); summary spec: вимкнена, поки є 48; cart.store spec: `checkout()`/`submitPayment` під блокуванням — no-op.
#### AC33 — Кошик: невдале перемикання
42. Коду в feature нема (помилка → `dialogService.showError`, revert на 48, with-cart-options.feature.ts:84-98; у ланцюжку step 40 — `showCartError`) → `isCheckoutBlockedByHold` лишається true; радіо без вибору (48 не в `HOLD_OPTIONS`) — клік користувача на 1 Hour / Unlimited = retry через `select()`; успіх → розблоковано; у webview items-крок схований (`showItems` :69) — retry лише наступним `loadCart` (перезавантаження екрана нативним застосунком), Decisions.
#### AC34 — Minicart / summary / thank-you, HOLD_TYPE_BY_VALUE, без події
43. `cart-datalayer.service.spec.ts` — новий тест: `HOLD_TYPE_BY_VALUE[48] === '48h_hold'` у `purchase` products; `leads-cart-item-options.component.spec.ts` — зміна `item.hold_total_time` ззовні (без `select()`) не викликає `holdOptionClick` (ефект :41-63 потребує `pendingHold`). Minicart (`leads-minicart.component.html`), summary, thank-you не мають підписів холду (grep «hold» — лише коментарі) — коду нема; ★ — e2e `UI-CART-UPDATE-06`: після перемикання жодного тексту «48» у рядку, minicart і summary, `dataLayer` без `cart_lead_hold_option_click`.
#### e2e
44. e2e-воркtree: `data/ab-features.ts` — `checkoutExclusiveVariant` (`name: 'checkout_exclusive_variant'`, `variantA: [1, 0]`, `variantB: [0, 1]`) для `pageWithAB` (fixtures.ts:101-120, перезаписує `rules[0].weights` — правило Experiment, settled); `pages/lead-feed/lead-checkout.dialog.ts` — `holdStepLocator` → `app-lead-checkout-hold-choice`, `holdOption(value)` за `getByTestId`, `continueToPaymentButton`, `unlimitedToggle`, `cancelOrderButton`, `stepCounter` (`.lead-checkout-steps__counter`); `proceedToPayment()` (:78-88): якщо видно крок холду — обрати 1-hour і натиснути «Continue to payment», інакше (B) — чекати payment; FLOW-07: `page.route` на `cdn.growthbook.io/api/features/sdk*` ЧЕКАЄ 7 с і лише тоді `fulfill` (abort не доходить до таймера — `finally` :150-159 ставить `definitionsLoaded` одразу); окремий кейс з `abort` = «порожні дефініції»; FLOW-16: viewport 390×844, 360×740, 768×1024 (стовпчик), 769×1024 (ряд); FLOW-12: breakdown і «Pay $N» після кожного перемикання + швидке tick/untick/tick; FLOW-15: другий кейс — untick → оплата збереженою карткою → body `hold_total_time: 1`; FLOW-06: друге відкриття в тій самій сесії → один `ab-test-id`; FLOW-11: «Step 2 of 2» на Payment і два `checkout_lead_hold_step_view` після Back; новий `pages/cart/leads-cart.page.ts` (рядки, опції холду, кнопка checkout, промо-пікер); `UI-CART-UPDATE-09`: лінія, прибита ручним купоном до 48 — `page.route` на GET `/cart` віддає лінію `{hold_total_time: 48, coupon_locked_by_hold: true, applied_coupon_source: 'manual', coupon_code: 'FIRST90'}`, далі справжні PUT/PATCH/PUT і `loadCart` → очікувана послідовність запитів, radio Unlimited, купон на лінії; другий кейс — `coupon_code: 'personal123'`, третій PUT повертає `applied: false` → лінія без купона, без тосту; спеки `UI-LEADFEED-FLOW-06…` і `UI-CART-UPDATE-…` за Spec map; `Documentation/subsystems/` карта checkout/cart реконсильована в тому ж коміті.

### Decisions
- Прапор читається ЛІНИВО при відкритті checkout (`resolveCheckoutExclusiveVariant`), а не в `loadAllFeatureFlags` як `buyoutCheckout` — чому: AC22 («exposure при відкритті для eligible») і AC4 («не рахуються як exposed») несумісні з bulk-обчисленням (growthbook.service.ts:233-236, spec :185-210 забороняє саме це); сигнал усе одно живе в `GrowthBookService` у формі `buyoutCheckout` (AC1 по суті). Settled на plan-гейті (research.md:54); правило в GrowthBook — Experiment, `hashAttribute id`, 50/50, default false (`gb.sh show`), тож `trackingCallback` стріляє і арм sticky за `id`.
- Варіант резолвиться ДО першого `/leads/price` (скелетон `isInitialLoading` закриває очікування ≤ 5 с), а не паралельно — чому: інакше B робив би два запити ціни (1, потім 666) і міг показати ціну A на мить · альтернатива: один зайвий запит і миготіння суми.
- Кожне відкриття checkout резолвить прапор заново (store надається компонентом, `lead-checkout.component.ts:57`): два відкриття = два `getFeatureValue`, той самий арм (sticky bucketing cookie :112-115); `trackingCallback` на повторний той самий арм у межах сторінки дедуплікує SDK (не в репо — доводиться e2e FLOW-06: один `ab-test-id` на два відкриття) · альтернатива (кешувати в сигналі й не резолвити вдруге) приховала б зміну прапора між відкриттями.
- Пізня готовність GrowthBook після 5 с ігнорується: `take(1)` на `race`, сигнал лишається `'fallback'`, повторного рендеру A → B нема — чому: перемикання варіанта під відкритим діалогом зламало б крок і ціну.
- Зміна статусу ліда під відкритим checkout (exclusive → sold/sale через realtime чи інший покупець) варіант не перемикає — store читає статус раз на init (store:238-240); оплата тоді падає на BE і йде існуючим error-шляхом (FLOW-03/04). Без змін.
- Не-exclusive checkout (sale/active) без `isDefault` отримує `selectedHoldTime: null`, `priceFilter.hold_time: 1` — свідома зміна: сьогодні sale шле `/leads/price?hold_time=48`, `purchase.product_name '48_hours_hold'` (analytics.feature.ts:201-202) і purchase-attempts `"48"` (:121); після — `hold_time=1`, `product_name 'lead'` (fallback :202), attempts `"1"`; payment payload sale і далі без `hold_total_time` · альтернатива (лишити 48 для sale) суперечить AC27 «нічого не шле 48».
- Повторний клік по вже обраній картці A — no-op (як select-hold.ts:36-39): без зайвого `/leads/price` і без повторного `cart_lead_hold_option_click`.
- `checkout_lead_hold_step_view` стріляє на кожен показ кроку, зокрема після «Go back» (компонент перемонтовується під `@switch`) — це подія «крок показано», не «checkout відкрито»; `payment_popup_view` як є.
- Після рефетчу `selectedHoldTime` лишається `null`, не `undefined` (`?? null` у store:519-521) — щоб «нічого не обрано» мало один тип у всіх computed і spec-ах.
- A — новий компонент `lead-checkout-hold-choice`, старий `lead-checkout-select-hold` видалений (AC27), scss переїжджає до buy-out як є — чому: buy-out рендерить ті самі `lead-checkout-select__*` класи · перейменування BEM-блоку — окремий рефакторинг.
- B-тогл — окремий презентаційний компонент НАД `<app-lead-checkout-payment>` у `lead-checkout.component.html`, не всередині payment — чому: AC18 лишає платіжний компонент як є; чекбокс — нативний `<input type="checkbox">` з привʼязкою до store, як buyout у кошику (`leads-cart-item-options.html:33-43`), а не reactive form (один тогл без валідації — forms-data.md не вимагає форми).
- `$X` = `unlimitedHoldDelta` з ПОТОЧНОЇ відповіді `/leads/price` (`hold_time_exclusive_price − sale_price`, ticket.md:72); `holdTimePriceDiff` (від `originalPrices`) більше не використовується у summary checkout — чому: з купоном різниця має бути після знижки · order-complete-summary рахує своє (не змінюється).
- Одна мітка `unlimitedHoldPriceLabel` на картці A, тоглі B і в summary: `null` → скелетон (ціни ще нема або запит впав), `> 0` → `+$X`, `0` → «Included» для Coupon Club / «Free» інакше (гілки з order-summary.html:29-35; 0 буває при `lead_min_price`, BE leadPrice.js:256-262) — чому: «+$0» на картці поруч із «Included» у summary — суперечність.
- Рядки summary мають сходитися з Total: рядок ліда = `originalPrice` (store:529), Unlimited = дельта ПІСЛЯ купона, тож Discount для exclusive = `originalPrices.sale_price − leadPrices.sale_price` (`summaryDiscount`); приклад −10 %, sale 100 / excl 150: $100 + $45 − $10 = $135 = Total (зі старим `discountValue` 15 вийшло б 130). `discountValue` (справжня знижка на обраний холд, без 48-гілки) лишається для `coupon_value` у purchase (datalayer:189) — аналітика не змінюється · альтернатива (Discount = `discountValue`) ламає арифметику summary.
- Помилка `/leads/price` — існуюча поведінка без змін: `leadPrices` null (store:536), `totalPrice` = `leadPrice` (:358), окремої помилки на екрані нема, Continue можливий; нове лише те, що картка Unlimited і тогл показують скелетон, а не «+$0».
- У A без вибору купон застосовується БЕЗ `hold_total_time` (`selectedHoldTime` null → `undefined`, coupon.feature.ts:150) — BE тоді не перевіряє холд (coupons.js:957 `req.query?.hold_total_time &&`), а конфлікт спливає діалогом при виборі опції (AC19) · альтернатива (слати 1) відхиляла б купони «лише для Unlimited» ще до вибору.
- Обмежений URL-купон (`[48]` / `[1]`) у B: FE показує текст 403 від BE як є (coupon.feature.ts:177-179 — «…hold time of 48 Hours.»), купон не застосовано, купівля без купона можлива — чому: текст — BE-контракт (рядок 4), а після релізу такі купони й так непридатні; FE його не переписує. У A до вибору той самий купон «застосовано» без знижки (BE ігнорує його при `hold_time=1`, leadPrice.js:234) — рядка Discount нема (`summaryDiscount` 0), перший клік по картці відкриває діалог AC19. Поведінка до тікета, лише задокументована й запінена.
- «Cancel order» у B (AC17), а не «Go back» з макета — settled на plan-гейті (research.md:54); ticket.md:142 називає «Go back» design slip, design.md:10 підтверджує пріоритет AC.
- Мобільний хедер: pill «✕ Cancel» (design.md:23) на кроці hold-choice та на payment-кроці B (перший крок); «← Back» лишається, коли є попередній крок — чому: у B «Back» вів би в нікуди (header.ts:57-61 уже робить cancel на першому кроці, але підпис «Back» бреше) · альтернатива: лишити ✕ + «Back» і провалити візуальну звірку з фреймами.
- Межа mobile — `max-width: 768px` за ticket.md:181 («≤ 768px»), не 767 з ladder figma.md — тікет конкретніший; e2e пінить обидва боки (768 стовпчик, 769 ряд).
- Підказка B одна на desktop і mobile (design.md:42 має коротшу мобільну версію; AC має пріоритет); текст за premium — рішення Іллі на гейті (research.md:54): premium — AC14 дослівно, не-premium — `HOLD_TIME[0].description` замість «free 1-hour hold», бо BE скидає холд 1 → 0 для не-premium (orders.js:2351-2357).
- `checkout_exclusive_toggle` не шлеться, коли діалог купона скасовано (стан чекбокса не змінився, AC25 «на кожен tick/untick»).
- `checkout_variant` у purchase: `'A' | 'B' | 'fallback'` для eligible, `null` для гостей / sale / PB-195 (поле є, значення відсутнє) — AC26 описує лише учасників тесту.
- `hold_total_time` у purchase — спочатку з відповіді BE (`order.hold_total_time`), потім з `selectedHoldTime`: для не-premium з холдом 1 BE скидає холд (orders.js:2351-2357 → 0 у :2384/:2391), і подія має писати 0, а не 1; `hold_type` для обох — `no_hold`. Чи повертає `/orders` це поле — не доведено (шейп відповіді не знайдено), тому spec пінить обидві гілки.
- Перша `purchase-attempt` — `hold_total_time: null` (існуюче `isFirstLoad`, analytics.feature.ts:121); наступні в A до вибору — `"1"` (те, що шле `/leads/price`); у B — `"666"`.
- Кошик: авто-перемикання йде зі store (`normalizeLegacyHolds`), не через `LeadsCartItemOptionsComponent.select()` — так `pendingHold` не ставиться і `cart_lead_hold_option_click` не стріляє (AC34) без нового прапорця.
- Рівно один PATCH на лінію: `holdSwitchingIds` ставиться до виклику, повторний `loadCart` у польоті лінію пропускає, невдалий PATCH авто-retry не отримує (цикл неможливий), `isApplyingCode` — відкласти, а не пропустити; інша вкладка / realtime-оновлення кошика у FE не спостерігаються (realtime-каналу кошика в коді нема — не доведено інакше), наступний `loadCart` перемкне, що лишилося.
- Після add-to-cart на фіді PATCH 666 іде напряму через `CartService` (store.cart() null → `setItemOptions` повернув би `EMPTY`, with-cart-options.feature.ts:44-46); тост і minicart беруть суму з відповіді PATCH — чому: AC31 «одразу», користувач не бачить ціну з 48h-надбавкою навіть у тості.
- Лінія, прибита РУЧНИМ купоном до 48 (`coupon_locked_by_hold`, `applied_coupon_source 'manual'`): FE знімає купон → ставить 666 → повертає купон (user, research.md:52) одним ланцюжком `releaseLegacyHold` через `CartService` напряму, а не через rxMethod-и `selectLineCoupon` / `setItemOptions` — чому: ті показують snackBar на неприйнятний код (with-cart-coupons.feature.ts:142-149) і шлють `cart_coupon_apply_click` (:152-168), а тут дія авто; BE-шлях доведено: PUT `coupon {code:null}` → `clearCouponFields` знімає lock (cart-coupon.util.ts:116-132) + `auto_apply_suppressed: true` (cart-coupon.service.ts:1367-1369), PATCH 666 проходить гейт (cart.service.ts:1437-1444), повторний PUT з кодом валідується для 666. `auto_apply_suppressed: true` після зняття означає, що CClub-авто-купон на цю лінію більше не сяде (cart-coupon-cclub.service.ts:200-206) — лінія залишається «ручною», як і була. На dev: `FIRST90` / `loyal75` / `GET90` (`lead_hold_time [0,1,48,666]`) повертаються на лінію з 666 і знову пінять холд (тепер 666); `personal123` (`[48]`) не повертається — лінія без купона, код лишається кандидатом.
- Лінія, прибита CClub-купоном до 48 (`applied_coupon_source` `cclub_personal` / `cclub_global`): FE шляху НЕМА — BE-ліміт, названо точно: (1) PUT `coupon {code:null}` → `clearItemCouponSelection` кидає 400 `CCLUB_NOT_REMOVABLE_MESSAGE` ДО будь-якого запису (cart-coupon.service.ts:1361-1364); (2) cart-wide DELETE купона для CClub-коду повертає `removedCount 0` + `not_removable` (:1736-1738); (3) PATCH холду на `coupon_locked_by_hold` лінії → 400 «This coupon only applies to leads with a hold time of 48.» (cart.service.ts:1437-1444); (4) CClub auto-apply пінить ПОТОЧНИЙ холд лінії для будь-якого купона з непорожнім `lead_hold_time` на exclusive (cart-coupon-cclub.service.ts:436-444 → cart-coupon.util.ts:53-65), а `add` зберігає 48 (cart.service.ts:990-991); `reArmAutoApply` (:1746-1764) — внутрішній BE, FE його не кличе. Єдині дії користувача — замінити купон іншим кандидатом (лінія «replaceable») або видалити лід. Тому за рішенням Іллі (user, plan gate 2026-10-27: «якщо лід відкривається з 48 годин — так і залишаємо; якщо в юзера немає 48 — усе як у задачі») `normalizeLegacyHolds` таку лінію пропускає, і вона лишається на 48 год: холд показується існуючим `lockNote` («48 Hours»), радіо холду вимкнені, checkout НЕ блокується (`isCheckoutBlockedByHold` її не рахує), замовлення йде з `hold_total_time: 48`, яке BE і далі приймає й ціноутворює (`hold_time_48h_*` лишаються, Why no BE). Це свідомий відступ від AC31 / AC34 («never sees 48h») лише для CClub-прибитих ліній.
- Повторне застосування купона у `releaseLegacyHold` не шле `cart_coupon_apply_click`, авто-PATCH не шле `cart_lead_hold_option_click` — обидві події для кліків користувача (AC34, ticket.md:193).
- Блокування checkout на 48 живе в store (`checkout()`, `submitPayment`, `submitWalletPayment`), а не лише на кнопці — чому: webview кличе `store.checkout()` сам (leads-cart.component.ts:124-130) і не має кнопки; у webview після невдалого перемикання retry — лише наступним `loadCart` (items-крок схований, :69), діалог помилки той самий.
- Скелетон ціни в рядку кошика — під існуючим `locked()` (будь-яка in-flight мутація рядка) — чому: ціна в цей момент перераховується у всіх таких випадках; окремого прапорця «саме hold-switch» рядок не потребує.
- Не-premium «1 Hour» у кошику BE зберігає як 0 (cart-pricing.util.ts:283-303 через cart.service.ts:1450-1456) — поведінка до тікета (на dev 10 ліній з 0); ці лінії FE не чіпає.
- `★ unit (no e2e)` для AC2, AC3, AC23: не-виклик прапора (AC2/AC3) — негатив, який браузер довів би лише «нічого не сталося» (повільне завантаження пройшло б його вакуумно); AC23 — чиста мапа значень, а e2e під AC26 читає ту саму подію як свідчення. AC34 доводиться e2e (відсутність «48» і події в `dataLayer` — спостережувані), `HOLD_TYPE_BY_VALUE[48]` — unit під ним.
- Купони `[48]` на проді агентам недоступні — дія людини поза планом; адмін-редактор купонів не чіпаємо (user, research.md:53).

### Amendments
- 2026-10-27 · дизайн-звірка через pencil MCP (`checkout.pen`, вузли S0Uc0W · kken8 · xoeBE · S5Cdq · hufxU; точний CSS — `work/ISTL-7911/design/{A,B}-{desktop,mobile}.html`, PNG — `design/png/`). Посилання `design.md:NN` у кроках нижче зсунуті на рядок — зв'язують значення D1–D8, не номери рядків.
  - **D1 → крок 15:** `:host` hold-choice — `display:flex; flex-direction:column; gap:24px; padding-top:24px` (≤991 — 20px); heading gap 4; заголовок 20/28 500 #0a0d14; підзаголовок 16/24 400 ls −0.176px #525866; опції → помилка 16px (обгортка опцій+помилки gap 16).
  - **D2 → крок 16:** бейдж Recommended — bg #0d121d, radius 4, h 20, padding 0 8, Inter 12/12 600 #fcfcfc, `top:-10px; right:24px` (НЕ left, НЕ #cc0000); пункти `align-items:center`, іконка 16: ✓ #1f9d55, ✕ #a3a8b3 (колір задати явно — `currentColor` бере колір тексту); картка padding 20 / selected 19.5 + border 1.5 #cc0000 bg #fff5f5 — як є.
  - **D3 → кроки 18/20:** кнопки hold-кроку h 50, radius 8, padding 9px 24px, 14/22 600, `space-between`, gap 24 — модифікатором у scss компонента, спільний `.lead-checkout-button` (styles.scss:3713, 8px/160%) не чіпати.
  - **D4 → крок 22 (тогл B, hufxU):** row, `align-items:flex-start`, gap 12, padding 16, bg #f7f8fa, border 1px #e2e4e9, radius 8; чекбокс 20×20 radius 4 bg #cc0000 + lucide `check` 14 #fff (unchecked: bg #fff, border 1.5 #cdd0d5); текст flex 1, gap 4; title-row gap 8 center: «Add unlimited hold» 16/19 500 #2a2b36 + бейдж D2 inline (static, не absolute); опис 14/20 400 #525866; ціна — третій елемент праворуч, 16/19 600 #2a2b36. ≤991: бейдж окремим рядком над назвою, назва (flex 1) + ціна в одному рядку, далі опис. Місце — `lead-checkout.component.html` `@case ('payment')` перед `<app-lead-checkout-payment>` (усередині білої картки, html:39); `display:block`, без власного margin — 24 до заголовка дає `.lead-checkout-payment{padding-top:24px}`; працює лише разом з кроком 21 (степер схований у B).
  - **D5 → крок 25:** мобільний топбар h 60, padding 8 16; pill «✕ Cancel» — h 40, padding 0 14 0 10, gap 6, bg #f6f8fa, radius 8, lucide `x` 18, 14/20 600 #0a0d14 (замість круглого ✕ 32 на кроці A); на кроці hold-choice смугу «Checkout $X» і дропдаун купона (`header.html:52-100`) не рендерити — у макеті A їх нема, summary стоїть під карткою.
  - **D6 → крок 37:** один брейкпоінт `max-width: 991px` — той, що вже в корені/payment/header (`lead-checkout.component.scss`, payment.scss, header.scss); степер 767 → 991; ≤991 — картки A стовпчиком, кнопки hold-кроку ховаються, sticky-низ A (як `lead-checkout-payment__actions--sticky`): bg #fff, border-top 1 #e2e4e9, shadow 0 −4px 16px rgba(10,13,20,.08), padding 12 16 24, gap 10, Total 14/20 #525866 + сума 18/25 600 #0a0d14, кнопка «Continue to payment» flex 1 h 50; `padding-bottom` контенту для кроку A, як для payment-step (scss:227-229); H1 «Checkout» 24/30 видимий на кроці A (scss:203-206 зараз ховає). Картка ≤991: padding 20px 16px, gap 20; контент padding 20 16 32, gap 16. e2e-ряди 769 → 992 (ряд) / 991 (стовпчик); 390 і 360 лишаються.
  - **D7 → крок 19:** рядок «Unlimited hold» у summary — 14/20 400 + 14/20 600, #0a0d14, ls −0.084, margin-top 12.
  - **D8 → новий крок 44:** H1 desktop ls −0.32px, top 104 (padding-top 100 → 104); кнопки payment gap 16 → 24 (`lead-checkout-payment.component.scss:82`, макет B lcqqx).

### Risks
- Файли, які origin/dev змінив після бази 7853 (`growthbook.service.ts`, `lead-checkout.store.ts`, `lead-checkout-header.component.{html,ts}`, `cart-datalayer.service.ts` (лише spec), `leads-cart-summary.component.html`, `with-cart-balance.feature.ts`) → конфлікти при merge-to-dev; мінімальні точкові правки, `merge-to-dev.sh` вирішує в merge-коміті.
- DB: 403 активних купонів мають `lead_hold_time = [1800000000]` (137 для exclusive): BE відкидає їх для будь-якого холду (coupons.js:957), FE-діалог теж (`includes`) — поведінка до тікета, не чіпаємо. Купонів з 48 у списку (не removed) — 7: видимі й чинні `personal123` (`[48]`, exclusive, без терміну), `FIRST90`, `loyal75`, `GET90` (`[0,1,48,666]`); `exclusive2` (`[48]`, CClub-only) невидимий і прострочений. Після релізу `personal123` у checkout непридатний; у кошику `releaseLegacyHold` його не повертає.
- DB: CClub-прибита 48-лінія ДОСЯЖНА на dev: `personal123` стоїть у персональних CClub-списках (`coupon_clubs.coupons`, 51 посилання / 27 різних купонів; глобальний exclusive-купон `EXCLUSIVE` має `lead_hold_time: []` і не пінить). Учасник із `personal123` у списку додає exclusive → BE пише 48 і авто-застосовує купон із lock → FE не може ні зняти, ні перемкнути (Decisions) → checkout сірий, у `lockNote` «48 Hours» — єдине місце, де 48 ще видно. Прод — невідомо. → Запит до BE (Ілля → Євгеній, своїми словами): «CClub auto-apply на exclusive-лінії має пінити 666 (новий дефолт кошика), а не поточний холд, і/або `PUT items/:id/coupon {code:null}` має знімати CClub-купон, коли лінія прибита до 48 — інакше учасник Coupon Club з hold-обмеженим купоном у персональному списку не зможе оформити замовлення». До того: unit-ряд на пропуск такої лінії + існуючий `lockNote`.
- DB: `cart_items` active exclusive — 26 з `hold_total_time: 48` (1 coupon_locked), 10 з 0, 6 з 1, 2 з 666 → авто-перемикання (лише 48) вдарить по реальних кошиках dev при першому відкритті; нічого не пишемо руками, e2e арранжує свої.
- DB: усі `ilya-*` акаунти premium до 2036 (`premium_end: 2082762000000`), з 1250 покупців dev лише 7 не-premium → не-premium гілка (AC21 «No hold», підказка B) доводиться лише unit; чи premium свіжозареєстрований `autotest+` користувач — не перевірено (ряд e2e під AC21 бере `provideWholeSalerWithCard`; тест читає premium акаунта з профілю й перевіряє відповідний підпис).
- Premium для компанії FE рахує від `company.owner.premium_end` (store:231-236), а BE при оплаті single-lead — від покупця (`User.findById(currentUser._id)`, orders.js:2099-2100 той самий патерн, :2351-2357; чи middleware підміняє `req.user` на власника — не доведено): не-premium член premium-компанії бачить «1-hour hold», а BE скидає холд → поведінка до тікета (сьогодні «1 Hour» так само), копія AC21 її не змінює; у кошику BE бере власника (cart.service.ts:1384-1387) — узгоджено з FE.
- `is_hold_period_hide: true` — 5 користувачів dev, жоден не мій; ставиться при реєстрації під прапором `no-hold-time` (user.service.ts:175-176) → AC3 доводиться unit.
- BE тихо скидає `hold_total_time` 1 → 0 для не-premium (контракт, рядки 2 і 5) — FE цього не бачить; копія не-premium («No hold» у A, підказка B з `HOLD_TIME[0].description`) за рішенням Іллі робить це чесним.
- `LeadCheckoutStepsComponent.ngOnInit` (:43) ставить `activeStep` першим слагом — у B компонент не монтується, тому `applyCheckoutVariant` ставить `activeStep` сам; у A обидва ставлять `'lead-hold'` (ідемпотентно).
- Події-контракт (Google Sheet) не читано: значення `hold_type` беруться з AC23 дослівно; якщо лист очікує `unlimited_hold` (як кошик), це зʼясовується на Review.
- `releaseLegacyHold` — три послідовні запити на лінію (PUT, PATCH, PUT) + `loadCart`: при обриві посередині лінія може лишитися без купона на 48 (далі гілка (а) на наступному `loadCart`) або з 666 без купона (користувач обирає купон у промо-пікері сам) — кожен проміжний стан валідний для BE, циклу нема.

### Уроки
- L-077 → step 16: host `app-icon` у пунктах карток задається один раз (`inline-flex; vertical-align: middle` на `__bullet-icon`), звірка по одному ряду на сімейство макета — desktop-ряд (AC8 manual) і mobile-стовпчик (AC29 manual).
- L-082 → не стосується — з `src/assets` нічого не видаляється; видалений scss — вихідний файл, не бакет-ассет.

### Measurement
measure: n/a — логіка в лінивому діалозі checkout і сторінці /cart; перший завантажувальний шлях не змінюється (`growthbook.service.ts` отримує метод і токен без нових залежностей)

### BDD Scenarios + Spec map

Сценарії і spec map → work/ISTL-7911/scenarios.md

### Open questions (block implementation until answered)
- none

## Brief

**Orientation:** `work/ISTL-7911/research.md` — `digest` (що людина затвердила на Research; AC 1 там застарів — діє ticket.md) · `user-context` (рішення гейтів, зокрема plan gate і correction про холд 0).

**Binding rules:** `rules/angular-conventions.md` · `typescript.md` · `async-signals.md` · `forms-data.md` · `naming-structure.md` · `signal-store.md` (`*.store.ts`) · `component-patterns.md` · `accessibility.md` · `figma.md` · `scss-bem.md` (`*.scss`) · `domain-knowledge.md` (lead-checkout / cart / order) · `e2e-repo.md` (e2e-tests) · `tdd-bdd.md` · `verify-design.md`. Дизайн: `work/ISTL-7911/design.md`.

### Index
Map for ISTL-7911 (paths in the worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911`; the index describes origin/main, and the worktree rows were confirmed by grep):

**Single-lead checkout (hold step, A/B, 48h removal)**
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/shared/components/lead-checkout/lead-checkout-enums/hold-time.ts:13` — `HOLD_TIME` (No hold/1 Hour, 48-hour hold with `isDefault`, Unlimited 666); `IHoldTime` at :1
- `.../lead-checkout/lead-checkout-components/lead-checkout-select-hold/lead-checkout-select-hold.component.ts:17` — the 3-option hold step (`app-lead-checkout-select-hold`), to be removed in single-lead checkout; :37 selection check, :49 `setHoldTime`, :73 `setHoldTimeAndClearCoupon`
- `.../lead-checkout-select-hold/lead-checkout-select-hold.component.html:19,58-59` — radio checked binding, `hold_time_selected_error` display
- `.../lead-checkout-select-hold/lead-checkout-select-hold.component.scss` — styles; reused by `.../lead-checkout-buy-out-lead/lead-checkout-buy-out-lead.component.ts:10` (styleUrl)
- `.../lead-checkout/lead-checkout.component.ts:30,106` — imports the hold step and passes `selectedHoldTime` into the component
- `.../lead-checkout/lead-checkout.component.html:48` — renders `<app-lead-checkout-select-hold>`; the step is the only renderer
- `.../lead-checkout/lead-checkout.store.ts:40` — imports `HOLD_TIME`
- `.../lead-checkout/lead-checkout.store.ts:74,76` — `selectedHoldTime`, `isHoldPeriodHidden` in state type
- `.../lead-checkout/lead-checkout.store.ts:159-165` — initial state (`holdTime`, `selectedHoldTime: null`, `isHoldPeriodHidden: false`, hold error)
- `.../lead-checkout/lead-checkout.store.ts:242-245` — PRDT-372 `isHoldPeriodHidden` (`is_hold_period_hide` user flag, exclusive only)
- `.../lead-checkout/lead-checkout.store.ts:262` — step filter removing `lead-hold` slug when hidden
- `.../lead-checkout/lead-checkout.store.ts:295-321` — default selection: hidden → 666, otherwise `isDefault` (48h); `hold_time` in price filter
- `.../lead-checkout/lead-checkout.store.ts:510-520` — remaps selected hold time from `HOLD_TIME` after a price load
- `.../lead-checkout/lead-checkout.store.ts:838-840` — "Please select one option to continue." error, guard before advancing
- `.../lead-checkout/lead-checkout.store.ts:889` — `_growthBookService.buyoutCheckout()` read (the pattern to copy for `checkout_exclusive_variant`)
- `.../lead-checkout/lead-checkout.store.ts:957-958, 1024-1025` — `hold_total_time` sent in the request payloads (the 48 exclusion point)
- `.../lead-checkout/features/hold-time.feature.ts:41,64,81` — `setHoldTime` / `setHoldTimeAndClearCoupon`, price delta from `selectedHoldTime().price`
- `.../lead-checkout/features/coupon.feature.ts:150,206` — `holdTotalTime` sent with coupon calls (lead_hold_time restriction path)
- `.../lead-checkout/features/analytics.feature.ts:121,134,156,167,188,201` — hold-related analytics (`leadfeed-lead-checkout-select-hold-time`, `hold_total_time`, `holdTimeValue`)
- `.../lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary.component.html:20-23` — summary hold line, hidden when `isHoldPeriodHidden`
- `.../lead-checkout/lead-checkout-components/lead-checkout-coupon-warning/lead-checkout-coupon-warning.component.ts` — restricted-coupon warning dialog (AC 19)
- `.../lead-checkout/lead-checkout.store.ts` (`LeadCheckoutStore`, class) — owner of all the above; `LeadCheckoutPaymentComponent` and `LeadCheckoutOrderSummaryComponent` are its consumers (by index)
- `.../lead-checkout/PRICING_LOGIC.md:54,112` — documents `holdTimePriceDiff = selectedHoldTime.price − leadPrice` (doc only)
- `.../lead-checkout/features/lead-checkout-features.md:195-206` — doc of `setHoldTime` / `setHoldTimeAndClearCoupon`

**Cart (48h hide, auto-switch to 666)**
- `.../src/app/shared/components/shopping-cart/constants/cart-options.constants.ts:14-18` — `HOLD_OPTIONS` (1 / 48 recommended / 666); to show only 1 and 666
- `.../shopping-cart/leads-cart-item-options/leads-cart-item-options.component.ts:15,50,66,118,140` — consumes `HOLD_OPTIONS`; `holdPending` check at :50; `setItemOptions` call at :140
- `.../shopping-cart/leads-cart-item-options/leads-cart-item-options.component.html` — renders the options (index only, not re-read)
- `.../shopping-cart/leads-cart/features/with-cart-options.feature.ts:39-110` — `setItemOptions` flow: `safeHold`, optimistic patch, rollback (the item-options PATCH path for the 48→666 switch)
- `.../shopping-cart/cart-datalayer.service.ts:15,24-29,247,259` — `HOLD_OPTIONS` lookup and `HOLD_TYPE_BY_VALUE` with `48: '48h_hold'` (keep, per AC 34)
- `.../shopping-cart/leads-cart/cart.helpers.ts` — `holdBasePrice` (index row; line not read)
- `.../src/app/core/services/cart.service.ts` — `CartService` (index); no `hold_total_time` hit in this file in the worktree, so the ticket's `cart.service.ts:975` reference was NOT confirmed here (the default-48 lives in the BE cart-service per the ticket)
- `.../src/app/core/interfaces/cart.model.ts:44,233` — `hold_total_time` on cart item / patch types
- `.../src/app/core/services/orders.service.ts:100` — `hold_total_time?: number` on order request type
- `.../src/app/core/services/coupons.service.ts:88` — `hold_total_time` param on coupon calls
- `.../src/app/core/interfaces/purchase-attempts.model.ts:37` — `hold_total_time?: string`

**Feature flag and user flag**
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/core/services/growthbook.service.ts:23` — `GrowthBookService` (root); injects AmplitudeService, CookieService, DeviceService, SessionStorageService, UserStore
- `.../growthbook.service.ts:18` — `FeatureFlags` type (`Record<string, any>`); no `checkout_exclusive_variant` yet
- `.../growthbook.service.ts:63` — `readonly buyoutCheckout = signal<number>(1)` (pattern to follow)
- `.../growthbook.service.ts:199-218` — `loadAllFeatureFlags`; `flags['buyout-checkout'] = getFeatureValue(...)` at :218 (add the new flag here)
- `.../growthbook.service.ts:256` — `this.buyoutCheckout.set(flags['buyout-checkout'])`
- `.../src/app/core/interfaces/user.model.ts:161` — `is_hold_period_hide?: boolean`
- `.../src/app/core/services/user.service.ts:176` — sets `is_hold_period_hide = true`
- Consumers of `GrowthBookService` (index, origin/main): `AppComponent`, `AuthStoreService`, `LeadCheckoutStore`, `SaleStatusABService`, `CouponClubCheckoutComponent`, `LeadsListComponent`, `UpsellsOfferComponent`, `MainComponent` (and others; full list via `claude-db.sh service growthbook`)

**Other places that show or read 48h**
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/pages/my-leads/order-data/order-edit/order-edit.component.html:836-841` — shows hold_total_time when ≤ 48 (order detail, out of scope unless the ticket asks)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/pages/admin/settings/hold-times-settings/hold-times-settings.component.ts` — admin hold-times settings (index row only)

**Open point for the caller:** the flag is boolean in GrowthBook (per the research digest), while AC 1 in ticket.md says 1 = A, 2 = B; the research already flags this mismatch. Index confirms no `checkout_exclusive_variant` symbol exists yet in either origin/main or the worktree.

### Тести поруч
#### Unit
```markdown
# Unit-spec map for ISTL-7911 (read only, worktree paths)

Spec status is from `ls-files`. No `lead-checkout.store.spec.ts`, feature spec, or cart-options spec exists anywhere in the tree.

## lead-checkout-enums/hold-time.ts (`HOLD_TIME`, `IHoldTime`)
- none

## lead-checkout-select-hold (.ts / .html / .scss)
- none. Its scss is reused by `lead-checkout-buy-out-lead`, which also has no spec.

## lead-checkout.component.ts / .html
- none

## lead-checkout.store.ts (`LeadCheckoutStore`)
- none. Consumers' specs fake the store (`useValue`), so store behavior is not exercised by any spec:
  - `.../lead-checkout-header/lead-checkout-header.component.spec.ts:5,26` — `LeadCheckoutStore` provided as `storeFake`
  - `.../lead-checkout-payment/lead-checkout-payment.component.spec.ts:10,31,59` — fake with `holdTimeLoading: signal(false)`
  - `.../lead-checkout-payment/lead-checkout-payment.component.spec.ts:181` — `it('should hold the wallet buttons while the price reloads')`, body not read; the title names the `holdTimeLoading` gate
  - `.../lead-checkout-payment-methods/...spec.ts:108` — `storeFake`
  - `.../lead-checkout-order-summary-pay-with/...spec.ts:25-27` — fake with `holdTimeLoading: signal(false)`
  - `.../lead-checkout-steps/lead-checkout-steps.component.spec.ts:8,26,50-52` — fixture step `'lead-hold'`; `it` at :50 asserts `setup(EXCLUSIVE,'lead-hold')` → `current()` is `'1 Lead hold'`

## features/hold-time.feature.ts, coupon.feature.ts, analytics.feature.ts
- none

## lead-checkout-order-summary (root, breakdown, total, coupon components)
- none. Only `lead-checkout-order-summary-pay-with/...spec.ts` exists (fake at :25-27, see above).

## lead-checkout-coupon-warning component
- none

## shopping-cart/constants/cart-options.constants.ts (`HOLD_OPTIONS`)
- none

## shopping-cart/leads-cart-item-options component (.ts / .html)
- none

## shopping-cart/leads-cart/features/with-cart-options.feature.ts
- none

## shopping-cart/cart-datalayer.service.ts (`HOLD_TYPE_BY_VALUE`, `HOLD_OPTIONS`)
- `src/app/shared/components/shopping-cart/cart-datalayer.service.spec.ts` (describe `CartDatalayerService purchase`, :52)
  - :77 `it('should send the provider level of the first purchased lead…')` → `provider_score` = first purchased lead's `providerLevel`
  - :83 `it('should send each purchased lead its own provider level')` → `products[]` `provider_score` per line
  - :98 `it('should take the event-level level from the first successful lead…')` → event `provider_score` from `firstSuccessLeadId`
  - :112 `it.each([null, undefined])` → `provider_score` key absent when level is null/undefined
  - No hold-type assertions. The `holdsTotal: 0` fixture is at :43 only.
  - Fakes: `CartStore` `{couponEvents, cclubEvents}` (:65-67), `MinicartStore` `{}` (:68), `UserStore` `{user: signal(null)}` (:69), `DatalayerEventsService` `{setEvent}` (:63), `PremiumsService` `{}` (:70), `Router` `{}` (:71); fixture helpers `item()` :12, `thankYou()` :32

## shopping-cart/leads-cart/cart.helpers.ts (`holdBasePrice`)
- none

## src/app/core/services/cart.service.ts
- none (no `cart.service*.spec.ts` in the tree)

## core/interfaces/cart.model.ts (:44, :233)
- none (interface file)

## core/services/orders.service.ts (:100), coupons.service.ts (:88)
- none

## core/interfaces/purchase-attempts.model.ts (:37)
- none (interface file)

## core/services/growthbook.service.ts (`GrowthBookService`, `buyoutCheckout` :63, `loadAllFeatureFlags` :199-218)
- `src/app/core/services/growthbook.service.spec.ts` (describe `GrowthBookService`, :58)
  - :64 `it('should register the renderer before calling init…')` → `setRenderer` before `init`
  - :84 `it('should read cc-landings-new as true once GrowthBook definitions land…')` → `isFeatureEnabled('cc-landings-new')` flips after definitions arrive
  - :126 `it("should keep sessionAttributesApplied false… and a later id-bearing setAttributes() flips it…")`
  - :192 `it('should not evaluate cc-landings-new when loadAllFeatureFlags runs')` → `loadAllFeatureFlags()` evaluates >20 keys and never `cc-landings-new`. This is the sibling method the new flag at :218 touches.
  - :214 `it('should keep sessionAttributesApplied false and log the error exactly once…')` → rejected `setAttributes` leaves the flag false, one `console.error`
  - No test reads `buyoutCheckout` or `flags['buyout-checkout']`.
  - Fakes: real `GrowthBook` SDK class, methods spied on the prototype (:25-27, :67-70, :194-197). Providers at :34-55: `AmplitudeService` `{identify, track}` (:35), `CookieService` (:36), `SessionStorageService` (:37), `DeviceService` (:38-41), `UserStore` `{}` (:52). Types `Mocked<Pick<…>>` at :29-32.

## core/services/user.service.ts (:176) and user.model.ts (:161, `is_hold_period_hide`)
- none. `src/app/core/store/user.store.spec.ts` exists but was not inspected (no hold reference in the grep).

## Living specs citing these spec files (`.claude/specs`)
- None. Greps for `growthbook.service.spec`, `cart-datalayer.service.spec`, the lead-checkout header / payment / pay-with / payment-methods / payment-option / steps specs, and the lead-checkout helper specs all returned no output.
```

#### e2e
## E2E map for ISTL-7911 (checkout hold step, cart 48h hide)

**Verified: the e2e suite reaches the lead-checkout dialog and the Buy entry points, but no test reaches the hold step's content, the 48h option, the cart hold options, or the coupon warning.**

### Page Objects that locate the checkout dialog
- `e2e-tests/pages/lead-feed/lead-checkout.dialog.ts:31` `app-lead-checkout` (dialog root; also used via `pages/get-leads/get-leads.page.ts:9,17`)
- `:32` `app-lead-checkout-select-hold` (`holdStepLocator`, the hold step in the ticket). Used only by `proceedToPayment()` at `:80`, which waits for hold-or-payment and clicks `:33` "Go to payment" (`:83-84`). No hold option is selected, read, or asserted.
- `:34-37` `app-lead-checkout-payment`, `app-lead-checkout-payment-stripe`, "Pay Now" / "Save card"
- `:41` "Add new card"; `:46` `app-lead-checkout-error` (last); `:48` `app-payment-error .form-error`
- `:40` `.lead-checkout-order-summary__lead--geo` (the order-summary geo line; no hold line is located)
- `:50-57` `app-lead-checkout-account-step`, "Continue" / "Confirm", `label[for="lead-checkout-ph-consent"]`, `app-input[label=…]` (Full Name, Email, Phone Number, Code)
- `:59-61` `app-lead-checkout-set-password-step`, `app-input[label="Password"]`; `pages/lead-feed/lead-checkout.dialog.ts:265` heading "Set your password"
- `:70` `app-lead-checkout-skeleton` (waited hidden in `waitForReady`)
- Feed entry: `pages/lead-feed/leads-feed.page.ts:22,113` "Buy lead now"; `:48-51` route `/leads?status=exclusive`; `:97` `buyLeadBySearch(zip, city)`
- Guest entry: `pages/get-leads/get-leads.page.ts:18` "Buy lead", `:23` route `/get-leads`

### UI specs using them (`tests/ISTL/UI/**`)
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:42` **UI-LEADFEED-FLOW-02** (`@user`): log in with a card account, open `/leads?status=exclusive`, Buy the first lead, `proceedToPayment()`, assert payment step, Stripe host, and Pay enabled. Hold step is passed through, not asserted.
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16` **UI-LEADFEED-FLOW-01** (`@user`): feed shows a card and a Buy control. Not checkout.
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:231` **UI-LEADFEED-FLOW-03** (`@user`, one per refused card): seeded exclusive lead, `proceedToPayment()`, `payWithNewCard`, assert the processor message in `paymentErrorLocator`.
- same file `:262` **UI-LEADFEED-FLOW-04** (`@user`, one per crafted failure): intercepts `POST …/payment` via `interceptLeadPurchase` (`:138-153`), asserts the message is human-readable and equal to the expected text.
- same file `:292` **UI-LEADFEED-FLOW-05** (`@user`): intercepts payment with a 500, asserts Pay is enabled again.
- `tests/ISTL/UI/Guest Buy/guest-buy-smoke.spec.ts:17` **UI-GUESTBUY-FLOW-01** (`@unauth`): from `/get-leads`, Buy, `fillGuestAccount` → SMS → payment → pay → set password. It does **not** call `proceedToPayment()`, so it never touches the hold step.
- No UI spec references `app-lead-checkout-select-hold` beyond the Page Object. Searches for `hold`, `buyout`, `coupon-warning`, `order-summary` hold line, and `leads-cart-item-options` returned no UI hits. `no test reaches it` for: the 1 Hour / 48-hour / Unlimited options and their default, `hold_time_selected_error`, the hold step's radio binding, `buy-out-lead` step, `app-lead-checkout-coupon-warning`, the order-summary hold line (`order-summary.component.html:20-23`), the cart hold options (`cart-options.constants.ts:14-18`), and the cart item-options PATCH from the UI.

### Test-id vocabulary
- `e2e-tests/scripts/test-id-registry.json:4-32` domains: `CART` (:5), `CART_COUPON` (:6), `CART_CHECKOUT` (:7), `LEADFEED` (:26), `GUESTBUY` (:31); `LEAD`, `PAYMENT` (:22), `SUBSCRIPTION` (:23) also exist.
- `:33-47` groups: `ACTION` (:39), `FLOW` (:46), `READ` (:35), `UPDATE` (:37), `PAGE` (:42).
- `:1895`, `:1901` existing `UI-LEADFEED-FLOW-01` / `-02` entries (alias map).
- Hooks: the checkout Page Objects use role/label/tag selectors, not `data-testid`. The FE has no `data-testid` on the hold step per the index; a new hook would be `getByTestId('…')` per `rules/e2e-repo.md`.

### API clients a test would arrange data with
- `utils/clients/http/ispeedtolead/routes/api/payment/payment.ts:61` `buyLead(BuyLeadRequest)`; body `payment/requests.ts:13-25` `BuyLeadBody` has `hold_total_time?: number` (`:19`), no `buyout`, no `hold` string; `lead`, `card`, `status` required.
- `routes/api/v2/cart/cart.ts:80` `addCartItem`; body `v2/cart/requests.ts:50-56` `AddCartItemBody` has `leadId`, `buyout?`, `company?`; **lacks `hold_total_time`** (hold is set only via PATCH).
- `cart.ts:96` `updateCartItemOptions`; body `requests.ts:62-65` `BuyoutHoldOptionsBody` (`buyout?`, `hold_total_time?: number`); documented set {0,1,48,666}, typed as plain `number`.
- `cart.ts:147` `startCheckoutSession`, `:156` `checkout(CheckoutCartBody)`; `requests.ts:36-45` `CheckoutCartBody` **lacks any hold field** (payment split server-side).
- `cart.ts:104` `getBalancePreview`, `:113` `applyCartCoupon`, `:130` `selectItemCoupon`, `:138` `getItemCoupons`.
- `routes/api/purchase-attempts/purchase-attempts.ts:13` `upsertPurchaseAttempt`; body `purchase-attempts/requests.ts:4-14` has `hold_total_time?: number`.
- `routes/api/coupons/requests.ts:29-30` `hold_total_time?: string` (type disagrees with the number used elsewhere).
- `routes/api/leads/responses.ts:248-249` `hold_time_48h_price`, `hold_time_exclusive_price` (lead-price response; no request builder found in this grep).
- `utils/clients/http/ispeedtolead/routes/api/leads/requests.ts:102` `hold_time?: string` (lead query filter).

### API specs already pinning hold values (not run locally, per `rules/e2e-repo.md`)
- `tests/ISTL/API/crud/cart/cart-items-crud.spec.ts:263` API-CART-UPDATE-02 (every valid hold incl. 48, via `CartDataProvider.validHoldTimes`), `:300` API-CART-UPDATE-04 uses `provideHoldOptions(48)`, `:308` API-CART-UPDATE-05 rejects 999 (`:315`), `:248` UPDATE-01 rejects invalid hold.

### Limits
- `CheckoutCartBody` and `AddCartItemBody` lack the hold field a 48-hour-removal test would need to arrange a non-default hold; the tests go through PATCH instead.
- The `UI-LEADFEED-FLOW-02` default-hold assumption (48h pre-selected) is only in `.claude/rules/domain-knowledge.md`, not asserted by any spec.

### Уроки з повернень
- (для lead-checkout-hold уроків нема)
