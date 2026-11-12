---
ticket: ISTL-7939
generated: 2026-11-12T06:42:16+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-12T06:41:14+00:00_

ISTL-7939 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov (BE: Oleksii Tupota)
parse: DELTA (2 changes)
title: Ліміт warm-transfer на регулярні AutoMatch-продажі для програми
body: Додати в адмінку програми тогл «Limit regular sales» і число «Regular leads between warm transfers», а в налаштуваннях платформи — таймаут у хвилинах; FE показує стан ліміту та підпис причини пропуску warm_transfer_quota.
   - Статус: FE In progress; BE PR #994 змерджено в dev (b91e15ff1), FE PR #1010 відкрито (3 коміти, останній 45076fc46 від 11.11). Продовження warm transfer v1 (ISTL-7895, Done); скасований ISTL-7940 був раннім FE-шматком цього ж. ISTL-7894 (Test on dev) чіпає той самий autobuy.service.js.
   - Критерії приймання: 1) тогл вимкнено — поведінка як сьогодні · 2) ліміт 0, провайдер без warm transfer — програму пропускають зі skip reason warm_transfer_quota · 3) ліміт 0, усе гаразд — warm-transfer продаж як у v1 · 4) ліміт 0, перевірка не пройшла — програму відкидають до ранжування · 5) ліміт 0, списання відхилено — без регулярного продажу, лід іде далі · 6) ліміт 2 — два регулярні ліди, третій наступній програмі, лічильник скидається після connected/buyer_missed · 7) інші результати лічильник не скидають · 8) таймаут 4320 хв відновлює регулярні ліди · 9) ручний продаж адміна й JV lookup пропускають програму · 10) fitSubscription не повертає таку програму · 11) warm transfer вимкнено — ліміт ігнорується, тогл прихований · 12) адмінка: тогл показує поле зі значенням 0; -1, 1.5, порожнє й текст не зберігаються, вимкнення зберігає число, зміни в адмін-логу · 13) адмінка показує лічильник «X of N» і, коли пауза, до якого часу · 14) налаштування: «Regular-sales limit timeout, minutes» зберігається; 0, від'ємне, дробове, порожнє — ні · 15) skip reason warm_transfer_quota має людську назву (warm-transfer.copy.ts) · 16) юніт-тести: BE на AC 1–11, FE (Vitest) на валідацію поля й поле налаштувань.
   - Рішення: **Ivan: налаштування per-buyer з окремим пермішеном** → Serhii (Head of Development, 02.11): лишити на рівні AutoMatch-програми з subscriptions_update; з Ivan ще треба обговорити.
   - Пул реквести: [#994](https://github.com/iSpeedToLead/ispeedtolead-be/pull/994) — перший PR, BE: ліміт регулярних продажів між warm transfer, змерджено в dev · [#1010](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1010) — FE: поля ліміту, стан, таймаут у налаштуваннях і підпис причини пропуску, відкрито в dev.
   - Коментарі: Oleksii Tupota 10.11: C1 змінює AC8: при ліміті 0 таймаут не діє, пауза до зарахованого warm transfer (рішення тімліда 09.11, просить підтвердити в продукту) — суперечить опису.
context: none
🔴 signals: Oleksii Tupota 2026-11-10 — ліміт 0 ігнорує таймаут, суперечить AC 8; продукт не підтвердив
❓ uncertainties: 4
   1. Чи підтверджує продукт, що при ліміті 0 таймаут не діє (default: пауза без дати для ліміту 0, як у PR #1010)
   2. Мокапа немає (default: за стилем warm-transfer-program-fields)
   3. Рішення Serhii проти запиту Ivan не узгоджене з Ivan (default: per-program, ризик у плані)
   4. Requirements — порожній шаблон (default: джерело — Description і AC 1–16)
design: мокапа немає, 1 вкладення (службова FE-IMPACT нотатка), figma-лінків немає
PR: #1010 OPEN → dev (FE) · #994 MERGED → dev (BE)
completeness: all green
gate: NEEDED (🔴 сигнал, відкриті невизначеності, конфлікт скоупу AC 8)
artifacts: work/ISTL-7939/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-11T16:09:32+00:00_

### 2026-11-10T08:37:41Z — research gate
мокап: немає — UI за зразком наявних warm-transfer полів програми
контракт лічильника/паузи: назви полів з BE PR #994; доки не на dev — page.route-мок
«paused until»: формат дати, вже вживаний на сторінці програми
вимоги: Description + AC 1–16
Ivan (per-buyer, окремий пермішен) vs Serhii (per-program, 02.11): НЕ вирішено — питання на план-гейті

- 2026-11-10T08:40:51Z · /dev-plan (prep): BE PR #994 (feature/ISTL-7939/warm-transfer-regular-limit, OPEN, не в dev) — повний diff у work/ISTL-7939/context/be-pr-994.diff; контракт полів ліміту/лічильника/паузи/таймауту брати звідти, не з BE-чекаута dev.

### 2026-11-10T08:59:59Z — plan gate
рівень ліміту: на рівні AutoMatch-програми (як вирішив Serhii; людина: «Роби як каже Сергій»)
AC15: лише назва «Regular sales limit used up» у WARM_TRANSFER_SKIP_REASON_LABELS; сторінку ліда й таблицю раундів не чіпаємо

### 2026-11-11T15:31:05Z — research gate
Гілка: rebase feature/ISTL-7939-warm-transfer-limit-automatch на origin/main (коміт ще не в dev)

- 2026-11-11T15:47:56Z · plan gate: таймаут при ліміті 0 — як Олексій (таймаут не діє, пауза до зарахованого warm transfer); FE як є; продукт — повідомити
- 2026-11-11T15:47:56Z · plan gate: ліміт 0 — один рядок паузи, без «0 of 0 …»

- 2026-11-11T16:09:32Z · після коміту: «Та тут з'їхав текст» — .claude/work/ISTL-7939/screens/ctx-1.png: рядок «1 of 2 regular leads…» притиснутий до лівого краю, не вирівняний з підказкою під полем ліміту і без відступу від неї

## section: analysis
_updated: 2026-11-12T06:41:14+00:00_

### 3.1 Критичні сигнали
Немає: коментарів у тікеті нема, slack-sweep порожній, повернень немає.

### 3.2 Конфлікти скоупу
- Рішення Serhii (2 листопада): налаштування на рівні AutoMatch-програми, а не per-buyer з окремим пермішеном, як просив Ivan. В описі: «to be discussed with Ivan later» — узгодження зі стейкхолдером ще не відбулось.
- ISTL-7940 (FE-тікет, Canceled / Won't Do) описував інше поле: «empty = no limit», без тоглу. Актуальний скоуп — лише цей тікет (тогл + число, 0 = лише warm transfer). Не брати з 7940 семантику «empty».
- ISTL-7894 (блокує, Ready for test on dev) змінює той самий autobuy.service.js і autobuy.schema.js. Для FE ризик невеликий.

### 3.3 Декларація невизначеностей
❓ Мокапа немає, figma-лінків нема — (UI-тікет: тогл, поле, підказка, read-only стан, поле в налаштуваннях). Recommendation: будувати за існуючим стилем warm-transfer-program-fields і текстами з опису.
❓ Контракт відповіді BE для адміна (лічильник «X of N», пауза «until <date>») у тікеті не названо — («Program response for admins: limit state»). Recommendation: взяти назви полів з BE PR #994.
❓ Поле Requirements містить лише порожні заголовки Business/Stakeholder/Solution — (шаблон без тексту). Recommendation: джерелом вимог вважати Description і AC 1–16.
❓ Узгодження рішення з Ivan не завершене — («to be discussed with Ivan later»). Recommendation: реалізувати як описано, ризик зміни місця налаштування зафіксувати в плані.
❓ Формат дати «<date, time>» і часова зона для «paused until» не визначені. Recommendation: взяти формат, що вже використовується на сторінці програми.

### 3.4 Де живе контент
Усе в Description (Context, How it works, Scope, AC 1–16). Custom fields порожні за змістом. Вкладень і figma немає.

### 3.5 Передісторія
Продовжує warm transfer v1 (епік ISTL-7895, Done; ISTL-7896/7897/7899 згадані неформально як залежності). Скасований ISTL-7940 — раніший FE-кусок цього ж, злитий у цей тікет. BE PR #994 (OPEN → dev) уже існує, FE-гілки немає.

### 🆕 Delta judgment 2026-11-11
- 🔴 Коментар Oleksii Tupota (2026-11-10, <7d): BE змерджено в dev (PR #994, merge b91e15ff1). Рішення тімліда від 2026-11-09: при ліміті 0 таймаут не діє, регулярні ліди стоять на паузі, поки не зарахується warm transfer. Це суперечить AC 8 (він не виключає 0) — потрібне підтвердження продукту.
- Конфлікт скоупу: AC 8 / опис («regular leads resume after timeout») проти фактичної поведінки BE для ліміту 0. FE-текст підказки «…or the timeout passes» і рядок «paused until <date>» для ліміту 0 мають бути узгоджені; до рішення людини не обирати сторону.
- Відкриті питання BE з коментаря (1–6): незараховані переходи не скидають лічильник; повернуті замовлення рахуються; PING може пообіцяти лід, який POST відхилить; ліміт «м'який» при паралельних лідах; продажі при вимкненому WT платформи рахуються після вмикання; needs_review скидає лічильник у момент розв'язання. Для FE вони впливають лише на текст стану, а не на поля.
- Контракт полів лічильника/паузи тепер можна брати з змерджених у dev PR #994 (merge b91e15ff1), а не з diff.
- Статус Code review → FE In progress; ISTL-7894 тепер Test on dev. FE-гілка `feature/ISTL-7939-warm-transfer-limit-automatch` уже має коміт 2d101af11 (2026-11-10), PR немає.
- Деплой BE (перед релізом): createOrdersSubscriptionIndex.mongosh.js, потім seedWarmTransferSettings.js --apply.

### 🆕 Delta judgment 2026-11-12
- Новий FE PR [#1010](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1010) (OPEN → dev): на гілці 3 коміти (e419fed51 фіча, e210b5d27 вирівнювання рядків стану з підказкою, 45076fc46 відступ поля таймауту). Зауваження про з'їхавший текст (11.11) уже виправлено e210b5d27.
- Нове вкладення `ISTL-7939-FE-IMPACT.md` — службова FE-нотатка, вимог не змінює.
- 🔴 Без змін: коментар Oleksii Tupota від 10.11 (ліміт 0 ігнорує таймаут проти AC 8) досі без відповіді продукту; плановий гейт прийняв поведінку BE, але продукт не підтверджено.
- Повернення: PR #1010 ще OPEN, окремих дефектів після 11.11 у тікеті немає.

## section: slack-sweep
_updated: 2026-11-12T06:41:05+00:00_

searched: 2026-11-12
queries: "ISTL-7939" · "warm transfer quota"
results: 24 (4 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- ~ 2026-11-10 · #99-technical · **Serhii Maystrenko**: про тест warm transfer на проді: «Хочуть на стрімі конкретного юзера по вармтрансферу ганяти. На проді це складно зробити, щоб не заафектило інших юзерів а ще й продати лід так, щоб він пішов конкретному автобайщику»
- ~ 2026-11-09 · DM: Ilya Bielov з Serhii Maystrenko · **Ilya Bielov**: цитує відповідь Claude: Warm Transfer уже в проді (реліз 18.28.0); флаг auto-connect у GrowthBook бекенд не читає, лише ховає AutoConnect на фронті; зупинка WT — через налаштування WT (ціна, провайдер, програма)
### Деплої (#alerts-product-dev)
- 2026-11-11 · #fe-code-review · GitHub Actions бот-пост збігся за ключем ISTL-7939 (текст порожній) — лише збіг, версію не підтверджено
- 2026-11-10 · DEV · #istl-deploy 16:47 IST збігся за ключем ISTL-7939 (текст порожній; поряд monolith dev-v1216..v1221, frontend dev-v1926..v1928) — версію не підтверджено
- 2026-11-06 · DEV · monolith (залежність ISTL-7894, поряд dev-v1200..v1202) — ISTL-7939 на dev не підтверджено

## section: summary
_updated: 2026-11-12T06:41:14+00:00_

→ FE-частина готова в PR #1010 (OPEN, 3 коміти); відкрите лише підтвердження продуктом «ліміт 0 ігнорує таймаут» проти AC 8.

## section: description
_updated: 2026-11-10T08:35:43+00:00_

→ Опис повний і є єдиним джерелом: AC 1–16, FE-скоуп у трьох місцях; рішення Serhii проти запиту Ivan ще не узгоджене з ним.

## section: custom-fields
_updated: 2026-11-10T08:35:43+00:00_

→ Поле Requirements — порожній шаблон (Business/Stakeholder/Solution), нічого не додає до опису.

## section: comments
_updated: 2026-11-12T06:41:14+00:00_

→ Єдиний коментар (Oleksii, 10.11) змінює AC 8 для ліміту 0 і досі чекає підтвердження продукту.

## section: dev-panel
_updated: 2026-11-12T06:41:14+00:00_

→ BE #994 змерджено в dev (b91e15ff1), FE #1010 ще OPEN → dev; на dev-деплої FE не підтверджено.

## section: changelog
_updated: 2026-11-10T08:35:43+00:00_

→ Опис правили двічі 02.11 (Sergey), тоді ж призначено Oleksii; після цього змін немає, скоуп стабільний.

## section: related
_updated: 2026-11-12T06:41:03+00:00_

→ Один живий сусід-ризик (7894 у Test on dev, конфлікт у autobuy.service.js); 7940 скасовано і злито в цей тікет, v1 готовий.

Зміст FE-скоупу цілком у 7939. Блокерів, що не дають сертифікації, немає, крім порядку мержу з 7894.

## section: related:ISTL-7894
_updated: 2026-11-12T06:41:03+00:00_

→ Блокер за статусом: 7894 у Test on dev — той самий autobuy.service.js, хто другий мержиться, мусить перепрогнати AutoMatch-тести.

7894 додає вихід для buyer-lead на початку subscription() і змінює перевірку rejected-lead у fitSubscription(), який 7939 теж фільтрує. Обидва додають поля в autobuy.schema.js. Блоки різні, текстовий конфлікт малоймовірний. Це ризик порядку мержу, а не змістовий блокер FE-роботи.

## section: related:ISTL-7895
_updated: 2026-11-12T06:41:03+00:00_

→ Епік warm transfer v1 (Done): 7939 — доробка поверх нього, не частина релізу v1; v1 вже в main.

Інфраструктура (warmTransferSale.evaluate, enums, settings, skip-reasons) з v1; 7939 лише додає ліміт регулярних продажів.

## section: related:ISTL-7940
_updated: 2026-11-12T06:41:03+00:00_

→ Скасований дубль: FE-частина (поле квоти, тайм-аут) тепер у 7939; у 7940 було «порожньо = без ліміту», у 7939 є тумблер і 0 = лише warm transfer.

7940 — Won't Do. Не брати з нього підказку й семантику порожнього поля: чинні рішення лише в 7939 (тумблер regular_limit_enabled, число ≥ 0).

## section: overall
_updated: 2026-11-12T06:42:16+00:00_

→ Повернень нема; PR #1010 з зеленим CI чекає мержу, обидві суперечності вже вирішені на гейтах плану.

Нове в Jira — лише наш FE-Impact. AC 8 (Oleksii Tupota 10.11: при ліміті 0 таймаут не діє, проти опису) — plan gate 11.11 «Робити як Олексій сказав»; лишається сказати продукту. Ivan (per-buyer) проти Serhii (per-program) — plan gate 10.11 «Роби як каже Сергій». ISTL-7894 — ризик порядку мержу на BE, не блокер FE.
