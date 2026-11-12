## round 1 · 2026-10-31T21:51:28+02:00 · tree a476d4abbef0bf79ab26c70393fc7077d5867ad2 · panel

## Review (panel · 10 dimensions · bundle-based · + CodeRabbit)

CodeRabbit: `READY: coderabbit — 3 findings (0 critical, 0 major, 3 minor or less)` · 1 finding(s) raised by both CodeRabbit and a finder

### 🟡 Non-blocking (optional — recorded, fixed only if the gate picks it; NOT adversarially refuted)
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:343` — Якщо після збереженого warm transfer PATCH програми падає на мережі, модалка показує «...were not: undefined» → Гілка catchError для updateMain() підставляє `${err.error?.message}` без запасного тексту. Коли збій мережевий (status 0, err.error це ProgressEvent) або бекенд віддає 5xx без тіла, message дорівнює undefined, і користувач бачить буквально «Warm transfer settings were saved, but the other program fields were not: undefined». Для відмови самого warm-transfer (рядок 326) запасний текст є, а тут його немає, хоча раунд обіцяє чесні повідомлення про збої. → **failing input:** Діалог програми: увімкнути warm transfer з валідним телефоном, Save; PATCH /subscriptions/:id/warm-transfer → 200, PATCH /subscriptions/:id → route.abort('failed') (HttpErrorResponse status 0). Модалка: '...were not: undefined' → **fix:** Брати `err.error?.message || 'the request failed'` (або окремий запасний текст у WARM_TRANSFER_COPY) і додати unit-кейс, де update → throwError(new HttpErrorResponse({ status: 0 })) після успішного updateWarmTransfer. _[correctness, coderabbit, requirements]_
- `src/app/pages/admin/settings/settings.component.ts:494` — Новий warm-transfer слаг: POST пройшов, а наступний PATCH public упав, і сторінка все одно пише, що значення не збережено → Для method 'add' запит складається так: create(...).pipe(switchMap(created => update(editData, created._id))). Помилка будь-якого кроку йде в error → requestSiquence(d.slug, ...), і слаг потрапляє в модалку «The server rejected these settings, they were not saved», хоча POST уже записав значення (просто не публічне). Адмін бачить неправду: значення в базі є, а покупець його не бачить, бо public=false. → **failing input:** Слага warm_transfer_calling_start_hour ще немає. Ввести 9/20, Save; POST /settings → 201 {_id:'n1'}, PATCH /settings/n1 → 500. Модалка каже, що 'Warm transfer calling start hour' не збережено, хоча після перезавантаження поле показує 9. → **fix:** Розрізняти дві помилки: у catchError після успішного create повідомляти, що значення збережено, але не стало публічним (або хоча б не класти слаг у список 'were not saved'), і додати unit-кейс з create → of(created), update → throwError. _[correctness]_
- `src/app/pages/admin/settings/settings.component.ts:474` — Якщо очистити ще не створене вікно дзвінків, на сервер іде POST без value, і замість нічого не робити сторінка показує відмову → Поки слагів warm_transfer_calling_*_hour немає, onChangeSetting робить з них пункти 'add'. Коли адмін ввів години, а потім стер обидва поля (контроли лишаються dirty), item.value дорівнює null, а SettingsService.create відкидає ключі зі значенням null. Виходить POST {slug} без value, який сервер відкидає (у коментарі на рядку 432 сказано, що сервер вимагає value). Адмін отримує модалку з відмовою для дії, яка нічого не мала змінити. → **failing input:** Свіже середовище без слагів вікна: у «Calling hours, from» ввести 9, у «to» ввести 20, потім стерти обидва поля, Save. Іде POST /settings {slug:'warm_transfer_calling_start_hour'} без value → 400, з'являється модалка 'server rejected'. → **fix:** У sendBatch пропускати пункти 'add' зі значенням null для слагів вікна (порожнє вікно, якого ще немає, нічого не міняє) або взагалі не ставити їх в outputData. _[correctness]_
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.html:53` — Поле кінцевої години має підпис лише «to» — без «Calling hours» у доступному імені. → Скрінрідер при фокусі на другому інпуті озвучить лише «to», і користувач не зрозуміє, що це кінець вікна дзвінків. Рекомендовано додати aria-label="Calling hours, to" на input або перейменувати mat-label. Підпис першого поля «Calling hours, from» нормальний. → **fix:** Додати [attr.aria-label]="'Calling hours, to'" до input з data-testid=warm-transfer-calling-end-hour. _[a11y]_
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.html:38` — Серверні помилки (role=alert) показані окремим <p> поза mat-form-field і не прив'язані до інпутів через aria-describedby/aria-invalid. → role=alert оголошує повідомлення при появі, тож динамічна зміна озвучується. Але при подальшій навігації до поля помилку не буде прочитано, а саме поле не позначене aria-invalid. Це покращення, а не порушення правила. → **fix:** Додати aria-describedby на відповідні інпути, що вказує на id блоку помилки, і aria-invalid при серверній помилці. _[a11y]_
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.scss:12` — Нові hex-літерали дублюють наявні CSS-токени (hexAudit) → rules/flow-figma.md § Tokens: hex, що вже має токен, треба замінити на токен. Рядки: 12, 26, 171 `#e2e4e9` → var(--stroke-soft-200); 15, 83 `#525866` → var(--text-sub-500); 50, 137 `#0a0d14` → var(--text-main-900); 77 `#fef2f2` → var(--color-danger-bg); 131, 152, 159 `#868c98` → var(--text-soft-400). Винятків (визначення токена, SVG-колір) у джерелі немає. Рядки 67 `#e7f8ef`, 72 `#fdf1e3`, 82 `#f0f1f3` токена не мають, це питання, а не знахідка. → **fix:** Замінити літерали на перелічені var(--…). _[rules-conformance]_
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-admin-details.component.scss:7` — Нові hex-літерали дублюють наявні CSS-токени (hexAudit) → rules/flow-figma.md § Tokens. Рядок 7 `#525866` → var(--text-sub-500); рядки 36, 44, 83 `#0a0d14` → var(--text-main-900); рядки 59, 71 `#e2e4e9` → var(--stroke-soft-200). `#6b7280` (23, 32, 73, 93, 108), `#fafbfc`, `#f0f1f3` токенів не мають, це питання про нові кольори. → **fix:** Замінити літерали на перелічені токени. _[rules-conformance]_
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-resolve-dialog/warm-transfer-resolve-dialog.component.scss:8` — Нові hex-літерали дублюють наявні CSS-токени (hexAudit) → rules/flow-figma.md § Tokens. Рядок 8 `#0a0d14` → var(--text-main-900); рядок 53 `#e2e4e9` → var(--stroke-soft-200); рядки 55, 63 `#fff` → var(--color-white). `#6b7280` (20, 30) токена не має. → **fix:** Замінити літерали на перелічені токени. _[rules-conformance]_
- `src/app/shared/components/warm-transfer-terms-popover/warm-transfer-terms-popover.component.scss:45` — Нові hex-літерали дублюють наявні CSS-токени (hexAudit) → rules/flow-figma.md § Tokens. Рядки 45, 146 `#e2e4e9` → var(--stroke-soft-200); рядки 72, 135, 157, 176 `#0a0d14` → var(--text-main-900); рядки 80, 98, 131, 166 `#525866` → var(--text-sub-500); рядок 102 `#375dfb` → var(--blue-base). `#f5f7fa` (130, 175) токена не має, це питання. → **fix:** Замінити літерали на перелічені токени. _[rules-conformance]_
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.html:18` — Тексти помилок валідації вбудовані в шаблон, хоча копірайт warm transfer зібраний у WARM_TRANSFER_COPY → Частина повідомлень (priceRequired, priceHint, callingWindowHint) береться з `copy`, а «Price can't be negative», «Hour must be between 0 and 24», «Enter both hours or clear both», «Start hour must be before end hour» написані літералами в шаблоні (рядки 18-22, 44-50, 65-73). Це розходиться з патерном єдиного джерела копірайту в `warm-transfer.copy.ts`. Порушення правила немає, це послідовність. → **fix:** Винести ці рядки в WARM_TRANSFER_COPY поряд з priceRequired. _[rules-conformance]_
- `src/app/pages/auto-match-list/components/automatch-program-card/warm-transfer-read-only-block/warm-transfer-read-only-block.component.scss:14` — В блоці для покупця останній рядок має зайвий нижній відступ 6px, тому рамка картки несиметрична. → `&__line` має `margin: 0 0 6px` і не має скидання `:last-child`. Рамка `.automatch-program-card__warm-transfer` має `padding: 12px 14px`. Останній рядок (billing, що рендериться завжди) додає ще 6px, тож знизу виходить 18px, а зверху 12px. Адмінська форма в `warm-transfer-program-fields.component.scss` скидає `margin-bottom` для `:last-child`, а буйерський блок ні. Висоти гілок стану однакові: `callingWindowLine` завжди рендерить рядок (значення або `callingWindowNotSet`), а `priceLine` і `phone` додають лише рядки в потоці. Тому це суто косметична асиметрія. → **fix:** Додати `&:last-child { margin-bottom: 0; }` до `&__line` або загорнути рядки в контейнер з `display: flex; flex-direction: column; gap: 6px` замість маргінів. _[ui-parity]_
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.spec.ts:324` — Новий блок setupWt читає private formLoad через `as unknown as { formLoad }` і `admin.warmTransferFields()` для form.dirty/pristine. → flow-tdd-bdd вимагає black-box specs без доступу до private/protected. Дублікат хелпера з рядка 98 (він, імовірно, старіший), але новий блок (AC20) розмножує приватний доступ. Це знижує стійкість до рефакторингу. Лоадер можна перевіряти через disabled/aria-busy кнопку Save або спінер за role/testid, а dirty/pristine WT-форми — через видиму поведінку. → **fix:** Замінити `formLoad()` на спостережуваний стан (спінер/disabled Save за role або data-testid) у новому блоці; form.dirty/pristine — через публічний API або поведінку. _[spec-quality]_
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.spec.ts:31` — Inputs у render() обходять типи через `as never`, а payload викликається через `(component.payload as () => unknown)()`. → `inputs: {...} as never` вимикає перевірку типів входів. Перейменування чи видалення входу callingWindow/ownerPhone не дасть помилку компіляції, спеки впадуть пізніше й менш зрозуміло. Касти `as never` на рядку 31 і 307 та cast payload (рядок ~46) приховують дрейф API. Це суперечить faking discipline (typed subsets, без обходу типів). → **fix:** Типізувати inputs як `Partial<...>` або через `satisfies`, а payload викликати напряму, якщо він публічний. _[spec-quality]_
- `src/app/pages/admin/settings/settings.component.spec.ts:59` — Немає unhappy-path спеки на відмову самого `create` і немає спеки на оновлення/очищення існуючого слага; хелпер queueAdd працює через касти `as unknown as FormGroup`, `as never`. → Покрито лише відмову PATCH public після успішного create. Відмова create (HttpErrorResponse) і шлях method 'update' (очищення вікна → PATCH value null, public true за сценарієм AC22) перевіряються тільки в e2e UI-AUTOMATCH-UPDATE-17, який зараз не запущено. Видалення гілки public для update не завалить жоден unit-спек. Касти форми потрібні лише через стор без типізованого доступу до динамічних слагів. → **fix:** Додати describe «When create is refused» (serverErrors()[slug], getSettingsAdmin не викликано) і «When an existing calling-window slug is cleared» (update із value null і public true). _[spec-quality]_
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.spec.ts:28` — Компонентний спек не перевіряє рендер помилок валідатора вікна (callingWindowOrder/callingWindowIncomplete) під полем «to». → Форма в setup() збирається без group-валідатора callingWindow, тож помилки порядку/неповноти ніколи не відображаються в цьому спеку. Валідатор тестується окремо в validators.spec, а показ mat-error під «to» (сценарій «реверс → mat-error під to») лише в e2e. Якщо шаблон перестане показувати ці помилки, жоден unit-спек не завалиться. → **fix:** У setup() додати `{ validators: callingWindow(START, END) }`, ввести 20 і 9, торкнутися поля, перевірити текст mat-error під «to». _[spec-quality]_
- `src/app/pages/admin/settings/settings.component.spec.ts:57` — Після заморозки RED у спек додано рядок: при slug START встановлюється END=17 (фікстура). → Це фікстура для нового валідатора вікна (половинчасте вікно відхиляється), а не послаблення: asserts не змінені, нове правило є в scenarios.md. Файл позначено ADDED, у RED не запускався. _[spec-tamper]_
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.spec.ts:73` — Додано form.controls.warm_transfer_total_price.setValue(250) після заморозки. → Ціна required за контрактом, тож valid-фікстура потребує значення. Не послаблення; фіксується як ADDED після freeze. _[spec-tamper]_
- `src/app/core/services/warm-transfer/warm-transfer.utils.spec.ts:170` — Видалено describe «Рядок годин дзвінків» (callingHoursLine, 8 тестів) з RED-спеку. → Контракт r2 (scenarios.md MODIFIED) замінює годин-покупця на глобальне вікно (callingWindowLine / callingWindowFromSettings). Видалення відповідає зміні вимог, а не обходу. Варто переконатися, що нові describe для callingWindowLine покривають усі гілки (0–24, null). _[spec-tamper]_
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.spec.ts:497` — Тест «default sentence while no hours are known» замінено на CALLING_WINDOW; сценарій null → «not set yet» має лишитися покритим. → Заміна callingHours→callingWindow узгоджена зі scenarios.md:184. Це зміна контракту, а не послаблення; перевірити, що кейс warmTransferCallingWindow: null присутній в актуальному спеку. _[spec-tamper]_
- `src/app/modules/search-filters/constants/search-filters.constant.ts:184` — CodeRabbit (minor): Two chips carry the same label "Seller opted out". → `seller_opt_out` (an outcome) and `seller_opted_out` (a skip reason) both render as "Seller opted out". The skip-reason map is spread last, so both chips appear in the same radio group. They also produce identical selected-filter chips. An admin cannot tell which filter is active. The two values match different order sets. Override the skip-reason label in this map so the two are distinguishable. → **fix:**    ...WARM_TRANSFER_SKIP_REASON_LABELS,
+  seller_opted_out: 'Skipped: seller opted out',
 }; _[coderabbit]_
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.html:408` — CodeRabbit (minor): The card shows "Warm transfers: on" next to "off for all programs" when the price is 0. → The block renders whenever `warmTransfer().enabled` is true. The block's `priceLine()` is computed from `totalPrice()`. For a price of `0`, `priceLine()` returns the `priceOff` copy: "Warm transfers are off for all programs (price 0)." The status line still reads "Warm transfers: on". The billing conditions and the terms toggle still show. The buyer sees contradictory text, and no test covers this case. Also gate the block on a non-zero price. Alternatively, confirm with product that the contradiction is intended. → **fix:** -@if (warmTransfer().enabled) {
+@if (warmTransfer().enabled && warmTransferTotalPrice() !== 0) { _[coderabbit]_

### 🟣 Pre-existing (not caused by this diff — fix in this ticket or drop)
- `src/app/pages/admin/settings/settings.component.ts:492` — Пакетне збереження налаштувань підписується через голий `request.subscribe(...)` без `takeUntilDestroyed(this.destroyRef)`. Тепер для нового warm-transfer slug ланцюжок має два HTTP-запити (create → switchMap → update), тож вікно, в якому підписка переживає компонент, стало ширшим. → Голий subscribe у циклі `batch.forEach` був у файлі ще до цієї зміни. Diff лише подовжив observable, додавши `switchMap` на `update(public: true)`. Обидва запити HTTP і завершуються самі, тож постійного витоку немає. Але якщо адмін піде зі сторінки посеред збереження, колбеки все одно виконаються: `updateSettings()`, `serverErrors.set(...)` і `dialog.open(...)` спрацюють уже на знищеному компоненті. `DestroyRef` у компонент вже інжектовано. Правило code-async-signals.md забороняє голий subscribe у компоненті без teardown, проте рядок subscribe старий, тому severity pre-existing. → **failing input:** Admin → Settings: змінити warm_transfer_calling_start_hour (slug ще не існує, method create) → Save → одразу перейти на інший маршрут, поки create або update ще в польоті. Колбеки next/error все одно спрацюють, і на чужій сторінці відкриється InfoComponent-діалог. → **fix:** `request.pipe(takeUntilDestroyed(this.destroyRef)).subscribe({...})`. DestroyRef у компоненті вже є. _[rxjs-signals]_

### Dimensions clean
- security, spec-delta

## round 2 · 2026-10-31T22:25:45+02:00 · tree 0959aab8d1a37de60f9aa5256b7ba69d4bb8efc2 · reviewer

## Review (one reviewer · fix delta)

## Review: ISTL-7895 — фікс-раунд 2 (дельта a476d4a → 0959aab)

Обидва дефекти з раунду 2 виправлено. Сама дельта нових блокуючих проблем не внесла.

### Repro re-check
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:343` — fixed. Тепер у рядку :344 стоїть `err.error?.message || WARM_TRANSFER_COPY.programSaveFailed`.
  - Коли PATCH обривається зі статусом 0, `err.error` дорівнює `null`; у браузері це ProgressEvent без `.message`. Тому в модалці з'являється запасний текст, а не `undefined`.
  - Це доводить spec `subscription2-admin.component.spec.ts:518`. На дереві 3896c91 він був червоним (рядок AC20 FAIL в ac-runs), на 0959aab він зелений.
- `src/app/pages/admin/settings/settings.component.ts:474` — fixed. `sendBatch` (:449-454) відкидає пункти `add` з `value == null` для слагів із `PUBLIC_WARM_TRANSFER_SLUGS` ще до перевірки `batch.length`.
  - Поля «Calling hours» мають `type=number`, і NumberValueAccessor віддає `null`, коли поле стерте. Тому фільтр спрацьовує саме в сценарії з failing-input.
  - Якщо batch порожній, одразу викликається `done()` → `updateSettings()`, і `isLoading` скидається. Ні POST, ні модалки відмови не буде.
  - Це доводить spec `settings.component.spec.ts:139`. Без фільтра він падав би: мок `create` відповідає 400 на `value == null`.
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts:177` — fixed. Гейт закрив пункт як проблему даних: `+11234567345` не є валідним US E.164, бо код зони починається з 1. Дельта цей файл не змінює.

### Blocking (must fix)
Немає.

### Non-blocking (optional — recorded; fixed only if the gate picks it)
Немає. Одне спостереження, яке не стає знахідкою: запасний текст повторює префікс. Виходить «…the other program fields were not: Could not save the other program fields». Помилкою це не є, текст лише трохи надлишковий.

### Pre-existing (not caused by this diff — never blocking)
Немає.

### Verified OK
- Фільтр у `sendBatch` зачіпає лише WT-слаги: `warm_transfer_total_price` і два слаги годин.
  - `warm_transfer_total_price` має `Validators.required`, тому з `null` форма не пройде перевірку `form.invalid` у `onSubmit`.
  - Інші слаги, які спираються на `create` з `null`, лишаються як були, наприклад `burnout_balance_bonus_reminder_days`.
  - Пункти `edit` фільтр не чіпає.
- Значення для фільтра обчислюється в `outputData.update` до `splitWriteWaves`. Тому `d.value` відповідає поточній формі, а не початковому `null` з `onChangeSetting`.
- Ключ `programSaveFailed` доданий у `WARM_TRANSFER_COPY`, тобто тексти не захардкоджені в компоненті. Гілка WT-відмови (:327) лишається такою ж за формою.
- Спеки в дельті тільки додані: жодна наявна асерція не послаблена, `.skip` немає.
  - Нові тести перевіряють негатив: `create` не викликається, у модалці немає `undefined`. Також вони перевіряють `error: true` і `formLoad === false`.
  - Фейки типізовані через `vi.mocked`.
- Check round 3 на дереві 0959aab: fix, tsc, lint, suite і build — PASS. Рядки AC9, AC20, AC22, AC23 і own в ac-runs — PASS, повний набір зелений.

## round 3 · 2026-11-01T11:35:01+02:00 · tree 11f1bd079a49df8de150a846b00fab17c449270e · reviewer

## Review (one reviewer · fix delta)

## Review: ISTL-7895 — дельта `0959aab8` → `11f1bd07` (поправка 01.11: години дзвінків беремо з AutoConnect покупця, глобальне вікно прибране)

Що це за дельта. Це не точкова правка двох пунктів round 2 із fix-list. Вона виконує `### Amendments` у plan.md від 01.11: прибирає глобальне вікно дзвінків, тобто r2-частину AC22 (коміт `44f577242`), і повертає години AutoConnect покупця через `TCallingHoursView`. Файли `/settings` (`settings.component.{ts,html}`, `settings.store.ts`, `fpm-settings.*`, `warm-transfer-settings.*`), `settings.service.ts`, `warm-transfer.service{,.spec}.ts` я звірив з `fc828844e` через `git diff --stat`: вони збігаються з ним дослівно, як і вимагає поправка. `check.md` round 4 для дерева `11f1bd07`: fix · tsc · lint · suite · build — PASS.

### Repro re-check
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:343` — **fixed.** Дельта цього місця не зачепила. Помилка мережі (status 0) у PATCH програми після вже збереженого WT потрапляє в `catchError` у `saveWarmTransferFirst`. Там на `:348` формується текст `…were not: ${err.error?.message || WARM_TRANSFER_COPY.programSaveFailed}`, а ключ `programSaveFailed` існує (`warm-transfer.copy.ts:91`). Тест-регресія `subscription2-admin.component.spec.ts:519-533` («should show a fallback text in the modal with no "undefined" in it») на місці, і suite проходить.
- `src/app/pages/admin/settings/settings.component.ts:474` — **fixed (сценарію більше нема).** Слаги `warm_transfer_calling_start_hour` / `_end_hour`, їхні контроли в `settings.store.ts` і поля в панелі прибрані за поправкою (AC22 → not FE). У `/settings` нема поля, куди можна ввести, а потім стерти вікно, тому POST без value для цих слагів не виникне. `sendBatch` повернувся до стану `fc828844e`. Інших `add`-слагів без значення, які раніше були б непомітні, дельта не додала.

### Blocking (must fix)
Блокувальних знахідок, спричинених дельтою, нема.

### Non-blocking (optional — recorded; fixed only if the gate picks it)
- `src/app/pages/auto-match-list/auto-match-list.component.ts:92` — поки GET `/auto-connect-preferences` не відповів, покупець із збереженими годинами бачить на картці «Calling hours: not set yet — set your AutoConnect hours in Profile → AutoConnect.». Причина: `initialValue: null` дорівнює стану «не задано», окремого стану завантаження нема. → **failing input:** покупець із WT-програмою і годинами 9–18 ET, `page.route` на `**/api/v2/user/auto-connect-preferences` відповідає із затримкою 2 с → перші 2 с рядок `warm-transfer-calling-window` каже «not set yet», потім показує справжні години. → **fix:** `initialValue: undefined`, і поки значення `undefined`, `callingHoursView` повертає `CALLING_HOURS_HIDDEN`. Збій лишається `of(null)` → «not set yet». red-spec: Subject без emit → `{kind:'hidden'}`; emit PREFS → `shown` з годинами; error → `shown`/null.
- `src/app/pages/auto-match-list/auto-match-list.component.spec.ts:211` — у `FakeProgramCardComponent` лишився вхід `warmTransferCallingWindow`, якого справжня картка вже не має. Через нього помилкова прив'язка в шаблоні списку тихо скомпілюється в цьому спеку. Вхід треба прибрати.

### Pre-existing (not caused by this diff — never blocking)
- нема

### Verified OK
- У `src/` не лишилось згадок `callingWindow`, `ICallingWindow`, `warm_transfer_calling_*`, `warmTransferCallingWindow` чи `warmTransferErrors`. Єдиний збіг — `callingWindowUnavailable`, це skip reason BE, його так і треба лишити.
- Модель: є `TCallingHoursAudience`, `TCallingHoursView` (дискримінована спілка) і `CALLING_HOURS_HIDDEN`; `WARM_TRANSFER_SETTING_SLUGS` знову містить лише ціну, як вимагає Foundation 1.
- `callingHoursLine` і `callingHoursViewLine`: без годин показують `callingHoursNotSet[whose]`, вигаданих 8–21 нема. Для `owner` підстановка `{where}` порожня, а `.trim()` прибирає кінцевий пробіл. Копі відповідає Foundation 3.
- Popover: факт `clock` прибирається фільтром `text !== null`, коли стан `hidden`, а `warm-transfer-recorded` лишається останнім. Type guard у `.filter` коректний.
- Блок покупця і адмін-форма: рядок `warm-transfer-calling-window` рендериться лише через `@if (callingHoursLine(); as hours)`, тож при `hidden` порожнього `<p>` нема. Sibling parity на картці тримається: рядок іде одразу після `__head`, а коли його нема, після `__head` іде ціна.
- Адмін-діалог: `ownerCallingHours` завжди `CALLING_HOURS_HIDDEN`, з коментарем WHY. Запиту під вигаданий URL нема, як велить крок 12.
- Список: запит іде лише тоді, коли `hasWarmTransferProgram() && !isAdmin()`. `toObservable(computed(bool))` не повторює запит при пагінації, поки прапорець не змінився. `switchMap` скасовує запит, коли прапорець стає false. `catchError → of(null)` стоїть усередині гілки fetch, тож збій не вбиває потік. Адмін отримує `hidden`. `toSignal` сам відписується в injection context, витоку нема.
- Spec-tamper: я порівняв поточні спеки із замороженими RED round 5 (`specs.red/` від 01.11 10:39). `warm-transfer.utils.spec.ts` збігається повністю. У `auto-match-list.component.spec.ts` лише форматування prettier, assert-ів не зачеплено. У спеках картки і program-fields прибрано лише r2-блоки «Рядок вікна дзвінків» і «Вікно дзвінків в адмін-діалозі», які `specs.red.md` round 5 прямо доручив прибрати імплементеру. Нові describe («Рядок годин на картці» — 5 тестів, «Годин власника в адмін-діалозі нема…» — 5 тестів) збігаються з RED дослівно. Видалення `settings.component.spec.ts` і блоку «Межі вікна дзвінків», а також повернення `warm-transfer-settings`/`warm-transfer.service.spec.ts` до `fc828844e` санкціоновані кроками 9–11 і Foundation 4 поправки.
- Delta-conformance: усі `## MODIFIED` у `scenarios.md` (Admin program form…, …valid US phone…, Receiving phone prefills…, Buyer sees a read-only… block) існують у living spec. «Warm transfer global settings» більше не змінюється, і код `/settings` знову відповідає живому сценарію «Панель лише з полем Price». Недекларованої регресії нема.
- Фейк `AutoConnectPreferencesService` у спеку списку типізований як `Mocked<Pick<…, 'get'>>`. Сценарій збою (unhappy path) покритий тестом «When the preferences request fails».

## round 4 · 2026-11-01T12:02:59+02:00 · tree 23ce75d6ef679139c024911a1c5002758985ca3f · reviewer

## Review (one reviewer · fix delta)

## Review: ISTL-7895, раунд виправлень 3 (дельта 11f1bd07..23ce75d6)

Блокуючих проблем ця дельта не вносить. Усі чотири пункти з останнього раунду fix-list виправлені.

### Repro re-check
- `src/app/pages/auto-match-list/auto-match-list.component.ts:92` — **fixed.** Що змінилося:
  - у `toSignal` тепер `initialValue: undefined`;
  - у fetch-гілці стоїть `catchError(() => of(null))`, а за ним `startWith(undefined)`;
  - `callingHoursView` повертає `CALLING_HOURS_HIDDEN`, поки `hours === undefined` (:82-102).

  Поки GET `/auto-connect-preferences` не відповів, рядок прихований. Після відповіді він показує години, а якщо запит упав — `shown` з `null` («not set yet»). Це доводить red-spec `auto-match-list.component.spec.ts:365-398`.
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts` — **fixed.**
  - Підказка тепер «My Profile → AutoConnect», як і наявний текст у `autoconnect-work-hours-dialog.component.html:33`.
  - `callingHoursLine` і `callingHoursViewLine` отримали параметр `withProfileHint`. Обидва місця, де покупець бачить рядок, передають туди `GrowthBookService.autoConnect()`: `warm-transfer-read-only-block.component.ts:38` і `warm-transfer-terms-popover.component.ts:61`.
  - Без прапорця self-рядок іде без підказки, а відсутні години дають «Calling hours: not set yet.».
  - Це той самий прапорець, яким `autoConnectAccessGuard` і `control-center-nav:119` закривають /profile/autoconnect.
  - Текст для owner не змінився. Доводить `automatch-program-card.component.spec.ts:629-687`.
- `src/app/core/services/warm-transfer/warm-transfer.utils.spec.ts` — **fixed.** Рядки :538 і :596 очікують «My Profile», виклики передають `true`. Асерції не послаблені: змінено лише погоджений гейтом текст.
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.spec.ts` — **fixed.** Додано провайдер `GrowthBookService` з `autoConnect: signal(true)` (:559), очікування переписані на «My Profile». За `check.md` round 5 (tree 23ce75d6) suite PASS.

### Blocking (must fix)
- Немає.

### Non-blocking (optional — recorded; fixed only if the gate picks it)
Записано лише для інформації. Це раунд виправлень, тому сюди йдуть тільки блокуючі знахідки.
- `src/app/pages/auto-match-list/components/automatch-program-card/warm-transfer-read-only-block/warm-transfer-read-only-block.component.ts:28` (і `warm-transfer-terms-popover.component.ts:36`) — презентаційні компоненти тепер самі інжектять `GrowthBookService`. За `code-component-patterns.md` прапорець краще передавати входом від контейнера.
- `src/app/pages/auto-match-list/auto-match-list.component.spec.ts:367` — `new Subject<never>()` разом із `as unknown as …` суперечить `code-typescript.md`. Простіше `new Subject<ICallingHours | null>()`, тоді касти не потрібні.
- Поки GrowthBook не ініціалізований, `autoConnect()` дорівнює `false`. Тому підказка може з'явитися на мить пізніше за рядок годин. Саме посилання при цьому коректне: без прапорця сторінка /profile/autoconnect недоступна.

### Verified OK
- Через звуження у `A || B` гілка `shown` отримує `hours` з типом `ICallingHours | null`, без `undefined`. tsc пройшов.
- Коли `shouldFetch` дорівнює `false`, гілка `of(null)` не змінилася. Для адміна рядок прихований, як і раніше.
- `withProfileHint` за замовчуванням `true`. Адмінський діалог (`warm-transfer-program-fields.component.ts:82`) показує лише рядок owner, і для owner параметр нічого не змінює.
- Хости поповера й read-only блоку без провайдера `GrowthBookService` у специфікаціях отримують справжній root-сервіс. Suite PASS, тож падінь DI немає.
- Spec-tamper: у дельті тексти спеків змінено лише за новим текстом, погодженим гейтом. Асерції не видалені й не `.skip`.
