## Plan: ISTL-7923 + ISTL-7924 — список лідів і сума до сплати в подіях кошика/чекауту; події з webview застосунку в Customer.io

### Scope
- База коду: воркtree `.worktrees/ISTL-7923` зрізано з `origin/main` (git flow). На `origin/dev` уже лежать **ISTL-7911** (`e7fd9f7a1`: `HOLD_OPTIONS` = лише 1 і 666, авто-перемикання 48→666 на завантаженні кошика, CClub-locked рядок 48 лишається 48 — living spec `lead-checkout-hold` :321-366) і **ISTL-7853** (`739e0f72c`: `onInit` чекаут-store переписано в `loadInitialPrice` + GrowthBook-варіант B, де перший запит ціни йде з холдом 666 — `origin/dev:lead-checkout.store.ts:1480-1524`; 286 змінених рядків у store, 25 у `coupon.feature.ts`). Рядки нижче — воркtree (main); кожен механізм обрано так, щоб пережити мерж з `dev` (див. Decisions «механізм settle», «гейт holdSwitchingIds»).
- Files to modify:
  - `src/app/shared/components/shopping-cart/cart-datalayer.service.ts` (+ `cart-datalayer.service.spec.ts`) — `pageView()`/`startCheckoutClick()` синхронні, `cart_leads` зі знімка; без `LeadsService`, без кешу
  - `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts` (+ новий `cart.helpers.spec.ts`)
  - `src/app/shared/components/lead-checkout/features/analytics.feature.ts` (+ новий `analytics.feature.spec.ts`) — `trackPaymentPopupView()` + `charged_to_card`, `trackCouponApplied()` з новим payload; тип стану feature розширити `leadPrices: ILeadPrices | null`, `originalPrice: number`
  - `src/app/shared/components/lead-checkout/lead-checkout.store.ts` (`withHooks.onInit` :1302-1320 — settle-ефект `payment_popup_view`, стан `popupViewTracked`; другий settle-ефект `user_added_coupon` зі станом `trackedCouponId`)
  - `src/app/shared/components/lead-checkout/features/coupon.feature.ts` (`getCouponById` error :272-275 — `setIsInitialLoading(false)`)
  - `src/app/shared/components/upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.ts` (`upsaleLeadPopupView` :64-80 — той самий `payment_popup_view` покупки ліда) (+ spec)
  - новий `src/app/shared/utils/lead-card-event-fields.ts` (+ `.spec.ts`)
  - `src/app/shared/utils/lead.utils.ts` (перенесення `transformParamText`), `src/app/pages/leads/leads-list/lead-item/features/lead-item-presentation.feature.ts` (лише імпорт)
- Files to read for context: `leads-cart/cart.store.ts`, `leads-cart/leads-cart.component.ts:98-114`, `leads-cart-summary/leads-cart-summary.component.ts`, `leads-cart-item/leads-cart-item.component.{ts,html}`, `core/interfaces/cart.model.ts`, `core/interfaces/leads.model.ts`, `core/interfaces/provider.model.ts`, `lead-item/components/lead-item-provider-level/provider-view.ts`, `lead-item/components/lead-item-double-verified/double-verified.ts`, `shared/utils/provider-score.utils.ts`, `shared/classes/sources.ts`, `lead-checkout/lead-checkout-enums/hold-time.ts`, `lead-checkout/lead-checkout-components/.../lead-checkout-order-summary-breakdown.component.ts:16-18`, `lead-checkout-payment.component.ts:236`, `lead-checkout-order-summary-coupon.component.ts:90`, `pages/buy-lead/buy-lead.component.ts`, `pages/leads/leads-list/leads-list.component.ts:773-775,1034`, `upsells-offer/upsells-offer.component.ts:290-294`, `core/services/datalayer-events.service.ts`, `core/data-layers/user.data-layer.ts`, `core/services/auth.service.ts`, `shared/components/webview/**`, `core/guards/webview.guard.ts`, `src/index.html:184-221`, `shared/constants/lead-params-ab.ts:91-104`; BE: `ispeedtolead-be/controllers/leads.js:2375-2417`, `istl-monorepo/libs/common/src/coupon-pricing/coupon-pricing.util.ts:42-90`, `istl-monorepo/apps/cart-service/src/modules/cart/cart-coupon-cclub.service.ts:200-224`, `istl-monorepo/libs/common/src/dto/cart/cart-item.dto.ts`, `ispeedtolead-be/utils/leadPrice.js:378-400` (звідки `take_from`), `lead-checkout-order-summary-total.component.ts:14-18`, `coupon.feature.ts:141-189` (`getCouponByCode` — єдиний шлях ручного купона: `lead-checkout-order-summary-coupon.component.ts:90`, `lead-checkout-payment.component.ts:236`)
- Acceptance criteria:
  - AC1 «Кошик із 5 лідів шле 3 в cart_leads, cart_leads_count = 5; з 1 ліда — 1» → this round: `cart-datalayer.service.ts` `pageView()`/`startCheckoutClick()` + чистий будівник `topCartLeads()` у `cart.helpers.ts`; обидві події синхронні й читають `cartStore.items()` на момент виклику
  - AC2 «amount_due і cart_amount_due збігаються з кошиком і чекаутом» → this round: `cartLineAmounts()` у `cart.helpers.ts` (list_price / amount_due / hold_extra з інваріантом amount_due + hold_extra = ціна рядка; холд 1/666, buyout на sale, CClub плоска ціна, ручний купон), `cart_amount_due` = `payableTotal()` («Estimated total», `leads-cart-summary.component.ts:103-104`)
  - AC3 «Те саме на payment_popup_view: учасник CClub, не-учасник з купоном і без» → this round: `analytics.feature.ts` `trackPaymentPopupView()` — `amount_due` = ціна 1-годинного тарифу після автокупона (`leadPrices().sale_price`), `price` — list price (`originalPrice()`), плюс `charged_to_card` = `leadPrices().take_from.card` («Charged to card today», Nane 30.10); подія фаєриться один раз, коли `isInitialLoading() === false && holdTimeLoading() === false` (settle-ефект); під тим самим критерієм — `user_added_coupon` з `amount_due`, `coupon_code`, `lead_id` (Nane 30.10; сьогодні подія не фаєриться — Open question 1)
  - AC4 «payment_popup_view і кожен лід у cart_leads несуть поля картки, in-house і partner» → this round для попапу: `lead-card-event-fields.ts` — 20 полів з `ILead` (стрічка, `/buy-lead/:id`, апсел-лід); для `cart_leads` — варіант B (Nane 30.10): лише те, що є у знімку кошика — `lead_id`, `lead_location`, `lead_type`, `deal_score`, `list_price`, `amount_due`, `hold_extra`, `verification` (з `phone_verified`); жодного поля провайдера й решти полів картки — вони підуть окремим BE-тікетом (не наш); FE лідів не довантажує
  - AC5 «Події видно в activity log Customer.io з новими властивостями» → not FE: тег Customer.io живе в GTM-MLSZKJV (Pavlo), перевірка activity log — Marketing (Nane); FE доводить payload у `window.dataLayer` (★ AC1–AC4); чи тег пересилає ВСІ `event_properties`, а не фіксований перелік змінних, — Open question 4
  - AC6 «Тестовий чекаут із застосунку: lead_buy_click і payment_popup_view на профілі за хвилину» (ISTL-7924 AC1) → this round: діагностика у FE (жодного webview-гейта в коді — Decisions); перша гіпотеза — Pavlo 30.10: тригер тега вимагає `event_properties` І «залогіненого» юзера, у webview `user_initialize` може стати в dataLayer пізніше за події — ручна перевірка в емульованому webview читає саме порядок `user_initialize` → `lead_buy_click`/`payment_popup_view` і `user_id` у кожній події (прийнято як головний тест на plan gate 30.10), плюс перевірка людини в activity log Customer.io
  - AC7 «Інші події із застосунку (leadfeed_page_view, lead_view) теж на профілі» (ISTL-7924 AC2) → this round: та сама діагностика і той самий порядок-чек, той самий прийнятий ручний доказ (plan gate 30.10)
  - AC8 «Події лягають на той самий профіль, що й веб, без дублікатів і анонімних» (ISTL-7924 AC3) → not FE: ідентифікатор обирає GTM-тег (Pavlo) і Stripe-workflow (Marketing); FE уже шле `user_id` + `user.email` в `user_initialize` і в webview (`auth.service.ts:141,201`, `buy-lead.component.ts:47`) — Open question 4
- Out of scope: `purchase` та інші 8 cart-подій не змінюються (лише `hold_price` у `cart_lead_hold_option_click` переходить на спільний хелпер з тим самим значенням); `cart_coupon_apply_click` у кошику не змінюється — у кошику немає `user_added_coupon`, а його подія вже несе `coupon_name`, `coupon_value`, `lead_id`, `cart_total` (`cart-datalayer.service.ts:282-292`; Nane дозволила лишити); поля провайдера й решта полів картки в `cart_leads` — окремий BE-тікет (Nane 30.10), `GET /leads/id/:id` з кошика не робимо; `payment_popup_view` у `modules/properties/services/purchase-data-layer.service.ts:189` (DealSpeed) і `upsalePopupView` (`upsells-offer/...-datalayer.service.ts:55-62`, продукт — апсел) — без змін; бекенд і GTM-контейнер не змінюються; ідентифікаційні поля подій (`user_id`, `user.email`) не змінюються; гостьові події в Customer.io не йдуть (Pavlo 30.10) — для гостя нічого спеціального; webview-кошик і далі не шле `cart_start_checkout_click` (`leads-cart.component.ts:70,125-131`); купон, введений у попапі після відкриття, у `payment_popup_view` не потрапляє (plan gate 30.10) — він іде в `user_added_coupon`; GTM без очікування дотику у webview — амендментом після діагностики (Research gate 30.10); фіксований ручний купон у кошику ділиться пропорційно (Decisions).; `lead_buy_click`, `leadfeed_page_view`, `lead_view` із застосунку — нативні (Yevhen 30.10: лідфід і Buy у застосунку нативні, webview стартує на `/buy-lead/:id`), FE їх не дає — окремий мобільний тікет (plan gate 30.10, Natalia → Yevhen); діагностика AC6/AC7 перевіряє лише події вебу в webview-сесії `/buy-lead` → `/leads`

### Steps
#### Foundation
1. Перенести `transformParamText` з `lead-item-presentation.feature.ts:93-103` у `src/app/shared/utils/lead.utils.ts` (export), у feature лишити імпорт — `src/app/shared/utils/lead.utils.ts`, `src/app/pages/leads/leads-list/lead-item/features/lead-item-presentation.feature.ts` — щоб значення seller_motivation/… у події збігалися з текстом картки (LEAD_PARAMS_AB).
2. Новий чистий хелпер `leadCardEventFields(lead: ILead | null): ILeadCardEventFields` — `src/app/shared/utils/lead-card-event-fields.ts` — **20 полів**: 13 обов'язкових так, як їх рахує нова картка: `provider_type` = `getProviderView(lead.provider).isInternal ? 'in_house' : 'partner'` (`provider-view.ts:17,23`); `provider_name` = `''` для in-house, інакше `view.name`; `provider_level` = `view.level` у snake_case (`'Not rated yet'` → `null`; для in-house BE завжди віддає `quality_score: null` — `ispeedtolead-be/modules/provider_score/provider_score.service.js:64` — тож картка (`provider-view.ts:26`) і подія дають `null`, не `'iSpeedToLead'` з `provider-score.utils.ts:6` — див. Decisions), `provider_rank` = `view.rank`; `verification` = `isDoubleVerifiedLead(lead, hasSummary)` → `'double_verified'`, інакше `phone_verified` → `'phone_verified'`, інакше `''` (`double-verified.ts:4-7`, `lead-item-presentation.feature.ts:253-256,294-301`); `off_market` = `!lead.listed` (`lead-item-listed.component.html:25`, `presentation:244-250`); `lead_source` = `${LeadSources.canonical(source).replace(/\s+leads$/i,'')} Generated` або `''` коли джерело порожнє/`call` (`presentation:212-227`); `seller_motivation`/`selling_urgency`/`occupancy`/`repair_scope` = `transformParamText(value)` полів `goal`/`sell_fast`/`occupied`/`repairs` з `lead_details ∪ premium_details` (`presentation:64-70,349-353`), відсутнє → `null`; `coupon_club_price` = `lead.coupon_price` коли `coupon_price < price` (`lead-item-pricing.feature.ts:20`, `presentation:568`), інакше `null`; `discount_pct` = `Math.round((price − coupon_price)/price×100)` за тим самим правилом (`presentation:577-584`), інакше `null`. Плюс 7 nice-to-have (plan gate 30.10) за тими самими правилами `null`: `beds` = `transformParamText(detail('bedrooms') ?? detail('beds'))` як рядок після обрізання (`'4 Bedroom'` → `'4'`, `lead-params-ab.ts:92-96`; нова форма дає вже `'3'`), `baths` = те саме для `bathrooms` ∪ `baths` (`:100-104`); `sqft_range` = значення `square` як є (`'4000 - 5000'`; картка додає лише суфікс « sqft», `presentation:78`); `property_type` = `multifamily` ∪ `property_type` (`'Single family'` / `'Townhouse'`); відсутнє поле → `null`. `buyers_in_city` = `lead.buyers_in_city ?? null`, `buyers_in_county` = `lead.buyers_in_county ?? null` (число, `presentation:289-290`); `orders_count` = `getProviderView(lead.provider).ordersCount` (`provider-view.ts:28`, `presentation:237`) — in-house і провайдер без score → `null`. `detail(field)` шукає в `lead_details ∪ premium_details` (`presentation:351`), перше знайдене.
3. Чисті хелпери в `cart.helpers.ts` — `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts`:
   - `holdSurcharge(item)`: `item.buyout` → `max(0, (hold_pricing_snapshot.buyout_price ?? price) − base_price)` (buyout на sale-ліді — «опція рядка» того ж кроку, що й холд для exclusive: domain-knowledge «Sale step 1 = Skip buyout / Buy out lead»); інакше `max(0, tier − base)` через `HOLD_OPTIONS.find(o => o.value === item.hold_total_time)` + `holdBasePrice` — та сама математика, що в `holdOptionClick` (`cart-datalayer.service.ts:247-254`); тариф 1 або невідомий (`48` після ISTL-7911 зникає з `HOLD_OPTIONS`, `hold_pricing_snapshot: null`) → 0;
   - `cartLineAmounts(item)`: `payable = discount > 0 ? coupon_price : price`; `surcharge = holdSurcharge(item)`; без купона → `amount_due = base_price`, `hold_extra = price − base_price`; купон `cclub_*` → `amount_due = min(coupon_price, base_price)`, `hold_extra = coupon_price − amount_due` (на dev CClub-купони `EXCLUSIVE`/`SALE` — 99% із `lead_min_price` 155/55, DB `coupons`; клемп `coupon-pricing.util.ts:56-58` робить ціну плоскою незалежно від холду, хоча `cart-coupon-cclub.service.ts:209-216` рахує від `item.price` з холдом — тому `min(...)` є гардом на випадок не-клемпнутого відсоткового купона: `amount_due` ніколи не перевищує `list_price`); купон `manual` без buyout → `amount_due = round(coupon_price × base_price / price)`, `hold_extra = coupon_price − amount_due` (BE дисконтує ціну з холдом цілком — `coupon-pricing.util.ts:72`); купон `manual` з buyout → `hold_extra = surcharge`, `amount_due = coupon_price − surcharge` (купон знижує лише базу, buyout додається без знижки — `coupon-pricing.util.ts:67-72,87`); завжди `amount_due + hold_extra === payable`; `list_price = base_price`;
   - `topCartLeads(items, n = 3)`: `status === 'active'` (або без поля), сортування за `list_price` спадно, стабільне (рівні ціни — порядок у кошику), зріз до n; кожен елемент — `{ lead_id: item.lead, lead_location: \`${city}, ${state}\`, lead_type: lead_status_snapshot, deal_score: predictor_rate ?? null, ...cartLineAmounts(item), verification: item.phone_verified ? 'phone_verified' : '' }` (`cart.model.ts:61-66`; `'double_verified'` зі знімка не визначити — `summary` там немає, тож лише два значення).
#### AC1 — cart_leads у подіях кошика
4. У `pageView()` і `startCheckoutClick()` додати `cart_leads: topCartLeads(this.cartStore.items())`, лишити `cart_leads_count` і всі наявні поля — `cart-datalayer.service.ts:112-120,164-171`. Обидві події синхронні, читають `items()` у момент виклику: після видалення ліда чи зміни холду клік несе стан кошика на момент кліку — жодної копії рядків у сервісі, жодного HTTP.
5. Вкладений масив не розплющувати — Pavlo підтвердив (research.md:41) — `cart-datalayer.service.ts`.
#### AC2 — amount_due / cart_amount_due
6. Елемент `cart_leads` = рівно 8 ключів: `lead_id`, `lead_location`, `lead_type`, `deal_score`, `list_price`, `amount_due`, `hold_extra`, `verification` — `cart.helpers.ts`; типізувати як `ICartLeadEvent` поруч із хелпером; `provider_name`, `provider_type`, `lead_source` і решта полів картки НЕ додаються (Nane 30.10: внутрішнє ім'я провайдера не можна слати).
7. `cart_amount_due: this.cartStore.payableTotal()` в обох подіях (`cart.store.ts:80-82`; підпис «Estimated total» — `leads-cart-summary.component.ts:103-104`); `cart_total` лишається `estimatedTotal()` — `cart-datalayer.service.ts`.
8. `holdOptionClick` → `hold_price: holdSurcharge(item)` (значення не змінюється) — `cart-datalayer.service.ts:246-264`.
9. При мержі з `dev` (ISTL-7911): ефект `cart_page_view` у `leads-cart.component.ts:101-114` додатково чекає `store.holdSwitchingIds().length === 0` (`origin/dev:cart.store.ts:82-83,422-445`) — інакше подія понесе снапшот 48h, а кошик після PATCH покаже 666. На main сигналу немає — умова додається в merge-коміті (`merge-to-dev.sh` резолвить конфлікт у цьому файлі), доказ — рядок `AC2 · own` на змерженому дереві; див. Decisions.
#### AC3 — amount_due на payment_popup_view
10. У `trackPaymentPopupView()`: `amount_due: store.leadPrices()?.sale_price ?? store.leadPrice()` — ціна 1-годинного тарифу (`hold-time.ts:22-23`, `holdTimeKey: 'sale_price'`) з уже застосованою знижкою/плоскою ціною CClub (`lead-checkout.store.ts:449-472`, `PRICING_LOGIC.md:25`); `price: store.originalPrice() || store.leadPrice()` — list price (ticket.md:147: «the existing price on payment_popup_view» = list price), бо після автокупона CClub `leadPrice()` стає плоскою ціною (`:469-472`, `isCouponClubActive` залежить від членства — `:364-368`) — `analytics.feature.ts:130-150`; тип стану feature розширити `leadPrices: ILeadPrices | null`, `originalPrice: number`. Плюс `charged_to_card: store.leadPrices()?.take_from?.card ?? null` — те саме число, що рядок «Charged to card today» (`lead-checkout-order-summary-breakdown.component.ts:16-18`, `...-total.component.ts:14-18`); BE рахує його від ціни ОБРАНОГО холду мінус баланси (`utils/leadPrice.js:378-400`: 48h → `hold_time_48h_price`, 666 → `hold_time_exclusive_price`, інакше `sale_price`), тож на момент події воно відображає преселект холду (48 на main, 666 на dev з ISTL-7853 варіант B). `take_from` приходить у тій самій відповіді `/leads/price`, що й `sale_price` (`lead-checkout.store.ts:458-465`) — settle-ефект кроку 11 гарантує, що воно вже є; помилка ціни (`:478`, `leadPrices: null`) → `null`.
11. Механізм «ціна встановилась» — один settle-ефект замість семи гілок автокупона (`coupon.feature.ts:155-186,253-275,288-322,338-358,395-407` — жодна не має callback): у `withHooks.onInit` (`lead-checkout.store.ts:1302-1320`) прибрати прямий `store.trackPaymentPopupView()` з `onComplete` (:1318) і з гостьової гілки (:1306); додати стан `popupViewTracked: false` і `effect`/`watchState`: коли `isInitialLoading() === false && holdTimeLoading() === false && !popupViewTracked()` → `trackPaymentPopupView()`, `patchState({ popupViewTracked: true })`. Чому це коректно: прийнятий купон викликає `getLeadPrice(undefined)` (:162,218), який синхронно ставить `holdTimeLoading: true` (`:431`) ДО `setIsInitialLoading(false)` (:172-174), тож ефект чекає відповіді `/leads/price` (`setPriceValue` → `holdTimeLoading: false`, `:418`; error → `:478`); гілки без повторного запиту (`:164-166,177-183,258-269,293-321,406`) ставлять `isInitialLoading(false)` і ефект фаєрить одразу з `leadPrices` першого запиту; гість — `:1305` ставить false, `holdTimeLoading` за замовчуванням false → одразу. Дірка: `getCouponById` error (`:272-275`) не знімає `isInitialLoading` → подія не піде ніколи (і скелетон висить) — додати `if (store.isInitialLoading()) store.setIsInitialLoading(false)` туди. `trackPurchaseAttempt(true)` лишається в `onComplete`. Ефект не залежить від форми `onInit`, тож на `dev` з `loadInitialPrice` (`origin/dev:1480-1505`) працює без змін — ті самі два сигнали. Повторні `getCouponByCode` з полів купона (`lead-checkout-payment.component.ts:236`, `lead-checkout-order-summary-coupon.component.ts:90`) знову гойдають `holdTimeLoading`, але `popupViewTracked` не дає другої події.
#### AC4 — 20 полів картки
12. `payment_popup_view`: `...leadCardEventFields(store.currentLead())` — `analytics.feature.ts`. Той самий store обслуговує стрічку, `/buy-lead/:id` (`buy-lead.component.ts:35` → `leads-list.component.ts:773-775` `getById` → `openOrder` :1034; `lead-buy-button-old.component.ts:116,277`) — `GET /leads/id/:id` віддає `provider.quality_score` (`controllers/leads.js:2413` `attachQualityScores`), купонну ціну (`:2414`), `summary` крім `is_call_summary_hide` (`:2375-2377`), `lead_details` з документа.
13. `upsaleLeadPopupView(lead, …)` (`upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.ts:64-80`) — додати `amount_due: lead.upsale_price ?? (lead.coupon_price < lead.price ? lead.coupon_price : lead.price)` і `...leadCardEventFields(lead)` (20 полів; апсел-лід без `lead_details`/`buyers_in_*` дає `null`); `price` без змін. Також `charged_to_card: null` — на екрані завершення апсел-лід ще не має відповіді `/leads/price` з `take_from` (її дає лише покупка апселу), стабільна схема важливіша за пропуск ключа.
14. `user_added_coupon` — `lead-checkout.store.ts` (`withHooks`, після обох features — `withCouponFeature` :505 стоїть ДО `withAnalyticsFeature` :1292, тож із `coupon.feature.ts` викликати `trackCouponApplied` не можна) + `analytics.feature.ts:178-180`. Стан `trackedCouponId: string | null`. У settle-ефекті кроку 11 разом із `popupViewTracked: true` записати `trackedCouponId: store.coupon()?._id ?? null` (автокупон з URL/CClub — не «user added»). Другий ефект: коли `popupViewTracked() && !holdTimeLoading() && !isCouponLoading()` і `(store.coupon()?._id ?? null) !== trackedCouponId()` → якщо `coupon()` є — `trackCouponApplied()`; `patchState({ trackedCouponId: coupon()?._id ?? null })` (зняття купона скидає id, повторний той самий код фаєрить знову). Порядок гарантує «сума після купона»: `getCouponByCode` ставить `coupon` (:161) і синхронно `holdTimeLoading: true` через `getLeadPrice` (:162 → :431) до того, як ефект виконається, тож ефект бачить купон лише після відповіді `/leads/price`. `trackCouponApplied()` без аргументів читає store: `{ coupon_name: code, coupon_code: code, lead_id: currentLead()._id, amount_due: leadPrices()?.sale_price ?? leadPrice() }` — `coupon_name` лишається для наявних GTM-змінних. Обидва ручні входи (`...-order-summary-coupon.component.ts:90`, `lead-checkout-payment.component.ts:236`) ідуть через `getCouponByCode` — один механізм покриває обидва. Відхилений/невалідний купон → `coupon: null` (:164,168,177) → події немає.
#### AC6 — діагностика webview
15. Зафіксувати результат читання коду: `DatalayerEventsService.setEvent` (`datalayer-events.service.ts:39-68`) і GTM-лоадер (`index.html:192-219`) не мають перевірки платформи; webview-гейти в коді лише в Intercom (`main.component.ts:635`) і Amplitude session replay (`:543`); `user_initialize` з `user_id` + `user.email` шлеться й через URL-token (`auth.service.ts:154-201` → `completeLogin:141`) і через `/buy-lead/:id` (`buy-lead.component.ts:47`); для афіліата з `affiliate_bonus_pending` подія чекає налаштувань до 5 с (`user.data-layer.ts:13,30-35,59-71`) і може стати після першої `custom_event`. Гіпотези в порядку перевірки: (1) Pavlo 30.10 — тригер тега вимагає «залогіненого» юзера: якщо `user_initialize` (`user.data-layer.ts:74-82`; для афіліата з бонусом — до 5 с пізніше, `:13,30-35`) стає в `window.dataLayer` ПІСЛЯ `lead_buy_click`/`payment_popup_view` або `user_id` у події `null`, тег мовчить; (2) GTM вантажиться лише після першого дотику (`index.html:211-213`) і застосунок закриває webview раніше, ніж gtm.js → тег → track.js встигнуть. — без змін коду.
#### e2e
16. Нові тести в e2e-воркtree: `pages/cart/leads-cart.page.ts` (новий Page Object: `app-leads-cart`, кнопка «Continue to checkout», рядок «Estimated total», читання `window.dataLayer` через `page.evaluate`) і спек `tests/ISTL/UI/Cart/cart-events.spec.ts` (`UI-CART_CHECKOUT-FLOW-01/02`); розширення `pages/lead-feed/lead-checkout.dialog.ts` (рядок «Lead Price» у breakdown) і спек у `tests/ISTL/UI/LeadFeed page/` (`UI-LEADFEED-FLOW-NN` для popup_view). Дані — власні: `generateNewUser` + `registerUser`, власні ліди, `addCartItem` ×5 / ×1; очищення через `userData`, `leadIdsToDelete`.

### Decisions
- `lead_location` у `cart_leads` — city-first («Layton, UT») як рядок кошика і нова картка (`leads-cart-item.component.html:21`, `presentation:316-322`), не state-first як у `purchase.products[]` (`spec.md:56-59`): тікет каже «as the lead card shows it»; `purchase` не чіпаємо · state-first зламав би слово тікета.
- `lead_type` — наявний словник `exclusive` / `sale` (нижній регістр, як у всіх cart-подіях `:155,257`), а не «Exclusive/Sale» прозою · капіталізація розірвала б фільтри, що вже є на `lead_type`.
- «highest price first» = сортування за `list_price` (`base_price`), не за `amount_due`; стабільне — рівні ціни в порядку кошика · підтверджено після спору панелі 30.10; альтернатива змінює порядок лише для лідів з різними купонами.
- CClub у кошику — плоска ціна: `amount_due = min(coupon_price, base_price)`, `hold_extra = coupon_price − amount_due`. Доказ плоскості — конфіг купонів на dev (`coupons` `EXCLUSIVE` 99% + `lead_min_price 155`, `SALE` 99% + `lead_min_price 55`) × клемп `coupon-pricing.util.ts:56-58`; DB `cart_items`: 155 однакова для 48 (price 330) і 666 (price 242). BE не має правила «плоска» (`cart-coupon-cclub.service.ts:209-216` рахує від ціни з холдом), тож `min(...)` — гард для не-клемпнутого відсоткового купона · «tier − base для всіх» дало б учаснику 120 при сплаті 155.
- Ручний купон: пропорційний поділ (BE дисконтує ціну з холдом, `coupon-pricing.util.ts:72`), а при buyout — `hold_extra = surcharge`, `amount_due = coupon_price − surcharge` (`:67-72,87`); інваріант `amount_due + hold_extra = ціна рядка` завжди · одне правило для всіх купонів зламало б один з двох BE-випадків.
- Buyout на sale-ліді входить у `hold_extra` («the cost of the hold option currently selected» — buyout і є опцією рядка на sale) · окреме поле `buyout_extra` тікет не просить; схема Customer.io лишається стабільною.
- `amount_due` попапу = ціна 1-годинного тарифу після автокупона (`leadPrices.sale_price`), `price` = `originalPrice()` (list) — бо після переносу події `leadPrice()` для CClub уже плоска (`:469-472`) · підтверджено plan gate 30.10 (не «Charged to card today»).
- Момент `payment_popup_view` — settle-ефект на `isInitialLoading` + `holdTimeLoading` + гард `popupViewTracked` (крок 11), а не callback у кожній гілці автокупона · 7 гілок без спільного сигналу; ефект переживає `loadInitialPrice` на dev. Ціна: подія пізніша на один `/leads/price` для учасника/URL-купона.
- Виправлення `getCouponById` error → `setIsInitialLoading(false)` входить у раунд: без нього settle-ефект мовчить назавжди (і скелетон висить — наявний дефект) · залишити як є означало б «подія не йде при одній 5xx».
- Новий спек для чекауту — `features/analytics.feature.spec.ts`, не `lead-checkout.store.spec.ts`: останній уже існує на `dev` з ISTL-7911 (living spec `lead-checkout-hold` :67,80) і при мержі конфліктував би.
- Хелпер 13 полів у `shared/utils/`, імпортує `getProviderView`/`isDoubleVerifiedLead` з `pages/leads/leads-list/lead-item/...` абсолютним шляхом (прецедент: `presentation:18` імпортує `src/app/shared/...`) · перенесення тих двох файлів у shared чіпало б 3 імпорти картки, яку `dev` активно змінює (freshness hot: `lead-item/*`).
- In-house `provider_level` = `null` (як картка: BE дає `quality_score: null` для внутрішнього — `provider_score.service.js:64`, картка нічого не показує — `provider-view.ts:26`), не `'iSpeedToLead'` як `provider_score` в інших подіях (`provider-score.utils.ts:6-10`) · словник тікета для `provider_level` — лише ML-рівні; in-house уже позначено `provider_type`.
- `holdSurcharge` робастний до ISTL-7911: невідомий `hold_total_time` → 0, той самий код обслуговує й `cart_lead_hold_option_click` · окрема формула розійшлася б із «Cart hold analytics and labels».
- Гейт `holdSwitchingIds` для `cart_page_view` (крок 9) живе в merge-коміті з `dev`, бо на main авто-перемикання немає; доказ — `verify·manual` на змерженому дереві перед Push · писати умову на main нема на що; ticket.md:151 каже «масив відображає момент події» — момент обираємо після перемикання.
- `upsaleLeadPopupView` входить у раунд (крок 13): та сама подія, той самий `purchase_type: 'lead_purchase'`, той самий тригер у Customer.io; 20 полів, відсутні в апсел-ліді дані → `null`.
- AC6/AC7: коду не змінюємо — Open question 3a settled на Research gate 30.10 (спершу діагностика); колишній крок 16 (GTM без очікування дотику) піде амендментом після діагностики; головний доказ — `★ verify·manual (accepted — user, plan gate 30.10)`.
- ★ AC3 — e2e лише для не-учасника без купона (свіжий користувач фікстури); учасник CClub і купон — `unit` на мок `/leads/price` + `verify·manual` доказ на `ilya-*` акаунті-учаснику (спільні dev-дані, `verify-design.md` § Shared dev data).
- ★ AC4 — e2e на in-house ліді для `payment_popup_view` (фікстура сіє через `PROVIDER_ID`; на dev єдиний `is_internal` провайдер — «QA provider (do not remove, DL)»), partner-лід і `double_verified` — `unit` (DB: `summary` є в 12/500 свіжих лідів, `listed: true` в 1/500); `cart_leads` полів картки не несе (Nane 30.10) — рядків AC4 для кошика лише один (`verification` зі знімка).
- Фіксований ручний купон — теж пропорційно: BE знімає фіксовану суму з ціни З холдом (`coupon-pricing.util.ts:51-54`), «істинний» поділ був би `amount_due = base − amount`, `hold_extra = surcharge`, але `amount_type` не експонується ні в `CartItemDto` (`cart-item.dto.ts:135-210`), ні в `IApplicableCoupon` (`cart.model.ts:255-264`) — гілки нема на чому будувати. Похибка ≤ `amount × surcharge / price` (приклад 133/119, −$20: подія 101+12 проти 99+14), інваріант суми тримається; DB `coupons`: fixed 825 / percentage 545 — тому окремий unit-рядок · чекати на поле в DTO означало б AC2 без ручних купонів у цьому раунді.
- Nice-to-have (plan gate 30.10) — у тому самому хелпері, значення як на картці: `beds`/`baths` — рядок після `LEAD_PARAMS_AB` (`'4'`, `'1.5'`, не число — картка так і показує, а значення `'3+'` число зламало б); `sqft_range` — сире значення `square` без суфікса « sqft»; `property_type` читає `multifamily`, а за відсутності — двійник `property_type` нової форми (DB: 445 проти 50 з 500) · лише поле картки лишило б нові ліди без `property_type`, лише нове — 90% лідів.
- ★ AC6 стоїть на рядку «Події чекауту в webview потрапляють у dataLayer», не на identify — критерій називає саме `lead_buy_click` і `payment_popup_view`; identify лишається доказом під тим самим критерієм · ★ на identify довів би логін, а не чекаут.
- `cart_leads` — варіант B (Nane 30.10): 8 ключів зі знімка кошика, синхронно, без `GET /leads/id/:id` · довантаження (варіант A, plan gate 30.10) зняте разом із кешем, таймаутом і фолбеком; клік чекауту більше не має «ліда поза кешем».
- `lead_source` у `cart_leads` не шлемо: Nane перелічила поля явно й сказала «решта — окремим BE-тікетом»; знімок має `source` (`cart.model.ts:61`), але правило джерела (`presentation:212-227`) — поле картки, яке вона відклала · додати його — вийти за її список без потреби.
- `verification` у `cart_leads` має два значення — `'phone_verified'` / `''`: у знімку немає `summary`, тож `double_verified` зі знімка невизначуваний; у попапі — три значення, як на картці · підробляти `double_verified` із `bought_count` чи іншого поля не можна.
- `charged_to_card` = `leadPrices().take_from.card` на момент settle-ефекту: та сама відповідь `/leads/price`, що дає `sale_price` (`lead-checkout.store.ts:458-465`), тому значення «встановлене» тоді ж, коли й `amount_due`; воно відображає преселект холду (48h на main, 666 на dev — `leadPrice.js:389,391`), баланс уже віднято (`takeFromCard`), для повністю покритого балансом — `0`; `leadPrices: null` після помилки ціни → `null`; апсел-попап → `null` (крок 13) · рахувати на FE «ціна + холд − баланс» дублювало б BE-формулу і розійшлося б із рядком у DOM.
- `user_added_coupon` — settle-ефект у `withHooks` зі станом `trackedCouponId` (крок 14), не callback у `getCouponByCode`: coupon-feature композується раніше за analytics-feature (`:505` vs `:1292`) і не бачить `trackCouponApplied`; ефект одночасно відсікає автокупон (URL/CClub) і гарантує суму після відповіді `/leads/price` · callback через `getLeadPrice({ onComplete })` зламав би типи parent store coupon-feature.
- `user_added_coupon` payload: `coupon_name` лишається (наявні GTM-змінні), додаються `coupon_code` (Nane назвала саме так), `lead_id`, `amount_due` = `leadPrices.sale_price` після купона — те саме визначення, що в `payment_popup_view` · інше визначення суми в сусідній події плутало б лист.
- У кошику `user_added_coupon` немає: його подія — `cart_coupon_apply_click` з `coupon_name`, `coupon_value`, `lead_id`, `cart_total` (`cart-datalayer.service.ts:282-292`), тож `cart_id`/`amount_due` туди не додаємо — Nane дозволила лишити складне місце як є · перейменовувати або дублювати подію кошика — поза тікетом.
- Гостьовий сценарій `payment_popup_view` лишається як гард «не падає, йде один раз» (`AC3 · own`), бо в Customer.io гостьові події не йдуть (Pavlo 30.10: тригер потребує залогіненого юзера); на `charged_to_card`/`amount_due` гостя не спираємось · зняти сценарій означало б лишити гостьову гілку (`:1302-1307`) без гарду на новий код.
- AC6/AC7 — порядок діагностики: перша гіпотеза «умова залогіненості хибна в момент події» (Pavlo 30.10), друга — GTM після першого дотику; обидві читаються з одного сеансу (`window.dataLayer` індекси + Network) · коду не змінюємо до результату діагностики (Research gate 30.10).

### Risks
- `origin/dev` уже несе ISTL-7911 (`e7fd9f7a1`) і ISTL-7853 (`739e0f72c`): `cart-datalayer.service.ts`, `cart-datalayer.service.spec.ts`, `cart-options.constants.ts` (лише 1 і 666), `cart.store.ts` (`holdSwitchingIds`), `lead-checkout.store.ts` (286 рядків, `loadInitialPrice`), `coupon.feature.ts` (25 рядків) → конфлікти при мержі → хелпери в `cart.helpers.ts`, новий spec-файл і settle-ефект (незалежний від `onInit`) мінімізують перетин; після мержу `holdSurcharge` для `48` дає 0 — і це правильно лише для CClub-locked рядків 48, що лишаються (`lead-checkout-hold` :362): там купон плоский, `hold_extra = 0` (unit-рядок); не-locked 48 перемикаються до події (крок 9).
- Варіант B ISTL-7853 (перший `/leads/price` з холдом 666) → `leadPrices.sale_price` і далі ціна 1-годинного тарифу, `amount_due` не залежить від обраного холду → unit-рядок на `leadPrices` з 666 обраним.
- Розбіжність ціни Unlimited hold для CClub між cart-service і legacy BE (Slack, ~27.10) → `amount_due`/`hold_extra` беруть те, що реально віддав cart-service; verify·manual читає DOM кошика поруч із подією.
- `payment_popup_view` стане пізнішою на один `/leads/price` → при закритті попапу до відповіді подія не піде → `unit`-рядок на «купон відхилено/помилка ціни → подія все одно йде один раз».
- GTM-тег Customer.io може бути обмежений prod-хостом → на dev-serve мережевих запитів до Customer.io не буде; тоді FE-доказ AC6/AC7 = `window.dataLayer` + запит `gtm.js`, а решта лише на проді/реальному пристрої (Open question 3b).
- Дані dev: `has_lead_details` 500/500, `coupon_club_price` 499/500, `phone_verified` 375/500, `summary` 12/500, `listed:true` 1/500 → `off_market: true` майже завжди; негативні гілки — у `unit`. `cart_feature_enabled` на dev = `"true"`, `cart_cclub_only` = `"false"` (DB `settings`) → cart-рядки не SKIPPED.
- `freshness hot` перетин: `lead-item/*` (крок 1 торкається `lead-item-presentation.feature.ts` одним імпортом) → при конфлікті лишити локальну копію `transformParamText` у shared і прибрати дубль після мержу `dev`.
- `is_call_summary_hide` користувача обнуляє `summary` в `GET /leads/id/:id` (`leads.js:2375-2377`) → для такого користувача `verification` з `/buy-lead` буде `phone_verified`, не `double_verified` — як і картка для нього; зафіксувати у verify.md.

### Уроки
- L-077 → не стосується — іконки/спрайт не чіпаємо, зміни лише в payload подій.
- L-082 → не стосується — статичних ресурсів і `ngSrc` у дифі немає.

### Measurement
measure: n/a — логіка подій у трьох сервісах, перший екран не змінюється; жодного нового HTTP-запиту (довантаження лідів з кошика знято — Nane 30.10), `index.html` не чіпаємо (Open question 3a settled).

### BDD Scenarios + Spec map

Сценарії і spec map → work/ISTL-7923/scenarios.md

### Open questions (block implementation until answered)
- [ ] **Nane / Natalia (через Ilya) — `user_added_coupon` сьогодні не фаєриться ніде.** Єдиний продюсер `trackCouponApplied` (`analytics.feature.ts:178-180`) не має жодного виклику в коді, `applyCouponWithCallback` (`coupon.feature.ts:197`) — теж мертвий; тобто Customer.io цю подію зараз не отримує взагалі. Рекомендую: відновити подію в цьому раунді з новим payload (`coupon_code`, `coupon_name`, `lead_id`, `amount_due` після купона) для ручного вводу купона в попапі — обидва поля вводу (`...-order-summary-coupon.component.ts:90`, `lead-checkout-payment.component.ts:236`); приклад: користувач вводить NEXT70 на ліді $118 → одна `user_added_coupon { coupon_code: 'NEXT70', lead_id, amount_due: 35 }`, автокупон CClub при відкритті попапу події не дає. Альтернатива — лишити як є (подія й далі не йде) і написати Nane, що в листах сума є в `payment_popup_view`; наслідок: її пункт 3 у цьому раунді не виконується.
- [x] **Natalia Dirieieva → Ilya (AC4, рядки кошика).** Plan gate 30.10 обрав варіант A; **Nane 30.10 замінила на варіант B**: лише знімок кошика — `lead_id`, `lead_location`, `lead_type`, `deal_score`, `list_price`, `amount_due`, `hold_extra`, `verification`; жодного поля провайдера; решта полів картки — окремий BE-тікет; `GET /leads/id/:id` не робимо. Усі три поля (локація, тип, грейд) у знімку є (`cart.model.ts:35-38,63`, DB `cart_items`) — питання до Nane не потрібне.
- [x] **Natalia (AC3, купон, введений у попапі).** Plan gate 30.10: `payment_popup_view` відображає момент відкриття; **Nane 30.10**: введений пізніше купон іде в `user_added_coupon` з `amount_due`, `coupon_code`, `lead_id` (крок 14; питання 1 вище — про те, що подія мертва).
- [x] **Natalia → Ilya (AC3, що таке amount_due попапу).** Plan gate 30.10 і **Nane 30.10**: Lead Price після CClub/купона, до холду й балансу (`leadPrices.sale_price`); **плюс нове поле `charged_to_card`** = «Charged to card today» (`take_from.card`) на момент події (крок 10).
- [x] **AC6/AC7 (ISTL-7924), два рішення.** 3a — settled на Research gate 30.10 (спершу діагностика). 3b — plan gate 30.10: ручна перевірка в емульованому webview як головний доказ. **Pavlo 30.10** звузив гіпотезу: тег вимагає `event_properties` і залогіненого юзера → перевіряти порядок `user_initialize` проти подій.
- [x] **Спитати Pavlo (GTM) — AC8 та AC5.** Відповідь 30.10: тег ідентифікує за `user_id` (Mongo `_id`); тригер — `event_properties` + залогінений юзер, інших умов (хост/шлях/UA) немає; `event_properties` пересилаються. AC5/AC8 лишаються not FE; ризик Stripe-sync (`cus_…` в атрибут `id`) — налаштування workflow (Nane).
- [x] **Хто володіє нативним застосунком.** Yevhen Chernyshov; питання про WebView надіслано 30.10. Not FE.
- [x] **Natalia (AC4, «Nice to have» поля).** Plan gate 30.10: усі сім у `leadCardEventFields` для попапу й апселу; для `cart_leads` — не застосовується (Nane 30.10, варіант B).
- [x] **Критик vs план — нумерація AC6–AC8.** Лишається як є.

## Brief

- **Orientation:** `work/ISTL-7923/research.md` і `work/ISTL-7924/research.md` — `digest` (що людина затвердила на Research) · `user-context` (рішення, що діють: один тікет, Павло про dataLayer, Stripe → Customer.io sync).
- **Binding rules:** `rules/angular-conventions.md` · `rules/typescript.md` · `rules/async-signals.md` · `rules/forms-data.md` · `rules/naming-structure.md` · `rules/signal-store.md` (lead-checkout.store.ts) · `rules/domain-knowledge.md` (lead-checkout/*, lead-item/*) · `rules/tdd-bdd.md` · `rules/verify-design.md` · `rules/e2e-repo.md`.

### Index
Index and worktree grep both answered most of the map. Symbols marked "(no line)" are confirmed in the file but I did not pull their line number. The new 13-field lead card is not in origin/main, so it has no entry here.

Events and datalayer:
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/cart-datalayer.service.ts:43 — header comment; per-event fields are set per method
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/cart-datalayer.service.ts:49 — `cartStore = inject(CartStore)`, the source of cart_leads_count
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/cart-datalayer.service.ts:84 — `pushEvent()`, shared stamp of event_category 'cart' and user fields
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/cart-datalayer.service.ts:113 — `cart_page_view` push (currently cart_leads_count, totals)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/cart-datalayer.service.ts:165 — `cart_start_checkout_click` push (add cart_leads and cart_amount_due here)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/cart-datalayer.service.ts:255 — `cart_lead_hold_option_click` (hold_extra source, see ISTL-7911)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/cart-datalayer.service.ts:218 — coupon_club_price: monthlyPrice in cart_coupon_club_modal_view (existing use)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/cart-datalayer.service.spec.ts:9 — spec; provides CartStore mock (add cart_leads tests here)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/leads-cart/leads-cart.component.ts:72 — cart_page_view fires once per visit after load (comment)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/leads-cart-summary/leads-cart-summary.component.ts:139 — "Continue to checkout" calls cart_start_checkout_click
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/core/services/datalayer-events.service.ts (no line) — DatalayerEventsService, setEvent → window.dataLayer.push
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/lead-checkout/features/analytics.feature.ts:137 — `payment_popup_view` sendDatalayerEvent (add amount_due and card fields)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/modules/properties/services/purchase-data-layer.service.ts:192 — second `payment_popup_view` push
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.ts:56 — `payment_popup_view` push (also :65, :152)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/core/services/purchase-data-layer.service.ts (no line) — PurchaseDataLayerService (core copy; checkout-related consumers listed below)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/index.html:192 — dataLayer init; :203 GTM-MLSZKJV loader (GTM tag is outside the repo)

Cart state and amounts:
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:59 — `CartStore` signalStore
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:73 — computed subtotal, buyoutsTotal, holdsTotal, totalDiscount
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:77 — `estimatedTotal` = summary.total_charge (the "Estimated total")
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/leads-cart/cart.store.ts:81 — payable_total fallback to total_charge (candidate for cart_amount_due)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/core/interfaces/cart.model.ts:43 — `hold_time_snapshot` on cart item (hold_extra source)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/constants/cart-options.constants.ts:3 — `CartHoldOption` (hold options; ISTL-7911 changes these)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/shopping-cart/leads-cart-payment/cart-payment-copy/cart-payment-copy.ts (no line) — isCoveredByBalance, coveredSubtext (ISTL-7853 area)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/core/interfaces/leads.model.ts:163 — `coupon_club_price?` on lead model
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/core/services/leads.service.ts:179 — `coupon_club_price?` on leads service model; :337-338 hold_time_48h_price / exclusive_price
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/core/services/orders.service.ts:92 — `provider_level?` on order model (only provider field found in the tree)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/utils/provider-score.utils.ts:20 — reads order.provider_level

Checkout:
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/lead-checkout/lead-checkout.store.ts (no line) — LeadCheckoutStore, LEAD_CHECKOUT_INITIAL_DATA
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-select-hold/lead-checkout-select-hold.component.ts (no line) — LeadCheckoutSelectHoldComponent (hold choice on checkout)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary-total/lead-checkout-order-summary-total.component.ts (no line) — "Charged to card today" total (amount_due source)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/lead-checkout/lead-checkout.component.ts (no line) — LeadCheckoutComponent, imports and renders select-hold

Lead card (display side):
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/lead-components/lead-first-line-old/lead-first-line-old.component.ts (no line) — LeadFirstLineComponent (old card; lead_location/lead_type source)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/pages/leads/leads-list/lead-card-old/lead-card-old.component.ts (no line) — LeadCardComponent (old card, injects DatalayerEventsService)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/modules/game-mode/components/game-mode-lead-card/game-mode-lead-card.component.ts (no line) — GameModeLeadCardComponent (not the target card; check it is not the new card)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7923/src/app/shared/components/lead-checkout-upsell-lead-item/lead-checkout-upsell-lead-item.component.ts:66 — coupon_club_price vs display price logic (existing display rule)

Who uses the datalayer services (from `uses`):
- CartDatalayerService injected by: LeadsCartComponent, LeadsCartSummaryComponent, LeadsCartPaymentComponent, LeadsCartItemOptionsComponent, LeadsCartCclubUpsellComponent, LeadsAddToCartButtonComponent, LeadsMinicartComponent, BottomNavComponent, CartThankYouStore — each in src/app/shared/components/shopping-cart/
- LeadCheckoutComponent (lead-checkout.component.ts) imports and renders LeadCheckoutSelectHoldComponent
- PurchaseDataLayerService (properties) injected by PropertySubscriptionSingleComponent, DealMarketplacePremiumBuyComponent
- LeadCheckoutDatalayerService (src/app/shared/components/lead-checkout/lead-checkout-datalayer.service.ts) injects DatalayerEventsService; likely owner of checkout events, not opened
- LeadCheckoutOrderCompleteUpsellsDatalayerService (src/app/shared/components/upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.ts) injects DatalayerEventsService and pushes payment_popup_view

Gaps: the new 13-field card is not in origin/main. withAnalyticsFeature has 0 `uses` rows; its only caller is probably a `withX` store-feature composition not indexed. Line numbers are from grep, not Read.
### Тести поруч

#### Unit
Unit-spec map for the ISTL-7923 source files, read-only, from the worktree at origin/main. Titles are quoted from `describe`/`it` lines. Where a title was enough, I did not open the `it` body. Fixture and fake lines were read directly.

**cart-datalayer.service.ts** (`src/app/shared/components/shopping-cart/cart-datalayer.service.ts`)
- Spec: `shopping-cart/cart-datalayer.service.spec.ts`
- `:52` describe "CartDatalayerService purchase"
- `:77` it "send the provider level of the first purchased lead" → purchase() sets `provider_score` from the first line's level
- `:83` it "send each purchased lead its own provider level" → each `products[]` line gets its own `provider_score`
- `:98` it "take the event-level level from the first successful lead" → `firstSuccessLeadId` picks the event-level score
- `:112` it.each([null, undefined]) "leave provider_score out" → key absent on event and on products[0]
- Fakes: `DatalayerEventsService` → `{ setEvent }` as `vi.fn` (`:53`, `:63`); `CartStore` → `{ couponEvents: signal([]), cclubEvents: signal([]) }` (`:65-67`); `MinicartStore`, `PremiumsService`, `Router` → `{}` (`:68`, `:70-71`); `UserStore` → `{ user: signal(null) }` (`:69`)
- Fixtures: `item()` `:12-30`, `thankYou()` `:32-50`
- Not covered by this spec: `cart_page_view`, `cart_start_checkout_click`, `cart_lead_hold_option_click`, `coupon_club_price`. `CartStore` is faked without a cart-leads field.

**cart.store.ts** (`leads-cart/cart.store.ts`) — none. No sibling spec.

**leads-cart.component.ts, leads-cart-summary.component.ts** (`shopping-cart/`) — none.

**cart-payment-copy.ts** (`leads-cart-payment/cart-payment-copy/cart-payment-copy.ts`)
- Spec: `leads-cart-payment/cart-payment-copy/cart-payment-copy.spec.ts`
- `:19` describe isCoveredByBalance → `:20` covered when card pays nothing; `:24` not covered when part goes to card; `:28` not covered when no balance drawn; `:32` not covered without balance preview
- `:38` describe coveredSubtext → `:39` names Money Balance and a single lead; `:45` "these leads" for two or more; `:49` names Sale leads balance when drawn; `:55` names Sale leads balance when both drawn
- `:60` describe "When every lead is exclusive" → `:61` single-lead exclusive copy; `:67` "these leads" for two or more
- `:75` describe coveredHeading → `:76` sale heading by default; `:80` exclusive heading when all exclusive
- `:85` describe isExclusiveOnly → `:86` true when all exclusive; `:90` false for mixed; `:94` false for empty cart
- Fakes: none (pure functions). Fixtures `takeFrom()` `:10-15`, `item()` `:17`.

**cart-options.constants.ts, cart.model.ts (interfaces), leads.model.ts (interfaces)** — none.

**datalayer-events.service.ts, core purchase-data-layer.service.ts, modules/properties purchase-data-layer.service.ts** — none.

**lead-checkout/features/analytics.feature.ts, lead-checkout.store.ts, lead-checkout.component.ts, lead-checkout-select-hold.component.ts, lead-checkout-order-summary-total.component.ts, lead-checkout-datalayer.service.ts** — none. The only spec under `lead-checkout/` is `lead-checkout/lead-checkout-helpers/get-payment-error-message.spec.ts`, which is not a listed source.

**upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.ts** — none. `upsells-offer/` has only `lead-checkout-upsell-item/lead-checkout-upsell-item.component.spec.ts`, a different component (not opened).

**leads.service.ts** (`core/services/leads.service.ts`)
- Spec: `core/services/leads.service.spec.ts`
- `:12` describe LeadsService → `:30` describe "postpone (ISTL-7628)"
- `:31` POST to /leads/postpone/:id with reviewer choices, resolves to returned lead
- `:45` drops null and undefined fields from the body
- `:53` empty body when called without choices
- `:61` keeps `skip_fpm: false` in the body
- Fakes: real `provideHttpClient()` + `provideHttpClientTesting()` (`:19-20`); `UserStore` → `{}` stub (`:10`, `:21`); `http.verify()` in `afterEach` (`:28`)
- Only `postpone` is tested. Other methods (`:179` coupon_club_price, `:337-338` hold/exclusive prices) have no tests.

**orders.service.ts** (`:92` provider_level) — no spec in `core/services/`.

**provider-score.utils.ts** (`shared/utils/provider-score.utils.ts`)
- Spec: `shared/utils/provider-score.utils.spec.ts`
- `:20` describe "provider-score utils"
- `:21` getProviderScore → `:22` iSpeedToLead for our provider; `:28` outside provider's level; `:36` null when score missing or blank
- `:44` getOrderProviderScore → `:45` prefers level frozen on order; `:51` falls back to lead provider for older orders; `:55` falls back to order provider when lead provider has no score; `:63` null when neither has a score
- `:68` providerScoreProperty → `:69` adds the parameter only when there is a score
- Fakes: none (pure). Fixtures `provider()` `:10-16` and `lead()` `:18`, both built with `as IProvider` / `as ILead` casts.

**lead-checkout-upsell-lead-item.component.ts** — none in its own folder. The upsell-item spec in `upsells-offer/` is a different component.

**lead-first-line-old.component.ts, pages/leads/leads-list/lead-card-old/lead-card-old.component.ts** — none. Specs under `pages/leads/leads-list/` are for `lead-item/*` and `partnership-manager-banner`, not the old card.

**game-mode-lead-card.component.ts** — no component spec. `game-mode-lead-card/game-mode-lead-card.mapper.spec.ts` covers `resolveCallStatusLine`: `:12` describe; `:18` "not-called"; `:30` "completed"; `:38` "below-threshold"; `:48` "needs-recall" when the stale verdict predates a passing score of 20; `:76` "needs-recall" when no passing score is configured.

**index.html** — no spec.

**Living specs citing these spec files** (`git grep` under `.claude/specs`)
- `cart-datalayer.service.spec.ts`: `.claude/specs/lead-checkout-hold/spec.md:382` (Provenance: ISTL-7911)
- All other listed spec files: none.
#### e2e
## E2E reach for ISTL-7923 (read only)

**Verified:** the cart and checkout components have almost no UI coverage. Only the lead-checkout dialog, the lead feed, and the guest-buy flow are reached.

### Selectors and labels with a test

| FE selector / label | Reached by (e2e) | Note |
|---|---|---|
| `app-lead-checkout` | `pages/lead-feed/lead-checkout.dialog.ts:31` | dialog root |
| `app-lead-checkout-select-hold` | `pages/lead-feed/lead-checkout.dialog.ts:32` | hold step; `Go to payment` button at :33 |
| `app-lead-checkout-payment` | `pages/lead-feed/lead-checkout.dialog.ts:34` | payment step |
| `app-lead-checkout-payment-stripe` | `pages/lead-feed/lead-checkout.dialog.ts:35` | `Add new card` at :41 |
| `app-lead-checkout-error` | `pages/lead-feed/lead-checkout.dialog.ts:46` | payment error (`.last()`) |
| `app-payment-error .form-error` | `pages/lead-feed/lead-checkout.dialog.ts:48` | card-save error |
| `app-lead-checkout-account-step` | `pages/lead-feed/lead-checkout.dialog.ts:50-57` | labels `Full Name`, `Email`, `Phone Number`, `Code`; `Continue`, `Confirm` |
| `app-lead-checkout-set-password-step` | `pages/lead-feed/lead-checkout.dialog.ts:59-62` | label `Password` |
| `app-lead-checkout-skeleton` | `pages/lead-feed/lead-checkout.dialog.ts:70` | waited hidden |
| Button `Pay Now` / `Save card` | `pages/lead-feed/lead-checkout.dialog.ts:36-37` | pay control |
| `.lead-checkout-order-summary__lead--geo` | `pages/lead-feed/lead-checkout.dialog.ts:39-40` | order-summary geo, the only order-summary hook used |
| `app-lead-card, app-lead-item` | `pages/lead-feed/leads-feed.page.ts:21` | feed card locator |
| `app-lead-card` | `pages/shared-sections/leads-list/leads.section.ts:11,15` | the old card (`lead-card-old`) |
| Toggle `Hide "on hold" and "sold out"` | `pages/shared-sections/leads-list/search-filters.section.ts:87-88` | feed filter |

### Selectors with no test reaching them

- `app-leads-cart`, `app-leads-cart-summary` (and its `total`, `breakdown`, `coupon` children), `app-leads-cart-payment`, `app-leads-cart-item-options`, `app-leads-cart-cclub-upsell`, `app-leads-add-to-cart-button`, `app-leads-minicart`, `app-bottom-nav`, `app-cart-thank-you*`: no test reaches it. No Page Object or UI spec mentions a cart surface.
- `minicart-desktop` / `minicart-mobile` testids (`src/app/shared/components/shopping-cart/leads-minicart/leads-minicart.component.html:3,16`): no test reaches them.
- `app-lead-checkout-order-summary-total` and the label "Charged to card today": no test reaches it.
- `app-lead-checkout-select-hold` option labels (`48-hour hold` and so on): no test selects an option. The dialog only clicks `Go to payment`.
- `app-lead-first-line` (old card, `lead-first-line-old`): no test reaches it.
- `app-lead-checkout-upsell-lead-item`, `app-upsells-offer`: no test reaches them.
- `app-game-mode-lead-card`: no test reaches it.
- `app-lead-checkout-order-summary` breakdown rows: no test reaches them.

### UI specs that use those Page Objects

- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts`
  - `UI-LEADFEED-FLOW-01` (:16): after login the feed shows a card and Buy. Asserts the first `app-lead-card` is visible and has a buy control. Hide-on-hold filter is enabled first (:34).
  - `UI-LEADFEED-FLOW-02` (:42): Exclusive Buy opens checkout and reaches payment. Asserts the payment step, the Stripe host and an enabled Pay button are visible.
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts`
  - `UI-LEADFEED-FLOW-03` (:231): a refused charge shows the processor message verbatim. Asserts the payment error text.
  - `UI-LEADFEED-FLOW-04` (:262): a payment failure reads as plain text, per error shape. Asserts the message is not the generic fallback and is not JSON.
  - `UI-LEADFEED-FLOW-05` (:292): the Pay control works again after a refused payment.
- `tests/ISTL/UI/Guest Buy/guest-buy-smoke.spec.ts`
  - `UI-GUESTBUY-FLOW-01` (:17): guest account, SMS code, then payment step, card, pay, then set password. Asserts the payment step and the Stripe host are visible.
- `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:61-70` (title not read): asserts the first `app-lead-card` shows status, published date, Buy button and city. Uses `leads.section.ts`.

### Test-id vocabulary (`scripts/test-id-registry.json`)

- Grammar `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s` (:3).
- Fitting domains: `CART` (:5), `CART_COUPON` (:6), `CART_CHECKOUT` (:7), `LEAD` (:8), `LEADFEED` (:26), `GUESTBUY` (:31), `PAYMENT` (:22).
- Groups (:33-47): `CREATE`, `READ`, `LIST`, `UPDATE`, `DELETE`, `ACTION`, `SEARCH`, `FILTER`, `PAGE`, `SEC`, `CONC`, `PERF`, `FLOW`. The UI cart-side ids would most likely be `UI-CART_CHECKOUT-FLOW-NN`. No `UI-CART-*` id exists yet.
- Existing cart ids are API-only: `API-CART-*` and `API-CART_CHECKOUT-*` / `API-CART_COUPON-*` (aliases block, :49-377).

### Cart API client (`utils/clients/http/ispeedtolead/routes/api/v2/cart/`)

- `getCart` `cart.ts:172` (GET `/api/v2/cart`)
- `getCartSummary` `cart.ts:189` (GET `/api/v2/cart/summary`)
- `getCompletedCart` `cart.ts:205`
- `addCartItem` `cart.ts:219` (body `AddCartItemBody`, `requests.ts:50`: `leadId`, `buyout`, `company`)
- `removeCartItem` `cart.ts:234`
- `updateCartItemOptions` `cart.ts:248` (body `BuyoutHoldOptionsBody`, `requests.ts:62`: `buyout`, `hold_total_time: number`, no `{0,1,48,666}` union)
- `getBalancePreview` `cart.ts:263`
- `applyCartCoupon` `cart.ts:279` (`ApplyCartCouponBody`, `requests.ts:70`)
- `removeCartCoupon` `cart.ts:294`
- `selectItemCoupon` `cart.ts:308` (`SelectItemCouponBody`, `requests.ts:78`)
- `getItemCoupons` `cart.ts:323`
- `startCheckoutSession` `cart.ts:339`
- `checkout` `cart.ts:353` (`CheckoutCartBody`, `requests.ts:36`: `company`, `platform`, `clickids`, `sessionId`; no payment field)
- `getThankYou` `cart.ts:371`

**Fields the body and response types lack:**
- Cart response `summary` has `total_charge` (`responses.ts:20`) but no `payable_total` or `amount_due`.
- Cart item has `buyout` (`responses.ts:36`) but no `hold_time_snapshot`.
- The `hold_total_time` body field is typed `number`, not the `{0,1,48,666}` set.
- The new 13-field lead card is not in `origin/main` and is not in the e2e client either.

### Cart API specs (not run locally)

- `tests/ISTL/API/crud/cart/`: `cart-concurrency.spec.ts`, `cart-coupons.spec.ts`, `cart-helpers.ts`, `cart-items-crud.spec.ts`, `cart-performance.spec.ts`, `cart-read.spec.ts`, `checkout.spec.ts`. Per the e2e rule these run only on stage CI, not locally.

**Limit:** the Page Object and UI spec sweep covered the selectors and labels in the list above. The Angular template data-testids on the cart components are only the two minicart ones; the rest of the templates were not read.
### Уроки з повернень
- L-077 · decision · icon-system — app-icon host is inline with a block svg: step 5 decides the host once (inline-flex; vertical-align: middle) and verifies one row per layout family, not per-site compensation
- L-082 · system · static-assets — Видалення/перейменування файлу в src/assets лишає його в задеплоєному бакеті (deploy-s3: s3 sync без --delete, terraform-managed). Критерій про 404 / звільнене місце на середовищі = not FE (DevOps): питати на гейті плану, писати в FE-IMPACT; перевіряти за content-type (SPA-fallback дає 200 text/html).
