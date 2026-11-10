---
ticket: ISTL-7923
generated: 2026-11-03T08:53:46+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-11-03T08:14:01+00:00_

ISTL-7923 · Task · FE In progress · Natalia Dirieieva → — (Ilya Bielov знято автоматикою 02.11)
parse: FULL (first parse)
title: Додати список лідів і суму до сплати в події кошика та чекауту (для листів про покинутий кошик)
body: Додати в cart_page_view і cart_start_checkout_click масив cart_leads (топ-3 ліди за ціною) і cart_amount_due, а в payment_popup_view — amount_due та поля нової картки ліда.
   - Статус: PR #975 змержено в dev 30.10 (dev-v1882), у main немає; 02.11 коміт 37f633565 видалив spec методу upsaleLeadPopupView на прохання Andrii Malamuzh; тікет ще «FE In progress»; повернень немає (0 коментарів, 0 reopen), правки опису 29–30.10 — нові вимоги. Передісторія: ISTL-7911, ISTL-7853, ISTL-7924; блокується ISTL-7816 (уже на dev-v1887, не в main), через нього — ISTL-7937. Andrii пропонує підмержити 7816 у 7923 і доробити події там.
   - Критерії приймання: 1) Кошик із 5 лідів шле 3 ліди в cart_leads і cart_leads_count = 5; з 1 лідом — 1 · 2) amount_due і cart_amount_due збігаються з кошиком і чекаутом · 3) Те саме на payment_popup_view для члена Coupon Club, нечлена з купоном і без купона · 4) payment_popup_view і кожен лід у cart_leads несуть 13 нових полів картки — у кошику #975 їх не шле, а для апсел-ліда на order-complete подія зникла разом з upsaleLeadPopupView · 5) Події з'являються в activity log Customer.io з новими властивостями.
   - Рішення: **Nane Davtyan (Slack, 30.10): що слати в cart_leads** → Nane Davtyan (Slack): поля зі знімка (ціна, hold, phone verified + ID, локація, тип, грейд) без внутрішнього імені провайдера; amount_due і окремо charged_to_card — але це суперечить опису Natalia (див. ❓4), тож не рішення.
   - Пул реквести: [#975](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/975) — перший PR: cart_leads, cart_amount_due, amount_due, charged_to_card, 20 полів картки на payment_popup_view, user_added_coupon відновлено.
context: 1 note(s) honored → research.md § analysis ### 🆕 Context judgment 2026-11-03T10:30+02:00 (виправлено в ### 🆕 Slack judgment 2026-11-03)
🔴 signals: 7816 видалив upsaleLeadPopupView — payment_popup_view з amount_due і картковими полями для апсел-ліда на order-complete зник; новий add-on блок шле лише addon_offer_shown/addon_purchased з placement (post_order · post_issue · post_cart), без amount_due і полів картки (Andrii Malamuzh, Slack 02.11)
❓ uncertainties: 7
   1. Чи потрапляють add-on ліди в cart_leads/cart_amount_due і що для них list_price? (default: так, amount_due = add-on ціна, list_price = звичайна; підтвердити з Nane/Natalia)
   2. Чи потрібна ознака add-on в подіях і чи доробляти події апселу в 7923 (пропозиція Andrii підмержити 7816)? (default: не додавати без запиту Marketing; Nane ще не знає про втрату подій)
   3. Чи змінювати змержений #975 через 7816/7937 (top-3 за list_price, deal_score зі знімка)? (default: перевірити на dev із add-on у кошику)
   4. Суперечність: Natalia Dirieieva (опис 29–30.10) — 13 полів картки в кожному ліді cart_leads vs Nane Davtyan (Slack DM 30.10) — достатньо полів зі знімка, решта окремою BE-таскою; FE-звіт Ilya лише передав відповідь Nane (default: людина вирішує, follow-up після 7937)
   5. lead_type за AC «Exclusive or Sale», а 7937 додає buyer-ліди (default: уточнити)
   6. hold_extra змінюється через ISTL-7911 і hold-UI у 7937 (default: перевірити на dev)
   7. Статус «FE In progress» при змерженому PR — є ще робота? (default: уточнити)
design: мокапа немає (event data only), 1 вкладення — FE-IMPACT.md
PR: #975 MERGED → dev
completeness: all green
gate: NEEDED (🔴 втрата подій через 7816; 7 невизначеностей; суперечність Natalia vs Nane)
artifacts: work/ISTL-7923/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-03T08:53:46+00:00_

### 2026-11-03T10:11:07+02:00 — user context
І перевір разом з цією бо із за цьой таски будуть зміни https://ispeedtolead.atlassian.net/browse/ISTL-7816

### 2026-11-03T10:15:12+02:00 — research gate
7816 прибрав payment_popup_view для апсел-ліда; людина вирішила спершу спитати Nane, чи потрібні amount_due і поля картки в addon_offer_shown / addon_purchased. План — після її відповіді.

Nane 03.11: апсел у листах не потрібен — флоу брошеного чекауту UF-003A виключає апсел-попап (popup_name = leadfeed-lead-checkout-upsale) і бере лише purchase_type = lead_purchase, product_name = lead. Отже payment_popup_view для апсел/add-on ліда (AC4 на order-complete) у 7923 не відновлюємо; поля ліда й ціну в addon_offer_shown не додаємо (lead_id, price, normal_price там уже є на dev після 7816). Add-on купується через власний діалог без payment_popup_view.

Гейт плану 03.11 (Ilya): cart_leads лишає 8 ключів зі знімка (Nane, не 13 Natalia); list_price add-on ліда — як дає кошик, фіксуємо на dev і кажемо Nane; рішення Nane і перехід у «Ready for test on dev» — у FE-Impact на Push.

## section: analysis
_updated: 2026-11-03T08:13:36+00:00_

### 3.1 Критичні сигнали
- Коментарів у ISTL-7923 немає, reopen-ів немає (0 з 8 переходів статусу), QA-коментарів немає. Слів-сигналів (блок, revert, QA failed) у тікеті нема. 🔴 повернень після релізу в dev (2026-10-30, PR #975) не зафіксовано.
- Опис редагувала Natalia Dirieieva 2026-10-29 (новий розділ 3: 13 полів картки) і ще раз 2026-10-30 (дата збігається з мержем PR #975; час правки в Jira відносно мержу 14:50Z не перевірявся). Це нові вимоги, а не повернення; AC 4 вимагає поля картки в кожному ліді `cart_leads`, а PR #975 їх у кошику не шле (див. 3.2).
- 🟠 Статус «FE In progress» і асайні знято автоматикою 2026-11-02 при тому, що PR змержено в dev 30.10 і 02.11 додано коміт `37f633565` (прибрано спек upsale lead popup). Тікет формально ще відкритий, хоча код у dev.
- 🟠 Гілка в `dev`, але не в `main`; ISTL-7816 (блокує цей тікет) у статусі «Ready for test on dev» — також ще не в main.

### 3.2 Конфлікти скоупу
- AC 4 («13 нових полів картки в `payment_popup_view` і в кожному ліді `cart_leads`») проти FE-IMPACT: у `cart_leads` йдуть лише `lead_id, lead_location, lead_type, deal_score, list_price, amount_due, hold_extra, verification`; provider-полів у кошику немає свідомо («Marketing asked to ship the snapshot fields now… the remaining card fields need a cart-service change»). Тобто AC 4 для кошика виконано частково; це рішення Marketing у звіті, у самому тікеті його не зафіксовано.
- Опис каже 13 полів, звіт FE — 20 полів картки на `payment_popup_view` (понад скоуп, «nice to have» включно).
- ISTL-7816 (Story, Yevhenii Lohinov, 14.10) → змінює те, що 7923 читає: кошик отримує add-on ліди за ціною add-on ($39/$29 для 4–14 днів, $29/$25 для 15–45, Coupon Club — нижчі) «лише для цього покупця в цьому кошику», до 5 шт. Сам 7816 подій `cart_leads`/`amount_due` НЕ згадує — лише `addon_offer_shown`/`addon_purchased` (placement cart/post_order, вік ліда, buyers count, ціна). Семантика `list_price`/`amount_due` для add-on у жодному з тікетів не визначена: що вважати `list_price` — звичайну (закреслену) ціну чи add-on ціну; `hold_extra` для add-on (hold на шаред-лідах ймовірно відсутній).
- ISTL-7937 «Update lead card ui in cart» (FE In progress, Dmytro Ovcharenko; на ньому «Blocked by ISTL-7816», пов'язаний з 7923 і прямо каже «Related: ISTL-7923 — read cart line fields») перебудовує картку кошика: у `ICartItem` додає `lead_details`, `premium_details`, `listed`, `type` (seller/buyer), `provider {_id,name}`, `category`; прибирає DealPredictor-бейдж із картки; змінює hold-UI (картки «1-hour / Unlimited» A або чекбокс B, 666 за замовчуванням, `0` = 1-годинний hold); додає «buyer»-лінії. Це BE-зміна cart-service (потрібна, щоб provider/MLS-поля стали доступні) і саме вона розблокує провайдер-поля, яких бракує в `cart_leads`.
- Суперечності між людьми: (1) Natalia Dirieieva 29–30.10 (опис 7923): у `cart_leads` кожен лід має нести 13 полів картки; FE (Ilya Bielov, звіт 30.10): у кошику їх не шлемо, бо snapshot без provider level/seller details — домовленість «з Marketing» заявлена лише у звіті. (2) 7937 (продуктові рішення 2026-11-02, автор — не вказано в тікеті/FE-спека) відкладає «Order summary… Any change to the add-on card or lead-card.utils.ts» і одночасно зберігає ціну картки «incl. hold» — а 7923 розділяє `amount_due` і `hold_extra` пропорційно; узгодженість не підтверджена. Нічого не вирішую.

### 3.3 Декларація невизначеностей
- ❓ Чи потрапляють add-on ліди в `cart_leads` / `cart_amount_due`, і що для них `list_price` — нормальна ціна чи add-on? — 7816 описує add-on-ціну «в цьому кошику», але події не згадує. Recommendation: так, add-on рядок — звичайний рядок кошика з `amount_due` = add-on ціна (збігається з «Estimated total»), `list_price` = звичайна ціна; підтвердити з Natalia/Nane до релізу 7816.
- ❓ Чи треба додати в події ознаку add-on (напр. `is_addon`/`addon_price`) — для листа «ви додали…» та аналітики 7816 (`addon_purchased`). — у 7923 такого поля немає. Recommendation: не додавати без запиту Marketing; уточнити.
- ❓ Чи потрібно змінювати вже змержений PR #975 через 7816/7937 — top-3 за `list_price` (add-on, дешеві, рідко потрапляють у топ-3), `deal_score` береться зі snapshot, хоча 7937 прибирає DealPredictor-бейдж з картки (змінюється лише UI, не дані). — Recommendation: код #975 не ламається (бере snapshot/ціну рядка), але потрібні перевірка на dev з add-on в кошику та узгодження 7937 (нові поля кошика → можна докласти provider-поля в `cart_leads`).
- ❓ AC 4 для кошика: provider-поля 13 штук відсутні в `cart_leads` — довіряти звіту чи відкривати follow-up? Recommendation: follow-up після 7937 (BE віддасть поля), підтвердити Natalia.
- ❓ `lead_type` за AC — «Exclusive or Sale»; 7937 додає buyer-ліди (`type: buyer`, «Exclusive Buyer Lead»). Recommendation: уточнити значення `lead_type` для buyer-ліда.
- ❓ ISTL-7911 змінює `hold_extra` (48h прибирається, A/B 1-hour/Unlimited/«Payment first»; 7937 розносить це в кошик). Recommendation: перевірити `hold_extra` на dev після мержу 7937/7911 (звіт сам згадує auto-switch 48h→Unlimited і потребу чекати його перед `cart_page_view`).
- ❓ Статус «FE In progress» при змерженому PR: чи є ще робота, чи тікет треба рухати? Recommendation: уточнити в людини.

### 3.4 Де живе контент
Опис порожній не є: увесь скоуп у `## Description` (Context, Scope 1–3, Out of scope, AC 1–5). Кастомні поля порожні (Requirements — лише заголовки). Додатково — вкладення `ISTL-7923-FE-IMPACT.md` (наш звіт, не вимога). Скріншотів немає, мокапа не потрібно (event data only).

### 3.5 Передісторія
Батько — епік ISTL-7860. Фіча йде в зв'язці з ISTL-7924 (події з mobile webview; у звіті сказано, що веб-частина вже в тому ж PR #975). Базується на кошику/чекауті з ISTL-7911 (hold) та ISTL-7853 (новий checkout). Нове: ISTL-7816 (add-on ліди в кошику, блокує 7923) і ISTL-7937 (нова картка кошика; блокований 7816, у FE In progress) — обидва змінюють дані кошика, які читає 7923. Гілка feature/ISTL-7923-add-lead-list-amount-due: 3 коміти, останній `37f633565` (02.11).

### 🆕 Context judgment 2026-11-03T10:30+02:00
Нотатка людини: «І перевір разом з цією бо із за цьой таски будуть зміни ISTL-7816».
Перевірено 7816 (Story, Ready for test on dev, reporter Yevhenii Lohinov, 1 коментар 14.10 — лише метрики) і його лінки 7817, 7885, 7886, 7937. Висновки:
- 7816 до подій кошика нічого прямо не додає: ні `cart_leads`, ні `amount_due`, ні нових полів. Додає add-on ліди в кошик за add-on ціною ($39/$29 · $29/$25, Coupon Club нижче; до 5 шт.; тільки для цього покупця; прапор `addon_upsell` 50%) та власні події `addon_offer_shown`/`addon_purchased`.
- Вплив на 7923: add-on рядок кошика має власну ціну, тож `amount_due`/`cart_amount_due` (на основі ціни рядка/Estimated total) мають лишитись правильними; `list_price` для add-on і `hold_extra` — не визначені; top-3 за `list_price` рідко включатиме add-on. Нових вимог до #975 жорстко немає, але потрібне тестове підтвердження на dev з add-on у кошику.
- Реальні зміни приносить 7937 (через 7816): нові поля рядка кошика (provider, listed, type, category, lead_details), buyer-ліди, новий hold-UI, прибраний DealPredictor-бейдж — це розблоковує provider-поля для `cart_leads` і зачіпає `hold_extra`, `lead_type`.
- Суперечності: див. 3.2 (Natalia vs звіт FE щодо 13 полів у `cart_leads`).

### 🆕 Slack judgment 2026-11-03
Виправлення за slack-sweep (перекриває формулювання 3.2/3.3/Context judgment вище):
- 7816 НЕ нейтральний для подій: за Andrii Malamuzh (2026-11-02, DM) він видалив старий апсел-блок разом з `upsaleLeadPopupView`; тож `payment_popup_view` з `amount_due` і полями картки для апсел-ліда на екрані order-complete (частина покриття AC 4 у r1) зник. Новий add-on блок шле лише `addon_offer_shown`/`addon_purchased` з `placement` (post_order · post_issue · post_cart), без `amount_due` і полів картки. 7816 уже на dev (`dev-v1887`), не в main. Коміт `37f633565` у 7923 видалив spec цього методу на прохання Andrii; Andrii пропонує підмержити 7816 у 7923 і доробити там івенти. Ilya просив повідомити Nane — відповіді в Slack немає.
- Суперечність людей (не вирішую): Natalia Dirieieva (опис 29–30.10) — 13 полів картки в кожному ліді `cart_leads` vs Nane Davtyan (Slack DM 2026-10-30) — для листів кошика достатньо полів зі знімка (ціна, hold, phone verified + ID, локація, тип, грейд), без внутрішнього імені провайдера, решта полів — окремою BE-таскою пізніше. FE-звіт Ilya лише переніс відповідь Nane.

## section: slack-sweep
_updated: 2026-11-03T08:12:11+00:00_

searched: 2026-11-03T10:14:00+02:00
queries: "ISTL-7923" · "abandoned cart" · "ISTL-7816"
results: 30 (16 за ключем, 8 за назвою, 6 за ISTL-7816)
threads: 2 (DM з Andrii Malamuzh, DM з Nane Davtyan)
### Згадки (нові → старі)
- 2026-11-02 · DM: Ilya ↔ Andrii Malamuzh · **Andrii Malamuzh**: 7816 видалив старий апсел-блок разом з `upsaleLeadPopupView`; новий add-on блок шле лише `addon_offer_shown` / `addon_purchased` з `placement` (post_order · post_issue · post_cart) — без `payment_popup_view` і `amount_due`; попросив видалити spec 7923 на цей метод (зроблено, коміт на dev). Пропонує «підмержити 7816 у 7923 і там доробити івенти»
- 2026-11-02 · DM: Ilya ↔ Andrii Malamuzh · **Ilya Bielov**: «івенти, що пропадуть через твою таску, їй (Nane) треба; вона не знає, що будуть нові апсели» — просить Andrii сказати Nane; відповіді Nane в Slack нема
- 2026-10-30 · DM: Ilya ↔ Nane Davtyan · **Nane Davtyan**: cart_leads — варіант б (поля зі знімка + ID, локація, тип, грейд; без внутрішнього імені провайдера); `amount_due` + окремо `charged_to_card`; ручний купон → нова сума, код і `lead_id`/`cart_id` у `user_added_coupon`
- 2026-10-30 · DM: Ilya ↔ Natalia Dirieieva · **Natalia Dirieieva**: оновила опис 7923 на прохання Nane
- 2026-10-29 · #istl-grooming · **Natalia Dirieieva**: грумінг 7923 разом з ISTL-7922 (BE checkout_declined)
- 2026-10-15 · #istl-grooming · **Sergey Maystrenko**: грумінг ISTL-7816 + ISTL-7817 (нова логіка апселів)
### Деплої (#alerts-product-dev)
- 2026-11-02 · DEV · frontend `dev-v1887` — у деплої ISTL-7923 і ISTL-7816
- 2026-10-30 · DEV · frontend `dev-v1882` — ISTL-7923 r1

## section: summary
_updated: 2026-11-03T08:12:42+00:00_

→ Події кошика вже в dev (#975), але 7816/7937 міняють дані кошика: add-on ціни, нові поля рядка; AC 4 для cart_leads виконано не повністю.

## section: description
_updated: 2026-11-03T08:12:42+00:00_

→ Опис — повний скоуп і AC 1–5; правки 29–30.10 додали 13 полів картки, яких у cart_leads немає.

## section: custom-fields
_updated: 2026-11-03T08:12:42+00:00_

→ Кастомні поля порожні: уся вимога в описі, а не в Requirements.

## section: comments
_updated: 2026-11-03T08:12:42+00:00_

→ Коментарів немає: рішення «без provider-полів у кошику» є лише у FE-звіті, не в Jira.

## section: dev-panel
_updated: 2026-11-03T08:12:42+00:00_

→ PR #975 змержено в dev 30.10, у main немає; 02.11 ще коміт 37f633565, а статус лишився FE In progress.

## section: changelog
_updated: 2026-11-03T08:12:42+00:00_

→ Опис правили 29 і 30.10 (нові вимоги, не повернення); 02.11 асайні знято автоматикою.

## section: attachments
_updated: 2026-11-03T08:11:49+00:00_

→ Єдине вкладення — наш власний FE-Impact (не мокап): лише події dataLayer, UI і BE не чіпаємо, нових вимог до дизайну немає.

Звіт описує PR #975 від 2026-10-30; нових фактів для тікета не додає, лише дублює зроблене.

## section: git
_updated: 2026-11-03T08:12:19+00:00_

→ Продовжуємо feature/ISTL-7923-add-lead-list-amount-due: r1 (PR #975) і видалення spec уже на dev, у main нема; 7816 теж на dev, не в main.

- 3 коміти: винос хелперів картки, поля кошика/чекауту, видалення spec на upsaleLeadPopupView (прохання Andrii, 2026-11-02).
- 7816 (origin/ISTL-7816) видаляє старий апсел-блок і веде add-on на ціні add-on; гілка 7816 НЕ в main — підмерж її в 7923 заборонений git flow (лише origin/main).
- Отже нові поля для add-on подій можна дописати в 7923 лише коли 7816 буде в main, або 7816 сам їх додає.

## section: slack
_updated: 2026-11-03T08:12:19+00:00_

→ Andrii (7816) прибрав payment_popup_view для апсел-ліда (AC4 7923); Nane про це, схоже, не знає — рішення, що слати з add-on подій, не прийняте.

- 2026-11-02 Andrii: новий блок шле addon_offer_shown / addon_purchased з placement, без amount_due і полів картки; пропонує підмержити 7816 у 7923 і доробити там.
- 2026-11-02 Ilya попросив Andrii розповісти Nane; відповіді Nane у Slack нема.
- 2026-10-30 Nane відповіла на 3 питання r1 (варіант б для cart_leads, amount_due + charged_to_card, купон у user_added_coupon) — це вже в r1.

## section: overall
_updated: 2026-11-03T08:13:19+00:00_

→ 7923 r1 на dev; 7816 (теж на dev) прибрав payment_popup_view з полями картки для апсел-ліда — що слати замість, Nane ще не вирішила.

- Головне відкрите: add-on блок 7816 шле лише addon_offer_shown / addon_purchased (без amount_due, полів картки); чи потрібні їй ці поля в add-on подіях або add-on ліди в cart_leads — питання до Nane (Andrii мав їй сказати 02.11, відповіді нема).
- Суперечність людей: Natalia (опис 29–30.10) — 13 полів картки в кожному ліді cart_leads; Nane (Slack 30.10) — для кошика досить полів зі знімка, без імені провайдера. Не вирішую — на гейт плану.
- Git: гілку 7816 у 7923 не підмержуємо (лише origin/main); доробка add-on подій у 7923 можлива лише після 7816 у main, інакше — в самому 7816.
- Повернень нема (0 коментарів, scan-jira 0); FE In progress при змерженому PR — наступний раунд лише з новою вимогою.
