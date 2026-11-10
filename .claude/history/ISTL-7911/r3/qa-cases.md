# QA-кейси — ISTL-7911
Джерела: опис · AC4, AC5, AC8, AC9–AC12, AC13–AC15, AC24 · коментар Ilya Bielov 2026-10-28 (Coupon Club «Included») · Slack #99-technical Serhii Maystrenko 2026-11-10 («за замовчанням обрати Ексклюзів») · гейт research 2026-11-10 (AC9 і AC10 для варіанта A знято, решта без змін, A/B-прапор не чіпаємо) · макети pen.dev checkout.pen S0Uc0W / xoeBE (design.md нема — `Екран:` за текстом AC)
Репетиція: не було serve / логінів — не проганялась · дані перевірено в stl-dev read-only: ilya-wholesaler2@ — premium до 2036, без Coupon Club; ilya-wholesaler@ — premium, Coupon Club active (autobuy_coupon_clubs 697cd368…); exclusive-лідів 13 522

Як примусити варіант (для всіх кейсів): свіжий контекст браузера (очищені cookie `gbStickyBuckets` і localStorage `gbFeaturesCache`), відповідь CDN GrowthBook `**/cdn.growthbook.io/api/features/**` підмінена з weights `[1,0]` для `checkout_exclusive_variant` (A) або `[0,1]` (B); fallback — той самий CDN `abort`. `POST /leads/price/<id>` — лише розрахунок ціни, не запис: блокувальник записів його пропускає.

## TC1 · P1 · AC9 — у варіанті A при відкритті одразу обрано Unlimited hold і показано його ціну
- Хто: ilya-wholesaler2@ (premium, без Coupon Club), варіант A; другий прогін — той самий акаунт з fallback (CDN GrowthBook `abort`) — за AC4 це теж варіант A
- Кроки: стан до дії — checkout ще не відкрито · 1. `/leads?status=exclusive` 2. на картці exclusive-ліда «Buy lead now» 3. не клікати жодну картку hold
- Екран: крок «Lead hold», «Step 1 of 2»; картка «Unlimited hold» з бейджем «Recommended» обрана (radio checked, червона рамка), «1-hour hold» — ні; ціна на картці Unlimited «+$X»; поки ціна вантажиться — скелетон; у summary рядок «Unlimited hold +$X», Total = `hold_time_exclusive_price`; помилки «Please select one option to continue» нема
- Запит: перший `POST /leads/price/<leadId>` — тіло `hold_time: 666` (не 1, не 48); X = `hold_time_exclusive_price − sale_price` з цієї відповіді; dataLayer: `checkout_lead_hold_step_view` є, `cart_lead_hold_option_click` при відкритті НЕ стріляє (кліку не було)
- БД: —
- Джерело: Slack Serhii Maystrenko 2026-11-10 + гейт research 2026-11-10 (перекриває AC9) · AC5 · AC8 · AC11 · AC24 («option click fires») · AC4 (fallback = A)
- Запис: нема

## TC2 · P1 · AC10 — «Continue to payment» без кліку веде на Payment і платить за Unlimited
- Хто: ilya-wholesaler2@, варіант A
- Кроки: стан до дії — TC1 кроки 1–3, Unlimited обрано за замовчанням · 1. одразу «Continue to payment» 2. на кроці Payment «Pay $N …» (відповідь `POST /payment` підмінена `{"success":true}`)
- Екран: після 1 — крок «Payment», помилки «Please select one option to continue» нема; сума в кнопці «Pay $N» = Total summary = `hold_time_exclusive_price`; рядок «Unlimited hold +$X» у summary
- Запит: `POST /payment` — тіло `hold_total_time: 666`, `status: exclusive` (не 48, не відсутнє)
- БД: — (оплата підмінена; у реальному замовленні BE писав би `orders.hold_total_time = 666`, BE controllers/orders.js:2353–2421)
- Джерело: гейт research 2026-11-10 (AC10 для A знято) · AC5 («only ever 1 or 666») · AC6 · BE controllers/orders.js:2353
- Запис: нема — відповідь підмінена

## TC3 · P1 · AC11 — перемикання з Unlimited на 1-hour і назад перераховує ціну
- Хто: ilya-wholesaler2@, варіант A
- Кроки: стан до дії — TC1 кроки 1–3, Unlimited обрано, ціна завантажилась · 1. клік картки «1-hour hold» 2. клік картки «Unlimited hold»
- Екран: після 1 — обрано «1-hour hold» («Free»), рядка «Unlimited hold» у summary нема, Total = `sale_price`; після 2 — знову рядок «Unlimited hold +$X», Total = `hold_time_exclusive_price`; між кліком і відповіддю — скелетон ціни
- Запит: 1 → `POST /leads/price/<leadId>` з `hold_time: 1`; 2 → `hold_time: 666`; dataLayer: на кожен клік `cart_lead_hold_option_click` з `hold_type` `no_hold`, потім `exclusive_hold`
- БД: —
- Джерело: AC8 · AC11 · AC23 · AC24
- Запис: нема

## TC4 · P1 · AC12 — повернення з Payment зберігає вибір
- Хто: ilya-wholesaler2@, варіант A
- Кроки: стан до дії — TC1 кроки 1–3 · 1. «Continue to payment» (Unlimited за замовчанням) 2. «Go back» 3. клік «1-hour hold» → «Continue to payment» → «Go back»
- Екран: після 2 — обрано «Unlimited hold», summary «Unlimited hold +$X»; після 3 — обрано «1-hour hold», рядка Unlimited нема (вибір не скинуто назад на Unlimited)
- Запит: після 3 повернення не шле `POST /leads/price` з `hold_time: 666`
- БД: —
- Джерело: AC12 («Going back from Payment restores the selected option») · research analysis 3.2 (AC12 лишається чинним)
- Запис: нема

## TC5 · P1 · AC15 — варіант B і Coupon Club не змінились
- Хто: ilya-wholesaler2@, варіант B; другий прогін — ilya-wholesaler@ (Coupon Club active), варіант A
- Кроки: стан до дії — checkout ще не відкрито · 1. `/leads?status=exclusive` → «Buy lead now» на exclusive-ліді
- Екран: B — одразу крок Payment, степпера нема, чекбокс «Add unlimited hold» checked, «Recommended», «+$X»; A з Coupon Club — Unlimited обрано за замовчанням, на картці й у summary «Included» замість «+$X», Total = сума в «Pay $N» після «Continue to payment»
- Запит: B — перший `POST /leads/price/<leadId>` з `hold_time: 666`; A з Coupon Club — те саме
- БД: —
- Джерело: AC13 · AC14 · AC15 · коментар Ilya Bielov 2026-10-28 («Unlimited hold shows Included instead of +$X when the price does not change») · гейт research 2026-11-10 (A/B не чіпати)
- Запис: нема

## Питання
- ❓ стан: крок Lead hold (A) — перший `POST /leads/price` з `hold_time: 666` повернув помилку BE — тікет мовчить, чи лишається Unlimited обраним і чи пускає «Continue to payment» без ціни
- ❓ стан: крок Lead hold (A) — при відкритті вже застосовано купон (URL `?coupon=` або авто), обмежений `lead_hold_time: [1]`, а Unlimited обрано за замовчанням — AC19 описує лише перемикання користувачем; що з купоном при авто-виборі (діалог, тихо зняти, лишити 1-hour), не сказано
