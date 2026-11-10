---
ticket: ISTL-7796
generated: 2026-11-04T07:28:24+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-11-03T08:16:47+00:00_

ISTL-7796 · Task · Ready for FE · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: Прибрати мертві параметри зі збережених фільтрів лідів і припинити їх зберігати
body: FE: прибрати з вибору джерел YouTube Ads і Retargeting Leads (SMS лишити), зберігати у фільтр лише параметри без URL-сміття, виправити формат lot_size_range і [object Object] у sell_fast.
   - Статус: Ready for FE · BE PR #943 уже змерджено в dev (29.10), FE ще не почато (гілок і комітів немає) · передісторія: ISTL-7684 (попереднє прибирання джерел), ISTL-7380, ISTL-7575, ISTL-7893 (нові джерела Call Verified), ISTL-7683.
   - Критерії приймання: 1) Вибір джерел у Lead Feed, AutoMatch і subscription2 не показує YouTube Ads і Retargeting Leads, SMS лишається · 2) Збереження фільтра з невідомим ключем, знятим джерелом чи невідомим enum-значенням відхиляється або значення відкидається, є unit-тест (BE) · 3) Новий фільтр не містить ключів utm_, gl, page, sort, open_lead, amp;* · 4) Збереження розміру ділянки пише lot_size_range лише в новому форматі (0-0.25;0.25-0.5;…) · 5) Після міграції на проді не лишається знятих джерел, «;» у source/county_slugs, видалених ключів, «house»-цілі, [object Object], старого lot_size_range (BE) · 6) Фільтри лише зі знятими джерелами зберігають решту запиту з вимкненими сповіщеннями, порожні видаляються, у логу скрипта вони перелічені (BE) · 7) SMS не зачеплено в жодному фільтрі · 8) Старий query builder знаходить owned_years=50+ і square=5000+, є unit-тест (BE).
   - Пул реквести: [#943](https://github.com/iSpeedToLead/ispeedtolead-be/pull/943) — BE, перший PR: валідація query збережених фільтрів, зняття мертвих джерел, MERGED у dev.
   - Коментарі: коментарів немає.
context: none
🔴 signals: —
❓ uncertainties: 6
   1. Чи лишати 2-story у типах нерухомості (2 027 фільтрів, 0 лідів за 90 днів) (default: не чіпати без рішення продукту, спитати людину)
   2. Чи прибирати YouTube Ads з categories.ressurected_sources на BE, «confirm with product first» (default: це BE, у FE не робити)
   3. Міграцію на проді не підтверджено, PR #943 лише в dev (default: FE робити незалежно, прод не верифікувати з FE)
   4. Requirements порожнє і мокапа немає (default: мокап не потрібен, UI лише прибирає пункти зі списків)
   5. Де FE пише lot_size_range у форматі 1,5;5,inf і [object Object] у sell_fast, місце не вказано (default: знайти в коді, якщо не відтворюється, зафіксувати в плані)
   6. «Mobile development: Yes» — чи є мобільний клієнт у скоупі (default: скоуп лише ispeedtolead-fe)
design: мокапа немає, 0 вкладень, figma-лінків немає
PR: #943 MERGED → dev (BE)
completeness: all green
gate: NEEDED (6 відкритих невизначеностей)
artifacts: work/ISTL-7796/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-03T08:48:10+00:00_

### 2026-11-03T10:23:07+02:00 — research gate
Скоуп — лише веб (ispeedtolead-fe). Мобільний клієнт перевіряє Yevhen Chernyshov (коментар у Jira 37691), у плані не робимо.
2-story: продуктове питання до Sergey, відповіді ще нема — у плані тримати як відкрите питання; дефолт — не чіпати.

### 2026-11-03T10:34:46+02:00 — plan gate
URL-сміття: чистимо лише збереження фільтра (як у тікеті); вхід з адреси (hydrateUrlFilters, чипи, запит /leads) не чіпаємо.
2-story: питання надіслано Sergey у DM 03.11, до відповіді — не чіпати.

### 2026-11-03T10:44:32+02:00 — 2-story, факт
BE (origin/dev, з ISTL-6605 від 2026-01-29): LeadHelper.convertMultifamilyType перетворює будь-який тип із «story» на «Single family» при прийомі ліда (utils/leadUtils.js:1835, 1884). Нові ліди з 2-story неможливі.
Sergey спитав «а ми збираємо такі параметри з провайдерів?» — відповіли «ні», запропонували прибрати повністю; чекаємо його ок.

### 2026-11-03T10:46:46+02:00 — 2-story вирішено
Sergey (Slack DM, 03.11 10:45): «прибирайте». FE прибирає 2-story з вибору типу в Lead Feed (leads.service.ts). Deal Marketplace і мапа підписів lead-params-ab — без змін.

### 2026-11-03T10:48:10+02:00 — FE-Impact
У FE-Impact обов'язково: BE-запит прибрати 2-story з 2 027 збережених фільтрів (cleanup-скрипт #943) і з enum multifamily у utils/leadParams.js. Ilya передасть на бекенд сам після завершення.

## section: analysis
_updated: 2026-11-03T08:16:19+00:00_

### 3.1 Критичні сигнали
Немає: коментарів нуль, reopen нуль, у зв'язаних тікетах блокерів немає.

### 3.2 Конфлікти скоупу
Немає прямих конфліктів. Зауваження: сабтаск ISTL-7684 (Done) уже прибирав неактивні джерела зі збережених фільтрів, а ISTL-7796 знову просить прибрати YouTube Ads і Retargeting Leads у FE. Перед правкою треба перевірити, що саме з sources.ts ще лишилося. ISTL-7893 (Done) додав нові джерела Call Verified SMS/Facebook/Google, і їх не можна зачепити, як і SMS (AC7).

### 3.3 Декларація невизначеностей
❓ Чи лишати 2-story у списку типів нерухомості — «Check whether 2-story should stay» (2 027 фільтрів, жодного ліда за 90 днів). Recommendation: не чіпати без рішення продукту, винести питання людині.
❓ Чи прибирати YouTube Ads з categories.ressurected_sources на BE — «confirm with product first». Recommendation: це BE-частина, у FE не робити.
❓ BE PR #943 змерджено лише в dev (оновлено 2026-10-29). Чи запущено міграцію на проді (AC5, AC6)? Recommendation: FE-частину робити незалежно, прод-міграцію не верифікувати з FE.
❓ Поле Requirements порожнє (лише заголовки шаблона), мокапа немає. Recommendation: UI-змін по суті немає (прибрати пункти зі списків), мокап не потрібен.
❓ Де саме FE зберігає lot_size_range у форматі 1,5;5,inf і [object Object] у sell_fast — місце не вказано. Recommendation: знайти в коді; якщо відтворити не вдається, зафіксувати це в плані.
❓ Позначка «Mobile development: Yes» — незрозуміло, чи є мобільний клієнт у скоупі. Recommendation: уточнити, FE-скоуп — лише ispeedtolead-fe.

### 3.4 Де живе контент
Усе в Description (Context, Scope, AC 1–8). Кастомні поля порожні. Скоуп FE: sources.ts, списки AutoMatch і subscription2, leads.service.ts і lead-params-ab.ts (2-story), збереження lot_size_range/sell_fast, збереження лише параметрів фільтра без URL-сміття. AC 1, 3, 4 — FE; AC 2, 5, 6, 8 — BE; AC7 — наскрізний.

### 3.5 Передісторія
ISTL-7684 (Done) — попереднє прибирання неактивних джерел (скрипт removeInvalidSourcesFromUserFilters.js). ISTL-7380 та ISTL-7575 — попередні точкові міграції. ISTL-7683 — аналітика порожніх результатів. ISTL-7893 — нові джерела. У git для FE слідів немає (гілки/коміти відсутні), BE PR #943 змерджено.

## section: slack-sweep
_updated: 2026-11-03T08:16:22+00:00_

searched: 2026-11-03T10:20:00+02:00
queries: "ISTL-7796" · "saved filters parameters"
results: 24 (4 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-27 · #be-code-review · **Github Actions**: BE-PR з ключем ISTL-7796 — оновлення в треді рев'ю (перший пост 2026-10-23); текст поста порожній у пошуку
- ~ 2026-10-27 · #99-technical · **Oleksii Vasylenko**: збережені Lead Feed-фільтри лише зі status (без state/county) + immediately → 221 лист за 3 год; «everything worked as designed»
- ~ 2026-10-27 · #99-technical · **Narine Hovhannisyan**: пропонує зробити county обов'язковим у збереженому фільтрі
- ~ 2026-10-27 · #istl-grooming · **Sergey Maystrenko**: «З фільтрів залишаємо тільки Каунті/штат і статус; Серч, All filters, Save filters скриваємо» (контекст — інша поверхня, не цей тікет)
- ~ 2026-10-13 · DM: Vladimir Timonin ↔ Ilya · **Vladimir Timonin**: ISTL-7684 (неактивні lead sources у saved filters) — потрібен фікс на фронті за коментом Артема
### Деплої (#istl-deploy)
- 2026-10-29 · деплой GitHub Actions згадує ISTL-7796 у Tasks in this deploy (сервіс/версія в пошуку не видно — пост з вкладенням)

## section: summary
_updated: 2026-11-03T08:16:19+00:00_

→ Це BE+FE-прибирання збережених фільтрів; BE PR #943 уже в dev, FE (Ilya) ще не почато — залишилися AC1, AC3, AC4.

## section: description
_updated: 2026-11-03T08:16:19+00:00_

→ Опис докладний, з прод-цифрами та 8 AC; FE-скоуп чіткий, але 2-story і місце багів lot_size/sell_fast не визначені.

## section: custom-fields
_updated: 2026-11-03T08:16:19+00:00_

→ Кастомні поля порожні (Requirements — лише шаблон); уся суть в описі, нових вимог там немає.

## section: comments
_updated: 2026-11-03T08:16:19+00:00_

→ Коментарів немає, тож жодних уточнень чи змін скоупу після опису не було.

## section: dev-panel
_updated: 2026-11-03T08:16:19+00:00_

→ Лише BE PR #943 (змерджено в dev 29.10); FE-PR немає, отже FE-частина ще не розпочата.

## section: changelog
_updated: 2026-11-03T08:16:19+00:00_

→ Нічого суттєвого: опис не редагувався, лише передача виконавця на Ilya Bielov 02.11.

## section: related
_updated: 2026-11-03T08:16:12+00:00_

→ Усі зв'язки Done, блокерів немає; міграцію треба звірити зі скриптом 7684 і не зачепити нові джерела 7893/SMS.

Мертві джерела тут — прямий хвіст 7684.

## section: related:ISTL-7683
_updated: 2026-11-03T08:16:10+00:00_

→ Пов'язаний, Done: аналітика порожніх результатів filter_applied — явно поза скоупом 7796, перетину по роботі немає.

## section: related:ISTL-7684
_updated: 2026-11-03T08:16:10+00:00_

→ Той самий клінап джерел (YouTube/Retargeting) уже Done, але ISTL-7796 знайшов 1045 фільтрів із мертвими джерелами — 7684 їх не дочистив.

Скрипт removeInvalidSourcesFromUserFilters.js чіпав лише джерела; FE-список sources.ts, схоже, не оновили (YouTube Ads досі в UI). Нова міграція має не дублювати, а доповнити його.

## section: related:ISTL-7893
_updated: 2026-11-03T08:16:10+00:00_

→ Блокер Done: нові джерела Call Verified SMS/Facebook/Google живі, тож їх не можна чистити як мертві; AC7 (SMS не чіпати) стосується й їх.

## section: git
_updated: 2026-11-04T07:28:24+00:00_

→ Гілка feature/ISTL-7796-clean-up-dead-parameters-saved продовжується: 12 незакомічених файлів у worktree (план + фікс-раунд 1), комітів і PR ще нема.

Нічого з тікета не в main і не в dev; #952 у нечітких збігах — чужий (ISTL-7893).

## section: slack
_updated: 2026-11-03T08:16:27+00:00_

→ Людей про тікет у Slack нема; лише боти: BE-PR на рев'ю (23–27.10) і деплой з ключем 29.10 — BE-частина, схоже, вже на dev.

~-хіти про збережені фільтри (Oleksii/Narine 27.10, «county обов'язковий») — суміжна тема, не рішення цього тікета.

## section: overall
_updated: 2026-11-04T07:28:24+00:00_

→ Тікет у Review: фікс-раунд 1 (2-story з BE enum) реалізовано, check PASS, але повторне рев'ю 03.11 не завершилось — далі /dev-review.

Jira і Slack з 03.11 не змінились; план затверджено 03.11, BE-запит про 2-story — у FE-Impact (рішення Ilya).
Суперечностей між людьми нема.
