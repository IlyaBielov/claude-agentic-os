---
ticket: ISTL-7793
generated: 2026-10-09T09:51:12+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-08T10:49:02+00:00_

ISTL-7793 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: AutoMatch: active programs can lose their target area and look "Cancelled"
body: Не дати активній AutoMatch-програмі лишитися без target area і показувати для таких програм правильний статус замість «Cancelled». Тільки FE, три зміни.
   - Статус: у роботі, гілки й PR ще немає. Передісторія: аналіз прод-даних 2026-10-08 — 26 активних програм без geo, у 22 з яких власник сам очистив geo у візарді. Є перетин з ISTL-7791 у deriveAutomatchStatus().
   - Критерії приймання: (1) Активна програма: зняття останнього state не шле update, крок показує помилку «Select at least one state or ZIP code — this program is active and can't receive leads without a target area.», а на BE лишається попереднє geo. (2) Чернетка (active: false) зберігає порожнє geo як раніше. (3) Клік по збереженому фільтру зі states без counties застосовує states фільтра, а не обнуляє вибір. (4) Активна програма без states/ZIP/top_cities показує «Action Required», заголовок «No target area selected», текст «This program can't receive leads until you select states or ZIP codes.» і кнопку «Add target area», що відкриває редактор. (5) Програма лише з counties або лише з порожніми/пробільними значеннями трактується так само. (6) Програми з придатним geo показують статус як раніше.
   - Рішення: «Придатне geo» визначається як на BE (AutobuyUtils.hasUsableGeoValues / activeGeoRule) — непорожні states, ZIP або top_cities > 0, а counties самі не рахуються. Один спільний хелпер використовується також для isSubscriptionActive у auto-match-subscription.store.ts. Поза скоупом: BE-валідація, автоматичне active: false, errorStateOr() на BE, дані 26 програм.
context: none
🔴 signals: —
❓ uncertainties: 3
   1. Де в порядку перевірок deriveAutomatchStatus() стоїть нова гілка відносно оплати/бюджету й майбутнього «Budget Reached» з ISTL-7791? (default: перед cancelled-fallback, після гілок оплати; узгодити з ISTL-7791 або робити послідовно)
   2. Чи «Add target area» відкриває редактор саме на кроці Target Area («ideally» у тікеті)? (default: пробувати відкрити на цьому кроці, інакше з початку редактора)
   3. Мокапа картки «Action Required» відсутня. (default: існуючий стиль issueTitle/issueBody, тексти дослівно з тікета)
design: мокапа немає, 0 QA-скріншотів, figma-лінків немає
PR: none — not started
completeness: all green
gate: NEEDED (3 відкриті невизначеності + ризик злиття з ISTL-7791 у deriveAutomatchStatus())
artifacts: work/ISTL-7793/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-09T09:51:12+00:00_

### 2026-10-08T13:52:17+03:00 — research gate decisions
Статус: робити ПОСЛІДОВНО після ISTL-7791 — порядок гілок deriveAutomatchStatus() визначаємо разом із «Budget Reached»; до того тікет чекає.
Кнопка «Add target area»: відкрити редактор одразу на кроці Target Area; не вийде — з початку редактора.
Картка «Action Required»: наявний стиль issueTitle/issueBody, тексти дослівно з тікета, мокап не просимо.

### 2026-10-08T14:18:07+03:00 — plan gate decisions
Статус: нова гілка no-target-area стоїть ПЕРЕД budget-reached (варіант A) — це знімає очікування на ISTL-7791.
Скоуп: шторка-підсумок (removeState/removeCounty) і ZIP-чіпи лишаються поза скоупом — підтверджено.
Фільтри: список збережених LeadFeed-фільтрів на кроці Target Area УВІМКНУТИ (розкоментувати), з завантаженням userFilters; AC3 перевіряється й у браузері.

### 2026-10-08T14:51:11+03:00 — plan gate decisions (round 2)
Адмін у чужій програмі: список збережених фільтрів НЕ завантажується і не показується.
e2e: тести можуть створювати власну чернетку програми і збережений фільтр без geo на ilya-wholesaler через API застосунку, з видаленням у teardown.

### 2026-10-09T12:50:00+03:00 — return from Dmytro Ovcharenko (PR #906 review, Slack DM)
Блок «Saved LeadFeed filters» на кроці Target Area НЕ ПОВИНЕН існувати — видалити повністю: розмітку (і закоментовану теж), завантаження userFilters, onFilterClick, parseSavedFilterGeo, стилі &--saved-filters. AC3 знімається; опис тікета зараз переписують (Мейс). Причина повернення: блок розкоментовано без запиту в тікеті, і він рендерився без відступів.
Решта скоупу (AC1, AC2, AC4–AC6: guard активної програми, картка Action Required, статус) лишається як затверджено.

## section: analysis
_updated: 2026-10-08T10:48:23+00:00_

### 3.1 Критичні сигнали
Немає: коментарів нема, changelog містить лише 3 переназначення (останнє Andrii Malamuzh → Ilya Bielov, 2026-10-08).
### 3.2 Конфлікти скоупу
Скоуп-конфлікту між AC і Notes немає. Ризик злиття: ISTL-7791 (Ready for BE, гілки ще нема) за припущенням змінює `deriveAutomatchStatus()` (AC 2 — «Budget Reached» для is_balance_exhausted) і, можливо, картку програми; цей тікет додає гілку active && !hasGeo у ту саму функцію. Порядок перевірок важливий, а паралельні гілки на dev затруть зміни одна одної — тікет сам радить одного виконавця або послідовність.
### 3.3 Декларація невизначеностей
❓ Де саме в порядку перевірок `deriveAutomatchStatus()` стоїть новий action-required відносно payment/budget-гілок і майбутнього «Budget Reached» з ISTL-7791 — (тікет лише попереджає про порядок). Recommendation: поставити перед cancelled-fallback, після гілок оплати; узгодити з ISTL-7791.
❓ Чи «Add target area» відкриває редактор саме на кроці Target Area — (у тікеті «ideally»). Recommendation: спробувати відкрити на кроці Target Area, інакше — на початку редактора.
❓ Мокапа немає для картки «Action Required» і тексту помилки кроку — (UI-тікет без дизайну). Recommendation: використати існуючий стиль issueTitle/issueBody картки, тексти з тікета дослівно.
### 3.4 Де живе контент
Весь зміст — у Description (контекст, скоуп, технічні нотатки, AC 1–6); кастомні поля порожні за змістом (Requirements: «Business/Stakeholder/Solution» — лише мітки). Вкладень і Figma немає. Правило «usable geo» взято з BE: `AutobuyUtils.hasUsableGeoValues` / `activeGeoRule` у ispeedtolead-be/modules/autobuy/autobuy.utils.js — читати з коду на Plan; такий самий hasGeo є в `isSubscriptionActive` у auto-match-subscription.store.ts (рекомендовано спільний хелпер).
### 3.5 Передісторія
Окремий пов'язаний тікет — ISTL-7791 (AutoMatch: Insufficient funds popup, Ready for BE), перетин лише по `deriveAutomatchStatus()`. Git: слідів тікета немає (decision NEW, 0 комітів, 0 PR). Тікет походить із аналізу прод-даних 2026-10-08: 26 активних програм без geo, у 22 власник сам очистив geo у візарді.

## section: slack-sweep
_updated: 2026-10-08T10:48:14+00:00_

searched: 2026-10-08T13:49:30+03:00
queries: "ISTL-7793" · "automatch cancelled"
results: 14 raw hits (1 за ключем, 13 за назвою)
threads: 0
### Згадки (нові → старі)
- ~ 2026-10-02 · #istl-changelog · **Yevhenii Lohinov**: реліз 18.17/18.18 — у AutoMatch setup постійний FAQ «How billing & pausing work» (TJ Serafini), мета — менше скасувань, більше пауз
- ~ 2026-08-27 · #istl-deploy · **Ilya Bielov**: ISTL-7520 на dev — wizard step 04 після Save and launch більше не блимає legacy FPM-екраном (прапорець isLeavingAfterLaunch у wizard store)
- ~ 2026-07-09 · #announcements · **Sergey Maystrenko**: реліз 17.43.0 — «[AutoMatch] Show Cancelled status label after permanent cancellation» (Sofiia Trokhymchuk, PB-273); саме ця логіка, схоже, і малює «Cancelled»
- ~ 2026-06-30 · #istl-deploy · **Dmytro Ovcharenko**: гілка PB-273-…-Show-Cancelled-status-label-after-permanent-cancellation змержена в dev
- ~ 2026-06-04 · #istl-deploy · **Ilya Bielov**: ISTL-7081 — admin cancel для auto-match шле disable_reason; toggle відкочується при dismiss

## section: summary
_updated: 2026-10-08T10:48:23+00:00_

→ Тікет — три FE-зміни навколо порожнього target area в активної AutoMatch-програми; ризик — конфлікт у deriveAutomatchStatus() з ISTL-7791.

Дизайну немає, тексти й AC дані дослівно; правило usable geo береться з BE autobuy.utils.js.

## section: description
_updated: 2026-10-08T10:48:23+00:00_

→ Опис самодостатній: контекст, 3 зміни, out of scope і 6 AC; BE-валідація та дані 26 програм свідомо поза скоупом.

## section: custom-fields
_updated: 2026-10-08T10:48:23+00:00_

→ Кастомні поля порожні (лише мітки Business/Stakeholder/Solution); вся вимога живе в описі.

## section: comments
_updated: 2026-10-08T10:48:23+00:00_

→ Коментарів немає, сигналів wait/revert немає.

## section: dev-panel
_updated: 2026-10-08T10:48:23+00:00_

→ Коментарів і PR немає — тікет свіжий, гілки ще нема, сигналів не видно.

## section: changelog
_updated: 2026-10-08T10:48:23+00:00_

→ Лише переназначення на Ilya Bielov 2026-10-08; змісту після створення не змінювали.

## section: related
_updated: 2026-10-08T10:48:23+00:00_

→ Пов'язано лише з ISTL-7791, перетин у deriveAutomatchStatus(); зв'язок у тікеті позначений як припущення.

## section: related:ISTL-7791
_updated: 2026-10-08T10:48:23+00:00_

→ ISTL-7791 (Ready for BE, гілки нема) імовірно правитиме ту саму функцію статусу; узгодити порядок гілок або робити послідовно.

## section: git
_updated: 2026-10-08T10:48:19+00:00_

→ слідів у git немає: нова гілка feature/ISTL-7793-automatch-active-programs-can-lose від origin/main, нічого продовжувати чи переносити.

## section: slack
_updated: 2026-10-08T10:48:19+00:00_

→ сам тікет у Slack не обговорювали; найближчий слід — PB-273 (17.43.0, Sofiia): мітка «Cancelled» після скасування — імовірне джерело хибного статусу.

Хіти за назвою фічі — це сусідні зміни AutoMatch (ISTL-7520, ISTL-7081, FAQ про паузу), рішень саме про втрату target area серед них немає.

## section: overall
_updated: 2026-10-08T10:48:50+00:00_

→ малий FE-фікс у двох місцях — guard у візарді + «Action Required» у deriveAutomatchStatus(); головне відкрите — порядок гілок статусу проти ISTL-7791.

ISTL-7791 ще Ready for BE і без гілки, тож конфлікту в git зараз нема — нова гілка вписується перед cancelled-fallback, після оплати.
Критерій «придатного geo» береться з BE (hasUsableGeoValues): states/ZIP/top_cities, counties самі не рахуються; один хелпер і для isSubscriptionActive.
Мокапа нема — існуючий стиль issueTitle/issueBody, тексти дослівно з тікета.
