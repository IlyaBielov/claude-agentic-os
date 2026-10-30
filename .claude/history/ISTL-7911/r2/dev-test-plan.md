# ISTL-7911 · План ручної перевірки

Тікет: [FE] Checkout і кошик: прибрати 48-годинний холд, A/B-тест «1 година або Unlimited» (A) проти «Спочатку оплата, Unlimited за замовчуванням» (B)
Сервер: http://localhost:4203 · джерело: verify.md, раунд 6 (2026-10-28 19:25) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 Legacy hold step removal · No leftovers
- Роль: не названа у verify
- Сторінки: http://localhost:4203/lead-checkout-select-hold
- Що перевірено: `rg` у середовищі відсутній (скрипт check повернув «command not found»), тому вручну виконано еквівалент `grep -rnE` з тими ж патернами і `--exclude='*.spec.ts'` у worktree: збігів нема (grep rc=1), `test ! -d …/lead-checkout-select-hold` rc=0 — теки нема.

### 2. 🟢 URL coupon survives the feed's query rewrite · URL coupon next to filter params in A
- Роль: не названа у verify
- Сторінки: http://localhost:4203/coupons/code/CODE
- Що перевірено (перевірено в раунді 5): page URL keeps coupon=CODE, /coupons/code/CODE requested, coupon applied with Discount row

### 3. 🟢 Unchanged checkout flows · Buy-out flow
- Роль: не названа у verify
- Сторінки: http://localhost:4203/leads/price · http://localhost:4203/payment
- Що перевірено (перевірено в раунді 5): sale-лід з adminClient.updateLead → у фіді Buy lead now; кроки Buy out lead («Go to payment», якщо показано) → Payment; кожне тіло `/leads/price` має `hold_time` "48", `getByCode` з `hold_total_time=48`, payment payload без `hold_total_time`, `purchase.hold_total_time` = відповідь мок-`/payment`; purchase-attempts "48" шле лише Google Pay (unit)

### 4. 🟢 Cart hold analytics and labels · No 48-hour label and no click event after the auto-switch
- Роль: не названа у verify
- Сторінки: http://localhost:4203/cart
- Що перевірено (перевірено в раунді 4): після PATCH 666 на сторінці `getByText(/\b48[\s-]*(h|hours?)\b/i)` count 0 (рядок, міні-кошик, summary); у dataLayer `cart_lead_hold_option_click` 0.

## Без сторінки (код, скрипти, збірка)

- 🟤 Checkout hold analytics · Purchase reports the hold the BE stored — (data: логін не-premium акаунта ilya-company-user@ispeedtolead.com не виданий, premium-акаунт не підходить — преміум не проходить цей чекаут; реальна покупка — грошова дія без підтвердженого акаунта). Доказ лишається за…
- 🟢 Checkout hold analytics · Purchase carries the variant — тест після перенумерації — UI-LEADFEED-FLOW-23 «Purchase event carries checkout_variant B and hold_total_time 666», зелений у прогоні round 6 (✓ 18).
- 🟢 Hold-restricted coupon warning · Variant A conflict — «A coupon not valid for the 1-hour hold asks before it is removed — variant A», зелений у прогоні round 6 (✓ 26).
- 🟢 URL coupon survives the feed's query rewrite · URL coupon next to filter params in B — coupon check carries hold_total_time 666, coupon applied with Discount row (перевірено в раунді 5)
- 🟢 Checkout hold analytics · Option click reports the hold price from the price answer — Unlimited click reports hold_price 411 and cart_total 411, 1-hour click hold_price 0 (перевірено в раунді 5)
- 🟢 Unchanged checkout flows · Guest flow — тест зелений на дереві 5fa1a012 (перевірено в раунді 5)
- 🟢 Hold option copy by premium state · Non-unlimited option sends hold_time 1 — тест зелений на дереві 5fa1a012 (перевірено в раунді 5)
- 🟤 Thank-you summary mirrors the checkout · Thank-you matches the checkout for Coupon Club — (no Coupon Club account: усі ilya-* мають coupon_club_end null, запис у БД — справа людини). Не-CClub половина пройдена руками (ilya-wholesaler, B, реальні покупки Unlimited): з купоном `super777` checkout «$314 · Unlim… (перевірено в раунді 5)
