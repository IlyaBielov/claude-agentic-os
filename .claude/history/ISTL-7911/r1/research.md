---
ticket: ISTL-7911
generated: 2026-10-28T13:20:25+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-27T10:21:02+00:00_

ISTL-7911 · Task · FE In progress · Yevhenii Lohinov → Ilya Bielov
parse: FULL (first parse)
title: [FE] Checkout і кошик: прибрати 48-годинний холд, A/B-тест «1 година або Unlimited» (A) проти «Спершу оплата, Unlimited за замовчуванням» (B)
body: Прибрати 48h-холд і крок вибору холду для всіх, лишивши лише 1-годинний (безкоштовний) і Unlimited (666). Показ вибору тестується у двох варіантах через GrowthBook, контрольної групи немає.
   - Статус: Новий тікет від 27.10, опис правили 4 рази; PR та гілок немає. Передісторія: PB-195 / PRDT-372 (is_hold_period_hide), патерн GrowthBook buyoutCheckout.
   - Критерії приймання: 1) Прапор checkout_exclusive_variant (1 = A, 2 = B, 50/50), sticky за user id, за відсутності значення — A · 2) Лише авторизований checkout ексклюзивного ліда; гості та buy-out не змінюються · 3) Користувачі з is_hold_period_hide виключені · 4) Невизначене або запізніле значення прапора дає A без обліку як exposed · 5) У /leads/price і платіж іде лише hold_time 1 або 666 · A: дві картки без преселекту, «Free» / «+$X», помилка при порожньому виборі, «Unlimited hold +$X» у summary · B: одразу Payment без степера, чекбокс «Add unlimited hold» увімкнений (666), Pay вимкнений під час перерахунку цін, кнопка «Cancel order» · Купони: діалог попередження при несумісності з lead_hold_time · Аналітика: exposure через GrowthBook, нова подія checkout_exclusive_toggle, checkout_variant у purchase · Кошик: HOLD_OPTIONS лише 1 і 666, стандартно 666; елементи з 48 автоматично переводяться на 666 з блокуванням checkout.
   - Рішення: $X = hold_time_exclusive_price − sale_price з /leads/price, без хардкоду; BE не потрібен.
context: 3 note(s) honored → research.md § analysis ### 🆕 Context judgment 2026-10-27T12:30 (лінк-блокер і дописування даних у Jira відхилено як запис у Jira; гілку від чужої гілки лишаю головному циклу)
🔴 signals: —
❓ uncertainties: 7
   1. Купони з lead_hold_time = [48] стануть непридатними (default: перевірити в БД до запуску)
   2. PRDT-372 / PB-195 ще триває? (default: лишити виняток)
   3. «Free 1-hour hold» для не-premium: BE дає його лише при активному premium_end (default: FE шле 1, BE-питання окремо)
   4. «Go back» у макеті B — «design slip» (default: «Cancel order», підтвердити з дизайном)
   5. Дизайн лише на pen.dev (checkout.pen), Figma-лінків і вкладень немає (default: подивитися frames S0Uc0W та xoeBE вручну)
   6. Нотатка просить значення прапора «true false», а AC 1 задає 1 / 2 (default: за AC, уточнити в Yevhenii)
   7. Блокер: ключ тікета Дмитра Овчаренка по нових платежах не названо; лінк і відгалуження від його гілки — справа головного циклу/людини (default: caller вказує ключ)
design: мокапа в Jira немає: дизайн лише на pen.dev (checkout.pen), 0 вкладень і 0 Figma-лінків
PR: none — not started
completeness: all green
gate: NEEDED (7 відкритих невизначеностей, зокрема open questions 1–3 з тікета)
artifacts: work/ISTL-7911/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-27T13:46:48+00:00_

### 2026-10-27T12:19:10+02:00 — user context
Прилінкуй задачу Дмитра по пеймантам новим як блокд для цієї. Відколись від неї щоб робити цю задачу. Також в задачу джопиши про АБ тест данні "checkout_exclusive_variant true false"

### 2026-10-27T12:20:54+02:00 — main loop
Блокер знайдено: ISTL-7853 «New checkout purchase flow» (Dmytro Ovcharenko, Ready for FE), гілка origin/ISTL-7853-New-checkout-purchase-flow. Лінк ISTL-7853 blocks ISTL-7911 створено в Jira 2026-10-27 (на прохання Іллі). Worktree 7911 — від гілки 7853 (WORKTREE_BASE_BRANCH).

### 2026-10-27T12:23:38+02:00 — user context
Ілля дав 3 скріншоти + 4 HTML-експорти pen.dev (A/B × desktop/mobile) → токени й тексти збережено в work/ISTL-7911/design.md (розбіжності макета з AC — там же).

### 2026-10-27T12:27:14+02:00 — gate decisions
Прапор: checkout_exclusive_variant boolean, false = A (і fallback), true = B — внесено в Jira (A/B test data + AC 1).
1h холд: не-premium — існуючі тексти HOLD_TIME[0].title/description («No hold» · «This lead is available for immediate purchase by other users»), premium — «1-hour hold» / «Free» (як titlePremium). Це відступ від AC 21 (там «1-hour hold» для всіх) — рішення Іллі.

### 2026-10-27T13:48:39+02:00 — plan gate decisions
Кошик: лінія з 48, прибита купоном до 48 (ручним або CClub auto-apply) — FE знімає цей купон, ставить 666, купон повторно застосовується, якщо дійсний для 666; користувач 48h не бачить (AC 31).
Адмін-редактор купонів НЕ чіпаємо (48 Hours лишається) — поза скоупом.
Settled: GB rule = experiment, hashAttribute id, 50/50 · лінивий резолв прапора при відкритті checkout · B secondary «Cancel order» · PRDT-372 виключені (AC3) · exclusive-лінія з 0 → 666 · підказка B для не-premium — текст HOLD_TIME[0], premium — AC14 дослівно.

### 2026-10-27T14:39:30+02:00 — correction
СКАСОВАНО «exclusive-лінія з 0 → 666»: 0 — так BE зберігає не-premium «1 Hour»; перемикаємо лише 48 (AC31 дослівно).

### 2026-10-27T14:52:49+02:00 — plan gate decisions (2)
CClub-прибита 48-лінія (BE не дає ні зняти купон, ні змінити холд): лишається на 48 год, показує «48 Hours» у lockNote, checkout НЕ блокує, замовлення йде з 48. Решта ліній — як у задачі (48 → 666).

### 2026-10-27T15:46:48+02:00 — user context
Я встановив pencil mcp. Знайди дизайн і перероби наший план щоб він був правильний.
https://app.pen.dev/s/PODX2KomgX3iRf-pu10wIQgs7ZXQw2KVTdgWcThO7q8  Node ID: S0Uc0W , Node ID: kken8 , Node ID: xoeBE , Node ID: S5Cdq

## section: analysis
_updated: 2026-10-28T13:20:19+00:00_

### 3.1 Критичні сигнали
Немає: коментарів 0, Slack-sweep порожній, PR та гілок немає.

### 3.2 Конфлікти скоупу
- Тікет має тип Task, але описаний як «A/B Test»; «Backend: not required», проте AC 3 з open question 3 допускає єдину зміну BE (1-годинний холд без premium).
- Внутрішнє посилання «AC 31» у розділі «Why no BE» не відповідає нумерації (AC нумеровані по групах заново), тож покликання неоднозначне.
- Користувацька нотатка просить значення «true false» для checkout_exclusive_variant, а AC 1 задає значення 1 = A, 2 = B, 50/50. Це суперечність, яку має розв'язати людина.

### 3.3 Декларація невизначеностей
❓ Купони з lead_hold_time = [48] стають непридатними в A/B — (open question 1). Recommendation: перевірити активні купони в БД до запуску, не блокуючи розробку.
❓ PRDT-372 / PB-195 (is_hold_period_hide) ще триває? — (open question 2, AC 3). Recommendation: лишити виняток, поки не підтверджено завершення.
❓ «Free 1-hour hold» для не-premium: BE дає 1 год лише при активному premium_end (orders.js:2317) — (open question 3). Recommendation: FE шле hold_time = 1, питання премію/BE винести окремо.
❓ Дизайн: у Variant B «Go back» у макеті — «design slip» — (AC B5). Recommendation: «Cancel order», підтвердити з дизайном.
❓ Дизайн лише на pen.dev (checkout.pen), Figma-лінків немає, вкладень немає — (UI-тікет без доступного мокапа в репо). Recommendation: переглянути frames S0Uc0W та xoeBE вручну.
❓ Значення прапора: «1/2» в AC проти «true/false» у нотатці користувача — (3.2). Recommendation: тримати 1/2 за AC, уточнити в Євгенія.
❓ Залежність: нотатка просить зробити тікет Дмитра Овчаренка по нових платежах блокером і відгалузитися від його гілки — ключ не названо. Recommendation: caller має вказати ключ.

### 3.4 Де живе контент
Усе в `## Description` (AC, таблиця варіантів, open questions); кастомні поля порожні (лише Story points 2.0). Опис редагувався 4 рази 27.10 (Exclusive → Unlimited hold, FE+BE → лише FE), тож старі уявлення застарілі.

### 3.5 Передісторія
PB-195 / PRDT-372 (is_hold_period_hide) — тест без холду, з якого виключаються користувачі. Патерн GrowthBook — buyoutCheckout. Раніше існував крок lead-checkout-select-hold; його прибирає цей тікет.

### 🆕 Context judgment 2026-10-27T12:30
- «Прилінкуй задачу Дмитра по пеймантам новим як блокд» — запис у Jira (лінк), цей шар лише читає: відмовляю, виконує людина або /dev-push під гейтом. Ключ тікета Дмитра не названо.
- «Відколись від неї щоб робити цю задачу» — робота з git/гілкою належить головному циклу; git.md зараз каже NEW від origin/main, тож гілку від його гілки треба зафіксувати вручну.
- «Допиши про АБ тест данні "checkout_exclusive_variant true false"» — редагування тікета в Jira заборонене; суперечить AC 1 (значення 1/2), додано як невизначеність у 3.3.

### 🆕 Delta judgment 2026-10-28
- 🔴 Повернення після шипу (PR #961 змерджено в dev 2026-10-28 08:48Z): Danylo Lozenko (QA, 2026-10-28) знайшов 8 розбіжностей, статус повернувся FE In progress → Ready for FE. Найвагоміші: (2) buy-out шле hold_time=1 і product_name «lead» замість «48_hours_hold», хоча AC 28 каже «без змін»; (8) ?coupon= в URL відкриває checkout без купона (AC 20); (6) thank-you для Coupon Club показує «Free» і $235 проти $155 у checkout; (4) cart_lead_hold_option_click шле статичні hold_price 50/0; (5) purchase-подія для non-premium шле hold_total_time 1, у замовленні null.
- 🔴 Open question 3 (non-premium без 1-hour hold) підтверджено замовленням 6ae1e91957bcb90c50d163e1: hold_total_time null, лід одразу в sale. Рішення Іллі 27.10 (тексти HOLD_TIME[0]) відступає від AC 8/21/14 — QA це бачить як дефект, потрібне рішення: міняти copy чи BE.
- 🟠 Конфлікт скоупу: AC 28 (buy-out без змін) проти фактичної поведінки (hold_time=1 у /leads/price для sale). Людина має вирішити, чи це задумано.
- 🟡 Питання до дизайну: «Step 1 of 2» прихований на ≤991px, AC 6 винятку не має (п. 3). Помилки купонів зі старими назвами «1 Hour»/«Exclusive» (п. 7, AC 19 вимагає нові назви).
- Коментар Іллі (2026-10-28) — QA-інструкція, не дефект: Included замість +$X, лінії Coupon Club у кошику без сум, 48-лінія, прибита CClub-купоном, лишається на 48 і не блокує checkout (збігається з plan gate decisions).
- Нове вкладення 34319_ISTL-7911-FE-IMPACT.md — артефакт dev-impact, не вимога. ISTL-7853 (блокер) тепер Ready for Deploy on STG.
- Раніше записані «3.1: немає сигналів / PR немає» застарілі: PR #961 є, сигнали є.

## section: slack-sweep
_updated: 2026-10-28T13:20:17+00:00_

searched: 2026-10-28T15:22:00+02:00
queries: "ISTL-7911" · "checkout 48 hour"
results: 30 (13 за ключем, 17 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-28 · DM: Danylo ↔ Ilya · **Danylo Lozenko**: «глянь пожалуйста» — лінк на QA-комент 37466 у Jira (повернення після QA)
- 2026-10-28 · DM: Ilya ↔ Oleksii · **Ilya Bielov**: закинув задачу на Oleksii — «там уважно пліз», Claude дав «купу сумнівів», можливо щось фіксити, «в задачі написано не трогать бекенд»
- 2026-10-27 · DM: Ilya ↔ Pavlo · **Ilya Bielov**: просить підготувати A/B-тест у GrowthBook якнайшвидше — пуш від Лохінова
- 2026-10-27 · DM: Sergey ↔ Ilya · **Sergey Maystrenko**: «Зроби це завтра з ранку, але не погано було б і сьогодні»
- 2026-10-27 · #istl-grooming · **Oleksandr Kasianov**: «дописати в задачу 7911: прибрати 48 годин холд для кошика»
### Деплої (#alerts-product-dev)
- 2026-10-28 · DEV · Github Actions — деплой із ISTL-7911 у Tasks (пост без тексту в пошуку)
### Прод-помилки (#production-errors, звіт 2026-10-28)
- `502` ×5/24 год · api-gateway `GET /api/v2/cart/summary` — ендпоінт кошика; тікет ще лише на dev, до прод не стосується

## section: summary
_updated: 2026-10-28T13:20:19+00:00_

→ Фічу змерджено (#961), але QA одразу знайшов 8 розбіжностей: buy-out змінено всупереч AC 28, ?coupon= не працює, non-premium без 1-hour hold.

## section: description
_updated: 2026-10-27T10:19:40+00:00_

→ Опис правили 4 рази сьогодні; остання версія FE-only, нумерація AC плутана («AC 31»), дизайн лише на pen.dev.

## section: comments
_updated: 2026-10-28T13:20:19+00:00_

→ AC 28 (buy-out без змін) і AC 20 (?coupon=) порушені, AC 8/21 не виконані для non-premium; потрібне рішення по open question 3.

## section: dev-panel
_updated: 2026-10-28T13:20:19+00:00_

→ #961 MERGED у dev 2026-10-28, але статус повернувся в Ready for FE: код у dev, у main його ще немає.

## section: attachments
_updated: 2026-10-28T13:20:13+00:00_

→ Єдине вкладення — наш власний FE-IMPACT.md (PR #961), без скріншотів і мокапів; візуальних розбіжностей перевіряти нема.

## section: git
_updated: 2026-10-28T13:20:25+00:00_

→ Гілку продовжуємо: PR #961 уже в dev, у main ще ні; фікс після QA — новий коміт на ту саму гілку і повторний мерж у dev.

- 41c9cba08 — уся реалізація (1h/Unlimited замість 48h + A/B кроку холду), змерджено в dev 2026-10-28.
- Тікет у Jira повернули в Ready for FE — це QA-повернення, а не новий скоуп.

## section: slack
_updated: 2026-10-28T13:20:25+00:00_

→ Danylo повернув тікет після QA (коментар 37466); Ілля передав задачу Oleksii з проханням перевірити уважно — фікс можливий, BE не чіпаємо.

- Пошук за назвою: Kasianov у #istl-grooming 27.10 — «прибрати 48 год холд для кошика», уже в AC31.
- Прод 502 на /api/v2/cart/summary — не наш: тікет лише на dev.

## section: overall
_updated: 2026-10-27T13:57:22+00:00_

→ дизайн з checkout.pen (S0Uc0W · kken8 · xoeBE · S5Cdq) збігається з design.md 1:1 — затверджений план правильний, переробляти нічого; далі /dev-implement.

- Через pencil MCP прочитано всі 4 фрейми: тексти, кольори, відступи, бейдж, sticky-низ, Coupon Club — ті самі, що в HTML-експортах, з яких план і будувався.
- Розбіжності макета з AC лишаються свідомими рішеннями гейтів: «Cancel order» замість «Go back» (AC17), не-premium «No hold», одна підказка B на всіх ширинах.
- Платіжний блок B (AC18) = дизайн «Balance covers the full order» з того ж файлу; він уже є в базі ISTL-7853 (lead-checkout-payment-methods, order-summary-pay-with).
- Решта файлу (Step 2 A/B/C, помилки, Confirmation) — скоуп ISTL-7853, не цього тікета.
