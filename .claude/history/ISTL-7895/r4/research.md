---
ticket: ISTL-7895
generated: 2026-11-04T07:38:55+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-11-04T07:30:58+00:00_

ISTL-7895 · Epic · QA · Sergey Maystrenko → Karmanov.artem0102
parse: FULL (first parse)
title: Warm transfer v1: AI-дзвінок продавцю після AutoMatch-продажу та з'єднання з покупцем
body: Епік змерджений у dev (FE #973/#977/#978), зараз повернення 04.11 поверх гілки feature/ISTL-7895-warm-transfer-v1-ai-calls.
   - Статус: у QA · FE PR #973 → #977 (QA-фікс годин і збереження програми) → #978 (телефон власника, години покупця), усі MERGED у dev, гілка не в main · BE: monolith #958/#968/#969, monorepo #114/#119/#120 · передісторія: ранжування за ISTL-7831 (Done), контракт Retell AI-2445, follow-up ISTL-7939.
   - Критерії приймання: у самому епіку AC-поля немає; вимоги живуть у дочірніх ISTL-7896/7900 (AC 22/23 про глобальне вікно застарілі за коментарем 01.11).
   - Проблема: (1) BE-контракт 3.11 прибрав з order.warm_transfer поля checked_at, callr_number, from_number; номери тепер в IWarmTransferAdminDetails (GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId: callr_number string, from_number string|null), до старту дзвінка 404 → показати наявний порожній стан рядка номерів · (2) подвійний скрол у вікні автометчу в адмінських налаштуваннях.
   - Рішення: одна ітерація в існуючій гілці 7895, без нового тікета (user-context). Решта order-полів, фільтри, earnings, resolve route без змін.
   - Коментарі: Oleksii Tupota 30.10: не про AC, відхилення від специфікації (Callr на програму, без глобального вікна) — суперечить опису · Oleksii Tupota 01.11: змінює AC 22/23 ISTL-7896 (години = AutoConnect покупця), відповіді BE-1…BE-5 · Sergey 26.10: підтверджує рішення D1–D8.
context: 1 note(s) honored → research.md § analysis ### 🆕 Context judgment 2026-11-04T09:40:00+02:00
🔴 signals: повернення: Artem/BE 04.11 — контракт 3.11 прибрав checked_at/callr_number/from_number з order.warm_transfer (шаблон і фікстури зламані) · повернення: Мейс 04.11 — подвійний скрол у вікні автометчу в адмінці · AC 22/23 в ISTL-7896 застарілі (коментар 01.11, 3 дні тому)
❓ uncertainties: 6
   1. Чи переписані AC 22/23 в ISTL-7896 (default: брати «години = AutoConnect покупця»).
   2. Ліда поза вікном дзвінків продається без warm transfer, покупця не інформують (default: лишити як у v1).
   3. Запис дзвінків без попередження, юридичний ризик (default: не чіпати у FE, ескалювати власнику).
   4. Яке саме вікно і брейкпоінти з подвійним скролом, скріна немає (default: діалог автометчу, один скрол-контейнер).
   5. Немає мокапа/Figma (default: лишити наявний вигляд).
   6. Поведінка при 404 admin-details до старту дзвінка (default: наявний порожній стан рядка номерів).
design: мокапа немає, 1 QA-скріншот flow-діаграми (підписи вкладень ще пишуться — 2 файли)
PR: FE #978 MERGED → dev, #977 MERGED → dev, #973 MERGED → dev · BE #969/#968/#958 MERGED → dev · monorepo #120/#119/#114 MERGED → dev
completeness: all green
gate: NEEDED (є 🔴 сигнали, відкриті невизначеності, застарілі AC 22/23)
artifacts: work/ISTL-7895/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-04T07:38:55+00:00_

### 2026-11-04T09:29:45+02:00 — user context
Повернення 04.11, гілка feature/ISTL-7895-warm-transfer-v1-ai-calls (BE на dev, Artem: не критично). Дві правки: (1) контракт 3 Nov — з order.warm_transfer прибрано checked_at, callr_number, from_number: прибрати з IOrderWarmTransfer (warm-transfer.model.ts) і з фікстур order-edit.component.spec.ts, warm-transfer-admin-details.component.spec.ts, warm-transfer-result spec; номери тепер у IWarmTransferAdminDetails (GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId: callr_number string, from_number string|null) — warm-transfer-admin-details.component.html читає details.callr_number / details.from_number замість wt.*; до старту дзвінка ендпоінт віддає 404 — показати наявний порожній стан рядка номерів. Решта order (outcome, reason, fee, total, paid_from, call, sms_*, settled_at, resolved_*), фільтри, earnings, resolve route — без змін. (2) Мейс (через Artem у Slack 04.11): подвійний скрол у вікні автометчу в адмінці (адмінські налаштування) — прибрати. Без нового тікета, один раунд у гілці 7895.

### 2026-11-04T09:38:55+02:00 — retro-3
Регресійний QA-кейс (R5, подвійний скрол): /auto-match → Settings → діалог «Admin settings» при 1280×720, 1440×900 і 390×844, warm transfer увімкнено з рядками помилок. Через eval лише один із .mat-mdc-dialog-surface і .automatch-admin-settings-dialog__content має scrollHeight > clientHeight + 1; кнопка Save досяжна, × видно. Скріншот це не доводить.
Напрям фіксу: прибрати один зі скрол-контейнерів — max-height/overflow-y з __content (automatch-admin-settings-dialog.component.scss:33) або padding/обмеження панелі (auto-match-list.component.ts:307 maxHeight 90vh, stl-material-dialog.scss:23).

## section: analysis
_updated: 2026-11-04T07:30:26+00:00_

### 3.1 Критичні сигнали
- 🔴 Повернення 04.11 (після релізу 01.11, PR #978): BE-контракт від 3 листопада прибрав з `order.warm_transfer` поля `checked_at`, `callr_number`, `from_number` (user-context, Artem: не критично, BE на dev). Номери тепер у `IWarmTransferAdminDetails`; до старту дзвінка ендпоінт віддає 404.
- 🔴 Повернення 04.11: подвійний скрол у вікні автометчу в адмінських налаштуваннях (Мейс через Artem, Slack).
- 🔴 Коментар Oleksii Tupota 01.11 (3 дні тому): AC 22/23 в ISTL-7896 ще описують глобальне вікно дзвінків, хоча 01.11 домовились, що години = AutoConnect-години покупця — «QA will keep failing them». Лейбл `requirements_changed`.
- 🟡 Коментар 30.10: запис дзвінків без озвученого попередження — юридичний ризик у штатах із двосторонньою згодою; відкрито, без відповіді.
- Slack-sweep і `Прод-помилки`: немає.

### 3.2 Конфлікти скоупу
- Опис епіка (глобальні години, Callr-номер на замовлення, автотаймаут) розходиться з фактичною реалізацією за коментарем 30.10 «deliberate deviations»: номер Callr на програму, без глобального вікна, години покупця звужують вікно, `needs_review` через 60 хв замість таймера. Людина має вирішити, чи оновлювати опис.
- Правка 04.11 (прибрати поля з моделі) не суперечить опису, але опис епіка тепер також застарів щодо місця, де лежать номери.

### 3.3 Декларація невизначеностей
❓ Чи переписані AC 22/23 в ISTL-7896 — (коментар 01.11) Recommendation: не покладатися на них, брати «години = AutoConnect покупця».
❓ Ліда, опублікована поза вікном дзвінків, продається без warm transfer, покупця не інформують — (відкрите питання Artem 01.11) Recommendation: лишити як у v1, слід лише `skipped / outside_calling_window`.
❓ Запис без попередження «This call is being recorded» — (коментар 30.10, рішення 29.10) Recommendation: не чіпати у FE, ескалювати власнику продукту.
❓ Подвійний скрол: у якому саме вікні і на яких брейкпоінтах — (user-context без скріна; «вікно автометчу в адмінських налаштуваннях») Recommendation: перевірити діалог налаштувань автометчу на десктопі й мобільному, лишити один скрол-контейнер.
❓ Немає мокапа/Figma — (UI-тікет без дизайн-лінків) Recommendation: орієнтуватися на наявний вигляд і пояснення 3.3 вище.
❓ Поведінка при 404 admin-details до старту дзвінка — (user-context) Recommendation: показати наявний порожній стан рядка номерів, без помилки.

### 3.4 Де живе контент
Поле `Description` повне; кастомних AC немає (лише оцінка). Реальні вимоги — у дочірніх тікетах ISTL-7896/7900 (не читаються тут) і в коментарях 30.10 та 01.11; вимоги повернення 04.11 — лише в user-context. Скріншот flow-діаграми `istl-7895-flow.png` — рядок з опису.

### 3.5 Передісторія
Фіча йде від епіка зустрічі 24.10 (Sembly) і Retell-контракту AI-2445; ранжування за ISTL-7831 (Done). Раунди: PR #973 (v1), #977 (QA-фікс годин і збереження програми), #978 (розкриття телефону власника, години покупця). Зараз повернення поверх гілки `feature/ISTL-7895-warm-transfer-v1-ai-calls` (19 комітів, останній 18ee1c083 від 01.11, гілка в dev, не в main). BE: monolith #958/#968/#969, monorepo #114/#119/#120. Пов'язане: ISTL-7939 (To Do, окремий follow-up).

### 🆕 Context judgment 2026-11-04T09:40:00+02:00
Нотатка 04.11: «Повернення 04.11 … прибрати checked_at, callr_number, from_number з IOrderWarmTransfer … номери тепер у IWarmTransferAdminDetails … 404 до старту дзвінка … подвійний скрол у вікні автометчу … один раунд у гілці 7895». Висновок: це повернення (дефект після релізу 01.11, не новий скоуп), іде в існуючу гілку, без нового тікета. Перелік змін у моделі, фікстурах трьох spec-файлів і шаблоні admin-details я не перевіряв по коду (read-only шар) — це для плану. Решта order-полів, фільтри, earnings, resolve route — без змін, за нотаткою. Пастки нема: запитів поза work/ нема.

## section: slack-sweep
_updated: 2026-11-04T07:30:11+00:00_

searched: 2026-11-04T09:35:00+02:00
queries: "ISTL-7895" · "warm transfer" (після 01.11)
results: 22 (20 за ключем, 2 за назвою — обидва деплої)
threads: 0
### Згадки (нові → старі)
- 2026-11-04 · DM: Ilya ↔ Karmanov Artem (вставлено людиною) · **Karmanov Artem**: зміни контракту FE «не критично»; Мейс каже про «двойний скролл» в автометч-вікні адмінських налаштувань — «тре буде прибрать»; Ilya: «+»
- 2026-11-03 · контракт від BE (вставлено людиною): з order.warm_transfer прибрано checked_at / callr_number / from_number; номери — в GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId; BE на dev
- 2026-11-01 · DM: Ilya ↔ Oleksii Tupota · **Ilya Bielov**: фікси зроблені, імпакт-файл оновлено, «глянь коменти Артема» в ISTL-7896
- 2026-10-30 · #99-technical · **Ilya Bielov**: «Можна брати на тест» ISTL-7895, імпакт-файл у тікеті
- 2026-10-30 · DM: Ilya ↔ Sergey Maystrenko · **Ilya Bielov**: шле лінк на ISTL-7895 — «це теж зроблено»
### Деплої (#istl-deploy)
- 2026-11-03 · два деплої з ISTL-7895 у Tasks (Github Actions) — ймовірно BE-зміна контракту 3 Nov
- 2026-11-01…02 · 8 деплоїв з ISTL-7895 (r2/r3 FE + BE)

## section: summary
_updated: 2026-11-04T07:30:26+00:00_

→ Епік уже в QA і змерджений у dev; 04.11 — повернення: BE прибрав 3 поля з order.warm_transfer + подвійний скрол в адмінці.

Опис епіка розходиться з реалізацією (коментар 30.10). Довіряти коментарям, а не опису.

## section: description
_updated: 2026-11-04T07:30:26+00:00_

→ Опис — рамка епіка; Callr на замовлення, глобальне вікно, автотаймаут уже не відповідають коду (комент. 30.10).

## section: custom-fields
_updated: 2026-11-04T07:30:26+00:00_

→ Кастомних AC немає, лише оцінка 13 SP; вимоги живуть у дочірніх ISTL-7896/7900.

## section: comments
_updated: 2026-11-04T07:30:26+00:00_

→ Найважливіші: 30.10 відхилення від специфікації і 01.11 відповіді BE-1…BE-5; AC 22/23 в ISTL-7896 ще застарілі.

## section: dev-panel
_updated: 2026-11-04T07:30:26+00:00_

→ Три FE PR (#973/#977/#978) змерджені в dev, BE #958/#968/#969 і monorepo #114/#119/#120 теж; свіжий контракт 3.11 тут не видно.

## section: changelog
_updated: 2026-11-04T07:30:26+00:00_

→ Опис правили 9 разів до 30.10, статус переходив 6 разів без reopen; зміни контракту 3.11 у Jira немає.

## section: attachments
_updated: 2026-11-04T07:30:15+00:00_

→ Схема покриває лише щасливий шлях і виходи success/failed; стани needs_review і 12 причин skip з FE-IMPACT на ній відсутні.

Схема: умова «lead price < total» і top-up/card узгоджені з FE-IMPACT; calling hours на схемі — лише «window open», без уточнення, що це AutoConnect-години покупця (рішення 2026-11-01).
FE-IMPACT.md — наш власний звіт (PR #978), не вимога; джерелом істини не є.

## section: git
_updated: 2026-11-04T07:30:16+00:00_

→ Продовжуємо feature/ISTL-7895-warm-transfer-v1-ai-calls: вона в dev (3 PR #973/#977/#978), не в main — нові правки окремими комітами поверх.

19 комітів, гілка вже змержена в dev тричі; новий раунд r4 — PR → dev з тієї ж гілки.

## section: slack
_updated: 2026-11-04T07:30:16+00:00_

→ Поза Jira: BE змінив контракт 3 Nov (номери переїхали в admin details), Мейс просить прибрати подвійний скрол в автометч-вікні адмінки; Artem — не критично.

Подвійний скрол описано лише словами — без скріну і точного місця (вікно автометчу в адмінських налаштуваннях); план має знайти його у коді й показати людині.

## section: overall
_updated: 2026-11-04T07:30:58+00:00_

→ Раунд r4 у гілці 7895, смуга S: номери адміна з admin details (404 → порожній стан) + прибрати подвійний скрол в автометч-вікні адмінки; решта не рухається.

Невизначеності 1–3 (AC 22/23, ліди поза вікном, запис дзвінків) вирішені раніше (retro-2, гейт 7896) і не в цьому раунді; 5–6 закриває контракт BE.
Місце подвійного скролу — знайти в коді на Plan і показати на гейті (скріну від Мейс нема).
