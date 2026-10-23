---
ticket: ISTL-7858
generated: 2026-10-23T09:15:45+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-23T07:39:32+00:00_

ISTL-7858 · Task · FE In progress · Natalia Dirieieva → Ilya Bielov
parse: FULL (first parse)
title: [AutoMatch] Показати адмінську кастомну ціну ліда в налаштуванні та заблокувати поле Lead price
body: У налаштуванні AutoMatch для користувача з адмінською кастомною ціною показати цю ціну в заблокованому полі, без «(min. $…)» у підписі.
   - Статус: Роботу не розпочато, гілок, комітів і PR немає (git.md: NEW) · передісторії немає.
   - Критерії приймання: 1) Користувач із кастомною ціною $100 бачить у полі 100, поле не редагується, у підписі немає (min. $…), показано текст-підказку про кастомну ціну («Your lead price is a custom rate set by our team…») · 2) Пріоритет біля заблокованого поля збігається з тим, що така сама ціна показала б звичайному користувачу · 3) Користувач змінює Monthly budget, натискає Continue, завершує налаштування, ліди купуються за показаною ціною · 4) Коли адмін прибирає кастомну ціну, при наступному відкритті налаштування користувач бачить редаговане поле зі стандартним мінімумом.
   - Рішення: Setup Summary показує ту саму ціну, що й поле, Leads/month рахується від неї · Monthly budget і Weekend lead delivery лишаються редагованими.
context: none
🔴 signals: —
❓ uncertainties: 4
   1. Звідки FE бере кастомну ціну — поле/ендпоінт у тікеті не названо, BE-залежностей немає (default: уточнити в BE/Natalia до плану).
   2. Чи вимикається валідація мінімуму для кастомної ціни нижче стандартного ($75 при $150) (default: для заблокованого поля мінімум не застосовувати).
   3. Чи визначена шкала пріоритету для цін нижче мінімуму (default: наявна формула без змін).
   4. Є мокап кроку 03 Price & Budget із заблокованим Lead price $100 (default: орієнтуватися на мокап і текст тікета).
design: мокап — крок 03 Price & Budget із заблокованим Lead price $100 (1 файл)
PR: none — not started
completeness: all green
gate: NEEDED (відкриті невизначеності: 4)
artifacts: work/ISTL-7858/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-23T09:15:45+00:00_

### 2026-10-23T11:07:12+03:00 — plan gate decisions
BE: дірку з custom_price/use_custom_price у PATCH не-адміна (autobuy.controller.js) не пишемо BE окремо — описати фактом у FE-Impact на /dev-push.

### 2026-10-23T11:16:50+03:00 — plan gate decisions
Тултіп пріоритету: речення «Raise your lead price to increase priority and get more leads.» прибираємо для всіх користувачів (Natalia Dirieieva, Slack 2026-10-23: «прибираємо зовсім»).

### 2026-10-23T12:15:45+03:00 — user context
Font Awesome не використовувати в новому коді — його видалять у задачі про іконки; іконки тільки через app-icon (SVG-спрайт).

## section: analysis
_updated: 2026-10-23T07:39:01+00:00_

### 3.1 Критичні сигнали
Немає: коментарів нуль, слів-сигналів у тікеті немає. Змін у описі три (22.10, Natalia Dirieieva) — лише переформулювання «client» → «user» і мінімум $155 → $150 у прикладі.

### 3.2 Конфлікти скоупу
Немає. Правила й критерії узгоджені; сабтасків і лінків немає.

### 3.3 Декларація невизначеностей
❓ Звідки FE бере кастомну ціну — у тікеті не сказано, яке поле чи ендпоінт віддає її, і чи є воно вже на бекенді (залежних BE-тікетів/PR немає). — (ні лінків, ні dev-панелі) Recommendation: уточнити в BE/Natalia до плану; не вигадувати поле.
❓ Що вважати «кастомною ціною» нижче стандартного мінімуму ($75 при мінімумі $150) і чи валідація мінімуму для неї вимкнена — (опис: «as low as $75») Recommendation: для заблокованого поля мінімум-валідацію не застосовувати.
❓ «Priority is calculated from the price as usual» — чи шкала пріоритету визначена для цін нижче мінімуму — (критерій 2) Recommendation: використати наявну формулу без змін.
❓ Мокап відсутній (Figma-лінків немає), єдиний скріншот ще не описаний — (Description #1) Recommendation: орієнтуватися на текст тікета, скріншот лишити для jira-captions.

### 3.4 Де живе контент
Усе в `## Description` (Rules + Acceptance criteria); кастомні поля порожні (Requirements — лише заголовки Business/Stakeholder/Solution). Скріншот Description #1 стоїть одразу після правила про видалення кастомної ціни.

### 3.5 Передісторія
Немає: пов'язаних тікетів, PR і комітів нема (git.md: NEW).

## section: slack-sweep
_updated: 2026-10-23T07:38:56+00:00_

searched: 2026-10-23T10:40:00+03:00
queries: "ISTL-7858" · "AutoMatch lead price"
results: 11 (1 за ключем, 10 за назвою)
threads: 0
### Згадки (нові → старі)
- ~ 2026-10-22 · #istl-rep-coach · **Rep Coach**: у розборі дзвінка — обіцянка клієнту «try to lower the AutoMatch exclusive lead price» (адмін ставить клієнту індивідуальну ціну — звідси попит на фічу)
- ~ 2026-05-14 · #istl-deploy · **Ilya Bielov** (ISTL-6977, DEV): «apply admin custom lead price on list card» — картка AutoMatch бере `custom_price`, коли `use_custom_price` увімкнено, «matching the pattern used in subscription2»; той самий патерн, тепер потрібен у setup
- ~ 2026-05-05 · #istl-deploy · **serhii-mays** (ISTL-7007, BE DEV): «Automatch daily limit is not reflect lead price» — денний ліміт уже враховує ціну ліда
### Деплої (#alerts-product-dev)
Деплоїв за ключем ISTL-7858 немає.

## section: summary
_updated: 2026-10-23T07:39:01+00:00_

→ Невеликий FE-тікет: для користувача з адмінською ціною заблокувати поле Lead price; джерело ціни у тікеті не названо, BE-залежності не видно.

## section: description
_updated: 2026-10-23T07:39:01+00:00_

→ Правила й 4 критерії чіткі та тестовані; прогалина лише в тому, звідки береться кастомна ціна.

## section: custom-fields
_updated: 2026-10-23T07:39:01+00:00_

→ Кастомні поля порожні, вся вимога в описі; Requirements — лише порожні заголовки.

## section: comments
_updated: 2026-10-23T07:39:01+00:00_

→ Коментарів немає: жодних рішень чи уточнень, спиратися можна лише на опис.

## section: dev-panel
_updated: 2026-10-23T07:39:01+00:00_

→ PR і гілок немає, роботу не розпочато; BE-залежність не прив'язана.

## section: changelog
_updated: 2026-10-23T07:39:01+00:00_

→ Три правки опису 22.10 лише косметичні (client→user, $155→$150); зміст вимог не змінився.

## section: attachments
_updated: 2026-10-23T07:38:55+00:00_

→ Один мокап: заблокований Lead price (замок, пояснення «custom rate») на кроці 03; стану без замка немає, лише виділено й Summary.

Показано лише десктоп; «Removed → редаговане поле» з опису на мокапі не відображено. Priority Low показано поруч, його поведінка не пояснена.

## section: git
_updated: 2026-10-23T07:39:02+00:00_

→ Чистий старт: слідів ISTL-7858 у git немає — нова гілка feature/ISTL-7858-show-admin-custom-lead-price від origin/main.

Жодного PR, коміту чи гілки — ні на origin, ні локально; нічого продовжувати чи воскрешати.

## section: slack
_updated: 2026-10-23T07:39:03+00:00_

→ Тікет у Slack не обговорювали; є прецедент ISTL-6977 — картка AutoMatch уже бере custom_price за use_custom_price (патерн subscription2).

- За ключем — лише DM-нотифікація Jira, людських згадок немає.
- ~ ISTL-6977 (2026-05, наш FE): той самий пріоритет custom_price над ціною програми вже живе на картці списку — setup має повторити його, не вигадувати свій.
- ~ ISTL-7007 (BE): денний ліміт AutoMatch уже враховує ціну ліда — варто перевірити, чи враховує custom_price.
- Деплоїв за ключем немає; прод-помилок у зоні тікета немає.

## section: overall
_updated: 2026-10-23T07:39:38+00:00_

→ Невеликий FE-тікет: у кроці Price & Budget заблокувати Lead price на адмінській custom_price (як картка з ISTL-6977); спірного нема, далі — план.

1. Усі 4 невизначеності закриває сам тікет і прецедент: мінімум — AC1, пріоритет — AC2, макет — вкладення, джерело ціни — custom_price/use_custom_price.
2. На Plan перевірити BE-контракт: чи setup-ендпоінт віддає custom_price, і чи бекенд при збереженні не відкине ціну нижче мінімуму (AC3).
3. Гілка нова від origin/main; Setup Summary і Leads/month рахувати від показаної ціни.
