---
ticket: ISTL-7911
generated: 2026-10-30T08:13:22+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-30T08:13:22+00:00_

parse: DELTA (3 changes)
title: [FE] Checkout і кошик: прибрати 48-годинний холд, A/B-тест «1 година або Unlimited» (A) проти «Спочатку оплата, Unlimited за замовчуванням» (B)
body: Потрібно прибрати 48h холд у single-lead checkout (A/B за прапором checkout_exclusive_variant) і в кошику (лише 1 / 666). Тікет повернувся після QA на PR #961 і знову в роботі.
   - Статус: PR #961 змерджено в dev 2026-10-28 · QA (Danylo Lozenko) знайшов 8 розбіжностей · 2026-10-30 статус Ready for FE → FE In progress · передісторія: PB-195/PRDT-372 (is_hold_period_hide), патерн buyoutCheckout · блокує ISTL-7853 (Ready for Deploy on STG) · новий лінк ISTL-7923 (lead list + amount_due у cart/checkout подіях, Ready for FE, Highest, теж Ілля).
   - Проблема: 1) Non-premium бачить «No hold» замість «1-hour hold» (BE, orders.js:2317; замовлення 6ae1e91957bcb90c50d163e1) · 2) Buy-out шле hold_time=1 і product_name «lead», проти AC 28 · 3) «Step 1 of 2» прихований на ≤991px · 4) Подія cart_lead_hold_option_click шле статичні hold_price 50/0 · 5) Purchase-подія шле hold_total_time 1 при null у замовленні · 6) Thank-you Coupon Club показує «Free» і $235 проти $155 · 7) Помилки купонів зі старими назвами · 8) Параметр ?coupon= в URL не застосовує купон.
   - Рішення: порожньо (відповідей на питання QA немає).
   - Пул реквести: [#961](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/961) — перший PR: заміна 48h на 1 год або Unlimited і A/B-тест кроку холду.
context: none
🔴 signals: повернення: Danylo Lozenko 2026-10-28 — 8 розбіжностей після PR #961 (див. Проблема) · open question 3 (non-premium без 1-hour hold) без рішення
❓ uncertainties: 8
   1. Non-premium без 1-hour hold: міняти copy чи BE? (default: FE шле hold_time=1, BE/premium окремо)
   2. Buy-out з hold_time=1 і product_name «lead» — задумано чи ні (AC 28)? (default: повернути без змін)
   3. Купони з lead_hold_time=[48] стають непридатними. (default: перевірити БД до запуску)
   4. PRDT-372/PB-195 ще триває? (default: лишити виняток AC 3)
   5. «Step 1 of 2» на ≤991px і «Go back» у макеті B. (default: «Cancel order», узгодити з дизайном)
   6. Прапор: 1/2 в AC проти true/false у нотатці користувача. (default: тримати AC, уточнити в Євгенія)
   7. ?coupon= у URL — з якої точки входу має приходити? (default: уточнити в QA/Євгенія)
   8. ISTL-7923 проти п. 2/4/5/6 — у якому порядку робити? (default: спершу виправити hold/ціни в подіях, потім додати amount_due)
design: мокапа немає в репо (лише pen.dev checkout.pen, фрейми S0Uc0W / xoeBE), мокапа немає, 0 QA-скріншотів (єдине вкладення — FE-impact звіт)
PR: #961 MERGED → dev
completeness: all green
gate: NEEDED (🔴 повернення після QA, відкриті невизначеності, конфлікт AC 28 з поведінкою)
artifacts: work/ISTL-7911/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-28T14:43:30+00:00_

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

### 2026-10-28T15:37:14+02:00 — retro-2
- Given A, `/leads/price` повернув `sale_price 321`, `hold_time_exclusive_price 411` / When клік по картці Unlimited / Then `cart_lead_hold_option_click` несе `hold_price` з цієї відповіді, а не 50 з `HOLD_TIME` — unit · AC24
- Given non-premium покупець, відповідь замовлення без `hold_total_time` / When стріляє `purchase` / Then `hold_total_time` null, а не 1 — unit · AC26
- Given sale (buy-out) лід / When checkout відкрито й оплачено / Then `/leads/price`, purchase-attempts і `purchase.product_name` такі, як вирішить відповідь на питання AC27 проти AC28 (до відповіді — не змінювати) — unit · AC28

### 2026-10-28T16:43:30+02:00 — plan gate decisions (r2)
Buy-out (sale/active): AC28 дослівно — 48 у /leads/price, getByCode hold_total_time '48', attempts "48", product_name '48_hours_hold' (варіант 1 питання 1); Ілля може переглянути після дзвінка з Yevhenii.
Thank-you Coupon Club (пункт 6): лагодимо тут — thank-you бере значення checkout summary.
Помилки купона (пункт 7): мапа назв холдів на FE, BE не чіпаємо.
Пункт 3 (Step 1 of 2 ≤991): settled — поправка D6, лишаємо.
Пункт 8 (?coupon=): FLOW-20 діагностика + питання Danylo.

## section: analysis
_updated: 2026-10-30T08:12:32+00:00_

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

### 🆕 Delta judgment 2026-10-30
- Статус Ready for FE → FE In progress (виконавець Ілля Бєлов): повернення після QA від 2026-10-28 взято в роботу. Усі 🔴/🟠 сигнали з Delta judgment 2026-10-28 лишаються чинними: нових коментарів немає, рішення по open question 3 і по AC 28 (buy-out) досі нема.
- Зміна «Status category» — наслідок переходу статусу, змісту не змінює.
- Новий лінк «relates to» ISTL-7923 (Ready for FE, Highest, теж Ілля Бєлов): додати перелік лідів і amount_due до подій cart/checkout для листів про покинутий кошик. Це не дублікат, але він торкається тих самих подій (analytics.feature.ts, store.ts) і купівельного event-а, який зараз правиться в п. 2, 4, 5 QA-коментаря. Ризик конфлікту: правки цін/hold у подіях тут і розширення payload там варто робити в одному місці й у правильному порядку (спершу виправити hold_price/hold_total_time, потім додавати amount_due).
- 🟠 Нова залежність: amount_due має збігатися з сумою, яку бачить користувач; у Coupon Club вона розходиться (thank-you $235 проти $155 у checkout, п. 6 QA). Поки це не виправлено, amount_due для ISTL-7923 буде хибним.
- Повернення (returning): QA Danylo Lozenko 2026-10-28 після шипу PR #961 від 2026-10-28; нових повернень після цієї дати немає.

## section: slack-sweep
_updated: 2026-10-30T08:12:32+00:00_

searched: 2026-10-30T10:16:00+02:00
queries: "ISTL-7911" · "hold unlimited checkout"
results: 33 (13 за ключем, 20 за назвою — усі за назвою про інші теми, відкинуто)
threads: 0
### Згадки (нові → старі)
- 2026-10-28 · DM: Danylo ↔ Ilya · **Danylo Lozenko**: «глянь пожалуйста» — лінк на Jira-комент 37466 (QA R1, 8 пунктів)
- 2026-10-28 · DM: Ilya → Oleksii Vasylenko · **Ilya Bielov**: «Закинув цю задачу на тебе… я потестив вроді все ок… в задачі написано не трогать бекенд»
- 2026-10-27 · DM: Ilya → Pavlo Chikalo · **Ilya Bielov**: просить підготувати A/B тест якнайшвидше («від Логінова пуш іде»)
### Деплої (#alerts-product-dev)
- 2026-10-28 · DEV · GitHub Actions — деплой із ISTL-7911 у Tasks in this deploy (після мержу PR #961)

## section: summary
_updated: 2026-10-30T08:12:32+00:00_

→ Повернення після PR #961 в роботі (FE In progress); 8 зауважень QA (buy-out hold_time=1, ?coupon=, $235 vs $155) не закриті, а ISTL-7923 чіпає ті самі події.

Новий лінк ISTL-7923 (amount_due у cart/checkout подіях) — не дублікат, але залежить від виправлення цін і hold у тих самих purchase-подіях.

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
_updated: 2026-10-30T08:12:38+00:00_

→ нового в Slack нема: лише лінк Danylo на QA-комент 37466 (уже повернення R1) і передача задачі Олексію Василенку 28.10.

Тікет на dev задеплоєний 28.10. Після 28.10 ключ ніде не згадували; пошук за назвою — усе про інші теми.
Відкриті з минулої сесії: відповідь Danylo щодо ?coupon= і питання Yevhenii про buy-out AC28 — у Slack відповіді нема.

## section: overall
_updated: 2026-10-30T08:13:15+00:00_

→ Повернення R1 уже розібране: r2 спланований, реалізований, рев'ю r6 PASS; лишилося перезапустити e2e тікета і показати гейт рев'ю → /dev-review.

1. Дайджест бачить «рішень нема», але всі 8 пунктів QA вирішені на гейті плану r2 28.10 (user-context): buy-out — AC28 дослівно, thank-you і помилки купона лагодимо, Step 1 of 2 — поправка D6, ?coupon= — діагностика FLOW-20.
2. Чекаємо на людей: Danylo (відтворення ?coupon=) і Yevhenii (buy-out AC28 — Ілля може переглянути після дзвінка, buyout-question.md).
3. Статус FE In progress 30.10 — тікет повернули в роботу, це збігається з нашим r2.
4. ISTL-7923 (amount_due і список лідів у подіях кошика) — окремий тікет; брати після r2, бо він ляже на ті самі події analytics.feature.ts.
5. Червоні 14 e2e минулого запуску — e2e.sh проігнорував --grep і впав на 600 с таймауті; FLOW-34 сам зелений.
