---
ticket: ISTL-7711
generated: 2026-10-26T08:52:01+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-20T06:47:59+00:00_

ISTL-7711 · Task · FE In progress · Dmytro Ovcharenko → Ilya Bielov
parse: FULL (first parse)
title: [Refactor&Optimization] Мертвий код і залежності: недосяжні файли, невикористані npm-пакети, semver-оновлення, мажори тулінгу, firebase 12, bookmarks-leads, непідключений новий код
body: Прибрати недосяжний код і непідключені блоки, вирішити долю маршруту bookmarks-leads та оновити залежності сімома малими PR.
   - Статус: PR #937 (MERGED у dev 2026-10-19, у main ще ні) виконав кроки 1–2 (коміти 984b3c1bf, 643332b76, 40a2d6f47) · кроки 3–7 без PR · продовження поверх ISTL-7622 (Done) · блокує ISTL-7712, ISTL-7713, ISTL-7717 · пов'язаний ISTL-7710 (спільний main-routing.module.ts)
   - Критерії приймання: 1) grep по кожному видаленому шляху — 0 живих збігів · 2) subscription-cards і micro-survey-widget — 0 збігів поза власними папками, рішення записано · 3) підтвердження продукту для /bookmarks-leads, якщо видалено — 404 · 4) zod, crypto-js, memoize-one прибрано, dist не змінився · 5) npm audit до/після для кожного PR з package.json · 6) patch ngx-material-timepicker застосовується на npm ci · 7) pre-commit запускає eslint і prettier · 8) push-сповіщення на testing-1 працюють · 9) розміри чанків не зросли · 10) npm ci, build:prod, lint і test зелені · 11) smoke на testing-1 (signup, issue-create, admin, event-balance-packages, subscription2, premium2, upsells, Amplitude, Uploadcare, driver.js, GrowthBook, socket, Intercom)
   - Рішення: у Out of scope лишаються auto-match-signup, lead-save-old, guarantee-details, ckeditor5, TS7
   - Пул реквести: [#937](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/937) — перший PR: видалено недосяжні компоненти, pipes, сервіси, інтерфейси та micro-survey-widget
context: none
🔴 signals: —
❓ uncertainties: 5
   1. Чи є зовнішній трафік на /bookmarks-leads? (default: спитати продукт, перевірити Amplitude/GA за 90 днів, маршрут не чіпати)
   2. Яке рішення по subscription-cards — підключити, залишити чи видалити? (default: з'ясувати автора через git log і записати в тікет)
   3. Eslint 10 і vitest 5 — у роботу чи deferred? (default: записати як deferred)
   4. Кроки 4–7 без PR, а статус «FE In progress» — як вести закриття? (default: окремі PR по кроках)
   5. Немає підтверджень smoke на testing-1 (критерії 8, 11) і npm audit до/після, а нумерація сабтасків у критеріях (55/58/59/44) не збігається з лінками. Що робити? (default: зафіксувати в тікеті)
design: мокапа немає, 0 QA-скріншотів (UI-змін тікет не передбачає; є лише FE-IMPACT.md)
PR: #937 MERGED → dev
completeness: all green
gate: NEEDED (5 відкритих невизначеностей)
artifacts: work/ISTL-7711/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-26T08:52:01+00:00_

### 2026-10-20T09:53:10+03:00 — рішення гейту Research
- /bookmarks-leads не чіпати, спитати продукт.
- subscription-cards: знайти автора (git log), спитати; код не чіпати.
- eslint 10 і vitest 5 — у раунд 2.
- Кроки 3–7 — на тій самій гілці, один PR → dev; audit до/після — у FE-IMPACT.

### 2026-10-20T10:31:18+03:00 — plan gate decisions
- ng update 22.2 окремим комітом; prettier-eslint@17 окремим комітом; vitest 5 лише якщо peer пускає.
- Доставку FCM на verify перевіряє Ilya (Send test message).
- grpc-js/protobufjs: overrides не додаємо, лише записуємо.
- Один PR → dev залишається.

### 2026-10-20T11:53:56+03:00 — review gate decisions
- AC9: знайти джерело росту бандла (stats.json), атрибутувати; рішення про прийняття — після.
- AC5: поріг 11/3 читається на фінальному дереві (after-step7).
- FLOW-06: verify пробує ще раз (headed/persistent context).

### 2026-10-20T13:17:08+03:00 — review gate r2
- AC9: ріст бандла від оновлень тікета прийнято за умови повної атрибуції (пакети + (app)); у FE-IMPACT і PR — як відступ від «unchanged or smaller».
- FLOW-06 лишається з channel: 'chrome'; в e2e-PR назвати вимогу.

### 2026-10-20T13:32:27+03:00 — review gate r3
- idb: прибрати дублі через overrides у package.json (дозволено саме для idb; grpc як і раніше без overrides).
- Доставку пушів перевіряє QA на testing-1 після деплою (замість відправки Ilya).

### 2026-10-26T10:55 — AC3 /bookmarks-leads
Sergey Maystrenko (Slack DM, 2026-10-26 10:04): «якщо немає у нас посилань, то прибирай»; Ilya: «+». Datadog RUM: 0 views за 30 днів. Рішення: прибрати маршрут /bookmarks-leads (стара URL → 404); /saved-leads і /saved-properties та UsersBookmarksComponent лишаються (вони живі). Раунд 3 на тій самій гілці.

## section: analysis
_updated: 2026-10-20T06:47:23+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів у тікеті 0, повернень (reopen) 0, QA-зауважень після шипу PR #937 (2026-10-19) немає — це не повернення.

### 3.2 Конфлікти скоупу
Явних конфліктів немає. Є ризики перетину файлів: крок 3 редагує `main-routing.module.ts` разом з ISTL-7710 (Code review) — мерджити послідовно; крок 7 чіпає `main.component.ts`. Критерії приймання 5 посилаються на «sub-task 58/59/44», а 1 — на «sub-task 55»: нумерація сабтасків у тікеті не відповідає жодному лінку, її треба звірити вручну.

### 3.3 Декларація невизначеностей
❓ Чи є зовнішній трафік на `/bookmarks-leads` (листи, support, Intercom)? — «Do not remove without confirmation», кроку 3 і критерію 3. Recommendation: спитати продукт і перевірити Amplitude/GA за 90 днів; до відповіді маршрут не чіпати.
❓ Яке рішення по `subscription-cards` — підключити, залишити чи видалити? — коміти PR #937 згадують лише micro-survey-widget. Recommendation: з'ясувати автора через git log і записати рішення в тікет.
❓ Eslint 10 і vitest 5 — взяти в роботу чи відкласти? — відкрите питання до FE lead. Recommendation: записати як deferred.
❓ Кроки 4–7 (npm-пакети, semver, lint-staged 17, firebase 12) не мають PR — PR #937 покриває лише кроки 1–2; чи тікет закривати частинами? Recommendation: вести кроки окремими PR, статус не міняти до завершення.
❓ Smoke на testing-1 (критерії 8, 11) і запис npm audit до/після — підтверджень у тікеті немає. Recommendation: зафіксувати результати в тікеті.

### 3.4 Де живе контент
Опис порожнім не є: уся специфікація в `## Description` (кроки 1–7, Out of scope, Technical notes). Критерії приймання — в окремому полі Acceptance criteria (11 пунктів). Вкладення `ISTL-7711-FE-IMPACT.md` завантажено нами при шипі.

### 3.5 Передісторія
ISTL-7622 (Done) уже прибрав angular2-text-mask, @firebase/messaging і MyHammerConfig; ISTL-7639 зафіксував Amplitude exact; PB-123 — auto-match-signup, живий, не чіпати. Гілка `feature/ISTL-7711-…` має коміти `984b3c1bf`, `643332b76`, `40a2d6f47` (компоненти/pipes, micro-survey-widget, сервіси/інтерфейси), змерджені в dev через PR #937, у main ще ні. Блокує ISTL-7712, 7713, 7717.

## section: slack-sweep
_updated: 2026-10-20T06:47:21+00:00_

searched: 2026-10-20T06:50:00Z
queries: "ISTL-7711" · "dead code firebase"
results: 8 raw hits (8 за ключем, 0 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-15 · DM: Ilya Bielov ↔ Natalia Dirieieva · **Ilya Bielov**: просить рішення по ISTL-7689 (імена в чаті тікета рефанду); лінк на ISTL-7711 у повідомленні — побічний, рішень по цьому тікету немає
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план розподілу задач серії Refactor&Optimization між Ilya та Andrii (7711 у переліку)
### Деплої (#istl-deploy)
- 2026-10-19 · DEV · ispeedtolead-fe · Github Actions — деплой із ISTL-7711 у Tasks in this deploy (після мержу PR #937)

## section: summary
_updated: 2026-10-20T06:47:23+00:00_

→ PR #937 закрив кроки 1–2 (мертвий код, micro-survey) у dev; кроки 3–7 (маршрут, npm, firebase 12) ще без PR, а статус «FE In progress».

## section: description
_updated: 2026-10-20T06:47:23+00:00_

→ Опис — це план із 7 кроків-PR; кроки 1–2 виконані, решта чекає на рішення продукту та порядок package.json.

## section: custom-fields
_updated: 2026-10-20T06:47:24+00:00_

→ 11 критеріїв приймання, але нумерація сабтасків (55, 58, 59, 44) не збігається з лінками; перевір перед закриттям.

## section: comments
_updated: 2026-10-20T06:47:24+00:00_

→ Коментарів немає: жодних QA-повернень після шипу 2026-10-19, але й підтверджень по bookmarks-leads та smoke теж.

## section: dev-panel
_updated: 2026-10-20T06:47:24+00:00_

→ Один PR #937 (MERGED у dev, не в main) покриває лише кроки 1–2; для 3–7 PR немає.

## section: changelog
_updated: 2026-10-20T06:47:24+00:00_

→ Зміни лише від автора: опис і критерії відредаговано 2026-09-29, reopen немає; змін скоупу після цього не було.

## section: attachments
_updated: 2026-10-20T06:47:11+00:00_

→ Єдине вкладення — наш власний FE-impact звіт (PR #937), не вхідний матеріал: мокапів чи QA-шотів немає, будувати нема з чого.

Звіт описує лише раунд 1 (146 файлів); решта тікета (bookmarks-leads, npm, firebase 12) — пізніші раунди.

## section: git
_updated: 2026-10-20T06:47:27+00:00_

→ Раунд 1 (PR #937, 3 коміти) уже в dev, не в main — новий раунд продовжує ту саму гілку feature/ISTL-7711-… комітами поверх.

- Гілка одна, у dev з 2026-10-19; rebase на origin/main заборонений, конфлікти з dev — у merge-коміті.
- Суб'єкти комітів: видалені недосяжні компоненти/пайпи, micro-survey coupon-club, невживані сервіси й хелпери — решта пунктів назви (npm, semver, tooling majors, firebase 12, bookmarks-leads) у комітах не видно.

## section: slack
_updated: 2026-10-20T06:47:27+00:00_

→ Поза Jira про тікет нічого не вирішували; деплой у DEV 2026-10-19 підтверджує, що раунд 1 на dev, скарг після нього немає.

- DM з Natalia 2026-10-15 стосується ISTL-7689, лінк на 7711 — побічний.

## section: overall
_updated: 2026-10-20T06:47:51+00:00_

→ Раунд 2 тікета: кроки 1–2 уже в dev (PR #937), лишаються кроки 3–7 — пакети, semver, тулінг, firebase 12 і рішення по /bookmarks-leads та subscription-cards.

1. /bookmarks-leads — потрібне слово продукту; без нього маршрут не чіпаємо.
2. subscription-cards — підключити / залишити / видалити, рішення записати в тікет.
3. Обсяг раунду: які з кроків 3–7 беремо зараз і чи eslint 10 / vitest 5 — deferred.
Далі: гейт по цих питаннях, потім worktree на тій самій гілці й /dev-plan.
