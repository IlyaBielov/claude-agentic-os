---
ticket: ISTL-7708
generated: 2026-10-26T16:05:04+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-26T13:22:53+00:00_

ISTL-7708 · Task · Code review · Dmytro Ovcharenko → Ilya Bielov
parse: DELTA (9 changes)
title: Єдина система іконок: один спрайт, заміна mat-icon / FontAwesome / app-svg-icons, lint-правило
body: Крок 5: прибрати FontAwesome з admin (92 файли), шести `*-old` і п'яти файлів «admin на dev», видалити `src/assets/fontawesome` і `<link>` у index.html:84-89. Це закриває AC8 повністю, AC9 і AC11; стискання спрайта під 180 КБ (AC2) також лишилось на цей крок.
   - Статус: кроки 1–4 змержено в dev — #922, #938, #941 і #956 (крок 4, 7f3359dc0). Jira Dev test → Code review. Ця дельта — наш FE-IMPACT (34206 → 34304) плюс PR #956. Передісторія: ISTL-7699 (шрифти, #885), ISTL-7705 (admin boundary) уже Done.
   - Критерії приймання: 1) AC8 повністю, відкрите · 2) AC9 (немає all.min.css/woff2 в мережі), відкрите · 3) AC11 (чанки до/після; на кроці 4 +0,1 КБ, CSS 96,9 → 97,9 КБ) · 4) AC12 (lint-правило, крок 6) · 5) AC2 порушено: спрайт 271 638 Б проти 120–180 КБ · 6) AC10 закрито (`scripts/fa-icon-map.json`, `pending` для кроку 5)
   - Пул реквести: [#956](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/956) — 4-й раунд: FA-класи поза admin/`*-old` → app-icon, +32 символи, 3 CSS-гліфи прибрано
context: none
🔴 signals: —
❓ uncertainties: 1
   1. Після видалення шрифта іконки `*-old` (A/B) зникнуть, якщо їх не перенесено на app-icon (default: рішення «прибрати FA повністю» від 2026-10-20 чинне, обов'язковий smoke lead-detail-old; перегрепати FA-класи від ISTL-7893/7707 перед видаленням шрифта)
design: мокапа немає, 1 вкладення — FE-IMPACT.md (звіт FE, не мокап)
PR: #956 MERGED → dev · #941 MERGED → dev · #938 MERGED → dev · #922 MERGED → dev
completeness: all green
gate: NEEDED (AC2 порушено і відкрита невизначеність по `*-old`; конфлікт порядку з ISTL-7717/7715 по styles.scss/admin)
artifacts: work/ISTL-7708/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-26T16:05:04+00:00_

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

### 2026-10-26T16:10:33+02:00 — plan gate decisions (step 5)
- AC2: питання Дмитру про нову норму під виміряне число merged tree; до відповіді svgo + відхилення з топ-30 у FE-Impact
- AC11: у FE-Impact «done» за зведеною таблицею (−191 КБ чанк svg-icons, −68 КБ FA на кожному першому завантаженні), три чанки іконок ніколи не тримали

- ISTL-7715: питання Дмитру про порядок; крок 5 реалізуємо, мерж — лише після його відповіді
- AC13: якщо e2e-логін admin не працює — ручний прохід admin-екранів (playwright-cli, скріншоти) приймається як доказ (plan gate 2026-10-26)

### 2026-10-26T18:05:04+02:00 — Dmytro Ovcharenko (DM)
- AC2: норма спрайта ≤ 290 КБ (≤ 296 960 Б) замість 120–180 КБ — «ок»
- ISTL-7715: крок 5 мержиться першим — «ок, якщо впевнений на 100%, що не буде проблем»
- умова: залишити коментар у задачі ISTL-7708

## section: analysis
_updated: 2026-10-26T13:22:32+00:00_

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

### 🆕 Delta judgment 2026-10-26 (раунд 4 → відкривається крок 5)
- **PR #956 змержено в dev (2026-10-26, `7f3359dc0` / `90ed7e8b06a7`):** крок 4 закрито — FA-класи поза `pages/admin`, шістьма `*-old` і п'ятьма файлами, що на dev лежать в admin, замінено на `<app-icon>`. +32 символи, спрайт 407 символів / 271 638 Б. Це запланований крок, а не повернення; дефектів після нього не повідомлено (коментарів 0).
- Статус Jira: Dev test → **Code review**. Тікет все одно не готовий: кроки 5–6 не зроблені, AC8 (повністю), AC9, AC11, AC12 відкриті.
- Вкладення 34206 → 34304 — це наш FE-IMPACT, оновлений кроком 4 (не вимога). Опис «edited» — у Changelog нових правок після 2026-09-28 немає; ймовірно, зміна лише в відображенні посилань на зв'язані тікети.
- 🟠 **AC2:** спрайт 271 638 Б проти 120–180 КБ; FE-IMPACT фіксує це як відоме відхилення до кроку 5 (видалити невикористані символи й повторити svgo). Крок 5 мусить це закрити, інакше AC2 лишиться порушеним.
- 🟠 **AC11:** на кроці 4 розміри чанків не зменшилися (+0,1 КБ; CSS 96,9 → 97,9 КБ) — виграш з'явиться лише після видалення шрифта й CSS у кроці 5.
- Скоуп кроку 5 за тікетом: pages/admin (92 файли), шість `*-old`, п'ять файлів «admin на dev», `src/assets/fontawesome`, `<link>` у index.html:84-89, `Font Awesome` у scss; `fa-icon-map.json` має `pending` для цього. AC9 (мережа без all.min.css/woff2) закривається тут.
- 🟠 Відкрите питання про `*-old` під A/B: тікет і gate 2026-10-20 велять прибрати FA повністю включно з `*-old`; після видалення шрифта їхні іконки зникнуть, якщо не перенесені на app-icon. Гейт 2026-10-20 вже вирішив «прибрати повністю» — вважати закритим, але smoke `lead-detail-old` обов'язковий.
- 🟠 ISTL-7717 (переписує styles.scss, Dev Backlog) і ISTL-7715 (OnPush admin, Dev Backlog) торкаються тих самих файлів admin — вести послідовно. ISTL-7707 (ngSrc) → Ready for test on dev; ISTL-7893 → STG: можливі нові FA-класи в нових джерелах лідів (Call Verified SMS, Facebook, Google) — перегрепати перед видаленням шрифта.
- Нових невизначеностей немає; «20 % FA без Lucide» вирішено для user-facing (мапа), для admin перевірити `pending`.

## section: slack-sweep
_updated: 2026-10-26T13:22:18+00:00_

searched: 2026-10-26T15:25:00+02:00
queries: "ISTL-7708" · "fontawesome"
results: 10 (10 за ключем, 0 нових за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-26 · DM: Ilya Bielov з Yevhenii Lohinov · **Ilya Bielov**: «десь за хв 30 віддам це на тест» — крок 4 іде QA на dev
- 2026-10-26 · DM: Ilya Bielov з Dmytro Ovcharenko (переслано в сесії) · **Dmytro Ovcharenko**: «зараз апрувну, але конфліктів буде дуже багато на деві, вирішуй дуже уважно, і перевіряй аішку» — PR #956 змержено о 14:47
- 2026-10-14 · DM: Ilya Bielov з Dmytro Ovcharenko · **Ilya Bielov**: просить глянути першу частину задачі — PR #922
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план задач для Ilya й Andrii; 7708 у плані, рішень щодо FontAwesome немає
### Деплої (#istl-deploy)
- 2026-10-26 · DEV · ispeedtolead-fe (Github Actions) — Tasks in this deploy: ISTL-7708 (PR #941, крок 3); деплою PR #956 (крок 4) у фіді ще немає
- 2026-10-20 · DEV · ispeedtolead-fe (Github Actions, 2 пости) — ISTL-7708 кроки 1–2 (PR #922/#938)

## section: summary
_updated: 2026-10-26T13:22:32+00:00_

→ Кроки 1–4 змержено (#922/#938/#941/#956), лишились admin, *-old, видалення шрифта FA і lint — це крок 5–6; тікет ще не готовий.

AC2 (спрайт 271 638 Б проти 180 КБ) і AC11 навмисно відкладені на крок 5; не вважати їх закритими.

## section: description
_updated: 2026-10-26T13:22:32+00:00_

→ Опис застарів лише в посиланнях на статуси; скоуп 6 кроків не змінився, крок 5 прямо названий — admin 92 файли, шрифт, link.

## section: custom-fields
_updated: 2026-10-26T13:22:32+00:00_

→ AC8 (повністю), AC9, AC11, AC12 відкриті; AC2 порушено (271 638 Б); AC10 мапа fa-icon-map.json уже закомічена.

## section: comments
_updated: 2026-10-26T13:22:32+00:00_

→ Коментарів немає: всі рішення живуть у gate-нотатках, у Jira сигналів чи скоуп-змін немає.

## section: dev-panel
_updated: 2026-10-26T13:22:32+00:00_

→ Усі 4 PR змержено в dev з тієї ж гілки; #956 (90ed7e8b06a7) — крок 4, наступний PR буде крок 5.

## section: changelog
_updated: 2026-10-26T13:22:32+00:00_

→ Нових правок змісту немає, лише статус Dev test → Code review; правки опису/AC 2026-09-28 — уточнення чисел.

## section: attachments
_updated: 2026-10-26T13:22:14+00:00_

→ Єдиний файл — наш власний FE-IMPACT (крок 4, PR #956), не мокап і не QA-шот; візуальних доказів немає, лише текстовий звіт.

AC2 (спрайт 120–180 КБ) не виконано: 271 КБ. AC9/AC11 (розміри чанків) відкладено на крок 5.
У звіті сказано, що PR #956 конфліктує з dev у 13 файлах, а leads-filters і subscription2-param у браузері не перевірені.

## section: git
_updated: 2026-10-26T13:22:25+00:00_

→ Гілку feature/ISTL-7708-one-icon-system-single-sprite продовжуємо: кроки 1–4 уже в dev (PR #922/#938/#941/#956), крок 5 — нові коміти на ній

- worktree .worktrees/ISTL-7708 існує, CONTINUE; гілка від origin/main, у main її ще нема
- PR #956 змержено в dev 2026-10-26 (90ed7e8b06a7); 13 конфліктів розв'язано в merge-коміті, тож наступний мерж кроку 5 прийде вже без них
- rebase на origin/main заборонений: коміти гілки вже в dev

## section: slack
_updated: 2026-10-26T13:22:25+00:00_

→ Нових рішень поза Jira немає: крок 4 пішов QA на dev; Дмитро попросив перевірити «аішку» — що саме, не сказав

- деплой PR #956 у #istl-deploy ще не з'явився — QA тестує після нього
- «аішка» не уточнена — можливо AI-фічі на зачеплених екранах або AI-рев'ю PR; спитати Дмитра

## section: overall
_updated: 2026-10-26T13:23:07+00:00_

→ Крок 5: прибрати FA з admin, *-old і 5 файлів 7705, шрифт і link — закриває AC8/AC9/AC11; AC2 (спрайт 271 КБ проти 180) теж тут

1. Рішення 2026-10-20 чинні: FA йде повністю разом з *-old (smoke lead-detail-old), норма спрайта 180 КБ
2. Перед видаленням шрифта — перегрепати FA-класи від ISTL-7893/7707, які прийшли в dev
3. Хост app-icon вирішити один раз до заміни сотень admin-місць (L-077)
4. ISTL-7717/7715 ще в Dev Backlog — мержимо послідовно, без конфлікту зараз
