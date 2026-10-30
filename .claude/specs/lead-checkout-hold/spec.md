# Capability: Lead checkout hold
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: Checkout variant assignment
The authenticated exclusive-lead checkout SHALL resolve `checkout_exclusive_variant` lazily each time it opens (false = A, true = B, anything else or a 5 s timeout = fallback A) and never for guests, non-exclusive leads or `is_hold_period_hide` users.

#### Scenario: Flag true gives variant B
- Given залогінений не-PB-195 користувач відкриває checkout exclusive-ліда, GrowthBook віддає `true` · When атрибути сесії й дефініції готові · Then store має `checkoutVariant 'B'`, активний крок `payment`, `selectedHoldTime` 666, перший `/leads/price` з `hold_time=666`

#### Scenario: Flag false gives variant A
- Given той самий користувач, прапор `false` · When готово · Then `checkoutVariant 'A'`, активний крок `lead-hold`, `selectedHoldTime` null, перший `/leads/price` з `hold_time=1`

#### Scenario: Timeout gives fallback without exposure
- Given GrowthBook не став готовим за 5 с · When таймер спрацював · Then `checkoutVariant 'fallback'`, рендериться A, `getFeatureValue('checkout_exclusive_variant')` не викликано

#### Scenario: Readiness just before the timeout still evaluates
- Given дефініції й атрибути стали готовими на 4 999 мс · When резолв завершено · Then `getFeatureValue` викликано, результат A або B за значенням

#### Scenario: Late readiness after the fallback is ignored
- Given вже `'fallback'` по таймауту · When дефініції прийшли на 7 с · Then сигнал лишається `'fallback'`, `getFeatureValue` не викликано, крок не змінюється

#### Scenario: Empty definitions give fallback through the value branch
- Given `init()` впав (CDN недоступний), `definitionsLoaded` true з `finally` · When резолв · Then `getFeatureValue` повертає `null` → `'fallback'`, рендериться A, `trackingCallback` не стріляє (експерименту без дефініцій нема)

#### Scenario: Other value gives fallback
- Given прапор повернув `null`, число або рядок · When резолв завершено · Then `'fallback'`, рендериться A

#### Scenario: Flag is evaluated once after the session attributes
- Given `sessionAttributesApplied` ще false (гість щойно залогінився на сторінці) · When дефініції вже завантажені · Then прапор не обчислюється; після `sessionAttributesApplied` (`id` користувача) — обчислюється рівно раз (sticky за `id`)

#### Scenario: Second open in the same session resolves again
- Given checkout відкрито, закрито «Cancel order», відкрито на іншому exclusive-ліді · When другий store ініціалізовано · Then `resolveCheckoutExclusiveVariant` викликано вдруге, той самий арм (sticky cookie), у `dataLayer` рівно один `{'ab-test-id': 'checkout_exclusive_variant:…'}`

#### Scenario: Flag is not evaluated in the bulk refresh
- Given `loadAllFeatureFlags()` запущено · When він обчислює > 20 ключів · Then `checkout_exclusive_variant` серед них немає

#### Scenario: Guest checkout does not read the flag
- Given `isGuest: true` · When store ініціалізовано · Then резолв не викликано, кроки `account → payment → set-password` як сьогодні

#### Scenario: Sale lead checkout does not read the flag
- Given лід `status: 'sale'` · When store ініціалізовано · Then резолв не викликано, кроки `buy-out-lead → payment`, `selectedBuyOut` null як сьогодні

#### Scenario: Hidden-hold user keeps the current behaviour
- Given `user.is_hold_period_hide: true`, лід exclusive · When store ініціалізовано · Then резолв не викликано, `selectedHoldTime` 666, кроки без `lead-hold`, степер показаний, `checkoutVariant` null

_Provenance:_ ISTL-7911 · `growthbook.service.spec.ts` · unit · ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-06` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-07` · e2e

### Requirement: Hold values sent to pricing and payment
The single-lead checkout of an exclusive lead SHALL send `hold_time` / `hold_total_time` of 1 or 666 only, on every path; the sale / active checkout keeps its legacy price query.

_Was: every path including sale sent 1 or 666 (sale → 1)._

#### Scenario: Initial price request carries the variant's hold
- Given A · When перший `/leads/price` · Then `hold_time: 1`; Given B · Then `hold_time: 666`; Given sale/active · Then як у «Non-exclusive checkout hold defaults»

#### Scenario: Payment payload carries the selected hold
- Given exclusive, обрано 666 · When `buildPaymentData` і `buildGooglePayData` · Then `hold_total_time: 666`; обрано 1 → `hold_total_time: 1`; жодне інше значення не можливе типом `HoldTimeValue`

#### Scenario: Every path sends 1 or 666
- Given A без вибору, A з вибором, B, fallback, PB-195, повторне відкриття після Cancel · When кожен доходить до `buildPaymentData` · Then `hold_total_time` ∈ {1, 666} (PB-195 → 666; fallback як A); повторне відкриття — новий store без вибору

#### Scenario: Price and discount no longer know 48
- Given `leadPrices` з `hold_time_48h_price` · When `priceFilter.hold_time` 1 або 666 · Then `totalPrice` = `sale_price` або `hold_time_exclusive_price`; `discountValue` порівнює ті самі ключі; `hold_time_48h_price` ніде не читається

_Provenance:_ ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-08` · e2e

### Requirement: Non-exclusive checkout hold defaults
The sale / active (buy-out) checkout SHALL price, validate coupons, report purchase attempts and name the purchase product exactly as before the ticket (hold_time 48 on `/leads/price`, `hold_total_time '48'` on `getByCode`, attempts "48", `product_name '48_hours_hold'`), with no hold step and no `hold_total_time` in the payment payload — AC28 verbatim (plan gate 2026-10-28).

_Was: sale started with hold_time 1, attempts "1", `product_name 'lead'`, `getByCode` without `holdTotalTime` (r1, departed from AC28 without a gate answer)._

#### Scenario: Buy-out flow keeps pricing and analytics
- Given лід зі статусом `sale` і лід зі статусом `active` (`describe.each`) · When store ініціалізовано, ціна завантажена, оплата успішна · Then `selectedHoldTime` null, `/leads/price` з `hold_time: 48`, `buildPaymentData` без `hold_total_time`, purchase-attempt після першої — `hold_total_time "48"`, `purchase.product_name '48_hours_hold'`, `checkout_variant` null, `purchase.hold_total_time` = те, що повернуло `/payment` (0 за `orders.js:2383-2385`)

#### Scenario: Coupon on a buy-out lead validates against 48 as before
- Given sale/active-лід · When код введено і Apply (і `?coupon=` з URL) · Then `getByCode` отримує `holdTotalTime '48'`; купон `lead_hold_time: [666]` → 403 від BE, як до тікета; купон `[48]` або `[]` → застосовано, `/leads/price?hold_time=48&coupon=…`

_Provenance:_ ISTL-7911 · `lead-checkout.store.spec.ts` · unit

### Requirement: Variant A hold choice step
The variant A checkout SHALL show a Lead hold step with two option cards, nothing preselected, an inline error on Continue without a choice that clears on any choice, a price refetch on choice, and an Unlimited hold line in the order summary only when Unlimited is selected.

#### Scenario: Stepper on the hold step
- Given A відкрито · When крок Lead hold видно · Then степер «1 Lead hold → 2 Payment», лічильник «Step 1 of 2»

#### Scenario: Stepper counts the payment step
- Given A, обрано Unlimited, Continue · When крок Payment видно · Then степер «1 Lead hold ✓ → 2 Payment», лічильник «Step 2 of 2»

#### Scenario: Step title and subtitle
- Given A відкрито · When крок Lead hold видно · Then заголовок «How long should this lead be yours only?», підзаголовок «While your hold is active, no other buyer can purchase this lead.»

#### Scenario: Two option cards
- Given A відкрито · When крок Lead hold видно · Then дві картки: перша з ціною «Free» і трьома пунктами, друга «Unlimited hold» з «+$X», бейджем «Recommended» і трьома пунктами; клік по картці → `setHoldTime` з її `holdTimeValue`

#### Scenario: Nothing preselected and base price in the summary
- Given A щойно відкрито · When ціни завантажено · Then жоден radio не checked, `selectedHoldTime` null (не `undefined`), summary показує `sale_price`, рядка холду нема

#### Scenario: Re-open starts fresh
- Given A, обрано Unlimited, «Cancel order» · When checkout відкрито знову на тому ж ліді · Then нічого не обрано, summary = `sale_price`

#### Scenario: Continue without a choice
- Given нічого не обрано · When клік «Continue to payment» · Then інлайн-помилка «Please select one option to continue.», крок лишається `lead-hold`

#### Scenario: Error clears on choice and stays cleared after Back
- Given помилка показана · When клік по будь-якій картці · Then помилки нема; When Continue → Payment → «Go back» · Then помилки нема

#### Scenario: Choosing Unlimited refetches and adds the summary line
- Given A · When клік по картці Unlimited · Then `/leads/price?hold_time=666`, скелетон ціни під час запиту, у summary рядок «Unlimited hold» «+$X» (X = `hold_time_exclusive_price − sale_price` з відповіді), Total = `hold_time_exclusive_price`

#### Scenario: Choosing 1-hour has no summary line
- Given обрано Unlimited · When клік по першій картці · Then `/leads/price?hold_time=1`, рядок холду зникає, Total = `sale_price`

#### Scenario: Repeat click on the selected card is a no-op
- Given обрано Unlimited · When клік по Unlimited ще раз · Then `/leads/price` не викликано, `cart_lead_hold_option_click` не стріляє

#### Scenario: Rapid switching settles on the last choice
- Given A · When клік 1-hour → Unlimited → 1-hour без очікування · Then у `leadPrices` відповідь лише останнього запиту (`hold_time=1`), Total = `sale_price`, рядка холду нема

#### Scenario: Delta is unknown until prices arrive
- Given `leadPrices` null (ще не прийшли або запит впав) · When картки рендеряться · Then ціна Unlimited — скелетон, не «+$0»; Total = `leadPrice`; Continue далі можливий

#### Scenario: Unlimited delta is zero
- Given `/leads/price` віддає `hold_time_exclusive_price === sale_price` · When картка A, тогл B і summary рендеряться · Then усі три показують «Included» для Coupon Club і «Free» інакше, ніде не «+$0»

#### Scenario: Summary lines add up with a percent coupon
- Given купон −10 %, original sale 100 / excl 150, current 90 / 135, обрано Unlimited · When summary · Then рядок ліда $100, «Unlimited hold +$45», «Discount −$10», Total $135; `discountValue` (для `coupon_value`) = 15

#### Scenario: Go back restores the choice
- Given обрано Unlimited, натиснуто Continue · When на Payment натиснуто «Go back» · Then крок Lead hold з Unlimited checked, summary не змінився

#### Scenario: Cancel order closes the checkout
- Given A · When клік «Cancel order» · Then `checkout_cancel_order_click` і діалог закрито

#### Scenario: Cards stack on mobile
- Given viewport 390 · When крок Lead hold видно · Then картки одна під одною, `scrollWidth ≤ clientWidth`, CTA у липкому низу з Total, у хедері pill «✕ Cancel»

#### Scenario: Breakpoint edges
- Given viewport 768 / 991 / 992 / 360 (B) · When checkout відкрито · Then 768 і 991 — картки стовпчиком, 992 — картки в ряд, 360 у B — чекбокс, бейдж над назвою і «+$X» у рядку; ніде без горизонтального скролу

_Provenance:_ ISTL-7911 · `lead-checkout-hold-choice.component.spec.ts` · unit · ISTL-7911 · `lead-checkout-order-summary.component.spec.ts` · unit · ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-09` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-10` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-11` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-14` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-16` · e2e · ISTL-7911 · verify · running app @ design.md § Variant A (desktop 1440 і mobile 390), running app @ design.md § Mobile (390)

### Requirement: Variant B unlimited hold toggle
The variant B checkout SHALL open on Payment with the stepper hidden, show an "Add unlimited hold" checkbox checked by default above the payment block, refetch prices on every change, update every amount from the same total, keep Pay disabled while the refetch is in flight, and offer "Cancel order" as the secondary action.

#### Scenario: Opens on payment without a stepper
- Given B · When скелетон зник · Then `app-lead-checkout-steps` відсутній, видно `app-lead-checkout-payment`, над ним блок тогла

#### Scenario: Toggle block copy
- Given B, premium · When блок видно · Then чекбокс checked, «Add unlimited hold», бейдж «Recommended», «+$X» праворуч, підказка «No one else can ever buy this lead. Without it, you get a free 1-hour hold — after that, other buyers can buy it too.»

#### Scenario: Toggle hint for a non-premium user
- Given B, `isPremium` false · When блок видно · Then підказка «No one else can ever buy this lead. Without it, this lead is available for immediate purchase by other users.» (друге речення = `HOLD_TIME[0].description`)

#### Scenario: Untick sets the 1-hour hold
- Given checked · When untick · Then `/leads/price?hold_time=1`, summary без рядка холду, Total, breakdown (card/balance) і «Pay $N …» = `sale_price`

#### Scenario: Tick sets Unlimited back
- Given unchecked · When tick · Then `/leads/price?hold_time=666`, рядок «Unlimited hold +$X», Total, breakdown і Pay-сума = `hold_time_exclusive_price`

#### Scenario: Wallet amount follows the toggle
- Given B · When `setHoldTime(1)` і відповідь прийшла · Then `totalPrice` (джерело `walletAmount` Google/Apple Pay) = `sale_price`

#### Scenario: Rapid toggle settles on the last state
- Given B · When tick/untick/tick без очікування · Then у `leadPrices` лише остання відповідь (`hold_time=666`), Pay = `hold_time_exclusive_price`, чекбокс checked

#### Scenario: Pay is disabled while the price reloads
- Given `/leads/price` відповідає з затримкою · When untick · Then Pay `disabled` до відповіді, після — enabled з новою сумою

#### Scenario: Payment with the toggled amount
- Given B, untick · When оплата збереженою карткою · Then запит купівлі з `hold_total_time: 1`, «Pay $N» = `sale_price`; платіжний блок — той самий `app-lead-checkout-payment`

#### Scenario: Secondary action is Cancel order
- Given B · When кнопки видно · Then другорядна кнопка «Cancel order» (не «Go back»); клік закриває діалог; на mobile хедер показує pill «✕ Cancel», не «← Back»

#### Scenario: Hidden-hold user still sees the stepper
- Given PB-195-користувач · When checkout відкрито · Then степер з одним кроком «Payment» без лічильника, тогла нема

_Provenance:_ ISTL-7911 · `lead-checkout-header.component.spec.ts` · unit · ISTL-7911 · `lead-checkout-unlimited-toggle.component.spec.ts` · unit · ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-06` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-12` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-15` · e2e · ISTL-7911 · verify · running app @ design.md § Variant B (desktop і mobile)

### Requirement: Hold option copy by premium state
The non-unlimited option SHALL send hold_time = 1 for every user, labelled "1-hour hold" with its bullets for premium users and "No hold" with the existing description for non-premium users.

#### Scenario: Non-unlimited option sends hold_time 1
- Given A, будь-який користувач · When клік по першій картці · Then `/leads/price?hold_time=1`, `selectedHoldTime.holdTimeValue` 1, при оплаті `hold_total_time: 1`

#### Scenario: Premium copy
- Given `isPremium` true · When `holdChoiceOptions` · Then перша картка `title '1-hour hold'`, пункти з AC8, `holdTimeValue 1`

#### Scenario: Non-premium copy
- Given `isPremium` false · When `holdChoiceOptions` · Then `title 'No hold'`, тіло «This lead is available for immediate purchase by other users», `holdTimeValue 1`, ціна «Free»

_Provenance:_ ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-08` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-09` · e2e

### Requirement: Hold-restricted coupon warning
The checkout SHALL show the existing confirmation dialog when the applied coupon's `lead_hold_time` excludes the hold the user picks; confirm removes the coupon and applies the hold, cancel keeps the previous state.

#### Scenario: Variant A conflict
- Given купон `lead_hold_time: [666]` застосовано, обрано Unlimited · When клік по 1-hour · Then діалог «Your coupon "CODE" is not valid for 1-hour hold. Do you want to remove the coupon and continue?»; Cancel → Unlimited лишається checked, купон на місці; Confirm → купон знято, `/leads/price?hold_time=1` без `coupon`

#### Scenario: Variant B conflict
- Given той самий купон, чекбокс checked · When untick · Then той самий діалог з «1-hour hold»; Cancel → чекбокс лишається checked, `checkout_exclusive_toggle` не стріляє; Confirm → купон знято, hold 1

#### Scenario: Non-premium label in the dialog
- Given не-premium · When конфлікт на 1-hour · Then у тексті «No hold» (підпис, який бачить користувач)

#### Scenario: Coupon applied before any choice carries no hold
- Given A без вибору · When `getCouponByCode` · Then запит без `hold_total_time`

#### Scenario: Restricted URL coupon in A before a choice
- Given `/leads?coupon=CODE`, купон `lead_hold_time: [48]`, A · When ціни завантажено · Then купон у summary як застосований, рядка Discount нема (`summaryDiscount` 0), Total = `sale_price`; When клік по будь-якій картці · Then діалог AC19 з підписом картки

#### Scenario: Compatible coupon needs no dialog
- Given купон `lead_hold_time: []` · When будь-який вибір · Then діалогу нема, `setHoldTime` викликано

_Provenance:_ ISTL-7911 · `lead-checkout-hold-choice.component.spec.ts` · unit · ISTL-7911 · `lead-checkout-unlimited-toggle.component.spec.ts` · unit · ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-13` · e2e

### Requirement: Coupons keep working in both variants
The URL `?coupon=`, Coupon Club auto-apply and the summary coupon block SHALL work in A and B; a hold-restricted URL coupon in B surfaces the BE message with the checkout's hold names.

_Was: a hold-restricted URL coupon in B surfaced the BE message unchanged («…hold time of 48 Hours.»)._

#### Scenario: URL coupon in A
- Given `/leads?coupon=CODE`, A · When ціни завантажено · Then купон у summary як застосований, `/leads/price` з `coupon`, Discount-рядок

#### Scenario: URL coupon in B
- Given `/leads?coupon=CODE` (`lead_hold_time: []`), B · When ціни завантажено · Then `getCouponByCode` з `holdTotalTime '666'`, `/leads/price?hold_time=666&coupon=…`, Discount-рядок, Total зі знижкою

#### Scenario: Manual coupon in A
- Given A, обрано Unlimited · When код введено і Apply · Then `getCouponByCode` з `holdTotalTime '666'`, `/leads/price?hold_time=666&coupon=…`, суми оновлені

#### Scenario: Manual coupon in B
- Given B · When код введено і Apply · Then купон застосовано, `/leads/price?hold_time=666&coupon=…`, суми оновлені

#### Scenario: Restricted URL coupon in B
- Given `/leads?coupon=CODE`, купон `lead_hold_time: [48]`, B · When `getCouponByCode` з `'666'` повертає 403 `{status: 'coupon_lead_hold_time', message: '…hold time of 48 Hours.'}` · Then `couponError` = «…hold time of 48-hour hold.», купон не застосовано, `/leads/price?hold_time=666` без `coupon`, Pay доступний

#### Scenario: Coupon Club member in A
- Given `isCouponClubActive`, `/leads/price` віддає пласку ціну (excl = sale) · When крок Lead hold · Then картка Unlimited «Included», після вибору Unlimited summary «Unlimited hold Included», Discount-рядка нема, Total = `hold_time_exclusive_price`

#### Scenario: Coupon Club member in B
- Given `isCouponClubActive`, B · When відкрито · Then тогл «Included», Total = пласка ціна, Discount-рядка нема

_Provenance:_ ISTL-7911 · `lead-checkout-unlimited-toggle.component.spec.ts` · unit · ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-14` · e2e

### Requirement: Checkout hold analytics
The exclusive-lead checkout (A, B and fallback) SHALL fire the experiment exposure through GrowthBook's tracking callback at open, keep hold_type / product_name within {exclusive_hold, no_hold, lead}, fire the A step events with the hold price of the `store.holdTime()` entry (priced from `originalPrices` — the first coupon-free `/leads/price` answer — or, for a Coupon Club member, from the current answer), a new checkout_exclusive_toggle in B, and stamp checkout_variant and the hold the BE stored (null when it stored none, 0 when it stored 0) on the purchase event. The sale / active buy-out checkout is outside A/B (AC2, ticket.md:104) and AC23 forbids `48_hours_hold` «in A/B» only (ticket.md:165): its `product_name` follows «Non-exclusive checkout hold defaults» — `'48_hours_hold'` (AC28 verbatim, plan gate 2026-10-28).

_Was: the SHALL covered every single-lead checkout, sale included, so `product_name` for a buy-out could only be `'lead'`; the A option click reported the static `HOLD_TIME` price (50 / 0); the purchase event fell back to the selected hold when the order carried none._

#### Scenario: Exposure at open
- Given eligible користувач, прапор з experiment-правилом · When checkout відкрито · Then `getFeatureValue` викликано раз, `dataLayer` отримав `{'ab-test-id': 'checkout_exclusive_variant:<arm>'}`

#### Scenario: Exposure once per page session
- Given checkout відкрито, закрито, відкрито на іншому ліді · When обидва резолви завершено · Then у `dataLayer` рівно один `ab-test-id` для цього ключа

#### Scenario: Hold type vocabulary
- Given `cart_lead_hold_option_click` для 666 і 1 · Then `hold_type` `exclusive_hold` і `no_hold`; `product_name` у `purchase` з тієї ж мапи; ключа 48 у мапі нема — `SALE_LEGACY_HOLD_TIME` (48, крок 11) не є ключем `HOLD_ANALYTICS_TYPE` (`Record<HoldTimeValue, …>`, `hold-time.ts:52`): `Object.keys(HOLD_ANALYTICS_TYPE)` = `['1', '666']`, `48 in HOLD_ANALYTICS_TYPE` = false; `'48_hours_hold'` для buy-out — окрема константа поза мапою

#### Scenario: First purchase attempt before a choice
- Given A · When перший `trackPurchaseAttempt(true)` · Then `hold_total_time: null`; When наступний до вибору · Then `"1"`; Given B · Then `"666"`

#### Scenario: Variant A step events
- Given A · When крок показано · Then `checkout_lead_hold_step_view`; When клік по картці · Then `cart_lead_hold_option_click` з `hold_type`

#### Scenario: Option click reports the hold price from the price answer
- Given A, `/leads/price` повернув `sale_price 321`, `hold_time_exclusive_price 411` · When клік по картці Unlimited · Then `cart_lead_hold_option_click` з `hold_price 411` (запис зі `store.holdTime()`), `cart_total 411`; When клік по картці 1-hour · Then `hold_price 0`; Given потім застосовано купон 10 % (`/leads/price` з купоном → 370) · When клік по картці Unlimited · Then `hold_price 411` (з `originalPrices`), `cart_total 370`; Given CClub, пласка ціна 155 · Then `hold_price 155`

#### Scenario: Option click after a failed price refetch
- Given A, перша відповідь 321/411, рефетч після вибору впав (`leadPrices: null`, `holdTime` лишається репрайснутим, store :548) · When клік по картці Unlimited · Then `hold_price 411`

#### Scenario: Static entry before any price answer
- Given `store.holdTime()` = статичний `HOLD_TIME` (unit-рівень, без UI — картки рендеряться лише після першої відповіді) · When `getHoldTimeOption(666)` · Then `price 0` (не 50)

#### Scenario: Coupon dialog confirm sends the priced entry
- Given A, купон `lead_hold_time: [1]` застосований, `/leads/price` 321/411 · When клік по картці Unlimited → діалог → «Yes» · Then `setHoldTimeAndClearCoupon` і `cartLeadHoldOptionClick` (`lead-checkout-hold-choice.component.ts:79-82`) отримують запис зі `store.getHoldTimeOption(666)` — `hold_price 411`, не 50 з `HOLD_TIME`; Given A, купон `[666]` · When клік по 1-hour → діалог → «Yes» · Then запис `getHoldTimeOption(1)` (`price 0`); Given B, купон `[1]` · When untick → діалог → «Yes» · Then той самий шлях із записом `getHoldTimeOption(1)`

#### Scenario: Toggle in B selects the priced entry
- Given B, `/leads/price` повернув `hold_time_exclusive_price 411` · When untick, потім tick · Then `setHoldTime` отримує запис зі `store.holdTime()` (`price 0`, потім `411`), `checkout_exclusive_toggle` з `price_delta` як сьогодні

#### Scenario: Step view fires again after Back
- Given A, Continue → Payment · When «Go back» · Then другий `checkout_lead_hold_step_view`

#### Scenario: Variant B toggle event
- Given B · When untick · Then `checkout_exclusive_toggle {checked: false, price_delta: X}`; When tick · Then `{checked: true, price_delta: X}`

#### Scenario: Purchase carries the variant
- Given B, оплата успішна · When `purchase` · Then `checkout_variant: 'B'`, `hold_total_time: 666`; для fallback — `'fallback'`; для sale-ліда — `checkout_variant null`, `hold_total_time` = збережене 0 (`orders.js:2383-2385`)

#### Scenario: Purchase reports the hold the BE stored
- Given не-premium, обрано 1, відповідь замовлення з `hold_total_time: null` або без поля · When `purchase` (і `checkoutSubmitPaymentSuccess`, і `trackPurchase`) · Then `hold_total_time: null`, `product_name 'no_hold'`; Given premium, замовлення з `hold_total_time: 1` · Then `1`; Given замовлення з `666` · Then `666`; Given замовлення з `0` (лід із `bought_count > 0`) · Then `0` (існуючий рядок `lead-checkout-datalayer.service.spec.ts:173`)

#### Scenario: Premium expires while the checkout is open
- Given premium на відкритті (картка «1-hour hold»), `premium_end` минув до оплати, BE прибрав холд (`orders.js:2353-2357`), замовлення без `hold_total_time` · When `purchase` · Then `hold_total_time: null` — подія каже правду замовлення, не картки

_Provenance:_ ISTL-7911 · `lead-checkout-datalayer.service.spec.ts` · unit · ISTL-7911 · `lead-checkout-hold-choice.component.spec.ts` · unit · ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-06` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-10` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-11` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-12` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-15` · e2e · ISTL-7911 · `lead-checkout-unlimited-toggle.component.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-17` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-23` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-34` · e2e · ISTL-7911 · verify · running app + `mongodb` read-only — доказ під ★ FLOW-18 , не окремий під-AC: реальна покупка не-premium акаунтом, читання замовлення в stl-dev

### Requirement: Legacy hold step removal
The single-lead checkout SHALL contain no 48-hour option, no `lead-checkout-select-hold` component and no code path that reads or synthesizes `hold_time_48h_price`; the sale / active checkout keeps its legacy hold value as a constant outside the hold option table (`SALE_LEGACY_HOLD_TIME`), and the coupon-error label map builds every hold name from the hours the BE sends, so the leftover check reads source files only — a test title that describes the legacy hold is not a leftover.

_Was: the leftover grep covered every file under `lead-checkout/**`, spec files included, and the check claimed the literal «48-hour hold» was allowed in `hold-coupon-warning.ts` — the source builds it as `${hours}-hour hold` (`hold-coupon-warning.ts:13`) and the literal lives only in test titles for the sale constant (`lead-checkout.store.spec.ts:266,281,310,877,952,1013`, `hold-coupon-warning.spec.ts:21,29`)._

#### Scenario: No leftovers
- Given дерево після змін · When grep `48-hour hold|holdTimeValue: 48|app-lead-checkout-select-hold|lead-checkout-select-hold\.component|lead-checkout-select-hold/|hold_time_48h_price` у `src/app/shared/components/lead-checkout/**` без spec-файлів (`-g '!**/*.spec.ts'`) · Then 0 збігів; тека `lead-checkout-select-hold/` відсутня; гостьовий синтез цін без `hold_time_48h_price`; `popup_name 'leadfeed-lead-checkout-select-hold-time'` лишається (значення аналітики); заголовки тестів зі словами «48-hour hold» описують legacy-холд sale/active і не рахуються

_Provenance:_ ISTL-7911 · check · `rg -n "holdTimeValue: 48|48-hour hold|app-lead-checkout-select-hold|lead-checkout-select-hold\.component|lead-checkout-select-hold/|hold_time_48h_price" src/app/shared/components/lead-checkout; test ! -d src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-select-hold` · ISTL-7911 · check · `rg -n "48-hour hold|holdTimeValue: 48|app-lead-checkout-select-hold|lead-checkout-select-hold\.component|lead-checkout-select-hold/|hold_time_48h_price" src/app/shared/components/lead-checkout -g '!**/*.spec.ts'; test ! -d src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-select-hold`

### Requirement: Unchanged checkout flows
Guest checkout, buy-out (sale) checkout and `is_hold_period_hide` users SHALL behave as before.

#### Scenario: Guest flow
- Given гість на /get-leads · When Buy → account → payment · Then кроки й кнопки як у `UI-GUESTBUY-FLOW-01`, тогла і карток холду нема, `guestLeadPrices` без `hold_time_48h_price`

#### Scenario: Buy-out flow
- Given sale-лід · When checkout · Then крок Buy out lead з «Go to payment», `hold_total_time` відсутній у payload

_Provenance:_ ISTL-7911 · `lead-checkout.store.spec.ts` · unit · ISTL-7911 · `UI-GUESTBUY-FLOW-01` · e2e

### Requirement: Cart hold options
The cart row of an exclusive lead SHALL offer exactly 1 Hour and Unlimited hold (Recommended).

#### Scenario: Two options with Recommended on Unlimited
- Given exclusive-лінія в кошику · When опції видно · Then два radio «1 Hour» і «Unlimited hold», бейдж «Recommended» біля Unlimited, 48 відсутній

#### Scenario: User can switch to 1 Hour
- Given лінія на 666 · When клік 1 Hour · Then PATCH `hold_total_time: 1`, `cart_lead_hold_option_click` з `hold_type '1h_hold'`

_Provenance:_ ISTL-7911 · `leads-cart-item-options.component.spec.ts` · unit · ISTL-7911 · `UI-CART-UPDATE-06` · e2e

### Requirement: Cart legacy 48h auto-switch
The cart SHALL switch every active exclusive line with hold_total_time 48 or 0 to 666 through the item-options PATCH exactly once per line as soon as it sees it — releasing a manual hold-restricted coupon first and re-applying it when it is valid for 666 — show a price skeleton meanwhile, keep every checkout path (button, webview auto-advance, Pay) disabled until no such line remains, and surface the existing error when the switch fails.

#### Scenario: Switch on cart load
- Given лінія з 48 (BE-дефолт після add) · When /cart завантажено · Then PATCH `items/:id/options {hold_total_time: 666}`, radio Unlimited checked, лінія репрайснута, `cart_lead_hold_option_click` НЕ стріляє

#### Scenario: Switch right after add to cart
- Given кошик не завантажений (фід) · When add-to-cart повернув item з 48 · Then PATCH 666 напряму, тост і minicart з сумою відповіді PATCH

#### Scenario: One PATCH per line, no loop
- Given три лінії з 48 · When /cart завантажено і `loadCart` викликано вдруге, поки PATCH у польоті · Then рівно три PATCH (по одному на лінію), жодного повторного для лінії в `holdSwitchingIds`; після невдалого PATCH авто-повтору нема; після відповіді на власний `setItemOptions` користувача нормалізація не запускається

#### Scenario: Skeleton and blocked checkout in flight
- Given PATCH відповідає з затримкою · When /cart завантажено · Then ціна лінії — скелетон (висота рядка як у ціни), «Continue to checkout» `disabled`; після відповіді — ціна й кнопка enabled

#### Scenario: Webview cart waits for the switch
- Given `isWebview`, лінія з 48 · When /cart завантажено · Then `checkout()` не переходить на payment, `submitPayment` / `submitWalletPayment` — no-op; після успішного PATCH ефект переходить на payment сам; після невдалого — діалог помилки, крок лишається, retry наступним `loadCart`

#### Scenario: Failed switch keeps checkout blocked
- Given PATCH відповідає 500 · When /cart завантажено · Then діалог «Could not update lead options…», лінія знову 48 (жоден radio не checked), кнопка checkout `disabled`; When клік Unlimited (retry) і PATCH 200 · Then кнопка enabled

#### Scenario: Manual-coupon-locked 48 line is released, switched and re-couponed
- Given лінія 48 з `coupon_locked_by_hold: true`, `applied_coupon_source 'manual'`, `coupon_code 'FIRST90'` (`lead_hold_time [0,1,48,666]`) · When /cart завантажено · Then по черзі PUT `items/:id/coupon {code: null}` → PATCH `{hold_total_time: 666}` → PUT `{code: 'FIRST90'}` → `loadCart`; лінія на 666 з купоном `FIRST90` (знову `coupon_locked_by_hold`, тепер на 666), скелетон і checkout `disabled` до кінця ланцюжка; `cart_coupon_apply_click` і `cart_lead_hold_option_click` не стріляють

#### Scenario: Re-apply fails when the coupon is not valid for 666
- Given та сама лінія з `coupon_code 'personal123'` (`lead_hold_time [48]`) · When третій PUT повертає `applied: false` · Then лінія на 666 без купона, snackBar не показано, `personal123` лишається кандидатом у промо-пікері, checkout enabled

#### Scenario: Release chain stops on an error
- Given PUT `{code: null}` пройшов, PATCH 666 повернув 500 · When ланцюжок перервано · Then `showCartError`, лінія 48 без купона, `isCheckoutBlockedByHold` true, повторного авто-виклику нема; When наступний `loadCart` · Then звичайний PATCH 666 (гілка без купона)

#### Scenario: CClub-locked 48 line keeps its 48-hour hold
- Given лінія 48 з `coupon_locked_by_hold: true` і `applied_coupon_source 'cclub_personal'` · When /cart завантажено · Then жодного PUT/PATCH для неї, `lockNote` показує «48 Hours», радіо холду вимкнені, «Continue to checkout» увімкнена, і checkout іде з `hold_total_time: 48`

#### Scenario: Lines already at 1 or 666 are untouched
- Given лінії на 1 і 666 · When /cart завантажено · Then жодного PATCH, checkout enabled

_Provenance:_ ISTL-7911 · `cart.store.spec.ts` · unit · ISTL-7911 · `leads-cart-item-promos.component.spec.ts` · unit · ISTL-7911 · `leads-cart-item.component.spec.ts` · unit · ISTL-7911 · `leads-cart-summary.component.spec.ts` · unit · ISTL-7911 · `UI-CART-UPDATE-06` · e2e · ISTL-7911 · `UI-CART-UPDATE-07` · e2e · ISTL-7911 · `UI-CART-UPDATE-08` · e2e · ISTL-7911 · `UI-CART-UPDATE-09` · e2e

### Requirement: Cart hold analytics and labels
The cart datalayer SHALL keep `48: '48h_hold'` for old orders, and no cart surface SHALL show a 48-hour hold label or fire a click event for the automatic switch.

#### Scenario: No 48-hour label and no click event after the auto-switch
- Given лінія з 48 перемкнута на 666 · When рядок кошика, minicart і summary відрендерені · Then жодного тексту «48» на цих поверхнях, radio Unlimited checked, у `dataLayer` немає `cart_lead_hold_option_click`

#### Scenario: Old order reports 48h_hold
- Given thank-you з лінією `hold_total_time: 48` · When `purchase` · Then product `hold_type '48h_hold'`

#### Scenario: Auto-switch fires no click event
- Given `item.hold_total_time` змінився без `select()` · When ефект компонента відпрацював · Then `holdOptionClick` не викликано

_Provenance:_ ISTL-7911 · `cart-datalayer.service.spec.ts` · unit · ISTL-7911 · `leads-cart-item-options.component.spec.ts` · unit · ISTL-7911 · `UI-CART-UPDATE-06` · e2e

### Requirement: Thank-you summary mirrors the checkout
The order-complete summary SHALL show the lead price, the Unlimited hold label and the discount the checkout summary showed, so its lines add up to the Order Total and the Pay amount; a 1-hour choice has no hold line, as in the checkout.

#### Scenario: Thank-you matches the checkout for Coupon Club
- Given `isCouponClubActive`, `/leads/price` віддав пласку ціну 155 (`sale_price` = `hold_time_exclusive_price`), `originalPrice` 235, обрано Unlimited, оплата успішна · When thank-you відрендерено · Then рядок ліда «$155», рядок «Unlimited hold» «Included», Discount-рядка нема, Order Total «$155»

#### Scenario: Thank-you keeps the original price and the delta without Coupon Club
- Given без CClub, `originalPrice` 321, `hold_time_exclusive_price` 411, обрано Unlimited · When thank-you відрендерено · Then рядок ліда «$321», «Unlimited hold» «+$90», Order Total «$411»

#### Scenario: Thank-you after the 1-hour hold
- Given premium (або не-premium), обрано 1-hour, `originalPrice` 321 · When thank-you відрендерено · Then рядка холду нема (ні «No hold», ні «Free»), рядок ліда «$321», Order Total «$321» = сума Pay

#### Scenario: Thank-you with a coupon on Unlimited without Coupon Club
- Given без CClub, купон 10 %, `originalPrices` 321/411, `/leads/price` з купоном → `hold_time_exclusive_price` 370, обрано Unlimited · When thank-you відрендерено · Then «$321» + «Unlimited hold +$90» − «Discount −$41» = Order Total «$370»; `discount` = те саме значення, що показував checkout summary

_Provenance:_ ISTL-7911 · `lead-checkout-order-complete-summary.component.spec.ts` · unit · ISTL-7911 · `lead-checkout.component.spec.ts` · unit · ISTL-7911 · verify · running app, CClub-акаунт з гейту (`ilya-wholesaler@` зараз без CClub — state.md:127; акаунт обирає main loop) + той самий шлях не-CClub акаунтом (ticket.md:322)

### Requirement: Coupon error labels
The checkout SHALL show a hold-restricted coupon error with the checkout's own hold names, token by token, for every hold the coupon lists.

#### Scenario: Apply error names the hold like the checkout
- Given `getCouponByCode` відповів 403 `{status: 'coupon_lead_hold_time', message: 'This coupon only applies to leads with a hold time of 1 Hour.'}` · When помилка показана під полем купона · Then текст «…hold time of 1-hour hold.»; `Exclusive` → «Unlimited hold»; `48 Hours` → «48-hour hold»; `No Hold` → «No hold»; `72 Hours` → «72-hour hold»

#### Scenario: Apply error with a list of holds
- Given 403 з `message '…hold time of 1 Hour, Exclusive.'` (купон `[1, 666]`) · When помилка показана · Then «…hold time of 1-hour hold, Unlimited hold.»

#### Scenario: Non-premium on No hold with a 1-hour coupon
- Given не-premium, обрано картку «No hold» (значення 1), купон `[1]`; BE переписав `hold_total_time` '1' → '0' (`coupons.js:713-714`) і відповів 403 «…of 1 Hour.» · When помилка показана · Then текст називає холд купона — «…hold time of 1-hour hold.» (мапа на FE), не «No hold»

#### Scenario: Other coupon errors pass through unchanged
- Given 403 зі `status` іншим за `coupon_lead_hold_time` · When помилка показана · Then текст BE як є

_Provenance:_ ISTL-7911 · `hold-coupon-warning.spec.ts` · unit · ISTL-7911 · `lead-checkout.store.spec.ts` · unit

### Requirement: URL coupon survives the feed's query rewrite
The lead feed SHALL keep a `coupon` query key through its first URL write so that a checkout opened from `/leads?<filters>&coupon=CODE` applies the coupon in A and B.

#### Scenario: URL coupon next to filter params in A
- Given `/leads?state=TX&coupon=CODE`, купон `lead_hold_time: []`, A · When фід змонтовано і checkout відкрито · Then URL і далі має `coupon=CODE`, `/coupons/code/CODE` пішов, «Coupon applied», Discount-рядок

#### Scenario: URL coupon next to filter params in B
- Given `/leads?state=TX&coupon=CODE`, B · When checkout відкрито · Then `getCouponByCode` з `holdTotalTime '666'`, Discount-рядок, Total зі знижкою

_Provenance:_ ISTL-7911 · `search-filters.utils.spec.ts` · unit · ISTL-7911 · `UI-LEADFEED-FLOW-20` · e2e · ISTL-7911 · `UI-LEADFEED-FLOW-25` · e2e
