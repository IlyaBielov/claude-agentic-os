---
ticket: ISTL-7902
generated: 2026-11-04T13:54:38+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-04T13:39:33+00:00_

ISTL-7902 · Task · FE In progress · Sergey Maystrenko → Oleksii Tupota (FE: Ilya Bielov)
parse: FULL (first parse)
title: Зберегти запис розмови warm-transfer на ліді
body: Отримати URL запису дзвінка (Retell або Callr), зберегти на ордері/ліді й показати плеєр у деталях ліда MyCRM та в адмінці.
   - Статус: Підтікет ISTL-7895 (Warm transfer v1) · BE PR #958 змерджено в dev 30.10 · FE-роботи ще немає · записи свідомо винесені з першого релізу (дзвінок 24.10).
   - Критерії приймання: 1) Після warm-transfer дзвінка запис з'являється на тому ж ліді в MyCRM, навіть якщо надійшов за хвилини після результату · 2) Пізній запис не змінює статус чи гроші й не шле ще одну SMS · 3) Запис можуть відкрити лише покупець ліда й адміни.
   - Пул реквести: [#958](https://github.com/iSpeedToLead/ispeedtolead-be/pull/958) — перший PR епіка ISTL-7895: Warm transfer (не саме ISTL-7902).
   - Коментарі: Anna Kurkotova 02.11: не про AC (звіт QA, 4 вимоги з 8 частково покриті, web-тести BLOCKED) · Karmanov 04.11: не про AC — питає, чому записи не в розділі варм трансферу, ордер 6aea0276e13aaa5cfe10b009.
context: none
🔴 signals: Karmanov 04.11 — запис очікують у розділі варм трансферу, а не лише в деталях ліда (без відповіді).
❓ uncertainties: 5
   1. Де показувати плеєр: розділ варм трансферу чи лише деталі ліда? (default: уточнити в Sergey)
   2. Джерело запису Retell чи Callr (AI-2444/2445) (default: уточнити в BE)
   3. Таймаут «пізнього» запису й поведінка без запису (default: порожній стан без плеєра)
   4. Неавторизований: прихований плеєр чи 403, захист прямого URL (default: підписаний/проксований URL, плеєр ховати)
   5. Кілька записів за до 3 спроб (default: показувати список за спробами)
design: мокапа немає; 2 вкладення (звіт QA .md і скріншот Karmanov) — у підписах звіту
PR: none — not started (FE); BE #958 MERGED → dev
completeness: all green
gate: NEEDED (🔴 сигнал від QA, 5 відкритих невизначеностей, скоуп-конфлікт щодо розділу варм трансферу)
artifacts: work/ISTL-7902/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-04T13:54:38+00:00_

### 2026-11-04T15:41:54+02:00 — standing decision (04.11)
Записи дзвінків warm transfer показуємо в блоці Warm transfer деталей ліда (питання Artem 04.11). BE на dev (00a17753b, Oleksii Tupota): callr_actions.source ∈ {proxy_phone, warm_transfer} — розділяти записи за цим полем.

### 2026-11-04T15:42:06+02:00 — user context
Показати скріншоти до і після: блок Warm transfer у деталях ліда (ордер 6aea0276e13aaa5cfe10b009) — «до» на старті, «після» на рев'ю, в work/ISTL-7902/screens/.

### 2026-11-04T15:44:14+02:00 — рішення людини (гілка)
Робимо в гілці ISTL-7895: feature/ISTL-7895-warm-transfer-v1-ai-calls (блок Warm transfer деталей ліда є лише там і в dev, у main його нема). Worktree .worktrees/ISTL-7902 переключено на цю гілку.

### 2026-11-04T15:54:38+02:00 — відповіді на гейті плану
- Запис WT показуємо лише у вкладці Warm transfer; з Info → Call records прибираємо.
- Старі записи WT-ордерів без source: людина сказала самі оновити в базі stl-dev (source='warm_transfer'), BE не просимо.
- Публічне посилання на аудіо лишаємо як є.

## section: analysis
_updated: 2026-11-04T13:39:33+00:00_

### 3.1 Критичні сигнали
🔴 Karmanov.artem0102 (04.11, QA): «чого записи розмов варм трансферу не знаходяться в розділі варм трансферу?» — питання без відповіді, ордер для перевірки 6aea0276e13aaa5cfe10b009. Це розбіжність очікуваного місця плеєра з описом (MyCRM lead details + admin).
🟠 Звіт Anna Kurkotova (02.11): Web Testing — 7 BLOCKED, Backend — пізній запис (TC-REQ-1.2.1) BLOCKED; AC1 (пізній запис) на практиці не перевірено.

### 3.2 Конфлікти скоупу
Скоуп тікета: плеєр у деталях ліда MyCRM та в адмінці. QA очікує запис у розділі «варм трансфер» — розділ у тікеті не згаданий. Людина має вирішити: розширити скоуп чи залишити як є.

### 3.3 Декларація невизначеностей
❓ Де саме показувати плеєр — у розділі варм трансферу чи лише в деталях ліда? — (коментар Karmanov 04.11). Recommendation: уточнити в Sergey Maystrenko до реалізації.
❓ Джерело запису Retell чи Callr — «depends on how numbers are set up in AI-2444/2445» (AI-2444 не пов'язаний формально). Recommendation: з'ясувати в BE (Oleksii Tupota).
❓ Верхня межа «пізнього» надходження і поведінка без запису не визначені (звіт QA, REQ-5). Recommendation: показувати порожній стан без плеєра.
❓ AC3 «Only the buyer of the lead and admins» — неавторизований: прихований плеєр чи 403, захист прямого зовнішнього URL (звіт QA, REQ-8). Recommendation: віддавати через BE-проксі/підписаний URL, плеєр ховати.
❓ Кілька записів за до 3 спроб дзвінка (REQ-2 звіту). Recommendation: показувати останній або список за спробами.
❓ Мокапа немає для UI-тікета. Recommendation: за аналогією з наявними плеєрами/картками лід-деталей.

### 3.4 Де живе контент
Опис містить Scope і AC (1–3); кастомні поля порожні (Requirements — лише заголовки Business/Stakeholder/Solution). Додаткові вимоги — у звіті QA (final-report.md) і скріншоті в коментарі Karmanov.

### 3.5 Передісторія
Підтікет епіка ISTL-7895 (Warm transfer v1), BE PR #958 (MERGED у dev, 30.10) — записи свідомо винесено з першого релізу (дзвінок 24.10). FE-комітів немає.

## section: slack-sweep
_updated: 2026-11-04T13:39:14+00:00_

searched: 2026-11-04
queries: "ISTL-7902" · "warm transfer recording"
results: 6 (6 за ключем, 0 за назвою)
threads: 1
### Згадки (нові → старі)
- 2026-11-04 · DM: Ilya Bielov з Oleksii Tupota · **Ilya Bielov**: передав задачу Oleksii Tupota («Ось задачка» + ISTL-7902)
- 2026-11-04 · DM: Ilya Bielov з Sergey Maystrenko · **Ilya Bielov**: питання без відповіді (тред порожній): запис WT-дзвінка зараз у звичайному списку дзвінків ліда в MyCRM, як в AC; Artem питає, чому його нема в блоці Warm transfer (статус, спроби, транскрипт). Щоб показати плеєр у блоці WT, BE має віддавати посилання на запис разом зі спробою дзвінка; FE потім ~1 год. «Робимо це зараз (тоді завдання на BE), чи лишаємо як в AC?»
- 2026-11-04 · DM: Karmanov Artem з Ilya Bielov · **Karmanov Artem**: скинув лінк на коментар ISTL-7902 (focusedCommentId=37753), без тексту

## section: summary
_updated: 2026-11-04T13:39:33+00:00_

→ Тікет про плеєр запису поверх ISTL-7895; QA питає, чому запису немає в розділі варм трансферу — скоуп неузгоджений.

## section: description
_updated: 2026-11-04T13:39:33+00:00_

→ AC 1–3 чіткі, але без мокапа; «пізній» запис і доступ неавторизованих не визначені (звіт QA 02.11).

## section: comments
_updated: 2026-11-04T13:39:33+00:00_

→ Коментар Karmanov 04.11 ставить під сумнів місце плеєра; відповіді немає.

## section: dev-panel
_updated: 2026-11-04T13:39:33+00:00_

→ Лише BE PR #958 (ISTL-7895) MERGED; FE-гілки й PR для ISTL-7902 немає.

## section: attachments
_updated: 2026-11-04T13:39:08+00:00_

→ Запис варм-трансферу показано у вкладці Info (шот №2), а не у Warm transfer; звіт №1: 11 з 14 перевірок лише RUNTIME, 4 вимоги неузгоджені.

Шот №2 підтверджує зауваження Артема: Call records (аудіо+транскрипт) лежать на Info, вкладка Warm transfer поруч.
Звіт №1 від 2026-11-02: джерело запису, кількість записів на спробу, таймаут і доступ неавторизованих не визначені.

## section: overall
_updated: 2026-11-04T13:40:17+00:00_

→ Плеєр запису — у блоці Warm transfer (рішення 04.11); BE уже на dev мітить записи source=warm_transfer, FE лише розділяє список — старт з нової гілки.

- Розміщення: питання Artem (04.11) закрите рішенням 04.11 — записи WT показуємо в блоці Warm transfer, не лише в загальному списку дзвінків ліда.
- BE: коміт Oleksii Tupota 00a17753b (dev, 04.11 15:35) додає callr_actions.source ∈ {proxy_phone, warm_transfer}; джерело запису — Callr (forwarding-warm-transfer.yaml), не Retell.
- Пізній запис, доступ лише покупцю/адмінам, кілька спроб — перевіряє план на тому ж контракті callr_actions; нового BE не чекаємо.
- Git: слідів нема, NEW від origin/main.
