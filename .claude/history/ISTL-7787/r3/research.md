---
ticket: ISTL-7787
generated: 2026-10-21T12:32:50+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-21T11:56:54+00:00_

ISTL-7787 · Task · FE In progress · Natalia Dirieieva → Ilya Bielov
parse: FULL (first parse)
title: Додати фільтр Year built до фільтрів Leadfeed
body: Додати фільтр Year built у Leadfeed під Years of ownership, з тим самим компонентом (Min/Max і слайдер) та значеннями, що в AutoMatch. Після релізу QA повернув тікет із дефектами спільного компонента діапазону.
   - Статус: Раунд r1 виконано (FE #909 → #918 → #936, змерджено 2026-10-19). Тікет повернуто 2026-10-21 (лейбл Reopen). Передісторія: рев'ю #909 (Dmitrovich2022) — «рік не можна надрукувати в Min/Max»; тікет блокує ISTL-7681. Повернення: Oleksii Vasylenko 2026-10-21 — Max усередині останнього скінченного бакета не включає відкритий бакет (Years of ownership: Max 40 → 50, URL без `50+`; Lot size: Max 15 → 20, без `20+`). Повернення: Oleksii Vasylenko 2026-10-21 — після Reset all filters у Min лишається 0, набір `2`, `5` дає `02`/`025`, потім клемп до 20.
   - Критерії приймання: 1) Фільтр Year built стоїть у Leadfeed прямо під Years of ownership, у тому ж стилі · 2) Стопи слайдера: <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+ · 3) Поля й слайдер поводяться точно як у Years of ownership.
   - Пул реквести: [#909](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/909) — перший FE PR: фільтр Year built · [#918](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/918) — після рев'ю: набір цифр по одній і крайні бакети · [#936](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/936) — тести клемпа на краях · BE: [be#920](https://github.com/iSpeedToLead/ispeedtolead-be/pull/920), [be#926](https://github.com/iSpeedToLead/ispeedtolead-be/pull/926), [monorepo#101](https://github.com/iSpeedToLead/istl-monorepo/pull/101) змерджені (#100 DECLINED)
context: 1 note(s) honored → research.md § analysis ### 🆕 Context judgment 2026-10-21T15:00:00+03:00
🔴 signals: QA 2026-10-21 (після релізу 19.10) — два відтворювані дефекти на спільному компоненті (відсікання відкритого бакета; Reset all лишає 0 / `025`); ці регресії не покриті сценаріями retro-1.
❓ uncertainties: 5
   1. Чи входять дефекти Years of ownership / Lot size у скоуп цього тікета (QA описав не на Year built)? (default: перевірити Year built і чинити у спільному компоненті)
   2. Що означає AC3 «exactly like Years of ownership», якщо еталон має баги? (default: уточнити в Natalia Dirieieva)
   3. Notes for DEV: `migrateLegacyYearBucket.js --apply` — чи застосовано, чи пов'язано з поверненням? (default: запитати Vladimir Timonin)
   4. Окремого макета немає, вимоги лише в скріншоті-мокапі до AC1 (default: звіряти зі скріншотом)
   5. Деплой BE (#920/#926/#101) на DEV/PROD невідомий (default: підтвердити перед e2e)
design: мокап: 34081_image-20261008-075636.png (All filters: Years of ownership + Year built + Who's living)
PR: #936 MERGED → dev · #918 MERGED → dev · #909 MERGED → dev (FE); BE #926, #920 MERGED → dev; monorepo #101 MERGED, #100 DECLINED → dev
completeness: all green
gate: NEEDED (🔴 повернення від QA · 5 відкритих невизначеностей · конфлікт скоупу Lot size)
artifacts: work/ISTL-7787/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-21T12:32:50+00:00_

### 2026-10-21T14:53:58+03:00 — retro-1
- Given слайдер Year built на `/leads` → More Filters / When користувач набирає `1920` у Min по одній цифрі й знімає фокус / Then після кожної клавіші поле показує набране (`1`, `19`, `192`, `1920`), а на blur payload починається з `1900-1950` без `1800-1900` — unit (уже в `267fd697f`: «Year built typed one digit at a time») + verify·e2e (клавіатурою, `pressSequentially`, у репо e2e) · AC3
- Given слайдер Year built / When набрано лише Max `2005` / Then `lead_details[year]` закінчується на `2000-2010` без `2010-2025`, а набраний Max `2010` і далі означає «без обмеження» — unit (уже в `267fd697f`) · AC3
- Given ручка min на `<1900` (boundary 0) / When поле відрендерилось / Then поле Min порожнє, а на стопі `1900` (boundary 1) показує `1900` — unit (уже в `267fd697f`) · AC2

### 2026-10-21T15:32:50+03:00 — plan gate decisions (r3)
- Max усередині останнього скінченного відра = без обмеження зверху (правило QA, як на prod до #918) — у ВСІХ range-секціях, включно з Year built. Скасовує п. 2 регресійного сценарію retro-1 (Max 2005 → без 2010-2025): тепер Max 2005 включає 2010-2025.
- Показана межа в полі (0 після ручки на закритому краї або обрізаного -5) очищується на focus: набір 2,5 → 25 → після Tab 20; клік без набору лишає поле порожнім, ручка на місці.

## section: analysis
_updated: 2026-10-21T11:54:36+00:00_

### 3.1 Критичні сигнали
- 🔴 Oleksii Vasylenko (QA), 2026-10-21 — після релізу 2026-10-19 (PR #936) повернув тікет двома дефектами: «Max усередині останнього скінченного бакета не включає відкритий бакет» (Max 40 → 50, URL без `50+`; Lot size — Max 15 → 20, без `20+`) та «після Reset all filters у Min Years of ownership лишається 0» (далі `02`, `025`, клемп до 20). Це повернення, а не новий скоуп.
- Обидва дефекти описані на Years of ownership і Lot size, а не на Year built, але AC3 вимагає, щоб Year built поводився «exactly like Years of ownership». Якщо спільний компонент `filters-range` зламаний, Year built успадковує дефекти.
- Статус «FE In progress», лейбл `Reopen`, асайні змінено на Ilya Bielov 2026-10-21.

### 3.2 Конфлікти скоупу
- Коментар QA просить виправити Lot size, який не є частиною цього тікета (Year built). Потрібне рішення людини: чинити спільний компонент у цьому тікеті чи окремою таскою.
- Конфлікту між AC і Notes for DEV немає. Сабтасків немає; ISTL-7681 (блокує) — окремий скоуп (живі лічильники фільтрів).

### 3.3 Декларація невизначеностей
❓ Чи входять дефекти Years of ownership / Lot size у скоуп ISTL-7787 — QA описав їх не на Year built. Recommendation: перевірити, чи Year built має ті самі симптоми, і виправити в спільному компоненті, не чіпаючи поведінку еталона без підтвердження.
❓ Що означає «exactly like Years of ownership», якщо еталон сам має баги (відкритий бакет відсікається) — AC3. Recommendation: уточнити в Natalia Dirieieva, чи еталон теж виправляється.
❓ Notes for DEV містить скрипт `migrateLegacyYearBucket.js --apply` (Vladimir Timonin, 2026-10-15) — незрозуміло, чи його вже застосовано на dev/prod і чи пов'язаний він із поточним поверненням. Recommendation: запитати Vladimir Timonin; у FE-плані не покладатися на нього.
❓ Макета немає (Figma 0), лише скріншот до AC1 і ISTL-7787-FE-IMPACT.md — вимоги в картинці є AC. Recommendation: звіряти зі скріншотом із підписів.
❓ Моноріпо PR #100 DECLINED, #101 MERGED, BE #920/#926 MERGED — деплой BE на DEV/PROD невідомий (slack-sweep порожній). Recommendation: підтвердити деплой перед e2e.

### 3.4 Де живе контент
Опис короткий; реальні вимоги — у полі Acceptance criteria (3 пункти, стопи слайдера `<1900 … 2010+`) та в єдиному коментарі QA 2026-10-21 (кроки відтворення). Notes for DEV — лише міграційний скрипт. Скріншот прив'язаний до AC #1.

### 3.5 Передісторія
Раунд r1: FE #909 (2026-10-09, feat) → рев'ю Dmitrovich2022: «Рік не можна надрукувати в Min/Max» → #918 (2026-10-14, fix: набір цифр по одній, крайні бакети) → #936 (2026-10-19, тести клемпа). BE: ispeedtolead-be #920, #926; моноріпо #100 (DECLINED) → #101. Тікет блокує ISTL-7681 (OpenSearch-лічильники). Користувацький контекст retro-1 уже має сценарії, покриті в `267fd697f`.

### 🆕 Context judgment 2026-10-21T15:00:00+03:00
Нотатка retro-1 (2026-10-21T14:53:58+03:00): «регресійні сценарії для Year built»: (1) набір `1920` по одній цифрі без `1800-1900` на blur; (2) Max `2005` → кінець `2000-2010` без `2010-2025`, Max `2010` = без обмеження; (3) boundary 0 — Min порожній, на `1900` показує `1900`. Висновок: сценарії відповідають AC2/AC3 і фіксу #918 (`267fd697f`); вони не покривають нових дефектів QA (Max у останньому скінченному бакеті й `+` бакет; Reset all → порожній Min; набір `2`, `5` → `025`). Рекомендую додати ці два сценарії в регресію. Нічого не змінював у Jira.

## section: slack-sweep
_updated: 2026-10-21T11:54:33+00:00_

searched: 2026-10-21T14:58:00+03:00
queries: "ISTL-7787" · "year built"
results: 40 (20 за ключем, 20 за назвою; людських — 8, решта боти Jira/GitHub)
threads: 1 (DM з Natalia, відповіді — у самому DM)
### Згадки (нові → старі)
- 2026-10-19 · DM: Ilya ↔ Dmytro Ovcharenko · **Ilya Bielov**: PR #936 у dev; лічильник «N leads in range» під Year built (range:year) не робили — віддано в ISTL-7681 Дмитра
- 2026-10-19 · DM: Ilya ↔ Vladimir Timonin · **Ilya Bielov**: просить прогнати на dev `migrateLegacyYearBucket.js --apply` (~750 лідів зі старим form.year, 2010+ їх не бачить); на prod — разом із релізом. Відповіді немає
- 2026-10-16 · DM: Ilya ↔ Natalia Dirieieva · **Natalia Dirieieva**: межовий рік лишаємо як є (варіант 1, «як в Автомачті»): «від 2000» не покаже будинок 2000 року; просить коментар у тікеті, щоб QA не заводило баг
- 2026-10-16 · DM: Vladimir ↔ Ilya · **Vladimir Timonin**: «Передал таск тебе. Бэкенд залил на Дев», що робити на фронті — у коментарі тікета
- 2026-10-13 · #istl-fe · **Dmytro Ovcharenko**: «шо по цій тасці? фронт готовий? бек чекаємо?» (тред 5 відповідей, до r2)
### Деплої (#alerts-product-dev)
- 2026-10-19 · DEV · frontend (dev-v1819/1820, 13:22–15:58) — 3 пости з ключем після мержу PR #936; текст постів порожній у пошуку
- 2026-10-16 · DEV · frontend / 2026-10-15 · DEV · monolith — пости з ключем (BE-частина на dev)

## section: summary
_updated: 2026-10-21T11:54:36+00:00_

→ Тікет повернуто після релізу #936: QA 2026-10-21 знайшов відсікання відкритого бакета та лишок 0 після Reset на спільному компоненті.

Дефекти описані на Years of ownership і Lot size; Year built успадковує їх лише через AC3 «exactly like».

## section: description
_updated: 2026-10-21T11:54:36+00:00_

→ Опис короткий і актуальний: Year built під Years of ownership, ті самі Min/Max і слайдер, що в AutoMatch.

## section: custom-fields
_updated: 2026-10-21T11:54:36+00:00_

→ AC3 «exactly like Years of ownership» тепер двозначний: еталон має баги; Notes for DEV про міграційний скрипт — BE-справа.

## section: comments
_updated: 2026-10-21T11:54:36+00:00_

→ Єдиний коментар QA від 2026-10-21 — це повернення після #936 (19.10) з двома відтворюваними дефектами, не про Year built напряму.

## section: dev-panel
_updated: 2026-10-21T11:54:36+00:00_

→ Усі 7 PR змерджені або відхилені (#100 DECLINED), три FE-раунди #909 → #918 → #936; нічого відкритого, а дефекти QA лишились.

## section: changelog
_updated: 2026-10-21T11:54:36+00:00_

→ Зміни полів давні (AC 2026-10-08, Notes for DEV 2026-10-15); найсвіжіше — перепризначення на Ilya 2026-10-21.

## section: attachments
_updated: 2026-10-21T11:54:21+00:00_

→ Мокап один і збігається з ТЗ; FE-Impact — наш власний звіт, не вхідна вимога.

Мокап показує лише десктоп-стан за замовчуванням: без станів із введеним значенням, помилок і мобільного вигляду; підписи під слайдером Year built — 1900…2010, краї <1900/2010+ окремо.

## section: git
_updated: 2026-10-21T11:54:44+00:00_

→ Продовжуємо ту саму гілку: 3 коміти в dev (PR #909/#918/#936), у main нема, живих PR нема — новий раунд лягає комітом поверх неї.

- Реалізовано: фільтр Year built (f09c3d6), набір року по цифрі й крайові бакети (267fd69), guard-спеки краю й очищення однієї сторони (a545248).
- Статус тікета FE In progress після мержу r2 → це третій раунд на тій самій гілці; новий PR знову → dev.

## section: slack
_updated: 2026-10-21T11:54:44+00:00_

→ Natalia 16.10 вирішила межовий рік лишити як в AutoMatch («від 2000» не покаже 2000) — це не баг; міграція старих лідів на dev у Vladimir без відповіді.

- Natalia просила коментар у тікеті, щоб QA не заводило межовий рік як баг — перевірити, чи він є.
- 19.10 Ilya попросив Vladimir прогнати migrateLegacyYearBucket.js --apply на dev (~750 лідів 2010+ не знаходяться) — відповіді немає; на prod — разом із релізом.
- Лічильник «N leads in range» під Year built віддано в ISTL-7681 (Dmytro) — не наш скоуп.
- Після мержу r2 скарг у Slack немає; деплої 19.10 на dev frontend згадують ключ.

## section: overall
_updated: 2026-10-21T11:55:18+00:00_

→ Третій раунд: QA 21.10 повернув дефекти спільного range-компонента (Max відсікає відкритий бакет, Reset лишає 0) — фікс у ньому, Year built разом.

1. 🔴 Повернення R3 (Oleksii Vasylenko): відтворено на Years of ownership і Lot size, не на Year built; компонент спільний, і його правили саме наші #918/#936 — найімовірніше, регресія наша. Перевірити й Year built (Max 2005 → чи є 2010+).
2. Межовий рік (2000 у «1990–2000») — рішення Natalia 16.10, не баг; не чіпати.
3. Міграція legacy year на dev — у Vladimir, без відповіді; не блокує FE.
4. Лічильник «N leads in range» під Year built — ISTL-7681, не наш скоуп.
Далі: гілка CONTINUE, /dev-retro --return для регресійного сценарію, потім план фіксу компонента.
