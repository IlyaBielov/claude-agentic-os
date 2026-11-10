---
ticket: ISTL-7911
generated: 2026-11-10T13:14:26+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-10T13:10:23+00:00_

ISTL-7911 · Task · Done · Yevhenii Lohinov → Danylo Lozenko
parse: FULL (first parse)
title: Checkout і кошик: прибрати 48-hour hold, A/B-тест «1 година або Unlimited» (A) проти «оплата першою, Unlimited за замовчанням» (B)
body: Зробити зміну поверх уже випущеного тікета: у групі A на кроці вибору hold при відкритті одразу обрано Unlimited hold (666) з показаною ціною, замість «нічого не обрано».
   - Статус: тікет Done, випущено 18.27.0 (ISTL-7949); PR #961 і #971 у main/dev; пізніше 48119aef9 (04.11) · передісторія: ISTL-7853, ISTL-7937 · повернень після 30.10 немає — Slack-тред 09–10.11 це нове рішення, не дефект
   - Критерії приймання: 9) у A нічого не обрано — скасовано рішенням Sergey · 10) помилка «Please select one option to continue» для цього випадку — скасовано · решта AC 1–35 чинні, зокрема B уже ставить 666 за замовчанням (AC 15)
   - Рішення: **Eugene Lohinov: чому дефолт не обрано (Slack)** → Serhii Maystrenko: обрати Exclusive/Unlimited за замовчанням і зробити PR у main (Slack) — виконує Ilya Bielov · **гілка і PR** → Ilya: нова гілка від origin/main, PR і в main, і в dev (гейт 10.11)
   - Пул реквести: [#971](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/971) — другий PR: фікс QA-знахідок щодо hold, аналітики й thank-you · [#961](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/961) — перший PR: заміна 48h на 1 годину/Unlimited та A/B-крок hold
   - Коментарі: Ilya Bielov 28.10: не про AC (QA-нотатка, Coupon Club) · Danylo Lozenko 28.10: змінює AC8/AC21 (non-premium бачить «No hold»), AC28, AC6, AC14, AC20 — 8 QA-знахідок
context: 1 note(s) honored → research.md § analysis ### 🆕 Context judgment 2026-11-10T13:09:30Z
🔴 signals: Scope change (Slack, Serhii Maystrenko, 2026-11-10) — дефолт Unlimited у A скасовує AC 9 і AC 10
❓ uncertainties: 3
   1. Open question 3: «Free 1-hour hold» для non-premium, BE дає hold лише premium (orders.js:2317) — не вирішено (default: не чіпати в цій зміні)
   2. Які з 8 QA-пунктів Danylo закрито #971 (buy-out hold_time=1, ?coupon=)? (default: не чіпати, зафіксувати у плані)
   3. Чи лишається A/B запущеним, коли дефолт у A = Unlimited? (default: прапор не чіпати, питання до Sergey/Eugene)
design: мокап — pen.dev checkout.pen (фрейми S0Uc0W, xoeBE), Figma-лінків немає · 1 вкладення — FE-IMPACT.md
PR: #971 MERGED → dev, #961 MERGED → dev
completeness: all green
gate: NEEDED (🔴 scope change AC 9/10 + 3 відкриті невизначеності)
artifacts: work/ISTL-7911/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-10T13:14:26+00:00_

### 2026-11-10T13:09:30Z — user context
Slack-тред 2026-11-09/10 (не дефект, а нове рішення поверх ISTL-7911). Eugene Lohinov (CTO) спитав, чому на кроці вибору hold дефолтне значення не вибрано; Danylo Lozenko: так задумано по 7911, описано в AC; Pavlo: A і B працюють однаково (35–39% відкривших чекаут купують, 90%+ покупців беруть Unlimited в обох), зняття 48-hour hold підняло Unlimited з 69% до 93% exclusive-замовлень. Sergey Maystrenko (Head of development) до Ilya: «Треба за замовчанням обрати Ексклюзів і зробити пул реквест в мейн».
Що робимо: на кроці вибору hold (група A) при відкритті одразу обрано Unlimited hold (666) і показано його ціну — замість «нічого не обрано» (AC 9 і помилка AC 10 для цього випадку зняті рішенням Sergey). Більше нічого не міняємо.
Рішення Ilya (гейт 2026-11-10): вести під ISTL-7911, нова гілка від origin/main; PR і в main (як просить Sergey), і в dev.
Де в коді (origin/main): applyCheckoutVariant у lead-checkout.store.ts — гілка A зараз лише ставить activeStep 'lead-hold'; гілка B уже ставить selectedHoldTime=666 і priceFilter.hold_time=666. Специ «nothing preselected»: lead-checkout.store.spec.ts, lead-checkout-hold-choice.component.spec.ts. Смуга S.

### 2026-11-10T13:14:26Z — research gate
A/B-тест: нічого не питати в Sergey і не чіпати прапор — «хай так і буде. Все правильно працює — відразу перше обране» (Ilya). Групи A і B лишаються як є, міняється лише початковий вибір у групі A.
PR: у main і в dev.

## section: analysis
_updated: 2026-11-10T13:10:23+00:00_

### 3.1 Критичні сигнали
- 🔴 Scope change (Slack, Serhii Maystrenko, 2026-11-10): «Треба за замовчанням обрати Ексклюзів і зробити пул реквест в мейн». Це перекриває AC 9 («No option is preselected on open») і AC 10 (помилка «Please select one option to continue») для варіанта A. Контекст: Eugene Lohinov (09.11) спитав, чому дефолт не обрано; Danylo Lozenko: «так задумано по задачі 7911, це описано в АС»; Pavlo: A і B працюють однаково, 90%+ покупців беруть Unlimited, зняття 48h підняло Unlimited з 69% до 93%.
- 🟡 QA-знахідки Danylo Lozenko (2026-10-28, 8 пунктів) — старіші за 30 днів не є, але передують PR #971 (2026-10-30), що «address QA findings». Які саме пункти закрито, з тікета не видно.
- Повернень після shipped 2026-10-30 (PR #971) у тікеті немає: усі коментарі від 28.10. Slack-тред — не дефект, а нове рішення.

### 3.2 Конфлікти скоупу
- AC 9 та AC 10 (нічого не обрано, помилка при Continue) суперечать рішенню Sergey (Unlimited обрано за замовчанням). Вирішено людиною (гейт Ilya, 2026-11-10): AC 9 і AC 10 для A знято. Також AC 12 («Going back from Payment restores the selected option») лишається чинним.
- Експеримент: у A тепер дефолт Unlimited, як і в B, тож відмінність A/B звужується до формату (картки проти чекбокса) — рішення про долю GrowthBook-прапора checkout_exclusive_variant не прийнято.

### 3.3 Декларація невизначеностей
❓ Open question 3 з тікета: «Free 1-hour hold» для non-premium (BE орders.js:2317 віддає hold лише активним premium) — у тікеті відповіді немає; Danylo 28.10 бачив «No hold» замість «1-hour hold» (замовлення 6ae1e91957bcb90c50d163e1). — (AC 21, коментар Danylo п. 1) Recommendation: не чіпати в цій зміні, лишити як є.
❓ Які з 8 QA-пунктів Danylo закрив #971, а які ще відкриті (зокрема п. 2: buy-out шле hold_time=1 попри AC 28; п. 8: ?coupon= не відкриває купон)? — (немає відповіді в коментарях) Recommendation: у цій зміні не чіпати, лише зафіксувати у плані.
❓ Чи лишається експеримент A/B запущеним, якщо в A дефолт Unlimited? — (Slack: A і B «performing the same») Recommendation: прапор не чіпати, питання до Sergey/Eugene.

### 3.4 Де живе контент
Весь зміст — у `## Description` (AC 1–35); Custom fields порожні, лише Fix versions 18.27.0. Рішення про дефолт — не в тікеті, а в Slack-треді та user-context. Дизайн — pen.dev (checkout.pen, фрейми S0Uc0W / xoeBE), не Figma.

### 3.5 Передісторія
Власна передісторія: PR #961 (2026-10-28, feat: прибрано 48h hold, A/B) і #971 (2026-10-30, фікс QA-знахідок), обидва вже в main (коміти 41c9cba08, b2bae7bb1; пізніше 48119aef9 від Sergey 04.11). Пов'язані: ISTL-7853 (новий checkout purchase flow, блокується цим), ISTL-7937 (лід-картка в кошику, Ready for FE, посилається на 7911), ISTL-7923, реліз ISTL-7949 (18.27.0). Неформально: PRDT-372 / PB-195 (is_hold_period_hide).

### 🆕 Context judgment 2026-11-10T13:09:30Z
Нотатка: «на кроці вибору hold (група A) при відкритті одразу обрано Unlimited hold (666) і показано його ціну … AC 9 і помилка AC 10 для цього випадку зняті рішенням Sergey … Більше нічого не міняємо». Висновок: це нова вимога поверх Done-тікета, а не дефект; AC 9, 10 для A скасовано, решта AC (зокрема B, кошик, аналітика) без змін. Пов'язані наслідки, які варто врахувати в плані: ціна Unlimited у summary має показуватись одразу (AC 11), подія cart_lead_hold_option_click не має стріляти від авто-вибору (за аналогією з AC 34), а спеки «nothing preselected» (lead-checkout.store.spec.ts, lead-checkout-hold-choice.component.spec.ts) треба оновити.
Нотатка: «Рішення Ilya (гейт 2026-11-10): вести під ISTL-7911, нова гілка від origin/main; PR і в main, і в dev». Узгоджується з git.md (decision NEW, гілка …-2 від origin/main). Нотатка «Смуга S» — прийнято.
Перевірка: ⛔ коду не читав (поза моєю зоною); посилання на applyCheckoutVariant — з нотатки.

## section: slack-sweep
_updated: 2026-11-10T13:10:03+00:00_

searched: 2026-11-10T13:20:00Z
queries: "ISTL-7911" · "unlimited hold"
results: 32 (20 за ключем, 12 за назвою)
threads: 1
### Згадки (нові → старі)
- 2026-11-10 · #99-technical (тред) · **Serhii Maystrenko**: до Ilya — «Треба за замовчанням обрати Ексклюзів і зробити пул реквест в мейн» (дефолтний вибір hold-опції)
- 2026-11-09 · #99-technical · **Pavlo (Lviv, UA)**: A/B: A і B однакові (35–39% відкривших checkout купують, ~90%+ обирають Unlimited), переможця нема; Unlimited 69% → 93% ексклюзивних ордерів
- 2026-11-09 · #99-technical · **Danylo Lozenko**: відсутність дефолту «так задумано по задачі 7911, описано в АС»
- 2026-11-09 · #99-technical · **Oleksandr Kasianov**: «на якомусь грумінгу говорили… щоб юзер звертав увагу на unlimited hold»
- 2026-11-09 · #99-technical · **Eugene Lohinov**: питає, чому в checkout дефолтне значення не вибране
- 2026-10-30 · DM: Ilya Bielov з Danylo Lozenko · **Ilya Bielov**: після шипу не відтворити щось із кошиком/холдом, просить переглянути ще раз
- 2026-10-28 · DM: Oleksii Vasylenko з Ilya Bielov · **Ilya Bielov**: кинув задачу, багато сумнівів по кошику; в задачі «не чіпати бекенд»
- 2026-10-27 · #99-technical · **Oleksii Vasylenko**: на dev кошик списує $155 за Unlimited; «+$89» лише підпис у селекторі холду (priceLabel), у total не входить
- 2026-10-27 · #99-technical · **Ilya Bielov**: баг — кошик ($244) і checkout ($155) по-різному рахують Unlimited для Coupon Club
### Деплої (#alerts-product-dev)
- 2026-11-04 · PRODUCTION · monorepo/monolith `v18.27.0` — реліз 18.27.0 (ISTL-7949) містить ISTL-7911

## section: summary
_updated: 2026-11-10T13:10:23+00:00_

→ Done-тікет про A/B холду; нова вимога Sergey (Slack 10.11) — у групі A одразу обрано Unlimited, AC 9 і AC 10 застаріли.

Не довіряти AC 9/10 та спекам «nothing preselected»; QA-пункти Danylo від 28.10 частково закриті #971 — неясно які.

## section: description
_updated: 2026-11-10T13:10:23+00:00_

→ AC 9 («nothing preselected») і AC 10 (помилка при Continue) перекриті Slack-рішенням 10.11; решта 33 AC чинні.

## section: comments
_updated: 2026-11-10T13:10:23+00:00_

→ Усі коментарі від 28.10, до #971 (30.10); 8 QA-пунктів Danylo без відповіді, п. 1 (non-premium, AC 21) досі потребує рішення.

## section: dev-panel
_updated: 2026-11-10T13:10:23+00:00_

→ #961 і #971 змерджені в dev; git.md: робота вже в main (41c9cba08, b2bae7bb1), тож нова гілка від origin/main.

## section: related
_updated: 2026-11-10T13:09:53+00:00_

→ 7911 уже в проді (18.27.0), блокери закриті; відкритий лише 7937, а прохання обрати Exclusive за замовчуванням суперечить AC 9.

AC 9: у варіанті A нічого не обрано наперед, це свідомо.
Зміна дефолту = нове рішення, а не виправлення; A/B ще без переможця.
Варіант B уже має Unlimited за замовчуванням (AC 15).

## section: related:ISTL-7853
_updated: 2026-11-10T13:09:53+00:00_

→ Done: новий checkout показує, звідки гроші; 7911 лише готує крок вибору hold перед цим екраном, тож перетин мінімальний.

Блокер закритий: його платіжний блок AC 18 свідомо виніс із 7911.

## section: related:ISTL-7923
_updated: 2026-11-10T13:09:53+00:00_

→ Done, пов’язаний: додає список лідів і amount_due в події cart/checkout; після 7911 hold у цих подіях має бути лише 1/666.

## section: related:ISTL-7937
_updated: 2026-11-10T13:09:53+00:00_

→ НЕ закритий (Ready for FE): мабуть, змінює UI картки в корзині й обіцяє, що BE створює ексклюзив із hold 666, а не 48.

Якщо BE це зробить, FE-перемикання 48→666 (AC 31) стане зайвим.
Тікет на карту корзини може конфліктувати з AC 30–33 7911 у leads-cart-item-options.

## section: related:ISTL-7949
_updated: 2026-11-10T13:09:53+00:00_

→ Реліз 18.27.0 закритий (GO), 7911 вже на проді; поточна відсутність дефолту — задумана за AC 9, а не баг.

## section: overall
_updated: 2026-11-10T13:11:03+00:00_

→ Мала зміна поверх випущеного 7911: у групі A Unlimited hold обрано одразу; нова гілка від main, PR у main і dev; відкрите — доля A/B-тесту.

- Не дефект і не повернення: тікет Done, на проді з 18.27.0 (04.11); повернень після 30.10 нема. Гілка NEW feature/ISTL-7911-checkout-cart-remove-48-hour-2 від origin/main — стара вже в main, продовжувати її не можна.
- Дві думки, не зведені тут: Sergey Maystrenko 10.11 (Slack #99-technical) — обрати Exclusive/Unlimited за замовчанням, PR у main; проти — AC 9 тікета (нічого не обрано), яке 09.11 підтвердили Danylo Lozenko («так задумано, описано в АС») і Oleksandr Kasianov («на грумінгу говорили… щоб юзер звертав увагу на unlimited hold»). Ilya на гейті 10.11 запустив роботу за словом Sergey; на гейті плану показати ще раз.
- Pavlo 09.11: A і B однакові (35–39% купують, 90%+ беруть Unlimited), переможця нема. Після зміни A відрізняється від B лише наявністю кроку вибору — чи лишати тест, питання до Sergey / Eugene; прапор не чіпаємо.
- Oleksii Vasylenko 27.10: на dev кошик списував $155 за Unlimited, «+$89» лише підпис у селекторі — це кошик, поза цією зміною; але на кроці hold тепер одразу видно ціну Unlimited у підсумку — перевірити суму на екрані проти запиту ціни.
- Поза обсягом: «Free 1-hour hold» для non-premium, залишки 8 QA-пунктів Danylo, ISTL-7937 (кошик) — не чіпаємо.
- Далі: план смуги S — applyCheckoutVariant (гілка A) ставить 666 і просить ціну Unlimited; специ «nothing preselected» переписати.
