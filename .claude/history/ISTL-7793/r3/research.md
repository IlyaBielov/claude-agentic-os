---
ticket: ISTL-7793
generated: 2026-10-21T13:04:14+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-21T11:55:03+00:00_

ISTL-7793 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: AutoMatch: активні програми можуть втратити target area і виглядати «Cancelled»
body: Не дати активній програмі зберегти порожній target area і показувати «No target area selected» замість «Cancelled». Тікет уже шипнувся (r1 #906, r2 #917), але повернувся з Reopen після QA.
   - Статус: shipped 2026-10-14 (#917), мітки Reopen і requirements_changed · фікс поверх BE-1 (BE #913, 400 target_area_required) · пов'язаний ISTL-7791 (Done, той самий deriveAutomatchStatus) · на гілці 6 комітів, у main її ще немає.
   - Критерії приймання: 1) Активна програма: зняття останнього штату не шле запит, крок показує помилку, geo лишається · 2) Чернетка зберігає порожнє як раніше · 3) Клік на збережений фільтр ставить штати фільтра (НЕАКТУАЛЬНО: блок прибрано в f247812a2, Timonin просив викреслити) · 4) Активна програма без states/zips/top_cities показує «Action Required», «No target area selected» і кнопку «Add target area» · 5) Лише counties або пробільні значення трактуються як у 4 · 6) Програми з usable geo показують статус як раніше.
   - Рішення: **Timonin: AC 3 неможливо протестувати, бо блоку фільтрів немає** → Sergey має викреслити AC 3 (за коментарем; чи зроблено — невідомо) · BE і FE незалежні в порядку релізу.
   - Пул реквести: [#906](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/906) — перший PR: guard від порожнього target area · [#917](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/917) — другий: збереження geo при відмові BE · BE #913 (змержено), BE #912 (відхилено).
context: none
🔴 signals: Danylo 2026-10-21 (повернення): колонка GEO на картці рахує порожні/пробільні значення («1 State» при [""], «1 County» лише з counties) поруч із банером · Danylo 2026-10-21 (повернення): ZIP-редактор показує " " порожнім червоним чипом · Danylo 2026-10-21: адмін-тогл «Active zips» дає 400 target_area_required, нескінченний лоадер (побічка BE-1, можливо поза скоупом)
❓ uncertainties: 5
   1. Чи входять три знахідки Danylo в цей тікет? (default: GEO-лічильник і ZIP-чип тут; адмін-тогл — окремий тікет)
   2. Чи викреслено AC 3 після правки AC 2026-10-16? (default: не реалізовувати AC 3, звірити Jira)
   3. Що змінилося в requirements_changed (правка опису Anna Kurkotova 16.10)? (default: перечитати опис і AC)
   4. Чи покрито paused+autorestart у updateTargetArea та скидання ZIP-поля / analytics після 400? (default: додати guard sub.active || sub.autorestart)
   5. Мобільний застосунок отримає той самий 400 (default: сповістити власника, поза FE)
design: мокапа немає, 0 QA-скріншотів (єдине вкладення — FE-IMPACT.md)
PR: #917 MERGED → dev · #906 MERGED → dev · (BE #913 MERGED → dev, #912 DECLINED)
completeness: all green
gate: NEEDED (3 активні 🔴 сигнали, 5 невизначеностей, конфлікт скоупу AC 3 і знахідок Danylo)
artifacts: work/ISTL-7793/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-21T13:04:14+00:00_

### 2026-10-21T14:58:43+03:00 — research gate
Адмін-тогл «Active zips»: у скоупі лише FE-частина — після 400 target_area_required модалка показує помилку, лоадер знімається, тогл повертається назад. Зміна режиму без нової geo — без змін.
GEO-лічильник на картці (порожні/пробільні значення, «1 Zips»→«1 Zip») і пробільний ZIP-чип — у скоупі (AC 5). AC 3 не реалізуємо.

### 2026-10-21T16:04:14+03:00 — plan gate decisions
Сторінка перегляду програми (app-subscription2-view) показує лише придатні states/zips — у скоупі раунду 3.
Секція 02 зведення ховається, коли всі ZIP пробільні.
Continue на кроці ZIP без придатного ZIP — помилка кроку enterZip (опис тікета).

## section: analysis
_updated: 2026-10-21T11:54:34+00:00_

### 3.1 Критичні сигнали
- 🔴 Danylo Lozenko, 2026-10-21 (QA на dev, після шипу PR #917 від 2026-10-14) — повернення: колонка GEO на картці рахує порожні й пробільні значення («1 State» при states: [""], «1 County» лише з counties, «1 Zips») поруч із банером «No target area selected»; це суперечить AC 5 і правилу «usable geo».
- 🔴 Danylo Lozenko, 2026-10-21 — адмінка, тогл «Active zips» на активній програмі: BE-1 віддає 400 target_area_required в обидва боки, у модалці нескінченний лоадер. Побічний ефект нової BE-валідації; чи це скоуп цього тікета — невідомо.
- 🔴 Danylo Lozenko, 2026-10-21 — редактор ZIP показує пробільний ZIP порожнім червоним чипом (QA-7793 P15).
- 🟠 Vladimir Timonin, 2026-10-12 — AC 3 і Scope item 2 (onFilterClick) знято: блок збережених фільтрів прибрано (f247812a2). AC 3 у Jira могли не викреслити; 2026-10-16 Anna Kurkotova редагувала AC та опис (мітка requirements_changed) — перевірити, чи AC 3 прибрано.
- 🟠 Timonin, 2026-10-12 — рекомендовано в updateTargetArea перевіряти `sub.active || sub.autorestart` (призупинені з датою відновлення), виправити скидання ZIP-поля після 400 та analytics.geoSaved у removeState/removeCounty. Чи це зроблено в #917 — із тікета не видно.

### 3.2 Конфлікти скоупу
- AC 3 («saved filter») проти фактичного скоупу: фільтрів на кроці вже немає — AC неможливий до виконання; потрібне рішення людини (викреслити).
- Три знахідки Danylo («поза основним скоупом») — людина має вирішити: нові тікети чи доробка в цьому (статус зараз FE In progress з Reopen).
- Можливий конфлікт з ISTL-7791 у deriveAutomatchStatus() (порядок перевірок «Budget Reached» проти нової гілки); ISTL-7791 уже Done — перевірити порядок у main/dev.

### 3.3 Декларація невизначеностей
❓ Чи входять три знахідки Danylo у цей тікет, чи їх виносити окремо? — (коментар «поза основним скоупом», тікет у Reopen). Recommendation: пункт 2 (GEO-лічильник) і 3 (ZIP-чип) — доробка тут, бо це той самий «usable geo»; пункт 1 (адмін-тогл) — окремий тікет з BE.
❓ Чи викреслено AC 3 у Jira після AC-редагування 2026-10-16? — (AC-правка Anna Kurkotova, прохання Timonin). Recommendation: звіряти за ticket.md перед планом; не реалізовувати AC 3.
❓ Що саме змінилося в requirements_changed? — (мітка + правка опису 2026-10-16, diff скорочений). Recommendation: прочитати поточний опис і AC повністю в плані.
❓ Чи покриті paused+autorestart програми в updateTargetArea? — («recommended» від Timonin). Recommendation: так, `sub.active || sub.autorestart`.
❓ Мобільний застосунок може отримати той самий 400 — (коментар Timonin). Recommendation: повідомити власника мобайла, поза FE-скоупом.

### 3.4 Де живе контент
Опис містить повний контекст і скоуп (нумерація в Jira збита: пункти 4–7 — це частини пункту 3). AC — у Acceptance criteria. Поле Requirements порожнє за змістом. Ключові уточнення — у коментарі Timonin (поведінка BE-1, 3 формулювання 400) і в коментарі Danylo. Вкладення — лише власний FE-IMPACT.md.

### 3.5 Передісторія
- r1: PR #906 (2026-10-09) — захист від порожнього target area; f247812a2 прибрав блок збережених фільтрів. r2: PR #917 (2026-10-14) — збереження попереднього geo при відмові BE.
- BE: PR #913 (MERGED 2026-10-13, BE-1, target_area_required); #912 відхилено.
- Пов'язаний ISTL-7791 (Done) — «Budget Reached», той самий deriveAutomatchStatus().

## section: slack-sweep
_updated: 2026-10-21T11:54:23+00:00_

searched: 2026-10-21T11:56:00Z
queries: "ISTL-7793" · "automatch target area"
results: 15 (15 за ключем, 0 нових за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-21 · DM: Danylo Lozenko → Ilya · **Danylo Lozenko**: «Глянь пожалуйста» — лінк на Jira-комент focusedCommentId=37303 (QA-знахідки на деві після r2)
- 2026-10-13 · DM: Vladimir Timonin → Ilya · **Vladimir Timonin**: «Передал тебе… Оставил комментарий, что надо добавить на фронте. На Дев бэкенд залил» (старт r2)
### Деплої (#alerts-product-dev)
- 2026-10-14 · DEV · frontend · після мержу PR #917 (r2) — далі dev-v1800…1802
- 2026-10-13 · PRODUCTION · v18.21.0 monolith/monorepo/frontend — того ж дня, що BE-фікс r2 на dev
- 2026-10-09 · DEV · frontend · після мержу PR #906 (r1)

## section: summary
_updated: 2026-10-21T11:54:34+00:00_

→ Тікет уже відшиплено (#906, #917, BE #913), але QA на dev 2026-10-21 знайшов недоробки в тому ж «usable geo»: лічильник GEO на картці та ZIP-чип.

## section: description
_updated: 2026-10-21T11:54:34+00:00_

→ Опис нумерований криво (пункти 4–7 — частини пункту 3); scope item 2 (onFilterClick) уже неактуальний.

## section: custom-fields
_updated: 2026-10-21T11:54:34+00:00_

→ AC 3 неможливий (фільтрів на кроці немає, f247812a2); AC 5 порушений лічильником GEO на картці.

## section: comments
_updated: 2026-10-21T11:54:34+00:00_

→ Danylo (2026-10-21) повертає три дефекти після шипу; Timonin (12.10) знімає AC 3 і радить guard autorestart.

## section: dev-panel
_updated: 2026-10-21T11:54:34+00:00_

→ FE #906 і #917 змержені в dev, у main гілки немає; BE #913 змержено, #912 відхилено.

## section: changelog
_updated: 2026-10-21T11:54:34+00:00_

→ AC і опис правила Anna Kurkotova 2026-10-16 (requirements_changed) — після шипу #917; перечитати AC перед планом.

## section: attachments
_updated: 2026-10-21T11:54:22+00:00_

→ Єдине вкладення — наш власний FE-Impact (PR #917, 2026-10-14), не вхідний матеріал; макетів і QA-скріншотів немає.

## section: git
_updated: 2026-10-21T11:54:29+00:00_

→ Продовжуємо ту саму гілку: обидва раунди (PR #906, #917) уже в dev, у main ні — новий раунд лягає комітами поверх неї.

- 3 коміти: гард активної програми від порожньої гео, прибрано блок збережених LeadFeed-фільтрів, збереження гео при відмові BE.
- Живих PR немає; статус FE In progress + мітка Reopen узгоджуються з третім раундом.

## section: slack
_updated: 2026-10-21T11:54:29+00:00_

→ Danylo сьогодні в DM просить глянути його коментар у Jira (QA на деві після r2) — це і є причина повернення; інших рішень поза Jira нема.

- 13.10 Vladimir залив BE-фікс на dev і передав тікет із переліком FE-доробок — це був r2.
- Прод-помилки за добу ендпоінтів AutoMatch не зачіпають.

## section: overall
_updated: 2026-10-21T11:55:22+00:00_

→ Повернення після r2: доробити GEO-лічильник і ZIP-чип (наслідок AC 5) у тій самій гілці; відкрите лише одне — чи береться адмін-тогл «Active zips».

1. GEO-колонка і пробільний ZIP-чип — дефекти AC 5 («пробільні значення = нема geo»), отже в скоупі; QA-програми P10–P22 на деві.
2. Адмін-тогл: FE шле порожню geo, BE-1 відповідає 400, модалка зависає — FE-частина наша (лоадер, відкат тогла), логіка «що слати» — питання скоупу.
3. AC 3 неактуальний: блок фільтрів прибрано в r1 (f247812a2), Timonin просив викреслити.
4. Далі: /dev-retro --return (чому AC 5 не дійшов до картки), потім /dev-plan.
