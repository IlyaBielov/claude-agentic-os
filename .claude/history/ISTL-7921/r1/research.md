---
ticket: ISTL-7921
generated: 2026-11-05T09:45:44+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-05T08:34:54+00:00_

ISTL-7921 · Task · Ready for FE · Natalia Dirieieva → Ilya Bielov
parse: FULL (first parse)
title: [My Tickets] Додати статус «Action Required – Continue Follow-Up» для користувачів
body: Додати на FE новий статус тікета, щоб у колонці «Status» My Tickets клієнти бачили «Action Required – Continue Follow-Up», а не «Solved - No answer».
   - Статус: Тікет у «Ready for FE» · BE готовий — [PR #977](https://github.com/iSpeedToLead/ispeedtolead-be/pull/977) змерджено в dev 04.11 · у FE-репозиторії слідів немає · передісторія: таблиця My Tickets з ISTL-7687, синк Zendesk поруч із ISTL-7798.
   - Критерії приймання: 1) Тікет зі статусом Awaiting 10-Day Follow-Up у Zendesk синхронізується в ISTL (BE) · 2) My Tickets показує «Action Required – Continue Follow-Up» для користувачів і адмінів, агентська назва не показується · 3) Статус відображається в колонці «Status» так само, як інші · 4) Тікет не показується і не рахується як Solved - No answer, поки має цей статус.
   - Рішення: **Timonin: що має зробити FE** → Timonin: у `src/app/core/services/issues.service.ts` додати до `issueStatuses` запис `name: 'action required – continue follow-up'` (малі літери, en dash U+2013), `title: 'Action Required – Continue Follow-Up'`, колір · «Awaiting 10-Day Follow-Up» ніде не мапити · наявні фільтри solved=true/false вже відносять тікет до відкритих.
   - Пул реквести: [#977](https://github.com/iSpeedToLead/ispeedtolead-be/pull/977) — BE, перший PR: новий статус у списку статусів, синк із Zendesk, без solved date, тести.
   - Коментарі: Vladimir Timonin 03.11: підтверджує AC1, AC2, AC3, AC4 (BE) — і дає список FE-кроків.
context: none
🔴 signals: —
❓ uncertainties: 3
   1. Яка hex/color у нового статусу — «per design», а Figma/мокапа немає (default: колір найближчого за змістом статусу, підтвердити з Natalia Dirieieva).
   2. Чи BE розгорнуто на DEV і чи вебхук Zendesk шле «Awaiting 10-Day Follow-Up» (default: перевірити на DEV перед QA).
   3. Що показує другий скріншот (Description #2) без підпису (default: прочитати підпис від jira-captions).
design: мокапа немає, 2 скріншоти з опису (перший — зі Zendesk)
PR: #977 MERGED → dev (BE) · FE — none, not started
completeness: all green
gate: NEEDED (3 відкриті невизначеності)
artifacts: work/ISTL-7921/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-05T09:45:44+00:00_

05.11 Ілля (plan gate): перевірка екрана — на справжніх даних dev, не на моку. Основна сесія перед verify переводить 1–2 тікети тестового акаунта в базі dev у status 'action required – continue follow-up' з date_solved null (рівно те, що пише вебхук Zendesk у BE PR #977), зберігає старі значення в work/ISTL-7921/db-seed.json і повертає їх після verify. Verify агент БД лише читає.

05.11 Ілля після PR: бейдж має бути кольоровим і за текстом, як на скріншоті #2 з тікета — блідо-жовтий фон #FFF0C2, коричнево-жовтий текст #7A5300 (зняті піпеткою зі скріншота; REFUNDED на тому ж скріншоті дає точно #FFDAC2/#6E330C, тож піпетка надійна). Палітра Pending (#FFFF00/#000000) — відкинута.

05.11 Ілля: бейдж Action Required – Continue Follow-Up у таблиці My Tickets — у два рядки, як на скріншоті #2: «ACTION REQUIRED –» / «CONTINUE FOLLOW-UP».

## section: analysis
_updated: 2026-11-05T08:34:53+00:00_

### 3.1 Критичні сигнали
Немає. Єдиний коментар (Vladimir Timonin, 2026-11-03) — звіт про готовий BE та ТЗ для FE, без сигналів блокування чи відкату. Змін скоупу після 2026-10-29 немає (останні правки опису — редакторські: форматування, «Solved» → «Solved - No answer»).

### 3.2 Конфлікти скоупу
Немає. Опис, AC та BE-коментар узгоджені: FE лише додає запис у `issueStatuses`, BE не надсилає «Awaiting 10-Day Follow-Up».

### 3.3 Декларація невизначеностей
❓ Яку hex/color має мати новий статус? — BE-коментар: «hex / color per design», а Figma-лінків немає (0 node-scoped), мокапа немає. Recommendation: взяти колір найближчого за змістом статусу (напр. «closed – no response» чи «pending») і підтвердити з Natalia Dirieieva.
❓ Чи розгорнуто BE (PR #977) на DEV і чи Zendesk-вебхук уже шле кастомну назву «Awaiting 10-Day Follow-Up»? — BE-коментар: «Zendesk setup: the webhook must send the custom status name…»; PR змерджено в `dev` 2026-11-04, про деплой даних немає. Recommendation: перевірити на DEV перед QA; без цього AC 1 не перевірити наживо.
❓ Що показує другий скріншот (Description #2)? — у тексті на нього немає підпису; перший — «Screenshot from Zendesk». Recommendation: прочитати підпис від jira-captions перед планом.

### 3.4 Де живе контент
Опис порожній не є: Context, Scope, таблиця відповідності статусу та AC — в `## Description`. Кастомні поля містять лише Requirements-заголовки без тексту. Реальне ТЗ для FE — у коментарі Vladimir Timonin «FE — to do» (4 пункти): запис у `issueStatuses` у `src/app/core/services/issues.service.ts` з `name: 'action required – continue follow-up'` (малі літери, en dash U+2013), `title: 'Action Required – Continue Follow-Up'`, колір; не мапити «Awaiting 10-Day Follow-Up»; відкриті тікети через наявні фільтри solved=true/false.

### 3.5 Передісторія
Таблиця My Tickets зроблена в ISTL-7687 (Done); ISTL-7798 (Done, hotfix) — фікс вебхука Zendesk для повідомлень, пов'язаний за темою синку. BE-частина цього тікета — PR #977 (ispeedtolead-be, MERGED у dev). У FE-репозиторії слідів немає (git.md: NEW, 0 комітів, 0 PR).

## section: slack-sweep
_updated: 2026-11-05T08:34:40+00:00_

searched: 2026-11-05
queries: "ISTL-7921" · "Action Required" refund status
results: 1 (1 за ключем, 0 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-11-04 · DM: Vladimir Timonin з Ilya Bielov · **Vladimir Timonin**: перевів 2 тікети (ISTL-7921, ISTL-7930) на Іллю, «бэкенд на Деве», що робити на фронті — у коментарях Jira

## section: summary
_updated: 2026-11-05T08:34:53+00:00_

→ Невелика FE-задача: додати один статус у `issueStatuses` (issues.service.ts); BE уже змерджено (PR #977), кольору в дизайні немає.

## section: comments
_updated: 2026-11-05T08:34:53+00:00_

→ Єдиний коментар — BE-звіт Timonin 03.11 з готовим переліком FE-кроків; прямо вказує точний `name` з en dash U+2013.

## section: dev-panel
_updated: 2026-11-05T08:34:54+00:00_

→ Лише BE PR #977 (MERGED → dev, 04.11); FE-PR ще немає, тож FE-робота не розпочата.

## section: attachments
_updated: 2026-11-05T08:34:37+00:00_

→ Скріншоти узгоджені: статус "Action Required – Continue Follow-Up" показується жовтим бейджем у колонці Status; "Awaiting 10-Day Follow-Up" лише в довіднику.

## section: overall
_updated: 2026-11-05T08:36:00+00:00_

→ Малий FE-тікет: один новий статус у списку статусів My Tickets (жовтий бейдж, як на скріншоті); BE уже на dev, гілка нова від origin/main.

- Колір: скріншот #2 показує жовтий бейдж — беремо палітру наявного «Pending» (#FFFF00 / #000000); окремого мокапа нема, суперечностей між людьми нема.
- Назва статусу: малі літери з en dash (U+2013), як у «closed – no response» — інакше збіг із BE не спрацює.
- BE PR #977 у dev з 04.11 (Timonin у DM підтвердив); чи вебхук Zendesk уже шле статус — перевіримо на dev під час verify, без даних кейс буде середовищем, не кодом.
- Свіжість: 3 конфлікти з origin/dev у файлах поза тікетом — для мержу, не для плану.
