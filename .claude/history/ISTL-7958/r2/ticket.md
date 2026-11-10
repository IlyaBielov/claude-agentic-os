---
ticket: ISTL-7958
type: Task
generated: 2026-11-09T09:07:48+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7958 — [ACTIVATION] [HOT FEATURE] A/B test new header on the affiliate signup page

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7958

**Type:** Task  |  **Status:** Ready for FE  |  **Priority:** Hot Feature
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-11-05  |  **Updated:** 2026-11-09  |  **Labels:** Growthbook, hot-feature, reopen

## 🆕 Delta

- 🆕 **new comment** by Karmanov.artem0102 *(2026-11-09)*
- 🔀 status: FE In progress → **Ready for FE**
- ✏️ **description edited**
- ✏️ **field edited: Status category**
- 📎 new attachment: `34442_ISTL-7958_AC-3_TC-3.4_FAIL.png`
- 📎 new attachment: `34445_ISTL-7958_AC-3_TC-3.4_RETEST_control-plain.png`
- 📎 new attachment: `34446_ISTL-7958_AC-3_TC-3.4_RETEST_fbclid.png`
- 📎 new attachment: `34443_ISTL-7958_AC-3_TC-3.6_path_FAIL.png`
- 📎 new attachment: `34439_ISTL-7958_AC-6_TC-6.1_FAIL.png`
- 📎 new attachment: `34441_ISTL-7958_AC-8_TC-8.6_reserve_FAIL.png`
- 📎 new attachment: `34444_ISTL-7958_AC-8_TC-8.6_RETEST_throttled-legacy.png`
- 📎 new attachment: `34440_ISTL-7958_AC-8_TC-8.8_FAIL.png`
- 📎 new attachment: `34433_ISTL-7958-FE-IMPACT.md`
- 🔗 new PR #991 (MERGED)
- 🔗 `ISTL-7957` (blocks): BE IN PROGRESS → **Canceled**

## Description

Description: It is requested to run an A/B test of two new headers for the standard affiliate signup page, which currently shows RJ Bates' photo to all affiliates. Ready-made code for both variants is attached as zip archives. Each one is a static page (index.html + assets/) with setup notes in its README.md.

Group A: 50% of visitors who open the standard affiliate page see variant A (aff-page.zip).

Group B: 50% of visitors who open the standard affiliate page see variant B (aff-page-c.zip).

Excluded: visitors from affiliates who have their own custom page (for example, RJ Bates: app.ispeedtolead.com/titanium) are not part of the test and keep seeing their custom page.

RJ Bates page: within this ticket, the page that RJ Bates' affiliate link leads to is also updated with the new version from RJ.zip. This page is not part of the A/B test.

Goal: increase the share of affiliate visitors who create an account.

Acceptance criteria:

- Visitors of the standard affiliate page are split 50/50 between variant A and variant B.

- Visitors from affiliates with a custom page are not included in the test and see their custom page.

- Visitors from RJ Bates' link see the updated RJ Bates page from RJ.zip.

- A visitor sees the same variant on every visit.

- Each signup can be attributed to the variant the user saw.

- The affiliate code and UTM parameters from the page URL are kept when the user goes to signup.

Related: blocked by 

ISTL-7957
Canceled

(both variants promise a $100 bonus)

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
To Do

### Requirements
Business
Stakeholder
Solution

### Business owner
Andriy Vytvytskyi

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **блокує** `ISTL-7957` — [ACTIVATION] [HOT FEATURE] Give a locked $100 bonus to users who register via an affiliate link *(Canceled)*

### `ISTL-7957` — [ACTIVATION] [HOT FEATURE] Give a locked $100 bonus to users who register via an affiliate link

**блокує**  |  Task  |  Canceled  |  пріоритет Hot Feature  |  Oleksii Tupota  |  резолюція: Won't Do

Context: Users who register via an affiliate link do not always get a bonus. It is requested that every new user who registers via an affiliate link gets a $100 bonus that stays locked until their first lead purchase.

Scope: new registrations via an affiliate link only. Existing users and the current affiliate bonus logic are not affected.

Acceptance criteria:

- Every new user who registers via an affiliate link gets a $100 bonus to the Sale leads balance right after registration, regardless of which affiliate the link belongs to.

- Users who register without an affiliate link do not get this bonus. …

**🟠🛠️ Notes for DEV:**
ISTL-7957-fe-spec.md

## Development (PRs / branches — Jira dev panel)

- **#991** `MERGED` — [ISTL-7958] feat(homepage): affiliate header A/B test and TITANIUM page
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/991  ·  `feature/ISTL-7958-b-test-new-header-affiliate` → `dev`  ·  updated 2026-11-05
- branch `feature/ISTL-7958-b-test-new-header-affiliate` — iSpeedToLead/ispeedtolead-fe

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34415` aff-page-c.zip — application/zip — 345537 B — comment by Natalia Dirieieva (2026-11-05) #1
- `34416` aff-page.zip — application/zip — 111414 B — comment by Natalia Dirieieva (2026-11-05) #2
- `34417` RJ.zip — application/zip — 81045 B — comment by Natalia Dirieieva (2026-11-05) #1
- `34442` ISTL-7958_AC-3_TC-3.4_FAIL.png — image/png — 181314 B — not embedded (attached directly)
- `34445` ISTL-7958_AC-3_TC-3.4_RETEST_control-plain.png — image/png — 635654 B — not embedded (attached directly)
- `34446` ISTL-7958_AC-3_TC-3.4_RETEST_fbclid.png — image/png — 178931 B — not embedded (attached directly)
- `34443` ISTL-7958_AC-3_TC-3.6_path_FAIL.png — image/png — 178320 B — not embedded (attached directly)
- `34439` ISTL-7958_AC-6_TC-6.1_FAIL.png — image/png — 50396 B — not embedded (attached directly)
- `34441` ISTL-7958_AC-8_TC-8.6_reserve_FAIL.png — image/png — 106834 B — not embedded (attached directly)
- `34444` ISTL-7958_AC-8_TC-8.6_RETEST_throttled-legacy.png — image/png — 65884 B — not embedded (attached directly)
- `34440` ISTL-7958_AC-8_TC-8.8_FAIL.png — image/png — 38242 B — not embedded (attached directly)
- `34433` ISTL-7958-FE-IMPACT.md — application/octet-stream — 12629 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Natalia Dirieieva *(2026-11-05)*
  - before: *Description:* It is requested to run an A/B test of two new headers for the standard affiliate signup page, replacing RJ Bates' photo. Ready-made code for both variants is attached as zip archives. Each one is a static page ({{index.html}} + {{assets/}}) with setup notes in its {{README.md}}.

*Gro
  - after:  *Description:* It is requested to run an A/B test of two new headers for the standard affiliate signup page, which currently shows RJ Bates' photo to all affiliates. Ready-made code for both variants is attached as zip archives. Each one is a static page ({{index.html}} + {{assets/}}) with setup not
- **description** edited by Natalia Dirieieva *(2026-11-05)*
  - before: *Description:* It is requested to run an A/B test of two new headers for the standard affiliate signup page, replacing RJ Bates' photo. Ready-made code for both variants is attached as zip archives. Each one is a static page ({{index.html}} + {{assets/}}) with setup notes in its {{README.md}}.

*Gro
  - after:  *Description:* It is requested to run an A/B test of two new headers for the standard affiliate signup page, replacing RJ Bates' photo. Ready-made code for both variants is attached as zip archives. Each one is a static page ({{index.html}} + {{assets/}}) with setup notes in its {{README.md}}.

*Gro
- 👤 assignee changed 6× — latest Karmanov.artem0102 → **Ilya Bielov** by Automation for Jira *(2026-11-09)*

_Status: 7 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Natalia Dirieieva** *(2026-11-05)*: aff-page-c.zip

aff-page.zip
- **Natalia Dirieieva** *(2026-11-05)*: RJ.zip
- **Karmanov.artem0102** *(2026-11-09)*: #### QA Manual Testing Report 

Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) 

##### Result: FAIL — 5 упавших проверок (после независимой перепроверки 9 ноября)

Остальные 31 из 36 проверок прошли. Приёмку блокирует только пункт 1. Остальное — мелкие замечания (Low) или не дефект этого тикета.

№
Что не так
Серьёзность
Из-за этого тикета?
Блокирует приёмку?

1
Ссылка RJ Bates с параметрами (/titanium?utm_…) открывает старую страницу
Medium
Частично: старая ошибка, которую новая проверка не учитывает
Да

2
Числовая ссылка RJ (/743708) открывает старую страницу
Low
Да
Нет

3
Если файл варианта не загрузился, вместо шапки пустой блок без кнопки
Low
Да
Нет

4
В поле «Referral code» попадают UTM-параметры
Low
Нет, было и раньше
Нет (отдельный тикет)

5
При загрузке мелькает старая шапка, потом пустой блок
—
Нет
Нет (не дефект)

Как читать скриншоты. На dev не было аффилиата TITANIUM, поэтому для теста мы его создали (TITANIUM, hero_active: true, как на проде). Его старой странице из конструктора дали текст «QA7958 TITANIUM OLD CONSTRUCTOR PAGE». Если на скриншоте видна эта надпись, значит показана старая страница, а не новая страница RJ. Проверяли на dev (https://dev.is2l.net), сборка FE bb348b55a (PR #991), в чистом окне без входа в аккаунт.

##### 1. Ссылка RJ Bates с параметрами открывает старую страницу — Medium, блокирует приёмку

Критерий из тикета: «Visitors from RJ Bates' link see the updated RJ Bates page from RJ.zip.»

Ссылка RJ в описании тикета: «for example, RJ Bates: app.ispeedtolead.com/titanium».

Как повторить:

1. Открыть в чистом окне (инкогнито) https://dev.is2l.net/titanium?utm_source=test. То же самое происходит с ?fbclid=test и ?gclid=test.

2. Дождаться загрузки.

Ожидалось: новая страница RJ Bates: фото RJ, плашка «Recommended by most trusted wholesalers on the planet», кнопка «Sign up and get a $100 bonus». Так выглядит https://dev.is2l.net/titanium без параметров.

Фактически: открывается старая страница TITANIUM из конструктора. В поле «Your referral code» видно titanium?utm_source=…: код сохранился вместе с параметрами ссылки.

Почему так происходит: когда человек открывает ссылку вида /titanium?..., сайт запоминает код партнёра вместе со всем, что стоит после «?». Новая проверка «это RJ?» сравнивает код строго со словом TITANIUM, а titanium?utm_source=test с ним не совпадает. Поэтому сайт решает, что это не RJ, и показывает старую страницу.

Где в коде:

- src/app/shared/components/not-found/not-found.component.ts:35-36 — код берётся из адреса вместе с параметрами (так было и раньше);

- homepage2-banner/aff-header-variant.ts:62-66 — новая проверка на точное совпадение с TITANIUM.

Почему это важно:

- Facebook и Instagram сами добавляют к ссылкам fbclid, реклама Google добавляет gclid, маркетинговые ссылки содержат utm_…. Все такие посетители увидят старую страницу.

- Испорченный код хранится в браузере 14 дней. Если человек потом просто зайдёт на сайт (/ или /homepage), он снова увидит старую страницу.

- На проде TITANIUM активен, и у него есть своя страница из конструктора, так что на проде будет то же самое. По данным прода, в 2026 году около 0,7% начатых регистраций по TITANIUM пришли со ссылки с параметрами (за 2024–2026 годы около 3,2%).

Как исправить (предложение): отрезать всё после «?» перед сохранением кода или перед проверкой на RJ. Это же исправление закроет пункт 4.

Скриншоты:

- ISTL-7958_AC-3_TC-3.4_FAIL.png — ссылка с utm_source, показана старая страница

- ISTL-7958_AC-3_TC-3.4_RETEST_fbclid.png — ссылка с fbclid, показана старая страница

- ISTL-7958_AC-3_TC-3.4_RETEST_control-plain.png — как должно быть: /titanium без параметров, новая страница RJ

##### 2. Числовая ссылка RJ открывает старую страницу — Low

Критерий из тикета: тот же: «Visitors from RJ Bates' link see the updated RJ Bates page from RJ.zip.»

Как повторить: открыть https://dev.is2l.net/743708 или https://dev.is2l.net/homepage?affiliation=743708. 743708 — номер тестового аффилиата TITANIUM на dev.

Ожидалось: страница RJ Bates.

Фактически: старая страница TITANIUM из конструктора, в поле кода 743708.

Почему так происходит: сайт находит партнёра не только по коду, но и по его номеру (бэкенд controllers/affiliations.js:236). А новая логика выбирает страницу RJ только по слову TITANIUM и номер не узнаёт.

Насколько важно: мало. Ссылки с номером партнёра на приложение нигде не выдаются: пригласительные ссылки строятся по коду, а номер встречается только как aff_code в письмах DealSpeed, которые ведут на другой сайт. Можно поправить вместе с пунктом 1 или оставить как есть.

Скриншот: ISTL-7958_AC-3_TC-3.6_path_FAIL.png

##### 3. Если файл варианта не загрузился, вместо шапки пустой блок без кнопки — Low

Критерий из тикета: отдельного критерия нет, это проверка надёжности. Она связана с целью тикета: «Goal: increase the share of affiliate visitors who create an account.»

Как повторить:

1. Открыть https://dev.is2l.net/homepage?affiliation=QA7437&affiliate-headers=0 — так вариант A включается принудительно.

2. В DevTools → Network заблокировать файл варианта (правый клик → «Block request URL»). Сейчас это chunk-2vjb_tFr.js для A и chunk-BfpZR9jU.js для B. Имена меняются после каждого деплоя.

3. Перезагрузить страницу и подождать 20 секунд.

Ожидалось: если вариант не загрузился, показывается обычный баннер с кнопкой регистрации.

Фактически: на месте шапки навсегда остаётся пустой тёмный блок высотой около 700 px, без текста и без кнопки «Sign up and get a $100 bonus». В консоли ошибка NG0750. При этом посетитель уже засчитан в эксперимент как увидевший вариант. Вариант B ведёт себя так же, и то же самое происходит, если сервер отвечает 404 вместо обрыва загрузки.

Когда это бывает в жизни: у человека открыта старая версия сайта, а после деплоя старый файл уже удалён. Или сеть оборвалась в момент загрузки. Случай редкий: перезагрузка помогает, а кнопка «Create Free Account» в шапке сайта остаётся.

Почему так происходит: блок с вариантом подгружается отдельно (@defer в homepage-banner.component.html:13-26), но запасного вида на случай ошибки (@error) у него нет. Общей обработки таких ошибок в приложении тоже нет.

Скриншот: ISTL-7958_AC-8_TC-8.8_FAIL.png

##### 4. В поле «Referral code» попадают UTM-параметры — Low, было и до этого тикета

Критерий из тикета: «The affiliate code and UTM parameters from the page URL are kept when the user goes to signup.»

Как повторить:

1. Открыть https://dev.is2l.net/QA7437?utm_source=test&utm_medium=affiliate&utm_campaign=test

2. Дождаться новой шапки и нажать «Sign up and get a $100 bonus».

3. На шаге 2 регистрации посмотреть на поле «Referral code».

Ожидалось: в поле только код QA7437.

Фактически: в поле QA7437?utm_source=test&utm_medium=affiliate&utm_campaign=test.

Что при этом работает правильно: сам критерий выполнен. После регистрации у пользователя правильно сохраняются партнёр и UTM-метки (utm_source, utm_medium, utm_campaign). Бэкенд значение из этого поля не использует, лишние символы попадают только в запись регистрации (registrations.form.referralId). Но человек видит в поле странный код.

Почему так происходит: причина та же, что в пункте 1: код сохраняется вместе с параметрами ссылки. Так было и до этого тикета, not-found.component.ts в PR #991 не менялся.

Насколько важно: Low. На проде в 2026 году так выглядели около 6% начатых регистраций по партнёрским ссылкам. На то, сколько людей доходят до конца регистрации, это не повлияло: 85,2% против 84,7% у ссылок без параметров. Предлагаю завести отдельный тикет или исправить вместе с пунктом 1 — одно исправление закроет оба.

Скриншот: ISTL-7958_AC-6_TC-6.1_FAIL.png

##### 5. При загрузке на мгновение мелькает старая шапка, потом пустой блок — не дефект этого тикета

Критерий из тикета: отдельного критерия нет. Это наша дополнительная проверка того, что вариант показывается без «мигания».

Как повторить: открыть https://dev.is2l.net/homepage?affiliation=QA7437 в чистом окне. Лучше видно, если включить в DevTools медленную сеть «Slow 4G».

Что видно: сначала на долю секунды появляется старая шапка «750+ verified leads daily. AI insights. Deals that actually close.» с кнопкой «Create your account». Затем пустой тёмный блок, и только потом вариант A или B.

Что показала перепроверка:

- Старая шапка — обычное состояние загрузки страницы, оно было и до этого тикета. На быстром интернете её почти полностью закрывает белый экран загрузки сайта, заметна она лишь 10–85 мс. На медленном (Slow 4G) — около 0,3 секунды.

- Она появляется до того, как выбран вариант, поэтому одинаково для A и B и на результаты эксперимента не влияет. Показанный вариант совпал с записанным в аналитику во всех 13 загрузках.

- Пустой блок (0,55–0,67 с) сделан специально, чтобы страница не «прыгала». Так написано в ISTL-7958-FE-IMPACT.md.

Вывод: это не дефект этого тикета. На будущее можно улучшить (Low): показывать во время загрузки нейтральную заглушку вместо старой шапки.

Скриншоты:

- ISTL-7958_AC-8_TC-8.6_RETEST_throttled-legacy.png — старая шапка во время загрузки (Slow 4G)

- ISTL-7958_AC-8_TC-8.6_reserve_FAIL.png — пустой блок перед показом варианта

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 3/3
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 40 events, 2 content edit(s), 6 assignee move(s), 0 reopen(s), 7 status toggles
- [x] Attachments listed — 12 (downloaded after the parse)
- [x] Attachment context map — 3/12 referenced in ticket text
- [x] attachments/INDEX.md written — 11 entries, 3 caption(s) preserved
- [x] attachments/manifest.tsv written — 12 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — 15 change(s) vs the previous fetch
