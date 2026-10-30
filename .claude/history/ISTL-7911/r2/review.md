## round 1 · 2026-10-27T21:42:44+02:00 · tree d5f1fc4021cadcca9fc8cfc73a4433f08e9b6224 · panel

blocking 5 · total 35 · refuted 0 · coderabbit: READY: coderabbit — 2 findings (0 critical, 0 major, 2 minor or less) · clean: security

- 🔴 [correctness, coderabbit] `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:467` — switchCouponLockedLine: якщо збій стається після звільнення купона (на PATCH hold або на повторному selectLineCoupon), стан cart не перезавантажується. Локально рядок лишається на 48, на сервері він уже 666 і без купона, а checkout заблоковано
  - failing-input: Cart line: status 'active', lead_status_snapshot 'exclusive', hold_total_time 48, coupon_locked_by_hold true, applied_coupon_source 'manual', coupon_code 'HOLD48' (coupon lead_hold_time [48]). loadCart → normalizeLegacyHolds → selectLineCoupon(id,null) 200 → updateItemOptions(666) 200 → selectLineCoupon(id,'HOLD48') 422 → store.cart() line still hold_total_time 48, isCheckoutBlockedByHold() === true, coupon gone.
  - fix: Після кроку release завжди синхронізувати стан із сервером, і при успіху, і при помилці. Наприклад, на помилці пізніших кроків робити `catchError(err => cartService.getCart(company()).pipe(tap(cart => patchState(store, seedCartState(cart))), finalize(() => fail(id, err))))`, або перед fail просто викликати loadCart. Тоді рядок покаже фактичний hold 666, блок зніметься, а повідомлення варто уточнити: купон не підходить до Unlimited hold.
- 🔴 [rxjs-signals] `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1514` — Голий `.subscribe()` на `resolveCheckoutExclusiveVariant()` у `withHooks.onInit` компонентного `LeadCheckoutStore` не має teardown. Підписка живе довше за чекаут, тому флаг оцінюється (і exposure відправляється) вже після закриття діалогу.
  - failing-input: Залогінений користувач відкриває exclusive-чекаут, поки GrowthBook ще не завантажив definitions (повільна мережа). Протягом < 5 с закриває діалог через ESC. Після цього приходять definitions: `ready$` емітить, виконується `getFeatureValue('checkout_exclusive_variant')` (exposure), і `store.applyCheckoutVariant` викликається на знищеному store.
  - fix: Інжектити `DestroyRef` у фабриці `withHooks` (`destroyRef = inject(DestroyRef)`) і писати `.pipe(takeUntilDestroyed(destroyRef)).subscribe(...)`, прибравши зайвий `take(1)`. Ще краще перетворити це на `rxMethod<void>` у `withMethods` (switchMap на `resolveCheckoutExclusiveVariant()`), тоді життєвий цикл буде прив'язаний до store автоматично. Також варто додати spec: «destroy до резолву → applyCheckoutVariant/getFeatureValue не викликаються».
- 🔴 [a11y] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.scss:97` — Радіокнопки вибору hold не мають видимого focus ring.
  - failing-input: Відкрити крок lead-hold (варіант A), Tab до групи radio — жодного видимого індикатора фокуса на `.lead-checkout-hold-choice__radio` чи його `__option`.
  - fix: Додати `&:focus-visible { outline: 2px solid #cc0000; outline-offset: 2px; }` для `__radio`, або `&__option:has(:focus-visible)` з outline на картці.
- 🔴 [a11y] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.scss:21` — Чекбокс Unlimited-перемикача (варіант B) не має видимого focus ring.
  - failing-input: Крок payment у варіанті B, Tab до `[data-testid=checkout-unlimited-toggle]` — фокус не видно.
  - fix: Додати `&:focus-visible { outline: 2px solid #cc0000; outline-offset: 2px; }` до `&__checkbox`.
- 🔴 [requirements] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.ts:54` — AC19 · Варіант B: діалог купона при знятті галочки для premium-користувача каже «No hold» замість «1-hour hold»
  - failing-input: Premium-користувач (company owner premium_end у майбутньому), exclusive-лід, checkout_exclusive_variant = true (B). Застосовано купон із lead_hold_time = [666]. Користувач знімає галочку «Add unlimited hold», і showSure отримує текст 'Your coupon "<strong>CODE</strong>" is not valid for No hold. ...' замість '... not valid for 1-hour hold. ...'
  - fix: Для holdTimeValue 1 брати підпис за premium, як у `holdChoiceOptions`: `store.isPremium() ? (holdTime.titlePremium ?? holdTime.title) : holdTime.title`. Ще краще винести обчислення підпису в один computed у store, який читають обидва компоненти. Додати сценарій у spec тогла: untick з купоном [666] для premium дає «1-hour hold», для не-premium дає «No hold».
- 🟡 [correctness] `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:167` — withUnlimitedHold (add): при частковому збої catchError повертає вихідний `res`, хоча сервер уже змінив рядок (купон знято, hold, можливо, 666). Тому minicart і toast показують застарілу ціну та купон
  - failing-input: add(lead) → addItem returns item {hold_total_time 48, coupon_locked_by_hold true, applied_coupon_source 'manual', coupon_code 'X'} → selectLineCoupon(null) 200 → updateItemOptions 500 → minicart shows res.summary.total_charge with coupon X applied; analytics cart_coupon_apply_click success for X.
  - fix: Якщо release уже пройшов, у catchError брати актуальний стан: getCart або summary з відповіді release. Подію coupon success відправляти тільки коли фінальний item справді має coupon_code.
- 🟡 [correctness] `src/app/shared/components/lead-checkout/lead-checkout.store.ts:324` — У гілці A selectedHoldTime тепер null до вибору, тому getCouponByCode і applyCouponWithCallback шлють `holdTotalTime: undefined`, хоча раніше йшло '48', а priceFilter.hold_time = 1
  - failing-input: Authenticated exclusive checkout, variant A, URL ?coupon=CODE з lead_hold_time [666] → GET coupon by code without holdTotalTime while price request uses hold_time 1.
  - fix: У coupon.feature fallback на `store.priceFilter()?.hold_time`: `holdTotalTime: (store.selectedHoldTime()?.holdTimeValue ?? store.priceFilter()?.hold_time)?.toString()`.
- 🟡 [correctness] `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1512` — Підписка на resolveCheckoutExclusiveVariant в onInit не прив'язана до знищення store. Якщо checkout закрити до резолву (до 5 с), колбек викличе applyCheckoutVariant і getLeadPrice на вже знищеному store
  - failing-input: Open exclusive checkout with GrowthBook definitions not loaded → close modal within 1s → after timeout (5000ms) callback runs applyCheckoutVariant('fallback') + loadInitialPrice on destroyed store.
  - fix: Додати `takeUntilDestroyed()` (або DestroyRef з inject) у pipe перед subscribe.
- 🟡 [correctness] `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:98` — isSwitchableLegacyHold (на ньому тримається блок checkout) ширший за набір рядків, які normalizeLegacyHolds справді перемикає. Locked-рядок з source 'none' або 'manual' без коду блокує checkout назавжди
  - failing-input: Cart line {status 'active', lead_status_snapshot 'exclusive', hold_total_time 48, coupon_locked_by_hold true, applied_coupon_source 'none', coupon_code null} → normalizeLegacyHolds returns EMPTY, isCheckoutBlockedByHold() stays true.
  - fix: Визначати 'switchable' в одному місці: перенести умову пропуску з normalizeLegacyHolds у isSwitchableLegacyHold (locked → switchable тільки якщо source 'manual' і є код) і використовувати її в обох місцях.
- 🟡 [rxjs-signals] `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:538` — `effect()` пише стан (`patchState(store, { holdScanPending: false })`) і запускає `normalizeLegacyHolds()`. Це флаг-тригер через effect замість прямого виклику з потоку `loadCart`/apply.
  - fix: Прибрати `holdScanPending` і effect. Викликати `store.normalizeLegacyHolds()` прямо з `loadCart` next (якщо `!store.isApplyingCode()`) і після завершення `applyCode` (success/error). Інший варіант: зробити `normalizeLegacyHolds` rxMethod, що приймає `computed(() => cartLoaded && !isApplyingCode)` як вхідний сигнал.
- 🟡 [rxjs-signals] `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:476` — `normalizeLegacyHolds` через внутрішній `mergeMap` паралельно шле PATCH `hold_total_time` для всіх 48h-рядків одного кошика, а кожна відповідь записує свій `cart.summary` через `replaceCartItem`. Відповіді, що приходять не по порядку, залишають застарілий total.
  - failing-input: Кошик з двома звичайними (без manual-купона) рядками з `hold_total_time: 48`. Відкриваємо сторінку кошика: два PATCH летять одночасно, відповідь на PATCH рядка B приходить першою, на PATCH рядка A другою. Підсумковий `store.summary()` береться з відповіді A і не враховує unlimited-ціну рядка B.
  - fix: Внутрішній `mergeMap(line => ...)` замінити на `concatMap`, щоб PATCH одного кошика йшли по черзі, а остання відповідь несла актуальний summary. Альтернатива: після завершення всіх перемикань (`toArray()`/`finalize`) один раз перечитати `getCart` і зробити seed.
- 🟡 [a11y] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.html:8` — Група radio не оголошена як група, а доступне ім'я кожного radio — увесь вміст картки.
  - fix: Обернути в `role="radiogroup" aria-labelledby=<id h3>`. Для radio дати `aria-label` з назвою та ціною, а bullets зв'язати через `aria-describedby`. Для іконок додати sr-only «Included»/«Not included».
- 🟡 [a11y] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.html:21` — data-testid стоїть на label, а не на інтерактивному radio.
  - fix: Перенести або продублювати data-testid на `input.lead-checkout-hold-choice__radio`.
- 🟡 [a11y] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.html:22` — Підказка про ціну/умови не прив'язана до чекбокса, зміна цін і стану не озвучується.
  - fix: Додати `id` до hint і `aria-describedby` на input. Обгорнути ціну в `aria-live="polite"` або додати `aria-busy` на час skeleton.
- 🟡 [a11y] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-header/lead-checkout-header.component.html:9` — Кнопка закриття з іконкою не має aria-label.
  - fix: Додати `aria-label="Close checkout"` та `data-testid`.
- 🟡 [rules-conformance] `src/app/core/services/growthbook.service.spec.ts:234` — Коментар у коді містить номер тікета ISTL-7911
  - fix: Прибрати `ISTL-7911:` з трьох коментарів, лишивши лише WHY.
- 🟡 [rules-conformance] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-buy-out-lead/lead-checkout-buy-out-lead.component.scss:123` — Новий calc(), селектор за тегом, закоментований код і український коментар у щойно заповненому SCSS
  - fix: Замінити calc на 16px, прибрати закоментований код і дубль cursor, англійський WHY-коментар або видалити його. Клас на радіо замість `input[type='radio']`.
- 🟡 [rules-conformance] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-buy-out-lead/lead-checkout-buy-out-lead.component.scss:5` — Захардкоджені hex, що дублюють наявні токени (hexAudit)
  - fix: Замінити перелічені hex на токени.
- 🟡 [rules-conformance] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.scss:22` — Захардкоджені hex, що дублюють наявні токени (hexAudit)
  - fix: Замінити на токени, прибрати font-family.
- 🟡 [rules-conformance] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.scss:6` — Захардкоджені hex, що дублюють наявні токени (hexAudit)
  - fix: Замінити на токени.
- 🟡 [rules-conformance] `src/app/core/services/growthbook.service.ts:188` — Поле класу з inject() оголошене посеред методів
  - fix: Перенести поле до блоку інших `inject()`-полів на початку класу.
- 🟡 [rules-conformance] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.html:14` — Магічне 666 у шаблоні та ще дві копії константи unlimited hold
  - fix: Взяти одну експортовану константу з lead-checkout-enums/hold-time.ts, а testid віддати з `holdChoiceOptions` або обчислити в компоненті.
- 🟡 [rules-conformance] `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1413` — Зайвий computed `checkoutVariantLabel` дублює стан `checkoutVariant`
  - fix: Видалити `checkoutVariantLabel` і читати `checkoutVariant()` скрізь; для toggle ввести окреме явне обчислення або одну назву.
- 🟡 [rules-conformance] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-header/lead-checkout-header.component.html:50` — Нова кнопка Cancel без data-testid
  - fix: Додати `data-testid="checkout-header-cancel"`.
- 🟡 [rules-conformance] `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:74` — Багаторядкові блоки коментарів замість однієї короткої WHY-лінії
  - fix: Скоротити до однієї лінії WHY, прибрати коментарі, що переказують код.
- 🟡 [ui-parity] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-header/lead-checkout-header.component.html:47` — На кроці lead-hold на мобільному кнопка Cancel є окремим flex-дитям між logo та right, тому при space-between опиняється посередині шапки.
  - failing-input: Мобільний viewport ≤991px (напр. 360px), крок lead-hold: шапка = logo, Cancel, right (50%) при justify-content: space-between.
  - fix: Поставити Cancel і logo в одну групу (напр. сховати `__left` повністю на hold-кроці як на payment, `__left--hold`, або загорнути їх в один контейнер) і дати `__right` flex:0 1 auto замість width:50% на мобільному, щоб Cancel стояв ліворуч як на payment-кроці.
- 🟡 [spec-quality] `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts:106` — Фейки сервісів (leadsFake, growthBookFake, couponsFake, datalayerFake) — нетиповані об'єктні літерали, що передаються через `useValue`
  - fix: Типізувати фейки: `const growthBookFake = { ... } satisfies Partial<Mocked<GrowthBookService>>` або `Mocked<Pick<GrowthBookService, 'resolveCheckoutExclusiveVariant'>>` тощо; те саме для storeFake/datalayerFake/dialogFake у компонентних спеках.
- 🟡 [spec-quality] `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.spec.ts:46` — storeFake/datalayerFake/dialogFake нетиповані; те саме у header (16, 136), unlimited-toggle (27, 39, 40), order-summary (75), cart-summary (51), cart-item-options (30, 35), cart-item-promos (29)
  - fix: Обгорнути у `Mocked<Pick<...>>` / `satisfies Partial<...>` для публічних членів, які реально читає шаблон.
- 🟡 [spec-quality] `src/app/shared/components/shopping-cart/leads-cart/cart.store.spec.ts:101` — cartService — нетипізований і занадто розумний фейк: stateful-«бекенд» (`server.items`, `replace`, умови купона з `couponValidFor666`) перевідтворює серверну логіку
  - fix: Типізувати `cartService` через `Mocked<Pick<CartService,'getCart'|'updateItemOptions'|'selectLineCoupon'>>` і лишити в стенді тільки те, що потрібне для перевірки послідовності викликів.
- 🟡 [spec-quality, spec-tamper] `src/app/core/services/growthbook.service.spec.ts:391` — `window.dataLayer = { push } as never` — безтиповий каст у новому сценарії «Failed init»
  - fix: Типізувати як `Pick<typeof window.dataLayer,'push'>`-сумісний об'єкт або використати `vi.spyOn(window.dataLayer, 'push')`.
- 🟡 [spec-tamper] `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts:260` — Після заморозки додано 3 сценарії (47→50): active lead не читає прапорець, вибір Unlimited перезавантажує ціну, fallback рендерить layout A
- 🟡 [spec-delta] `.claude/work/ISTL-7911/scenarios.md:347` — Рядок spec map «Cart checkout smoke · Unlimited line reaches the payment step» (AC35) не має відповідного Requirement/Scenario у ADDED-дельті.
  - fix: Або додати сценарій «Unlimited line reaches the payment step» до Requirement «Cart legacy 48h auto-switch», або явно позначити рядок як «Поза AC» (own, без сценарію) у плані.
- 🟡 [spec-delta] `.claude/work/ISTL-7911/scenarios.md:183` — Requirement «Unchanged checkout flows» дублює наміри, які вже покриті іншими ADDED-вимогами.
  - fix: Звести «Unchanged checkout flows» до посилання на сценарії вище або прибрати дублі. Інакше додати під цю вимогу сценарій для is_hold_period_hide.
- 🟡 [spec-delta] `.claude/work/ISTL-7911/scenarios.md:4` — Перевірка дельти: фантомних правок і незадекларованих регресій нема. Це новий capability-seed, усе ADDED.
  - fix: Дій не потрібно.
- 🟡 [coderabbit] `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1399` — CodeRabbit (minor): Round and format the unlimited-hold delta before it is shown.
  - fix:      const unlimitedHoldDelta = computed<number | null>(() => {
       const prices = store.leadPrices();
       if (!prices) return null;
-      return Math.max((prices.hold_time_exclusive_price ?? 0) - (prices.sale_price ?? 0), 0);
+      const delta = (prices.hold_time_exclusive_price ?? 0) - (prices.sale_price ?? 0);
+      return Math.max(Math.round(delta * 100) / 100, 0);
     });
     const unlimitedHoldPriceLabel = computed<string | null>(() => {
       const delta = unlimitedHoldDelta();
       if (delta === null) return null;
-      if (delta > 0) return `+$${delta}`;
+      if (delta > 0) return `+${formatPaymentAmount(delta)}`;


## round 2 · 2026-10-28T08:41:24+02:00 · tree 7a799f04e701756773a2dcba09156e75fc820244 · reviewer
Дельта раунду виправлень 2 (d5f1fc40..7a799f04), один рецензент. Verify раунд 2: PASS, 32/32, e2e тікета PASS.

### Repro re-check
Виправлено 13 із 13 входів раунду 2 (AC1, AC8, AC14 ×2, AC19, AC27 ×2, AC29, header Cancel, cart.store.ts:467/167/476, cart.helpers.ts:98). AC19 store.ts:324 зняли на гейті раунду 1.

### Blocking
- 🔴 `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:511` — регресія через заміну mergeMap → concatMap: рядки 48h, що чекають у черзі, не заблоковані, а черга працює зі старим snapshot. Через це вибір «1 Hour» перезаписується на 666, а на видалений рядок летить PATCH і падає 404.
- 🔴 `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts:325` — тест «Price and discount no longer know 48» ослаблено: з makePrices прибрали `hold_time_48h_price`, і регресію він більше не ловить.
- 🔴 `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:487` — (піднято з non-blocking: до входу доходить користувач) після release + 422 на повторному застосуванні купона показується загальне «Could not update lead options», хоча рядок уже став Unlimited без купона.

### Non-blocking
- `lead-checkout-unlimited-toggle.component.ts:49` — підпис дублює holdChoiceOptions зі store.

### Verified OK
take(1) прибрано без повторних викликів; ignoreElements + finalize(fail) викликає fail рівно раз; header ≤991; toggle grid лише ≤991; переписаний тест «Release chain stops» узгоджено (AC31).

## round 3 · 2026-10-28T09:19:27+02:00 · tree 99dcbf1eeb5723a9bf74a3118cdbe5bb90441cba · reviewer
Дельта раунду виправлень 3 (7a799f04..99dcbf1e), один рецензент. Verify раунд 3: PASS, 7 з 7 рядків, решту перенесено; e2e кошика й FLOW-06 були ENV-SKIP (вікно публікації відкривається о 13:00 за Києвом), тому їх перевірено вручну.

### Repro re-check
- AC31 `cart.store.ts:511` — виправлено, рядки в черзі блокуються одразу, `holdSwitchingIds` знімається на всіх шляхах.
- AC31 `cart.store.ts:487` — виправлено для 422 від re-apply; не можна сказати, що буде, коли 422 приходить з `error.message`.
- AC27 `lead-checkout.store.spec.ts:325` — виправлено.
- AC30 `leads-cart-item-options.component.ts:124` — виправлено частково, див. Blocking.

### Blocking
- 🔴 `src/app/shared/components/shopping-cart/leads-cart-item-options/leads-cart-item-options.component.ts:130` — ціна тіра береться з купоном, а базова ціна — без купона, через що підпис неправдивий. Купон −50% (coupon_price 95, snapshot 100/189) дає «1 Hour free · Unlimited free». CClub на 1 Hour бачить «Unlimited +$89». Spec :54-72 перевіряє лише not '+$89'.
- 🔴 `src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:496` — `isUnprocessable` спрацьовує і на 422 від PATCH 666: рядок лишається на 48, а повідомлення каже «coupon removed for Unlimited».
- 🔴 `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.scss:9` — (user) на ≤991px `padding-top: 0`, і заголовок прилипає до лінії степера, тоді як gap між підзаголовком і картками 20.

### Non-blocking
- `cart.store.spec.ts:539` — немає тесту на 422 з `error.message` від BE.

### Pre-existing
- `cart.store.ts:430` lazy `company()` під час черги; `cart.store.ts:508` зміна користувача під час ланцюжка купона — не чіпаємо.

## round 4 · 2026-10-28T09:43:14+02:00 · tree c5bfa8b3ed1364a8bf664edb0d9bacd50a59b4dc · reviewer
Дельта раунду виправлень 4 (99dcbf1e..c5bfa8b3), один рецензент. Verify раунд 4: PASS, усі 19 рядків вручну. Власні e2e тікета (checkout-variant.spec, cart-hold-options.spec) — ENV-SKIP: вікно публікації відкривається о 13:00 за Києвом; smoke FLOW-01/02 зелені.

### Repro re-check
- AC29 `lead-checkout-hold-choice.component.scss:9` — виправлено, без подвійного відступу, desktop без змін.
- AC30 `leads-cart-item-options.component.ts:129` — виправлено (на лінії з купоном підпис порожній, без купона — різниця зі snapshot).
- AC31 `cart.store.ts:488-511` — виправлено (`switched` окремо для кожної лінії).

### Blocking
- немає.

### Non-blocking
- немає.


## round 5 · 2026-10-28T18:49:12+02:00 · tree 5fa1a012d29dd471c45cc48d428ab5baa9106411 · panel

## Review (panel · 10 dimensions · bundle-based · + CodeRabbit)

CodeRabbit: `READY: coderabbit — 0 findings (0 critical, 0 major, 0 minor or less)`

### 🔴 Blocking (must fix — confirmed by an independent refuter)
- `src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.spec.ts:94` — AC24: поле hold_price події cart_lead_hold_option_click ніде не перевіряється — видалення `hold_price: holdTime.price ?? 0` не завалить жодного спека. → Це ключова зміна r2 для AC24, але вихідний payload ніде не asserted. Сценарій 'Hold type vocabulary' перевіряє лише event_name і hold_type. Store-спеки (`getHoldTimeOption(666)?.price` = 411) доводять лише, що store рахує ціну. Спеки компонентів hold-choice і toggle підміняють store через `getHoldTimeOption: vi.fn(() => pricedEntry(value))`, а datalayer замінюють мок-функцією. Тобто останній крок ланцюга (price -> hold_price у dataLayer) не покритий. Порушує правило 'outbound payload shape' з tdd-bdd.md. → **failing input:** Видалити `hold_price: holdTime.price ?? 0` з cartLeadHoldOptionClick у lead-checkout-datalayer.service.ts (рядок 73) або замінити на `hold_price: 0`: всі спеки лишаються зеленими. → **fix:** У `Scenario: Hold type vocabulary` викликати `service.cartLeadHoldOptionClick({ ...holdTime(666), price: 411 })` і перевірити `eventProperties(datalayer)['hold_price']` = 411. Додати рядок для ціни undefined -> 0. _[spec-quality]_
- `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts:266` — Вимога «Legacy hold step removal» (сценарій «No leftovers») не оголошена як MODIFIED, але r2 ламає її grep і міняє команду перевірки лише в spec map. → Живий spec.md:275 вимагає, щоб grep `holdTimeValue: 48|48-hour hold|…` у `src/app/shared/components/lead-checkout/**` дав 0 збігів. Дельта (scenarios.md) не має «### Requirement: Legacy hold step removal» ні під MODIFIED, ні під REMOVED. Рядок 159 spec map мовчки замінює команду: `rg "48-hour hold" … -g '!**/lead-checkout-helpers/**'`, а в Assert via дописує виняток «дозволено лише в мапі hold-coupon-warning.ts». Це незадекларована зміна контракту, яка проходить повз підпис людини. Виняток до того ж не покриває реальні збіги. У вихідному коді літералу «48-hour hold» нема: `hold-coupon-warning.ts` збирає його через `${hours}-hour hold`. Літерал є в назвах тестів `lead-checkout.store.spec.ts` (:266, :281, :310, :877, :952, :1013). Ці файли лежать у `lead-checkout/**` поза helpers. Отже і живий grep з spec.md:275, і змінений grep із рядка 159 дають збіги, а очікується «0 збігів». Перевірка `check` у verify буде червоною. → **failing input:** `rg -n "48-hour hold" src/app/shared/components/lead-checkout -g '!**/lead-checkout-helpers/**'` повертає `lead-checkout.store.spec.ts:266,281,310,877,952,1013` (потрібно 0). Незмінений grep зі spec.md:275 додатково повертає `lead-checkout-helpers/hold-coupon-warning.spec.ts:21,29`. → **fix:** Додати до scenarios.md `## MODIFIED Requirements` → `### Requirement: Legacy hold step removal` з повним текстом вимоги, `_Was:_` і сценарієм «No leftovers» зі змінною командою. Команда має або обмежуватися не-spec файлами (`-g '!**/*.spec.ts'`), або перейменувати заголовки тестів у store.spec.ts без літералу «48-hour hold». Прибрати з Assert via хибне твердження, що літерал живе в hold-coupon-warning.ts. Той самий grep застосувати до `holdTimeValue: 48` і решти патернів. _[spec-delta]_

### 🟡 Non-blocking (optional — recorded, fixed only if the gate picks it; NOT adversarially refuted)
- `src/app/modules/search-filters/utils/search-filters.utils.spec.ts:888` — Тест AC20 покриває лише `pageOwnedUrlParams`; друга дія `URL_PAGE_OWNED_KEYS` (coupon у deny-списку `hydrateUrlFilters`) спеком не зафіксована. → Ключ 'coupon' додано в `URL_PAGE_OWNED_KEYS`, який використовують дві функції. Спек перевіряє тільки `pageOwnedUrlParams`. Для config 'leads' (без urlKeys) `hydrateUrlFilters` відкидає coupon саме через цей список, тож якщо прибрати його з denied, coupon із URL потрапить у фільтри feed, а спеки цього не помітять. → **failing input:** Прибрати `...URL_PAGE_OWNED_KEYS` з `denied` у hydrateUrlFilters: усі спеки зелені, а `?coupon=X` стає значенням фільтра. → **fix:** Додати в той самий describe: `expect(hydrateUrlFilters({ state: 'TX', coupon: 'CODE' }, configOf('leads'), [])).not.toHaveProperty('coupon')`. _[spec-quality]_
- `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts:1275` — Спек 'apply no coupon when the backend refuses it for a 666-only coupon' (AC28) завершується слабким `expect(store.couponError()).toBeTruthy()`. → Для buy-out ліда помилка містить токен 'Exclusive', який тепер має перетворюватись на 'Unlimited hold' (AC19). Спек приймає будь-який непорожній текст, тож мапінг у buy-out гілці не перевіряється. Це нова поведінка r2 у тому ж сценарії. → **failing input:** couponError() = 'foo' — тест зелений. → **fix:** Замінити на `toBe('This coupon only applies to leads with a hold time of Unlimited hold.')`. _[spec-quality]_
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-unlimited-toggle/lead-checkout-unlimited-toggle.component.spec.ts:53` — storeFake у спеках toggle і hold-choice — нетипізований об'єкт-літерал, а `price: 411` у `pricedEntry` є значенням, яке сам фейк і підставив. → Ці утверджения (`objectContaining({ price: 411 })`, 'priced 411') сертифікують фейк, а не юніт: компонент лише передає отриманий об'єкт далі. Реальне обчислення ціни покрите в store.spec. Фейк без Mocked<Pick<Store,...>> може непомітно розійтись із сигнатурою `getHoldTimeOption`, змінену в r2. → **fix:** Типізувати як `Mocked<Pick<InstanceType<typeof LeadCheckoutStore>, 'getHoldTimeOption' | 'setHoldTime' | ...>>`. Основний доказ 'entry передається як є' (`toBe(entry)`) залишити. _[spec-quality]_
- `src/app/shared/components/lead-checkout/lead-checkout.component.ts:102` — Логіку `orderSummaryData` для thank-you (AC20 · пункт 6: ціна CClub, `holdPriceLabel`, `discount`) не покриває жоден unit-тест: обіцяного spec map файлу `lead-checkout.component.spec.ts` немає → Рядки 131 і 134 у scenarios.md закріплюють `orderSummaryData()` = `{leadPrice: 155, holdPriceLabel: 'Included', discount: 0, totalPrice: 155}` для CClub і очікуваний discount без CClub за `src/app/shared/components/lead-checkout/lead-checkout.component.spec.ts` (new). Такого файлу немає ні в diff, ні у worktree: у теці лежать лише `lead-checkout.store.spec.ts` і `lead-checkout-datalayer.service.spec.ts`. Новий `lead-checkout-order-complete-summary.component.spec.ts` перевіряє тільки рендер готового `OrderSummaryData`, переданого як input. Тож сам фікс із lead-checkout.component.ts:107-124 перевіряють лише руками (verify·manual): гілку `isCouponClubActive() ? leadPrice() : originalPrice() || leadPrice()`, передачу `unlimitedHoldPriceLabel()` і вибір `summaryDiscount()`/`discountValue()` за статусом. Якщо гілку CClub приберуть, жоден unit-тест не впаде. Сама поведінка реалізована правильно: thank-you бере ті самі значення, що й checkout summary (lead-checkout-order-summary.component.ts:35 так само використовує `summaryDiscount` для exclusive). Тому знахідка non-blocking. Друга дрібниця: Then у рядку 134 каже `discount = store.discountValue()`, а код для exclusive передає `summaryDiscount()`. Це відповідає checkout summary, і саме так виходить, що лід + холд − знижка = Total, але рядок контракту з кодом не збігається. → **failing input:** Замінити lead-checkout.component.ts:107-109 на `leadPrice: this.store.originalPrice() || this.store.leadPrice()`. Тоді thank-you для CClub знову показує $235 замість $155, а жоден unit-тест не червоніє. → **fix:** Додати `lead-checkout.component.spec.ts` з `describe('Scenario: Thank-you matches the checkout for Coupon Club')` і сценарієм для купона на Unlimited без CClub. Тест має проганяти `orderSummaryData()` через фейк store (CClub: leadPrice 155, originalPrice 235, label 'Included'; без CClub: originalPrice 321, summaryDiscount 41) і перевіряти форму об'єкта. Then у рядку 134 scenarios.md привести до `summaryDiscount`. _[requirements]_

### 🟣 Pre-existing (not caused by this diff — fix in this ticket or drop)
- `src/app/shared/components/lead-checkout/features/analytics.feature.ts:206` — `trackPurchase` завжди виходить на `if (!order?._id) return`, тож правки r2 тут (product_name '48_hours_hold' для buy-out, `hold_total_time: order.hold_total_time ?? null`) ніколи не потрапляють у dataLayer → Єдиний виклик `trackPurchase` — у `lead-checkout-google-pay.component.ts:56`. Він стоїть ПЕРЕД `store.handleGooglePaySuccess(res)` (:59), а `completedOrder` записується лише всередині `handleGooglePaySuccess` (`lead-checkout.store.ts:1356`). Тому в момент виклику `store.completedOrder()` дорівнює null, і подія не відправляється. Картковий шлях `trackPurchase` не викликає зовсім. Реальна подія `purchase` іде з `LeadCheckoutDatalayerService.checkoutSubmitPaymentSuccess`, і там `product_name` немає взагалі. Отже, частина AC28 про purchase-подію з `product_name "48_hours_hold"` (plan, крок 11) і дубль AC26 у цьому файлі — мертвий код. Такий самий порядок викликів був і до тікета (старий `webSocketSubscribe`), тому це pre-existing. AC26 все одно виконано через `lead-checkout-datalayer.service.ts:193`. → **failing input:** Google/Apple Pay на sale-ліді: WS `leads/google_apple_pay/stripe_response` приходить, `trackPurchase` викликається при `completedOrder() === null` і повертається без події; у dataLayer тільки `purchase` від datalayer-сервісу, без `product_name`. → **fix:** Викликати `store.handleGooglePaySuccess(res)` до `store.trackPurchase(...)` або прибрати `trackPurchase` як дубль. Якщо `product_name` для buy-out справді потрібен, додати його в `checkoutSubmitPaymentSuccess`; інакше крок 11 плану не має ефекту в рантаймі. _[correctness]_

### Dimensions clean
- rxjs-signals, security, a11y, rules-conformance, ui-parity, spec-tamper, coderabbit



## round 6 · 2026-10-28T21:32:12+02:00 · tree 729a1adeb8d9d3907dc4c21906a575e1dd2a730e · reviewer

Фікс-раунд 6 (дельта 5fa1a012 → 729a1ade). Блокуючих немає; усі 6 пунктів закриті.

### Repro re-check
- `hold-coupon-warning.spec.ts` (AC19) — fixed — `hold-coupon-warning.ts:29`: «Other coupon errors pass through unchanged» червоніє без перевірки статусу; «Restricted URL coupon in B» — без мапи токенів (:9-15).
- `lead-checkout.component.ts:102` (AC20) — fixed — новий `lead-checkout.component.spec.ts`: CClub leadPrice 155 vs 235, discount 41 vs 32, sale discountValue; мутації :107-109 / :121-124 червоні.
- `search-filters.utils.spec.ts:888` (AC20) — fixed — `search-filters.utils.ts:770`: без `...URL_PAGE_OWNED_KEYS` новий тест (spec :904-918) червоний.
- `lead-checkout-datalayer.service.spec.ts:94` (AC24) — fixed — `lead-checkout-datalayer.service.ts:78`: hold_price 411 / 0 закріплено (spec :107-126).
- `analytics.feature.ts:206` (AC26) — fixed — `lead-checkout-datalayer.service.ts:188-190, :196`: checkoutSubmitPaymentSuccess шле product_name (no_hold / exclusive_hold / 48_hours_hold); спеки :204-225.
- `lead-checkout.store.spec.ts:266` (own) — fixed — змінена команда (MODIFIED «Legacy hold step removal»): rg exit 1, test exit 0.

### Blocking (must fix)
- немає

### Non-blocking
- немає (storeFake у lead-checkout.component.spec.ts нетипізований — не для користувача)

### Verified OK
- дельта лише додає; assertions не послаблені; 17 spec-файлів lead-checkout + order-complete 279/279 green; гостьовий шлях product_name 'lead'.
