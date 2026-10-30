---
ticket: ISTL-7895
generated: 2026-10-30T09:21:20+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-30T08:03:00+00:00_

ISTL-7895 · Epic · Dev in Progress · Sergey Maystrenko → Unassigned
parse: CACHED (judgment added)
title: Warm transfer v1: AI телефонує продавцю після продажу в AutoMatch і з'єднує з покупцем
body: Епік-обгортка: після продажу ліда в програму з увімкненим warm transfer Retell дзвонить продавцю і за згоди з'єднує з покупцем; FE — ISTL-7896 і ISTL-7900 в одній гілці епіка, 7902 (запис) — після релізу v1.
   - Статус: Dev in Progress, мітка requirements_changed. Реалізовано, review PASS, закомічено локально (FE 816372dd7, e2e 35b1688), не запушено. Передісторія: ISTL-7831, ISTL-7793, AI-2444/AI-2445. Vladyslav (Slack, 29.10 20:51): answered_name і address_confirmed додано, відсутній ключ = Unknown, callback_time_text може бути порожнім, call_summary окремо від custom data — FE це покриває; оцінку контексту повторно виконано після оновленого slack-sweep.
   - Критерії приймання: 1) Єдина ціна total = ціна ліда + fee, при невдалому переказі fee повертається у Top-Up · 2) Адмін вмикає warm transfer для програми, покупець бачить read-only блок · 3) Оплата Top-Up, потім картка; bonus/refund не використовуються · 4) Connected і "Client didn't answer" платні, решта повертають fee · 5) Результат дзвінка й аналіз зберігаються на ліді за будь-якого outcome.
   - Рішення: **Ivan: покупець сам вмикає** → Serhii: admin-only + read-only блок покупця · **Ivan: чи платним є пропущений дзвінок** → Serhii: платний · (Slack) **Vladyslav: Magic question не для юзера** → Sergey: лише адміну.
   - Пул реквести: [#114](https://github.com/iSpeedToLead/istl-monorepo/pull/114) — BE епіка, OPEN (зберігає call_summary → call.summary, custom_analysis_data → call.analysis, збігається з Vladyslav) · [#958](https://github.com/iSpeedToLead/ispeedtolead-be/pull/958) — BE епіка, OPEN.
context: 1 note(s) honored — повідомлення Vladyslav 20:51 прочитано зі slack-sweep і зіставлено з FE-моделлю → research.md § analysis ### 🆕 Context judgment 2026-10-30 (повторно, після оновленого slack-sweep)
🔴 signals: —
❓ uncertainties: 1
   1. FE мапить seller_contact як live_seller/other_person/no_answer, а AI-агент шле live_seller/other_person/voicemail/unknown: voicemail і unknown покажуться сирим рядком, no_answer не прийде (default: у warm-transfer.model.ts WARM_TRANSFER_SELLER_CONTACT і warm-transfer.copy.ts замінити no_answer на voicemail + unknown з лейблами, додати спек)
   (закриті: поля аналізу — Vladyslav; 7902 — після v1; комерційні тексти — FE рендерить лише транзакції BE; мокап — UI переглянуто з Сергієм; мок-контракт збігається з PR #114)
design: мокапа немає (є лише блок-схема istl-7895-flow.png)
PR: #114 OPEN → main (monorepo, BE) · #958 OPEN → main (ispeedtolead-be)
completeness: all green
gate: NEEDED (відкрита невизначеність 1: розбіжність enum seller_contact — треба правка FE до пушу)
artifacts: /home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7895/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-30T09:21:20+00:00_

### 2026-10-27T06:46:13Z — user context
Подивись всі задачі для цього епіка і коментарі в тікеті і месседжі в слаці. Також перевір, які тікети ми можемо зробити на фронтенді із замоканими даними, щоб робити задачу паралельно з бекендом. Задача робиться повністю в цьому епіку, але потрібно також в ній реалізувати прикріплені тікети в одній гілці епіку.

### 2026-10-27T06:51:20Z — gate research
7902 (запис) — після релізу v1, гілка епіка зараз = 7896 + 7900.
Контракт BE не чекаємо: мокаємо за власною схемою (з дочірніх тікетів), після готовності BE переробимо.

### 2026-10-27T07:05:39Z — user context (plan)
Мок-контракт не вигадувати з нуля: передбачити з наявного коду BE (схеми subscription / settings / order / auto-connect, як там уже названі поля), що зробить Oleksii Tupota. Нічого BE не надсилаємо. Спершу UI повністю на моках; підключення до API і переробка запитів — коли BE буде готовий.

### 2026-10-27T07:14:57Z — Slack, Sergey Maystrenko
«Гілки можете прямо в епіку створювати, одну на всі задачі» — підтверджує одну гілку feature/ISTL-7895-warm-transfer-v1-ai-calls для 7896 і 7900 (далі 7902).

### 2026-10-27T07:32:12Z — plan gate decisions
needs_review у покупця = бейдж «Calling now», fee не показуємо. Банер AutoConnect на WT-замовленні не чіпаємо.

### 2026-10-27T08:40:18Z — review
subscription2-view — старий дизайн, юзер його не бачить: read-only блок warm transfer покупця туди НЕ ставимо. Новий дизайн AutoMatch = список /auto-match (automatch-program-card) + майстер setup; блок покупця — на картці програми.

### 2026-10-27T08:44:33Z — review (людина)
Адмін-форма програми (діалог налаштувань AutoMatch): довгий блок умов warm transfer під перемикачем не показувати текстом — сховати за тултіпом (іконка-підказка біля «Enable warm transfers»). У формі лишаються перемикач, Receiving phone з підказкою під полем і Top-up only.

### 2026-10-27T12:36:39+02:00 — review gate decisions
Адмін-форма програми: під перемикачем видимі лише ціна («Warm-transfer total: … Includes the lead price.») і дві billing-умови з тікета; payment, budgets, receiving phone, How pricing works і приклад — за іконкою ⓘ біля «Enable warm transfers», яка відкривається кліком і з клавіатури (не hover-only). Помилки пошуку провайдерів і завантаження аналізу дзвінка показуються видимим станом помилки, а не мовчки.

### 2026-10-29T08:27:39+02:00 — user context
Також отримав від бекенда артефакт https://claude.ai/artifact/NBU5wQBb6CQDAtFzSQVDKk?sk=PQhAmdnl2wVxUO4MZIRofQ#c7613d8f-df11.m56qj569359.982

### 2026-10-29T09:16:41+02:00 — plan gate decisions
needs_review у покупця = як дзвінок, що триває: «Calling now» + fee «(held)» (за BE-спекою; рішення 27.10 замінено). Копі (тултіп, hint телефону, адмін-статуси), години дзвінків і відсутні поля BE — Ilya питає Сергія; до відповіді: без тултіпа, hint з ISTL-7896, рядок годин схований, відсутні поля аналізу — «Unknown».

### 2026-10-29T11:32:03+02:00 — plan gate decisions (відповіді Sergey Maystrenko через Ilya)
- Провайдери: тогл «Warm transfer friendly» на картці провайдера (варіант A); Oleksii Tupota доробляє BE під нього.
- Поля, яких BE ще не передає (хто взяв слухавку, адреса підтверджена, callback / інші покупці, колонка Events): Oleksii доробить що зможе; FE показує, що прийде, відсутнє — Unknown.
- Години дзвінків: беремо з AutoConnect-годин юзера (покупцю і адміну); телефон поки один.
- Hint телефону: як у тікеті — «The number should be answered by a person, not an AI answering bot, and be able to receive SMS.»
- Ціна: 0 вимикає warm transfer для всіх; порожнє поле — помилка; під полем підказка, що 0 вимикає все.
- Resolve завислих (needs_review): робимо; шукати — пункт «Needs review» у фільтрі замовлень (не вкладка); суму заробітку на WT (earnings) показуємо адміну.
- Решта (без відповіді) — чекає BE; усе інше реалізовуємо.

### 2026-10-29T14:52:46+02:00 — review gate decisions
- Magic question (other_buyers_called_last_30_days, other_buyers_contact_response_detail) — лише адміну (Sergey Maystrenko, Slack 14:51); покупець бачить 8 рядків аналізу.
- Попередження про запис дзвінка (Vladyslav Khoroshykh): рядок «Warm-transfer calls are recorded.» у панелі умов ⓘ — картка покупця і адмін-діалог програми.

### 2026-10-30T10:00:58+02:00 — user context
Провір месседж від Vladyslav Khoroshykh (Varna, BG)  [8:51 PM]

### 2026-10-30T10:08:27+02:00 — plan gate decisions
seller_contact: enum агента live_seller / other_person / voicemail / unknown (Владислав 2026-10-29); voicemail → «Voicemail», unknown → «Unknown», no_answer не лейбл; амендмент — fix-list round 10.

### 2026-10-30T11:21:20+02:00 — ship gate decisions
Мок-шар (?wt_mocks, фікстурний оверлей) знімається з коду до push; код читає лише реальний BE-контракт, verify і e2e — page.route.

## section: analysis
_updated: 2026-10-30T08:02:17+00:00_

### 3.1 Критичні сигнали
Немає активних 🔴. Лейбл `requirements_changed`; епік 8 разів редагувався 25–26.10 (опис переписано під рішення Ivan D1–D8 і grooming з AI-командою) — 🟠 дочірні тікети переписані 26.10, старі нотатки «pending D#» втратили чинність. Slack-sweep порожній (немає контексту зі Slack).

### 3.2 Конфлікти скоупу
- Опис епіка каже «FE dev — ISTL-7896, 7900», але ISTL-7902 (плеєр запису) теж має Assigned FE Ilya Bielov і в епіку позначений як out of scope v1 («одразу після релізу»). Користувач просить реалізувати прикріплені тікети в одній гілці епіка — питання, чи входить 7902 у цю гілку.
- Ivan 25.10: покупець сам вмикає warm transfer; Serhii 26.10 замінив на admin-only + read-only блок для покупця. Актуальне — admin-only.
- Коментар Ivan про «success detection» вимагав окремих підписів; у 7900 вони є (Client didn't answer замість Connected).

### 3.3 Декларація невизначеностей
❓ Чи входить ISTL-7902 (запис дзвінка) у гілку епіка, якщо за описом це поза v1 — (епік: «Out of scope (v1)»; 7902: Assigned FE = Ilya). Recommendation: робити останнім, після 7896/7900, лише за підтвердженням.
❓ Остаточні комерційні умови (комісія при declined/opt-out/callback/technical failure; refund ліда; affiliate) не підтверджені Ivan — (епік, «Open»). Recommendation: копі в 7896/7900 брати з конфігурованих значень і робочих дефолтів, текст — ключем, не хардкодом.
❓ Контракт аналізу від AI-команди (поля «name of who answered», «address confirmation», «30-day Magic Question») ще не додані — (AI-2445). Recommendation: у моках показувати як unknown.
❓ Немає Figma/мокапа, лише flow-діаграма (istl-7895-flow.png) — (UI-тікети 7896/7900). Recommendation: будувати з наявних компонентів автобай-форми і CRM, текст із AC.
❓ Форма API (shape полів warm_transfer, GET/PUT ендпоінтів) не описана в епіку — Recommendation: зафіксувати mock-контракт у плані, узгодити з Oleksii Tupota.
❓ Усі 7 дітей призначені на одного BE (Oleksii Tupota), 7896 вже «BE IN PROGRESS», решта «Ready for BE» — ризик затримки BE; FE на моках не залежить від цього, але інтеграція залежить.

### 3.4 Де живе контент
Опис епіка містить повний потік і таблицю «outcome → money»; рішення D1–D8 лише в коментарях 26.10 (вони переважають опис там, де суперечать). Custom fields майже порожні (SP 13). Реальні AC — у дочірніх тікетах (7896: 13 AC, 7900: 7 AC, 7902: 3 AC).

FE на моках паралельно з BE (за описами дітей):
- ISTL-7896 — ТАК, повністю на моках: адмін-налаштування (ціна, провайдери), форма програми (switch, телефон E.164 з prefill від user.phone, Top-up only, валідація US-телефона, hint), read-only блок для покупця з копі. AC 3, 4, 9–13 — чисто FE-логіка; AC 5, 6, 8 — BE (API не змінює поля, не скидає) — на FE лише відсутність контролів. Мок: програма з warm_transfer {enabled, phone, topup_only}, settings {total_price, providers}.
- ISTL-7900 — ТАК, на моках: бейдж з 7 станами outcome, розбиття ціни, список транзакцій («fee»/«fee returned»), блок результату дзвінка з unknown, admin-вигляд (Callr номер, sms_status, спроби, події, транскрипт), фільтри списку замовлень. AC 6 («counts match the database») і 7 перевіряються лише з BE; AC 1/4/7 — через моки різних outcome.
- ISTL-7902 — частково: плеєр у MyCRM і admin на мок-URL; AC 2, 3 (права доступу, пізній запис) — BE. Скоуп «після релізу» — див. 3.2.
- ISTL-7897, 7898, 7899, 7901 — не FE (BE-продаж/оплата, auto-connect-service, webhook, e2e QA на test/dev з реальними дзвінками). FE-роботи нема; 7901 залежить від інтегрованої FE+BE.
Рекомендований порядок: 7896 → 7900 → 7902 (за підтвердженням), на моках; потім інтеграція, коли BE віддасть схему.

### 3.5 Передісторія
Базується на ISTL-7831 (пріоритет за ціною в AutoMatch, Ready for Deploy on STG), ISTL-7793 (переписує create/update програм, Ready for Deploy on STG — 7896 будується поверх), AI-2421 (Done, стара оцінка) та AI-2444/AI-2445 (Retell-контракт, пов'язаний епік AI-команди, To Define). Код для warm transfer раніше не писався: гілок і PR немає.

### 🆕 Context judgment 2026-10-27
Нотатка: «Подивись всі задачі для цього епіка і коментарі в тікеті і месседжі в слаці. Також перевір, які тікети ми можемо зробити на фронтенді із замоканими даними… в одній гілці епіка.»
Прочитано: усі 4 коментарі епіка, голови 7896–7902 (7896 і 7900 — повністю по AC), Slack-sweep (порожній — повідомлень зі Slack немає). Висновок: на моках можна робити 7896 і 7900 повністю (крім серверних AC), 7902 — плеєр; 7897/7898/7899/7901 — не FE. Усі в одній гілці епіка `feature/ISTL-7895-warm-transfer-v1-ai-calls`; відкрите питання щодо 7902 — у 3.3.

### 🆕 Delta judgment 2026-10-29
- 🟠 З'явилися два відкриті PR на гілці `feature/ISTL-7895/warm-transfer` → `main`: [#114](https://github.com/iSpeedToLead/istl-monorepo/pull/114) (monorepo) і [#958](https://github.com/iSpeedToLead/ispeedtolead-be/pull/958) (ispeedtolead-be), обидва оновлені 2026-10-28. Це BE-робота (раніше «PR немає») — реальний BE-контракт тепер наближається. FE-гілка досі порожня (0 комітів, git.md).
- Опис епіка відредаговано (дельта); у цій версії тексту змін по суті не видно: таблиця outcome → money і «Out of scope» як раніше (7902 — після релізу). Конфлікт 3.2 щодо 7902 лишається.
- Невизначеність «форма API не описана» (3.3) тепер частково знімається BE PR-ами й артефактом, але цього не перевірено — PR-код я не читаю.

### 🆕 Context judgment 2026-10-29
Нотатка: «Також отримав від бекенда артефакт https://claude.ai/artifact/NBU5wQBb6CQDAtFzSQVDKk…»
Висновок: існує BE-контракт-документ, який треба зіставити з FE-моками (поля warm_transfer, settings, outcome-статуси, analysis). Артефакт у claude.ai я не відкривав (зовнішній ресурс поза work/<KEY>/, читає головний цикл), тому його зміст не оцінюю. Вплив на попередні нотатки: «мок-контракт передбачати з коду BE, не чекати контракт» — тепер контракт є, тож мок-схему слід звірити з артефактом і PR #114/#958 перед підключенням; якщо артефакт суперечить описам дітей (7896/7900), це конфлікт для людини, а не мовчазний вибір. Нових 🔴 немає.

### 🆕 Context judgment 2026-10-30
Нотатка: «Провір месседж від Vladyslav Khoroshykh (Varna, BG) [8:51 PM]».
Що перевірено: slack-sweep (searched 2026-10-29T06:30Z) цього повідомлення не містить — він старіший за 20:51; Slack я сам не шукаю (заборона §2.5), тож тексту повідомлення не бачив. Єдине відоме від Vladyslav у робочій теці — попередження про запис дзвінка (review gate 2026-10-29 14:52, рядок «Warm-transfer calls are recorded.»), але це інше, раніше рішення; чи йдеться про те саме, не підтверджено. Висновок: вплив на скоуп/AC не оцінюю; головний цикл має перечитати Slack (DM/канал Vladyslav, 29.10 ~20:51 за Варною) і оновити slack-sweep; якщо повідомлення міняє копі, години дзвінків чи контракт Retell — це нова невизначеність і gate. Нових 🔴 не додаю.

### 🆕 Context judgment 2026-10-30 (повторно, після оновленого slack-sweep)
Нотатка: «Провір месседж від Vladyslav Khoroshykh (Varna, BG) [8:51 PM]». Прочитано у slack-sweep (searched 2026-10-30T08:05Z): DM 29.10 20:51 — `answered_name` і `address_confirmed` додано (невідомо = ключа нема, FE-fallback Unknown підходить); `callback_time_text` може бути `""` або відсутнім; повний enum `seller_contact` = live_seller, other_person, voicemail, unknown (`no_answer` немає); summary окремо в `call_analysis.call_summary`.
Висновки: невизначеність про поля аналізу (3.3, п.3) закрита. Лишається один реальний FE-розрив: `WARM_TRANSFER_SELLER_CONTACT` / копі мапить live_seller/other_person/no_answer, тож voicemail і unknown показуються сирим рядком, а no_answer ніколи не прийде — потрібна правка мапи й лейблів. Невизначеності 3.3 п.1 (7902 — після v1), п.2 (комерційні тексти — FE рендерить лише транзакції BE), п.4 (мокап — UI переглянуто з Сергієм) закрито в state.md; п.5 знято (контракт BE узгоджено). Нових 🔴 немає.

## section: slack-sweep
_updated: 2026-10-30T08:01:53+00:00_

searched: 2026-10-30T08:05:00Z
queries: "ISTL-7895" · "warm transfer" · from:Vladyslav on:2026-10-29
results: 18 raw hits (4 за ключем, 7 за назвою, 7 від Владислава)
threads: 0 розкритих
### Згадки (нові → старі)
- 2026-10-29 20:51 · DM: Ilya ↔ Vladyslav Khoroshykh · **Vladyslav Khoroshykh**: відповів на 4 питання — додав в агента `answered_name` і `address_confirmed` (true/false, невідомо → ключа нема, «ваш fallback Unknown підходить»); `callback_time_text` без часу → `""` або ключа нема, умови «лише при callback_requested» нема; повний enum `seller_contact`: `live_seller, other_person, voicemail, unknown` — `no_answer` у ньому НЕМА; summary — у `call.call_analysis.call_summary`, окремо від custom data
- 2026-10-29 14:34 · DM: Ilya ↔ Vladyslav Khoroshykh · **Vladyslav Khoroshykh**: «это не надо показывать юзеру по идее other_buyers_called_last_30_days», «это для нас стата» — лягло в амендмент «Magic question лише адміну»
- 2026-10-29 14:47 · DM: Ilya ↔ Sergey Maystrenko · **Ilya Bielov**: питає Сергія, чи показувати Magic Question покупцю, зі скріном блоку «What the call returned»
- 2026-10-29 13:39 · DM: Ilya ↔ Oleksii Tupota · **Oleksii Tupota**: контракт `GET auto-connect/admin/warm-transfer/order/:orderId` (buyer_hours + attempts з events), нова причина пропуску `outside_calling_window`, opt-out до дзвінка → `seller_opt_out`
- 2026-10-29 11:26 · DM: Ilya ↔ Sergey / Oleksii · **Ilya Bielov**: питання про один номер програми замість списку (ISTL-7896)
- 2026-10-28 · DM: Ilya ↔ Sergey Maystrenko · **Sergey Maystrenko**: окрема вкладка Warm transfer, settings лише Price, provider toggle (рішення вже в state.md)
### Деплої (#alerts-product-dev)
Деплоїв за ISTL-7895 немає — BE на dev ще не виїхав.

## section: summary
_updated: 2026-10-29T06:28:19+00:00_

→ Епік-обгортка над 7 дітьми; реальні AC живуть у 7896/7900; з'явилися BE PR #114/#958 і артефакт контракту, FE-гілка ще порожня.

## section: description
_updated: 2026-10-29T06:28:19+00:00_

→ Опис переписано 25–26.10 під рішення D1–D8; таблиця outcome → money актуальна, 7902 поза v1, але FE-призначений на Ilya.

## section: custom-fields
_updated: 2026-10-29T06:28:19+00:00_

→ Кастомні поля порожні (лише SP 13); AC шукати в дочірніх тікетах, не тут.

## section: comments
_updated: 2026-10-29T06:28:19+00:00_

→ Рішення D1–D8 від 26.10 перемагають 'pending'-нотатки; Ivan досі має підтвердити комісію для declined/opt-out/refund/affiliate.

## section: dev-panel
_updated: 2026-10-29T06:28:19+00:00_

→ Два BE PR (#114 monorepo, #958 BE) відкриті з 28.10; FE-PR немає, гілка порожня — інтеграція можлива лише після звірки контракту.

## section: changelog
_updated: 2026-10-29T06:28:19+00:00_

→ Вісім редагувань опису за два дні (25–26.10) — вимоги ще рухалися; не покладатися на старі нотатки.

## section: attachments
_updated: 2026-10-27T06:47:17+00:00_

→ Схема покриває весь потік; неясно, чи списується fee, коли покупець не відповів («Client didn't answer — cancelled» стоїть у success).

Схема англійською, лише бекенд-логіка (webhook Retell, списання fee, аналіз дзвінка на ліді), UI-станів немає.
Гілка «Seller agreed? No» зливається з гілкою 3 спроб без позначки.

## section: git
_updated: 2026-10-30T08:02:09+00:00_

→ гілку продовжуємо: усе в одному локальному коміті 816372dd7 (+e2e 35b1688), нічого не запушено, PR немає — дрібний фікс ляже поверх перед push.

BE-гілки епіку відкриті як PR #114 (monorepo) і #958 (ispeedtolead-be); на dev ще не деплоїлись.

## section: slack
_updated: 2026-10-30T08:02:09+00:00_

→ Владислав (20:51) закрив 4 питання по полях агента; розходиться з FE лише enum seller_contact: voicemail і unknown, а no_answer не існує.

- answered_name, address_confirmed уже в агенті; відсутній ключ = невідомо → FE і так показує Unknown.
- callback_time_text: "" або ключа нема — FE трактує порожнє як Unknown, ок.
- summary: BE бере call_analysis.call_summary окремо від custom data — так і реалізовано в PR #114.
- Magic question лише адміну — уже амендмент r2 за його ж словами 14:34.

## section: overall
_updated: 2026-10-30T08:02:50+00:00_

→ тікет готовий до push, крім одного: enum seller_contact від Владислава (voicemail, unknown; без no_answer) — малий фікс FE до /dev-push.

1. Амендмент: WARM_TRANSFER_SELLER_CONTACT і лейбли — voicemail → «Voicemail», unknown → «Unknown», no_answer прибрати; спек на мапінг.
2. Потім implement → review дельти → /dev-push ISTL-7895 --push (CI червоний на sidebar-menu — це origin/main).
Решта відповідей Владислава вже збігається з FE і BE PR #114.
