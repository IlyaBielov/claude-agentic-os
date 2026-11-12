# QA-кейси — ISTL-7923
Джерела: опис · AC1–AC5 · коментарів у Jira немає · рішення Nane Davtyan (Slack 30.10 і 03.11, state.md) · макетів немає (лише event data; вкладення FE-IMPACT — не вимога)

Примітка: це події аналітики (dataLayer → Customer.io), власного BE-ендпоінта на збереження немає; «Запит» — це подія/пакет у Customer.io, «БД» — «—», крім activity log Customer.io. Апсел/add-on (ISTL-7816) поза скоупом: Nane підтвердила, що UF-003A бере лише purchase_type=lead_purchase, product_name=lead, змін для addon_offer_shown не треба.

## TC1 · P1 · AC1 — cart_leads: топ-3 за ціною і cart_leads_count
- Хто: покупець з авторизацією, у кошику 5 лідів з різними list_price (потрібні тестові дані на dev); потім кошик з 1 лідом
- Кроки: 1. Додати 5 лідів у кошик. 2. Відкрити /cart (cart_page_view). 3. Натиснути Start checkout (cart_start_checkout_click). 4. Очистити кошик до 1 ліда, повторити 2–3
- Екран: кошик показує всі ліди як раніше, нічого нового в UI
- Запит: cart_page_view і cart_start_checkout_click: cart_leads = 3 елементи, відсортовані за list_price спадно; cart_leads_count = 5; кожен елемент має lead_id, lead_location, lead_type (Exclusive/Sale), deal_score, list_price, amount_due, hold_extra. Для 1 ліда: cart_leads = 1 елемент, cart_leads_count = 1. Наявні cart_leads_count, cart_total, cart_subtotal, cart_membership_charge збережені
- БД: — (подія не пишеться в нашу БД)

## TC2 · P1 · AC2 — amount_due, cart_amount_due і hold_extra збігаються з кошиком
- Хто: (а) член Coupon Club з exclusive-лідом із передвибраним платним hold (напр. картка $256, чекаут $287); (б) не-член з купоном NEXT70 (дані на dev можуть бракувати)
- Кроки: 1. Відкрити кошик, зафіксувати ціну кожного ліда, hold і «Estimated total». 2. Перехопити cart_page_view та cart_start_checkout_click. 3. Змінити вибраний hold, повторити
- Екран: кошик показує Estimated total
- Запит: cart_amount_due = «Estimated total» у кошику; amount_due ліда = ціна, яку людина платить зараз (Coupon Club-ціна $29/$39/$199 або з купоном), БЕЗ hold; hold_extra = вартість вибраного hold (окреме поле); list_price лишається ціною за списком (напр. 118/199, не $29). Після зміни hold hold_extra і cart_amount_due оновлюються в наступній події
- БД: —

## TC3 · P1 · AC3 — amount_due на payment_popup_view для трьох типів покупця
- Хто: (1) член Coupon Club; (2) не-член з купоном; (3) не-член без купона (потрібні три акаунти на dev)
- Кроки: 1. Відкрити чекаут одного ліда (відкриття попапа). 2. Порівняти «Charged to card today» з amount_due у події. 3. P2: ввести купон вручну (user_added_coupon) і перевірити, що наступний payment_popup_view/amount_due відображає нову суму
- Екран: «Charged to card today» показує реальну суму до сплати
- Запит: payment_popup_view: amount_due = «Charged to card today» для кожного з трьох покупців (член ≠ list price; з купоном — знижена; без купона — повна ціна); price лишається list price; не-lead_purchase попапи (add-on/апсел) цього тікета не стосуються
- БД: —

## TC4 · P1 · AC4 — поля картки ліда для in-house і partner ліда
- Хто: покупець; два ліди — in-house («Guaranteed Fresh») і partner (напр. Investor Network Group)
- Кроки: 1. Відкрити чекаут кожного ліда. 2. Порівняти карту ліда з полями події. 3. Додати обидва в кошик, відкрити /cart, перевірити cart_leads
- Екран: картка показує провайдера, верифікацію, Off Market, джерело, мотивацію, терміновість, occupancy, repair scope, Coupon Club price і % знижки
- Запит: payment_popup_view несе 13 полів: provider_type (in_house/partner), provider_name (порожнє для in_house), provider_level, provider_rank, verification (double_verified/phone_verified/порожнє), off_market (bool), lead_source, seller_motivation, selling_urgency, occupancy, repair_scope, coupon_club_price, discount_pct — значення збігаються з карткою. У cart_leads кожен лід — рівно 8 ключів зі знімка (lead_id, lead_location, lead_type, deal_score, list_price, amount_due, hold_extra, verification), без provider-полів — рішення гейту плану 03.11 (Nane)
- БД: —

## TC5 · P1 · AC5 — події видно в activity log Customer.io з новими властивостями
- Хто: тестовий покупець, ідентифікований у Customer.io (потрібен доступ до CIO workspace)
- Кроки: 1. Виконати TC1 і TC3 на dev. 2. Відкрити профіль у Customer.io → Activity log
- Екран: —
- Запит: cart_page_view, cart_start_checkout_click, payment_popup_view дійшли в CIO з cart_leads (масив об'єктів), cart_amount_due, amount_due та полями картки; вкладені властивості не втрачені
- БД: Customer.io activity log містить події з усіма властивостями
