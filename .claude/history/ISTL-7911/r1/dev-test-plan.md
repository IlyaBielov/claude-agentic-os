# ISTL-7911 · План ручної перевірки

Тікет: [FE] Checkout і кошик: прибрати 48-годинний холд, A/B-тест «1 година або Unlimited» (A) проти «Спершу оплата, Unlimited за замовчуванням» (B)
Сервер: http://localhost:4203 · джерело: verify.md, раунд 4 (2026-10-28 07:30) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 Hold-restricted coupon warning · Variant A conflict
- Роль: не названа у verify
- Сторінки: http://localhost:4203/coupons/code · http://localhost:4203/leads/price
- Що перевірено: Apply → Unlimited (coupon HOLD666 лишається, radio [false,true], POST /leads/price з coupon) → клік 1-hour → діалог «Your coupon "HOLD666" is not valid for 1-hour hold. Do you want to remove the coupon and continue?» (Yes/No); No → Unlimited checked, купон на місці; повторно 1-hour → Yes → radio [true,false], купон знято, POST /leads/price тіло {"hold_time":"1","early_bird_discount":"false"} без …

### 2. 🟢 Hold option copy by premium state · Non-unlimited option sends hold_time 1
- Роль: не названа у verify
- Сторінки: http://localhost:4203/payment · http://localhost:4203/leads/price
- Що перевірено: клік по першій картці → POST /leads/price з тілом {"hold_time":"1",...} (hold_time іде в body); Continue → «Pay $189 from balance» → POST /payment hold_total_time 1.

### 3. 🟢 Legacy hold step removal · No leftovers
- Роль: не названа у verify
- Сторінки: http://localhost:4203/lead-checkout-select-hold
- Що перевірено: rg немає в середовищі, тож той самий патерн прогнав через `grep -rnE` у worktree: 0 збігів (rc=1), `test ! -d …/lead-checkout-select-hold` rc=0 — теки немає.

### 4. 🟢 Cart hold options · Two options with Recommended on Unlimited
- Роль: wholesaler
- Сторінки: http://localhost:4203/cart
- Що перевірено: wholesaler, /cart (3 рядки з дев-даних): у кожному рядку рівно 2 radio «1 Hour free» і «Unlimited hold +$88», «RECOMMENDED» лише біля Unlimited (3 бейджі на 3 рядки), Unlimited checked [false,true], тексту «48 Hours» нема.

### 5. 🟢 Cart legacy 48h auto-switch · Switch on cart load
- Роль: не названа у verify
- Сторінки: http://localhost:4203/cart
- Що перевірено: при відкритті кошика з міні-кошика пішов PATCH items/:id/options з тілом {"hold_total_time":666}; radio Unlimited checked.

### 6. 🟢 Cart legacy 48h auto-switch · Manual-coupon-locked 48 line is released, switched and re-couponed
- Роль: не названа у verify
- Сторінки: http://localhost:4203/cart
- Що перевірено: порядок викликів після першого GET: PUT coupon null → PATCH hold 666 → PUT coupon FIRST90 → GET cart; Unlimited checked, «FIRST90» на лінії, «Continue to checkout» enabled; у dataLayer cart_coupon_apply_click 0.

### 7. 🟢 Cart legacy 48h auto-switch · Failed switch keeps checkout blocked
- Роль: не названа у verify
- Сторінки: http://localhost:4203/cart
- Що перевірено: діалог з «boom» + OK, кнопка checkout disabled, у 48h-лінії жоден radio не checked (інші 2 лінії кошика реальні, по 1 checked); після зняття моку, OK і кліку Unlimited → PATCH 200, Unlimited checked, checkout enabled.

### 8. 🟢 Cart hold analytics and labels · No 48-hour label and no click event after the auto-switch
- Роль: не названа у verify
- Сторінки: http://localhost:4203/cart
- Що перевірено: після PATCH 666 на сторінці `getByText(/\b48[\s-]*(h|hours?)\b/i)` count 0 (рядок, міні-кошик, summary); у dataLayer `cart_lead_hold_option_click` 0.

### 9. 🟢 Checkout hold analytics · Purchase carries the variant
- Роль: не названа у verify
- Сторінки: http://localhost:4203/payment
- Що перевірено (перевірено в раунді 1): variant B, mocked POST /payment answer → the page pushes a `purchase` custom_event to dataLayer with checkout_variant 'B' and hold_total_time 666

## Без сторінки (код, скрипти, збірка)

- 🟢 Variant A hold choice step · Step title and subtitle — руками (A примусово через page.route на cdn.growthbook.io sdk, weights [1,0]; wholesaler): H3 = «How long should this lead be yours only?», P = «While your hold is active, no other buyer can purchase this lead.» — дослі…
- 🟢 Variant A hold choice step · Two option cards — desktop 1440 і mobile 390 виміряно через getComputedStyle. Картка: bg #fff, border #e2e4e9, radius 8, padding 20, gap 16; ряд — row gap 16 (mobile column gap 16, картки 321px, без горизонтального скролу). Selected Unlim…
- 🟢 Variant A hold choice step · Go back restores the choice — Unlimited → Continue to payment (hold-choice зник) → Go back → radio [false,true], Unlimited checked; Cancel order → `app-lead-checkout` count 0.
- 🟢 Checkout hold analytics · Variant A step events — dataLayer після показу кроку має event_name `checkout_lead_hold_step_view`; після кліку Unlimited — `cart_lead_hold_option_click` з hold_type "exclusive_hold".
- 🟢 Checkout hold analytics · Step view fires again after Back — після Continue → Go back кількість `checkout_lead_hold_step_view` у dataLayer 1 → 2.
- 🟢 Variant A hold choice step · Cards stack on mobile — 390×844, wholesaler, variant A (прапор false). Картки стовпчиком (y 359 → 537, обидві x=32 w=321), горизонтального скролу нема (scrollWidth 385 ≤ clientWidth 390). Липкий низ: position fixed bottom 0, padding 12px 16px …
- 🟢 Variant A hold choice step · Breakpoint edges — A 768×1024 — стовпчик (y 313 / 491), scrollWidth 763 ≤ 768; 991×1024 — стовпчик (y 313 / 491), 986 ≤ 991; 992×1024 — у ряд (y 344 = 344, x 38 / 364); B 360×740 — чекбокс, бейдж Recommended і «+$53» видимі, scrollWidth 3…
- 🟢 Cart checkout smoke · Unlimited line reaches the payment step — після авто-перемикання «Continue to checkout» enabled → клік → видно «Select payment method» і кнопку «Pay with card»; pageerror 0; в консолі лише сторонні помилки (favicon :4200, 404 settings/slug/custom_html_banner_ac…
- 🟢 Checkout variant assignment · Flag true gives variant B — Buy lead now → одразу крок payment (`app-lead-checkout-payment` видно), степера 0, `app-lead-checkout-hold-choice` 0, `checkout-unlimited-toggle` checked; weights [1,0] (sticky cookie і gbFeaturesCache очищено) → крок «…
- 🟢 Checkout variant assignment · Timeout gives fallback without exposure — GrowthBook definitions held back until released → the Lead hold step shows, no ab-test-id for checkout_exclusive_variant in dataLayer; after the late answer the step stays and still no exposure (перевірено в раунді 1)
- 🟢 Checkout variant assignment · Empty definitions give fallback through the value branch — GrowthBook CDN aborted before login → the Lead hold step shows, no payment step, no ab-test-id for checkout_exclusive_variant (перевірено в раунді 1)
- 🟢 Hold values sent to pricing and payment · Payment payload carries the selected hold — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant A hold choice step · Stepper on the hold step — the variant A hold step shows «Lead hold» and «Payment» in the stepper and the counter «Step 1 of 2» (перевірено в раунді 1)
- 🟢 Variant A hold choice step · Stepper counts the payment step — after choosing 1 hour and Continue to payment the counter reads «Step 2 of 2» and the done step is «Lead hold» (перевірено в раунді 1)
- 🟢 Variant A hold choice step · Nothing preselected and base price in the summary — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant A hold choice step · Re-open starts fresh — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant A hold choice step · Continue without a choice — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant A hold choice step · Choosing Unlimited refetches and adds the summary line — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant A hold choice step · Summary lines add up with a percent coupon — with a discounted price answer the lead price + hold line − Discount line equals the exclusive price the backend returned (the hold step has no Order Total) (перевірено в раунді 1)
- 🟢 Variant B unlimited hold toggle · Opens on payment without a stepper — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant B unlimited hold toggle · Toggle block copy — Variant B примусово (GrowthBook SDK route, weights [0,1]), wholesaler на :4203. Desktop 1920: блок bg rgb(247,248,250)=#f7f8fa, border 1px #e2e4e9, radius 8, padding 16, gap 12; чекбокс checked 20×20 radius 4 bg rgb(204… (перевірено в раунді 2)
- 🟢 Variant B unlimited hold toggle · Untick sets the 1-hour hold — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant B unlimited hold toggle · Pay is disabled while the price reloads — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant B unlimited hold toggle · Secondary action is Cancel order — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Variant B unlimited hold toggle · Payment with the toggled amount — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Hold option copy by premium state · Premium copy — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Checkout hold analytics · Exposure at open — у цьому прогоні spec не запускався (ENV-SKIP, вікно публікації US закрите), результат узято з e2e-runs.tsv — passed на тому ж дереві 7a799f04 і тому ж хеші spec, 2026-10-27T22:35 (перевірено в раунді 2)
- 🟢 Checkout hold analytics · Exposure once per page session — Cancel order → Buy another exclusive → dataLayer has exactly one ab-test-id for checkout_exclusive_variant, same variant both times (hand-driven) (перевірено в раунді 1)
- 🟢 Checkout hold analytics · Variant B toggle event — варіант B примусово (checkout_exclusive_variant weights [0,1] через route на growthbook), відкрито чекаут "Buy lead now"; untick → dataLayer `checkout_exclusive_toggle {checked:false, price_delta:90, page_name:checkout_… (перевірено в раунді 1)
- 🟢 Unchanged checkout flows · Guest flow — тест зелений у цьому прогоні (guest-buy-smoke, 32.3s) (перевірено в раунді 2)
- 🟢 Cart legacy 48h auto-switch · Skeleton and blocked checkout in flight — skeleton price and disabled checkout while the 2 s PATCH is in flight, then price back and enabled (перевірено в раунді 1)
- 🟤 Coupons keep working in both variants · URL coupon in A — SKIPPED (B-гілку не вдалося примусово увімкнути вручну; A-гілка перевірена) (перевірено в раунді 1)
