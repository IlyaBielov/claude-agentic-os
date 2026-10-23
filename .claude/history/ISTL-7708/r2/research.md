---
ticket: ISTL-7708
generated: 2026-10-20T07:40:16+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-20T06:47:40+00:00_

parse: DELTA (5 changes)
title: Одна система іконок: єдиний спрайт, заміна mat-icon / FontAwesome / app-svg-icons, lint-правило
body: Потрібно звести 14 спрайтів в один icons.svg, замінити app-svg-icons, mat-icon і FontAwesome на app-icon, прибрати Material Icons link і FA-асети та додати lint-правило проти нових inline svg.
   - Статус: Крок 1 (єдиний icons.svg з cache-busting, без `file=`) змержено в dev — [#922](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/922), 2026-10-19, `d107e3889f0a`. Кроки 2–6 ще не зроблені, тому тікет лишається FE In progress. Передісторія: це частина плану Refactor&Optimization; ISTL-7699 (self-host fonts, PR #885) уже в dev і розблоковує видалення Material Icons link.
   - Критерії приймання: 1) жодного `file=` у app-icon, 1–2 файли в assets/icons (крок 1 виконано) · 2) весь набір 120–180 КБ (порушено: 196 413 Б проти 184 320 Б) · 3) один запит icons.svg на сесію · 4) скрипт перевірки name↔символ · 5) app-svg-icons видалено · 6) mat-icon = 0 і Material Icons link прибрано · 7) Lighthouse без fonts.googleapis.com/icon · 8) FontAwesome прибрано повністю · 9) у Network немає FA-шрифтів · 10) мапа fa-* → символ закомічена · 11) розміри чанків до/після в тікеті · 12) lint-правило на `<svg>` і `file=`, правило в CLAUDE.md · 13) smoke по ключових сторінках · 14) lint, тести, build:prod зелені.
   - Рішення: розмір спрайта перевищує AC2 — людина на merge-gate має прийняти 196 КБ, бо нові іконки з dev збільшили набір.
   - Пул реквести: [#922](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/922) — перший PR (крок 1): один content-hashed спрайт для app-icon, MERGED у dev.
context: none
🔴 signals: —
❓ uncertainties: 4
   1. AC2 порушено (196 КБ > 180 КБ): залишити як є чи оптимізувати svgo далі? (default: прийнято на merge-gate, зафіксувати відхилення в тікеті)
   2. Який скоуп наступного раунду: крок 2 (svg-icons) окремо чи 2+3 разом? (default: за порядком, крок 2 першим)
   3. Чим замінити ~20% FA-іконок без аналога в Lucide і що з *-old карткою під A/B після видалення шрифта? (default: малювати в стилі Lucide; крок 5 не видаляти FA до рішення)
   4. Який рівень lint-правила для 85 файлів з inline svg? (default: warn)
design: мокапа немає, 0 QA-скріншотів
PR: #922 MERGED → dev
completeness: all green
gate: NEEDED (відкриті невизначеності 1–4; AC2 порушено свідомо; кроки 2–6 без скоупу)
artifacts: work/ISTL-7708/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-20T07:40:16+00:00_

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

## section: analysis
_updated: 2026-10-20T06:47:00+00:00_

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

## section: slack-sweep
_updated: 2026-10-20T06:46:49+00:00_

searched: 2026-10-20T09:48:00+03:00
queries: "ISTL-7708" · "icon sprite"
results: 9 (7 за ключем, 2 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-14 · DM: Ilya ↔ Dmytro Ovcharenko · **Ilya Bielov**: просить Dmytro глянути першу частину задачі, лінк на PR #922
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план задач — 7708 (іконки) Ilya починає лише після мержу 7705; 7717 Malamuzh стартує, коли змержено 7699, 7700, 7708 і 7711
### Деплої (#alerts-product-dev)
- 2026-10-20 · DEV · frontend `dev-v1823` · Github Actions — пост із ISTL-7708 у Tasks in this deploy (текст поста порожній у пошуку, сусідній «published»)

## section: summary
_updated: 2026-10-20T06:47:00+00:00_

→ Крок 1 змержено (#922, d107e3889f0a), але тікет не завершено: кроки 2–6 лишаються, спрайт 196 КБ > AC2.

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
_updated: 2026-10-20T06:47:00+00:00_

→ PR #922 MERGED у dev; AC2 перевищено свідомо (196 413 Б проти 184 320 Б), решта кроків без PR.

## section: changelog
_updated: 2026-10-14T08:03:42+00:00_

→ Опис і AC правили 28–29 вересня (уточнення чисел); assignee перейшов на Ilya 2026-09-28, скоуп не змінювався.

## section: git
_updated: 2026-10-20T06:47:50+00:00_

→ Крок 1 у dev через PR #922 (2026-10-19), у main ще нема; кроки 2–6 продовжуємо на тій самій гілці новим раундом, без rebase.

- 2 коміти тікета обидва в origin/dev; worktree живий на тій самій гілці (CONTINUE).
- PR #885 у нечітких збігах — чужий (ISTL-7699), ігнорувати.

## section: slack
_updated: 2026-10-20T06:46:55+00:00_

→ Поза Jira нового нема: лише прохання до Dmytro про рев'ю PR #922 (14.10) і деплой frontend dev-v1823 сьогодні — 7708 уже на dev.

- План Dmytro (29.09): 7717 Malamuzh стартує після мержу 7699, 7700, 7708, 7711 — 7708 тепер не блокер.

## section: overall
_updated: 2026-10-20T06:47:27+00:00_

→ Тікет не закритий: у dev лише крок 1 (спрайт, #922); кроки 2–6 (svg-icons, mat-icon, FontAwesome, lint) — наступний раунд на тій самій гілці через /dev-plan.

1. Скоуп раунду 2 — крок 2 окремо чи 2+3 разом (менший PR легше рев'ю Dmytro).
2. FA без аналога в Lucide і *-old картка під A/B — блокує крок 5, потребує рішення Dmytro/дизайну.
3. AC2 (196 КБ > 180) — уже прийнято на merge-gate; варто дописати відхилення в Jira на /dev-push.
4. Lint-правило для 85 файлів — warn за замовчуванням.

Гілка вже в dev → новий раунд комітиться на неї ж; rebase на main заборонений (коміти в dev).
