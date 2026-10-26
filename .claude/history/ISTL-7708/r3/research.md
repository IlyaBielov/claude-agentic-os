---
ticket: ISTL-7708
generated: 2026-10-20T13:01:23+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-20T12:10:11+00:00_

ISTL-7708 · Task · FE In progress · Dmytro Ovcharenko → Ilya Bielov
parse: DELTA (5 changes)
title: [Рефакторинг і оптимізація] Єдина система іконок: один спрайт, заміна mat-icon / FontAwesome / app-svg-icons, lint-правило
body: Раунд 3 з 6 кроків: замінити mat-icon на app-icon і прибрати Material Icons link, прибрати FontAwesome (включно з *-old), додати lint-правило на inline `<svg>` і `file=` разом із записом у CLAUDE.md.
   - Статус: кроки 1–2 змержено в dev (PR #922 → #938); решта (3–6) не почата. Тікет іде за передісторією ISTL-7699 (self-host fonts, PR #885), 7705 (admin boundary) і 7702/7740 (нові символи спрайта).
   - Критерії приймання: 6) Нуль `<mat-icon>` у src/app і нуль «Material+Icons» в index.html · 8) Нуль FA-класів поза `-old`, немає assets/fontawesome і link у index.html (CSS-глифи blockquote, subscription-description, learning замінити ДО видалення шрифта) · 10) Мапа fa-* → символ закомічена скриптом або JSON · 12) Новий `<svg>` або `<app-icon file=…>` дає warning, правило записано в CLAUDE.md (Gotcha 18 оновити) · 2) Спрайт 120–180 КБ (зараз 248 КБ на гілці) · 13) Смоук ключових сторінок · 14) lint, test, build:prod зелені.
   - Рішення: **Ilya Bielov: прийняти спрайт 196 КБ при merge #922** → Dmytro Ovcharenko (merge-gate, 2026-10-19): відхилення від AC2 допущено до кроків 3–5.
   - Пул реквести: [#922](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/922) — крок 1: один хешований спрайт для app-icon, без `file=` · [#938](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/938) — крок 2: app-svg-icons замінено на app-icon, +63 символи, видалено мертвий premium-welcome.
context: none
🔴 signals: —
❓ uncertainties: 4
   1. AC2: спрайт 248 КБ (на dev буде більше) проти ≤180 КБ — чи закривати в кроці 6 видаленням невикористаних символів і svgo, чи прийняти відхилення остаточно? (default: повернути під 180 КБ у кроці 6 через check-icons + svgo)
   2. Приблизно 20% FA-іконок не мають аналога в Lucide — чим їх замінювати? (default: малювати в стилі Lucide)
   3. Яка доля старої лід-картки `*-old` під A/B? Після видалення шрифта її FA-іконки зникнуть («the 6 *-old FA files stay untouched»). (default: AC8 це допускає; крок 5 видаляє шрифт лише після рішення по A/B)
   4. Який рівень lint-правила для 85 файлів з inline `<svg>`: warn чи error з винятками? (default: warn)
design: мокапа немає, 0 вкладень-скріншотів (є лише FE-IMPACT.md — звіт FE, не вимога)
PR: #938 MERGED → dev · #922 MERGED → dev
completeness: all green
gate: NEEDED (відкриті невизначеності 1–4; без 🔴 і без unchecked-box). Блокер знято: ISTL-7705 і ISTL-7699 тепер Ready to test on prod.

## section: user-context
_updated: 2026-10-20T13:01:23+00:00_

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

## section: analysis
_updated: 2026-10-20T12:09:19+00:00_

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

## section: slack-sweep
_updated: 2026-10-20T12:09:07+00:00_

searched: 2026-10-20T15:10:00+03:00
queries: "ISTL-7708" · "icon sprite"
results: 9 (8 за ключем, 1 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-14 · DM: Ilya ↔ Dmytro Ovcharenko · **Ilya Bielov**: просить Dmytro глянути першу частину задачі, лінк на PR #922
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план задач — 7708 (іконки) Ilya починає лише після мержу 7705; 7717 Malamuzh стартує, коли змержено 7699, 7700, 7708 і 7711
### Деплої (#alerts-product-dev)
- 2026-10-20 14:35 · DEV · frontend · Github Actions — пост із ISTL-7708 (раунд 2, PR #938) у Tasks in this deploy
- 2026-10-20 09:23 · DEV · frontend · Github Actions — пост із ISTL-7708 у Tasks in this deploy

## section: summary
_updated: 2026-10-20T12:09:19+00:00_

→ Кроки 1–2 змержено (#922, #938); лишаються mat-icon, FontAwesome, lint-правило; спрайт 248 КБ проти AC2 ≤180 КБ.

## section: description
_updated: 2026-10-14T08:03:42+00:00_

→ Опис суперечливо-деталізований, але кроки 1–6 чіткі; відкриті питання винесені в кінець і блокують кроки 1, 4, 5, 6.

## section: custom-fields
_updated: 2026-10-14T08:03:42+00:00_

→ AC (14 пунктів) — головне джерело вимог, Requirements порожній; критерії 1, 5, 6, 8 перевіряються grep-ом, 3, 7, 13 — лише вручну в браузері.

## section: comments
_updated: 2026-10-14T08:03:42+00:00_

→ Коментарів немає — жодних рішень по відкритих питаннях ніхто не прийняв.

## section: dev-panel
_updated: 2026-10-20T12:09:19+00:00_

→ Блокери 7705 і 7699 тепер Ready to test on prod — кроки 3–5 можна починати без обходу файлів 7705.

## section: changelog
_updated: 2026-10-14T08:03:42+00:00_

→ Опис і AC правили 28–29 вересня (уточнення чисел); assignee перейшов на Ilya 2026-09-28, скоуп не змінювався.

## section: attachments
_updated: 2026-10-20T12:09:08+00:00_

→ Єдине вкладення — наш власний FE-Impact звіт (крок 2, PR #938), не візуальний матеріал; мокапів і QA-скріншотів немає.

Документ дублює опис роботи й сам не є вимогою; кроки 3–6 (mat-icon, FontAwesome, lint) ще відкриті.

## section: git
_updated: 2026-10-20T12:09:13+00:00_

→ продовжуємо ту саму гілку: раунди 1–2 (PR #922, #938) уже в dev, 6 комітів; раунд 3 — нові коміти на ній і новий PR у dev

- in_main: no, in_dev: yes — ребейз на origin/main уже заборонений, конфлікти з dev розв'язуються в merge-коміті
- worktree .worktrees/ISTL-7708 живий, serve :4203 зупинений — worktree-setup підніме

## section: slack
_updated: 2026-10-20T12:09:13+00:00_

→ нового поза Jira нема: раунд 2 задеплоєно на dev 2026-10-20, обговорень кроків 3–6 у Slack не було

- план Dmytro від 29.09: ISTL-7717 Malamuzh чекає на 7708 повністю — раунд 3 його розблоковує

## section: overall
_updated: 2026-10-20T12:09:57+00:00_

→ раунд 3: кроки 3–6 на тій самій гілці; 3 з 4 питань дайджесту вже вирішено раніше, відкритий лише обсяг раунду

1. Обсяг — FA це 569 класів у 158 файлах (92 в адмінці), mat-icon — 65 у 32; раундами по кроку йшли й 1–2
2. AC2 — норма 180 КБ лишається (plan gate 2026-10-20), зменшення спрайта — у кроці, що видаляє FA та чистить невикористані символи
3. FA без аналога в Lucide — технічне рішення: гліф FA переноситься в спрайт як символ, вигляд не міняється
4. *-old картка і рівень lint — вирішено (research gate 2026-10-20: FA повністю, lint warn)
5. Блокери 7705/7699 зняті — обидва Ready to test on prod
