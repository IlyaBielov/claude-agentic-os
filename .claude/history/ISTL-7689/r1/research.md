---
ticket: ISTL-7689
generated: 2026-10-15T11:06:22+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-15T10:13:34+00:00_

ISTL-7689 · Task · FE In progress (лейбл Reopen) · Natalia Dirieieva → Ilya Bielov
parse: FULL (first parse)
title: Allow Owner, Admin and Buyer to refund any lead bought under the company
body: Дозволити Owner, Admin і Buyer компанії повертати кошти за будь-який company-лід. Перший раунд уже в dev, зараз повернення після QA.
   - Статус: FE PR #895 (2026-10-07) і BE #894 змерджені в dev. Після QA від Oleksii Vasylenko 2026-10-13 це повернення, а не новий скоуп. Гілка `feature/ISTL-7689-allow-owner-admin-buyer-refund` ще не в main, нову не різати. 2026-10-15 тікет передано Ilya. Є вкладення ISTL-7689-FE-IMPACT.md від першого раунду.
   - Критерії приймання: Owner, Admin і Buyer компанії можуть повертати кошти за ліди будь-кого з команди, зокрема за ліди видалених членів. Observer не бачить refund-дії. Обидві кнопки «I need help from the support team» (шапка модалки та Support center на вкладці Info) показуються цим трьом ролям на кожному company-ліді. Правила refund не змінюються. Тікет і листи показують назву компанії та email Owner, а картка MyCRM і повідомлення після сабміту лишаються як зараз. Лист іде requester і Owner, а той, хто купив лід, листа не отримує. Паралельні запити на refund дають лише один refund.
   - Проблема: QA 13.10 знайшов 4 дефекти. Picker на Create Ticket показує personal-ліди Owner і дає 403 (виправлено на BE у #917). Відповідь support приходить лише Owner (виправлено на BE у #917). Support в адмінці не бачить автора повідомлення в company-тікеті (виправити на FE). Лист Zendesk «received a reply» іде Owner-у на його власні повідомлення (потрібне налаштування в Zendesk).
   - Варіанти фіксу: показувати ім'я автора в адмінці, коли `!message.is_from_admin && message.user._id !== message.issue.user`. Ховати поле відповіді для користувача з `issues_list` без `issues_update`. За бажанням показати «Opened by» (`issue.user_from_company`) і запропонувати перемкнути профіль за посиланням /issue/:id.
   - Рішення: Автором коментарів команди в Zendesk лишається Owner, щоб refund атрибутувався компанії. Це рішення Vladimir Timonin (BE) і розходиться з очікуванням QA. Справжній автор вказаний першим рядком коментаря.
   - Пул реквести: [#895](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/895) — перший FE PR: refund для Owner, Admin і Buyer · [#894](https://github.com/iSpeedToLead/ispeedtolead-be/pull/894) — перший BE PR · [#917](https://github.com/iSpeedToLead/ispeedtolead-be/pull/917) — BE-фікси після QA і code review. Jira позначає його MERGED.
context: none
🔴 signals: QA 2026-10-13 — 4 дефекти після мержу #895, повернення (не новий скоуп); лейбл Reopen. 🟠 Коментар BE від 14.10 каже «#917 не змерджено», а Jira показує MERGED станом на 15.10. Перевірити викатку на dev.
❓ uncertainties: 5
   1. Чи ховати галочку «Send duplicate to email» для company refund? AC каже «if the toggle is on», а BE каже, що для company refund вона не діє. (default: сховати для company refund і узгодити з Natalia)
   2. Чи ховати поле відповіді в адмінці для користувача з `issues_list` без `issues_update`? BE віддасть 403. (default: ховати)
   3. Який скоуп FE-раунду? Лише «автор повідомлення в адмінці» плюс canReply для support, чи також `company_attribution`, «Opened by» і підказка перемкнути профіль? Незрозуміло, що вже зроблено в #895. (default: звірити з #895 і взяти лише автора повідомлення та canReply)
   4. Лист Zendesk (тригер, верстка, посилання на prod) — це налаштування Zendesk, не FE і не BE. (default: поза цим тікетом, повідомити QA)
   5. Співробітникам support треба видати `issues_update`. Це зовнішня операційна дія. (default: повідомити команду, не FE-задача)
design: мокапа немає, 6 QA-скріншотів у AC і коментарі (їх описує jira-captions)
PR: FE #895 MERGED → dev · BE #917 MERGED → dev · BE #894 MERGED → dev
completeness: all green
gate: NEEDED (🔴 повернення після QA, 5 відкритих невизначеностей і розбіжність у скоупі щодо автора повідомлення в Zendesk та email-галочки)
artifacts: work/ISTL-7689/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-15T11:06:22+00:00_

### 2026-10-15T13:22:06+03:00 — research gate decisions
Скоуп раунду: автор повідомлення в адмінському перегляді company-тікета (коли !is_from_admin і автор ≠ власник тікета) + приховати поле відповіді в адмінці для support без issues_update (BE дає 403). Без «Opened by» і підказки перемкнути профіль.
Тумблер «Send duplicate to email»: #895 уже ховає його для company refund — у раунд не брати, лише перевірити на dev під час Verify.
Лист Zendesk і видача issues_update support-у — поза FE.

### 2026-10-15T13:31:07+03:00 — plan gate decisions
Автор: правило на кожен вигляд — support бачить ім'я над не-адмінськими повідомленнями не від власника тікета; член команди — над усіма, крім своїх (як зараз).
Поле відповіді: ховається для issues_list без issues_update на будь-якому тікеті.
Доказ: ★ unit для AC1 і AC2; ручна перевірка на Verify — автор під ilya-admin, поле відповіді через page.route-мок credentials, без запису в stl-dev.

### 2026-10-15T13:51:36+03:00 — review gate decisions
canReply: plan-gate pick «на будь-якому тікеті» rested on a wrong premise (BE 403 depends on ownership). Fix: hide the reply box for issues_list without issues_update only when the ticket is neither the viewer's own nor their company's (isMyIssue() false).

### 2026-10-15T14:06:22+03:00 — review gate (round 2) decisions
Pre-existing bug fixed in this ticket: on a company ticket the reply box stays hidden while the company role is not loaded (null); shown once the role is a non-observer role.

## section: analysis
_updated: 2026-10-15T10:13:03+00:00_

### 3.1 Критичні сигнали
- 🔴 Oleksii Vasylenko, 2026-10-13 (QA після мержу FE PR #895 від 2026-10-07): чотири знахідки — це **повернення**, а не новий скоуп (вимоги з опису порушені). Лейбл тікета `Reopen`, статус `FE In progress`, 2026-10-15 тікет передано Ilya Bielov.
  - Minor, picker Create Ticket показує personal-ліди Owner → 403 (BE-фікс у PR #917, FE змін не потребує).
  - Major, відповідь support приходить лише Owner, а не requester («Фікс: BE», у PR #917).
  - Improvement, support не бачить автора повідомлення в company-тікеті — «Фікс: FE» (обсяг цього раунду).
  - Лист Zendesk «received a reply» Owner-у на власні повідомлення — BE/Zendesk-налаштування, не FE.
- 🟠 Vladimir Timonin, 2026-10-14: BE PR #917 у Jira позначений MERGED (оновлено 2026-10-15), хоча його коментар каже «ще не змерджено, перевіряти після мержу та викатки на dev» — перевірити, що викатка на dev відбулась.

### 3.2 Конфлікти скоупу
- Опис вимагає «Refund emails … show company name and Owner email» і лист «requester + Owner», а також Observer не бачить refund-дію. BE-хендофф: для company refund галочка «Send duplicate to email» не діє, requester завжди отримує лист — суперечить AC «If the toggle Send duplicate to email is on, refund email is sent to both…». Потребує рішення PM/QA (BE каже «може лишитись або бути прихованою»).
- Автор повідомлення в Zendesk лишається Owner (рішення BE через атрибуцію компанії), а QA вважає це дефектом — явна розбіжність між вимогою атрибуції та очікуванням QA.

### 3.3 Декларація невизначеностей
❓ Чи ховати галочку «Send duplicate to email» для company refund? — AC каже «if the toggle is on», BE-хендофф каже «no effect there». Recommendation: сховати для company refund, узгодити з Natalia.
❓ Показ поля відповіді в адмінці для користувача з `issues_list` без `issues_update` — BE дає 403. Recommendation: ховати поле, як радить Vladimir.
❓ Скоуп FE-раунду: з чотирьох знахідок QA тільки одна (автор повідомлення в адмінці) — FE. Також потенційно FE: admin-відображення `company_attribution`, «Opened by», пропозиція перемкнути профіль за посиланням /issue/:id — з хендоффу §5 неясно, чи вже зроблено в #895. Recommendation: звірити зі змердженим #895 і планом, лишити лише «автор повідомлення» + canReply для support.
❓ Лист Zendesk (тригер, верстка, посилання на prod) — поза FE/BE, потрібен адмін Zendesk. Recommendation: не в цьому тікеті, повідомити QA.
❓ Роль/permission: співробітникам support потрібне `issues_update` — зовнішня операційна дія. Recommendation: повідомити команду, не FE-задача.

### 3.4 Де живе контент
Description містить проблему/рішення/out of scope; AC — у полі Acceptance criteria (Permissions, Lead details buttons, Refund behavior, Attribution & notifications). Реальна FE-специфікація — у коментарі Vladimir Timonin (2026-10-02, оновлено 2026-10-05): розділи 1–5 (правило видимості, `company` у POST /issues, `?company` у читанні, відповіді, admin `company_attribution`). Нові вимоги — у коментарі QA 2026-10-13 (4 дефекти) і відповіді BE 2026-10-14 з розділом «Для фронтенду». Скріншоти AC #1–4 та два скріншоти QA (jira-captions) — частина вимог.

### 3.5 Передісторія
Перший раунд: FE PR #895 (`b97a0b01d`, 2026-10-07, змерджено в dev, не в main) + BE PR #894 (2026-10-05, змерджено) і #917 (2026-10-15, фікси за рев'ю та QA). Є вкладення ISTL-7689-FE-IMPACT.md (звіт першого раунду). Історії `.claude/history` немає. Згадок інших тікетів немає.

## section: slack-sweep
_updated: 2026-10-15T10:12:55+00:00_

searched: 2026-10-15T10:14:00Z
queries: "ISTL-7689" · "refund buyer"
results: 30 (10 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-15 · DM: Vladimir Timonin → Ilya · **Vladimir Timonin**: «Передал таск тебе. Бэкенд залил на Дев, в тикете оставил комментарий, что надо сделать на фронте. Плюс был комментарий от Лёши для фронта» — тікет повернули на FE з новими вимогами
- 2026-10-05 · DM: Vladimir Timonin → Ilya · **Vladimir Timonin**: перше передання тікета: «Бэкенд залил на Дев, в тикете оставил комментарий, что надо сделать на фронте»
- 2026-09-28 · #istl-grooming · **Natalia Dirieieva**: тікет у списку грумінгу на 13:00 (разом з ISTL-7604)
- ~ 2026-09-10 · #announcements · **Sergey Maystrenko**: реліз 18.11.0 — «Gate the "Make a Refund" button: block bonus-only orders and orders without a Support Center refund ticket» — суміжне обмеження тієї ж кнопки
### Деплої (#istl-deploy)
- 2026-10-15 13:08 · Github Actions — деплой із ISTL-7689 у Tasks (вміст поста MCP не віддає); за 2 хв Vladimir пише, що BE на dev
- 2026-10-07 15:27 · Github Actions — деплой із ISTL-7689 (день мержу FE PR #895 у dev)
- 2026-10-05 18:00 · Github Actions — деплой із ISTL-7689 (перший BE на dev)

## section: summary
_updated: 2026-10-15T10:13:03+00:00_

→ Повернення після QA 13.10: FE-раунд — автор повідомлення в адмінці та поле відповіді для support; решта дефектів BE/Zendesk.

Перший раунд (#895) уже в dev; нову гілку не різати. Не плутати, що BE #917 позначений MERGED, хоч Vladimir 14.10 писав «не змерджено». Галочка duplicate-email суперечить AC.

## section: description
_updated: 2026-10-15T10:13:03+00:00_

→ Опис чіткий і повний; вимога «email requester + Owner» уже суперечить реальній BE-поведінці (галочка не діє).

## section: custom-fields
_updated: 2026-10-15T10:13:03+00:00_

→ AC покриває permissions/кнопки/атрибуцію, але не support-сторону (автор повідомлень, canReply) — це нові вимоги з коментарів.

## section: comments
_updated: 2026-10-15T10:13:03+00:00_

→ Справжня FE-специфікація — у коментарях Vladimir (02.10/14.10) і QA 13.10, а не в описі; з 4 дефектів FE лише один.

## section: dev-panel
_updated: 2026-10-15T10:13:03+00:00_

→ FE #895 і BE #894/#917 усі MERGED; фікс QA — нові коміти на гілці #895, її в main ще нема.

## section: changelog
_updated: 2026-10-15T10:13:03+00:00_

→ 9 переназначень, лейбл Reopen, AC правили 28.09; змістовних змін після QA в полях немає — вимоги прийшли коментарями.

## section: attachments
_updated: 2026-10-15T10:12:54+00:00_

→ №5–6 (13.10) — QA-повернення: чат і лист Zendesk без автора для Owner/Admin; лист формує шаблон Zendesk, не FE.

№5: у чаті тікета 162023 повідомлення лише «Owner» та «Admin», без імені автора; №6: у листі ім'я є лише в цитаті, аватар накладається на дату.
№1–4 (28.09) — мокапи AC: help-кнопки, Refunded з Details неактивним, тумблер Send duplicate to email; стан для company-рефанду на них не показано.
Тумблер на №4 видно при неактивному Create Ticket, хоча FE-IMPACT каже, що для company-рефанду його сховано.

## section: git
_updated: 2026-10-15T10:13:03+00:00_

→ продовжуємо feature/ISTL-7689-allow-owner-admin-buyer-refund: перший раунд (b97a0b01d, PR #895) уже в dev з 2026-10-07, нові правки — комітами поверх неї

Гілки в main немає, тож правило «одна гілка на тікет» веде на ту саму гілку; після фіксу — повторний мерж у dev. Локального work/ від першого раунду й history немає: план першого раунду доведеться відновлювати з коміту b97a0b01d.

## section: slack
_updated: 2026-10-15T10:13:03+00:00_

→ Vladimir 2026-10-15 повернув тікет на FE: BE знову на dev (деплой 13:08), нові FE-вимоги в Jira-коменті + окремий комент від Льоші

Перше передання було 2026-10-05, FE змержили 10-07 — тобто це другий раунд, а не баг-репорт QA. Обидва коменти треба взяти з Jira, у Slack їхнього змісту немає. ~-хіт про реліз 18.11.0 (гейт кнопки «Make a Refund» для bonus-only і без support-тікета) — суміжна логіка тієї ж кнопки, її не можна зламати.

## section: overall
_updated: 2026-10-15T10:13:49+00:00_

→ QA-повернення першого раунду (#895 у dev): на FE лишився один дефект — автор повідомлення в company-тікеті в адмінці; решту закрили BE #917 і Zendesk

1. Скоуп раунду звузити до автора повідомлення в адмінці та приховування поля відповіді без issues_update; «Opened by» і підказку перемкнути профіль не брати, поки не звірено з #895.
2. Галочка «Send duplicate to email» для company refund: AC і BE розходяться (скрін №4 vs FE-IMPACT) — рішення за Natalia, на Plan.
3. Перед Verify перевірити, що BE #917 справді на dev: коментар 14.10 каже «не змерджено», деплой 2026-10-15 13:08 і DM Vladimir кажуть, що вже так.
4. Лист Zendesk і видача issues_update support-у — поза FE, лише повідомити QA/команду.
Наступний крок — /dev-workspace на гілці feature/ISTL-7689-allow-owner-admin-buyer-refund; локального work/ першого раунду немає, план відновлюється з b97a0b01d.
