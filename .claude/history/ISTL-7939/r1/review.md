## round 1 · tree 6d4f24e7102b8a30494dedd9025478b9bdcf24c5 · two lenses

## Review: ISTL-7939 — ліміт звичайних продажів між warm transfer (FE). Ракурс: логіка, контракт FE↔BE, RxJS і стан

Усі зміни поки що не закомічені: `origin/main...HEAD` порожній, увесь diff лежить у робочому дереві, 21 файл, нових (untracked) файлів немає. Gate `check.md` round 2 — PASS (tsc, lint, suite, build).

### Blocking
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts:91` — підказка `limitHint` не збігається з текстом тікета. Тікет і план вимагають «0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer or the timeout passes.», а в коді стоїть «How many regular leads this program takes between warm transfers. 0 = warm transfer only.». Адмін не бачить головного: що після N звичайних лідів настає пауза до warm transfer або до таймауту. Рішення міняти текст ніде не записане.
  - Відтворення: на /auto-match/<id> з увімкненим WT увімкнути «Limit regular sales» і подивитися на підказку під полем. TC1 у `qa-cases.md` впаде.
  - Fix: поставити текст із тікета дослівно і перевірити `warm-transfer-limit-hint` у spec.

### Notes (not blocking)
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:117-130` — запит стану (`getById`) іде один раз на `_id`. Чи його робити, вирішує `warmTransfer()` у момент першої емісії id: `distinctUntilChanged` дивиться лише на id. Припустімо, стор спершу отримав об'єкт цієї ж програми без `regular_limit_enabled`, а повний прийшов пізніше з тим самим `_id`. Тоді запиту не буде і рядки не з'являться до першого Save з WT. Для адміна BE за PR #994 віддає поля всюди (`getById`, `user-list`, `PATCH`), тож відтворення я не знайшов.
- `warm-transfer-program-fields.component.ts` — `syncLimitAvailability()` викликається на кожну зміну форми і щоразу робить `regular_limit.enable()`. `enable()` перезапускає валідацію і знімає помилку `server`, виставлену через `setErrors`. Зараз це не ламається: `setServerError` іде після Save, а наступний ввід і так очищає помилку. Якщо колись додадуть програмну зміну форми після 400, помилка BE зникне непомітно.
- `warm-transfer-program-fields.component.html:81` — умова `@if (wtEnabled() && limitEnabled())` стоїть усередині `@if (wtEnabled())`, тож `wtEnabled()` перевіряється двічі.
- `src/app/pages/admin/settings/settings.component.ts:159` — doc-коментар «The server's own refusal text per slug…» тепер стоїть над `quotaTimeoutAvailable`, хоча стосується `serverErrors`.
- `warm-transfer.utils.ts:96` — `formatDate(..., currentUser().timezone)`. Angular-ий `formatDate` розуміє лише зміщення або абревіатури (EST/CDT). Назву IANA він тихо замінить локальним часом браузера. Це той самий підхід, що вже є на сторінках (`subscription2-view.component.html:13`), тож це не регресія.
- AC15: назву `warm_transfer_quota` отримав `skipReasonLabel`, але за BE PR #994 ця причина в замовлення не пишеться, тож у `warm-transfer-admin-details` адмін її не побачить. Це вже стоїть у Open questions плану; TC12 може дати BLOCKED або FAILED.
- AC14 / TC10: на dev рядка `warm_transfer_quota_timeout_minutes` немає, тож поле приховане, доки BE не зіллють і не запустять seed (так вирішено в плані). Без мока `GET /api/settings/admin` TC10 і TC11 на dev перевірити не вийде.

### Verified OK
- Контракт `PATCH /subscriptions/:id/warm-transfer`. `regular_limit_enabled` іде завжди. `regular_limit` іде числом (`Number(...)`) і лише тоді, коли поле видно (обидва тогли ввімкнено). Тому BE ніколи не отримує `null`, `""` чи рядок, на які він відповідає 400. Коли тогл вимкнено або WT вимкнено, число не надсилається, і BE лишає збережене. Лічильник на BE скидається лише тоді, коли число справді змінилось (`windowStartAfterSave`), тож повторне збереження того самого числа його не обнуляє.
- 400 `field: 'regular_limit'` показується під полем (`setServerError` → `server` + `markAsDirty`), решта полів не зберігається, бо WT іде першим.
- Збереження двома запитами. `savedLimitState` береться з відповіді WT ще до `updateMain`. Якщо `updateMain` падає, стан лишається, у стор кладеться `warm_transfer` з відповіді WT, адмін бачить наявне повідомлення «Warm transfer settings were saved, but…».
- Валідація: `required`, `min(0)`, `integer` (pattern `^[0-9]+$`) не пропускають -1, 1.5, порожнє і текст (у `type=number` текст дає `null`). Прихований або вимкнений контрол не блокує Save. Окреме повідомлення «Check the warm transfer regular-sales limit».
- AC11: при вимкненому WT тогл ліміту схований, контрол вимкнений, число не надсилається.
- AC12: стара програма без полів → `false` / `0` (і в `normalizeProgramWarmTransfer`, і в `ngOnInit`). Тогл вмикається з 0. Вимкнення тогла лишає число.
- AC13: `regularLimitLines` — при ліміті 0 лише рядок паузи без «0 of 0», пауза без дати при `paused_until: null`, `null` дає порожньо. Помилка `getById` дає `null`, рядків немає, форма працює.
- RxJS і signals. `toSignal` + `toObservable` відписуються самі. `switchMap` скасовує застарілий запит при зміні id. `catchError` стоїть на внутрішньому потоці, тож помилка не вбиває стрім. Вкладених subscribe немає. Запис сигналу в `tap` (Angular 22) допустимий.
- AC14. Контрол таймауту в `SettingsStore` вимкнений, доки BE не віддасть рядок (`assignForm` вмикає його лише тоді), тож він не блокує Save інших налаштувань. `required`, `min(1)`, `integer` не пропускають 0, від'ємне, дробове і порожнє. Повідомлення BE показується через `serverErrors()['warm_transfer_quota_timeout_minutes']`. Нового slug-а в `PUBLIC_WARM_TRANSFER_SLUGS` немає, тож `public` лишається `false`, як у seed.
- Нова назва причини тримається окремою константою, а не в `WARM_TRANSFER_SKIP_REASON_LABELS`, тож у фільтрі замовлень не з'являється опція, яку BE відкине.
- Безпеки: `innerHTML`, небезпечних URL і секретів у diff немає. Template-driven форм і Tailwind немає.


## Review: ISTL-7939: ліміт звичайних продажів між warm transfer (FE). Дивився стани UI, екрани кожного AC, доступність і правила проєкту

Змін немає ні в комітах (`origin/main...HEAD` порожній), ні серед нових файлів: усе в незакомічених правках, 21 файл. Gate `check.md` у раунді 2 пройшов (PASS).

### Blocking
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7939/src/app/core/services/warm-transfer/warm-transfer.copy.ts:28` — підказка під числом не збігається з тікетом. Тікет, план і TC1 задають дослівно «0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer or the timeout passes.». У коді стоїть «How many regular leads this program takes between warm transfers. 0 = warm transfer only.». Так адмін не дізнається ні про паузу, ні про таймаут.
  - **Відтворення:** відкрити /auto-match/<id> з увімкненим WT, увімкнути «Limit regular sales» і прочитати `warm-transfer-limit-hint`.
  - **Fix:** поставити текст із тікета дослівно і додати перевірку тексту в spec.

### Notes (not blocking)
- **Дата паузи не в часовому поясі профілю.** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7939/src/app/core/services/warm-transfer/warm-transfer.utils.ts:96`: `formatDate(..., timezone)` в Angular розуміє лише зсув або абревіатуру (`+0430`, `UTC`, `EST`). У профілі зберігається IANA-назва (`America/New_York`, див. `us-timezones.ts`), а `Date.parse('… America/New_York')` дає NaN, тож Angular тихо бере локальний час браузера. Нотатка implement «дата паузи у часовій зоні профілю» тому неправдива. Час при цьому правильний, просто в поясі браузера і без позначки поясу. Так само поводяться наявні `date: … : currentUser()?.timezone` на сторінці програми й у таблиці раундів, а spec перевіряє лише `'UTC'`, тож розбіжності не видно.
- **Рядок «0 of 0» при ліміті 0 не показується.** `regularLimitLines` при `limit: 0` показує лише «Regular leads paused until a warm transfer». TC7 чекає ще й «0 of 0 regular leads…». План пропонував цей варіант у третьому Open question, але в `state.md` записані відповіді гейту лише на два інші питання. Verify на TC7 розійдеться з кейсом, тож людині варто підтвердити.
- **На оточенні без запису налаштування поле таймауту не видно.** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7939/src/app/pages/admin/settings/settings.component.ts:160`: поле таймауту з'являється, лише коли BE віддав запис `warm_transfer_quota_timeout_minutes`. Без seed (як на dev зараз) AC14 з UI не виконати: створити запис адмін не може. Це свідоме рішення плану (pre-mortem), але TC10 пише «поле порожнє», а насправді поля не буде зовсім. Перевіряти через мок `GET /api/settings/admin` із цим записом.
- **Рядки стану не озвучуються.** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7939/src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.html:103`: рядки з'являються асинхронно (після GET чи Save) без `aria-live`. `code-accessibility.md` просить озвучувати асинхронні результати. Сусідні рядки блоку (`__line`) так само без нього, тому це не блокер.
- **Чужий BEM-клас.** Поле ліміту використовує клас `warm-transfer-program-fields__phone` заради ширини. Це лише назва (стиль).
- **Зайвий GET.** На `/auto-match/:id` з увімкненим лімітом іде ще один `GET /api/subscriptions/id/:id`. План на це погодився.

### Verified OK
- **Контракт `PATCH …/warm-transfer`:**
  - `regular_limit_enabled` іде завжди.
  - `regular_limit` іде числом (`Number(...)`) і лише коли поле видно, тобто увімкнені і WT, і тогл.
  - Коли тогл вимкнено, число не надсилається, тож BE лишає збережене. Число лишається і в полі (TC4).
  - Рядок, `null` чи `""` не надсилаються ніколи, тож 400 від BE на прихованому полі не буде.
- **AC11:** при вимкненому WT тогла, поля й рядків нема (`@if (wtEnabled())`). Контрол вимкнено, тож хибне приховане число не блокує Save. Після повторного вмикання WT видно збережений стан (TC18).
- **AC12:**
  - Для старої програми `normalizeProgramWarmTransfer` підставляє `false`/`0`, тож тогл показує поле з 0.
  - Валідація: `-1` ловить `min(0)`, `1.5` — `integer` (pattern `^[0-9]+$`), порожнє поле й текст у `type=number` — `required`.
  - Помилку видно після редагування, а на Save її показує `revealErrors`. Тоді ж іде окреме повідомлення «Check the warm transfer regular-sales limit».
  - 400 з `field: 'regular_limit'` показує текст BE під полем, а наступне редагування його прибирає (`clearServerErrors`).
- **AC13:**
  - Стан живе в сигналі форми, зі стора не читається. GET іде лише для збереженої програми з увімкненими WT і лімітом.
  - Якщо GET впав, `catchError` повертає `null`: рядків нема, потік не вмирає.
  - Відповідь PATCH замінює стан ще до `updateMain`, тож і тоді, коли WT збереглося, а решта полів ні.
  - Гонка GET проти Save не страшна: збережений стан має пріоритет. Нові дані інших програм скидають стан через `distinctUntilChanged` і `tap`.
  - Coupon-club програми GET не роблять. `null` і `undefined` рядків не дають, тож «undefined of N» не буде.
- **AC14:**
  - Контрол таймауту має `required`, `min(1)` і `integer`. Поки запису нема, контрол вимкнений і Save інших налаштувань не блокує.
  - Слаг не в `PUBLIC_WARM_TRANSFER_SLUGS`, тож `public` лишається `false`.
  - 400 від BE видно під полем у `<p role="alert">` і в наявній модалці.
- **AC15:** `skipReasonLabel('warm_transfer_quota')` дає «Regular sales limit used up». Назва лежить в окремій константі, тож опція у фільтрі замовлень не з'являється.
- **Правила:** template-driven форм і Tailwind нема. Підписки мають teardown: `takeUntilDestroyed` або `toSignal`. Вкладених subscribe нема, `effect` сигналів не пише. Мобільна сітка `__body` (одна колонка до 767 px) працює для нових елементів. `innerHTML` і небезпечних URL нема.
## round 2 · tree b62f4dc428541a4cc163d6f2fe5b5f5610eee5bc · fix delta

## Review: ISTL-7939 — раунд фіксів 1 (дельта 6d4f24e..b62f4dc)

Блокерів немає. Обидва пункти раунду виправлено, і нових проблем дельта не приносить.

### Fix-round check
- **TC1 — fixed.** Під полем «Regular leads between warm transfers» тепер стоїть текст із тікета: «0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer or the timeout passes.» Він дослівно збігається з `ticket.md:91` і `qa-cases.md:9`.
- **R1 — fixed.** У `src/app/core/services/warm-transfer/warm-transfer.copy.ts:28-29` в `limitHint` тепер текст із тікета. У `warm-transfer-program-fields.component.spec.ts` додано тест «should show the ticket hint under the limit field». Він вмикає тогл і перевіряє текст елемента `data-testid="warm-transfer-limit-hint"`.
- **R2 — fixed.** Це той самий дефект, що й R1, і виправлено його тим самим рядком. Пошук по `src/` старого тексту «How many regular leads…» нічого не знаходить.

### Blocking
Немає.

### Notes (not blocking)
- `warm-transfer-program-fields.component.html:81` — нова підказка значно довша за стару, тож у вузькій колонці займе кілька рядків. На полі стоїть `subscriptSizing="dynamic"`, тому багаторядкова підказка розсуне блок, а не наїде на сусідні елементи. Варто глянути це на мобільному (≤767) під час design-check, але це не баг.
- Сам spec я не запускав, бо працюю лише на читання. Тест перевіряє `textContent?.trim()` усього `mat-hint`, у якому немає вкладених елементів, тож він має пройти.

### Verified OK
- Дельта зачіпає лише 2 файли: `warm-transfer.copy.ts` (один рядок тексту) і spec (+10 рядків). Ні логіки, ні запитів, ні контракту FE↔BE вона не змінює.
- `copy.limitHint` використовується тільки в `warm-transfer-program-fields.component.html:92`, у `mat-hint`, через інтерполяцію. `innerHTML` там немає, тож символ «—» виводиться як звичайний текст.
- Підказка рендериться лише тоді, коли `wtEnabled() && limitEnabled()`. Це відповідає TC1: поки тогл вимкнено, поля немає.
## round 3 · tree 93333f1dfa5b8a4286f0ead2498569e55865dd0c · reviewer

## Review: ISTL-7939: обмеження звичайних продажів між warm transfer (коміт e419fed51 і дельта row-gap)

Блокуючих проблем не знайшов. Дельта цього раунду (`row-gap: 20px`) працює як задумано. Решта коміту відповідає контракту з плану і рішенням гейту від 11.11.

### Fix-round check
Це повний раунд. Останній `## round` у `fix-list.md` (R1/R2/TC1, підказка під полем) уже закрито. Перевірив, що він не повернувся:
- R1 / R2 / TC1: виправлено. `warm-transfer.copy.ts:91-92` `limitHint` збігається з текстом тікета дослівно.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts:196`: `formatDate(..., timezone)` з Angular розуміє лише зсув або абревіатуру. З `EST` у профілі адміна виходить фіксований −05:00 без переходу на літній час, а сама абревіатура в рядку не показується. Формат дати вирішили на гейті дослідження 10.11 («як на сторінці програми»), тож це лише нотатка.
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:121-131`: `warmTransfer()` читається всередині `switchMap` у момент, коли змінюється `_id`, а `distinctUntilChanged` стоїть на самому `_id`. Якщо стор спершу отримає програму з тим самим `_id`, але без `warm_transfer.regular_limit_enabled`, і лише потім повну відповідь `getById`, то запиту стану не буде і рядки не з'являться до перезавантаження. На `/auto-match/:id` стор наповнюється одразу повною відповіддю `getById`, тому кроків відтворення не маю.
- `warm-transfer-program-fields.component.html:503-510`: поки форма не збережена, адмін може змінити число (наприклад, 2 на 5), а під полем лишається «1 of 2…» зі збереженого стану. Рядки описують збережений стан, після Save їх замінює відповідь PATCH, тож це не баг.
- aria-live на рядках стану й коментар над `quotaTimeoutAvailable` свідомо відклали (план, «Чого не робимо»).

### Verified OK
- **Дельта row-gap.** `warm-transfer-settings.component.html:2` отримав власний клас `warm-transfer-settings__row`, а в `.scss` додано `&__row { row-gap: 20px; }`. Глобальний `.form-row.form-row-2` у `src/styles.scss:155-166` не змінено: від 992px це `display:flex; flex-wrap:wrap`, власного `gap` у нього нема, тож конфлікту специфічності нема. Від 992px третє поле переноситься під Price з відступом 20px. Нижче 992px рядок не flex і `row-gap` ні на що не впливає, поля йдуть стовпчиком, як на main.
- **Контракт PATCH `/subscriptions/:id/warm-transfer`.** `regular_limit_enabled` іде завжди. `regular_limit` іде числом (`Number(...)`) і лише тоді, коли контрол увімкнено, тобто увімкнено і WT, і ліміт. Якщо ліміт вимкнено, число не надсилається, і BE лишає збережене. Це відповідає AC12 («вимкнення зберігає число»). Відповідь 400 з `field: 'regular_limit'` показується текстом BE під полем (`setServerError` + `markAsDirty`, `ShowOnDirtyErrorStateMatcher`) і зникає при наступній зміні значення.
- **Валідація (AC12).** `required`, `min(0)` та `integer()`: `-1`, `1.5`, порожнє поле й текст (у `type=number` текст стає порожнім) не дають зберегти. Save показує «Check the warm transfer regular-sales limit». Прихована цифра Save не блокує, бо контрол вимкнено.
- **Збереження двома запитами.** WT іде першим, і його відмова лишає все незбереженим. Стан ліміту береться з відповіді WT (`tap` до `switchMap`). Якщо другий запит падає, показується окреме повідомлення «Warm transfer settings were saved, but…», а `warm_transfer` записується в стор. Після Save `_id` не змінюється, тому повторного `getById` нема.
- **AC11.** Коли WT вимкнено, тогла й поля нема (`@if (wtEnabled())`), число не надсилається, контрол вимкнено.
- **AC13 і рішення гейту C1.** Коли `limit > 0`, показується «X of N regular leads since the last warm transfer». Коли пауза має `paused_until`, показується «Regular leads paused until a warm transfer or <date>». Коли ліміт 0 (`paused: true, paused_until: null`), показується один рядок «Regular leads paused until a warm transfer» без «0 of 0…». Якщо `regular_limit_state: null` або `getById` падає, рядків нема (`catchError → of(null)`).
- **AC14.** Поле таймауту залежить від наявності рядка налаштування (`quotaTimeoutAvailable`). Без рядка контрол вимкнений і не блокує Save інших налаштувань. Валідація `required`, `min(1)` та `integer()`. Значення йде через загальний `item.value = this.form.value[slug]` у `PATCH /api/settings/:id`. Відмову BE видно під рядком (`serverErrors()['warm_transfer_quota_timeout_minutes']`) і в наявній модалці «The server rejected these settings».
- **AC15.** `skipReasonLabel('warm_transfer_quota')` повертає «Regular sales limit used up». Назва свідомо не входить у `WARM_TRANSFER_SKIP_REASON_LABELS`, бо той словник живить фільтр /orders (гейт 10.11).
- **Місця, де ламалося на ISTL-7895.** Серверна помилка телефону після blur: `normalizePhone` так само відновлює `server`, а новий `syncLimitAvailability` вмикає лише `regular_limit`, тож помилки телефону не стирає. Префіл телефону з профілю власника (`onEnabledChange`) не змінився. Коли WT вимкнено (`off`), телефон іде як `null` або E.164, як і раніше.
- **Безпека.** Нових `innerHTML` чи URL нема. Рядки стану виводяться інтерполяцією. Шаблон модалки з `<li>` у `settings.component.ts` існував і до цієї зміни, а slug там береться з контролів, не з даних користувача.
- **RxJS і signals.** `toSignal(toObservable(...))` відписується разом із компонентом, вкладених `subscribe` нема, а `catchError` не дає запиту стану обірвати потік.
## round 4 · tree 610b8b33f983cbf8b9b98a11ad9cbfd3f538b772 · fix delta

## Review: ISTL-7939 — fix round (D1, відступ рядків стану ліміту)

Що переглянуто: зміни `93333f1..610b8b3` (дерево робочої копії). Змінено лише файл `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7939/src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.scss`.

### Fix-round check
- D1 — fixed. Що змінилося:
  - Раніше `&__line` з `margin: 0 0 6px` стояв нижче за `&__limit-state` і перебивав його `margin-top: 8px`. Тепер `&__limit-state` іде після `&__line` (рядки 57–68). Специфічність однакова (0,1,0), тому діє `margin: 8px 0 0`: 8px під підказкою і 0 знизу.
  - `padding: 0 16px` відповідає типовому відступу `.mat-mdc-form-field-hint-wrapper`. Глобальних перевизначень цього відступу для MDC у проєкті немає. Єдине схоже правило, `.subscription__provider … .mat-form-field-subscript-wrapper` у батьківському компоненті, написане під старий (не MDC) клас і цього поля не стосується.
  - `& + &` компілюється в `.warm-transfer-program-fields__limit-state + .warm-transfer-program-fields__limit-state` (0,2,0). Тому другий рядок отримує 4px зверху, а нижній відступ першого вже 0.
  - Візуальна перевірка: на screens/after-b.png обидва рядки вирівняні з текстом підказки, між ними 4px, від підказки є проміжок.

### Blocking
Немає.

### Notes (not blocking)
- `warm-transfer-program-fields.component.scss:57` — коментар «After __line» пояснює, чому важливий порядок правил. Це добре, але порядок крихкий: якщо хтось перенесе блок вище, проблема повернеться. Надійніше було б підняти специфічність, наприклад `&__line#{&}__limit-state`. Це стиль, на поведінку не впливає.
- Коли замість підказки показано `mat-error`, рядки так само вирівняні: у MDC в error-wrapper такий самий відступ 16px.

### Verified OK
- Шаблон (`.component.html:101–108`): рядки мають обидва класи, `__line __limit-state`, і стоять одразу після `mat-form-field` з `subscriptSizing="dynamic"`. Відступ 8px рахується від нижнього краю підказки.
- Блок умов (`__terms`) із `__line` не змінено: 6px між рядками і `:last-child` 0 лишилися.
- Правила `code-scss-bem.md` дотримано: лише px, без вкладених BEM-елементів, без тегових селекторів, без `::ng-deep`.
- Логіку, сторінку, запити й тексти не зачеплено. Контракт FE↔BE ця дельта не змінює.

