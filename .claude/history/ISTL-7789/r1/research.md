---
ticket: ISTL-7789
generated: 2026-10-08T12:42:10+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-08T10:59:10+00:00_

ISTL-7789 · Bug · FE In progress · Anna Kurkotova → Ilya Bielov
parse: FULL (first parse)
title: [СС] The feedback block should be placed at the bottom of the page
body: Перенести блок надсилання відгуку (feedback) на сторінці CC для користувачів з верху сторінки в її низ.
   - Статус: тікет створено сьогодні, роботу не розпочато; передісторії, зв'язаних тікетів і комітів немає.
   - Критерії приймання: відсутні; єдине джерело деталей — Slack-лінк у Notes (coo-op35298.slack.com, C06AM15QW66), агентам недоступний.
   - Проблема: на сторінці CC віджет відгуку «pinned to the top of the page» (AR); ER не вказано, виводиться із заголовка — блок має бути внизу сторінки.
context: none
🔴 signals: —
❓ uncertainties: 5
   1. Що саме за «feedback submission widget» і яка сторінка «CC page for user`s»? (default: знайти компонент через claude-db.sh по «feedback», уточнити в Slack-треді)
   2. Що означає «Bottom of the page» — кінець контенту чи sticky-футер, і чи на всіх viewport? (default: останній блок у потоці, не sticky, однаково на desktop і mobile)
   3. Мокапа, Figma і скріншотів немає. (default: лише зміна позиції без зміни вигляду)
   4. Деталі є лише в Slack-треді з Notes, який недоступний. (default: людина перечитує тред перед планом)
   5. Ролі й доступ не вказані. (default: для всіх ролей, що бачать блок)
design: мокапа немає, 0 QA-скріншотів
PR: none — not started
completeness: all green
gate: NEEDED (5 відкритих невизначеностей, зокрема відсутність AC і мокапа)
artifacts: work/ISTL-7789/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-08T12:42:10+00:00_

### 2026-10-08T13:59:58+03:00 — research gate decisions
Віджет: тільки micro-survey-widget (feedback-call-popup не чіпаємо).
Позиція: sticky до низу вікна при скролі (замість прилипання до верху).

### 2026-10-08T14:04:07+03:00 — plan: widget correction
ВИПРАВЛЕННЯ рішення Research: micro-survey-widget не змонтований ніде (макет). Видимий віджет відгуку на /coupon-club — feedback-call-popup; саме його переносимо.
Позиція: на десктопі (≥992px) попап при скролі прилипає до НИЗУ вікна замість пінування під хедером; мобільна нижня панель лишається як є. micro-survey не чіпаємо.

### 2026-10-08T15:05:29+03:00 — implement gate: direction corrected by the user
ВИПРАВЛЕННЯ (користувач, після скріна): sticky-до-низу завжди — НЕПРАВИЛЬНО.
Потрібно залежно від напрямку скролу (десктоп): скролимо ВНИЗ → картка прилипає до ВЕРХУ (як було на origin/main, під хедером); скролимо ВГОРУ → картка прилипає до НИЗУ вікна.
Цитата: «Треба щоб той скрол, який до верху прилипає, залишився. Скролимо вниз — прилипає до верху. Скролимо вгору — прилипає до низу.»
Рішення плану «sticky-bottom завжди» скасоване; мобільна нижня панель — без змін, якщо користувач не скаже інакше.

### 2026-10-08T15:18:39+03:00 — plan gate (re-plan) decisions
Перехід при зміні напрямку: плавно (carry) — картка їде з контентом, без стрибка.
Біля верху після скролу вгору: однакове правило, без скидання на якір.

### 2026-10-08T15:42:10+03:00 — verify gate decision
Перехід при зміні напрямку: ШВИДКО З'ЇЖДЖАЄ — картка одразу їде до нового краю плавною анімацією ~250мс (без телепорту), без анімації при prefers-reduced-motion. Заміняє «плавно, їде зі сторінкою» (carry): на практиці картка доходила донизу лише після ~600px скролу, користувач сприйняв це як «не прилипає».

## section: analysis
_updated: 2026-10-08T10:58:10+00:00_

### 3.1 Критичні сигнали
Немає — коментарів нуль, статус-переходи без сигнальних слів.
### 3.2 Конфлікти скоупу
Немає — AC відсутні, конфліктувати нема з чим.
### 3.3 Декларація невизначеностей
❓ Що саме за «feedback submission widget» і на якій сторінці «CC page for user`s» — (STR: «CC page for user`s», назва «[СС]»; ймовірно Closer Program/Closer Center) Recommendation: знайти компонент через claude-db.sh по «feedback» на сторінці CC, уточнити в Slack-треді.
❓ Куди саме «bottom of the page» — кінець контенту чи sticky-футер, і чи на всіх viewport — (заголовок «placed at the bottom of the page») Recommendation: останній блок у потоці сторінки (не sticky), однаково на desktop і mobile.
❓ Мокапа немає, Figma немає, скріншотів немає — (UI-тікет без дизайну) Recommendation: лише зміна порядку/позиції блоку без зміни вигляду.
❓ Єдине джерело деталей — Slack-лінк із поля Notes (coo-op35298.slack.com, C06AM15QW66), який агентам недоступний — (Notes) Recommendation: людина перечитує тред перед планом.
❓ Ролі/доступ не вказані — («for user`s») Recommendation: зміна для всіх ролей, що бачать блок.
### 3.4 Де живе контент
Description порожній; уся суть у Bug Description (STR/AR/Notes). Вкладень і Figma немає. ER не вказано — виводиться із заголовка: блок відгуку має бути внизу сторінки.
### 3.5 Передісторія
Немає — зв'язаних тікетів, PR і комітів немає (git.md: NEW, 0 комітів).

## section: slack-sweep
_updated: 2026-10-08T10:58:44+00:00_

searched: 2026-10-08T14:00:00+03:00
queries: "ISTL-7789" · "feedback block bottom"
results: 1 (1 за ключем, 0 за назвою)
threads: 1
### Згадки (нові → старі)
- 2026-10-08 · DM: Anna Kurkotova → Ilya · **Anna Kurkotova**: шле лінк на тікет, без коментаря
- 2026-10-06 · #C06AM15QW66 (тред із Notes тікета) · **Narine Hovhannisyan**: «feedback widget… на странице CC при прокручивании цепляется наверху, а должен быть внизу»; у треді Dmytro Ovcharenko: «задача 7537», Ilya: «заведіть маленьку задачку, я пофікшу»

## section: summary
_updated: 2026-10-08T10:58:10+00:00_

→ Дрібний FE-баг про позицію блоку відгуку на сторінці CC, але без ER, мокапа й скріншота; реальна вимога лише в недоступному Slack-треді.

## section: description
_updated: 2026-10-08T10:58:10+00:00_

→ Description порожній; уся суть у Bug Description (STR/AR/Notes), ER треба виводити із заголовка.

## section: custom-fields
_updated: 2026-10-08T10:58:10+00:00_

→ Bug Description дає лише AR («віджет прилип угорі») і Slack-лінк; не зрозуміло, яка сторінка CC і що таке «внизу».

## section: comments
_updated: 2026-10-08T10:58:10+00:00_

→ Коментарів немає — жодних уточнень чи рішень від команди.

## section: dev-panel
_updated: 2026-10-08T10:58:10+00:00_

→ PR і гілок немає — роботу не розпочато, гілка буде перша від origin/main.

## section: changelog
_updated: 2026-10-08T10:58:10+00:00_

→ Тікет створено сьогодні, лише 3 статус-переходи до FE In progress; змін вмісту нема.

## section: git
_updated: 2026-10-08T10:58:05+00:00_

→ чистий старт: гілок, комітів і PR із ISTL-7789 немає — нова feature/ISTL-7789-feedback-block-should-be-placed від origin/main.

## section: slack
_updated: 2026-10-08T10:58:44+00:00_

→ тред із Notes знімає загадку: CC = Coupon Club, віджет із ISTL-7537 при скролі липне вгорі, а має бути внизу (Narine); фікс бере Ilya.

## section: overall
_updated: 2026-10-08T10:58:59+00:00_

→ дрібний CSS-фікс Coupon Club з ISTL-7537: віджети липнуть угорі (sticky); лишилось одне — sticky внизу екрана чи статично в кінці сторінки.

Тред зі Slack знімає невизначеності 1 і 4 з дайджесту: CC = Coupon Club, віджет — з ISTL-7537 (d93d101ba).
На origin/main там два sticky-віджети з повновисотною рейкою: micro-survey-widget (sticky :58, fixed на mobile :241) і feedback-call-popup (sticky :47, fixed :142).
Відкрите: який із них «feedback block» (найімовірніше micro-survey) і що значить «внизу» — прилипати до низу вікна чи стати останнім блоком без sticky.
Наступний крок: рішення на гейті, далі /dev-workspace.
