---
ticket: ISTL-7951
generated: 2026-11-11T13:17:46+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-11T13:03:51+00:00_

ISTL-7951 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: Підтвердження email під час реєстрації (код або посилання) перед кроком телефону
body: Після введення email показати «Check your inbox», підтвердити кодом або посиланням з листа, потім крок телефону; для всіх signup-флоу.
   - Статус: FE #999 → #1007 змержені в dev 2026-11-11; гілка ще не в main · передісторія — istl-monorepo#126 і ispeedtolead-be#982 (BE на dev) · повернення (після #1007): Sergey 11.11 — FE вважає відсутнє `email_validation_active` увімкненим, а має лише `'true'`; Danylo 11.11 — замість «Email verification id is required» потрібен текст і кнопка «почати спочатку».
   - Критерії приймання: 1) Check your inbox після email у всіх флоу, без підтвердження на phone не пройти · 2) правильний код → phone + тост, email_validated: true · 3) «Confirm email» → сторінка з галочкою, вкладка йде далі сама · 4) посилання працює на іншому пристрої · 5) код після кліку на посилання досі працює · 6) phone step одразу після підтвердження, SMS як раніше · 7) окремі повідомлення для expired/replaced/used/invalid, повторний клік — успіх · 8) хибний код → помилка, після ліміту — новий код · 9) код/посилання >30 хв, використані чи замінені відхиляються · 10) Resend після countdown · 11) «Change it» скидає підтвердження · 12) opt-out → помилка з лінком на support · 13) без Google-токена з email_verified чи валідного id → 400 · 14) snapshot email_verification, клієнт його не задає · 15) Google з email_verified без коду · 16) Google без email_verified → Check your inbox · 17) існуючі користувачі без змін · AC 18–21 (kill switch): при вимкненому `email_validation_active` крок пропускається, `verified_via: skipped_disabled`.
   - Рішення: **Stanislav: Google без email_verified — з доказом чи без?** → Stanislav 10.11: з доказом, email береться з токена · **Danylo: вкладка губить socket-подію на телефоні** → Stanislav 11.11: статус-ендпоінт `GET /api/v2/user/signup/email/status`, FE викликає на visibilitychange і після reconnect.
   - Пул реквести: [#999](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/999) — перший PR: код/посилання перед phone step · [#1007](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1007) — після QA-повернення: QA-фікси, панель email-налаштувань, перевірка статусу вкладки.
   - Коментарі: Sergey 06.11: C1 вимога: kill switch `email_validation_active` (AC 18–21) · Stanislav 09.11: C2 вимога: контракт send-code/verify-code/confirm-link, коди помилок · Danylo 10.11: C3 вимога: 7 FE-зауважень · Sergey 11.11: C4 змінює AC21: відсутнє налаштування = вимкнено · Danylo 11.11: C5 вимога: текст «start again».
context: none
🔴 signals: FE `!== 'false'` суперечить specу 11.11 (`=== 'true'`) · потрібне повідомлення «start again» (11.11) · реліз разом з мобілкою (ISTL-7982)
❓ uncertainties: 5
   1. Чи FE вже читає `email_validation_active` як `'true'` (default: змінити на `=== 'true'`, перевернути spec)
   2. Чи #1007 містить текст «start again» (default: звірити з кодом)
   3. Які з 7 зауважень Danylo закриті; п. 4 і п. 7 — рішення людини (default: QA по кожному)
   4. BE #982 OPEN у dev-панелі, хоча коментарі кажуть merged (default: перевірити)
   5. Налаштування не створене на stage/qa/prod (default: seed-скрипт у релізі)
design: мокапа у Figma немає; дизайн — pen.dev / roadmap-tasks.pen · 1 вкладення (ISTL-7951-FE-IMPACT.md)
PR: #1007 MERGED → dev, #999 MERGED → dev (FE) · BE: #982 OPEN → dev, monorepo #126 MERGED → dev
completeness: all green
gate: NEEDED (🔴 сигнали, відкриті невизначеності)
artifacts: work/ISTL-7951/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-11T13:17:46+00:00_

### 2026-11-11T15:17:46+02:00 — plan gate
Адмінка: створене/змінене з адмінки налаштування email_validation_active FE робить публічним (PATCH public: true; після POST — PATCH за _id), бекенд не чекаємо

## section: analysis
_updated: 2026-11-11T13:03:38+00:00_

### 3.1 Критичні сигнали
- 🔴 Sergey Maystrenko, 2026-11-11: «Spec fix: email_validation_active is off when the setting is missing» — FE у `settings.service.ts` досі трактує відсутнє налаштування як «увімкнено» (`!== 'false'`), потрібно `=== 'true'`; тест «keeps the step when the slug is absent» треба перевернути. Stanislav Chernov, 2026-11-11, підтвердив зміну на BE (dev).
- 🔴 Danylo Lozenko, 2026-11-11: замість технічного «Email verification id is required» показати зрозумілий текст і кнопку «почати signup спочатку» (рішення бізнесу, FE-only). Станом на коміт `3284845c4`/PR #1007 назва каже про «tab status check», а про це повідомлення не згадує — перевірити.
- 🟠 Danylo Lozenko, 2026-11-10: сім зауважень до FE (порожній тост, код зі старого листа в новій вкладці, cooldown при відкритті кроку, повторний signup у тій самій вкладці без підтвердження, очищення телефону після помилки гостьової покупки, вкладка на телефоні губить socket-подію, підтвердження лише у варіанті c). PR #1007 («QA return fixes… tab status check») закриває частину; які саме — з тікета не видно.
- 🟠 Yevhen Chernyshov, 2026-11-09: «РЕЛІЗИТИ РАЗОМ З МОБІЛКОЮ» — реліз зав'язаний на ISTL-7982 (Ready for BE).
- 🟠 Тікет має лейбли `reopen`, `requirements_changed`; опис переписано 7 разів (06–09.11).
- Повернення (shipped 2026-11-11, PR #1007): у той самий день зафіксовано розбіжність FE зі специфікацією — відсутнє `email_validation_active` вважається увімкненим; і потрібен текст «start again» замість 400.

### 3.2 Конфлікти скоупу
- Опис каже «Google: без email-доказу» в одних коментарях і AC15/AC16 (Google без email_verified проходить Check your inbox) в інших; Stanislav 2026-11-10 вирішив на користь AC15/AC16 — розв'язано, FE має реалізувати крок для Google без email_verified.
- Коментар 2026-11-09 (Stanislav) виправляє попередній: SMS лишається, email-доказ додається поверх (застарілий коментар 37785).
- Опис: «Check your inbox» обов'язковий (AC1), а коментар 2026-11-06 додає kill switch `email_validation_active`; AC1 тепер діє лише коли налаштування `'true'`. Опис не оновлено — розбіжність, яку треба тримати в голові.
- Лінк ISTL-7982 (мобільні, code-only лист; Apple email = verified) — суміжний скоуп; Apple у цьому тікеті має проходити підтвердження, там — ні.

### 3.3 Декларація невизначеностей
❓ Чи правильно FE трактує відсутнє налаштування `email_validation_active` — (коментар Sergey 2026-11-11; FE ще `!== 'false'`) Recommendation: `=== 'true'`, оновити spec.
❓ Чи PR #1007 уже містить повідомлення «We need to verify your email. Please start the registration again.» — (коментар Danylo 2026-11-11 vs назва PR) Recommendation: звірити з кодом/планом.
❓ Які з сімох зауважень Danylo 10.11 закриті — (немає відповіді в тікеті) Recommendation: перевірити кожне при QA; п. 4 (повторний signup) і п. 7 (варіанти a/b/default) — рішення людини.
❓ Лише варіант c має крок email-confirm; a/b/default недосяжні — (AC1 «every step variant in auth-store.service.ts») Recommendation: уточнити, чи покривати.
❓ BE PR ispeedtolead-be#982 показано як OPEN у dev-панелі, хоча коментар каже «merged into dev» — (розбіжність) Recommendation: перевірити стан.
❓ Дизайн: посилання pen.dev і `roadmap-tasks.pen` — макет у .pen, Figma-лінків немає — Recommendation: дивитися через pencil MCP.
❓ Release: налаштування `email_validation_active` не створене на stage/qa/prod — (коментар 2026-11-11) Recommendation: сід-скрипт на кожному середовищі, інакше підтвердження вимкнене.

### 3.4 Де живе контент
`## Description` повний (контекст, AC1–17, BE/FE-скоуп). `## Custom fields` порожні за змістом. Реальні вимоги — також у коментарях: kill switch + AC 18–21 (Sergey 06.11, 11.11), контракт BE та коди помилок (Stanislav 09–11.11), status endpoint `GET /api/v2/user/signup/email/status`, вкладення `ISTL-7951-FE-IMPACT.md`.

### 3.5 Передісторія
Працюю поверх istl-monorepo#126 і ispeedtolead-be#982 (BE-код на dev); FE: PR #999 (код/посилання перед phone step) → PR #1007 (QA-фікси, панель email-налаштувань, перевірка статусу вкладки). Блокує ISTL-7851 (opt-out у notification-service, Ready to test on prod) і ISTL-7982 (мобільні).

## section: slack-sweep
_updated: 2026-11-11T13:03:30+00:00_

searched: 2026-11-11
queries: "ISTL-7951" · "email validation registration"
results: 28 (20 за ключем, 0 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-11-11 · DM: Serhii Maystrenko з Ilya Bielov · **Serhii Maystrenko**: оновив спеку по email_validation_active — перевірка лише при значенні `true`; без налаштування/порожнє/інше = вимкнено (без «Check your inbox», email_verification_id не обовʼязковий); AC 21; на FE settings.service.ts має бути `=== 'true'` (зараз `!== 'false'`) + перевернути тест; на релізі створити налаштування зі значенням true (BE dfad97d8 вже на dev)
- 2026-11-11 · DM: Danylo Lozenko з Ilya Bielov · **Danylo Lozenko**: просить глянути коментар у тікеті (focusedCommentId=37977)
- 2026-11-10 · DM: Danylo Lozenko з Ilya Bielov · **Danylo Lozenko**: просить глянути коментар (focusedCommentId=37926)
- 2026-11-10 · #99-technical · **Dmytro Ovcharenko**: «Місце тогла описано в тікеті, це не баг, задача 7951» — Danylo теж, у треді
- 2026-11-10 · DM: Serhii Maystrenko з Ilya Bielov · **Serhii Maystrenko**: «клод попросив вивести настройку в кінцеве місце» (тогл налаштування)
- 2026-11-10 · DM: Serhii Maystrenko з Ilya Bielov · **Ilya Bielov**: Google-реєстрацію не зачіпає — email вже підтверджений Google, кроку «Check your inbox» і коду нема
- 2026-11-09 · DM: Serhii Maystrenko з Ilya Bielov · **Serhii Maystrenko**: «А як тут буде працювати вхід через гугол?»
- 2026-11-09 · DM: Stanislav Chernov з Ilya Bielov · **Stanislav Chernov**: на dev: phone_validation_active=true → sms_verification + email_verification_id + registration (і для гостьової покупки); false → лише email_verification_id + registration; без email_verification_id при email_validation_active=true тепер 400, legacy-шляху нема
- 2026-11-09 · DM: Stanislav Chernov з Ilya Bielov · **Stanislav Chernov**: сокети на dev: signup_email/subscribe|unsubscribe {registrationId}, подія signup_email/verified {email, verification_id}; перехідний період — FE завжди шле email_verification_id + registration
### Деплої (#alerts-product-dev)
- 2026-11-11 · DEV · frontend/monolith dev-v1933 / dev-v1224 · пости GitHub Actions містять ключ (тексту Tasks не повернуто); prod v18.32.0 (monorepo/monolith/frontend) вийшов після
### Прод-помилки (#production-errors, звіт 2026-11-11)
- `400` ×15/24 год · monolith `POST /api/registrations/create` — ендпоінт реєстрації, якого торкається тікет

## section: summary
_updated: 2026-11-11T13:03:38+00:00_

→ Тікет — FE до готового BE: після #999 і #1007 лишилась розбіжність `emailValidationActive` (`!== 'false'` → `=== 'true'`) і текст «start again».

Опис переписано 7 разів — довіряй коментарям Stanislav 09–11.11 (контракт, коди помилок) та kill switch більше, ніж AC1.

## section: description
_updated: 2026-11-11T13:03:38+00:00_

→ Опис актуальний після правок 06–09.11, але AC1 не згадує kill switch `email_validation_active` — він лише в коментарях.

## section: comments
_updated: 2026-11-11T13:03:38+00:00_

→ 11.11 дві нові вимоги: текст «start again» (Danylo) і `=== 'true'` для налаштування (Sergey); FE ще не відповідає.

## section: dev-panel
_updated: 2026-11-11T13:03:39+00:00_

→ FE #999 і #1007 змержені в dev; BE #982 у панелі OPEN, хоча коментарі кажуть merged — розбіжність.

## section: related
_updated: 2026-11-11T13:03:20+00:00_

→ Сусіди не блокують веб-FE: 7851 готовий на проді, 7982 — мобільне/Apple доповнення в Ready for BE, але вплине на правило перевірки email для Apple.

Ризик: AC1/13 кажуть «кожен потік», а 7982 робить виняток для Apple і код-only для мобільних; цей конфлікт формулювань варто узгодити до сертифікації.

## section: related:ISTL-7851
_updated: 2026-11-11T13:03:23+00:00_

→ 7851 уже на проді: send() мовчки пропускає opt-out, а збій пошуку кидає виняток — тож 7951 мусить сам перевіряти opt-out до відправки.

Це потрібно, щоб показати помилку (AC12) і обробити throw. Правила email_validated/bad_email у email-change.service.ts теж повторити.

## section: related:ISTL-7982
_updated: 2026-11-11T13:03:20+00:00_

→ 7982 (мобільні: код без лінка, Apple-email верифікований) ще Ready for BE; веб-скоуп 7951 не міняє, але розширює його на iOS/Android і Apple.

Це продовження 7951, не блокер веб-частини. Перетин: Apple-реєстрація пропускає підтвердження (дотична до AC1/13 про «кожен потік»), тож правило перевірки email на BE має врахувати Apple як верифіковане джерело. Поки 7982 не зроблено, мобільний потік за AC1 піде з веб-лінком, що в апках не працює.

## section: overall
_updated: 2026-11-11T13:05:34+00:00_

→ Залишилась одна зміна після #1007: FE вмикає підтвердження email лише при 'true', відсутнє налаштування = вимкнено (Sergey 11.11, BE уже так).

- Гілка: продовжуємо feature/ISTL-7951-replace-sms-activation-email-confirmation — її коміти вже в dev, не в main; новий коміт поверх, потім /dev-merge.
- Специфікація змінилась ПІСЛЯ мержу #1007 (11.11 11:35): Sergey виправив свій коментар 37848; Stanislav підтвердив, що BE на dev рахує лише 'true'. FE зараз робить навпаки (`!== 'false'`) — на stage/qa/prod без налаштування FE просить підтвердження, а BE його не вимагає.
- Це зміна вимоги, не дефект раунду: повернення не заводжу; у план — нове правило і перевернутий тест.
- «Start again» замість «Email verification id is required» уже в #1007 (план r2, гейт 11.11 12:18); п. 7 Danylo — недосяжні варіанти, вирішено в r2.
- BE #982 у панелі розробки OPEN, хоча коментарі кажуть «на dev» — звірити на плані; налаштування на stage/qa/prod створює seed-скрипт BE під час релізу, реліз разом з мобілкою (ISTL-7982).
- Далі: /dev-plan — дельта-план на одне правило (lane S).
