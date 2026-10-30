---
ticket: ISTL-7710
generated: 2026-10-28T10:43:37+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-28T10:21:22+00:00_

ISTL-7710 · Task · FE In progress · Dmytro Ovcharenko → — (Assigned FE: Ilya Bielov)
parse: FULL (first parse)
title: Прелоадинг маршрутів (ярусний, з урахуванням мережі та ролі, за наміром) і група admin-маршрутів
body: Підключити ярусний прелоадинг чанків маршрутів з урахуванням мережі й ролі, додати прелоад за hover/focus/touchstart на лінках меню; за рішенням продукту — згрупувати admin-маршрути під одним canMatch-guard.
   - Статус: PR #924 змержено в dev 2026-10-20 (у main немає); 2026-10-28 QA (Anna Kurkotova) повернула тікет з fails-summary · передісторія: ISTL-7696 (baseline, Done), ISTL-7711 ділить main-routing.module.ts, ISTL-7701 (Done).
   - Критерії приймання: 1) Фоновий трафік на /leads ~0.5–1 MB, tier 1/2, 2 паралельно, після idle, нуль при Data Saver/Slow 3G · 2) Перехід /leads → my-leads без запиту JS-чанка · 3) Hover на пункті без прапора (subscription2) вантажить чанк до кліку, повторно нічого, при Data Saver нічого · 4) Tab-фокус теж запускає preload, AXE без нових помилок · 5) Якщо є крок 3: не-admin отримує 404 на /admin/users, admin відкриває всі 58 екранів, lead_hub_manager бачить /lead-hub · 6) lint і test зелені, є spec стратегії.
   - Проблема: За звітом QA (файл Anna): touchstart не запускає preload (директива слухає лише pointerenter і focus) · у sidebar з'явився сторонній пункт «CRM Integration» · Kanban drag змінює статус без підтвердження (поведінка як раніше) · Datadog RUM потрапив у PR · трафік 0.35–0.41 MB замість ~0.5–1 MB · legacy header лишився без директиви (він не рендериться).
   - Пул реквести: [#924](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/924) — перший PR: ярусний прелоадинг, залежний від мережі й ролі.
context: 1 note(s) honored — прочитано fails-summary.md від Anna Kurkotova → research.md § analysis ### 🆕 Context judgment 2026-10-28T10:30Z
🔴 signals: повернення: Anna Kurkotova 2026-10-28 — touchstart не запускає preload; з'явився сторонній пункт «CRM Integration» у sidebar; drag у Kanban змінює статус без підтвердження · Datadog RUM у тому ж PR (🟠)
❓ uncertainties: 6
   1. Чи є Kanban drag без підтвердження дефектом? (default: ні, поведінка як раніше, уточнити вимогу)
   2. Що робити з «CRM Integration» у sidebar-main-menu.ts:145-149? (default: прибрати зі скоупу або в окремий тікет)
   3. Чи навмисно Datadog RUM увімкнено в environment.dev.ts? (default: підтвердити в автора, інакше винести)
   4. Чи прийнятний трафік нижче 0.5–1 MB з AC 1? (default: прийняти, поправити AC)
   5. Рішення по admin-групі та tier-списках/Amplitude не зафіксовані (default: крок 3 поза скоупом)
   6. Директива на legacy header, який не рендериться (default: додати або прибрати компонент)
design: мокапа немає, 2 вкладення (fails-summary.md, FE-IMPACT.md)
PR: #924 MERGED → dev
completeness: all green
gate: NEEDED (🔴 повернення від QA, 6 відкритих невизначеностей, розбіжності скоупу)
artifacts: /home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7710/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-28T10:43:37+00:00_

### 2026-10-28T10:19:31Z — user context
перевір файл від Anna Kurkotova

### 2026-10-28T10:43:37Z — plan gate decisions
touchstart — passive через Renderer2.listen поза host; pointerenter/focus лишаються в host (відхилення від букви «through host» кроку 2, погоджено).

## section: analysis
_updated: 2026-10-28T10:20:20+00:00_

### 3.1 Критичні сигнали
🔴 QA-повернення (Anna Kurkotova, 2026-10-28, через 8 днів після мержу PR #924 від 2026-10-20): у `ISTL-7710-fails-summary.md` — три реальні дефекти в UI: `touchstart` не запускає preload (AC 3/REQ-16), стороннє «CRM Integration» у sidebar (admin і wholesaler), drag у Kanban змінює статус без підтвердження. Коментар адресований Ilya Bielov: «подивись пліз».
🟠 Новий third-party хост `browser-intake-datadoghq.com`: Datadog RUM потрапив у той самий PR (`main.ts:13`, `environment.dev.ts:25` enabled: true) — зміна поза скоупом тікета.
🟡 Статус «FE In progress», мітка Reopen, виконавця знято автоматикою 2026-10-28.

### 3.2 Конфлікти скоупу
- Опис вимагає `touchstart` (passive), а директива слухає лише `pointerenter` і `focus` (`preload-on-intent.directive.ts:12`) — розбіжність між тікетом і PR.
- Фоновий трафік: AC 1 каже ~0.5–1 MB, а замір QA — admin ≈ 0.35–0.41 MB, wholesaler на 3g — 32 KB. Суперечність у самих вимогах (REQ-27 проти REQ-44), людина має вирішити.
- Крок 3 (admin-група) в PR відсутній; у тікеті він «опціональний, потрібне продуктове рішення» — це не дефект, але AC 5 лишається неперевіреним.
- Legacy `header` без директиви (`header-balance.component.ts:9`, `header-likes.component.ts:10`): у DOM не рендериться, користувач не бачить; AC каже «header» — треба рішення, чи чіпати.

### 3.3 Декларація невизначеностей
❓ Чи вважати drag у Kanban без підтвердження дефектом? — Anna (TC-REQ-65.4): поведінка «як раніше», модалка лише для `dead` (`my-leads.component.ts:1396-1427`). Recommendation: не фіксити в цьому тікеті, уточнити вимогу.
❓ Що робити з пунктом «CRM Integration» (`sidebar-main-menu.ts:145-149`) — прибрати з PR чи лишити? — вимога «візуальних змін немає». Recommendation: прибрати зі скоупу або винести в окремий тікет.
❓ Datadog RUM у `environment.dev.ts` (`enabled: true`) — навмисно? — немає baseline до зміни. Recommendation: підтвердити в автора PR, інакше винести.
❓ Чи допустимий фоновий трафік нижче 0.5–1 MB (AC 1)? — замір 0.35–0.41 MB / 32 KB на 3g. Recommendation: прийняти як відповідність tier-логіці, поправити AC.
❓ Рішення по admin-групі, спискам tier 1/2 і Amplitude не зафіксовані — «за team lead», Amplitude без відповіді. Recommendation: крок 3 лишити поза скоупом.
❓ Директива на legacy `header`. Recommendation: додати директиву або прибрати компонент; користувач цього не бачить.

### 3.4 Де живе контент
Опис і `Acceptance criteria` містять усе (6 пунктів). Додаткове джерело — коментар Anna і вкладення `fails-summary.md` (QA-фейли), а також `ISTL-7710-FE-IMPACT.md`. Мокапа/Figma немає — для цього рефакторингу не потрібен.

### 3.5 Передісторія
Блокер ISTL-7696 (Done) — bundle baseline. Пов'язаний ISTL-7711 (Ready for Deploy on STG) ділить `main-routing.module.ts`. Згадані ISTL-7701 (Done, зони setInterval), ISTL-7697/7693 (Done) та ISTL-7709 (Dev Backlog) правлять header/sidebar; ISTL-7713 (admin-міграція) залежить від кроку 3. Існуючий `flag-based-preloading.strategy.ts` уже був, але не підключений. PR #924 змержено в `dev` 2026-10-20 (коміти `4d7aa4774`, `aaf28d0ad`, `7f613c398`, `621d1a271`).

### 🆕 Context judgment 2026-10-28T10:30Z
Нотатка: «перевір файл від Anna Kurkotova». Прочитано вкладення `attachments/34324_ISTL-7710-fails-summary.md` (4197 Б, коментар Anna 2026-10-28). Висновок: три реальні дефекти для користувача (`touchstart`, «CRM Integration» у sidebar, Kanban drag без підтвердження), два розбіжності з вимогами (трафік, Datadog), один дефект по коду без видимого прояву (legacy header), вісім структурних пунктів про незафіксовані рішення (REQ-14.1, 20.1, 20.2, 24.1, 71.1, 72.1–72.3) і 8 N/A через відсутній крок 3. Це повернення після релізу 2026-10-20 (PR #924). Перевірка по коду не робилася (git/код — не моя зона), твердження QA взято зі звіту.

## section: slack-sweep
_updated: 2026-10-28T10:20:10+00:00_

searched: 2026-10-28T10:21:00Z
queries: "ISTL-7710" · "preloading"
results: 31 (11 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-20 · DM: Dmytro Ovcharenko з Ilya Bielov · **Dmytro Ovcharenko**: «оце норм задача, приділиш їй увагу на дев тестах і візьми її в пріоритет»
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план задач — ISTL-7710 дев'ята в черзі Ilya, без залежностей від інших
### Деплої (#alerts-product-dev)
- 2026-10-20 · DEV · frontend (пост GitHub Actions без тексту, поруч `dev-v1825`/`dev-v1826`) — ISTL-7710 у списку задач деплою
### Прод-помилки (#production-errors, звіт 2026-10-28)

## section: summary
_updated: 2026-10-28T10:20:26+00:00_

→ Тікет уже змержено (#924, 2026-10-20), але QA 28.10 повернула 3 дефекти: touchstart без preload, чужий «CRM Integration», Kanban drag без підтвердження.

## section: description
_updated: 2026-10-28T10:20:26+00:00_

→ Опис детальний, але крок 3 (admin-група) опціональний і без рішення; решта кроків 1–2 у PR вже є.

## section: custom-fields
_updated: 2026-10-28T10:20:28+00:00_

→ Критерій 3 вимагає touchstart, а директива слухає лише pointerenter і focus (preload-on-intent.directive.ts:12); критерій 1 по трафіку суперечить замірам.

## section: comments
_updated: 2026-10-28T10:20:26+00:00_

→ Єдиний коментар Anna 28.10 з fails-summary.md — це повернення після релізу, адресоване Ilya.

## section: dev-panel
_updated: 2026-10-28T10:20:26+00:00_

→ PR #924 MERGED у dev 20.10, у main немає; фікси мають лягти на ту саму гілку.

## section: changelog
_updated: 2026-10-28T10:20:26+00:00_

→ Виконавця знято автоматикою 28.10, статус FE In progress з міткою Reopen — повернення вже в роботі.

## section: attachments
_updated: 2026-10-28T10:20:18+00:00_

→ QA-фейли на dev спростовують FE-IMPACT: є видима зміна (пункт «CRM Integration»), новий хост Datadog і немає touchstart-preload.

FE-IMPACT (19.10) стверджує «Visual changes: None» і «no new third-party hosts»; fails-summary (28.10) показує обидва порушення в тому ж PR (sidebar-main-menu.ts:145-149, main.ts:13 initDatadog).
Директива слухає лише pointerenter/focus; Jira REQ-16 вимагає touchstart, а FE-звіт це не згадує.
How to verify п.6 каже, що drag у Kanban просить підтвердження (cancel); QA: підтвердження лише для статусу dead, решта міняється одразу.
Трафік: FE-звіт 0.46 MB, QA 0.35-0.41 MB (admin) і 32 KB (wholesaler, 3g); зумовлено REQ-27 проти REQ-44 і кешем.
QA залишив лід 9614343 Jones St в Opened (акаунт annakurkotova+2) - треба повернути вручну.
Це текстові файли, не зображення; мобільних/візуальних мокапів у вкладеннях немає.

## section: git
_updated: 2026-10-28T10:20:16+00:00_

→ Гілку продовжуємо: PR #924 змержено в dev 2026-10-20, у main її ще нема — фікси QA лягають новими комітами поверх.

- 5 комітів: tiered-предзавантаження, гейт за роллю + вкладені маршрути (aaf28d0ad), Kanban лише в режимі дошки.
- Живих PR нема; новий PR тієї ж гілки → dev.

## section: slack
_updated: 2026-10-28T10:20:16+00:00_

→ Поза Jira про фейли QA мовчать: Dmytro 2026-10-20 просив пріоритетно супроводити тікет на дев-тестах; FE на dev задеплоєно того ж дня.

## section: overall
_updated: 2026-10-28T10:21:33+00:00_

→ Тікет повернувся від QA: із 6 зауважень Anna наш дефект один — touchstart; CRM Integration (ISTL-7815) і Datadog (ISTL-7745) приїхали з main.

1. Фікс: touchstart у директиві preload — вимога тікета, не виконана.
2. «CRM Integration» і Datadog RUM — коміти ISTL-7815 / ISTL-7745 з main, влиті в гілку перед PR #924; не наш скоуп, пояснити QA.
3. AC1: трафік 0.35–0.41 MB нижчий за ~0.5–1 MB — економніше, ніж очікувалось, не регрес.
4. Kanban drag без підтвердження — поведінка як до тікета; помилка в кроці 6 FE-IMPACT, не в коді.
5. Legacy header не рендериться — директива там не потрібна.
6. Лід 9614343 Jones St лишився в Opened на annakurkotova+2 — повернути руками (dev DB для агента read-only).
Далі: розібрати повернення (/dev-retro --return), потім план фіксу тією ж гілкою.
