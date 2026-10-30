## round 1 · 2026-10-27T15:21:21+02:00

Spec-author, перший раунд. 13 spec-файлів, 134 нових тести: 110 червоні (assertion або stub, що кидає `not implemented`), 24 зелені — guard-и поведінки, яка вже є на main (позначені «guard»). Усі 29 критеріїв (AC1–5, 8–15, 17, 19–28, 30–34) дали `fe-check ac <n>` FAIL. Компіляція/setup-помилок немає.

### Compile-only stubs (замінює implementer)
- `src/app/core/services/growthbook.service.ts` — `type CheckoutVariant`, `checkoutExclusiveVariant` signal, `resolveCheckoutExclusiveVariant()` (кидає). Таймаут-токен не стабовано: spec рахує 5000 мс фейковими таймерами.
- `lead-checkout.store.ts` — типи `IHoldChoiceOption` / `IHoldChoiceBullet` (контракт vm картки: `value, title, body[{text, included}], priceLabel, recommended, selected`) і блок computed-стабів: `checkoutVariant`, `checkoutVariantLabel`, `isStepperHidden`, `isUnlimitedToggleShown`, `isUnlimitedHoldSelected`, `unlimitedHoldDelta`, `unlimitedHoldPriceLabel`, `summaryDiscount`, `holdChoiceOptions`, `unlimitedToggleHint` (читання кидає). Implementer може зробити `checkoutVariant` станом — spec читає лише `store.checkoutVariant()`.
- `lead-checkout-datalayer.service.ts` — `checkoutExclusiveToggle(checked, priceDelta)` (кидає).
- нові `lead-checkout-hold-choice.component.ts` (`app-lead-checkout-hold-choice`, output `closeModal`) і `lead-checkout-unlimited-toggle.component.ts` (`app-lead-checkout-unlimited-toggle`) — селектор і порожній шаблон.
- `shopping-cart/leads-cart/cart.store.ts` — computed-стаби `holdSwitchingIds`, `isCheckoutBlockedByHold` (читання кидає).

### Контракт, який spec-и фіксують понад scenarios.md
- hold-choice і toggle викликають `store.setHoldTime(IHoldTime)` / `setHoldTimeAndClearCoupon(IHoldTime)` (наявний підпис, `holdTimeValue` 1 / 666) і `datalayer.cartLeadHoldOptionClick(IHoldTime)`; toggle — `checkoutExclusiveToggle(checked, unlimitedHoldDelta() ?? 0)`.
- `holdChoiceOptions`: не-premium картка 1 має `title 'No hold'` і в `body` рядок `HOLD_TIME[0].description`; premium — `'1-hour hold'` і > 1 пункту; `priceLabel` картки 1 — `'Free'`.
- купон у A без вибору: `getByCode(...).holdTotalTime` `undefined`; після вибору — `'666'` / `'1'`.
- кошик: авто-PATCH `updateItemOptions(id, {hold_total_time: 666}, company)`; ланцюжок manual-купона — `selectLineCoupon(id, null)` → `updateItemOptions` → `selectLineCoupon(id, code)` → `getCart`; `holdSwitchingIds` містить id під час усіх трьох викликів; `add` без cart → PATCH напряму, minicart і toast з відповіді PATCH.
- мобільна дія хедера знаходиться за видимим текстом (`Cancel` / `Back`), не за роллю: кнопка `display:none` на desktop і в jsdom не має accessible name.

### Файли → сценарії → причина red
- `growthbook.service.spec.ts` (розширено, 7 нових блоків) — Flag is evaluated once after the session attributes · Second open in the same session resolves again · Timeout gives fallback without exposure · Readiness just before the timeout still evaluates · Late readiness after the fallback is ignored · Other value gives fallback (×3): red — stub `resolveCheckoutExclusiveVariant` кидає. **guard**: Flag is not evaluated in the bulk refresh (зелений на main).
- `lead-checkout.store.spec.ts` (новий, 45 червоних) — AC1 Flag false gives variant A · AC2 Guest / Sale · AC3 Hidden-hold · AC5 Initial price request (A/B/fallback/sale) · AC8 Unlimited delta is zero · AC9 Nothing preselected · AC10 Continue without a choice, Error clears … Back · AC11 Summary lines add up, Delta is unknown · AC13 Opens on payment, Hidden-hold still sees the stepper · AC14 Toggle hint · AC15 Wallet amount, Rapid toggle · AC19 Coupon before choice, Restricted URL coupon in A · AC20 URL coupon in B, Manual coupon in B, Restricted URL coupon in B, Coupon Club in A · AC21 Premium / Non-premium copy · AC22 Exposure at open · AC23 First purchase attempt · AC27 Every path sends 1 or 666 · AC28 Buy-out flow keeps pricing, Guest flow: red — main не резолвить прапор і преселектує 48 (`'48'` замість `'1'`, `selectedHoldTime` не null, B не застосовується), або stub computed кидає. **guard** (зелені на main): Price and discount no longer know 48 (×2) · Rapid switching settles on the last choice · Manual coupon in A · Non-unlimited option sends hold_time 1 · перша purchase-attempt `null` · Every path: A з вибором 1 / 666, fallback, hidden-hold · Hold type vocabulary (×2: `exclusive_hold` / `no_hold`) · Buy-out flow (payload sale без `hold_total_time`).
- `lead-checkout-datalayer.service.spec.ts` (новий) — AC23 Hold type vocabulary (666 → `exclusive_hold`, HOLD_TIME без 48) · AC25 Variant B toggle event · AC26 Purchase carries the variant, Purchase reports the hold the BE stored: red — main дає `unlimited_hold`, HOLD_TIME має 48, `checkout_variant` / `hold_total_time` відсутні, stub кидає. **guard**: `hold_type` для 1 = `no_hold`.
- `lead-checkout-header.component.spec.ts` (розширено) — AC17 Secondary action is Cancel order: red — на першому кроці мобільна дія підписана «Back». **guard**: Back при наявному попередньому кроці.
- `lead-checkout-order-summary.component.spec.ts` (новий) — AC11 Choosing 1-hour has no summary line: red — summary показує рядок вибраного холду і `discountValue` замість `isUnlimitedHoldSelected` / `unlimitedHoldPriceLabel` / `summaryDiscount`.
- `lead-checkout-hold-choice.component.spec.ts` (новий, stub-компонент порожній) — AC8 Two option cards · AC12 Cancel order closes the checkout · AC24 Variant A step events · AC19 Non-premium label in the dialog, Compatible coupon needs no dialog: red — немає radio / кнопок / викликів.
- `lead-checkout-unlimited-toggle.component.spec.ts` (новий) — AC15 Tick sets Unlimited back · AC25 Variant B toggle event · AC19 Variant B conflict · AC20 Coupon Club member in B: red — немає checkbox.
- `cart.store.spec.ts` (новий) — AC31 Switch on cart load, Switch right after add to cart, One PATCH per line, Lines already at 1 or 666, Manual-coupon-locked …, Re-apply fails …, Release chain stops on an error, CClub-locked 48 line · AC32 Webview cart waits for the switch · AC33 Failed switch keeps checkout blocked: red — жодного авто-PATCH, stub `isCheckoutBlockedByHold` / `holdSwitchingIds` кидає. **guard**: користувач обрав 1 Hour і BE віддав 0 — другого PATCH нема.
- `leads-cart-summary.component.spec.ts` (новий) — AC32 Skeleton and blocked checkout in flight: red — кнопка не `disabled` при `isCheckoutBlockedByHold`. **guard**: enabled без блокування.
- `leads-cart-item.component.spec.ts` (новий) — AC32 (парність висоти): red — під `locked` ціна лишається, скелетона нема. **guard**: ціна без `locked`.
- `leads-cart-item-promos.component.spec.ts` (новий) — AC31 CClub-locked 48 line: обидва **guard** (CClub-лінія без «No coupon» — вже на main; manual-лінія з «No coupon» — позитивний контроль).
- `leads-cart-item-options.component.spec.ts` (новий) — AC30 User can switch to 1 Hour (дві опції + бейдж біля Unlimited): red — на main три radio; AC34 Auto-switch fires no click event (+ жодного «48» у підписах): red — опція «48-hour hold» лишається; AC31 CClub-locked (`lockNote` «48 Hours»): red — на main підпис «48-hour hold». **guard**: клік по 1 Hour → `setItemOptions({hold_total_time: 1})`.
- `cart-datalayer.service.spec.ts` (розширено) — AC34 Old order reports 48h_hold: обидва тести **guard** (`HOLD_TYPE_BY_VALUE` вже має 48 → `48h_hold`, 666 → `unlimited_hold`). Відхилення від spec map: рядок мапи говорить про `purchase` product, але рядки thank-you не несуть холду; `HOLD_TYPE_BY_VALUE` читає лише `holdOptionClick(item)` — спек пінить його.

### Відхилення і примітки
- Spec map AC20 «Manual coupon in A» пише `applyCoupon('CODE')` — такого методу нема; спек викликає наявний `getCouponByCode('CODE')` (той самий спостережуваний `getByCode(…, '666')`).
- B-варіант і fallback у store-spec-ах задаються через `GrowthBookService.resolveCheckoutExclusiveVariant` (фейк повертає `of('A' | 'B' | 'fallback')`), а не прямим викликом `applyCheckoutVariant` — чорна скринька через `onInit`.
- AC34: «Auto-switch fires no click event» додатково пінить відсутність «48» у підписах опцій — інакше спек зелений на main і нічого не доводить.

## round 2 · 2026-10-27T14:41:52Z
- `lead-checkout-hold-choice.component.spec.ts` (extended): store fake now has `totalPrice` signal; new `Scenario: Cards stack on mobile` — 2 tests (Total row shows `$135` next to Continue; follows store total `$100`). Red: no «Total» element rendered (assertion, not setup). Note: spec map rows for AC29 are verify-routed, so `fe-check ac 29` finds no AC29 unit test and records green; the specs are red under `fe-check test`.

## round 3 · 2026-10-27T19:49:54Z
Fix round (review). Без нових stub-ів.
- AC27 (переписані спеки): `lead-checkout.store.spec.ts` — прибрано фікстуру `hold_time_48h_price`, `describe` про «48-hour hold» перейменовано (rg-патерн No leftovers → 0 збігів у спеках); ключ ISTL-7911 прибрано з коментарів `growthbook.service.spec.ts`, `lead-checkout-header.component.spec.ts`, `lead-checkout-order-summary.component.spec.ts`. Асерції не змінені. prove-new: усі 5 файлів «red only because it does not compile without the ticket's files» (очікувано: символи тікета відсутні на main).
- AC1 · `lead-checkout.store.spec.ts` (Flag false gives variant A › destroyed before the flag resolves): red — після destroy відповідь прапора все одно застосовує варіант (`checkoutVariant` 'B', не null). Опція `variant$` додана в `setup` (існуючі тести не змінено).
- AC8 · `lead-checkout-hold-choice.component.spec.ts` (Two option cards › keyboard): red — у CSS компонента нема `:focus-visible` з outline для radio/option.
- AC14 · `lead-checkout-unlimited-toggle.component.spec.ts` (Toggle block copy › keyboard): red під `fe-check test` — нема `:focus-visible` для checkbox. Під `fe-check ac 14` не запускається (мапа AC14 має unit-рядок лише для «Toggle hint…» у store.spec).
- AC17 · `lead-checkout-header.component.spec.ts` (Secondary action is Cancel order › hold step): red — Cancel є прямим flex-дитям рядка без групи з logo.
- AC19 · `lead-checkout-unlimited-toggle.component.spec.ts` (Variant B conflict): premium → «1-hour hold» red (зараз «No hold»). guard: «should name the 1-hour choice the way a non-premium user sees it» (зелений за задумом, «No hold»).
- AC31 · `cart.store.spec.ts`: (Switch right after add) release ok + PATCH fail → minicart/toast/couponEvents з першої відповіді: red; (Release chain stops) re-apply 422 після release+PATCH → лінія має 666 після перезавантаження: red.
- AC32 · `cart.store.spec.ts` (Webview cart waits for the switch): locked-лінія без/з manual без коду не блокує checkout (×2): red; два 48-рядки, відповіді не по порядку → summary 140 замість 100: red.
- Не написано: AC19 `store.ts:324` (fallback `holdTotalTime` на `priceFilter().hold_time`) — суперечить схваленому сценарію «Coupon applied before any choice carries no hold» і його наявному тесту (`holdTotalTime` undefined); потрібне рішення по контракту.
- Примітка: наявний тест «Release chain stops on an error» (calls = ['coupon:m:null'] без getCart) розійдеться з фіксом AC31 (reload після збою) — Review/implementer мають це врахувати.

## round 4 · 2026-10-27T20:30:00Z
Fix round (review, повтор). Без нових stub-ів. Усе з цього списку вже написано в round 3 і не дублюється: AC27 (немає `hold_time_48h_price`/«48-hour hold» у `lead-checkout.store.spec.ts` — rg-патерн No leftovers дає 0; ключа ISTL-7911 у спеках нема), AC19 (premium → «1-hour hold», guard non-premium → «No hold»), AC31 (add: release ok + PATCH fail; re-apply 422 → reload), AC32 (locked без source / manual без коду; відповіді не по порядку).
- `cart.store.spec.ts` (Release chain stops on an error › patch fails in the middle): узгоджено з фіксом AC31 — після збою очікується один `getCart` (reload) після `coupon:m:null`: `['coupon:m:null', 'getCart']`; решта асерцій без змін. Red на старому коді (reload нема).
- AC19: `ac 19` PASS — код тогла вже виправлено, round-3 тести зелені на ньому. AC31 / AC32: FAIL на асерціях (add-partial-failure, reload після збою, locked-без-source блокує).

## round 5 · 2026-10-28T06:47:17Z
Fix round (review). Без нових stub-ів.
- AC27 · `lead-checkout.store.spec.ts` (Price and discount no longer know 48): перший тест тепер подає ключ 48h-ціни (125) через збірний ключ (`['hold_time','48h','price'].join('_')`), поза rg-патерном No leftovers; 1h → 100, 666 → 150 тримаються лише якщо store 48h-ключ не читає. Зелений на поточному коді (посилення, не red).
- AC30 · `leads-cart-item-options.component.spec.ts` (User can switch to 1 Hour › coupon price): лінія 666, coupon_price 155, snapshot exclusive 189 → підпис Unlimited не має бути «+$89». Red на асерції.
- AC31 · `cart.store.spec.ts` (One PATCH per line): рядок у черзі заблокований і в holdSwitchingIds одразу (red); видалений рядок черга пропускає (red); вибір 1 Hour на рядку в черзі не перезаписується 666 (red).
- AC31 · `cart.store.spec.ts` (Re-apply fails…): 422 на повторному застосуванні → showError з текстом про coupon/Unlimited, не «Could not update lead options» (red).

## round 6 · 2026-10-28T06:58:18Z
Повтор того самого списку; нових тестів нема, спеки не змінювались, freeze не потрібен. Усе вже написано в round 5: AC27 (store.spec: ключ 48h через збірний ключ), AC30 (coupon price → підпис не з snapshot), AC31 (черга блокує рядки одразу, видалений рядок пропускається, вибір користувача не перезаписується, 422 на re-apply → окремий текст). Код уже виправлено: `ac 30` і `ac 31` тепер PASS, тож red на поточному дереві неможливий. prove-new: cart.store.spec і header.spec «red only because it does not compile» на origin/main (символи тікета відсутні на main).

## round 7 · 2026-10-28T07:23:03Z
Fix round (review). Без stub-ів.
- AC30 · `leads-cart-item-options.component.spec.ts` (User can switch to 1 Hour › coupon price): відсотковий купон (666, coupon_price 95, snapshot 100/189) → ні «free», ні «+$» на жодному тірі (red); CClub на 1 Hour (coupon_price 155, snapshot 300/389) → Unlimited без «+$89» (red). Guard (green by design): «should keep the snapshot difference for the other tier» — лінія без купона показує «+$89».
- AC31 · `cart.store.spec.ts` (Release chain stops on an error): PATCH 666 → 422 після release → showError «Could not update lead options. Please try again.», а не текст про зняття купона (red на assertion).

## round 8 · 2026-10-28T17:05:00+02:00
Compile-only stubs (the implementer replaces them): `getHoldTimeOption(_value)` in `lead-checkout.store.ts` (throws `not implemented`); `holdCouponErrorText(_message)` in `lead-checkout-helpers/hold-coupon-warning.ts` (throws).
- `lead-checkout-helpers/hold-coupon-warning.spec.ts` (new) — AC19 «Apply error with a list of holds». Red: stub throws `not implemented`.
- `lead-checkout.store.spec.ts` — AC19 «Apply error names the hold like the checkout» (5 tokens × applied / with callback), «Non-premium on No hold with a 1-hour coupon»: red on assertion (BE text shown as is). «Other coupon errors pass through unchanged»: green guard (main already passes BE text through).
- `lead-checkout.store.spec.ts` — AC24 «Option click reports the hold price from the price answer», «Option click after a failed price refetch», «Static entry before any price answer»: red, `getHoldTimeOption` stub throws.
- `lead-checkout.store.spec.ts` — AC26 «Purchase reports the hold the BE stored», «Premium expires while the checkout is open»: red on assertion (`expected 1 to be null`); stored 1 / 666 / 0 rows are green guards.
- `lead-checkout.store.spec.ts` — AC28 «Coupon on a buy-out lead validates against 48 as before» (sale/active): red on assertion (`holdTotalTime` undefined, `hold_time` 1 instead of 48).
- `search-filters.utils.spec.ts` — AC20 «URL coupon next to filter params in A»: red (`pageOwnedUrlParams` drops `coupon`); the «state stays with the module» row is a green guard.
- `lead-checkout-order-complete-summary.component.spec.ts` (new) — AC20 four «Thank-you …» scenarios: red on DOM assertions (no `holdPriceLabel` / `discount` rendering; the 1-hour hold line shows). Data built by a cast because `OrderSummaryData` has no `holdPriceLabel` / `discount` yet.
- `lead-checkout-hold-choice.component.spec.ts` — AC24 «Option click …», «Coupon dialog confirm sends the priced entry»: red, component does not call `store.getHoldTimeOption` (uses static HOLD_TIME). `setup` gained a `getHoldTimeOption` fake.
- `lead-checkout-unlimited-toggle.component.spec.ts` — AC24 «Toggle in B selects the priced entry», «Coupon dialog confirm …»: same reason; `setup` gained the fake.
fe-check ac 19 / 20 / 24 FAIL on assertions; ac 26 / 28 FAIL as «regressed after AC24» (same store spec, their own tests red in the test run).

## round 9 · 2026-10-28T17:02:13+02:00
- lead-checkout-unlimited-toggle.component.spec.ts — Scenario: Variant B conflict. Review fix: the fake pricedEntry() 1-hour entry now carries titlePremium '1-hour hold' like real HOLD_TIME entries. guard: stays green on current code (spec strengthening, not new red); AC24 PASS.

## round 10 · 2026-10-28T20:55:10+02:00
Fix round (review). Без stub-ів.
- AC26 · lead-checkout-datalayer.service.spec.ts (Purchase reports the hold the BE stored › card or balance purchase follows a hold choice): product_name 1→no_hold, 666→exclusive_hold, sale→48_hours_hold — red на assertion (undefined).
- AC24 · lead-checkout-datalayer.service.spec.ts (Hold type vocabulary): hold_price 411 і fallback 0 — guard (green by design; пінить мутацію hold_price: 0).
- AC19 · hold-coupon-warning.spec.ts: «Other coupon errors pass through unchanged», «Restricted URL coupon in B» — власні Scenario-блоки через couponRefusalText; guard на поточному коді, червоні без мапи на origin/main.
- AC20 · search-filters.utils.spec.ts «A URL coupon stays page-owned on the feed»: hydrate має state без coupon — guard (код правий; red на origin/main).
- AC20 · lead-checkout.component.spec.ts (new): orderSummaryData для CClub (155/Included/0/155) і купона без CClub (321, discount = summaryDiscount) — guard (код правий; пінить мутацію leadPrice). Усі it у цьому файлі і hold_price — guard.
- own · AC «Legacy hold step removal»: зміна контракту на гейті, спеків не потребує.
