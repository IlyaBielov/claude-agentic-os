---
ticket: ISTL-7787
generated: 2026-10-16T12:01:25+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-16T11:16:19+00:00_

parse: FULL (first parse)
title: Add Year built filter to Leadfeed filters
body: Додати у фільтри Lead Feed фільтр «Year built» одразу під «Years of ownership», тим самим компонентом (Min/Max + слайдер) і з тими самими значеннями, що в AutoMatch.
   - Статус: FE #909 (2026-10-09) і фікс #918 (2026-10-14) змерджені в dev; BE #920 і monorepo #101 змерджені 2026-10-15/16 і задеплоєні на DEV (Slack); Vladimir Timonin передав тікет Іллі 2026-10-16. ISTL-7681 (OpenSearch-лічильники фільтрів) блокує цей тікет.
   - Критерії приймання: Фільтр «Year built» стоїть у Leadfeed під «Years of ownership» і стилізований так само · Стопи слайдера: <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+ · Поля вводу і слайдер поводяться як «Years of ownership».
   - Рішення: Dmytro Ovcharenko: «фронт готовий? бек чекаємо?» → Ilya (Slack, 2026-10-13): фронт ок, на беку потрібен тумблер `filter: true`, ще не тестувалось.
   - Пул реквести: [#909](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/909) — перший FE PR: Year built range-фільтр · [#918](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/918) — фікс після релізу: типізація ключів років, збереження крайніх відер · [#920](https://github.com/iSpeedToLead/ispeedtolead-be/pull/920) — BE · [#101](https://github.com/iSpeedToLead/istl-monorepo/pull/101) — monorepo BE (#100 відхилено)
context: none
🔴 signals: —  (🟡 FE-фікс #918 через 5 днів після релізу, без reopen/QA-коментаря — не повернення)
❓ uncertainties: 2
   1. Що саме FE має зробити в цьому раунді? Slack каже «в тикете оставил комментарий, что надо сделать на фронте», але в Jira коментарів 0, а єдина правка Vladimir (Notes for DEV, 2026-10-15) — BE-міграція migrateLegacyYearBucket.js, без FE-вказівки (default: протестувати фронт проти задеплоєного BE, зокрема `filter: true`, і уточнити у Vladimir)
   2. Чи застосовано міграцію `--apply` на dev/prod? (default: підтвердити у Vladimir перед тим, як вважати крайні відра робочими)
design: 1 мокап (вкладення 34081, AC #1): More filters, Year built з Min/Max і слайдером <1900–2010+; фігма-лінків немає
PR: FE #918 MERGED → dev · BE #101 MERGED → dev · BE #920 MERGED → dev · FE #909 MERGED → dev · #100 DECLINED
completeness: all green
gate: NEEDED (є 2 відкриті невизначеності)
artifacts: work/ISTL-7787/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-16T12:01:25+00:00_

### 2026-10-16T11:20Z — research gate
Скоуп: звірити FE з новим BE (контракт year, filter: true, крайні відра) на Plan; Vladimir питаємо паралельно.
Міграція: уточнити у Vladimir до Verify, що migrateLegacyYearBucket.js --apply запущено на dev.

### 2026-10-16T11:55Z — plan gate decisions
Міграція: для тесту — FE-мок стану після migrateLegacyYearBucket.js --apply (page.route), без читання спільних даних. Коли з задачею все буде добре — написати Vladimir, що --apply треба зробити на dev (замінює рішення research gate «уточнити до Verify»).
Засів FILTER-05: 400 «Publish window is closed» — тест у 🟤 SKIPPED через середовище, як у плані.

### 2026-10-16T12:00Z — plan gate decisions (2)
Лічильник: «N leads in range» під Year built додає Dmytro в ISTL-7681 (його гілка вже містить наш коміт); цей тікет його не робить — назвати у FE-Impact і Dmytro.
Межа 2000: Ilya питає Natalia, чи будинок 2000 року в 1990-2000 (як AutoMatch) прийнятний; FE не змінюється.
Перевірка: e2e на HEAD + одна ручна перевірка на задеплоєному DEV після мержу.

## section: analysis
_updated: 2026-10-16T11:15:20+00:00_

### 3.1 Критичні сигнали
Коментарів немає, reopen-ів немає (0 з 8 переходів статусу), слів-сигналів у тілі тікета немає. 🟡 Після релізу FE (PR #909, 2026-10-09) з'явився фікс-PR #918 (2026-10-14, «type years key by key and keep edge buckets in the Year built filter»), а BE змерджено лише 2026-10-15/16. Це не повернення за ознаками тікета (немає коментаря QA чи reopen), але доробка по тому самому фільтру — стежити, чи крайні відра (<1900, 2010+) працюють наскрізь.
### 3.2 Конфлікти скоупу
Немає. AC і опис узгоджені: фільтр під «Years of ownership», ті самі компонент і значення, що в AutoMatch. Пов'язаний ISTL-7681 (OpenSearch-лічильники фільтрів, Ready for test on dev) блокує цей тікет — фільтр має узгодитися з новою модалкою More Filters.
### 3.3 Декларація невизначеностей
❓ Чи застосовано міграцію `migrateLegacyYearBucket.js --apply` на dev/prod? — Notes for DEV (Vladimir Timonin, 2026-10-15) дає лише команди preview/apply, статусу виконання немає. Recommendation: підтвердити в BE перед тим, як вважати крайні відра робочими.
❓ Що зараз лишилось зробити по FE, якщо PR #909 і #918 змерджені, а статус «FE In progress»? — тікет переназначено на Ilya 2026-10-16 після мержу BE. Recommendation: звірити стан dev зі слайдером і BE-контрактом, потім ready for test.
❓ Мокапа немає — вимогу задає скріншот у AC #1 (image-20261008-075636.png), його читає jira-captions. Recommendation: брати значення з AC, вигляд — із Years of ownership.
### 3.4 Де живе контент
Опис і «Acceptance criteria» містять усе; «Notes for DEV» — про BE-міграцію, не про FE. «Requirements» — лише порожні заголовки (Business/Stakeholder/Solution).
### 3.5 Передісторія
Раніше це було два етапи: FE #909 (2026-10-09) → FE-фікс #918 (2026-10-14). BE: ispeedtolead-be #920 і istl-monorepo #101 змерджено, #100 відхилено (дубль). Пов'язаний ISTL-7681 (OpenSearch-лічильники) блокується цим тікетом. У git на гілці 2 коміти, обидва вже в dev.

### 🆕 Slack judgment 2026-10-16
Slack (DM Vladimir Timonin → Ilya, 2026-10-16): «Бэкенд залил на Дев, в тикете оставил комментарий, что надо сделать на фронте». У Jira коментарів немає (0/0); єдина правка від Vladimir — «Notes for DEV» 2026-10-15: команди `migrateLegacyYearBucket.js --dry-run` / `--apply`, тобто BE-міграція, а не FE-вказівка. Конкретного FE-завдання в тікеті НЕМАЄ — це невизначеність. Контекст зі Slack (#istl-fe, 2026-10-13, Ilya): фронт готовий, потрібен тумблер `filter: true` на беку, ще не тестувався; BE задеплоєно на DEV (monorepo dev-v357, monolith dev-v1098/v1100). Найімовірніше FE-завдання цього раунду — протестувати фронт проти задеплоєного BE (чи `filter: true` працює), але це припущення.
Виправлення 3.3: мокап є — вкладення 34081 (AC #1): секції More filters, нова Year built (Min/Max year, слайдер <1900–2010+ з підписами), під Years of ownership. Попередня «невизначеність 3 — мокапа немає» знята.

## section: slack-sweep
_updated: 2026-10-16T11:14:49+00:00_

searched: 2026-10-16T11:16:00Z
queries: "ISTL-7787" · "year built"
results: 32 raw hits (12 за ключем, 20 за назвою)
threads: 1
### Згадки (нові → старі)
- 2026-10-16 · DM: Vladimir Timonin → Ilya · **Vladimir Timonin**: передав таск Іллі — «Бэкенд залил на Дев, в тикете оставил комментарий, что надо сделать на фронте»
- 2026-10-15 · DM: Vladimir Timonin → Ilya · **Vladimir Timonin**: питає, чи Ілля нещодавно просив глянути цей таск (лінк на ISTL-7787)
- 2026-10-13 · #istl-fe · **Dmytro Ovcharenko**: «фронт готовий? бек чекаємо?» — у треді Ілля: фронт ок, треба тумблер `filter: true` на беку, ще не тестилось; Dmytro мержить задачу собі, ставить блок у своїй — 7787 має йти в прод першою
- ~ 2026-08-26 · DM: Oleksii Tupota → Ilya · **Oleksii Tupota**: «поле year_built» — ймовірно, джерело поля для фільтра
### Деплої (#alerts-product-dev)
- 2026-10-16 · DEV · monolith `dev-v1100` / frontend `dev-v1810..1813` — пост з ISTL-7787 у Tasks (о 13:37, за 14 хв до передачі таску)
- 2026-10-15 · DEV · monorepo `dev-v357` · monolith `dev-v1098` — BE-деплой з ISTL-7787 після рев'ю в #be-code-review
- 2026-10-09…10-14 · DEV · frontend `dev-v1785..1802` — FE-коміти #909 і #918

## section: summary
_updated: 2026-10-16T11:14:43+00:00_

→ Простий фільтр «Year built» уже в dev (FE #909, #918; BE #920, #101); лишилось підтвердити міграцію legacy-відер і стан слайдера.

## section: custom-fields
_updated: 2026-10-16T11:14:43+00:00_

→ Notes for DEV — це BE-міграція migrateLegacyYearBucket.js (--apply), а не FE; AC чіткі, Requirements порожні.

## section: comments
_updated: 2026-10-16T11:14:43+00:00_

→ Коментарів немає: жодного сигналу від QA чи рішень, усе тримається на AC і PR.

## section: dev-panel
_updated: 2026-10-16T11:14:43+00:00_

→ 4 змерджені PR (FE #909, #918; BE #920, #101) і відхилений дубль #100; FE-фікс #918 прийшов через 5 днів після релізу.

## section: changelog
_updated: 2026-10-16T11:14:43+00:00_

→ AC правили 2026-10-08 (додано скриншот), Notes for DEV — 2026-10-15; 0 reopen, тікет передали Ilya 2026-10-16.

## section: attachments
_updated: 2026-10-16T11:14:35+00:00_

→ Єдиний мокап показує Year built лише в десктопному стані, без мобільного, hover/error станів і без вказаних значень у полях; FE-IMPACT — наш власний документ.

## section: git
_updated: 2026-10-16T11:15:05+00:00_

→ продовжуємо **feature/ISTL-7787-add-year-built-filter-leadfeed**: #909 і #918 уже в dev, у main — ні; нова FE-робота ляже третім PR на ту саму гілку.

Обидва повернення від Dmytro (R1/R2 — рік не набирався) закрито комітом 267fd697f. Гілка чиста, dev-history немає, worktree уже існує.

## section: slack
_updated: 2026-10-16T11:16:35+00:00_

→ сьогодні Vladimir передав таск: бек на dev, «що робити на фронті» нібито в тікеті — але коментарів там 0; це нова робота, не баг у нашому коді.

13.10 у #istl-fe ми чекали тільки на тумблер filter: true на беку; Dmytro блокує свою задачу на 7787, тож 7787 має йти в прод першою. BE-деплой із ключем — monorepo dev-v357 (15.10) і monolith dev-v1100 (16.10).

## section: overall
_updated: 2026-10-16T11:16:07+00:00_

→ фіча вже в dev, бек задеплоєно; лишилось звірити FE з новим BE (filter: true на year, крайні відра після migrateLegacyYearBucket) — Jira FE-задачі не містить.

1. Vladimir у Slack каже, що лишив у тікеті FE-вказівку, але коментарів 0 (перевірено GET-ом о 11:16Z), а Notes for DEV описують лише BE-міграцію.
2. FE ховає секцію, поки filter: false (filters-more.component.ts:421), і жорстко тримає відкриті краї 1800-1900 / 2010-2025 (search-filters.utils.ts:47-55) — міграція відер може їх зламати.
3. Наступний крок: спитати Vladimir, що саме треба на фронті, і подивитись на dev, чи фільтр уже видно; дефектів після #918 ніхто не повідомляв.
