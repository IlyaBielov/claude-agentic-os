# ISTL-7923 · План ручної перевірки

Тікет: Додати список лідів і суму до сплати в події кошика та чекауту (для листів про покинутий кошик)
Сервер: http://localhost:4203 · джерело: verify.md, раунд 4 (2026-10-30 13:59) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 Payment popup view carries the amount due · Учасник Coupon Club бачить плоску ціну, а price лишається list price
- Роль: wholesaler
- Сторінки: http://localhost:4203/leads
- Що перевірено: /leads під ilya-wholesaler (CClub), Buy lead now → попап; у order summary плоска ціна $155 (Lead price і Charged to card today = $155), у картці ліда закреслена list price 219 (text-decoration line-through). window.dataLayer payment_popup_view: price=219, amount_due=155, charged_to_card=155, coupon_club_price=155, discount_pct=29. amount_due = плоска ціна, price = list price. (У цьому кроці попап…

### 2. 🟢 Payment popup view carries the amount due · Частина з балансу, решта з картки
- Роль: не названа у verify
- Сторінки: http://localhost:4203/leads/price
- Що перевірено: page.route на POST /api/leads/price/<id> підмінив take_from = {balance: 50, card: sale_price-50}; балансів ilya-* нема (всі 0). Попап: Order Total $155, «Charged to card today» $105. window.dataLayer payment_popup_view: amount_due=155 (= Order Total), charged_to_card=105 (= рядок «Charged to card today»), price=219. Окремого рядка балансу в DOM breakdown нема (є лише «Charged to card today»), тож…

### 3. 🟢 Payment popup view carries the lead card fields · Чекаут із /buy-lead/:id несе ті самі поля
- Роль: wholesaler
- Сторінки: http://localhost:4203/leads · http://localhost:4203/buy-lead/<id>
- Що перевірено: ilya-wholesaler, лід 6ae4a05d3d1cd560e66b870e; на /leads «Buy lead now» → «Go to payment» дало payment_popup_view; потім goto /buy-lead/<id>?token=<jwt> (редірект на /leads?page=1 з відкритим чекаутом) дало рівно одну payment_popup_view. Усі 20 ключів картки (provider_type … orders_count) присутні й дорівнюють значенням з /leads (напр. provider_level under_performer, coupon_club_price 155, discou…

### 4. 🟢 Webview sessions identify the user in the dataLayer · Вхід за URL-токеном шле identify
- Роль: wholesaler
- Сторінки: http://localhost:4203/buy-lead/6ae497949db3c8ce5fda5383 · http://localhost:4203/leads
- Що перевірено (перевірено в раунді 2): відкрито /buy-lead/6ae497949db3c8ce5fda5383?token=<jwt ilya-wholesaler>&platform=ios; редірект на /leads, відкрився чекаут (mat-dialog).

### 5. 🟢 Webview sessions identify the user in the dataLayer · Події стрічки в webview потрапляють у dataLayer
- Роль: wholesaler
- Сторінки: http://localhost:4203/buy-lead/<id> · http://localhost:4203/leads
- Що перевірено (перевірено в раунді 2): iOS WKWebView UA (390x844), вхід через /buy-lead/<id>?token=<JWT ilya-wholesaler>&platform=ios -> sessionStorage.platform='ios', далі свіже завантаження /leads (і діплінк stl-lead-id для модалки). У window.dataLayer є user_initialize з user_id=6929c0f4495188338194a4ed, leadfeed_page_view і lead_view (lead_id=6ae49772e77949e1b62f2ffb); набір і порядок збігаються з веб-сеансом без платформи (контро…

### 6. 🟤 Webview sessions identify the user in the dataLayer · Події чекауту в webview потрапляють у dataLayer
- Роль: не названа у verify
- Сторінки: http://localhost:4203/buy-lead/6ae4782d · http://localhost:4203/leads
- Що перевірено (перевірено в раунді 1): webview UA, `/buy-lead/6ae4782d…?token=<jwt>&platform=ios` → редірект на `/leads`, чекаут відкрився з `sessionStorage.buy_lead`, `sessionStorage.platform=ios`. dataLayer: `user_initialize` (idx 3 і 6, user_id є) → `payment_popup_view` (idx 17, `user_id` 6929…, 36 полів `event_properties`: `amount_due=140`, `charged_to_card=157`, `price=140`, поля картки в наборі; `provider_type`, `verification`, …

## Без сторінки (код, скрипти, збірка)

- 🟢 Payment popup view carries the amount due · Не-учасник без купона бачить базову ціну — PASS (e2e: UI-LEADFEED-FLOW-06)
- 🟢 Payment popup view carries the amount due · Купон з URL не-учасника врахований — PASS (e2e: UI-LEADFEED-FLOW-07)
- 🟢 Coupon added event carries the price after the coupon · Ручний купон дає одну подію із сумою після купона — PASS (e2e: UI-LEADFEED-FLOW-08)
- 🟢 Cart events carry the top leads snapshot · П'ять лідів дають три в масиві і п'ять у лічильнику — PASS (e2e: UI-CART_CHECKOUT-FLOW-01)
- 🟢 Cart events carry the top leads snapshot · Один лід дає масив з одного елемента — тест зелений у прогоні раунду 2 (tree e02fcfb), cart_leads=1 (перевірено в раунді 2)
- 🟢 Cart events carry the amount due · Сума кошика є підсумком «Estimated total» — тест зелений у прогоні раунду 2 (tree e02fcfb), cart_amount_due = Estimated total (перевірено в раунді 2)
- 🟢 Cart events carry the amount due · Учасник Coupon Club платить плоску ціну і холд безкоштовний — під ilya-wholesaler (CClub) реальний кошик на dev мав рядок без застосованого купона (auto_apply_suppressed, price 402, coupon_price null), тому відповідь підмінено рядком зі сценарію {price 330, base_price 295, coupon_… (перевірено в раунді 2)
- 🟢 Payment popup view carries the lead card fields · In-house лід з подвійною перевіркою — payment_popup_view має 20 полів картки, provider_type in_house, provider_name '', provider_level/orders_count null (перевірено вручну в браузері) (перевірено в раунді 2)
- 🟤 Cart events carry the amount due · Legacy 48-рядок на dev, подія після авто-перемикання — авто-перемикання 48→666 (дефолт ISTL-7911) є лише в origin/dev, у дереві раунду 1314e06 його немає (cart.store без 666/legacy-логіки), тож PATCH items/:id/options {666} на serve :4203 не виникне; мок page.route лише імі… (перевірено в раунді 1)
