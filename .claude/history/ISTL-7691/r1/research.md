---
ticket: ISTL-7691
generated: 2026-10-09T07:29:47+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-08T14:01:19+00:00_

ISTL-7691 · Task · FE In progress (мітка Reopen) · Dmytro Ovcharenko → Ilya Bielov
parse: FULL (first parse)
title: Implement new filter Design to other user pages
body: Потрібно перенести нові фільтри на AutoMatch, My Tickets і QualityHub та залишити старий функціонал робочим. Реальний скоуп живе в QA-коментарях, а не в описі.
   - Статус: Редизайн уже в dev (чотири PR, QA-раунди 1–4, останній 2026-10-08), але QA того ж дня залишив п'ятий коментар із 10 пунктами. Передісторія: спільна панель search-filters, ISTL-6998 (Use ZIPs з діалогами, Done), ISTL-7687 (видалив Rate comment, Done), #901 з ISTL-7767.
   - Критерії приймання: В описі п'ять загальних пунктів (новий layout, три сторінки, функціонал збережено, адаптивність). Кастомні поля порожні. QA додав: лише Yes/No без деталізації; на My Tickets усі фільтри в All filters; County за State на AutoMatch; підказка до Use ZIPs; фільтри Seller response / Chat unread / Last message from seller / Resurrected на QualityHub.
   - Проблема: У коментарі від 10-08 QA повідомив: Status відсутній в All filters на desktop AutoMatch; прибрано confirm-діалоги Use ZIPs (регресія AC ISTL-6998); State/County скидаються при вимкненні Use ZIPs; URL-параметри admin-only фільтрів обходять role-gate; `?states=GA` не працює на QualityHub; повернувся Rate comment.
   - Пул реквести: [#878](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/878) — перший PR, фільтри на спільній панелі; [#886](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/886) — QA-раунд 1, Yes/No і всі фільтри My Tickets в All filters; [#894](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/894) — QA-раунд 3, County за State і підказка Use ZIPs; [#902](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/902) — QA-раунд 4, Tags і Providers відкриваються всередині модалки.
context: none
🔴 signals: коментар 2026-10-08 (сьогодні, після #902) — п'ятий QA-раунд із 10 пунктами; регресія AC ISTL-6998 і Rate comment проти ISTL-7687
❓ uncertainties: 5
   1. Чи повертати confirm-діалоги Use ZIPs (AC ISTL-6998)? (default: повернути)
   2. Чи зберігати State/County при вимкненні Use ZIPs? (default: зберігати або показати діалог)
   3. Чи лишати Rate comment на My Tickets, який видалив ISTL-7687? (default: прибрати, як на prod)
   4. Чи вводити role-gate для admin-only фільтрів з URL (zips, disable_reason, unread, tags)? (default: той самий gate, що в модалці)
   5. Чи додавати `?states=` на QualityHub і чи узгоджувати дизайн Tags/Providers з дизайнером? (default: аліас так, дизайнер так)
design: мокапа Figma немає (0 лінків), 5 QA-скріншотів + 1 відео (без кадрів, ffmpeg відсутній)
PR: #902 MERGED → dev, #901 MERGED → dev (ISTL-7767), #894 MERGED → dev, #886 MERGED → dev, #878 MERGED → dev
completeness: all green
gate: NEEDED (≥1 🔴 сигнал, 5 відкритих невизначеностей, конфлікт скоупу Rate comment)
artifacts: work/ISTL-7691/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-08T14:34:34+00:00_

### 2026-10-08T17:04:49+03:00 — research gate decisions
- Use ZIPs: повернути confirm-діалоги (AC ISTL-6998)
- Rate comment: прибрати з My Tickets, як на prod (ISTL-7687)
- Role-gate: admin-only URL-параметри (zips, disable_reason, unread, tags) — той самий gate, що в модалці
- За замовчуванням (не заперечено): State/County лишаються після вимкнення Use ZIPs; ?states= на QualityHub — аліас; дизайн Tags/Providers — узгодити з дизайнером

### 2026-10-08T17:06:09+03:00 — user context
Мені здається, що роботу з url треба гарно перетестити і пофіксити, щоб все працювало правильно і без багів, а не створювати костилі, щоб обійти щось
→ наслідок: замовчування «?states= на QualityHub як аліас» скасовано; на Plan — повний аудит синхронізації фільтрів з URL (читання/запис, role-gate, усі три сторінки) і виправлення в корені, з unit + verify-покриттям.

### 2026-10-08T17:31:46+03:00 — plan (main loop)
Діалог Use ZIPs: показується лише коли є що втратити (hasOpposite, як на main); on-текст переписано — State/County тепер зберігаються, тож «will be cleared» стало б неправдою. Off-текст дослівно з main.

### 2026-10-08T17:34:34+03:00 — plan gate decisions
- URL: запис фільтрів в URL увімкнено на AutoMatch, My Tickets, QualityHub (allow-list urlKeys на сторінку)
- Механізм: підписка на route.queryParams з перевіркою ідентичності (не popstate)
- Діалог Use ZIPs: лише коли є що втратити (hasOpposite); on-текст «…will be kept and come back when you switch to States.», off-текст дослівно з main
- Канонічний ключ state, аліас states прибрано

## section: analysis
_updated: 2026-10-08T14:00:30+00:00_

### 3.1 Критичні сигнали
🔴 Коментар Oleksii Vasylenko від 2026-10-08 (сьогодні) — новий, п'ятий QA-раунд із 10 пунктами, написаний уже після мерджу #902. Тікет у `FE In progress` з міткою `Reopen`. Серед пунктів: регресія AC ISTL-6998 (прибрано confirm-діалог «Switch to ZIP codes?» / «Switch back to States?» при Use ZIPs), втрата вибраних State/County без попередження, admin-only фільтри застосовуються клієнту через URL, `?states=GA` не працює на QualityHub, на My Tickets повернувся Rate comment, який навмисно видалили в ISTL-7687.
🟠 Status відсутній в All filters на desktop для AutoMatch (`@if (isMobile())`) — поведінка розходиться з My Tickets.
🟡 Коментарі 10-05 і 10-06 закриті PR #886, #894, #902 (за назвами PR); пункти 10-06 про відсутні меню QualityHub (Seller response, Chat unread, Last message from seller, Resurrected) у назвах PR не згадані — перевірити.

### 3.2 Конфлікти скоупу
Rate comment: ISTL-7687 (Done) видалив фільтр разом із колонкою рейтингу, а в ISTL-7691 його знову додали в All filters. Людина має вирішити: прибрати (як на prod) чи лишити.
Коментар 10-06 просить «відсутнє меню Seller response / Chat unread / Resurrected» на QualityHub, а опис тікета не містить переліку фільтрів — скоуп визначається лише коментарями QA.
Опис каже «на обох сторінках», але скоуп уже три сторінки (AutoMatch, My Tickets, QualityHub).

### 3.3 Декларація невизначеностей
❓ Чи повертати confirm-діалоги для Use ZIPs (AC ISTL-6998) — (пункт 2 від 10-08 називає це регресією). Recommendation: повернути діалоги, бо це вже затверджений AC.
❓ Чи зберігати State/County при вимкненні Use ZIPs — (пункт 3). Recommendation: зберігати, або показувати діалог, що вже покриває пункт 2.
❓ Чи лишати Rate comment на My Tickets — (пункт 10, конфлікт з ISTL-7687). Recommendation: прибрати, як на prod.
❓ Яка політика ролей для фільтрів з URL — (пункти 4, 8: «Обмеження за роллю працює тільки в модалці»). Recommendation: застосовувати той самий role-gate при читанні URL.
❓ Чи потрібна підтримка `?states=` на QualityHub — (пункт 9). Recommendation: додати аліас, як на AutoMatch.
❓ Дизайн випадаючих списків Tags/Providers — (коментар 10-06 просить узгодити з дизайнером; #902 відкриває їх усередині модалки). Recommendation: підтвердити з дизайнером. Мокапів Figma в тікеті немає (0 лінків).
Ролі/дозволи для admin-only фільтрів прямо не описані в тікеті.

### 3.4 Де живе контент
Опис порожній за AC: скоуп — п'ять загальних пунктів. Кастомні поля (Requirements) — лише теги Business/Stakeholder/Solution, без тексту. Реальні вимоги живуть у трьох QA-коментарях (10-05, 10-06, 10-08), скріншотах до них і відео 10-06 (кадрів немає, ffmpeg відсутній). Це підсумковий документ ISTL-7691-FE-IMPACT.md прикріплено напряму.

### 3.5 Передісторія
Попередні PR: #878 (перенесення фільтрів на спільну панель), #886, #894, #902 (QA-раунди 1–4); #901 — з ISTL-7767 (фільтр-картка під compact bar). Спільна панель search-filters уже існує (Lead Hub). Пов'язано: ISTL-6998 (Use ZIPs з діалогами, Done), ISTL-7687 (видалення Rate comment, Done). Гілка feature/ISTL-7691-implement-new-filter-design-other уже в dev, не в main.

## section: slack-sweep
_updated: 2026-10-08T14:00:33+00:00_

searched: 2026-10-08T17:03:00+03:00
queries: "ISTL-7691" · "filter design pages"
results: 40 (20 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-08 · DM: Ilya Bielov ↔ Oleksii Vasylenko · **Ilya Bielov**: шле лінк на ISTL-7691 після PR #902 (QA-раунд 4)
- 2026-10-05 · DM: Ilya Bielov ↔ Oleksii Vasylenko · **Ilya Bielov**: «Привіт. Можеш добивати ISTL-7691» — передав на дотестування
- 2026-10-05 · DM: Ilya Bielov ↔ Danylo Lozenko · **Ilya Bielov**: «Допиши в цей тікет» — просить QA дописати зауваження в Jira
- ~ 2026-09-30 · DM: Ilya Bielov ↔ Sergey Maystrenko · **Ilya Bielov**: «по цій задачці» — контекст не видно, у день PR #878
- ~ 2026-09-28 · #istl-fe · **Dmytro Ovcharenko**: «@Ilya — тобі» — схоже, призначення тікета
### Деплої (#istl-deploy)
- 2026-10-08 · DEV · frontend `dev-v1779` · Ilya Bielov — ISTL-7767 підтягнув shared filter panel з ISTL-7691
- 2026-10-08 · DEV · frontend `dev-v1777` · Ilya Bielov — ISTL-7691: Tags і Providers відкриваються всередині модалки All filters
- 2026-10-07 · 2026-10-05 · 2026-09-30 · DEV · frontend — попередні мержі гілки ISTL-7691 (PR #894, #886, #878)

## section: summary
_updated: 2026-10-08T14:00:30+00:00_

→ Редизайн фільтрів уже в dev, але QA 2026-10-08 відкрив п'ятий раунд: 10 пунктів, серед них регресія ISTL-6998 і повернутий Rate comment (ISTL-7687).

## section: description
_updated: 2026-10-08T14:00:30+00:00_

→ Опис — п'ять загальних пунктів без AC; реальний скоуп живе в QA-коментарях, тож «готово» тут визначає QA, а не опис.

## section: custom-fields
_updated: 2026-10-08T14:00:30+00:00_

→ Requirements — лише теги без тексту; кастомні поля нічого не додають.

## section: comments
_updated: 2026-10-08T14:00:30+00:00_

→ Коментар 10-08 новіший за останній PR #902: більшість із 10 пунктів ще відкриті, це активний 🔴-сигнал.

## section: dev-panel
_updated: 2026-10-08T14:00:30+00:00_

→ Чотири змерджені PR (#878, #886, #894, #902) і жодного відкритого: п'ятий раунд піде новими комітами на ту саму гілку.

## section: changelog
_updated: 2026-10-08T14:00:30+00:00_

→ Опис редагувався двічі (10-09-28 і 09-30, додано QualityHub); 17 переназначень — тікет довго ходить між FE і QA.

## section: attachments
_updated: 2026-10-08T14:00:36+00:00_

→ Скріни — QA-вимоги 05–06.10 (Weekend Yes/No, фільтри My Tickets, County, підказка Use ZIPs); FE-IMPACT каже, що все закрито в PR #886–#902.

Відео №5 (список Tags/Providers поверх модалки) не переглядалось: ffmpeg відсутній, зміст взято лише з коментаря.
Скріни №1–2 показують стан до виправлень, №4 — старий вигляд підказки, який треба було повернути.

## section: git
_updated: 2026-10-09T07:29:38+00:00_

→ продовжуємо **feature/ISTL-7691-implement-new-filter-design-other**: 4 раунди вже в dev (#878→#902), раунд 5 — 23 файли в worktree, ще не закомічені

На origin після 4b1804141 (2026-10-08) нічого нового, у main гілки немає — фікс лягає комітом на ту саму гілку. Локально: zips-mode-confirm-dialog перенесено в модуль search-filters, store/utils/filters-more змінені, implement gate затверджено 2026-10-08T18:06, verify перервано на раунді 1. ISTL-7767 (#901) змержив ту ж shared panel — при мержі в dev перевірити конфлікт.

## section: slack
_updated: 2026-10-08T14:00:43+00:00_

→ тікет у QA-циклі поза Jira: 05.10 передав Oleksii на дотестування, Danylo попросив дописати зауваження в тікет, 08.10 знову пінгнув Oleksii після #902

Рішень, яких немає в Jira, Slack не містить. ~-хіти (Sergey 30.09, Dmytro 28.09) — про цей тікет за датами, але без змісту.

## section: overall
_updated: 2026-10-09T07:29:47+00:00_

→ тікет уже на кроці 6: раунд 5 (10 пунктів QA від 08.10) спланований і реалізований, 23 файли не закомічені — продовжувати /dev-e2e, а не планувати заново

Усі 5 відкритих питань digest закриті на research gate 08.10 (діалоги Use ZIPs повернути, Rate comment прибрати, role-gate як у модалці, ?states= замінено канонічним state після твого стеру про URL без костилів). Jira з 08.10 13:59 не змінювався, Slack нового не дав. Відкрите лишається одне: verify перервано — 4 нові червоні в promoted search-filters.spec (:76, :155) та ISTL-7767-2 (:74, :108) не продіагностовано.
