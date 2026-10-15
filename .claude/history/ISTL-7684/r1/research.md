---
ticket: ISTL-7684
generated: 2026-10-14T07:01:59+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-14T06:19:15+00:00_

ISTL-7684 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: Remove inactive lead sources from filters and clean them up in saved filters
body: Потрібно перевести фільтр Source (LeadFeed, MyCRM) і адмінську сторінку Categories з хардкодного списку на `enums.lead_sources` з бекенду. BE-частина (PR #890) уже змержена в dev.
   - Статус: BE змержено 2026-10-06; QA на dev 2026-10-13 пройшов 15 з 18 перевірок. Передісторія: SMS додано в ISTL-7651, хибну порожнечу фільтрів виправлено в ISTL-7683 (обидва Done). FE-комітів і гілок за ключем немає.
   - Критерії приймання: 1) фільтр Source показує лише активні джерела на LeadFeed і MyCRM; 2) нове джерело з BE (як SMS) з'являється без змін FE; 3) після скрипта жоден збережений фільтр не посилається на неактивне джерело, кількість залогована (AC3 QA підтвердив).
   - Проблема: Categories (`category.component.ts:161`) кличе видалений `GET /api/settings/sources` → 404; список Source порожній, «Create source» неактивна, у наявної категорії порожня назва.
   - Варіанти фіксу: перевести Categories на `enums.lead_sources` з дедуплікацією `[...new Set(lead_sources.map(s => s.source))]` і видалити `getSources()` з `settings.service.ts:204`. Значення в `?source=` має бути точним за регістром, через кому.
   - Рішення: порожні фільтри після скрипта видаляються (Vladimir Timonin), копія зберігається в logs (QA підтвердив).
   - Пул реквести: [#890](https://github.com/iSpeedToLead/ispeedtolead-be/pull/890) — перший BE-PR: джерела з SOURCES, SMS додано, /settings/sources видалено, скрипт чистки збережених фільтрів.
context: none
🔴 signals: QA Karmanov.artem0102 (2026-10-13): Categories в адмінці 404 на /settings/sources; реліз-порядок — FE до або разом із BE (Vladimir Timonin, 2026-10-01).
❓ uncertainties: 2
   1. Чи включати optional-місця `coupon-edit.component.ts:87` і `lead-edit.component.ts:130`, які поза AC BE (SMS там не з'явиться)? (default: так, якщо людина погодить — дешеве однотипне перемикання)
   2. Статус «FE In progress» і QA вже дивився фільтри на dev, а за ключем FE-гілок і комітів немає — чи AC1/AC2 уже в main/dev? (default: перевірити `leads-filters.component.ts:158` і `filters-more.component.ts:148` перед планом)
design: Мокапа немає, QA-скріншотів немає (вкладень 0).
PR: #890 MERGED → dev (BE, ispeedtolead-be)
completeness: all green
gate: NEEDED (🔴 баг QA на Categories + 2 відкриті невизначеності)
artifacts: work/ISTL-7684/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-14T07:01:59+00:00_

### 2026-10-14T09:21:00+03:00 — research gate
Скоуп: Categories і фільтри (фільтри Source — якщо в dev ще не переведені; планувальник перевіряє).
Додатково: coupon-edit.component.ts:87 і lead-edit.component.ts:130 теж переводимо на lead_sources.

### 2026-10-14T10:01:59+03:00 — user (mid-verify)
PR для e2e-тестів у цій задачі відкривати не потрібно (на /dev-merge — без «PR тестів»).

## section: analysis
_updated: 2026-10-14T06:18:30+00:00_

### 3.1 Критичні сигнали
🔴 Karmanov.artem0102 (QA, 2026-10-13, <7д): сторінка адмінки Categories ламається — `category.component.ts:161` кличе `SettingsService.getSources()` → `GET /api/settings/sources` → 404 (ендпоїнт видалено в BE PR #890). Список Source порожній, «Create source» неактивна, у існуючої категорії порожня назва. Це не кеш (підтверджено двома прогонами). QA: 15 з 18 перевірок пройшли.
🟠 Vladimir Timonin (2026-10-01): реліз-порядок — FE має вийти до або разом із BE, інакше Categories ламається одразу після деплою BE. BE PR #890 уже MERGED у dev.

### 3.2 Конфлікти скоупу
Формально AC (1–3) не згадують Categories, а коментар BE називає її «required, otherwise broken». Конфлікту немає, але реальний скоуп ширший за AC. Пункти 6 (coupon-edit, lead-edit) — «optional, outside AC»; рішення за людиною. QA згадує «AC4/AC5» (адмін, точний пошук), яких у описі немає — нумерація QA не збігається з тікетом.

### 3.3 Декларація невизначеностей
❓ Чи включати coupon-edit.component.ts:87 і lead-edit.component.ts:130 (теж `LeadSources.sources`, SMS там не з'явиться) — BE позначив optional, поза AC. Recommendation: так, дешеве однотипне перемикання, але лише якщо людина погодить; інакше окремо не заводити, а зазначити.
❓ Порожні фільтри після скрипта — в описі «TBD», у BE-коментарі вирішено «видаляється», QA підтвердив резервну копію в logs. Це BE-частина; Recommendation: вважати вирішеним.
❓ Статус «FE In progress», але git.md: 0 гілок/комітів, FE-коміти відсутні, а QA вже перевіряв «на dev» фільтри LeadFeed/MyCRM як готові. Незрозуміло, де живе FE-код для AC1/AC2 (чи не змержено окремо/іншою гілкою не за ключем). Recommendation: перевірити в `origin/main`/`dev`, чи `enums.lead_sources` уже використовується у leads-filters.component.ts:158 і filters-more.component.ts:148, до плану.

### 3.4 Де живе контент
Опис дає скоуп і AC; реальні FE-завдання — у коментарі Vladimir Timonin (файли й рядки, дедуплікація `[...new Set(lead_sources.map(s => s.source))]`, точний регістр значення в `?source=`, Categories). Баг-репорт QA — в коментарі від 2026-10-13. Кастомні поля: лише Notes for DEV (команда запуску скрипта) — BE-інфо.

### 3.5 Передісторія
ISTL-7651 (Done) додав SMS як нове джерело; ISTL-7683 (Done) — фікс хибних порожніх результатів фільтрів (QA підтвердив, що не відтворюється). BE-частина — PR #890 (MERGED у dev, 2026-10-06). Git-контексту FE немає.

## section: slack-sweep
_updated: 2026-10-14T06:18:30+00:00_

searched: 2026-10-14T09:19:00+03:00
queries: "ISTL-7684" · "inactive lead sources filters"
results: 24 raw hits (4 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-13 · DM: Vladimir Timonin ↔ Ilya Bielov · **Vladimir Timonin**: просить завтра глянути ISTL-7684 і коментар Артема за результатами тестування — «Там нужен фикс на фронте»
### Деплої (#alerts-product-dev)
- 2026-10-06 · DEV · сервіс у пошуку не видно (пост між frontend dev-v1759 і dev-v1760; того ж дня о 16:55 бот у #be-code-review теж згадав ключ) — ISTL-7684 у Tasks in this deploy

## section: summary
_updated: 2026-10-14T06:18:30+00:00_

→ BE змержено (PR #890), QA лишив один 🔴 баг: Categories в адмінці б'є у видалений /settings/sources (404); решта FE-скоупу — за коментарем BE.

Тікет формально про фільтри, а реальний ризик — Categories з коментаря Vladimir, якої немає в AC. Статус «FE In progress», але FE-комітів за ключем немає — спершу перевірити, що вже є в main/dev.

## section: description
_updated: 2026-10-14T06:18:30+00:00_

→ Опис дає скоуп і 3 AC, але Categories і дедуплікація джерел там відсутні — вони лише в коментарі BE.

## section: comments
_updated: 2026-10-14T06:18:30+00:00_

→ Два коментарі = весь FE-скоуп (Vladimir, 2026-10-01) і єдиний баг QA (2026-10-13): Categories 404 на /settings/sources.

## section: dev-panel
_updated: 2026-10-14T06:18:30+00:00_

→ Лише BE PR #890 MERGED у dev; FE-PR немає, а BE-реліз ламає Categories без FE.

## section: changelog
_updated: 2026-10-14T06:18:30+00:00_

→ Опис правили 3 рази 09-30/10-01, а Notes for DEV — шлях скрипта змінено 10-06 на modules/user_filters/scripts/; у 'TBD' про порожні фільтри BE вирішив видаляти.

## section: related
_updated: 2026-10-14T06:18:30+00:00_

→ ISTL-7683 і ISTL-7651 Done — контекст, не блокери: SMS уже в BE, фікс хибної порожнечі QA підтвердив.

## section: related:ISTL-7683
_updated: 2026-10-14T06:18:31+00:00_

→ Done; QA перевірив — хибна порожнеча фільтрів не відтворюється, нових дій не потрібно.

## section: git
_updated: 2026-10-14T06:18:41+00:00_

→ у FE слідів ключа немає — гілку **feature/ISTL-7684-remove-inactive-lead-sources-from** ріжемо з нуля від origin/main, хоча статус уже FE In progress.

Статус і QA-коментар кажуть, що фільтри LeadFeed/MyCRM уже на новому списку джерел, а комітів із ключем немає. Ця частина, схоже, їхала під іншим ключем (можливо, ISTL-7683) — планувальнику варто знайти її в dev, перш ніж переписувати.

## section: slack
_updated: 2026-10-14T06:18:41+00:00_

→ Vladimir Timonin 13.10 у DM: за коментарем Артема з тестування потрібен фікс на фронті — тікет повернувся з QA на FE.

6.10 ключ був у деплої на dev (і в боті #be-code-review того ж дня) — BE-частину, ймовірно, вже викатили. За назвою фічі інших розмов немає.

## section: overall
_updated: 2026-10-14T06:19:01+00:00_

→ тікет повернувся з QA: Categories в адмінці б'є 404 на видалений /api/settings/sources — це обов'язковий FE-фікс, решта AC під питанням.

1. Categories (category.component.ts:161) → enums.lead_sources з дедуплікацією, getSources() прибрати — це те, чого чекає Vladimir Timonin.
2. У origin/main FE ще не читає lead_sources, а комітів із ключем немає: на Plan перевірити, чи фільтри LeadFeed/MyCRM уже перевели в dev під іншим ключем, чи це теж наш скоуп.
3. coupon-edit / lead-edit — поза AC, вирішує людина.
BE #890 уже на dev з 6.10, тож Categories зламана на dev просто зараз — фікс терміновий.
