---
ticket: ISTL-7708
generated: 2026-10-26T08:47:08+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-26T08:11:30+00:00_

parse: FULL (first parse)
title: Одна система іконок: єдиний спрайт, заміна mat-icon / FontAwesome / app-svg-icons, lint-правило
body: Крок 4 з 6 — замінити FontAwesome-класи на `<app-icon>` у user-facing коді разом із 3 CSS-гліфами.
   - Статус: Кроки 1–3 змержені в dev (#922 спрайт, #938 app-svg-icons, #941 mat-icon, 2026-10-26). Це запланований наступний раунд, а не повернення. Коментарів нуль, Jira «Dev test» передчасний.
   - Критерії приймання: 8) У цьому раунді закривається лише проміжна форма: `grep -rlE '\bfa[srlb]?\s+fa' src/app` без `-old` і без pages/admin дає 0. Повний AC8 (шрифт, `ls assets/fontawesome`, index.html) і AC9 — у кроці 5. · 9) Network без all.min.css і fa-solid-900.woff2 — після кроку 5. · 10) Мапа fa-* → символ комітиться як скрипт або JSON, бо крок 5 використовує її для codemod. · 11) Chunks leads-filters, comping, subscription2 стали меншими, різниця записана в тікеті.
   - Рішення: **Ilya Bielov: скоуп раунду** → Ilya Bielov: лише крок 4. Кроки 5 (адмінка, `*-old`, assets/fontawesome) і 6 (lint) — наступними раундами.
   - Пул реквести: [#941](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/941) — крок 3: mat-icon → app-icon · [#938](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/938) — крок 2: app-svg-icons видалено · [#922](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/922) — крок 1: єдиний спрайт.
context: 1 note(s) honored → research.md § analysis ### 🆕 Context judgment 2026-10-26
🔴 signals: —
❓ uncertainties: 4
   1. Чим замінити ~20% FA-іконок без аналога в Lucide? Мокапів немає. (default: малювати в стилі Lucide; шлях FA-гліфа — як символ спрайта)
   2. Чи лишається стара лід-картка `*-old` під A/B? Її FA-іконки зникнуть після кроку 5. (default: `*-old` не чіпати, FA не видаляти без рішення)
   3. AC2: спрайт на гілці 256 618 Б (≈251 КБ), на origin/dev 273 673 Б (≈267 КБ) проти 120–180 КБ — коли він закривається? (default: у кроці 6, після видалення невикористаних символів і svgo)
   4. Як уникнути конфлікту з ISTL-7707 (Code review, спільні html, ngSrc) і ISTL-7717 (Ready for FE, переписує styles.scss, тож CSS-гліфи мають піти раніше)? (default: мержити крок 4 до 7717 і ребейзити після 7707)
design: мокапа немає, є одне вкладення — документ FE-IMPACT.md (id 34206), не мокап
PR: #941 MERGED → dev · #938 MERGED → dev · #922 MERGED → dev
completeness: all green
gate: NEEDED (4 відкриті невизначеності, зокрема AC2 і доля `*-old`)
artifacts: /home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7708/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-26T08:47:08+00:00_

### 2026-10-14T11:07:27+03:00 — research gate decisions
Скоуп раунду: тільки крок 1 (спрайт icons.svg + app-icon); кроки 2–6 — наступними раундами на тій самій гілці.
Порядок: починати крок 1 зараз, не чекаючи ISTL-7705/7715; їхні файли в раунд не входять, кроки 3–5 — після їхнього мержу.

### 2026-10-14T11:27:09+03:00 — plan gate decisions
scripts/check-icons.mjs пишемо й комітимо в цьому раунді (AC4 закривається тут).
Дублі id: зберегти кожен видимий малюнок (однакові копії зливаються, відмінні — <id>-<source-stem>), без уніфікації на Lucide.
svgo — разово через npx svgo@3, package.json не чіпаємо.
e2e id під доменом LEADFEED (UI-LEADFEED-PERF-01/02, UI-LEADFEED-PAGE-01).

### 2026-10-14T12:00:14+03:00 — implement gate decisions
Лишити видалення 23 невикористаних символів понад план (AC4), включно з password-straightness-good|bad.
Лишити іконку trash у lead-checkout-order-summary-coupon (раніше порожній слот) — перевірити на Verify руками.
Тест заборони file — через componentRef.setInput + NG0303.

### 2026-10-14T12:36:19+03:00 — verify gate decisions (round 1)
Verify round 2: розширити UI-LEADFEED-PAGE-01 до решти маршрутів AC13 (профіль з notifications, lessons, properties, адмін leads/orders/settings/lead-hub/closer-program); консоль — лише помилки, що стосуються спрайта/іконок.
Порівняння малюнків за символами (247/253) прийнято як доказ «вигляд не змінився».
UI-COUPON_CLUB-FLOW-01 — env/seed (тріал-план для свіжого користувача), не регресія; лишається в e2e-known-red.txt.

### 2026-10-14T13:11:04+03:00 — review gate note
e2e-тести (UI-LEADFEED-PERF-01/02, PAGE-01 у e2e-tests/.worktrees/ISTL-7708) поки що НЕ комітити й не пушити — на /dev-push лише FE-коміт і PR; e2e лишаються локально.

### 2026-10-14T13:35:38+03:00 — ship note
PR цього раунду: reviewer — Dmytro Ovcharenko (GitHub Dmitrovich2022), додати при gh pr create (--reviewer Dmitrovich2022).

### 2026-10-20T09:52:30+03:00 — research gate
Скоуп раунду: крок 2 окремо. FontAwesome: прибрати повністю, включно з *-old карткою (крок 5). Lint-правило: warn.

### 2026-10-20T10:40:16+03:00 — plan gate decisions
lead-detail: усі 51 символ lead-* (33 + 18 premium), мапа LEAD_DETAIL_ICON. premium-welcome: видалити папку, як на dev (ISTL-7711). e2e /comping: UI-LEADFEED-PAGE-NN. AC2: норма 180 КБ лишається, перевищення — відхилення у FE-Impact до кроку 5.

### 2026-10-20T15:11:00+03:00 — research gate (раунд 3)
Скоуп раунду: крок 3 окремо — mat-icon → app-icon, прибрати link на Material Icons (AC6, AC7). FontAwesome (кроки 4–5) і lint (крок 6) — наступними раундами. FA-гліф без аналога в Lucide → його шлях як символ спрайта.

### 2026-10-20T16:01:23+03:00 — plan gate decisions (раунд 3)
SUBSCRIPTION_TYPE_ICONS: перенести 4 inline-SVG у спрайт (subscription-fpm / -coupon-club / -premium / -dealspeed), <app-icon> замість [innerHTML], check-icons перевіряє ці значення; +~5 КБ до спрайта — відхилення AC2 у FE-Impact.
Stripe-шрифт на гілці (stripe-fonts.ts:9) — ISTL-7699, dev у гілку не вливається; перевірки fonts цього раунду — лише Material Icons.

### 2026-10-26T10:08:38+02:00 — user context
Скоуп раунду: крок 4 окремо — FontAwesome з user-facing сторінок (AC8–AC10 у частині user-facing); крок 5 (адмінка, *-old, assets/fontawesome) і крок 6 (lint) — наступними раундами. Вибір у гейті /dev-close 2026-10-26.

### 2026-10-26T10:47:08+02:00 — plan gate decisions
- blockquote лапки: той самий малюнок quote-left через CSS mask без шрифту (policy, DealSpeed опис, FAQ).
- subscription-description: видалити мертве поле SubscriptionsService.description і правило styles.scss — відхід від «replace», у FE-Impact.
- AC11: відкладено до кроку 5; цей раунд лише записує цифри чанків до/після.
- Заливні FA (check-circle, eye, question-circle, clock): додати заливні символи, вигляд 1:1.
- 7 неперенесених файлів ISTL-7705 (user-name, offers, property-subscription-list, property-inquiries, hot-jar-mode, order-edit, order-notes-item) — у скоупі цього раунду.
- FA-шлях лише без Lucide-аналога: sort-amount-up → arrow-up-wide-narrow, project-diagram → workflow, certificate → award; бренди — наявні svg-source-* / facebook-f або Lucide.

## section: analysis
_updated: 2026-10-26T08:11:21+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів нуль, reopen-ів нуль. Опис і AC редагували 2026-09-28/29 (Anna Kurkotova, Dmytro Ovcharenko) — це уточнення чисел, не зміна скоупу. Slack-sweep і user-context відсутні.

### 3.2 Конфлікти скоупу
- Формально блокер: ISTL-7705 (Admin boundary, FE In progress, Andrii Malamuzh) — «Blocked by». Він переносить 9 FA-файлів і chat/users-selection; тікет велить або зачекати на 7705 (git mv погано мержиться з правками), або виключити ці файли. Рішення не прийняте — це конфлікт порядку, його має розв'язати людина.
- Спільні файли з ISTL-7707 (ngSrc), ISTL-7715 (OnPush admin), ISTL-7699 (index.html, вже змержено PR #885), ISTL-7717 (styles.scss — крок 4 має піти раніше), ISTL-7711 (premium-welcome), ISTL-7702 (facebook/sms символи). Мержити послідовно.
- Тікет об'єднує 6 окремих PR («sub-sections map 1:1 to separate PRs»), а політика OS — одна гілка на тікет. Потрібно вирішити, що є скоупом цього проходу.
- Крок 1 править ~200 шаблонів — конфліктує з активними гілками (ISTL-6970 уже Done).

### 3.3 Декларація невизначеностей
❓ Який скоуп беремо: усі 6 кроків одним тікетом чи лише крок 1 (база для решти)? — «steps map 1:1 to separate PRs, in execution order». Recommendation: крок 1 першим як окремий PR/раунд; далі за порядком.
❓ Чи чекати на ISTL-7705, чи виключити його файли? — «Blocked by ISTL-7705». Recommendation: крок 1–2 не залежать від 7705 (Step 1 «does not depend on other tickets»); кроки 3–5 — виключити файли зі списку 7705.
❓ Який канонічний малюнок для 31 дубльованого id (plus, wallet, settings, close, chevron-*)? — відкрите питання для дизайну. Recommendation: Lucide-версія, як у тікеті.
❓ Один icons.svg + ?v=hash чи ще admin-icons.svg; і звідки hash (environment.*.ts без version, або CI build hash → DevOps-зміна)? Recommendation: один файл, ?v= з версії в environment, без DevOps-змін.
❓ Чим замінити ~20% FA-іконок без аналога в Lucide? — питання до продукту/дизайну, мокапів немає. Recommendation: малювати в стилі Lucide за відсутності рішення.
❓ Чи лишається старий лід-картка (*-old) під A/B? — після видалення шрифта її іконки зникнуть (крок 5). Recommendation: крок 5 не видаляти FA, поки немає рішення.
❓ Рівень lint-правила для 85 файлів з inline svg: warn чи error з винятками? Recommendation: warn.
❓ Тікет UI-ний, але мокапа немає — іконки мають бути візуально ідентичні сьогоднішнім, окрім дублів. Recommendation: порівняння скріншотів до/після як верифікація.
Ролі/permissions: адмінські сторінки (92 файли) входять у крок 5, потрібен admin-акаунт для smoke.

### 3.4 Де живе контент
Description не порожній, але в ньому заховані посилання на тікети (вставлені як окремі абзаци — «ISTL-7711 / Ready for FE»). Реальна вимога — Description (Changes 1–6, Out of scope, Technical notes) + Acceptance criteria (14 пунктів, більшість — grep/ls-команди, перевірні механічно). Custom field Requirements містить лише заголовки-заглушки. Вкладень і Figma немає.

### 3.5 Передісторія
Частина плану «Refactor&Optimization» (ISTL-7696 baseline, 7699, 7705, 7707, 7715, 7717). ISTL-7699 (self-host fonts) змержено PR #885 (2026-10-07) — розблоковує видалення Material Icons link з index.html. ISTL-7698 і ISTL-6970 Done. git.md: слідів тікета в git немає (decision NEW, коммітів 0).

### 🆕 Delta judgment 2026-10-20
- **PR #922 змержено в dev** (2026-10-19, `d107e3889f0a`): раунд «крок 1» (єдиний icons.svg + app-icon без `file=`) закрито. Тікет у Jira лишається «FE In progress» — це правильно, бо кроки 2–6 (svg-icons, mat-icon, FA user-facing, FA admin, lint-правило) ще не зроблені.
- 🟠 **AC2 порушено свідомо:** спрайт 196 413 Б проти ліміту 184 320 Б (120–180 КБ). Причина — нові символи з dev; людина на merge-gate прийняла 196 КБ. Це не прихований дефект, але тікет формально не відповідає AC2; фіксувати в підсумку.
- Опис «edited» у дельті — це правки 2026-09-29 (уточнення чисел/AC), нового скоупу немає.
- Зв'язані: ISTL-7705 (блокує крок 3–5) вже «Ready for test on STG» — блок практично знято, файли 7705 можна брати без `git mv`-конфліктів після його мержу. ISTL-7699 → STG (fonts вже в dev, PR #885) — розблоковує видалення Material Icons link. ISTL-7707 → Code review (ngSrc, спільні файли) — стежити за конфліктами у кроці 3–4.
- Невизначеність «чекати на 7705» тепер майже знята; решта uncertainties з 3.3 для кроків 2–6 лишаються відкритими.

### 🆕 Delta judgment 2026-10-20 (раунд 3)
- **PR #938 змержено в dev (2026-10-20, `3e09f3f5e`):** крок 2 закрито — `app-svg-icons` видалено, 63 символи додано до спрайта, мертвий `premium-welcome` видалено разом. Лишаються кроки 3–6.
- 🟠 **AC2 розійшовся ще далі:** за FE-IMPACT спрайт на гілці 248 292 Б (368 символів), на dev після 7702/7740 буде ще більший; ліміт 120–180 КБ. Це знане відхилення («до кроків 3–5»), але повернення під 180 КБ тепер вимагає видалити невикористані символи й нормально прогнати svgo, а не лише чекати mat-icon/FA. Людина має підтвердити, що AC2 закривається в кроці 6, а не раніше.
- **Блокер знято:** ISTL-7705 і ISTL-7699 тепер «Ready to test on prod» — файли 7705 (chat, users-selection, 9 FA-файлів) можна брати без конфліктів `git mv`, а Material Icons `<link>` можна видаляти. Невизначеність «чекати на 7705» закрито.
- Опис змінено: додано посилання на статуси; скоуп кроків 3–6 не змінився. Нових коментарів немає.
- FE-IMPACT.md (вкладення) — звіт самого FE, не вимога. Важливе: lead-detail іконки через літеральну мапу `LEAD_DETAIL_ICON` — для кроку 4 (FA у `*-old`) не чіпати; `assets/icons/icons.svg` без хешу все ще копіюється в dist.
- Відкриті для раунду 3: рівень lint-правила (рекомендація warn); 20% FA без Lucide-аналога; доля `*-old` під A/B (крок 5 не видаляти FA без рішення); `*-old` FA-файли за умовою лишаються — AC8 це допускає (`grep -v -old`).

### 🆕 Context judgment 2026-10-26
Нотатка користувача (2026-10-26T10:08): «Скоуп раунду: крок 4 окремо — FontAwesome з user-facing сторінок (AC8–AC10 у частині user-facing); крок 5 (адмінка, *-old, assets/fontawesome) і крок 6 (lint) — наступними раундами.»
- Висновок: скоуп узгоджений з тікетом. Крок 4 у Description прямо виключає assets/fontawesome і `<link>` в index.html:84-89 (це крок 5), тож шрифт у цьому раунді лишається.
- Входить у раунд: shared/components (17 файлів), modules/properties (15), pages/leads, my-leads, решта pages, 3 CSS-гліфи (styles.scss:509-510, 1949-1950, learning.component.scss:35-40), мапа fa-* → символ як скрипт або JSON (AC10).
- Файли ISTL-7705 (user-name, setup-user-selection, base-price, user-selections-select, offers, property-subscription-list, property-inquiries, hot-jar-mode, order-edit) у кроці 4 виключені: ISTL-7705 уже Done, тож це не блокер, а межа скоупу. Перевірити, чи вони вже без FA в dev.
- AC8 у цьому раунді закривається лише проміжною формою: `grep … | grep -v -old | grep -v pages/admin → 0`. Повний AC8 (шрифт, `ls assets/fontawesome`, index.html) і AC9 — крок 5.
- 🟠 CSS-гліфи мусять піти ДО видалення шрифта (крок 5) і до ISTL-7717 (переписує styles.scss цілком, статус Ready for FE).
- 🟠 Спільні html з ISTL-7707 (Code review, ngSrc) — стежити за конфліктами.
- Невизначеності з 3.3, що стосуються цього кроку, лишаються відкритими: ~20 % FA без Lucide-аналога (рекомендація — малювати в стилі Lucide) і доля `*-old` (*-old не чіпати).
- Повернення: PR #941 (2026-10-26) — це запланований крок 3 багатокрокового тікета, не return; дефектів після нього не повідомлено (коментарів 0).
- Статус у Jira — «Dev test», хоч кроки 4–6 не зроблені: тікет формально не готовий, AC2 (спрайт 196→248 КБ проти 120–180) і AC12 досі відкриті.

### 🆕 Виправлення факту 2026-10-26
Уточнення до «🆕 Context judgment 2026-10-26» і до попередніх блоків: розмір спрайта виміряно заново. `src/assets/icons/icons.svg` на гілці — 256 618 Б (≈251 КБ), на origin/dev — 273 673 Б (≈267 КБ, з символами dev). Раніше згадані 248 КБ (248 292 Б із FE-IMPACT) і 196 КБ застаріли. Ліміт AC2 — 120–180 КБ, відхилення більше, ніж записано.

## section: slack-sweep
_updated: 2026-10-26T08:09:18+00:00_

searched: 2026-10-26T10:10:00+02:00
queries: "ISTL-7708" · "fontawesome"
results: 9 (8 за ключем, 1 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-14 · DM: Ilya Bielov з Dmytro Ovcharenko · **Ilya Bielov**: просить глянути першу частину задачі — PR #922
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план задач для Ilya й Andrii (порядок 7697/7693 → 7701 → 7705 → 7702 → …); 7708 у плані, нових рішень щодо FontAwesome немає
### Деплої (#alerts-product-dev)
- 2026-10-20 · DEV · ispeedtolead-fe (Github Actions, 2 пости) — Tasks in this deploy: ISTL-7708 (кроки 1–2, PR #922/#938); деплою PR #941 від 2026-10-26 у фіді ще немає

## section: summary
_updated: 2026-10-26T08:09:32+00:00_

→ Багатокроковий рефакторинг іконок: кроки 1–3 у dev (#922, #938, #941), цей раунд — лише крок 4 (FA user-facing); Jira «Dev test» передчасний.

AC2 (спрайт ≫180 КБ) і AC12 ще не виконані, коментарів немає.

## section: description
_updated: 2026-10-26T08:09:32+00:00_

→ Опис — план із 6 PR; крок 4 чітко виключає assets/fontawesome і файли ISTL-7705, тож межі раунду зрозумілі.

## section: custom-fields
_updated: 2026-10-26T08:09:32+00:00_

→ AC8 проміжна форма (без pages/admin і -old) — єдина, яку крок 4 може закрити; AC9 і повний AC8 чекають кроку 5.

## section: comments
_updated: 2026-10-14T08:03:42+00:00_

→ Коментарів немає — жодних рішень по відкритих питаннях ніхто не прийняв.

## section: dev-panel
_updated: 2026-10-26T08:09:32+00:00_

→ Усі 3 PR (#922, #938, #941) змержені в dev і схвалені Dmitrovich2022; відкритих PR немає, крок 4 піде новим.

## section: changelog
_updated: 2026-10-14T08:03:42+00:00_

→ Опис і AC правили 28–29 вересня (уточнення чисел); assignee перейшов на Ilya 2026-09-28, скоуп не змінювався.

## section: attachments
_updated: 2026-10-26T08:09:19+00:00_

→ Єдине вкладення — наш FE-Impact (кроки 1–3, дата 2026-10-20); зображень немає, нового для реалізації з нього не береться.

Файл 34206 — оновлена версія раніше завантаженого 34194 (той є на диску, але не в INDEX.md).
Заголовок досі каже «Last updated 2026-10-20» і «step 3 added», хоч завантажено 2026-10-26 (раунд 3) — якщо раунд щось змінив, звіт може бути застарілим.
Розмір спрайта 256 618 Б лишається вище цілі AC2 (120–180 КБ); це відомий відступ, описаний у звіті.

## section: git
_updated: 2026-10-26T08:09:24+00:00_

→ Продовжуємо ту саму гілку від origin/main: кроки 1–3 уже в dev (PR #922, #938, #941), у main їх ще нема — крок 4 будується поверх них на гілці.

- worktree .worktrees/ISTL-7708 на feature/ISTL-7708-one-icon-system-single-sprite, 8 комітів, 3 PR; rebase на main заборонено (коміти в dev).
- Конфлікти з dev розвʼязуються в merge-коміті, як у раунді 3 (5 файлів).

## section: slack
_updated: 2026-10-26T08:09:25+00:00_

→ Поза Jira про FontAwesome не говорили; заборон і нових рішень немає, деплой PR #941 у фіді ще не зʼявився.

## section: overall
_updated: 2026-10-26T08:10:10+00:00_

→ Раунд 4 = крок 4: FA-класи → app-icon у user-facing коді (без -old і admin) + мапа fa→символ у репо; усі 4 невизначеності вже вирішені раніше.

- Без аналога в Lucide → шлях FA-гліфа як символ (2026-10-20); *-old і шрифт — крок 5; AC2 180 КБ — відхилення до кроку 5.
- Перекриття з ISTL-7707/7717 — конфлікти з dev у merge-коміті, як у раунді 3.
- Далі: план кроку 4; на Plan — заміри чанків leads-filters/comping/subscription2 (AC11).
