---
ticket: ISTL-7691
generated: 2026-10-12T14:02:42+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-12T13:49:36+00:00_

ISTL-7691 · Task · FE In progress (лейбл Reopen) · Dmytro Ovcharenko → Ilya Bielov
parse: FULL (first parse)
title: Implement new filter Design to other user pages
body: Перенести AutoMatch, My Tickets і QualityHub на новий дизайн фільтрів із повною збереженою функціональністю та адаптивністю. Тікет повернувся після релізу #908.
   - Статус: випущено 2026-10-09 (PR #908), 5 раундів QA-фіксів (#878→#886→#894→#902→#908); пов'язано з ISTL-7767 (#901), ISTL-7687 (видалення Rate comment), ISTL-6998 (Use ZIPs діалоги). Більшість у main через release_18.20.0; коміти 4b1804141 і 87065b1ab лише в dev.
   - Проблема: повернення від Oleksii Vasylenko 2026-10-12 — QualityHub /lead-hub відкривається клієнту без leads_create (редірект на /404 скасовує перша навігація панелі після прибраного skipUrlSync) · ?provider= не знімається з першого × і лишається в URL (provider не в urlKeys LEAD_HUB_CONFIG).
   - Варіанти фіксу: canActivate guard для lead-hub у main.routes.ts (альтернатива — не рендерити app-search-filters до підтвердження прав) · додати provider до urlKeys / виправити deepLinkAliasKeys.
   - Критерії приймання: формальних немає; вимоги — у QA-коментарях 05–12.10 (Yes/No без деталей, фільтри My Tickets в All filters, Status в All filters на desktop, URL-фільтри з ролевими обмеженнями, ?states=GA на /lead-hub).
   - Пул реквести: [#878](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/878) — перший PR, перенесення фільтрів · [#886](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/886) — QA-раунд 1 · [#894](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/894) — раунд 3 · [#902](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/902) — раунд 4 (Tags/Providers) · [#908](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/908) — раунд 5 (URL sync, Use ZIPs, Status), джерело регресії
context: none
🔴 signals: повернення 2026-10-12 (після релізу 09.10): клієнт бачить адмінський /lead-hub · повернення 2026-10-12: провайдер у QualityHub не знімається з першого ×
❓ uncertainties: 6
   1. Чи лишати Rate comment у My Tickets (прибраний у ISTL-7687, на prod немає)? (default: прибрати)
   2. Де перевіряти права QualityHub? (default: canActivate guard у main.routes.ts)
   3. Яка очікувана поведінка deep-link ?provider=? (default: як на prod — один × знімає фільтр і чистить URL)
   4. З чим звіряти UI, якщо мокапа/Figma немає, а «approved UI» лише згадано? (default: звіряти з prod і QA-скріншотами)
   5. Що вважати AC, якщо формальних немає? (default: вважати QA-коментарі AC)
   6. Чи не дублюються 4b1804141/87065b1ab після злиття main у гілку (9a11e9af7)? (default: перевірити при плануванні)
design: мокапа немає, 4 QA-скріншоти і 1 відео в коментарях
PR: #908 MERGED → dev, #902 MERGED → dev, #901 MERGED → dev (ISTL-7767), #894 MERGED → dev, #886 MERGED → dev, #878 MERGED → dev
completeness: all green
gate: NEEDED (2 🔴 повернення, відкриті невизначеності)
artifacts: work/ISTL-7691/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-12T14:02:42+00:00_

### 2026-10-12T16:48:24+03:00 — user context
Зроби фікси ці без тестів e2e. Щоб пришвидшити роботу

### 2026-10-12T16:50:49+03:00 — research gate
Права QualityHub: canActivate guard на роуті lead-hub у main.routes.ts (перевірку з конструктора прибрати). Ретро повернень пропущено — одразу workspace. Без e2e-тестів у цьому раунді.

### 2026-10-12T17:02:42+03:00 — plan gate decisions
Аліас ?provider=: загальне правило в pageOwnedUrlParams. Клієнт без leads_create з /lead-hub веде на /leads (як на prod), не на /404. RED-спеки пропускаємо: тести пише імплементер разом із фіксом.

## section: analysis
_updated: 2026-10-12T13:48:21+00:00_

### 3.1 Критичні сигнали
- 🔴 Oleksii Vasylenko, 2026-10-12 (після релізу PR #908 від 2026-10-09) — повернення: QualityHub `/lead-hub` на dev відкривається клієнту без `leads_create` (редірект на /404 скасовується першою навігацією панелі фільтрів після прибраного `[skipUrlSync]`). Регресія відносно prod, UI адміна доступний клієнту (дані не розкриваються).
- 🔴 Той самий коментар, 2026-10-12 — повернення: QualityHub `?provider=` — з першого × чип і фільтр не знімаються, `provider=…` лишається в URL (provider не в `urlKeys` LEAD_HUB_CONFIG).
- 🟡 Коментарі 05–08.10 (раунди QA 1–5) закриті PR #886/#894/#902/#908 — до релізу, це не повернення. Але пункти 8.10 не всі явно підтверджені: Rate comment на My Tickets (видалений у ISTL-7687, повернутий тут), `?states=GA` на /lead-hub — у #908 про них у заголовку не сказано.
- Лейбл `Reopen`, статус `FE In progress`.

### 3.2 Конфлікти скоупу
- Rate comment: ISTL-7687 (Done) навмисно його прибрав, ISTL-7691 повернув у All filters; на prod його немає. Людина має вирішити, чи лишати.
- Use ZIPs confirm-діалоги — регресія AC ISTL-6998 (Done); #908 заявляє «Use ZIPs dialogs» — перевірити, що повернуті.

### 3.3 Декларація невизначеностей
❓ Чи Rate comment має лишатися в My Tickets? — QA 2026-10-08 п.10 vs ISTL-7687. Recommendation: прибрати, як на prod.
❓ Де робити перевірку прав QualityHub — guard роуту чи в компоненті? — пропозиція QA 2026-10-12. Recommendation: `canActivate` guard у main.routes.ts.
❓ Що вважати правильною поведінкою deep-link `?provider=` — Recommendation: як на prod, один × знімає фільтр і чистить URL.
❓ Мокапа/Figma у тікеті немає (0 figma-лінків) — дизайн «approved UI» лише згадано. Recommendation: звіряти з prod/QA-скріншотами й попереднім FE-IMPACT.
❓ Немає формальних AC — вимоги лише в описі й QA-коментарях. Recommendation: вважати QA-коментарі AC.
❓ Гілка: git.md каже 3 коміти поверх main, але in_main: commits-only; main уже злито у гілку (9a11e9af7) — перевірити, що 4b1804141 і 87065b1ab не дублюються.

### 3.4 Де живе контент
Description — загальний скоуп (Automatch, My Tickets, QualityHub). Custom fields порожні (Requirements — лише заголовки). Реальні вимоги — у 4 QA-коментарях Oleksii Vasylenko; скріншоти/відео до коментарів 05–06.10 — частина вимог. Вкладення ISTL-7691-FE-IMPACT.md — наш попередній звіт.

### 3.5 Передісторія
Тікет — повторний (shipped 2026-10-09, PR #908, history r1). Початок: #878 (feat, 30.09), далі QA-раунди #886, #894, #902, #908. Пов'язано: ISTL-7767 (PR #901, sticky compact bar), ISTL-7687 (видалення Rate comment), ISTL-6998 (Use ZIPs діалоги). Більшість роботи вже в main через release_18.20.0; 4b1804141 і 87065b1ab — у dev, не в main.

## section: slack-sweep
_updated: 2026-10-12T13:48:42+00:00_

searched: 2026-10-12T16:55:00+03:00
queries: "ISTL-7691" · "filter design AutoMatch"
results: 40 (20 за ключем, 20 за назвою) + DM за 2026-10-11..12
threads: 0
### Згадки (нові → старі)
- 2026-10-12 · DM: Sergey Maystrenko ↔ Ilya · **Sergey Maystrenko**: «лий мейн туди. Мілліард конфліктів» → «тільки останню версію мейна» — просить злити свіжий main у гілку 7691
- 2026-10-12 · DM: Sergey Maystrenko ↔ Ilya · **Ilya Bielov**: «дожен був піти дизайн а потів інша задача» — порядок релізу зламався, частина 7691 пішла в прод раніше
- 2026-10-12 · DM: Oleksii Vasylenko ↔ Ilya · **Oleksii Vasylenko** (QA): «наче се ок, відправив далі»; Ilya: «частина задачі на проді вже… підлив її для фікса не срочної задачі, а вона раніше цієї залетіла»
- 2026-10-09 · DM: Dmytro Ovcharenko ↔ Ilya · **Dmytro Ovcharenko**: «Рік біля краю шкали скидає фільтр» — filters-range.utils.ts:332 (умова min <= scale.floor)
- 2026-10-09 · DM: Dmytro Ovcharenko ↔ Ilya · **Ilya Bielov**: блок saved filters в AutoMatch повернуто для перевірки AC3; Dmytro просить показати, де 7793 вимагає його розкоментувати
- 2026-10-09 · #99-technical · **Danylo Lozenko**: AutoMatch-програма з живим юзером — «усе ок» (сценарій з видаленим юзером окремо)
- 2026-10-08 · DM: Oleksii Vasylenko ↔ Ilya · **Oleksii Vasylenko**: на AutoMatch у All filters немає ні County, ні Status
- ~ 2026-10-06 · DM: Pavlo Chikalo ↔ Ilya · **Pavlo Chikalo**: категорії подій фільтрів — automatch, lead_hub, my_tickets (ISTL-7683)
- 2026-10-05 · DM: Ilya → Danylo Lozenko / Oleksii Vasylenko: «Допиши в цей тікет» · «Можеш добивати»
### Деплої (#istl-deploy)
- 2026-09-30 … 2026-10-12 · 8 постів GitHub Actions з ISTL-7691 у Tasks, останні 2026-10-12 11:26 і 14:21

## section: summary
_updated: 2026-10-12T13:48:21+00:00_

→ Реліз #908 повернувся: два нові баги QualityHub від 12.10 (доступ клієнту до /lead-hub, провайдер не знімається) — обидва від прибраного skipUrlSync.

## section: description
_updated: 2026-10-12T13:48:21+00:00_

→ Опис вузький (лише три сторінки і загальні фрази); реальні вимоги живуть у QA-коментарях, формальних AC немає.

## section: custom-fields
_updated: 2026-10-12T13:48:21+00:00_

→ Кастомні поля порожні: Requirements — лише заголовки, AC відсутні.

## section: comments
_updated: 2026-10-12T13:48:21+00:00_

→ Коментар 12.10 після релізу #908 — повернення з двома дефектами QualityHub; коментарі 05–08.10 закриті раундами #886–#908.

## section: dev-panel
_updated: 2026-10-12T13:48:21+00:00_

→ Шість PR, п'ять раундів QA-фіксів; #908 змержено 09.10 і саме він спричинив регресію /lead-hub.

## section: changelog
_updated: 2026-10-12T13:48:21+00:00_

→ 20 перепризначень assignee та 32 переходи статусу — тікет ходив між FE і QA; опис розширили до QualityHub 30.09.

## section: attachments
_updated: 2026-10-12T13:48:20+00:00_

→ Скріншоти — ранні QA-стани (раунди 10-05/06), відео не переглянуте (немає ffmpeg), а FE-IMPACT уже описує всі правки до PR #908.

Шоти №1–2: Weekend Yes/No та Rate comment у My Tickets — те, що пізніше виправлено (Rate comment прибрано 10-09).
Шот №4 — стара панель із (i)-підказкою Use ZIPs: еталон тексту.
Відео №5 про провайдерів не переглянуте: його вимогу звіряйте з текстом коментаря.

## section: git
_updated: 2026-10-12T13:49:31+00:00_

→ продовжуємо ту ж гілку: main злитий сьогодні (9a11e9af7), у main бракує лише 4b1804141 і 87065b1ab.

Гілка в dev (PR #908 змержено 2026-10-09), більшість роботи в main через release_18.20.0. Обидва повернення спричинені #908 (87065b1ab — URL sync), тож фікс лягає новими комітами поверх нього; після фіксу — повторний /dev-merge у dev.

## section: slack
_updated: 2026-10-12T13:49:27+00:00_

→ Sergey попросив злити свіжий main (зроблено); QA Oleksii 12.10 «наче се ок» по решті — відкриті лише два повернення з Jira про QualityHub.

Частина 7691 потрапила в прод раніше разом з іншою задачею — звідси конфлікти з main. Хіт Dmytro про «рік біля краю шкали скидає фільтр» (filters-range.utils.ts:332) — про Year built, ймовірно інший тікет, не в скоупі.

## section: overall
_updated: 2026-10-12T13:49:27+00:00_

→ два вузькі фікси QualityHub після #908: guard прав на /lead-hub і зняття ?provider= з першого × — без e2e-тестів, на прохання користувача.

1. Права: canActivate на роуті lead-hub у main.routes.ts замість перевірки в конструкторі — панель фільтрів більше не перебиває редірект.
2. provider: deep-link аліас provider→providers має споживатися при гідратації і не переноситися як page-owned параметр.
Решта невизначеностей (Rate comment, AC з QA-коментарів) закрита попередніми раундами; наступний крок — /dev-workspace на тій же гілці.
