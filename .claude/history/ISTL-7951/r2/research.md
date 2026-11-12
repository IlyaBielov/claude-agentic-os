---
ticket: ISTL-7951
generated: 2026-11-11T10:47:40+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-11T08:05:38+00:00_

ISTL-7951 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: Підтвердження email під час реєстрації
body: Додати в усі signup-флоу крок «Check your inbox» одразу після email: підтвердження кодом або посиланням, потім крок телефону (SMS за phone_validation_active).
   - Статус: FE #999 змержено в dev 2026-11-09, потім 10.11 Danylo знайшов 6 FE-дефектів · тікет у «FE In progress» з мітками reopen, requirements_changed · передісторія: istl-monorepo#126, ispeedtolead-be#982 · пов'язані ISTL-7851, ISTL-7982
   - Критерії приймання: 1) «Check your inbox» і лист із кодом та кнопкою у 4 флоу · 2) правильний код → крок телефону, тост, email_validated: true · 3) посилання відкриває сторінку з зеленою галочкою, вкладка йде далі сама · 4) працює на іншому пристрої · 5) код після кліку по посиланню теж працює · 6) телефон одразу після підтвердження, SMS як раніше · 7) 4 стани помилок посилання та ідемпотентний повторний клік · 8) неправильний код, ліміт спроб · 9) код чи посилання старше 30 хв, використані або замінені відхиляються · 10) Resend з countdown · 11) зміна email скасовує старе підтвердження · 12) opt-out: лист не шлеться, помилка з лінком на support · 13) без доказу реєстрація повертає 400 · 14) snapshot email_verification, клієнт не може його задати · 15) Google з email_verified без коду, email з токена · 16) Google без email_verified проходить «Check your inbox» · 17) існуючі користувачі не зачеплені
   - Рішення: **Danylo: Google email_verified не перевірявся на BE** → Stanislav: виправлено за AC15/AC16, на dev · **Danylo: застарілий текст листа** → Stanislav: текст оновлено · **Danylo: cooldown 429 без can_resend_at** → Stanislav: тепер повертає can_resend_at
   - Пул реквести: [#999](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/999) — FE, перший PR: підтвердження email кодом або посиланням перед кроком телефону · [#126](https://github.com/iSpeedToLead/istl-monorepo/pull/126) — BE monorepo: код при реєстрації · [#982](https://github.com/iSpeedToLead/ispeedtolead-be/pull/982) — BE моноліт: email-доказ замість SMS (OPEN)
   - Коментарі: Stanislav 04.11: не про AC (release config) · Sergey 06.11: C1 вимога: kill switch email_validation_active + 3 AC · Stanislav 09.11: не про AC (API-контракт) · Yevhen 09.11: C2 вимога: релізити разом з мобілкою · Danylo 10.11: C3 вимога: виправити 6 FE-дефектів · Sergey 10.11: C4 вимога: перенести налаштування в Email settings
context: none
🔴 signals: повернення: Danylo Lozenko 10.11 — тост порожній, код зі старого листа не працює, cooldown одразу, повторний signup пропускає підтвердження, телефон очищується, мобільна вкладка не йде далі · релізити разом з мобілкою (Yevhen 09.11) · requirements_changed/reopen
❓ uncertainties: 7
   1. Повторний signup з тим самим email — скидати verification_id? (default: так, за описом)
   2. Мобільна вкладка без socket-події — що робити? (default: visibilitychange/reconnect після status-ендпоінта)
   3. Перемикач email_validation_active — SMS settings чи Email settings? (default: Email settings)
   4. Реліз FE залежить від ISTL-7982? (default: не релізити до нього)
   5. ispeedtolead-be#982 ще OPEN — чи в dev? (default: уточнити в Stanislav)
   6. Оновлений мокап roadmap-tasks.pen відсутній у вкладеннях (default: перевірити через pencil чи запитати Sergey)
   7. Код зі старого листа в новій вкладці — не слати автоматично новий лист (default: використати can_resend_at)
design: мокапа в Jira немає (лише посилання на pen.dev і roadmap-tasks.pen без вкладення) · 1 вкладення — FE-IMPACT.md
PR: #999 MERGED → dev · #982 OPEN → dev (BE) · #126 MERGED → dev (BE)
completeness: all green
gate: NEEDED (🔴 повернення і реліз з мобілкою, 7 невизначеностей)
artifacts: work/ISTL-7951/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-11T10:47:40+00:00_

### 2026-11-11T11:07:32+02:00 — plan gate
Перемикач email validation: нова панель «Email settings» з вкладеною «Email validation», з «SMS settings» прибрати.
Google без email_verified: робимо в цьому раунді — проходить «Check your inbox».
Нова вкладка з тим самим email після 60 с: код зі старого листа працює, новий лист сам не йде (до 30 хв).

### 2026-11-11T12:02:06+02:00 — user context (вставлений коментар Danylo Lozenko, 2026-11-11)
1. FE: якщо перевірку email увімкнули в адмінці, поки користувач проходить signup без кроку «Check your inbox», на останньому кроці BE повертає 400 «Email verification id is required» і показується технічний попап. Рішення бізнесу: показати зрозумілий текст на кшталт «We need to verify your email. Please start the registration again.» і кнопку, що повертає на початок signup (далі вже з кроком «Check your inbox»).
2. FE + BE: вкладка signup сама перевіряє, чи email уже підтверджено (на телефоні вкладка у фоні пропускає socket-подію signup_email/verified). Рішення бізнесу: вкладка має сама перевіряти. BE: публічний ендпоінт статусу за registration_id (з rate limit), що повертає verified + verification_id, якщо підтвердження є і ще не використане. FE: на visibilitychange і після reconnect сокета викликати його і, якщо email підтверджено, йти далі як після socket-події.
Стан на 2026-11-11: на origin/dev istl-monorepo такого ендпоінта статусу ще нема (є лише send-code, verify-code, confirm-link). Це нова поведінка поза затвердженим планом раунду 2 — рішення про обсяг за Ilya.

### 2026-11-11T12:03:09+02:00 — рішення про обсяг (Ilya)
Вимога 1 Danylo 11.11 (зрозумілий текст і кнопка «почати знову» замість попапа «Email verification id is required») — робимо в цьому ж PR, re-plan після рев'ю. Вимога 2 (вкладка сама перевіряє підтвердження через ендпоінт статусу) — чекає BE, не в цьому PR.

### 2026-11-11T12:18:05+02:00 — plan gate (переплан)
C5: попап «We need to verify your email. Please start the registration again.» + кнопка «Start again» (на початок signup з нуля).
AutoMatch: той самий випадок — під формою «We need to verify your email. Click “Create account” again.», наступний клік відкриває «Check your inbox».
Гостьова покупка («Missing required fields») і /set-password, coupon-club без email-доказу — не в цьому PR, Stanislav і Sergey зараз не питаємо.

### 2026-11-11T12:47:40+02:00 — рішення про обсяг (Ilya, ship gate)
Stanislav Chernov 11.11: GET /api/v2/user/signup/email/status?registration_id=<id> на dev (публічний; 200 {verified, email, verification_id}; 429 VERIFICATION_STATUS_RATE_LIMITED = ще не підтверджено, без повторів у циклі; викликати на visibilitychange і після reconnect сокета, лише поки відкритий «Check your inbox», без таймера; ігнорувати, якщо email інший).
Рішення: вимогу 2 Danylo (вкладка сама перевіряє підтвердження) робимо в цьому ж PR — переплан; раунд повернення закомічено локально (c419bef62), push разом після доробки.

## section: analysis
_updated: 2026-11-11T08:05:38+00:00_

### 3.1 Критичні сигнали
- 🔴 Повернення після PR #999 (змержено 2026-11-09): Danylo Lozenko 2026-11-10 — FE-дефекти: порожній тост (білий текст на білому тлі, не знизу), код зі старого листа не працює в новій вкладці, помилка cooldown одразу при відкритті кроку, повторний signup у тій самій вкладці пропускає підтвердження, поле телефону очищується після помилки гостьової покупки, на мобільному вкладка не переходить далі після кліку з поштового застосунку.
- 🔴 Yevhen Chernyshov 2026-11-09: «РЕЛІЗИТИ РАЗОМ З МОБІЛКОЮ» — реліз прив'язаний до ISTL-7982, яке ще в Ready for BE.
- 🔴 Статус тікета «FE In progress», мітки `reopen`, `requirements_changed` — вимоги змінювались двічі (2026-11-06, 2026-11-09), описи переписано.
- 🟠 Sergey Maystrenko 2026-11-10: просив Іллю перенести налаштування в Email settings → Email validation (у тікеті це в SMS settings) — невідомо, чи зроблено.
- 🟠 Статус-ендпоінт на BE для пропущеної socket-події ще не існує — чекає відповіді бізнесу.
### 3.2 Конфлікти скоупу
- Опис: Google-реєстрація з `email_verified` без коду; у коментарі Stanislav 2026-11-09 «Google: no email proof; SMS as today» — це пізніше виправлено коментарем 2026-11-10 (узгоджено з AC15/AC16). Newest wins: діє опис.
- Опис «SMS stays as today / phone step after email» vs перший коментар Stanislav «sms_verification no longer needed» — той коментар застарілий (сам Stanislav це визнає).
- Kill switch `email_validation_active` (коментар 2026-11-06) не згаданий в AC опису, але є додатковими AC; місце в адмінці суперечить (SMS settings vs Email settings).
- Крок email-confirm додано лише у variant c; a, b, default недосяжні, а опис вимагає всі варіанти.
### 3.3 Декларація невизначеностей
❓ Повторний signup у тій самій вкладці з тим самим email: скидати verification_id чи ні? — (Danylo п.4 vs розділ «Email changed after confirmation») Recommendation: за описом, скидати й показувати «Check your inbox».
❓ Що робити з мобільною вкладкою, що пропустила socket-подію? — («Питання до бізнесу вже поставили») Recommendation: перевірка при visibilitychange/reconnect після появи status-ендпоінта; до того — тільки код.
❓ Де живе перемикач email_validation_active: SMS settings чи Email settings? — (опис vs коментар 2026-11-10) Recommendation: Email settings → Email validation.
❓ Реліз разом з мобільною (ISTL-7982) — чи блокує це мерж FE на main? — («РЕЛІЗИТИ РАЗОМ З МОБІЛКОЮ») Recommendation: не релізити FE до ISTL-7982.
❓ ispeedtolead-be#982 досі OPEN, хоча коментарі кажуть «on dev» — чи змержено BE? — (dev-панель) Recommendation: уточнити в Stanislav перед релізом.
❓ Мокап: «roadmap-tasks.pen» згаданий, але у вкладеннях лише FE-IMPACT.md — оновлений дизайн недоступний у тікеті. Recommendation: перевірити через pencil/MCP або запитати Sergey.
❓ Код зі старого листа в новій вкладці: BE каже «by design», FE не має автоматично слати новий лист — Recommendation: не слати автоматично, використати can_resend_at.
### 3.4 Де живе контент
Опис не порожній і містить Context, AC (17 пунктів), BE/FE-скоуп. Custom fields майже порожні (Requirements — лише заголовки). Додаткові вимоги — у коментарях: kill switch (2026-11-06, +3 AC), API-контракт і коди помилок (Stanislav 2026-11-09/10), список FE-дефектів (Danylo 2026-11-10).
### 3.5 Передісторія
Фіча будується на istl-monorepo#126 і ispeedtolead-be#982 (код-верифікація, S2S check/consume). FE-PR #999 (2026-11-09) уже реалізував підтвердження за кодом/посиланням; ISTL-7851 (opt-out у notification-service) і ISTL-7982 (мобільні клієнти) пов'язані. Гілка FE уже має коміт 7a5540449.

## section: slack-sweep
_updated: 2026-11-11T08:05:24+00:00_

searched: 2026-11-11
queries: "ISTL-7951" · "email validation registration"
results: 20 (14 за ключем, 6 за назвою)
threads: 1
### Згадки (нові → старі)
- 2026-11-10 · DM: Serhii Maystrenko ↔ Ilya · **Serhii Maystrenko**: Клод попросив винести налаштування в «кінцеве місце» (settings placement, замість SMS settings)
- 2026-11-10 · #99-technical · **Dmytro Ovcharenko / Danylo Lozenko**: у треді Dmytro побачив тоглі email validation у SMS settings: «це точно не смс сетінгс», просить Ilya перенести; Serhii Maystrenko підтвердив: «ми перенесемо налаштування»
- 2026-11-10 · DM: Danylo Lozenko ↔ Ilya · **Danylo Lozenko**: просить глянути коментар у тікеті (focusedCommentId=37926)
- 2026-11-10 · DM: Serhii Maystrenko ↔ Ilya · **Ilya Bielov**: Google-реєстрація не зачіпається: email вже підтверджений Google, кроку «Check your inbox» і коду немає, телефон на своєму місці
- 2026-11-09 · DM: Serhii Maystrenko ↔ Ilya · **Serhii Maystrenko**: «А як тут буде працювати вхід через гугол?» (питання відкрите до відповіді Ilya)
- 2026-11-09 · DM: Stanislav Chernov ↔ Ilya · **Stanislav Chernov**: на dev: при phone_validation_active=true слати і sms_verification, і email_verification_id + registration (реєстрація й гостьова покупка); без email_verification_id при email_validation_active=true тепер 400
- 2026-11-09 · DM: Stanislav Chernov ↔ Ilya · **Stanislav Chernov**: сокет signup_email/subscribe|unsubscribe { registrationId }, подія signup_email/verified { email, verification_id }; префікс оточення сервер додає сам
- 2026-11-09 · DM: Ilya ↔ Serhii Maystrenko · **Ilya Bielov**: питання, де стоїть крок «Check your inbox» (опис: після телефону; макет pen.dev: крок 2 з 6, після email)
### Прод-помилки (#production-errors, звіт 2026-11-11)
- `404` ×18/24 год · monolith `POST /api/auth/glogin` — Google-вхід, зачіпається питанням про Google-реєстрацію (можливо не пов'язано)

## section: summary
_updated: 2026-11-11T08:05:38+00:00_

→ Тікет про email-підтвердження при реєстрації: FE #999 уже в dev, але після нього 6 FE-дефектів (Danylo, 10.11) і реліз прив'язаний до мобілки (ISTL-7982).

## section: description
_updated: 2026-11-11T08:05:38+00:00_

→ Опис двічі переписаний (06.11, 09.11); SMS залишається, порядок email → phone; kill switch лише в коментарі.

## section: comments
_updated: 2026-11-11T08:05:38+00:00_

→ Рішення Stanislav 09.11 про «SMS не потрібен» застаріле; діє виправлення 10.11 і коментар про Google; FE-список Danylo — активні дефекти.

## section: dev-panel
_updated: 2026-11-11T08:05:38+00:00_

→ FE #999 MERGED у dev, але BE ispeedtolead-be#982 досі OPEN попри «on dev» у коментарях.

## section: related
_updated: 2026-11-11T08:05:17+00:00_

→ Обидва пов'язані тікети блокують 7951: 7851 майже готовий (STG), 7982 ще Ready for BE — вебу не заважає, але мобільний скоуп і AC не закриті.

Ризик: 7982 змінює правила (Apple = verified, код без лінка), які суперечать «кожен signup потребує підтвердження» в AC1/AC13; їх варто звести до сертифікації.

## section: related:ISTL-7851
_updated: 2026-11-11T08:05:13+00:00_

→ Блокер 7851 вже на STG: opt-out у EmailService.send() мовчки пропускає адресу, а при збої пошуку кидає помилку — реєстрація має це обробити.

Тому 7951 мусить сама перевіряти opt-out до відправки (AC12), щоб показати помилку, і ловити throw. Також 7851 задає правила полів email_validated/bad_email у email-change.service.ts — реєстрація має їм слідувати. Статус Ready for Deploy on STG: майже не блокує, але на проді його ще нема.

## section: related:ISTL-7982
_updated: 2026-11-11T08:05:17+00:00_

→ 7982 (Ready for BE) — мобільні iOS/Android: лише код без лінка, Apple-email вважається верифікованим; це звужує AC1/AC3 7951 для мобільних.

7951 має позначку Mobile development: Yes, а лінк у застосунку не працює (відкриває веб, сокета нема). Apple-реєстрація без коду суперечить AC1 і AC13 7951 — потрібне узгодження правил. BE ще не готовий, тож мобільна частина не сертифікується.

## section: overall
_updated: 2026-11-11T08:06:42+00:00_

→ Тікет повернувся після мержу в dev: Danylo 10.11 знайшов 6 FE-дефектів signup, Sergey просить перенести перемикач в Email settings; продовжуємо ту саму гілку.

- Повернення (Danylo Lozenko, 10.11, коментар 37926): порожній тост, код зі старого листа не працює, cooldown одразу, повторний signup пропускає підтвердження, телефон очищується, мобільна вкладка не йде далі. BE-частину того ж коментаря Stanislav Chernov 10.11 закрив на dev (email з Google-токена, email_verified, can_resend_at у 429) — FE тепер може спиратися на can_resend_at.
- Нова вимога, не дефект: перемикач email validation з SMS settings в Email settings → Email validation (Dmytro Ovcharenko у #99-technical: «це точно не смс сетінгс»; Sergey Maystrenko 10.11: «попросив Ілью перенести»). Наші мержі в dev уже правили руками sms-settings і settings.store — перенесення зачепить ті самі файли.
- Гілка: CONTINUE feature/ISTL-7951-replace-sms-activation-email-confirmation — єдиний коміт уже в dev (PR #999), у main ні; фікси лягають комітами поверх, без rebase, новий PR → dev.
- Реліз: Yevhen Chernyshov 09.11 — релізити разом з мобілкою; ISTL-7982 (Ready for BE) звужує мобільний скоуп: лише код, Apple email вважається підтвердженим. Вебу це не заважає, але реліз не наш крок.
- Не сходиться: ispeedtolead-be#982 досі OPEN, а Stanislav пише «all on dev» — на плані перевірити контракт за кодом origin/dev, а не за словами.
- Мокапа в Jira нема (лише посилання на pen.dev / roadmap-tasks.pen) — збирає /dev-design.
