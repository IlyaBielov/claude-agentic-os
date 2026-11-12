---
ticket: ISTL-7951
generated: 2026-11-09T14:05:58+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-09T12:40:20+00:00_

ISTL-7951 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: DELTA (4 changes)
title: Підтвердження email при реєстрації (крок «Check your inbox» перед телефоном)
body: Додати у всі реєстрації крок «Check your inbox» (код із 6 цифр або кнопка «Confirm email» у листі; вкладка йде далі сама через сокет) одразу після email, а крок телефону поставити відразу після підтвердження; SMS-верифікація телефону лишається як є.
   - Статус: FE In progress · BE на dev і готовий для FE (Stanislav 09.11, сокет-події підтверджені в Slack) · опис змінено 09.11 — SMS НЕ замінюється, змінено лише порядок кроків · код реалізований за старим описом (48 файлів, не закомічено), потребує переробки · база: istl-monorepo#126 і ispeedtolead-be#982, пов'язаний ISTL-7851 (Test on dev)
   - Критерії приймання: 1) після email у main signup, get-leads-signup, auto-match-signup і гостьовій покупці видно «Check your inbox» і приходить лист; без підтвердження до телефону не пройти · 2) правильний код → крок телефону, тост «Email confirmed», email_validated: true · 3) клік «Confirm email» → loader і зелена галка, вкладка сама йде на телефон і показує тост · 4) лінк працює на іншому пристрої · 5) код з того ж листа працює і після кліку · 6) телефон одразу після підтвердження в усіх варіантах, SMS-код за phone_validation_active як сьогодні · 7) expired/replaced/used/invalid лінки мають свої повідомлення, повторний клік — успіх · 8) неправильний код не пускає, після ліміту потрібен новий · 9) код/лінк старші за 30 хв, використані чи замінені відхиляються · 10) Resend недоступний до кінця відліку · 11) «Change it» повертає на email, старі код і лінк не діють, реєстрація без підтвердження нового email — 400 · 12) opt-out: лист не шлеться, помилка з посиланням на support · 13) без валідного id або з id іншої реєстрації — 400 · 14) email_verification у registrations, клієнт не може його задати · 15) Google без коду, телефон на місці · 16) існуючі користувачі без змін · додано 06.11: 18) з вимкненим email_validation_active усі потоки без email-кроку, email_validated: false, verified_via: 'skipped_disabled' · 19) з увімкненим усе за описом · 20) перемикання в адмінці діє без деплою
   - Рішення: **Ilya Bielov: де крок Check your inbox — після телефону (опис) чи одразу після email (макет)** → Sergey Maystrenko: одразу після email, потім телефон (Slack) · **Ilya Bielov: чи вносити тумблер email_validation_active у цей тікет** → Sergey Maystrenko: так, FE пропускає крок за налаштуванням + тумблер у Admin → Settings → SMS settings (коментар 06.11) · **Ilya Bielov: назви сокет-подій** → Stanislav Chernov: signup_email/subscribe|unsubscribe { registrationId } і signup_email/verified { email, verification_id } фінальні (Slack)
   - Пул реквести: [#126](https://github.com/iSpeedToLead/istl-monorepo/pull/126) — перший BE PR: код підтвердження, MERGED · [#982](https://github.com/iSpeedToLead/ispeedtolead-be/pull/982) — перший PR монолита: приймання email-доказу, OPEN
   - Коментарі: Stanislav 04.11: не про AC (release config) · Sergey 06.11: змінює AC — kill switch, AC 18–20 · Stanislav 09.11: підтверджує AC 2–3, 7, 11 — контракт BE; «sms_verification не потрібен» суперечить опису 09.11
context: 1 note(s) honored — перечитано опис 09.11, зафіксовано в analysis ### 🆕 Context judgment 2026-11-09T12:39:45Z
🔴 signals: Опис 09.11 перевернув скоуп (SMS лишається, телефон після підтвердження email) — код за старим описом · Kill switch 06.11 лише в коментарі
❓ uncertainties: 4
   1. Чи вимагає BE sms_verification разом з email_verification_id, коли phone_validation_active on (коментар Stanislav каже «не потрібен», опис — SMS як сьогодні) (default: FE шле обидва, якщо SMS-код є; уточнити зі Stanislav)
   2. PR #982 OPEN у панелі, коментар каже merged у dev (default: вважати BE готовим, перевірити на dev)
   3. Що бачить користувач, якщо email_validation_active вимкнули після завантаження сторінки (default: загальна помилка)
   4. Новий .pen 34456 ще не переглянуто; /auth/confirm-email у white-label DealSpeed (default: відкрити через pencil MCP, перевірити guards)
design: 1 .pen-вкладення roadmap-tasks.pen (оновлене, 01.1–01.4; 01.3 з роллю застарів) · Figma-лінків немає → дивитись через pencil MCP
PR: #126 MERGED → dev (istl-monorepo) · #982 OPEN → dev (ispeedtolead-be)
completeness: all green
gate: NEEDED (🔴 перевернутий скоуп, 4 відкриті невизначеності)
artifacts: work/ISTL-7951/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-09T14:05:58+00:00_

### 2026-11-09T10:59:24Z — research gate
Вимикач email_validation_active: так, у цей тікет — FE пропускає крок за налаштуванням + тумблер у Admin → Settings → SMS settings (AC 18–20).

### 2026-11-09T11:27:35Z — plan gate
Місце кроку Check your inbox: відкрите — питаємо Sergey (опис: після телефону; макет: одразу після email). До відповіді будуємо після телефону, крок має легко переставлятися в allSteps().
Сокет: питаємо Stanislav; до відповіді авто-перехід на рев'ю перевіряється моком події.

### 2026-11-09T11:42:16Z — відповідь Sergey (Slack DM)
Місце кроку Check your inbox: одразу після вводу email, а потім уже телефон — «то AI-шка трохи заплуталась в кроках». Макет pen.dev (крок 2 з 6, роль третя) правий; опис тікета в цій частині застарів.

### 2026-11-09T12:01:21Z — відповідь Stanislav (Slack DM)
1) На dev задеплоєно signup_email/subscribe { registrationId } і signup_email/unsubscribe { registrationId } (без токена); подія signup_email/verified { email, verification_id } у кімнату signup_email/<registrationId> — назви фінальні; префікс оточення сервер додає сам за origin. Перевірено на dev: підтвердження за посиланням → подія приходить.
2) Реєстрація без email_verification_id за старим SMS-правилом — свідомий перехідний період; після релізу FE BE стане строгим (400). FE завжди шле email_verification_id + registration.

- 2026-11-09T12:39:45Z · /dev-research: тікет змінено Sergey 09.11 12:30 (опис, критерії, новий .pen) — ticket.md уже перезавантажено, дельта: SMS-верифікація телефону лишається, крок телефону одразу після Check your inbox у всіх варіантах і потоках. Перечитати опис і критерії повністю; код уже реалізований за старим описом (48 файлів, не закомічено).

### 2026-11-09T12:43:03Z — research gate
SMS на кроці телефону: суперечність Stanislav (коментар 09.11: sms_verification не потрібен) vs Sergey (опис 09.11 12:30: SMS як сьогодні, BE вимагає обидва) — питаємо Stanislav; до відповіді не вирішено.

### 2026-11-09T13:01:31Z — plan gate r3
SMS-суперечність (Stanislav vs Sergey): чекаємо Stanislav. Реалізація: SMS-крок, гостьова SMS, AutoMatch SMS-доказ — як у плані (шлемо обидва id); блок Profile → Account «verify your phone» НЕ повертаємо, доки Stanislav не відповість (ризик заблокувати нових користувачів).

### 2026-11-09T13:23:13Z — відповідь Stanislav (Slack)
BE оновлено під опис Sergey, уже на dev: при phone_validation_active=true шлемо і sms_verification, і email_verification_id + registration (реєстрація й гостьова покупка); при false — лише email_verification_id + registration; без email_verification_id при email_validation_active=true — 400, legacy-шляху нема. На dev зараз phone_validation_active=false. Суперечність Stanislav/Sergey знята; блок Profile → Account повертаємо за планом.

- 2026-11-09T15:58:31+02:00 · /dev-review: Stanislav 09.11 (Jira) — гостьова покупка POST /api/payment/first-time-lead тепер слідує phone_validation_active, як реєстрація; людина: при вимкненому тумблері гість не отримує SMS-код (email → inbox → телефон → оплата), при увімкненому — SMS як сьогодні. Решта контракту Stanislav з FE збігається.

- 2026-11-09T16:05:58+02:00 · /dev-plan: дельта до плану r3: (1) гостьова покупка першого ліда — SMS-код лише при phone_validation_active=true, при вимкненому email → inbox → телефон (перевірка номера: зайнятий / VoIP / opt-out, як у реєстрації без коду) → оплата, без sms_verification (коментар Stanislav 09.11, BE checkGuestSmsVerification на origin/dev); (2) фікс R1 з fix-list round 4 — гостьовий AutoMatch, захист від подвійного submit «Create account» на час checkEmail → ensureRegistrationId → діалог

## section: analysis
_updated: 2026-11-09T12:40:20+00:00_

### 3.1 Критичні сигнали
🔴 Scope change (Sergey Maystrenko, 2026-11-06, 3 дні тому): «Scope addition: kill switch for email confirmation» — новий сетинг `email_validation_active` з тумблером в Admin → Settings → SMS settings, FE пропускає крок «Check your inbox» у всіх потоках, BE приймає реєстрацію без `email_verification_id`. В описі тікета цього немає, лише в коментарі.
🔴 «Change after design review (2026-11-06)»: опис переписано 4 рази того ж дня — кнопка «Confirm email» тепер сама підтверджує адресу, вкладка реєстрації рухається далі через сокет. Це новий скоуп (link token, confirm-link, socket relay, лендінг), а не початковий. Дизайн оновлено у roadmap-tasks.pen.
🟡 ISTL-7851 (Ready for test on dev) блокує: opt-out у EmailService.send() пропускає лист мовчки, а при збої пошуку кидає помилку — цей сценарій треба обробити.

### 3.2 Конфлікти скоупу
- Kill switch: опис + AC 1–17 вимагають код завжди, а коментар від 2026-11-06 дозволяє реєстрацію без нього (AC 12 «без valid verification id → 400» суперечить «while the setting is off»). Це не конфлікт, а умова; план має явно розділити стани on/off.
- Коментар Станіслава (2026-11-09) каже «sms_verification no longer needed», а release-коментар (2026-11-04) — BE приймає обидва шляхи до окремого фоллоу-апу. FE має не слати `sms_verification`, але не покладатися на видалення SMS-шляху в BE.
- Шляхи: в описі `POST /user/signup/email/confirm-link`, у коментарі `/api/v2/user/signup/email/confirm-link`; брати Swagger/коментар BE.

### 3.3 Декларація невизначеностей
❓ Правило унікальності телефону не вирішене — «decide on and implement the rule» (auth.js:661; без SMS ніхто не матиме phone_validated). Recommendation: це BE-частина, FE нічого не вирішує; уточнити в Stanislav, що обрано.
❓ Дизайн лише у `.pen`-файлі (roadmap-tasks.pen, вкладення 34436) і на app.pen.dev, Figma-лінків немає — скріни 01.1–01.4 FE бачить лише через pencil MCP. Recommendation: відкрити pen-файл через MCP на етапі дизайну.
❓ PR #982 (ispeedtolead-be) у dev-панелі `OPEN`, а коментар від 2026-11-09 каже «merged into dev» (запис 2026-11-05). Recommendation: вважати BE на dev готовим за коментарем, але перевірити перед тестами.
❓ Гілка `feature/ISTL-7951-signup-email-socket` у stl-websocket без PR — чи розгорнуто сокет-хендлери на dev? Recommendation: уточнити, без цього AC 3–4 не перевірити.
❓ Деталі UI kill switch: що показує FE юзеру, який завантажив сторінку до вимкнення («FE may still show the step») — Recommendation: якщо BE повертає 4xx без id, показати загальну помилку.
❓ Адмінка (Admin → Settings → SMS settings, settings.store.ts) — чи входить у FE-частину цього тікета; хто робить. Recommendation: так, вважати FE (Ilya Bielov).
❓ Ролі/permissions для нових публічних сторінок не вказані, але `/auth/confirm-email` має бути публічною і працювати в white-label (DealSpeed) — Recommendation: перевірити guards маршруту.

### 3.4 Де живе контент
Опис містить усе (Context, How it works, Scope, AC, Possible conflicts). Custom fields порожні (Requirements — лише заголовки Business/Stakeholder/Solution). Додатковий скоуп (kill switch + 3 AC) і FE-контракт з помилками (коди LINK_*, VERIFICATION_*, EMAIL_OPTED_OUT, autocomplete="one-time-code", confirm лише через POST, не на GET-prefetch) — лише в коментарях.

### 3.5 Передісторія
Базу вже зроблено на dev: istl-monorepo#126 (MERGED) і ispeedtolead-be#982 — signup_email_verifications, send/verify code, S2S check/consume, `email_verification_id` у registration. Пов'язаний ISTL-7851 (opt-out/bad_email) — правила полів `email_validated` / `bad_email`. На FE слідів у git немає (0 гілок, 0 комітів).

### 🆕 Delta judgment 2026-11-09T12:45Z
🔴 Опис змінено 09.11 (Sergey, 2 правки). Скоуп перевернуто: SMS-верифікація телефону НЕ замінюється, а лишається (керується phone_validation_active). Новий порядок: email → «Check your inbox» → телефон (+ SMS-код, якщо ввімкнено) → решта кроків. Усе, що в попередньому аналізі і дайджесті говорило «замість SMS», «phone_validated: false», «Profile → Account без верифікації телефону», застаріло. AC тепер 16 (1–16), перенумеровані; кроку ролі одразу після підтвердження більше немає (дизайн 01.3 застарів, про це сказано в описі).
🔴 Код, реалізований за старим описом (48 файлів, не закомічено), потребує перегляду: телефон одразу після підтвердження email, у всіх варіантах auth-store (default, a, b, c) і потоках.
🟡 Новий .pen (34456 замість 34436) — дизайн оновлено; ISTL-7851 тепер Test on dev.
Знято з невизначеностей: місце кроку (відповідь Sergey у Slack і опис збігаються: одразу після email, потім телефон); сокет (Stanislav, Slack: signup_email/subscribe|unsubscribe і signup_email/verified фінальні, перевірено на dev); правило унікальності телефону (SMS лишається, BE не змінюється).
Нове: ❓ коментар Stanislav 09.11 («sms_verification is no longer needed») і release-коментар («phone_validation_active … лише для старих клієнтів») суперечать новому опису. Чи вимагає BE при реєстрації sms_verification (коли phone_validation_active on) разом з email_verification_id — незрозуміло. Recommendation: FE шле обидва за наявності SMS-коду; підтвердити зі Stanislav.
Kill switch (коментар 06.11, AC 18–20) лишається чинним і не винесений в опис; 06.11-AC 1–3 — окрема нумерація від AC 1–16.

### 🆕 Context judgment 2026-11-09T12:39:45Z
Нотатка «/dev-research: тікет змінено Sergey 09.11 12:30 … SMS-верифікація телефону лишається, крок телефону одразу після Check your inbox у всіх варіантах і потоках» — перечитано опис і критерії повністю; висновки в блоці Delta judgment вище. Попередні нотатки (email_validation_active у скоупі — так; місце кроку — після email; сокет і BE-контракт — відповіді Stanislav) враховані, найновіше виграє: місце кроку = одразу після email, порядок «email → confirm → phone».

## section: slack-sweep
_updated: 2026-11-09T12:40:02+00:00_

searched: 2026-11-09
queries: "ISTL-7951" · "SMS activation email confirmation"
results: 8 (8 за ключем, 0 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-11-09 · DM: Ilya Bielov з Stanislav Chernov · **Stanislav Chernov**: на dev задеплоєно signup_email/subscribe|unsubscribe { registrationId } (без токена); подія signup_email/verified { email, verification_id } у кімнату signup_email/<registrationId> — назви фінальні, префікс оточення сервер додає сам. «/api/auth/registration» без email_verification_id зараз іде за старим SMS-правилом (свідомий перехідний період); після релізу FE буде строго: email_validation_active=true без email_verification_id — 400. «на фронті завжди надсилайте email_verification_id + registration»
- 2026-11-09 · DM: Ilya Bielov з Sergey Maystrenko · **Ilya Bielov**: питає, де саме крок «Check your inbox» — в описі після телефону (перед роллю), в макеті pen.dev крок 2 з 6 одразу після email; який варіант правильний. Відповіді в пошуку немає
- 2026-11-09 · DM: Ilya Bielov з Stanislav Chernov · **Ilya Bielov**: два питання щодо назв сокет-подій і поведінки реєстрації без email_verification_id (відповідь вище)
- 2026-11-06 · DM: Ilya Bielov з Sergey Maystrenko · **Ilya Bielov**: просить колл по дизайну, бо плутається в ISTL-7951; відповіді в пошуку немає
### Деплої (#alerts-product-dev)
- 2026-11-09 · DEV · frontend (dev-v1919 14:24 IST; також 12:32–12:39 поряд dev-v1916/v1918) · автор мержу не видний (текст бот-постів порожній) — ключ ISTL-7951 у Tasks in this deploy
- 2026-11-05 · DEV/STAGE · monolith/frontend (17:19 і 17:26 IST, поряд dev-v1196, v18.29.0-rc1) · автор не видний — ключ ISTL-7951 згаданий
- 2026-11-06 · DEV · ISTL-7851 (BE-залежність) згаданий у пості 14:54 IST поряд dev-v1201 monolith / dev-v411 monorepo · автор не видний

## section: summary
_updated: 2026-11-09T12:40:20+00:00_

→ Скоуп перевернуто 09.11: SMS лишається, змінюється лише порядок email → Check your inbox → телефон; старий код і дайджест частково застарілі.

Не довіряй коментарям Stanislav про «sms_verification no longer needed» — опис новіший. Kill switch живе лише в коментарі 06.11.

## section: description
_updated: 2026-11-09T12:40:20+00:00_

→ Опис 09.11 переписано: 16 AC, телефон після підтвердження email, SMS за phone_validation_active; дизайн 01.3 (роль) застарів.

## section: comments
_updated: 2026-11-09T12:40:20+00:00_

→ Коментар Stanislav 09.11 («sms_verification не потрібен») суперечить новому опису; kill switch 06.11 досі не в описі.

## section: dev-panel
_updated: 2026-11-09T12:40:20+00:00_

→ #982 OPEN у панелі, хоча коментар каже merged у dev; гілка stl-websocket без PR, але сокет на dev працює (Slack).

## section: changelog
_updated: 2026-11-09T12:40:20+00:00_

→ Опис правили 6 разів за 06–09.11, останнє 09.11 12:30 — новий .pen 34456 замість 34436.

## section: attachments
_updated: 2026-11-09T12:39:54+00:00_

→ Єдине вкладення — .pen-дизайн (екрани 01.1–01.4) не переглянуто: формат лише через pencil MCP, тож макетів ніхто не бачив.

▲ Вміст 34456_roadmap-tasks.pen не перевірено; у каталозі є ще 34436_roadmap-tasks.pen, якого нема в INDEX.md (ймовірно, стара версія дизайну).

## section: related
_updated: 2026-11-09T12:39:52+00:00_

→ Один зв'язок: ISTL-7851 (opt-out у notification-service) — перетин по AC12 і правилах email_validated/bad_email, не по обсягу.

## section: related:ISTL-7851
_updated: 2026-11-09T12:39:52+00:00_

→ Блокер ISTL-7851 (Test on dev): opt-out у EmailService.send() мовчки пропускає адресу, а збій пошуку кидає помилку — реєстрація мусить це обробити.

Тут це не блокує сертифікацію: 7851 уже на тестуванні, але ця задача все одно сама перевіряє opt-out ДО відправки (AC12), щоб показати помилку з лінком на підтримку. Також 7851 задає правила email_validated/bad_email у email-change.service.ts — реєстрація має їх повторити. Перевірити на dev після мержу 7851.

## section: overall
_updated: 2026-11-09T12:40:43+00:00_

→ Скоуп перевернуто 09.11: SMS-перевірка телефону лишається, телефон одразу після Check your inbox; 48 файлів коду треба переробити під це

- Sergey 09.11 12:30 (опис): SMS-верифікація телефону як сьогодні за phone_validation_active; крок телефону переїжджає одразу після Check your inbox у всіх варіантах і потоках (крім Google); BE вимагає email_verification_id «на додачу» до SMS-перевірки.
- ⚠ Дві людини: Stanislav 09.11 (коментар у Jira) — «sms_verification не потрібен»; Sergey 09.11 12:30 (опис) — SMS-перевірка лишається як сьогодні. Не вирішено — питання для плану або для Stanislav.
- Stanislav 09.11 (Slack): сокет-події на dev, назви фінальні; після релізу FE без email_verification_id при увімкненому тумблері — 400.
- Код (не закомічено) зроблений за старим описом: прибрано SMS з кроку телефону, гостьової покупки й AutoMatch, телефон не валідується, Profile без верифікації — це тепер треба повернути; крок email-confirm, сторінка з листа, сокет, тумблер — лишаються.
- Новий .pen (34456) ще не переглянуто; 01.3 з роллю застарів.
