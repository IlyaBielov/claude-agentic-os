---
ticket: ISTL-7793
generated: 2026-10-13T11:14:46+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-13T11:11:00+00:00_

ISTL-7793 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: AutoMatch: active programs can lose their target area and look "Cancelled"
body: Потрібно не дати активній AutoMatch-програмі втратити target area та показати для неї «Action Required» замість «Cancelled». Це раунд 2 після релізу: BE змержено, FE має доробки.
   - Статус: FE PR #906 змержено в dev 2026-10-09 (6f49bd362 — guard, f247812a2 — прибрано блок збережених фільтрів). 12.10 тікет повернувся: є BE-хендофф і прохання викреслити AC 3. Поряд іде ISTL-7791, який правит той самий automatch-status.ts.
   - Критерії приймання: активна програма без states/ZIP/top_cities не автозберігає порожній geo і показує помилку «Select at least one state or ZIP code — this program is active and can't receive leads without a target area.». Драфт зберігається як раніше. Картка показує «No target area selected» і кнопку «Add target area». Програма лише з counties або blank поводиться так само. Програми з geo лишаються без змін. AC 3 (saved filters) неможливо перевірити, тому просять його викреслити.
   - Рішення: BE повертає 400 `target_area_required`, а store уже показує message як step error.
   - Пул реквести: [#906](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/906) — перший FE PR (guard і видалення блоку фільтрів); [#913](https://github.com/iSpeedToLead/ispeedtolead-be/pull/913) — BE-1, змержено; [#912](https://github.com/iSpeedToLead/ispeedtolead-be/pull/912) — відхилено, той самий branch.
context: none
🔴 signals: Повернення від Vladimir Timonin 2026-10-12 — AC 3 неможливо перевірити, бо блоку збережених фільтрів немає (f247812a2). Vladimir Timonin 2026-10-12 — BE просить FE-доробки: guard `sub.active || sub.autorestart` в updateTargetArea, скидання ZIP-поля після 400, а analytics `geoSaved` не має спрацьовувати при відмові BE.
❓ uncertainties: 4
   1. Чи входять BE-доробки (paused+autorestart, ZIP reset, analytics) у скоуп раунду? (default: так для п.2–4, п.5 «optional» пропустити)
   2. Яка FE-гілка: feature/…-can-lose (у dev, 2 коміти) чи порожня ISTL-7793-AutoMatch-active-programs-can? (default: перша)
   3. AC 3 і Scope п.2 викреслені лише в коментарі, а в описі ні — що робити? (default: не реалізовувати, чекати викреслення від Sergey)
   4. Чи може мобільний застосунок отримати той самий 400? (default: лише зафіксувати, поза скоупом)
design: Мокапа немає, 0 QA-скріншотів (є FE-IMPACT.md).
PR: FE #906 MERGED → dev · BE #913 MERGED → dev · BE #912 DECLINED
completeness: all green
gate: NEEDED (🔴 повернення/сигнали, 4 невизначеності, конфлікт скоупу AC 3, git NEEDS-DECISION)
artifacts: work/ISTL-7793/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-13T11:14:46+00:00_

### 2026-10-13T14:12:42+03:00 — research gate decisions
- Гілка: WORKTREE_BRANCH=feature/ISTL-7793-automatch-active-programs-can-lose (порожню Jira-гілку ISTL-7793-AutoMatch-active-programs-can не брати).
- Скоуп раунду 2: BE-хендофф п.2–4 (guard sub.active || sub.autorestart в updateTargetArea; скидання ZIP-поля після 400; geoSaved не шлеться при відмові BE). П.5 optional — поза скоупом.
- AC 3 (збережені фільтри) і Scope п.2 вважати викресленими вже зараз, за коментарем Vladimir Timonin; блок не повертати, не чекати оновлення опису від Sergey.
- Не повернення: новий скоуп від BE, returns.md не поповнювати. Мобільний 400 — поза скоупом.

### 2026-10-13T14:14:46+03:00 — перевірка лінків (на прохання користувача)
- Єдиний лінк: ISTL-7793 relates to ISTL-7791 (Code review). Тип правильний, blocked by був би хибним: 7791 не чіпає automatch-status.ts (прогноз з опису не справдився), гілка origin/ISTL-7791 не в dev, а її правка subscription2-store.service.ts (+updatedProgram) не перетинається з updateTargetArea в auto-match-subscription.store.ts. Порядок мержу не важливий.
- BE-частина йде під тим самим ключем (BE PR #913 merged у dev 2026-10-13), окремого BE-тікета нема — лінкувати нічого. Статус FE In progress відповідає стану.

## section: analysis
_updated: 2026-10-13T11:10:10+00:00_

### 3.1 Критичні сигнали
- 🔴 Vladimir Timonin, 2026-10-12 (після релізу 2026-10-09): «AC 3 can't be tested. There is nothing to click» — блок «Saved LeadFeed filters» прибрано в f247812a2, а AC 3 лишився в тікеті. Повернення за змістом: QA заблокується/зафейлить, доки AC не викреслять.
- 🔴 Vladimir Timonin, 2026-10-12: BE-1 змержено (PR #913, 400 `target_area_required`); FE має три доробки — guard `sub.active || sub.autorestart` в updateTargetArea (паузa з датою відновлення), скидання локального значення ZIP-поля після 400, analytics `geoSaved` не має спрацьовувати при відмові BE.
- Статус тікета «FE In progress», assignee повернуто на Ilya Bielov 2026-10-13 — тобто робота відкрита знову після мержу PR #906.

### 3.2 Конфлікти скоупу
- AC 3 суперечить Scope п.2 (викреслений в описі) та реальності: AC лишили, а функції немає. Потрібно, щоб Sergey викреслив AC 3.
- Опис досі містить Scope п.2 (onFilterClick) як «викреслений» — у тексті ticket.md викреслення не видно; джерело — коментар.
- ISTL-7791 (Code review) торкається deriveAutomatchStatus() — порядок перевірок і ризик перезапису при паралельних гілках.
- Скоуп «FE only» застарів: BE PR #913 змержено в тому ж тікеті.

### 3.3 Декларація невизначеностей
❓ Чи входять доробки з BE-хендоффу (paused+autorestart guard, ZIP reset, analytics) у скоуп цього раунду? — Vladimir позначив «recommended» / «worth fixing», «Optional» для п.5. Recommendation: так для п.2–4, п.5 пропустити.
❓ Яку гілку брати — `feature/ISTL-7793-automatch-active-programs-can-lose` (у dev, 2 коміти) чи порожню `ISTL-7793-AutoMatch-active-programs-can`? — NEEDS-DECISION з git.md. Recommendation: перша (одна гілка на тікет, уже в dev).
❓ Чи оновлювати ISTL-7793-FE-IMPACT.md (BE-1 позначити виконаним)? — Ilya згадав у коментарі. Recommendation: так, у /dev-impact під гейтом.
❓ Мобільний застосунок може отримати той самий 400 — поза FE-скоупом. Recommendation: лише зафіксувати.

### 3.4 Де живе контент
Опис містить усе (Context/Scope/AC). Кастомні поля порожні по суті. Реальна поточна робота — у коментарях 2026-10-12 (BE-хендофф + прохання викреслити AC 3), не в описі.

### 3.5 Передісторія
- Раунд 1 відвантажено 2026-10-09: FE PR #906 (6f49bd362 guard, f247812a2 видалення блоку збережених фільтрів).
- BE PR #913 змержено 2026-10-13 (#912 відхилено, той самий branch).
- Поряд — ISTL-7791 (Budget Reached, той самий файл automatch-status.ts).

## section: slack-sweep
_updated: 2026-10-13T11:10:02+00:00_

searched: 2026-10-13T11:12:00Z
queries: "ISTL-7793" · "automatch cancelled"
results: 29 raw hits (11 за ключем, 18 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-13 · DM: Vladimir Timonin → Ilya · **Vladimir Timonin**: передав тікет на FE — «Оставил комментарий, что надо добавить на фронте. На Дев бэкенд залил»
- ~ 2026-10-02 · #istl-changelog · **Yevhenii Lohinov**: реліз 18.17/18.18 — у AutoMatch setup постійний FAQ «How billing & pausing work»; не цей тікет
- ~ 2026-07-09 · #announcements · **Sergey Maystrenko (Cherkasy, UA)**: реліз 17.43 — «[AutoMatch] Show Cancelled status label after permanent cancellation» (PB-273), звідки взявся бейдж «Cancelled»
### Деплої (#alerts-product-dev)
- 2026-10-13 · DEV · monolith `dev-v1089` — BE-частина ISTL-7793 на dev (той самий день 18.21.0 пішов у прод — FE-коміти 7793 у main не входять)
- 2026-10-09 · DEV · frontend `dev-v1787` · Ilya Bielov — PR #906 (FE-гард порожньої зони) на dev

## section: summary
_updated: 2026-10-13T11:10:11+00:00_

→ Тікет повернувся після релізу 09.10: BE (#913) змержено, FE має 3 доробки, а AC 3 неперевірюваний — блок фільтрів прибрано в f247812a2.

## section: description
_updated: 2026-10-13T11:10:11+00:00_

→ Опис застарів: «FE only» уже не так, а AC 3 і Scope п.2 описують функцію, якої немає після f247812a2.

## section: comments
_updated: 2026-10-13T11:10:11+00:00_

→ Обидва коментарі від 12.10 — це живе ТЗ раунду 2: BE-хендофф із 3 FE-доробками та прохання викреслити AC 3.

## section: dev-panel
_updated: 2026-10-13T11:10:11+00:00_

→ #906 і BE #913 змержено, #912 відхилено; FE-гілок дві — брати ту, що вже в dev.

## section: attachments
_updated: 2026-10-13T11:09:58+00:00_

→ Єдине вкладення — наш власний FE-IMPACT-звіт, а не мокап чи QA-шот; візуальних вимог з нього не взяти, і джерелом вимог він не є.

## section: git
_updated: 2026-10-13T11:10:09+00:00_

→ Продовжуємо feature/ISTL-7793-automatch-active-programs-can-lose: PR #906 уже в dev, тож новий FE-скоуп — нові коміти на ній і повторний мерж.

Друга гілка ISTL-7793-AutoMatch-active-programs-can порожня (0 комітів, 2026-10-07) — схоже, створена з Jira, роботи на ній нема.
У main 7793 ще не потрапив: сьогоднішній реліз 18.21.0 його не містить.

## section: slack
_updated: 2026-10-13T11:10:09+00:00_

→ Vladimir Timonin сьогодні передав тікет на FE: BE на dev (monolith dev-v1089), FE-доробку описав у коментарі Jira — це новий скоуп, не повернення.

~-хіти за назвою — про інші AutoMatch-релізи (PB-273 бейдж Cancelled, FAQ білінгу), до цього тікета не належать.

## section: overall
_updated: 2026-10-13T11:10:49+00:00_

→ Раунд 2 на тій самій гілці: BE (#913) на dev, FE має 3 доробки — guard paused+autorestart, скидання ZIP після 400, без geoSaved при відмові BE.

Не повернення як дефект, а новий скоуп від BE-хендоффу Vladimir Timonin 12.10 — returns.md не поповнюю.
Відкрите за вагою: 1) гілка (NEEDS-DECISION, рекомендую feature/…-can-lose); 2) скоуп BE-доробок; 3) AC 3 викреслено лише в коментарі — чекати Sergey, не реалізовувати.
Поряд ISTL-7791 правив той самий automatch-status.ts — на Plan звірити з dev.
Далі: /dev-workspace з WORKTREE_BRANCH=feature/ISTL-7793-automatch-active-programs-can-lose.
