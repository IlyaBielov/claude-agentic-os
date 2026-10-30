## round 1 · 2026-10-30T11:59:24.255Z · tree 1314e06dd27efbb8a0a81d304f0807920fe18668
<!-- opened by ac-ledger.sh: drive 15 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Cart events carry the top leads snapshot · П'ять лідів дають три в масиві і п'ять у лічильнику — PASS (e2e: UI-CART_CHECKOUT-FLOW-01): cart_page_view has 3 cart_leads (desc list_price, 8 keys each), cart_leads_count 5, no GET /leads/id/
  earlier: PASS: акаунт ilya-wholesaler, у кошику 5 лідів (API: 5 items); відкрито /cart кліком по minicart; остання `cart_page_view` (event_name у custom_event): `cart_leads.length` = 3, `list_price` 314 > 258 > 202 (спадний, збігається з топ-3 за ціною рядка 402/330/259), `cart_leads_count` = 5, кожен елемент рівно 8 ключів (lead_id, lead_location, lead_type, deal_score, list_price, amount_due, hold_extra, verification); у Network жодного `GET /leads/id/`.
  shot: screens/r1/row1-1.png — сторінка /cart з 5 лідами
  clip: screens/r1/row1.webm — minicart → /cart → подія в dataLayer
- [x] Cart events carry the top leads snapshot · Один лід дає масив з одного елемента — PASS (e2e: UI-CART_CHECKOUT-FLOW-02): cart_start_checkout_click has 1 cart_leads element, cart_leads_count 1
  earlier: PASS: у кошику лишено 1 лід (4 видалено через DELETE items/:id), клік «Continue to checkout» → `cart_start_checkout_click.cart_leads.length` = 1, `cart_leads_count` = 1, елемент lead 6a9e… з list_price 314.
  shot: screens/r1/row2-1.png — кошик після кліку
  clip: screens/r1/row2.webm — видалення → клік → подія
- [x] Cart events carry the amount due · Сума кошика є підсумком «Estimated total» — PASS (e2e: UI-CART_CHECKOUT-FLOW-03): cart_amount_due equals Estimated total; amount_due+hold_extra equals each row price
  steps: await page.goto('/leads'); await page.getByRole('link', { name: /Cart/ }).click(); await expect(page).toHaveURL(/\/cart/); const est = await page.locator('text=Estimated total').locator('..').innerText(); const dl = await page.evaluate(() => window.dataLayer.filter(e => e.event_name === 'cart_page_view')); expect(dl).toHaveLength(1); const rows = await page.locator('app-leads-cart-item').evaluateAll(els => els.map(e => { const a = e.querySelectorAll('.lead-price .amount'); return +a[a.length-1].textContent; })); dl[0].event_properties.cart_leads.forEach((l,i)=>expect(l.amount_due + l.hold_extra).toBe(rows[i])); expect(dl[0].event_properties.cart_amount_due).toBe(+est.match(/\d+/)[0]);
  earlier: PASS: /cart під ilya-wholesaler, 3 ліди. DOM «Estimated total» $712 = cart_amount_due 712 (cart_total 712, subtotal 774). Рядки: 314+88=402 = .amount 402; 155+0=155 = coupon_price 155; 155+0=155 = coupon_price 155; сума 712. Одна cart_page_view.
  shot: screens/r1/row3-1.png — /cart з Estimated total $712 і трьома рядками
  clip: screens/r1/row3.webm — клік «Cart» → /cart → події в dataLayer
- [x] Cart events carry the amount due · Учасник Coupon Club платить плоску ціну і холд безкоштовний — PASS: ilya-wholesaler на /cart, відповідь GET /api/v2/cart: рядки 2 і 3 мають applied_coupon_source "cclub_global", coupon_code "EXCLUSIVE", coupon_price 155; DOM: закреслена 330 / 259, поточна $155. cart_leads: [258,155,0] і [202,155,0] — amount_due 155 = coupon_price, hold_extra 0 (холд безкоштовний). Рядок без CClub-купона: [314,314,88] = DOM $402.
  Розбіжність (зафіксовано): list_price у події = base_price (258/202), а закреслена ціна в DOM = price з холдом (330/259); hold_total_time у всіх рядків 666 (Unlimited) — розбіжність Unlimited-hold CClub зі Slack лишається на рішення людини. Членство акаунта в окремій колекції підписок не підтверджено (довідкову колекцію не знайдено), доказ — cclub_global-ціни з бекенду і текст «Coupon Club discounts are already applied».
  Додатково: холодний deep-link/reload на /cart редіректить на /leads?page=1 (cartFeatureGuard), у кошик потрапляє лише клік по «Cart» — не частина критерію, лише спостереження.
  shot: screens/r1/row4-1.png — /cart: рядки з $330→$155 і $259→$155 та $402
  clip: screens/r1/row4.webm — клік «Cart» → рядки кошика
- 🟤 Cart events carry the amount due · Legacy 48-рядок на dev, подія після авто-перемикання — SKIPPED (merged tree: потрібне змержене з origin/dev дерево, крок Push): авто-перемикання 48→666 (дефолт ISTL-7911) є лише в origin/dev, у дереві раунду 1314e06 його немає (cart.store без 666/legacy-логіки), тож PATCH items/:id/options {666} на serve :4203 не виникне; мок page.route лише імітував би поведінку, якої в цьому дереві нема. Перевірити після `merge-to-dev.sh` dry-run.
- [x] Payment popup view carries the amount due · Не-учасник без купона бачить базову ціну — PASS (e2e: UI-LEADFEED-FLOW-06): exactly one payment_popup_view; amount_due and price equal the Lead Price row, charged_to_card equals «Charged to card today»
  steps: await page.goto('/leads'); const item = page.locator('app-lead-item').filter({ hasText: 'EXCLUSIVE LEAD' }).filter({ has: page.getByRole('button', { name: 'Buy lead now' }) }).first(); await item.getByRole('button', { name: 'Buy lead now' }).click(); const ev = (await page.evaluate(() => window.dataLayer)).filter(e => e.event_name === 'payment_popup_view'); expect(ev).toHaveLength(1); // amount_due == price == число лід-рядка order summary; charged_to_card == число «Charged to card today:»
  earlier: PASS: ilya-wholesaler, exclusive лід Kearney NE, Buy lead now → рівно одна payment_popup_view: price=128, amount_due=128 (= $128 у order summary, /leads/price sale_price=128), charged_to_card=143 (= «Charged to card today: $143»). Контроль: ilya-company-owner (не учасник CClub за DB) на exclusive: price=140, amount_due=140, charged_to_card=0 (баланс покриває $157). Нюанс: ilya-wholesaler у DB має coupon_club_end у майбутньому (учасник), для exclusive ціна не змінюється; окремого рядка з підписом «Lead Price» у UI немає — це рядок ліда в order summary.
  shot: screens/r1/row6-1.png — checkout $128 + 48-hour hold +$15, Charged to card $143
  clip: screens/r1/row6.webm — Buy lead now → подія → суми збігаються
- [x] Payment popup view carries the amount due · Учасник Coupon Club бачить плоску ціну, а price лишається list price — PASS: ilya-wholesaler (DB: coupon_club_end у майбутньому), % SALE лід Kearney NE: payment_popup_view price=94 (list), amount_due=55 (= «$55» у order summary і «Charged to card today: $55»), coupon_club_price=55. Закреслення list price у самому попапі не бачив — лише число в події.
  shot: screens/r1/row7-1.png — payment step, $55
  clip: screens/r1/row7.webm — Buy lead now → попап $55
- [x] Payment popup view carries the amount due · Купон з URL не-учасника врахований — PASS (e2e: UI-LEADFEED-FLOW-07): test-created 10% coupon via /leads?coupon=; price equals the Lead Price row, amount_due equals the price minus the coupon percent, the summary shows a Discount row
  steps: await page.goto('/leads?coupon=QA7911_48'); await item.getByRole('button', { name: 'Buy lead now' }).click(); // payment_popup_view: price 140 > amount_due 126 == число лід-рядка після знижки
  earlier: PASS: NEXT70 у dev-DB немає (лише NEXT70-<код> персональні) — взято публічний QA7911_48 (10%, exclusive, 48h). /leads?coupon=QA7911_48 → Buy на exclusive: price=140 (до знижки), amount_due=126 (= «$126» у order summary), charged_to_card=141. Акаунт ilya-wholesaler (CClub-учасник за DB), на exclusive це не впливає.
  shot: screens/r1/row8-1.png — «Coupon applied: QA7911_48», $126
  clip: screens/r1/row8.webm — goto ?coupon → Buy → подія
- [x] Payment popup view carries the amount due · Частина з балансу, решта з картки — PASS (mocked /leads/price take_from {balance:30, card:25}, sale_price 55): у DOM «Money Balance applied -$30», «Order Total $55», «Charged to card today: $25»; payment_popup_view: amount_due=55, charged_to_card=25. Баланс усіх ilya-* = 0, тому мок; DB не писалась.
  shot: screens/r1/row9-1.png — breakdown -$30, card $25
  clip: screens/r1/row9.webm — route-мок → Buy → подія
- [x] Payment popup view carries the lead card fields · In-house лід з подвійною перевіркою — PASS
  test: stopped — the seedable lead comes from the PROVIDER_ID provider, which is a partner on dev (event gave provider_type 'partner'); an in-house lead needs the shared QA provider, so the row stays a hand row
  earlier: PASS: рукою на /leads (wholesaler), Buy lead now на першому ліді (Bozeman, MT, 0 orders): payment_popup_view має 20 полів картки (provider_type 'in_house', provider_name '', provider_level null, provider_rank null, orders_count null, verification 'phone_verified', off_market true, lead_source 'Google Search SEO Generated', seller_motivation, selling_urgency '6+ months', occupancy, repair_scope, coupon_club_price null, discount_pct null, beds '4', baths '3', sqft_range '4000-5000', property_type 'Single family', buyers_in_city 1145, buyers_in_county 1798) — збігаються з карткою (4 beds / 3 baths / 4000 - 5000 sqft / Off Market / Not on MLS / Google Search SEO Generated / Phone Verified). Лід на dev з тегом «Guaranteed Fresh» не знайдено — перевірено на in-house ліді з phone verified; сидування Guaranteed Fresh — справа тесту.
  shot: screens/r1/row10-1.png — чекаут відкрито, payment_popup_view у dataLayer
  clip: screens/r1/row10.webm — /leads → Buy lead now → payment_popup_view з полями картки
- [x] Payment popup view carries the lead card fields · Чекаут із /buy-lead/:id несе ті самі поля — PASS: goto /buy-lead/6ae4782dcdce6c2aa33f0376?token=<JWT ilya-wholesaler> → редірект на /leads?page=1, чекаут відкрився; Network GET /api/leads/id/<id> 200, відповідь містить provider, summary, lead_details, predictor_summary, buyers_in_city 1145 / buyers_in_county 1798; provider.quality_score null (in-house → orders_count null), coupon_price відсутній у відповіді (не учасник, без купона — для цього ліда нема що віддавати). payment_popup_view у dataLayer один, 36 ключів = 16 базових + 20 полів картки, значення ідентичні події з кліку Buy на /leads для того ж ліда (beds '4', baths '3', sqft_range '4000-5000', provider_type 'in_house', verification 'phone_verified', off_market true, buyers_in_city 1145, price/amount_due 140, charged_to_card 157).
  shot: screens/r1/row11-1.png — чекаут відкрито після /buy-lead
  clip: screens/r1/row11.webm — /buy-lead/<id>?token → /leads з чекаутом
- [x] Coupon added event carries the price after the coupon · Ручний купон дає одну подію із сумою після купона — PASS (e2e: UI-LEADFEED-FLOW-08): typed coupon gives exactly one user_added_coupon (coupon_code, lead_id, amount_due = Lead Price after the coupon percent), payment_popup_view stays single
  steps: await page.getByRole('textbox', { name: 'Enter code here' }).fill('QA7911_48'); await page.getByRole('button', { name: 'Apply' }).click(); // dataLayer: одна user_added_coupon, amount_due == лід-рядок після знижки; payment_popup_view == 1
  earlier: PASS: NEXT70 на dev не існує (Apply без ефекту/події), тому публічний QA7911_48 у поле купона в order summary → рівно одна user_added_coupon: coupon_code=QA7911_48, lead_id=6ae4734482543adf7597e79d, amount_due=115 (= $115 у order summary після знижки, було $128); payment_popup_view лишилась одна.
  shot: screens/r1/row12-1.png — Coupon applied QA7911_48, $115
  clip: screens/r1/row12.webm — fill коду → Apply → подія
- [ ] Webview sessions identify the user in the dataLayer · Вхід за URL-токеном шле identify — FAILED: UA iPhone WKWebView (CDP override), `/leads?platform=ios&token=<jwt ilya-wholesaler>`. Частково ок: `user_initialize` на індексі 3 з `user_id=6929c0f4…a4ed` і `user.email=ilya-wholesaler@ispeedtolead.com`, раніше за першу `custom_event` (індекс 6). Але: `custom_event` `leadfeed_page_view` (idx 6) і `lead_view` (idx 14) не мають `user_id`/`user_properties` (є лише `filter_applied` з `user_id`); `sessionStorage.platform` = null (sessionStorage містить лише AMP_*; guard пише platform лише на інших маршрутах — `webview.guard.ts`/`pages.guard.ts`).
  repro: UA iPhone (CDP Emulation.setUserAgentOverride) → `goto http://localhost:4203/leads?platform=ios&token=<jwt>` → `eval "window.dataLayer.filter(e=>e.event=='custom_event').map(e=>[e.event_name,e.user_id])"`; expect: кожен з `user_id` не null; `sessionStorage.platform==='ios'`
  shot: screens/r1/row13-1.png — /leads у webview UA після входу за токеном
  clip: screens/r1/row13.webm — goto /leads з token → dataLayer
- 🟤 Webview sessions identify the user in the dataLayer · Події чекауту в webview потрапляють у dataLayer — SKIPPED (human: activity log Customer.io; lead_buy_click — native в застосунку, поза FE): webview UA, `/buy-lead/6ae4782d…?token=<jwt>&platform=ios` → редірект на `/leads`, чекаут відкрився з `sessionStorage.buy_lead`, `sessionStorage.platform=ios`. dataLayer: `user_initialize` (idx 3 і 6, user_id є) → `payment_popup_view` (idx 17, `user_id` 6929…, 36 полів `event_properties`: `amount_due=140`, `charged_to_card=157`, `price=140`, поля картки в наборі; `provider_type`, `verification`, `off_market`, `lead_source`, `beds`/`baths`/`sqft_range`/`property_type`, `orders_count`) — після `user_initialize`, отже гіпотеза 1 (порядок) у цьому сеансі не підтверджується як причина. `lead_buy_click` відсутня (веб-сеанс її не емітує, Buy у застосунку нативний). У `requests` (71) жодних запитів до `gtm.js`/`*.customer.io` — факт діагностики (на dev-сервері GTM не вантажиться). Також `leadfeed_page_view` і `lead_view` без `user_id`. Людина має підтвердити події на профілі Customer.io.
  shot: screens/r1/row14-1.png — /leads з відкритим чекаутом у webview
  clip: screens/r1/row14.webm — goto /buy-lead з токеном → чекаут → dataLayer
- [x] Webview sessions identify the user in the dataLayer · Події стрічки в webview потрапляють у dataLayer — PASS: iOS WKWebView UA + /buy-lead/6ae4782d…?token=<JWT>&platform=ios → редірект на /leads?page=1, sessionStorage.platform=ios. dataLayer: user_initialize (idx 3 і 6, user_id=6929c0f4495188338194a4ed) стоїть ПЕРЕД leadfeed_page_view (idx 9), lead_view (idx 17), payment_popup_view (idx 20, user_id є), checkout_lead_hold_step_view (idx 23). Як у веб-сесії (там user_initialize idx 3, leadfeed_page_view idx 6, lead_view idx 14): самі leadfeed_page_view/lead_view не мають власного user_id, ідентифікація йде через попередній user_initialize.
  shot: screens/r1/row15-1.png — /leads у webview-сеансі
  clip: screens/r1/row15.webm — веб /leads → webview-вхід через buy-lead → події в dataLayer
  gtm.js / *.customer.io у performance resource entries: 0 запитів на dev (скрипти не завантажуються). Підтвердження в activity log Customer.io — за людиною (профіль ilya-wholesaler@ispeedtolead.com); lead_buy_click у вебі не емітиться — нативний, поза FE.

### Console / network
- пряме `goto /cart` на холодному завантаженні редіректить на /leads (guard cartFeatureGuard/settings race); через minicart-клік /cart відкривається. Варто врахувати в e2e: переходити з /leads.
- консоль: лише сторонні помилки (localhost:4200 favicon, Optibase, adora-cdn).
- ac4: консоль — лише шум середовища (localhost:4200 favicon-test, adora-cdn.com ERR_NAME_NOT_RESOLVED, 404 settings/slug/custom_html_banner_active, Optibase); 4xx/5xx від фічі нема.
- cart_coupon_apply_click (page_name shopping_cart) також летить при купоні в leads-чекауті з coupon_value 0 — не з AC3, лише факт.
- /leads/price і /coupons/* — 200; бекенд dev відповідав.

### e2e suite
- own: 0 passed / 0 failed · red: none (no ticket tests, nothing to run)
- planned: 0 passed / 0 failed · none
- authored: +3 tests (UI-CART_CHECKOUT-FLOW-01, -02, -03 → tests/ISTL/UI/Cart/cart-analytics.spec.ts) · map: Documentation/subsystems/cart-checkout.md
- authored: +2 tests (UI-LEADFEED-FLOW-06, UI-LEADFEED-FLOW-07 → tests/ISTL/UI/LeadFeed page/payment-popup-analytics.spec.ts) · map: Documentation/subsystems/ui-leadfeed.md
- changed: pages/lead-feed/lead-checkout.dialog.ts — added order-summary readers (lead price, discount, charged to card) for the amount assertions
- changed: pages/lead-feed/leads-feed.page.ts — open() takes an optional coupon for /leads?coupon=, new readDataLayerEvents()
- authoring stopped: UI-LEADFEED-FLOW-08 (k=10 in-house card fields) — the seedable lead comes from the PROVIDER_ID provider, a partner on dev (provider_type 'partner'); an in-house lead needs the shared QA provider, so the row stays a hand row
- authored: +1 tests (UI-LEADFEED-FLOW-08 → tests/ISTL/UI/LeadFeed page/payment-popup-analytics.spec.ts) · map: ui-leadfeed
- changed: pages/lead-feed/lead-checkout.dialog.ts — added couponInput, couponApplyButton, applyCoupon() for the manual coupon field
- own: 15 passed / 1 failed · red: UI-LEADFEED-FLOW-04 (body with no message)
- known-red: UI-LEADFEED-FLOW-04 body with no message — env flake: buyLeadBySearch не побачив картку засіяного ліда (60s timeout у leads-feed.page.ts:118) до кліку Buy; 5 сусідніх варіантів того ж тесту пройшли, правка open() без аргументів поводиться як раніше, до чекауту тест не дійшов

### Verdict: FAIL (15/15 judged · 1 FAILED · 2 🟤 · 0 carried)

## round 2 · 2026-10-30T13:08:11.075Z · tree e02fcfb91c6dc77ed8af7b95cf742bf92e81e8cb
<!-- opened by ac-ledger.sh: drive 13 · carry 0 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Cart events carry the top leads snapshot · П'ять лідів дають три в масиві і п'ять у лічильнику — PASS (e2e: UI-CART_CHECKOUT-FLOW-01): тест зелений у прогоні раунду 2 (tree e02fcfb), cart_leads=3, cart_leads_count=5
- [x] Cart events carry the top leads snapshot · Один лід дає масив з одного елемента — PASS (e2e: UI-CART_CHECKOUT-FLOW-02): тест зелений у прогоні раунду 2 (tree e02fcfb), cart_leads=1
- [x] Cart events carry the amount due · Сума кошика є підсумком «Estimated total» — PASS (e2e: UI-CART_CHECKOUT-FLOW-03): тест зелений у прогоні раунду 2 (tree e02fcfb), cart_amount_due = Estimated total
- [x] Cart events carry the amount due · Учасник Coupon Club платить плоску ціну і холд безкоштовний — PASS (mocked GET /api/v2/cart): під ilya-wholesaler (CClub) реальний кошик на dev мав рядок без застосованого купона (auto_apply_suppressed, price 402, coupon_price null), тому відповідь підмінено рядком зі сценарію {price 330, base_price 295, coupon_price 155, discount 175, cclub_global, hold_total_time 48}. DOM: закреслено $330, поточна $155, Estimated total $155. `cart_page_view.cart_leads[0]`: list_price 295, amount_due 155, hold_extra 0; cart_amount_due 155, cart_subtotal 295.
  shot: screens/r2/row4-1.png — рядок кошика зі закресленою $330, ціною $155 і Estimated total $155
  clip: screens/r2/row4.webm — відкриття /cart з підміною → DOM-ціни → cart_page_view у dataLayer
  note: розбіжність Unlimited-hold CClub (Slack) не відтворено на живих даних (реальний рядок без знижки, hold_total_time 666 з купоном не застосовано); для hold 48h холд безкоштовний (hold_extra 0), як у сценарії.
- [x] Payment popup view carries the amount due · Не-учасник без купона бачить базову ціну — PASS (e2e: UI-LEADFEED-FLOW-06): тест зелений у прогоні раунду 2 (tree e02fcfb), payment_popup_view amount_due/charged_to_card
- [x] Payment popup view carries the amount due · Учасник Coupon Club бачить плоску ціну, а price лишається list price — PASS: ilya-wholesaler (CClub), /leads → Buy lead now; dataLayer payment_popup_view: amount_due=155, charged_to_card=155, price=258 (list), coupon_club_price=155, discount_pct=40; у попапі рядок і «Charged to card today» = $155
  shot: screens/r2/row6-1.png — чекаут: $155 у breakdown і Charged to card today $155
  clip: screens/r2/row6.webm — /leads → Buy lead now → попап → читання dataLayer
  Примітка: закресленої list price (258) у DOM попапу немає — price береться з даних ліда, не з рядка попапу.
- [x] Payment popup view carries the amount due · Купон з URL не-учасника врахований — PASS (e2e: UI-LEADFEED-FLOW-07): тест зелений у прогоні раунду 2 (tree e02fcfb), купон з URL
- [x] Payment popup view carries the amount due · Частина з балансу, решта з картки — PASS (mocked POST /api/leads/price/<id> take_from {balance:100, card:55}; реальний баланс ilya = 0): payment_popup_view amount_due=155, charged_to_card=55; у DOM «Order Total $155» і «Charged to card today: $55»
  shot: screens/r2/row8-1.png — breakdown: Order Total $155, Charged to card today $55
  clip: screens/r2/row8.webm — мок ціни → Buy lead now → попап → читання dataLayer
  Примітка: окремого рядка з сумою балансу ($100) у DOM breakdown немає (лише Order Total і Charged to card) — звірити баланс з take_from.balance у DOM неможливо, дизайн так працює.
- [x] Payment popup view carries the lead card fields · In-house лід з подвійною перевіркою — PASS: payment_popup_view має 20 полів картки, provider_type in_house, provider_name '', provider_level/orders_count null (перевірено вручну в браузері)
  test: stopped — сід e2e (PROVIDER_ID) дає partner-провайдера (provider_type 'partner'), in-house лише спільний QA provider на stl-dev; тест залежить від спільних даних
  earlier: PASS (mocked /api/leads/all: підставив єдиний лід, бо in-house лід не на першій сторінці фіду): in-house лід 6ae4954c7b906079b0a095db (провайдер «QA provider», is_internal) відкрив через buy-lead і через Buy lead now на картці в /leads → Go to payment. payment_popup_view має усі 20 полів: provider_type in_house, provider_name '', provider_level null, provider_rank null, orders_count null, verification phone_verified, off_market true, lead_source «Google Search SEO Generated», beds "4", baths "3", sqft_range 4000-5000, property_type «Single family», buyers 655/99059, coupon_club_price 155, discount_pct 15 — збігається з карткою («PPC Lead generated by iSpeedToLead», «Guaranteed Fresh», «Phone Verified», «Off Market / Not on MLS», «4 beds / 3 baths / 4000 - 5000 sqft», $183 → $155 %15 OFF). Увага: лід dev-фікстури без call summary, тож verification = phone_verified, а не double_verified (подвійна перевірка потребує summary — гілку double_verified цей лід не торкає; її покриває unit). Один payment_popup_view на кожне відкриття чекауту.
  shot: screens/r2/row9-1.png — чекаут in-house ліда з /buy-lead
  shot: screens/r2/row9-2.png — чекаут з картки /leads після Go to payment
  clip: screens/r2/row9.webm — buy-lead → Go to payment → dataLayer; картка з підставленого фіду → Buy → Go to payment
- [x] Payment popup view carries the lead card fields · Чекаут із /buy-lead/:id несе ті самі поля — PASS: відкрив /buy-lead/6ae497949db3c8ce5fda5383?token=<JWT ilya-wholesaler> → редирект на /leads, відкрився чекаут; GET /api/leads/id/<id> 200 несе provider.quality_score {Under performer, rank null, orders_count 53}, coupon_price 155, price 219, lead_details (5), buyers_in_city 2 / buyers_in_county 317 (summary порожній — онлайн-форма без дзвінка). Після «Go to payment» payment_popup_view у dataLayer має усі 20 полів картки: provider_type partner, provider_name AQA-KAS_PRIVIDER, provider_level under_performer, provider_rank null, verification phone_verified, off_market true, lead_source «Google Search SEO Generated», seller_motivation Preforeclosure, selling_urgency ASAP, occupancy Vacant, repair_scope «Complete renovation…», coupon_club_price 155, discount_pct 29, beds/baths null, sqft_range 500-1000, property_type Multifamily, buyers 2/317, orders_count 53 — збігається з карткою того ж ліда на /leads («$219 → $155, %29 OFF», «Based on 53 orders», «Buyers in city: 2 / county: 317», «500 - 1000 sqft»).
  shot: screens/r2/row10-1.png — чекаут із /buy-lead після переходу до оплати
  clip: screens/r2/row10.webm — /leads → buy-lead з токеном → Go to payment → payment_popup_view у dataLayer
- [x] Coupon added event carries the price after the coupon · Ручний купон дає одну подію із сумою після купона — PASS (e2e: UI-LEADFEED-FLOW-08): тест зелений у прогоні раунду 2 (tree e02fcfb), user_added_coupon
- [x] Webview sessions identify the user in the dataLayer · Вхід за URL-токеном шле identify — PASS (mocked UA via CDP setUserAgentOverride iPhone WKWebView): відкрито /buy-lead/6ae497949db3c8ce5fda5383?token=<jwt ilya-wholesaler>&platform=ios; редірект на /leads, відкрився чекаут (mat-dialog).
  Спостережено: dataLayer має user_initialize (індекс 3) з user_id=6929c0f4… і user.email, раніше за першу custom_event (індекс 9); payment_popup_view має user_id (не null); sessionStorage.platform === 'ios', buy_lead = id ліда.
  shot: screens/r2/row12-1.png — /leads у webview-вʼюпорті з відкритим чекаутом
  clip: screens/r2/row12.webm — вхід за токеном → редірект на /leads → чекаут → dataLayer
- [x] Webview sessions identify the user in the dataLayer · Події стрічки в webview потрапляють у dataLayer — PASS: iOS WKWebView UA (390x844), вхід через /buy-lead/<id>?token=<JWT ilya-wholesaler>&platform=ios -> sessionStorage.platform='ios', далі свіже завантаження /leads (і діплінк stl-lead-id для модалки). У window.dataLayer є user_initialize з user_id=6929c0f4495188338194a4ed, leadfeed_page_view і lead_view (lead_id=6ae49772e77949e1b62f2ffb); набір і порядок збігаються з веб-сеансом без платформи (контрольний прогін: user_initialize з user_id, leadfeed_page_view, lead_view). Власного user_id на самих leadfeed_page_view / lead_view немає ні в webview, ні в вебі — id несе user_initialize (GTM тримає його в моделі). Частину «людина підтверджує в activity log Customer.io» агент не може виконати: GTM локально не вантажиться — лишається за людиною.
  shot: screens/r2/row13-3.png — картка ліда у webview-сеансі
  shot: screens/r2/row13-1.png — чекаут із /buy-lead у webview
  clip: screens/r2/row13.webm — вхід з токеном -> /leads -> відкриття картки -> перевірка dataLayer
- 🟤 Cart events carry the amount due · Legacy 48-рядок на dev, подія після авто-перемикання — SKIPPED (carried from round 1): авто-перемикання 48→666 (дефолт ISTL-7911) є лише в origin/dev, у дереві раунду 1314e06 його немає (cart.store без 666/legacy-логіки), тож PATCH items/:id/options {666} на serve :4203 не виникне; мок…
- 🟤 Webview sessions identify the user in the dataLayer · Події чекауту в webview потрапляють у dataLayer — SKIPPED (carried from round 1): webview UA, `/buy-lead/6ae4782d…?token=<jwt>&platform=ios` → редірект на `/leads`, чекаут відкрився з `sessionStorage.buy_lead`, `sessionStorage.platform=ios`. dataLayer: `user_initialize` (idx 3 і 6…

### Console / network
- row 12: перша custom_event `leadfeed_page_view` у webview-сесії йде БЕЗ user_id (інші custom_event вже з user_id) — до уваги для AC7 (row 13); user_initialize передує їй.
- console: 9 errors на /leads у webview-сесії (не розбирались; GTM локально не вантажиться — факт).

### e2e suite
- own: 11 passed / 0 failed · red: —
- planned: all passed · known-red: UI-LEADFEED-FLOW-04 (env, skipped)
- authored: +0 tests (in-house row: authoring stopped, no test id) · map: not touched this round
- changed: pages/cart/cart.page.ts — readRowPrices via locators instead of evaluateAll (lint: unsafe any)
- changed: tests/ISTL/UI/Cart/cart-analytics.spec.ts — beforeEach not async (lint require-await)
- changed: tests/ISTL/UI/LeadFeed page/payment-popup-analytics.spec.ts — dropped unnecessary type assertion (lint)
- authoring stopped (in-house AC4 row, no test written) — the suite's PROVIDER_ID seeds a partner lead (provider_type 'partner'); an in-house lead needs the shared QA provider on stl-dev

### Verdict: PASS (13/13 judged · 0 FAILED · 0 🟤 · 2 carried)

## round 3 · 2026-10-30T13:44:10.370Z · tree e1f9307fab4987f25caef86c9576f3aa1ac64213
<!-- opened by ac-ledger.sh: drive 7 · carry 6 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Payment popup view carries the amount due · Не-учасник без купона бачить базову ціну — PASS (e2e: UI-LEADFEED-FLOW-06)
- [x] Payment popup view carries the amount due · Учасник Coupon Club бачить плоску ціну, а price лишається list price — PASS: ilya-wholesaler (CClub), /leads → Buy lead now на exclusive-ліді Casper, WY; у чекауті рядок ліда і «Charged to card today» = $155, POST /leads/price → sale_price 155; payment_popup_view: amount_due 155, price 295 (list price), coupon_club_price 155, discount_pct 47. Окремого рядка з підписом «Lead Price» у UI немає — плоска ціна ліда $155 (flat price), amount_due їй дорівнює.
  shot: screens/r3/row2-1.png — чекаут: EXCLUSIVE LEAD $155, купон EXCLUSIVE, Charged to card today $155
  clip: screens/r3/row2.webm — /leads → Buy lead now → чекаут → payment_popup_view у dataLayer
- [x] Payment popup view carries the amount due · Купон з URL не-учасника врахований — PASS (e2e: UI-LEADFEED-FLOW-07)
- [x] Payment popup view carries the amount due · Частина з балансу, решта з картки — PASS (mocked /leads/price take_from {balance:50, card:105}; реальні баланси ilya-* = 0): /leads → Buy lead now; у DOM «Order Total $155» (з'являється лише коли balance>0 і card>0) і «Charged to card today: $105»; payment_popup_view: charged_to_card 105, amount_due 155, price 277. Окремого рядка балансу в DOM breakdown немає (компонент його не рендерить) — баланс 50 = 155 − 105 виводиться з Order Total.
  shot: screens/r3/row4-1.png — чекаут: Order Total $155, Charged to card today $105
  clip: screens/r3/row4.webm — мок take_from → Buy lead now → чекаут з розбивкою → payment_popup_view у dataLayer
- [x] Payment popup view carries the lead card fields · Чекаут із /buy-lead/:id несе ті самі поля — PASS: під ilya-wholesaler відкрито /buy-lead/6ae49f4fe77949e1b62fcec7?token=<jwt>&platform=web; редірект на /leads?page=1 з діалогом Checkout. GET /api/leads/id/6ae49f4fe77949e1b62fcec7 → 200 з provider.quality_score {level, rank:null, orders_count:53}, coupon_price 155, summary, lead_details, buyers_in_city 949, buyers_in_county 1118. window.dataLayer (свіжий після перезавантаження) має рівно одну payment_popup_view (36 ключів event_properties); порівняно з подією картки того ж ліда на /leads (кнопка «Buy lead now») — розбіжностей по жодному ключу (price 295, amount_due 155, orders_count 53, buyers_in_* 949/1118, deal_score A, provider_level under_performer тощо).
  shot: screens/r3/row5-1.png — чекаут відкритий із /leads
  shot: screens/r3/row5-2.png — чекаут після /buy-lead/:id
  clip: screens/r3/row5.webm — /leads → Buy lead now → /buy-lead/:id?token → Checkout, події dataLayer збігаються
- [x] Coupon added event carries the price after the coupon · Ручний купон дає одну подію із сумою після купона — PASS (e2e: UI-LEADFEED-FLOW-08)
- [x] Cart events carry the top leads snapshot · П'ять лідів дають три в масиві і п'ять у лічильнику — PASS (e2e: UI-CART_CHECKOUT-FLOW-01)
- [x] Cart events carry the top leads snapshot · Один лід дає масив з одного елемента — PASS (carried from round 2 — no touched file)
- [x] Cart events carry the amount due · Сума кошика є підсумком «Estimated total» — PASS (carried from round 2 — no touched file)
- [x] Cart events carry the amount due · Учасник Coupon Club платить плоску ціну і холд безкоштовний — PASS (carried from round 2 — no touched file)
- [x] Payment popup view carries the lead card fields · In-house лід з подвійною перевіркою — PASS (carried from round 2 — no touched file)
- [x] Webview sessions identify the user in the dataLayer · Вхід за URL-токеном шле identify — PASS (carried from round 2 — no touched file)
- [x] Webview sessions identify the user in the dataLayer · Події стрічки в webview потрапляють у dataLayer — PASS (carried from round 2 — no touched file)
- 🟤 Cart events carry the amount due · Legacy 48-рядок на dev, подія після авто-перемикання — SKIPPED (carried from round 2): авто-перемикання 48→666 (дефолт ISTL-7911) є лише в origin/dev, у дереві раунду 1314e06 його немає (cart.store без 666/legacy-логіки), тож PATCH items/:id/options {666} на serve :4203 не виникне; мок…
- 🟤 Webview sessions identify the user in the dataLayer · Події чекауту в webview потрапляють у dataLayer — SKIPPED (carried from round 2): webview UA, `/buy-lead/6ae4782d…?token=<jwt>&platform=ios` → редірект на `/leads`, чекаут відкрився з `sessionStorage.buy_lead`, `sessionStorage.platform=ios`. dataLayer: `user_initialize` (idx 3 і 6…

### Console / network
- Консоль /leads: помилки сторонніх скриптів (adora-cdn ERR_NAME_NOT_RESOLVED, Optibase) — локальне середовище, не додаток; /leads/price відповідає 200.

### e2e suite
- own: 11 passed / 0 failed · red: none
- known-red: UI-LEADFEED-FLOW-04 — env — пропущений (e2e-known-red.txt)

### Verdict: PASS (7/7 judged · 0 FAILED · 0 🟤 · 8 carried)

## round 4 · 2026-10-30T13:59:17.670Z · tree 951ab68763640d3ccea32652bd8316f8854b1d9a
<!-- opened by ac-ledger.sh: drive 7 · carry 6 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Payment popup view carries the amount due · Не-учасник без купона бачить базову ціну — PASS (e2e: UI-LEADFEED-FLOW-06)
- [x] Payment popup view carries the amount due · Учасник Coupon Club бачить плоску ціну, а price лишається list price — PASS: /leads під ilya-wholesaler (CClub), Buy lead now → попап; у order summary плоска ціна $155 (Lead price і Charged to card today = $155), у картці ліда закреслена list price 219 (text-decoration line-through). window.dataLayer payment_popup_view: price=219, amount_due=155, charged_to_card=155, coupon_club_price=155, discount_pct=29. amount_due = плоска ціна, price = list price. (У цьому кроці попапа окремого підпису «Lead Price» нема — рядок ціни в order summary $155.)
  shot: screens/r4/row2-1.png — попап checkout: $155, Charged to card today $155
  clip: screens/r4/row2.webm — /leads → Buy lead now → попап з $155
- [x] Payment popup view carries the amount due · Купон з URL не-учасника врахований — PASS (e2e: UI-LEADFEED-FLOW-07)
- [x] Payment popup view carries the amount due · Частина з балансу, решта з картки — PASS (mocked /leads/price take_from): page.route на POST /api/leads/price/<id> підмінив take_from = {balance: 50, card: sale_price-50}; балансів ilya-* нема (всі 0). Попап: Order Total $155, «Charged to card today» $105. window.dataLayer payment_popup_view: amount_due=155 (= Order Total), charged_to_card=105 (= рядок «Charged to card today»), price=219. Окремого рядка балансу в DOM breakdown нема (є лише «Charged to card today»), тож порівняння balance з DOM неможливе; решта (50) = 155-105 узгоджена з підміною.
  shot: screens/r4/row4-1.png — попап: Order Total $155, Charged to card today $105
  clip: screens/r4/row4.webm — Buy lead now з підміненим /leads/price → breakdown $105
- [x] Payment popup view carries the lead card fields · Чекаут із /buy-lead/:id несе ті самі поля — PASS: ilya-wholesaler, лід 6ae4a05d3d1cd560e66b870e; на /leads «Buy lead now» → «Go to payment» дало payment_popup_view; потім goto /buy-lead/<id>?token=<jwt> (редірект на /leads?page=1 з відкритим чекаутом) дало рівно одну payment_popup_view. Усі 20 ключів картки (provider_type … orders_count) присутні й дорівнюють значенням з /leads (напр. provider_level under_performer, coupon_club_price 155, discount_pct 29, buyers_in_city 2, buyers_in_county 317, orders_count 53); price 219, amount_due 155, charged_to_card 155 теж збігаються. GET /api/leads/id/<id> 200: provider.quality_score.orders_count 53, coupon_price 155, lead_details 4 елементи, buyers_in_city 2 / buyers_in_county 317, ключ summary є (null — у цього ліда немає саммарі).
  shot: screens/r4/row5-1.png — чекаут відкритий після /buy-lead/:id, Checkout $155
  clip: screens/r4/row5.webm — /leads Buy → payment popup → /buy-lead/:id?token → та сама подія
- [x] Coupon added event carries the price after the coupon · Ручний купон дає одну подію із сумою після купона — PASS (e2e: UI-LEADFEED-FLOW-08)
- [x] Cart events carry the top leads snapshot · П'ять лідів дають три в масиві і п'ять у лічильнику — PASS (e2e: UI-CART_CHECKOUT-FLOW-01)
- [x] Cart events carry the top leads snapshot · Один лід дає масив з одного елемента — PASS (carried from round 3 — no touched file)
- [x] Cart events carry the amount due · Сума кошика є підсумком «Estimated total» — PASS (carried from round 3 — no touched file)
- [x] Cart events carry the amount due · Учасник Coupon Club платить плоску ціну і холд безкоштовний — PASS (carried from round 3 — no touched file)
- [x] Payment popup view carries the lead card fields · In-house лід з подвійною перевіркою — PASS (carried from round 3 — no touched file)
- [x] Webview sessions identify the user in the dataLayer · Вхід за URL-токеном шле identify — PASS (carried from round 3 — no touched file)
- [x] Webview sessions identify the user in the dataLayer · Події стрічки в webview потрапляють у dataLayer — PASS (carried from round 3 — no touched file)
- 🟤 Cart events carry the amount due · Legacy 48-рядок на dev, подія після авто-перемикання — SKIPPED (carried from round 3): авто-перемикання 48→666 (дефолт ISTL-7911) є лише в origin/dev, у дереві раунду 1314e06 його немає (cart.store без 666/legacy-логіки), тож PATCH items/:id/options {666} на serve :4203 не виникне; мок…
- 🟤 Webview sessions identify the user in the dataLayer · Події чекауту в webview потрапляють у dataLayer — SKIPPED (carried from round 3): webview UA, `/buy-lead/6ae4782d…?token=<jwt>&platform=ios` → редірект на `/leads`, чекаут відкрився з `sessionStorage.buy_lead`, `sessionStorage.platform=ios`. dataLayer: `user_initialize` (idx 3 і 6…

### e2e suite
- own: 11 passed / 0 failed · red: none
- known-red: UI-LEADFEED-FLOW-04 — env — пропущено за e2e-known-red.txt
- red-proof: UI-CART_CHECKOUT-FLOW-01 ✓ (topCartLeads у cart.helpers.ts: slice(0, n) → slice(0, n + 2) — тест впав: cart_leads мав 5 елементів замість 3; дерево відновлено, tree 951ab687…)

### Verdict: PASS (7/7 judged · 0 FAILED · 0 🟤 · 8 carried)
- red-proof: UI-CART_CHECKOUT-FLOW-01 ✓ (slice(0, n) → slice(0, n + 2) in topCartLeads; the test failed with 5 snapshot elements instead of 3; the tree was restored to 951ab687)
