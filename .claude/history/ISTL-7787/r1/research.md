---
ticket: ISTL-7787
generated: 2026-10-09T07:59:07+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-09T07:30:30+00:00_

ISTL-7787 · Task · FE In progress · Natalia Dirieieva → Ilya Bielov
parse: FULL (first parse)
title: Add Year built filter to Leadfeed filters
body: Додати у фільтри Leadfeed фільтр «Year built» одразу під «Years of ownership», з тим самим компонентом (Min/Max-інпути + range-слайдер) і тими самими значеннями років, що в AutoMatch.
   - Статус: тікет створено 2026-10-08, гілки/PR/комітів немає (git.md: NEW) · зв'язаних тікетів немає · передісторія — компонент і значення беремо з AutoMatch та з фільтра Years of ownership
   - Критерії приймання: Фільтр Year built стоїть у фільтрах Leadfeed прямо під Years of ownership і стилізований так само · Стопи слайдера: <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+ · Інпути та слайдер Year built поводяться точно як у Years of ownership
context: none
🔴 signals: —
❓ uncertainties: 3
   1. Чи підтримує бекенд пошуку лідів фільтр за роком побудови (поле, назви min/max параметрів)? (default: звірити з кодом у Plan; якщо нема — зупинитися й спитати)
   2. Як трактувати крайні стопи «<1900» і «2010+» у значеннях min/max запиту? (default: повторити логіку AutoMatch/Years of ownership)
   3. Чи потрібна синхронізація з URL/збереженими пошуками, як у Years of ownership? (default: так, наслідувати повністю)
design: мокапа Figma немає, 1 скриншот AC (його читає jira-captions)
PR: none — not started
completeness: all green
gate: NEEDED (3 відкриті невизначеності)
artifacts: work/ISTL-7787/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-09T07:59:07+00:00_

### 2026-10-09T10:33:03+03:00 — research gate
1. Бек: звірити year_built у коді на Plan; нема — стоп і BE-ask.
2. Крайні стопи «<1900» / «2010+» — як в AutoMatch.
3. URL і збережені пошуки — наслідувати Years of ownership повністю.

### 2026-10-09T10:59:07+03:00 — plan gate decisions
1. Бекенд: чекати на бек — FE НЕ читає year повз filter: false; BE-ask = filter: true на year у utils/leadParams.js. Секція з'являється лише коли бек віддає year як фільтр. Verify до того — на локально пропатченому BE-чекауті.
2. Слайдер: відкриті краї в спільному парсері бакетів (bucketRange, withOpenEdges), шкала 1900…2010.
3. Спек: розширити три живі вимоги (п'ять діапазонів, відкритий початок) — MODIFIED без регресії.

## section: analysis
_updated: 2026-10-09T07:29:44+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів нема (0/0), reopen-ів нема, у Slack-sweep порожньо.

### 3.2 Конфлікти скоупу
Немає. Опис («той самий компонент і ті самі значення, що в AutoMatch») і AC («поводяться точно як Years of ownership») узгоджені між собою.

### 3.3 Декларація невизначеностей
❓ Чи підтримує бекенд пошуку лідів фільтр за роком побудови (поле і назви параметрів min/max)? — у тікеті про BE нічого, зв'язаних тікетів і PR немає. Recommendation: у Plan звірити з кодом BE/пошуку; якщо параметра нема — зупинитися й спитати.
❓ Як трактувати крайні стопи «<1900» і «2010+» у значеннях min/max запиту? — AC перелічує лише підписи стопів. Recommendation: повторити логіку AutoMatch (там ті самі значення) і Years of ownership.
❓ Чи потрібна синхронізація фільтра з URL/збереженими пошуками, як у Years of ownership? — AC каже «exactly like», але не уточнює. Recommendation: так, наслідувати Years of ownership повністю.

### 3.4 Де живе контент
Опис порожнього не має, але вимоги — у кастомному полі Acceptance criteria (3 пункти). Скриншот 34081 прив'язаний до AC #1 — це, ймовірно, мокап; його читає jira-captions. Figma-лінків немає.

### 3.5 Передісторія
Нова фіча на основі існуючих компонентів: AutoMatch (значення років і компонент Min/Max + слайдер) та фільтр Years of ownership у Leadfeed. Зв'язаних тікетів, PR і комітів немає (git.md: decision NEW).

## section: slack-sweep
_updated: 2026-10-09T07:31:18+00:00_

searched: 2026-10-09T07:36:00Z
queries: "ISTL-7787" · "year built" filter
results: 13 (1 за ключем — DM бота Jira, відкинуто; 12 за назвою, з них 7 людських)
threads: 0
### Згадки (нові → старі)
- ~ 2026-08-26 · DM: Ilya Bielov → Oleksii Tupota · **Ilya Bielov**: баг-репорт по ISTL-7443 — Year built у MyCRM не фільтрував, бек ігнорував `GET /orders/all?year_built=1900-1950,2010-2025`; відтоді в ispeedtolead-be це виправлено (`776023fbb` «add year_built filter to orders query»)
- ~ 2026-08-20 · DM: Danylo Lozenko → Ilya Bielov · **Danylo Lozenko**: шле лінк на свій QA-коментар у ISTL-7443 (Year built для MyCRM)
- ~ 2026-07-22 · #announcements · **Sergey Maystrenko**: реліз 17.45.0 включає «[MyCRM] Add Year built filter to orders» — Year built уже живе в MyCRM-ордерах; Leadfeed — наступне місце
### Прод-помилки (#production-errors, звіт 2026-10-09)
- `500` ×11/24 год · monolith `POST /api/leads/all` — ендпоінт стрічки лідів, яку фільтрує цей тікет; p50 86 с — таймаут, не краш (кардинальність клієнтів Datadog не віддав)

## section: summary
_updated: 2026-10-09T07:29:45+00:00_

→ Малий FE-таск: клонувати Years of ownership під Year built зі стопами з AutoMatch; ризик — чи бекенд приймає фільтр за роком.

## section: description
_updated: 2026-10-09T07:29:45+00:00_

→ Опис дублює AC: нового компонента нема, лише повторне використання з AutoMatch.

## section: custom-fields
_updated: 2026-10-09T07:29:45+00:00_

→ Уся вимога в Acceptance criteria (3 пункти); BE-контракт фільтра не описаний.

## section: comments
_updated: 2026-10-09T07:29:45+00:00_

→ Коментарів нема — жодних уточнень чи змін скоупу.

## section: dev-panel
_updated: 2026-10-09T07:29:45+00:00_

→ PR і гілок нема, роботу ще не почато в git.

## section: changelog
_updated: 2026-10-09T07:29:45+00:00_

→ Natalia двічі правила AC 2026-10-08 (додала скриншот), зміст стопів не змінювався.

## section: attachments
_updated: 2026-10-09T07:29:38+00:00_

→ Один мокап дає лише дефолтний стан «Year built»: шкала нерівномірна (<1900, далі кроки по 10 років, 2010+), станів із введеними значеннями й помилок немає.

Слайдер Year built має поділки 1900–2010 по 10 років, а AC перелічує 1980, 1990, 2000, 2010 — відповідність міток до кроків слайдера треба уточнити. Мобільного стану нема.

## section: related
_updated: 2026-10-09T07:29:45+00:00_

→ Зв'язаних тікетів нема; опертися лише на AutoMatch і Years of ownership у коді.

## section: git
_updated: 2026-10-09T07:31:18+00:00_

→ Гілки немає — NEW від origin/main, feature/ISTL-7787-add-year-built-filter-leadfeed; FE не починали, бек-аналог для MyCRM уже є (776023fbb).

Жодного коміту, PR чи гілки з ключем; worktree-setup.sh створить гілку від origin/main. Бек-боку ISTL-7443 (year_built для ордерів) змержено в ispeedtolead-be — зразок формату параметра для Plan.

## section: slack
_updated: 2026-10-09T07:31:18+00:00_

→ Про 7787 у Slack ще не говорили; ~-хіти — це ISTL-7443 (Year built у MyCRM, реліз 17.45.0): бек спершу ігнорував year_built, виправлено 776023fbb.

Урок із 7443: FE здавав параметр правильно, а бек його не читав — фільтр виглядав робочим і нічого не робив. Для Leadfeed треба те саме перевірити ДО реалізації: у controllers/leads.js параметра year_built немає, search-service тут не викачаний.
Прод: POST /api/leads/all дає 11 п'ятисоток за добу з p50 86 с — таймаути пошуку, не пов'язані з FE-фільтром, але verify ходитиме саме цим ендпоінтом.

## section: overall
_updated: 2026-10-09T07:31:18+00:00_

→ Тікет — копія фільтра з AutoMatch/Years of ownership; єдине реальне відкрите — чи бек пошуку лідів (POST /leads/all, search-service) читає year_built.

1. Бек. Ордери приймають year_built як рядки-бакети (1900-1950,2010-2025) з ISTL-7443; у routes/leads.js такого параметра немає, search-service не викачаний. Plan звіряє з кодом; нема — стоп і BE-ask, не імітувати фільтр на FE.
2. Крайні стопи «<1900» і «2010+» — узяти рівно з AutoMatch (там 1800-1900 для before 1900), як каже дефолт невизначеності 2.
3. URL / збережені пошуки — наслідувати Years of ownership повністю (дефолт 3), перевірити у verify.
Наступний крок: /dev-workspace ISTL-7787, гілка feature/ISTL-7787-add-year-built-filter-leadfeed від origin/main.
