## round 1 — from review · 2026-10-30T14:49:11+02:00
- AC3 · 🔴 `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1300` — два effect() пишуть стан через patchState (popupViewTracked, trackedCouponId) — порушення rules/async-signals.md — fix: подія через rxMethod/toObservable на computed-тригері з filter + take(1) для payment_popup_view і distinctUntilChanged за coupon._id для user_added_coupon; прибрати обидва поля зі стану й LeadCheckoutStateInterface; поведінка й спеки AC3 без змін
  - failing-input `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1300`: effect на рядках 1300-1309 і 1311-1319 викликає patchState(store, { popupViewTracked: true, ... }) та patchState(store, { trackedCouponId: couponId }).
- AC4 · 🔴 `src/app/shared/utils/lead-card-event-fields.ts:3` — глибокі відносні імпорти ../../pages/leads/… з shared — порушення rules/naming-structure.md — fix: перенести splitCallSummary, isDoubleVerifiedLead, getProviderView у src/app/shared/utils (оновити імпорти в lead-item), імпортувати через @shared/…
  - failing-input `src/app/shared/utils/lead-card-event-fields.ts:3`: import { splitCallSummary } from '../../pages/leads/leads-list/lead-item/components/lead-item-call-summary/call-summary-parts'; (так само рядки 4 і 5)
- AC4 · 🔴 `src/app/shared/components/upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.ts:72` — coupon_price: null дає amount_due: null — fix: `lead.upsale_price ?? (typeof lead.coupon_price === 'number' && lead.coupon_price < lead.price ? lead.coupon_price : lead.price)`
  - failing-input `src/app/shared/components/upsells-offer/lead-checkout-order-complete-upsells-datalayer.service.ts:72`: upsaleLeadPopupView({ price: 118, coupon_price: null, upsale_price: undefined, ... }) -> payment_popup_view.amount_due === null (очікується 118)
  - red-spec: апсел-лід з coupon_price null дає amount_due = price
- AC1 · 🔴 `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:310` — lead_location 'null, UT' коли city або state null — fix: `[item.city, item.state].filter(Boolean).join(', ')`
  - failing-input `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:310`: topCartLeads([{ ...line, city: null, state: 'UT' }])[0].lead_location === 'null, UT'
  - red-spec: рядок без міста дає lead_location 'UT'
- AC3 · 🔴 `src/app/shared/components/lead-checkout/features/analytics.feature.ts:189` — якщо перезапит ціни після купона впав (leadPrices null), user_added_coupon несе amount_due без знижки — fix: не слати user_added_coupon, поки ціна після купона не прийшла (leadPrices() null → події немає)
  - failing-input `src/app/shared/components/lead-checkout/features/analytics.feature.ts:189`: popup відкрито ($118), користувач вводить NEXT70 -> /coupons/code 200 -> /leads/price 500 -> user_added_coupon { coupon_code: 'NEXT70', amount_due: 118 }
  - red-spec: купон прийнято, /leads/price після нього впав → user_added_coupon не йде
- AC3 · 🔴 red: `src/app/shared/components/lead-checkout/features/analytics.feature.spec.ts` — «Відхилений купон події не дає» не червоний на старому коді (red-proof UNPROVEN) — переписати так, щоб тест падав без фічі
closed: implement done 2026-10-30T15:07:00+02:00

## round 2 — from review · 2026-10-30T15:34:40+02:00
- AC3 · 🔴 `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1314` — перевірка ціни стоїть після distinctUntilChanged, тож купон, чий перезапит ціни впав, рахується «баченим» і після успішної ціни user_added_coupon не йде ніколи — fix: перенести умову ціни в тригер: `settledCouponId = computed(() => popupReady() && !store.isCouponLoading() && store.leadPrices() ? (store.coupon()?._id ?? null) : undefined)`, а filter на :1314 звести до `!!couponId`; гостьовий FIRST90 baseline не змінюється
  - failing-input `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1314`: popup відкрито ($118, payment_popup_view пішла) -> getCouponByCode('NEXT70') -> /coupons/code 200 -> /leads/price 500 -> знову getCouponByCode('NEXT70') -> /coupons/code 200 -> /leads/price 200 { sale_price: 35 } -> added() має довжину 0 (очікується 1 з amount_due: 35)
  - red-spec: 500 на перезапиті ціни, потім повтор того самого купона з 200 → рівно одна user_added_coupon з amount_due після купона
  - resolved at gate (agent: блокер первого раунду закрито — Repro re-check fixed ×6) `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1300`
closed: implement done 2026-10-30T15:43:07+02:00

## round 3 — from review · 2026-10-30T15:52:23+02:00
- AC3 · 🔴 `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1307` — baseline не фіксується, коли на popupReady ціна null (автокупон прийнято, його /leads/price впав) — перший купон користувача з'їдається skip(1) — fix: baseline без вимоги ціни, ціна лише для наступних значень: тригер повертає `{ id: store.coupon()?._id ?? null, priced: !!store.leadPrices() }` (або undefined), pipe: `filter(v => v !== undefined), filter((v, i) => i === 0 || v.priced), map(v => v.id), distinctUntilChanged(), skip(1), filter(id => !!id), tap(() => store.trackCouponApplied())`; додати `map` в імпорт rxjs
  - failing-input `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1307`: queryParams { coupon: 'NEXT70' } -> /leads/price 200 { sale_price: 118 } -> /coupons/code 200 (NEXT70) -> /leads/price 500 -> payment_popup_view пішла -> getCouponByCode('OTHER') -> /coupons/code 200 { _id: 'other' } -> /leads/price 200 { sale_price: 50 } -> added() має довжину 0 (очікується 1)
  - red-spec: автокупон з URL, його перезапит ціни впав, потім користувач вводить інший купон з ціною 200 → рівно одна user_added_coupon
closed: implement done 2026-10-30T15:58:15+02:00
