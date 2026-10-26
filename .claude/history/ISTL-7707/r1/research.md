---
ticket: ISTL-7707
generated: 2026-10-13T06:34:56+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-08T07:34:39+00:00_

ISTL-7707 · Task · FE In progress · Dmytro Ovcharenko → Ilya Bielov
parse: FULL (first parse)
title: [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif
body: Зменшити вагу ассетів і зображень FE: видалити невикористані файли, прибрати ckeditor.js.map, конвертувати важкі картинки, замінити sphere.gif, перевести всі <img> на ngSrc. Тікет розбито на 5 послідовних PR.
   - Статус: FE In progress. Гілки і PR ще немає (NEW). Походить із плану оптимізації (Plan 1.1/3.2), перевірка на dev від 2026-09-25. Пов'язаний ISTL-7708 (спільні html-шаблони).
   - Критерії приймання: 11 пунктів — img 51 МБ → ~10–12 МБ, збірки prod/dev зелені, без 404 на assets/img, у dist лише ckeditor.js без .map, paywall-progress 120–200 КБ, deal-predictor 80–120 КБ кожен, asset для AI-діалогу ≤200 КБ, усі <img> (крім base64 і *-old) на ngSrc, без NG02952/NG02955, lint і тести зелені, Lighthouse/CLS до і після, через тиждень після релізу немає 404 у логах CloudFront.
   - Проблема: 126 з 288 файлів у src/assets/img ніде не використовуються (~40,6 МБ, найбільший autobuy-no-lead2.svg 21,2 МБ). Файл ckeditor.js.map (1,1 МБ) їде в прод. 5 важких картинок (~3,5 МБ) і sphere.gif 1,7 МБ. Близько 228 з 298 <img> вантажаться одразу.
   - Рішення: Порядок кроків: 1 → 2 → 3 → 4 → 5; крок 5 останнім, після ISTL-7711; адмін-директорії після ISTL-7705; не тримати відкритих PR під час ISTL-7713.
context: none
🔴 signals: —
❓ uncertainties: 8
   1. Джерело анімації для sphere.gif (Lottie/відео чи статика) від дизайну/продукту (default: крок 4 робити останнім, webm + статичний fallback запропонувати на гейті)
   2. Сумнівні файли christmas/, dealspeed-banner-, report-0*, packages-help* — потрібне підтвердження дизайну/маркетингу (default: не чіпати в першому PR)
   3. android-chrome-512x512.png (default: не видаляти до ручної перевірки PWA)
   4. Чи premium-phone.svg вбудовує растр (default: перевірити на кроці 3, за наявності — WebP)
   5. Крок 2: два варіанти (видалити map vs ignore в angular.json) (default: видалити файл і рядок sourceMappingURL, без перетину з 7696/7709)
   6. 5 окремих PR проти правила «одна гілка на тікет» (default: уточнити на гейті)
   7. Крок 5 залежить від ISTL-7711 (Ready for FE) і конфліктує з 7708/7705/7713 (default: останнім, адмін виключити)
   8. AC 3 (логи через тиждень після релізу) і Lighthouse before/after поза dev-циклом (default: before-заміри зробити до змін, AC 3 — post-release)
design: мокапа немає, 0 QA-скріншотів
PR: none — not started
completeness: all green
gate: NEEDED (≥1 open uncertainty; координація кроку 2 і 5 з ISTL-7696/7709/7708/7705/7713)
artifacts: work/ISTL-7707/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-12T09:50:01+00:00_

### 2026-10-08T07:37:12Z — research gate decisions
- Гілка: одна гілка на тікет, кожен крок — коміт + окремий PR у dev після кроку (тікет повертається на Implement).
- Скоуп кроку 1: сумнівні файли (christmas/, dealspeed-banner-*, report-0*, packages-help*, android-chrome-512x512.png) НЕ чіпати до підтвердження дизайну/маркетингу.
- Порядок: зараз кроки 1–3 (видалення, ckeditor.js.map, WebP); кроки 4 (sphere.gif) і 5 (ngSrc) — наступний раунд на тій самій гілці.

### 2026-10-08T08:03:13Z — plan gate decisions
- WebP conversion: `npx -y sharp-cli` (no new dependency in package.json).
- premium-phone.svg → premium-phone.webp (whole-SVG raster 699×681, ≤ 150 KB) + background-size: 233px 227px.
- Unit specs: write the 3 unit scenarios (quiz-paywall, deal-predictor-dialog) at /dev-specs.

### 2026-10-08T10:22:00Z — verify gate decisions (round 1)
- /pro-plan: .premium-start-type-start is dead CSS → delete its 4 SCSS blocks + premium-phone.webp + premium2.png (requirement replaced: «Dead pro-plan phone background is removed»).
- Scenarios amended: ≥1×200 across the six smoke pages; measurement = identical bundle + LCP/TBT within noise + src/assets ≥40 MB lighter; christmas/ 7 files; ckeditor grep for the map comment only.
- CKEditor: one editor (property-create) is enough proof — all 8 import the same module.

### 2026-10-12T10:22:46+03:00 — research gate decisions
- Порядок: кроки 4–5 доробити на цій гілці ДО push/PR (прохання Dmytro 09.10 у DM); один PR на весь тікет.
- card.png (event-balance-packages, з ISTL-7700) — окремим комітом на цій гілці ПІСЛЯ мержу 7700 у main; у план 4–5 не входить.
- Поправки Dmytro до гайду: файл ≈2× від розміру показу, WebP q50–65, width/height завжди; ngSrc — один 2x-файл без [srcset], без ngSrcset, без власного IMAGE_LOADER, без <picture>/image-set(); сфера — анімований WebP 60×60.

### 2026-10-12T10:51:16+03:00 — plan gate decisions (round 2)
- Скоуп ngSrc: мігрувати ВСЕ — адмінку (19), мертві/невідрендерені шаблони (50 секцій event-balance-packages + premium-welcome) і *-old (7). Винятки лише base64 і картинки з невідомими пропорціями.
- Картинки з адмінки невідомих пропорцій (~10, банери /leads тощо): лишити <img> + loading=lazy decoding=async, прохання до BE зберігати width/height (FE-Impact).
- Unit-специ для раунду 2 пишемо (/dev-specs).

### 2026-10-12T11:10:49+03:00 — implement start: ISTL-7700 merged
- Користувач: «7700 майже готова — вмерж її в нашу гілку, щоб усе тут закінчити». Обрано merge (не rebase). origin/feature/ISTL-7700 (dc12a149b, разом з ISTL-7699 шрифтами) влито merge-комітом cf2f8dde9.
- card.png повертається в скоуп цього раунду (замінює рішення research gate 2026-10-12): card.webp ≈920×976, ≤150 КБ, SCSS event-balance-packages :397/:411.

### 2026-10-12T12:42:02+03:00 — verify gate decisions
- Поки що НЕ писати жодних тестів у e2e-tests (UI-ASSETS-PAGE-01/02 відкладено; рядки свіпу — PASS руками).
- AC9: запустити Lighthouse (npx -y lighthouse) на /leads, /, /get-leads, mobile.
- closer-program-banner: priority лише там, де банер видно (на 390 він схований CSS, але вантажиться eager) — виправити.

### 2026-10-12T12:50:01+03:00 — verify gate (round 5)
- FAIL прийнято → раунд виправлень 3: priority на картинках порожнього стану (lead-hub, my-leads, issues) + closer-program-banner priority лише там, де банер видно.
- Пропущені рядки (лого contract-ratio, proof-images у lead-hub, сторінки DealSpeed) показати в наступному verify через FE-мок (page.route), без запису в stl-dev.

## section: analysis
_updated: 2026-10-08T07:33:51+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів немає, реопенів немає, жодного слова-сигналу (wait/blocked/revert) у тікеті. Slack-sweep і PR-ів немає.

### 3.2 Конфлікти скоупу
Явного конфлікту AC і опису немає. Але є ризики послідовності між тікетами, які тікет сам називає: крок 2 (варіант через angular.json) перетинається з ISTL-7696 (бюджети, «Test on dev») і ISTL-7709 (includePaths) — той самий файл, різні ключі; крок 5 конфліктує за html з ISTL-7708 (FA → app-icon) та ISTL-7705 (git mv адмін-компонентів), а ISTL-7713 (schematics) — merge freeze. Це координація, яку людина має вирішити, не вибір сторони.

### 3.3 Декларація невизначеностей
❓ Джерело анімації для sphere.gif (Lottie/відео чи статичний замінник) — «Open question: design provides the animation source … product — is an animation needed at all». Recommendation: у кроках 1–3 та 5 не чекати; крок 4 робити останнім, а без відповіді дизайну — webm зі статичним fallback запропонувати на гейті.
❓ Сумнівні файли для видалення (christmas/, dealspeed-banner-, report-0*, packages-help*) потребують підтвердження дизайну/маркетингу — «get a quick confirmation». Recommendation: залишити їх поза першим PR видалення, доки немає відповіді.
❓ android-chrome-512x512.png — «keep until PWA icons are checked by hand». Recommendation: не видаляти.
❓ Чи вбудовує premium-phone.svg растр — «check whether it embeds a raster». Recommendation: перевірити на кроці 3, за наявності растру — WebP.
❓ Крок 2: який з двох варіантів (видалити map + рядок sourceMappingURL чи ignore у angular.json) — тікет дає обидва. Recommendation: видалення файлу й рядка (не торкається angular.json, не перетинається з 7696/7709).
❓ Тікет — 5 окремих PR («map 1:1 to separate PRs»), а правило «одна гілка на тікет». Recommendation: уточнити на гейті, чи одна гілка з кількома комітами/PR, чи послідовні PR з однієї гілки.
❓ Залежність кроку 5 від ISTL-7711 (Ready for FE, ще не зроблений) — «preferably after». Recommendation: крок 5 останнім, адмінські директорії виключити до мержу ISTL-7705.
❓ Метрики AC 3 (логи CloudFront через тиждень після релізу) і Lighthouse before/after (AC 6, 9) виходять за межі dev-циклу. Recommendation: виконати before-заміри до змін, AC 3 позначити як post-release.

### 3.4 Де живе контент
Опис повний і містить увесь скоуп; «Requirements» — лише порожні заголовки (Business/Stakeholder/Solution), реальний зміст — у Description і «Acceptance criteria» (11 пунктів). Вкладень і Figma немає — для ассет-рефакторингу мокап не потрібен, але візуальна перевірка стиснення (AC 6) йде руками.

### 3.5 Передісторія
Тікет походить з плану оптимізації («Plan section 1.1 / 3.2», згадано в описі) — окремого ключа немає. Перевірка на dev від 2026-09-25 (126 з 288 файлів без посилань). Пов'язані: ISTL-7708 (одна система іконок — спільні html-файли, мерж послідовно). Git: слідів тікета немає, гілка NEW.

## section: slack-sweep
_updated: 2026-10-12T07:21:23+00:00_

searched: 2026-10-12T07:22:00Z
queries: "ISTL-7707" · "unused assets WebP"
results: 26 (6 за ключем, 20 за назвою; людських — 3)
threads: 1
### Згадки (нові → старі)
- 2026-10-09 · DM: Dmytro Ovcharenko ↔ Ilya Bielov · **Dmytro Ovcharenko**: апрув гайду по картинках «з поправками»: файл ≈2× від макс. розміру показу, WebP q50–65, width/height завжди; ngSrc — один 2x-файл без srcset; без ngSrcset, без свого IMAGE_LOADER, без <picture> і image-set(); цілі кроку 3 — paywall-progress ≈800×734, event-balance-packages/card.png (1.3 МБ, з ISTL-7700 від 06.10) ≈920×976 — «додай», сфера — анімований WebP 60×60
- 2026-10-09 · DM: Ilya Bielov ↔ Dmytro Ovcharenko · **Ilya Bielov**: «Глянь цей файлик. Це б можна тут також зробити» + лінк на ISTL-7707 (гайд по зображеннях)
- 2026-10-09 · DM: Dmytro Ovcharenko ↔ Ilya Bielov · **Dmytro Ovcharenko**: про процес — «краще доробі задачу, продевтести локально, а тільки потім імпакт і PR відкривай» (контекст — інші PR, але правило загальне)
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: черга рефактор-тікетів — ISTL-7707 сьомим у Ilya (після 7696 → 7711 → 7698 → 7699 → 7700 → 7706), «package.json правлять по черзі, кожен PR мержиться одразу»

## section: summary
_updated: 2026-10-08T07:33:51+00:00_

→ Це 5 незалежних PR (видалення ~40 МБ, .map, WebP, sphere.gif, ngSrc), а не одна задача; крок 5 найбільший і конфліктує з 7708/7705/7711/7713.

## section: description
_updated: 2026-10-08T07:33:52+00:00_

→ Опис дуже конкретний (файли, рядки, цілі в КБ), тож план виконуваний; блокує лише відповідь дизайну щодо анімації для кроку 4.

## section: custom-fields
_updated: 2026-10-08T07:33:52+00:00_

→ Requirements порожнє, весь зміст в AC; 11 критеріїв, два з них (CloudFront-логи через тиждень, Lighthouse) не закриваються в dev-циклі.

## section: comments
_updated: 2026-10-08T07:33:52+00:00_

→ Коментарів немає, жодних сигналів і рішень у ході тікета — гейт не з чого відкривати.

## section: dev-panel
_updated: 2026-10-08T07:33:52+00:00_

→ PR і гілок немає, роботу ще не розпочато; гілка NEW від origin/main.

## section: changelog
_updated: 2026-10-08T07:33:52+00:00_

→ Опис і AC правили 28–29.09 (Дмитро й Анна), assignee змінено на Іллю; суттєвих змін скоупу після цього немає.

## section: related
_updated: 2026-10-08T07:33:52+00:00_

→ Єдиний лінк ISTL-7708 торкається тих самих html-шаблонів, що крок 5; мержити послідовно, не паралельно.

## section: git
_updated: 2026-10-13T06:34:56+00:00_

→ Гілку продовжуємо: кроки 1–3 у 4 комітах, кроки 4–5 — 243 незакомічені файли; поверх злито ISTL-7700 (cf2f8dde9); PR і dev — ні.

Коміти переписані після минулого запуску (нові хеші, той самий зміст: 109 видалених картинок, ckeditor.map, WebP, pro-plan). Мерж-коміт cf2f8dde9 тягне гілку ISTL-7700 у 7707 — PR у dev покаже і зміни 7700, доки 7700 сам не змержений; на /dev-push це треба врахувати.

## section: slack
_updated: 2026-10-12T07:21:41+00:00_

→ 09.10 Dmytro в DM затвердив гайд по картинках з поправками і попросив не відкривати PR, доки задачу не доробили — це суперечить плану пушити кроки 1–3 зараз.

Поправки до кроку 3–5: файл ≈2× від розміру показу, WebP q50–65, width/height завжди; ngSrc з одним 2x-файлом, без [srcset], ngSrcset, власного IMAGE_LOADER і <picture>.
Нове в скоупі: event-balance-packages/card.png (1.3 МБ) → WebP ≈920×976 — але файл прийшов з ISTL-7700 і в origin/main його ще немає.
Сфера: анімований WebP 60×60 — це закриває невизначеність №1 дайджесту (Lottie/відео не потрібні).
Деплоїв і прод-помилок по тікету немає.

## section: overall
_updated: 2026-10-13T06:34:56+00:00_

→ Тікет на кроці 7 з 11: verify PASS r13, рев'ю раунд 5 без блокерів; лишилось затвердити рев'ю і, за словом користувача, /dev-push --push.

Умова Dmytro «PR тільки після кроків 4–5» виконана — ngSrc і sphere зроблені, але лежать незакоміченими. Дослідницькі відкриті питання (8) вирішені на гейті плану, повторно не ставляться. Залежність: PR варто відкривати після мержу ISTL-7700 у dev, бо гілка містить його коміти.
