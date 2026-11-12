---
ticket: ISTL-7952
generated: 2026-11-05T08:35:06+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-05T08:33:55+00:00_

ISTL-7952 · Task · FE In progress · Natalia Dirieieva → Ilya Bielov
parse: FULL (first parse)
title: [AutoMatch] Не показувати Low priority для кастомної ціни ліда
body: Сховати індикатор Priority біля заблокованого поля Lead price на кроці 03 Price & Budget AutoMatch, якщо в користувача кастомна ціна і пріоритет «Low».
   - Статус: Тікет створено 04.11, у роботі FE · гілок, комітів і PR немає · передісторія: ISTL-7858 (Done) — заблокування поля Lead price із кастомною ціною, звідки й з'явився «Low» біля нього.
   - Критерії приймання: 1) Користувач із custom lead price і пріоритетом «Low» не бачить індикатор Priority (label, значення та info-іконку) біля поля Lead price · 2) Користувач із custom lead price і пріоритетом не «Low» (наприклад «High») бачить індикатор як раніше.
context: none
🔴 signals: —
❓ uncertainties: 0
design: Мокапа немає, 1 QA-скріншот у Description #1 (підпис — у звіті captions)
PR: none — not started
completeness: all green
gate: not needed
artifacts: work/ISTL-7952/{ticket.md, research.md, attachments/INDEX.md}

## section: analysis
_updated: 2026-11-05T08:33:55+00:00_

### 3.1 Критичні сигнали
Немає — коментарів нема, сигнальних слів у тексті тікета немає.
### 3.2 Конфлікти скоупу
Немає. Скоуп вузький: крок 03 Price & Budget, індикатор Priority біля заблокованого поля Lead price, лише для користувачів із custom lead price. Пов'язаний ISTL-7858 (Done) якраз ввів це заблоковане поле — скоупи не перетинаються.
### 3.3 Декларація невизначеностей
Немає невизначеностей на рівні тікета — вимоги чіткі (два AC). Опис двічі редагувався 04.11 (уточнено «lower than standard»), на AC це не впливає.
### 3.4 Де живе контент
Усе в `## Description` (Context, Scope, 2 AC). Кастомні поля порожні за змістом. Єдине вкладення (image-20261104-140804.png, Description #1) — ймовірно скріншот індикатора, його читає jira-captions.
### 3.5 Передісторія
ISTL-7858 (Done, Oleksii Vasylenko) — «Show admin custom Lead price in setup and lock Lead price field»: звідти заблоковане поле, поруч із яким тепер ховаємо Priority «Low». Гілок і PR для ISTL-7952 немає.

## section: slack-sweep
_updated: 2026-11-05T08:33:53+00:00_

searched: 2026-11-05
queries: "ISTL-7952" · "AutoMatch custom priority"
results: 2 (0 за ключем, 2 за назвою)
threads: 0
### Згадки (нові → старі)
- ~ 2026-10-23 · DM: Ilya Bielov з Natalia Dirieieva · **Ilya Bielov**: це тултіп біля «?» поруч з Priority (Low) під полем Lead price, крок 03 Price & Budget; текст «Raise your lead price to increase priority…» хибний для користувача з кастомною ціною (поле заблоковане)
- ~ 2026-10-23 · DM: Ilya Bielov з Natalia Dirieieva · **Ilya Bielov**: питання по ISTL-7858 — для заблокованої ціни прибираємо це речення чи лишаємо підказку для всіх однаково? Відповіді Natalia в Slack не знайдено

## section: summary
_updated: 2026-11-05T08:33:55+00:00_

→ Дрібна правка поверх ISTL-7858: сховати Priority (label, value, іконку) лише при custom price і «Low»; решта значень — як є.

## section: description
_updated: 2026-11-05T08:33:55+00:00_

→ Два чіткі AC, без коментарів і без Figma; скріншот у Description #1 — орієнтир для UI.

## section: attachments
_updated: 2026-11-05T08:33:48+00:00_

→ Єдиний мокап (#1) показує лише стан custom price + Low (Priority перекреслено); стан з High, що лишається, на скріні не показано.

## section: overall
_updated: 2026-11-05T08:35:06+00:00_

→ Мале FE-завдання: сховати Priority «Low» біля заблокованої кастомної ціни в AutoMatch, решту пріоритетів лишити — нова гілка від origin/main, лейн S.

- Продовження ISTL-7858 (Done): саме воно заблокувало поле Lead price, звідки «Low» з підказкою «Raise your lead price…» став безглуздим.
- Мокап показує лише стан Low; що з High усе лишається як було — каже другий критерій тікета, суперечностей між людьми нема.
- Конфлікти з origin/dev у 3 файлах (package.json, два spec фільтрів) — не наші, вирішує merge-to-dev.sh у мерж-коміті.
