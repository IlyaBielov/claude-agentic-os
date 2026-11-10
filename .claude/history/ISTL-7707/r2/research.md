---
ticket: ISTL-7707
generated: 2026-10-27T08:13:27+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-27T08:02:49+00:00_

parse: FULL (first parse)
title: [Рефакторинг] Зображення та асети: видалити невикористане (~40 MB), WebP для важких, NgOptimizedImage скрізь, ckeditor map, sphere.gif
body: Прибрати ~40 MB мертвих зображень і ckeditor.js.map, конвертувати важкі PNG/SVG у WebP, замінити sphere.gif, перевести всі `<img>` на ngSrc.
   - Статус: PR #925 змерджено в dev 2026-10-26, зараз мітка Reopen і FE In progress · поверх нього ISTL-7857 (`855a468c0`) · пов'язаний ISTL-7708 (спільні html, мерджити послідовно).
   - Критерії приймання: 1) du img 51→~10–12 MB, збірки зелені, розміри dist записано · 2) smoke без 404 на assets/img · 3) через тиждень у логах CloudFront/S3 немає 404 · 4) у dist лише ckeditor.js, `.map` дає 403/404 · 5) нові розміри WebP у цілях, без старих PNG · 6) Lighthouse/LCP до/після · 7) AI-діалог ≤200 KB без постійного декодування · 8) кожен `<img>` на ngSrc · 9) Lighthouse offscreen/width-height, CLS · 10) без NG02952/NG02955 · 11) lint і test зелені.
   - Проблема: код коректний, але деплой `aws s3 sync` без `--delete` (D-DEPLOY-1) лишає старі файли й `.map` доступними на dev (HTTP 200), місце не звільнене.
   - Варіанти фіксу: додати `--delete` для assets/ і img/ у шаблоні Terraform `deploy-s3/action.yml.tftpl` · разово почистити orphan-ключі в dev-ispeedtolead-com · перевірити `production-ci.yml`.
   - Пул реквести: [#925](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/925) — перший PR: видалення невикористаних асетів, WebP, NgOptimizedImage.
context: none
🔴 signals: Повернення: Karmanov.artem0102 2026-10-27 — на задеплоєному dev старі файли й ckeditor.js.map віддаються з 200, ~40 MB не звільнено (AC 1 і 4 не виконані на ділі) · AC 2 і 3 («нема 404») через SPA-fallback (200 text/html) проходять тривіально.
❓ uncertainties: 5
   1. Приймати AC 1 і 4 за кодом чи блокувати до фіксу `--delete` (default: прийняти за кодом, окремий тікет на Terraform).
   2. Чи той самий механізм на проді (`production-ci.yml`) (default: перевірити до огляду логів з AC 3).
   3. Крок 4 sphere.gif: чи є джерело анімації від дизайну, чи AC 7 покрито (default: звірити з кодом PR).
   4. Крок 5: чи досягнуто 100% ngSrc за AC 8 (default: зафіксувати лічильники).
   5. Чи записані розміри dist і Lighthouse/CLS до/після (default: додати числа в коментар).
design: мокапа немає (Figma-лінків 0), 1 вкладення — наш FE-IMPACT.md, без зображень
PR: #925 MERGED → dev
completeness: all green
gate: NEEDED (🔴 повернення після шипу · 5 відкритих невизначеностей · конфлікт скоупу AC 1/4 vs деплой)
artifacts: work/ISTL-7707/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-27T08:13:27+00:00_

### 2026-10-27T10:03:58+02:00 — gate research
Деплой (AC 1/4, D-DEPLOY-1): спершу спитати DevOps, хто власник deploy-s3 і Terraform-шаблону action.yml.tftpl; фікс --delete — після відповіді.

### 2026-10-27T10:13:27+02:00 — retro-2
Регресія AC4 (D-DEPLOY-1): після того як DevOps додасть --delete у terraform-шаблон deploy-s3 і почистить dev-бакет, curl -sI на ckeditor.js.map і sphere.gif на dev-хості не повертає їхній старий content-type і розмір (SPA-fallback 200 text/html ≠ файл). verify·e2e (post-deploy) · AC4. FE-код на HEAD правильний; частина AC4 про 404 після деплою = not FE.

## section: analysis
_updated: 2026-10-27T08:02:09+00:00_

### 3.1 Критичні сигнали
🔴 Karmanov.artem0102 (2026-10-27, QA, <7д): код тікета прийнятий, але D-DEPLOY-1 — `aws s3 sync` без `--delete` в `.github/actions/deploy-s3`, тож видалені файли (~40 MB, sphere.gif, ckeditor.js.map) лишаються на dev зі статусом 200. Це повернення після шипу PR #925 (2026-10-26): тікет має мітку `Reopen` і статус FE In progress.
🔴 Через SPA-fallback (неіснуючий шлях → 200 text/html) AC 2 і 3 («нема 404») проходять тривіально і не ловлять регресій.
### 3.2 Конфлікти скоупу
Так: AC 1 («звільнити ~40 MB») і AC 4 («curl .map → 403/404») буквально не виконуються на задеплоєному dev, хоча код правильний. Виправлення лежить в іншому репозиторії (`ispeedtolead-terraform`, шаблон `deploy-s3/action.yml.tftpl`) — поза скоупом FE-тікета. Людина має вирішити: приймати за кодом чи тримати тікет до фіксу деплою. Крім того, AC 3 і AC 6/7/9 вимагають вимірювань (Lighthouse, логи CloudFront через тиждень), яких у тікеті не зафіксовано.
### 3.3 Декларація невизначеностей
❓ Чи приймати AC 1 і 4 за кодом, чи блокувати до фіксу `--delete` — (коментар QA про D-DEPLOY-1). Recommendation: прийняти за кодом, окремий тікет на деплой (Terraform).
❓ Чи той самий механізм на проді (`production-ci.yml`) — (QA пропонує перевірити). Recommendation: перевірити до тижневого огляду логів з AC 3.
❓ Крок 4 (sphere.gif → webm/Lottie): чи отримано джерело анімації від дизайну, чи gif просто видалено — (Open question у тікеті; PR #925 згадує лише WebP і NgOptimizedImage). Recommendation: звірити з кодом PR, чи AC 7 покрито.
❓ Крок 5 (ngSrc скрізь) — AC 8 вимагає 100% покриття, а PR описує лише частину — (заголовок PR). Recommendation: зафіксувати лічильники з AC 8.
❓ Чи зафіксовано розміри `dist/*/assets` та Lighthouse before/after (AC 1, 6, 9) — у тікеті таких записів немає. Recommendation: додати числа в коментар.
### 3.4 Де живе контент
Опис порожній не є: вимоги в `## Description` (Changes, кроки 1–5) і `Acceptance criteria` (11 пунктів). Решта кастомних полів — шаблонні. Реальна проблема повернення живе лише в двох коментарях QA.
### 3.5 Передісторія
Робота лягла в PR #925 (13 комітів, гілка `feature/ISTL-7707-images-assets-delete-unused-40`, змерджена в dev 2026-10-26); поверх неї коміт `855a468c0` (ISTL-7857, upsell image через ngSrc). Пов'язаний ISTL-7708 (єдина система іконок, Code review) — спільні html-файли, мерджити послідовно. Також у тексті: ISTL-7696 (Done), ISTL-7705 (Done), ISTL-7709, ISTL-7711, ISTL-7713 (Backlog).

## section: slack-sweep
_updated: 2026-10-27T08:01:58+00:00_

searched: 2026-10-27T08:05:00Z
queries: "ISTL-7707" · "WebP NgOptimizedImage"
results: 15 (13 за ключем, 2 за назвою — обидва дублі)
threads: 0
### Згадки (нові → старі)
- 2026-10-27 · DM: Karmanov Artem → Ilya · **Karmanov Artem (Vietnam)**: шле лінк на Jira-комент focusedCommentId=37414 (повернення: D-DEPLOY-1)
- 2026-10-14 · DM: Ilya → Dmytro Ovcharenko · **Ilya Bielov**: шле лінк на тікет (здача раунду)
- 2026-10-09 · DM: Ilya → Dmytro Ovcharenko · **Ilya Bielov**: «Глянь цей файлик. Це б можна тут також зробить.» + лінк на тікет
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план черги задач — ISTL-7707 сьома в черзі Ilya, після 7706, перед 7708
### Деплої (#alerts-product-dev)
- 2026-10-26 · DEV · frontend (пости з ключем 11:57 і 16:36; поряд dev-v1848/v1849) — ISTL-7707 у Tasks in this deploy

## section: summary
_updated: 2026-10-27T08:02:09+00:00_

→ Код #925 прийнято, але повернення: деплой без `--delete` лишає ~40 MB і `.map` на dev, тож AC 1 і 4 не виконані на ділі.

Тікет по суті образова оптимізація; справжня проблема — в Terraform-шаблоні deploy-s3, поза FE.

## section: description
_updated: 2026-10-27T08:02:09+00:00_

→ Опис детальний (5 кроків у порядку PR), але крок 4 (sphere.gif) залежить від дизайну й, схоже, лишився відкритим питанням.

## section: custom-fields
_updated: 2026-10-27T08:02:09+00:00_

→ 11 AC, але AC 2 і 3 («нема 404») через SPA-fallback на 200 text/html проходять тривіально й нічого не доводять.

## section: comments
_updated: 2026-10-27T08:02:09+00:00_

→ Обидва коментарі QA від 2026-10-27 — D-DEPLOY-1: `s3 sync` без `--delete`; код ок, деплой-ефект не досягнуто.

## section: dev-panel
_updated: 2026-10-27T08:02:09+00:00_

→ PR #925 MERGED у dev 2026-10-26, гілка ще не в main; поверх нього ISTL-7857 (`855a468c0`).

## section: changelog
_updated: 2026-10-27T08:02:09+00:00_

→ Опис правили 28–29.09 (AC доповнено), reopen-подій у changelog немає; повернення видно лише з мітки `Reopen` і коментарів.

## section: attachments
_updated: 2026-10-27T08:01:53+00:00_

→ Єдине вкладення — наш власний FE-Impact (PR #925), не мокап і не QA-шот; візуальних доказів у тікеті немає.

## section: git
_updated: 2026-10-27T08:02:06+00:00_

→ Продовжуємо ту саму гілку: PR #925 уже в dev, у main ще ні, тож новий раунд — коміти поверх неї.

- 6 комітів раунду 1 (14.10): видалення невикористаних зображень + перевірка assets:unused, WebP через NgOptimizedImage, без source map для ckeditor.
- 855a468c0 (Malamuzh, ISTL-7857) зачепив той самий код — на dev, не на нашій гілці.
- PR #925 змерджено в dev 26.10 і схвалено (Dmitrovich2022); живих PR немає.

## section: slack
_updated: 2026-10-27T08:02:06+00:00_

→ Повернення прийшло через Jira: 27.10 Karmanov Artem надіслав у DM лінк на свій коментар про D-DEPLOY-1. Інших рішень поза Jira немає.

- 26.10 frontend-деплой на dev уже містив ISTL-7707.
- Пошук за назвою фічі знайшов лише дублі DM з Dmytro (9 і 14.10).

## section: overall
_updated: 2026-10-27T08:02:46+00:00_

→ Код раунду 1 ціль закриває; повернення не про FE-код, а про деплой: s3 sync без --delete лишає старі файли. Вирішити, чий це фікс.

1. Головне: AC 1 і 4 на dev не виконуються через деплой (D-DEPLOY-1). Варіанти: --delete у deploy-s3 (наш FE-репо, CI) або окремий інфра-тікет + приймання за кодом.
2. Прод (production-ci.yml), ймовірно, має той самий механізм — перевірити до AC 3.
3. Решта (ngSrc 100%, числа dist/Lighthouse, sphere.gif) — перевірка за кодом раунду 1, не нова робота.
Далі: розібрати повернення (/dev-retro --return), потім план.
