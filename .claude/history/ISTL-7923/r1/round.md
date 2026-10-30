---
key: ISTL-7923
round: r1
title: Add the lead list and amount due to the cart and checkout events (for abandoned-cart emails)
origin: 2026-10-29T13:51:40+02:00
archived: 2026-10-30T17:11:39+02:00
branch: feature/ISTL-7923-add-lead-list-amount-due
pr: 975
ships: 1
merged: 2026-10-30T14:50:51Z
dev_sha: 352770e3cf38
capabilities: lead-checkout-analytics, shopping-cart-analytics, webview-analytics
implement_rounds: 4
verify_runs: 4
verify_fails: 3
review_rounds: 4
gate_notes: 21
files: 16
---

# ISTL-7923 · r1 — Add the lead list and amount due to the cart and checkout events (for abandoned-cart emails)

Знімок `work/ISTL-7923/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Other — перевірити й ISTL-7922 (BE-пара, checkout_declined): зроблено, FE-роботи там немає
- research gate: Other — тікет (і ISTL-7922) відправили на доопрацювання; пауза, нічого не робимо. NEXT: після оновлення тікета — /dev-research ISTL-7923
- research gate: GTM-тег — Павло підтвердив: Customer.io-тег отримує все з dataLayer, вкладений масив cart_leads дійде; повідомлення не надсилаємо
- research gate: Other — 7923 і 7924 робимо як один тікет; увага: Stripe напряму підключають до Customer.io (Sync customers from Stripe)
- research gate: Далі — спільний план: одна гілка й PR ISTL-7923, критерії ISTL-7924 включено
- plan gate: Nice to have — додати всі сім (beds, baths, sqft_range, property_type, buyers_in_city, buyers_in_county, orders_count)
- plan gate: Поля кошика · amount_due · Купон пізніше — Обговорити (людина просить пояснити детальніше)
- plan gate: Поля кошика · amount_due · Купон — Підготувати питання до Nane (людина піде з ними сама)
- plan gate: Other — чекаємо на відповіді Nane і Павла (і Yevhen) перед Implement. NEXT: після відповідей — амендменти плану, потім /dev-implement ISTL-7923
- plan gate: Nane відповіла 30.10 — (1) cart_leads варіант Б без полів провайдера, (2) amount_due + charged_to_card, (3) user_added_coupon + amount_due, coupon code, lead_id/cart_id
- plan gate: Нативні події — lead_buy_click/leadfeed_page_view/lead_view із застосунку → окремий мобільний тікет; написати Natalia (драфт у DM, Ilya надішле)
- plan gate: Купон — відновити user_added_coupon (код, lead_id, amount_due після купона)
- review gate: e2e — UI-LEADFEED-FLOW-04 → Відомий червоний (env)
- review gate: Виправити
- review gate: Тест AC4 — Прийняти ручну (in-house лід: фікстура сіє лише partner)
- review gate: Виправити
- review gate: Виправити
- ship gate: Свіжість — Без rebase (2 позаду main; текстовий коміт уже в dev)
- ship gate: e2e — Не пушити
- merge gate: conflicts — Розв'язати разом (3 файли)
- merge gate: fixes folded — ask again
