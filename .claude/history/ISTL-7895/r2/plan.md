## Plan: ISTL-7895 r2 — повернення QA (ISTL-7896 AC 9 / 20 / 22 / 23): глобальне вікно дзвінків, префіл телефону, телефон при вимкненні, чесне збереження

### Scope
- Files to modify:
  - `src/app/core/interfaces/warm-transfer.model.ts` (слаги вікна, `ICallingWindow`, зняти `TCallingHoursAudience`)
  - `src/app/core/services/warm-transfer/warm-transfer.copy.ts` (копі рядка вікна замість AutoConnect-рядків)
  - `src/app/core/services/warm-transfer/warm-transfer.utils.ts` (`callingWindowFromSettings`, `callingWindowLine`; зняти `callingHoursLine`)
  - `src/app/core/services/warm-transfer/warm-transfer.validators.ts` (`usPhoneWhenEnabled` розширено на off + невалідний; новий `callingWindow` валідатор)
  - `src/app/core/services/settings.service.ts` (`warmTransferCallingWindow` computed)
  - `src/app/core/services/warm-transfer/warm-transfer.service.ts` (`settingsView()` → `{ totalPrice, callingWindow }`)
  - `src/app/core/services/subscriptions.service.ts` (тип тіла `updateWarmTransfer`: `phone: string | null`)
  - `src/app/shared/components/warm-transfer-terms-popover/warm-transfer-terms-popover.component.{ts,html}` (вхід `callingWindow`, рядок годин завжди)
  - `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.{ts,html,scss}` (payload з телефоном при off; помилка при off поза `mat-form-field`; вхід `callingWindow`; видимий рядок вікна у блоці умов)
  - `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.{ts,html}` (warm transfer зберігається ПЕРШИМ; чесні повідомлення, мережевий збій; прокинути вікно)
  - `src/app/pages/admin/settings/settings.store.ts` (два контроли вікна + групова валідація)
  - `src/app/pages/admin/settings/settings.component.ts` (після `create` слага з `WARM_TRANSFER_SETTING_SLUGS` — `PATCH { value, public: true }` на новий `_id`)
  - `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.{ts,html,scss}` (поля «Calling hours, from / to»)
  - `src/app/pages/admin/settings/fpm-settings/fpm-settings.component.{ts,html}` і `src/app/pages/admin/settings/settings.component.html` (помилки BE для трьох слагів)
  - `src/app/pages/auto-match-list/auto-match-list.component.{ts,html}` (зняти запит `/auto-connect-preferences`, передати вікно)
  - `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.{ts,html}` і `warm-transfer-read-only-block/warm-transfer-read-only-block.component.{ts,html,scss}` (вхід `callingWindow` замість годин; видимий рядок вікна поруч зі статусом)
  - спеки: `warm-transfer-program-fields.component.spec.ts`, `subscription2-admin.component.spec.ts`, `warm-transfer.validators.spec.ts`, `warm-transfer.utils.spec.ts`, `warm-transfer.service.spec.ts` (фейк `SettingsService` += `warmTransferCallingWindow`, очікування `settingsView()`), `warm-transfer-settings.component.spec.ts`, `settings.component.spec.ts` (якщо існує — інакше нова) для PATCH після create, `automatch-program-card.component.spec.ts`
  - e2e (гілка тікета `e2e-tests/.worktrees/ISTL-7895`): `tests/ISTL/UI/Auto-Match/warm-transfer-admin.spec.ts`, `tests/ISTL/UI/Auto-Match/warm-transfer.fixtures.ts`, `pages/auto-match/warm-transfer-settings.page.ts`, `pages/auto-match/automatch-admin-program.page.ts`
- Files to read for context: `.claude/specs/automatch-warm-transfer/spec.md` · `.claude/work/ISTL-7896/ticket.md:158-178, 356-429, 612-614` (D5, AC 22/23, коментарі QA, Oleksii 30.10) · `.claude/history/ISTL-7895/returns.md` · `src/app/pages/admin/settings/settings.component.ts:319-360, 440-514` (запис налаштувань: `createData` БЕЗ `public`, `editData` з `public`, `updateSettings` → `setSettingsCache`) · `src/app/core/services/settings.service.ts:380-396` (`create` відкидає null, `update` шле null як є) · `src/app/pages/admin/settings/quality-hub-settings/quality-hub-settings.component.html:173-224` (зразок полів годин) · BE: `ispeedtolead-be/middlewear/lockUserInResponse.js:36-43`, `ispeedtolead-be/utils/lockSensitiveData.js:81`, `ispeedtolead-be/controllers/settings.js:157-160` (create: `new Set({ slug, value })` — `public` ігнорується; `models/Set.js` `public: { default: false }`), origin/dev `modules/warm_transfer/warm_transfer.program.js:36-43, 79-82` (за панеллю BE-контракту)
- Acceptance criteria (нумерація ISTL-7896 так, як її рахує QA: AC 20 = UX 4, AC 22 = додатковий 1, AC 23 = додатковий 2):
  - AC9 «Телефон власника підставляється; "locked" не підставляється» → this round: FE-частина — guard: замаскований `user.phone === 'locked'` (`lockUserInResponse.js:38-40`, `lockSensitiveData.js:81`) читається як «телефону нема» — поле порожнє, Save заблоковано біля поля (AC 11); сам префіл на dev запрацює лише після BE (`### BE needs` № 2) — існуючий `UI-AUTOMATCH-UPDATE-10` доводить його на мокованому BE; адмін-власник своєї програми (маски нема — `shouldLock` виключає поточного користувача) бачить префіл на dev уже сьогодні (verify·manual)
  - AC20 «Збій збереження не показується як збережене» → this round: (R3) `payload()` при off несе телефон (E.164 або `null`), БД = форма (`warm_transfer.program.js:36-41` зберігає телефон і при off); невалідний при off блокує Save з помилкою поза `mat-form-field`; (R4) warm transfer зберігається ПЕРШИМ — відмова BE (400/409/502 і мережевий збій) лишає всі поля незаписаними і без «AutoMatch updated»; відмова програми після збереженого WT названа у модалці словами
  - AC22 «Адмін задає глобальне вікно дзвінків» → not FE: закрито продуктовим рішенням 01.11 (погоджено із Сергієм (Sergey Maystrenko)) — вікно дзвінків = години AutoConnect покупця, як BE уже робить; глобального налаштування нема, FE-частина r2 прибрана
  - AC23 «Години дзвінків видно; покупець не міняє їх у блоці» → this round: покупець на /auto-match бачить СВОЇ години AutoConnect (один GET /api/v2/user/auto-connect-preferences за сторінку, лише з увімкненою WT-програмою) видимим рядком одразу під «Warm transfers: on» і тим самим фактом у ⓘ, з підказкою «Change them in Profile → AutoConnect.»; без збережених годин (null — user-auto-connect-preference.controller.ts:22-37) або при збої — «Calling hours: not set yet — set your AutoConnect hours in Profile → AutoConnect.», жодного вигаданого 8–21; у блоці жодного контролу крім ⓘ; адмін-діалог і картка для адміна — рядка годин і ⓘ-факту НЕМА, доки BE не віддає години власника (### BE needs № 1); жодного запиту на /auto-connect-preferences від адміна
- Out of scope: дзвінки після «wrong number», юридичний рядок про запис розмов, розбіжність вікна публікації й вікна дзвінків (QA п. 1 — продукт/BE), сторінка Profile → AutoConnect (лишається для AutoConnect), «(locked)» у блоці «User:» адмін-форми (інша маска, не warm transfer), атомарний PATCH на BE (лише як BE-потреба № 3), `public` у BE create (BE-потреба № 5 — FE обходить PATCH-ом).

### Steps
#### Foundation
1. Модель — `src/app/core/interfaces/warm-transfer.model.ts` — `WARM_TRANSFER_SETTING_SLUGS = ['warm_transfer_total_price', 'warm_transfer_calling_start_hour', 'warm_transfer_calling_end_hour']` (через нього `settings.component.ts:470` додає `public: true` в `editData`); `export interface ICallingWindow { start: number; end: number }`; зняти `TCallingHoursAudience` (інвентар зняття: `warm-transfer.copy.ts:53-60`, `warm-transfer.utils.ts:202-220`, popover `:39`, read-only block `:22`, card spec — усі переходять на `ICallingWindow`); `ICallingHours` і `IWarmTransferAdminDetails.buyer_hours` лишаються — їх читає адмінська деталізація замовлення (`buyerHoursLabel`, capability `mycrm-warm-transfer-result`).
2. Утиліти — `src/app/core/services/warm-transfer/warm-transfer.utils.ts` — `callingWindowFromSettings(settings: readonly ISetting[]): ICallingWindow | null` (обидва слаги цілі 0–24, start < end → пара; інакше `null`; порожній рядок, `null`-value (порожній запис слага після create без значення — `settings.service.ts:383` відкидає null, BE відповідає 201 з `value: null`) = нема, не година 0 — як `allowPublishTime` у `settings.service.ts:161-171`); `callingWindowLine(window: ICallingWindow | null): string` → `Calling hours: 9:00 AM – 8:00 PM, seller's local time; the seller's state rules also apply.` через наявний `hourLabel` (`:145-150`), без вікна → `Calling hours: not set yet`; видалити `callingHoursLine`; `daysLabel`/`timezoneLabel` лишити (їх вживає `buyerHoursLabel` `:274-280`).
3. Копі — `src/app/core/services/warm-transfer/warm-transfer.copy.ts:49-60` — замість `callingHoursTemplate` / `callingHoursDefault` / `callingHoursWhose` / `callingHoursWhere`: `callingWindowTemplate: "Calling hours: {range}, seller's local time; the seller's state rules also apply."`, `callingWindowNotSet: 'Calling hours: not set yet'`, підказка панелі `callingWindowHint: "Hours 0–24 in the seller's local time. Clear both fields to remove the window."` — «seller's local time» з ISTL-7896 «Update 26 Oct (2)»: «The window applies in the seller's local time».
4. Читання налаштування — `src/app/core/services/settings.service.ts:173-176` — поруч із `warmTransferTotalPrice`: `readonly warmTransferCallingWindow = computed(() => callingWindowFromSettings(this.settingsSignal()))`; `src/app/core/services/warm-transfer/warm-transfer.service.ts:16-18, 57-59` — `IWarmTransferSettingsView { totalPrice; callingWindow: ICallingWindow | null }`. Існуючий `warm-transfer.service.spec.ts:17, 51` — фейк `SettingsService` += `warmTransferCallingWindow: () => ({ start: 9, end: 20 })`, очікування `settingsView()` → `{ totalPrice: 250, callingWindow: { start: 9, end: 20 } }` (інакше TypeError у фейку).
5. Popover — `src/app/shared/components/warm-transfer-terms-popover/warm-transfer-terms-popover.component.ts:38-40, 56-64` — вхід `callingWindow = input<ICallingWindow | null>(null)` замість `callingHours` / `hoursAudience` / `showCallingHours`; факт `clock` завжди є: `callingWindowLine(this.callingWindow())`, `testId: 'warm-transfer-calling-hours'` без змін (Page Object `automatch-admin-program.page.ts:48` на нього спирається).

#### AC9 — Телефон власника підставляється; "locked" не підставляється
6. Без змін продакшн-коду: `toE164('locked')` → `null` (`warm-transfer.utils.ts:28-33`, жодної цифри), `onEnabledChange` (`warm-transfer-program-fields.component.ts:146-155`) лишає поле порожнім, а `usPhoneWhenEnabled` блокує Save біля поля — це поведінка AC 11, яку QA бачить на dev. Guard-спек пришпилює `ownerPhone: 'locked'` явно (рядок «Замаскований телефон власника не підставляється»), щоб майбутній «розумний» префіл не підставив слово. Джерело телефону — одне: `[ownerPhone]="subscription()?.user?.phone"` (`subscription2-admin.component.html:201`); FE не читає жодного іншого поля, BE-потреба № 2 просить лише зняти маску з `user.phone` на маршрутах програми. Хто бачить префіл (Q1.6): адмін із `users_list` на чужій програмі — порожньо до BE-правки (маска); адмін без `users_list` — справжній `user.phone`, префіл працює вже; адмін-власник програми — `shouldLock` виключає поточного користувача, префіл працює вже (verify·manual на dev); Coupon Club — WT-полів нема (`isCouponClub()`, `.html:198`). Префіл на мокованому BE доводить існуючий `UI-AUTOMATCH-UPDATE-10`.

#### AC20 — Збій збереження не показується як збережене
7. Payload і валідація — `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts:29-31, 116-120` — `TWarmTransferProgramPayload = Pick<IProgramWarmTransfer, 'enabled' | 'topup_only' | 'phone'>` (телефон завжди присутній): `phone: toE164(raw) ?? null` коли `getRawValue().phone` порожній → `null`, валідний → E.164; `src/app/core/services/warm-transfer/warm-transfer.validators.ts` — `usPhoneWhenEnabled` додатково: `!enabled && phone.trim() && !toE164(phone)` → помилка `phoneInvalid` НА ГРУПІ (контрол `phone` при off вимкнений — `syncPhoneAvailability` `:157-164` — і його `DISABLED` не робить групу invalid). Показ: `<mat-error>` усередині вимкненого `mat-form-field` не рендериться (Material показує error лише при `errorState` контролу; `DISABLED` → `invalid === false`), тому помилка при off іде ПОЗА `mat-form-field`, одразу під рядком телефону, за зразком `warm-transfer-enabled-error` (`.html:16-23`): `@if (phoneOffError(); as message) { <mat-error class="warm-transfer-program-fields__error" role="alert" data-testid="warm-transfer-phone-off-error">{{ message }}</mat-error> }`, де `phoneOffError = computed/signal`: `form.hasError('phoneInvalid')` → «Enter a valid US phone number or clear the field», або `server`-помилка з `field: 'phone'` коли `phone.disabled` (`setServerError` `:106-114` — при off `phone.setErrors` на вимкненому контролі теж невидимий; тому при `phone.disabled` message іде в той самий сигнал); при on усе як сьогодні всередині `mat-form-field`. `formSubmit` (`subscription2-admin.component.ts:199-204`) уже відмовляє на `form.invalid` і кличе `revealErrors()` — без змін. Чому так: QA R3 — форма показала +12055550144, у БД лишився +18135550142, бо `payload()` при off телефон не слав (`:119`); BE при off зберігає телефон і чистить його на `null` (`warm_transfer.program.js:36-41`, панель BE-контракту, рядок 4).
8. Порядок і чесність збереження — `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:275-336` — коли `warmTransferFields.form.dirty`: спершу `subscriptionsService.updateWarmTransfer(id, payload)`, потім `update(data, id)`; (а) відмова WT (400 `warm_transfer_phone_duplicate` / `warm_transfer_phone_invalid` → під телефоном; 400 `warm_transfer_no_callr_number`, 409 `warm_transfer_number_releasing`, 502 `warm_transfer_callr_failed` → під тоглом; мережевий збій `status: 0`, `err.error` без `message` → лише модалка `'Could not save warm transfer settings'`) → жодного `PATCH /subscriptions/:id`, `setServerError` як сьогодні (`:328-330`) для `type` з `warm_transfer_`, модалка з `err.error?.message ?? 'Could not save warm transfer settings'`, лоадер off, `subscriptionStore` не чіпати, WT-форма лишається dirty зі значеннями, модалки «AutoMatch updated» нема; (б) WT пройшов, програма відмовила → `subscriptionStore.subscription.update(s => ({ ...s, warm_transfer: wt.warm_transfer }))`, `warmTransferFields.form.markAsPristine()`, модалка `Warm transfer settings were saved, but the other program fields were not: <message>` (помилка, не success), `target_area_required` далі відновлює `active_zips` (`:306-308`); (в) обидва пройшли → `{ ...main, warm_transfer: wt.warm_transfer }` як сьогодні (`:323-324`), «AutoMatch updated». Без дотику до WT — один запит, як було (`:284-287`). Тип `subscriptions.service.ts:303-308` — `phone: string | null` обов'язковий у тілі.

#### AC22 — Адмін задає глобальне вікно дзвінків
9. Форма налаштувань — `src/app/pages/admin/settings/settings.store.ts:410-418` — контроли `warm_transfer_calling_start_hour` / `warm_transfer_calling_end_hour`: `[null as number | null, [Validators.min(0), Validators.max(24), CustomValidators.integer()]]` (необов'язкові); груповий валідатор `callingWindow('warm_transfer_calling_start_hour', 'warm_transfer_calling_end_hour')` з `warm-transfer.validators.ts`: обидва порожні → valid; один заповнений → `callingWindowIncomplete` на порожньому; `start >= end` → `callingWindowOrder` на `end` (не на `start`: поле «to» набирають після «from», і з помилкою на `end` — яке ще не touched — нічого не блимає, поки адмін пише «2» з «20»; Material показує `mat-error` лише на touched контролі). Запис порожнього: для збереженого слага `onChangeSetting` (`settings.component.ts:340-346`) дає `edit`, `outputData` (`:435`) бере `null`, `settings.service.ts:390-395` шле його як є → `PATCH { value: null, public: true }` — саме цим вікно очищається (підказка кроку 3); для слага, якого ще нема, `create` (`:380-387`) відкидає null → `POST { slug }` → BE 201 з `value: null` (`validateSettingValue` для не-`TOTAL_SLUG` → null) — читач кроку 2 трактує як «not set».
10. Панель — `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.{ts,html,scss}` — під полем Price ряд із двох `type="number"` полів «Calling hours, from» / «to» (`min="0" max="24"`, зразок `quality-hub-settings.component.html:173-224`), `data-testid="warm-transfer-calling-start-hour"` / `"warm-transfer-calling-end-hour"`, `mat-hint` з `copy.callingWindowHint` (`data-testid="warm-transfer-calling-window-hint"`), `mat-error` для `min`/`max`/`pattern`/`callingWindowIncomplete`/`callingWindowOrder` («Start hour must be before end hour» під «to»); вхід `serverErrors = input<Record<string, string>>({})` замість `serverError` — `warm-transfer-price-error` (`role="alert"`) лишається тим самим елементом і читає `serverErrors()['warm_transfer_total_price']`; по одному `role="alert"` рядку під кожним полем вікна (`data-testid="warm-transfer-calling-window-error"`, `[data-slug]`); `fpm-settings.component.ts:48` (`warmTransferError` → `warmTransferErrors = input<Record<string, string>>({})`), `.html:184` і `settings.component.html:32` передають `serverErrors()` цілком. SCSS: той самий `form-row form-row-2`, що в Price, без нових відстаней (Сергій 28.10: «не роби такі відстані»).
11. Запис — `src/app/pages/admin/settings/settings.component.ts:466-485` — `createData` не несе `public`, а BE create його все одно ігнорує (`controllers/settings.js:157-160`, `models/Set.js` `public: { default: false }`), тож перше збереження вікна дало б непублічний запис і покупець бачив би «not set yet» (`GET /settings` = `Set.find({ public: true })`, `:87`). Для `d.method === 'add'` зі слагом із `WARM_TRANSFER_SETTING_SLUGS`: `create(createData).pipe(switchMap(created => this.settingsService.update([{ key: 'value', value: d.value }, { key: 'public', value: true }], created._id)))` — другий запит у тій самій хвилі, відмова будь-якого з двох → `requestSiquence(d.slug, message)`. `edit` — як сьогодні. Ціна цього не ловила, бо її запис уже існує (DB `settings`: `warm_transfer_total_price: "250"`, `public: true`). Покупець читає слаги через публічний `GET /settings` (`controllers/settings.js:85-98`). У тій самій сесії після Save `updateSettings()` (`:506-514`) → `setSettingsCache` → `settingsSignal` → `warmTransferCallingWindow` оновлюється — діалог і картка показують нове вікно без reload.

#### AC23 — Вікно видно адміну й покупцю; покупець його не міняє
12. Адмін-форма — `subscription2-admin.component.html:199-203` — `[callingWindow]="warmTransferSettings().callingWindow"`; `warm-transfer-program-fields.component.ts:52` вхід `callingWindow = input<ICallingWindow | null>(null)` замість `callingHours`, `callingWindowLine = computed(() => callingWindowLine(this.callingWindow()))`; `.html:9-14` → `[callingWindow]="callingWindow()"` без `hoursAudience`; у блоці видимих умов (`.html:64-69`, `data-testid="warm-transfer-visible-terms"`) після `priceLine` — `<p class="warm-transfer-program-fields__line" data-testid="warm-transfer-calling-window">{{ callingWindowLine() }}</p>` (Ivan 26.10 :176 «the admin program form show the current calling window» — видно без кліку, як ціна). Так зникає захардкоджений «8:00 AM – 9:00 PM … (AutoConnect default)» (QA скріншот #1).
13. Список покупця — `src/app/pages/auto-match-list/auto-match-list.component.ts:14, 65, 75-88` — прибрати `AutoConnectPreferencesService`, `hasWarmTransferProgram` і `callingHours` (toSignal із запитом); `protected readonly callingWindow = computed(() => this.warmTransferService.settingsView().callingWindow)`; `.html:31-33` → `[warmTransferCallingWindow]="callingWindow()"`, без `[showCallingHours]` — адмін на списку бачить той самий рядок. Інвентар зняття `showCallingHours`: єдиний споживач — цей ланцюг; жодної іншої гілки він не гейтив. Запит `GET /api/v2/user/auto-connect-preferences` зі сторінки `/auto-match` зникає повністю (paired-negative рядок у e2e).
14. Картка і блок — `automatch-program-card.component.ts:55-57`, `.html:408-414`, `warm-transfer-read-only-block.component.ts:21-23`, `.html:6-12`, `.scss` — вхід `warmTransferCallingWindow` / `callingWindow: ICallingWindow | null`; знято `hoursAudience` і `showCallingHours`. У read-only блоці одразу після рядка статусу «Warm transfers: on» — видимий `<p class="warm-transfer-read-only-block__line" data-testid="warm-transfer-calling-window">{{ callingWindowLine() }}</p>` (Ivan 26.10 :166 «shows the calling hours clearly next to the warm-transfer status»); той самий текст лишається фактом у ⓘ-панелі. Sibling parity: новий рядок — той самий `__line` (той самий `line-height`/margin, що «Receiving phone»), у тому ж flex-стовпці, ⓘ лишається по центру рядка статусу (L-077). Блок лишається на картці `/auto-match` (L-113); `app-subscription2-view` без змін.

#### e2e
15. У гілці `e2e-tests/.worktrees/ISTL-7895`: `warm-transfer.fixtures.ts:7-9` — `WARM_TRANSFER_SLUGS` += `callingStartHour` / `callingEndHour` (так `respondWithSettings` у `warm-transfer-admin.spec.ts:24-29` тримає їх під контролем тесту); `mockSettings` (`:42-82`) — POST-запис зберігає `public: false` (як BE), PATCH з `public: true` перемикає його, публічний `GET /settings` віддає лише `public: true` — інакше тест зелений, а dev зламаний; `CALLING_HOURS_FIXTURE` лишається для деталей замовлення або йде, якщо більше ніхто не читає; `pages/auto-match/warm-transfer-settings.page.ts` — локатори `callingStartHourInput` / `callingEndHourInput` / `callingWindowError` / `callingWindowHint` і `typeCallingWindow(from, to)` (посимвольно, `pressSequentially`); `automatch-admin-program.page.ts` — `callingWindowLine` (`[data-testid=warm-transfer-calling-window]`), `phoneOffError`; новий `UI-AUTOMATCH-UPDATE-17` (вікно: перший запис POST+PATCH, межі, очищення PATCH null, нове значення в діалозі без reload, адмін-діалог, картка покупця з видимим рядком, 0 запитів preferences, адмін на списку бачить рядок) і `UI-AUTOMATCH-UPDATE-18` (телефон при off; невалідний при off; відмова WT без часткового запису; мережевий збій; чесне повідомлення при відмові програми); правки `READ-03` / `UPDATE-08` / `UPDATE-09` за `### e2e to check`.

### Decisions
- Вікно дзвінків — два слаги `warm_transfer_calling_start_hour` / `warm_transfer_calling_end_hour` (цілі години 0–24) — обрано пару слагів за зразком `lead_publish_start_hour` / `lead_publish_end_hour` замість одного JSON-слага: той самий читач (`settings.service.ts:161-171`), той самий запис (`settings.component.ts:466-485`), BE зберігає будь-який слаг без правил (`controllers/settings.js:150-166`). · Один JSON-слаг вимагав би парсера й окремої валідації на BE.
- Перший запис слага вікна — `POST` + одразу `PATCH { value, public: true }` на FE — chose це over чекати BE-правку create (`public` у `new Set({...})`): BE create ігнорує `public` (`controllers/settings.js:157-160`), а без `public: true` покупець не бачить вікна; FE-обхід працює сьогодні, BE-потреба № 5 потім дозволить зняти другий запит. · Чекати BE лишило б AC 23 червоним на dev ще один цикл.
- Вікно необов'язкове; без нього рядок «Calling hours: not set yet» в адмін-формі й на картці — chose «not set yet» over вигаданий дефолт 8–21: той самий підхід, що вже затверджений для ціни («Total price: not set yet», живий спек «Ціна видима покупцю через публічний список»); показувати 8–21, якого BE не застосовує, означало б брехати покупцеві. Обов'язкове поле зламало б збереження всієї сторінки `/settings`, поки адмін не задав вікно (і `UI-AUTOMATCH-UPDATE-07`). · Дефолт 8–21 змінив би копі «not set yet» на діапазон і додав би рядок у BE-потреби.
- Очищення вікна = два `PATCH { value: null, public: true }`, читач трактує `null`/`''` як «нема» — chose це over фільтрувати null на FE: так підказка «Clear both fields to remove the window» справджується тим кодом, що є (`settings.service.ts:390-395`), і BE-читач (BE-потреба № 1) бачить «нема» як відсутнє значення. · Фільтр null лишив би старе вікно в БД після «очищення».
- `callingWindowOrder` ставиться на контрол `end`, а не `start` — chose це, щоб під час посимвольного набору «20» після «9» (мить, коли end = 2 < start) на touched-полі «from» не блимала помилка; `end` ще не touched, Material її не показує до blur. · На `start` помилка з'являлася б на кожному «2».
- Рядок вікна видимий у блоці покупця поруч зі статусом і в блоці видимих умов адмін-форми, і той самий факт лишається в ⓘ — plan it as Ivan 26.10 (ISTL-7896 ticket.md:166, :176) says; r1 ховав його лише в ⓘ, це й було відхиленням. · Лише в ⓘ покупець не бачив би годин без кліку — проти правила тікета.
- Warm transfer зберігається першим, програма другою — chose WT-first over «той самий порядок + чесне повідомлення»: обидва прогони QA (R4) падали саме на WT (дублікат телефону), і WT-first робить цей випадок повністю неатомарно-безпечним — нічого не записано; залишковий випадок (WT пройшов, програма відмовила — `target_area_required`, валідація) названо словами у модалці. · Лише чесне повідомлення лишило б «Phone Number Verified» записаним після відмови WT, як бачив QA. Живий спек «SHALL send … after the program's own PATCH succeeds» → MODIFIED.
- Поле телефону при off лишається вимкненим (дизайн r1, QA скріншот #5); помилка для невалідного номера при off і BE-відмова `field: 'phone'` при off — окремий `role="alert"` елемент поза `mat-form-field` (`warm-transfer-phone-off-error`), бо вимкнений `mat-form-field` своїх `mat-error` не показує — chose це over `errorStateMatcher`, що читає групову помилку (матчер не рятує від `DISABLED`, Material усе одно ховає subscript вимкненого поля) і over «поле редаговане при off» (змінило б вигляд, який Сергій узгодив 28.10) і over «тихо повернути збережений номер при off» (тихий відкат — те, чого UX 4 не дозволяє).
- Мережевий збій WT (status 0, без `err.error`) — модалка «Could not save warm transfer settings», нічого під полями, форма dirty зі значеннями — chose наявний fallback (`subscription2-admin.component.ts:331`) over новий текст: один шлях для всіх відмов, під полем лише те, що BE назвав `field`.
- AC9: FE нічого не змінює, guard-спек на `'locked'` — `AC9 · own` (зелений від початку за правом, `red-proof.sh`), ★ — існуючий `UI-AUTOMATCH-UPDATE-10` на мокованому BE. Джерело — лише `user.phone` (Q1.2): BE-потреба № 2 просить один контракт (справжній `user.phone` для адміна з `subscriptions_update` на `GET /subscriptions/id/:id` і `/subscriptions/all`), без альтернативного поля; доки правка не на dev, UPDATE-10 мокає `user.phone` через `page.route`. На dev критерій запрацює лише після BE-правки — сказано в рядку AC і в `### BE needs` № 2.
- Verify і e2e мокають записи `/settings` через `page.route`, як `mockSettings` у `warm-transfer-admin.spec.ts:42-82`: налаштування — спільні дані stl-dev (`flow-e2e-repo.md` § Data), реальний запис на dev лишається рукам людини. Гілка запису для нового слага — `create` (`settings.component.ts:480`) + PATCH (крок 11); для наявного — `update` з `public: true` (`:467-472`). BE-код читано в локальних checkout-ах (`ispeedtolead-be` HEAD 19.10, `istl-monorepo` HEAD ≠ origin/dev — знімок на 31.10, лише довідково; план на локальний BE не спирається).
- `callingWindowFromSettings` — чиста функція в `warm-transfer.utils.ts`, `settings.service.ts` лише її викликає: так `settings.service.spec.ts` (цитований `search-filters`) не чіпаємо, а читач доводить `warm-transfer.utils.spec.ts`.

### Risks
- Набрати й стерти нове поле вікна до першого збереження створює порожній запис слага (`POST { slug }` → 201 `value: null`, + наш PATCH `{ value: null, public: true }`) — читач трактує як «not set», наступний запис іде як `edit`; пришпилено в «Вікно читається як пара годин або null» (`value: null`).
- Відмова програми після збереженого WT усе ще частковий запис (Callr-номер уже призначений — `warm_transfer.program.js:61-73`): FE каже це словами; повна атомарність — BE (`### BE needs` № 3).
- DB (stl-dev `subscriptions`): 92 програми з `warm_transfer`; 90 off без телефону, 1 off зі збереженим телефоном і `topup_only: true`, 1 on з телефоном → сценарій «вимкнення лишає телефон» реальний на dev, не вигаданий; фікстури e2e беруть обидві форми.
- `GET /api/v2/user/auto-connect-preferences` зникає зі сторінки `/auto-match`; `AutoConnectPreferencesService` лишається для `pages/profile/pages/autoconnect` — grep перед видаленням імпорту, сервіс не видаляти.
- Page Object `automatch-admin-program.page.ts:41` `phoneError = page.locator('mat-error')` — ловить і новий `warm-transfer-phone-off-error` (теж `mat-error`); у `UPDATE-18` читати текст і testId, не лише count.
- Два запити на перший запис слага (POST + PATCH): відмова PATCH після 201 лишає непублічний запис — панель показує «rejected» для слага, повторний Save іде як `edit` з `public: true` і лікує його.

### Уроки
- L-113 → кроки 13–14 і сценарій «Вікно дзвінків на картці покупця без контролю»: рядок вікна для покупця живе на `automatch-program-card` на `/auto-match` (у read-only блоці і в popover); `app-subscription2-view` не чіпаємо — живий сценарій «Вимкнена або без поля, нічого» лишається дослівно.

### Measurement
measure: n/a — копі, валідація форми й порядок двох запитів; зі сторінки `/auto-match` зникає один GET, бандл не росте.

### BE needs

Для коментаря Oleksii в Jira (пише людина через `/dev-push`); мерж FE у dev чекає № 1.

1. **Години AutoConnect власника для адміна (AC 23, рішення 01.11, погоджено із Сергієм (Sergey Maystrenko))** — НОВИЙ маршрут. Зараз: `GET /api/v2/user/auto-connect-preferences` віддає лише prefs залогіненого користувача (`istl-monorepo/apps/user-service/src/modules/user-auto-connect-preference/user-auto-connect-preference.controller.ts:22-37`, `@UserId()`); адмінського читання за `userId` нема. Пропонована форма: `GET /api/v2/user/admin/auto-connect-preferences/:userId` у `user-service` (новий `UserAutoConnectPreferenceAdminController`, `@Controller('user/admin/auto-connect-preferences')`, `@Get(':userId')`, `@Roles(UserRole.ADMIN)` + `@Permission('subscriptions_update')` за зразком `apps/partner-service/src/modules/referral/referral-admin.controller.ts:74-75`), тіло через наявний `service.getByUserId(userId)` (`user-auto-connect-preference.service.ts:15-24`); відповідь `200` з `{ timezone, work_hours_start, work_hours_end, work_days }` (вужчий DTO без `selected_phone` — FE його не читає; `rules/api-contracts.md`: wire DTO лише з тим, що клієнт споживає) або `200 null`, коли prefs не налаштовані (як self-маршрут); невалідний `userId` → 400 (`ObjectIdUtil.toObjectId`). Шлях через gateway для `user-service` — на розсуд BE, FE підлаштується. До цього FE ховає рядок годин в адмін-діалозі і на картці для адміна; після мержу маршруту FE підключає його однією поправкою (`subscription2-admin.component.ts` + метод у `auto-connect-preferences.service.ts`).
2. **Телефон власника "locked" (AC 9)** — без змін: `GET /api/subscriptions/id/:id` і `GET /api/subscriptions/all` для адміна з `users_list` — `middlewear/lockUserInResponse.js:38-40` + `utils/lockSensitiveData.js:81` маскують `user.phone`; очікувано: адмін із `subscriptions_update` отримує справжній `user.phone`; FE читає лише його, нормалізує в E.164 сам, `'locked'` читає як «нема».
3. **Атомарне збереження (AC 20, UX 4)** — без змін: бажано приймати `warm_transfer` у `PATCH /api/subscriptions/:id` (`modules/autobuy/autobuy.controller.js:719, 857, 1324`), щоб запис проходив цілком або не проходив; FE з r2 шле WT першим, тож відмова WT нічого не записує.
4. **Підтвердити, FE на це спирається:** `PATCH /subscriptions/:id/warm-transfer` при `enabled: false` зберігає переданий `phone` (E.164) і чистить його при `phone: null` (`warm_transfer.program.js:36-41`); FE завжди шле `phone`.
5. ~~`public` у create~~ — знято: FE більше не створює нових слагів налаштувань; ціна `warm_transfer_total_price` уже є в БД з `public: true`.
6. **Підтвердити (копі для покупця без годин):** що робить продаж, коли в покупця нема запису AutoConnect prefs (`getByUserId` → `null`) — дзвонить за якимось дефолтом чи пропускає (`WARM_TRANSFER_SKIP_REASON.calling_window_unavailable` у FE-моделі натякає на пропуск). FE показує «Calling hours: not set yet — set your AutoConnect hours in Profile → AutoConnect.»; якщо BE дзвонить за дефолтом — назвати його, і FE покаже саме його замість «not set yet».

### Amendments
_01.11.2026 — поправка r2+ (гейт ship: години = AutoConnect покупця, погоджено із Сергієм (Sergey Maystrenko)); перекриває названі кроки._
_«= origin/main» / «повертаються до origin/main» для файлу, якого на origin/main нема (гілкові файли warm transfer), означає стан коміту `fc828844e` — останнього перед комітом вікна `44f577242`: `git -C <worktree> show fc828844e:<path>`._

Джерело рішень: гейт 01.11.2026 — вікно дзвінків = години AutoConnect покупця (погоджено із Сергієм (Sergey Maystrenko)); глобального налаштування нема; адмін бачить справжні години покупця лише після нового BE-маршруту, доти рядок схований. Премісу «BE дзвонить за годинами AutoConnect покупця в його таймзоні» я локально не передоказую: у `/home/ilya/WebstormProjects/ispeedtolead/istl-monorepo/apps` немає жодного `warm-transfer*` файлу (Glob порожній; план § Decisions: локальний HEAD ≠ origin/dev) — беру її як факт панелі BE-контракту і QA (ISTL-7896 `ticket.md:360`).

- **Scope · AC22** — рядок `- AC22 «Адмін задає глобальне вікно дзвінків» → this round: …` замінити на `- AC22 «Адмін задає глобальне вікно дзвінків» → not FE: закрито продуктовим рішенням 01.11 (погоджено із Сергієм (Sergey Maystrenko)) — вікно дзвінків = години AutoConnect покупця, як BE уже робить; глобального налаштування нема, FE-частина r2 прибрана` · scenarios: «Збереження вікна дзвінків», «Нове вікно видно в діалозі й на картці без reload», «Вікно читається як пара годин або null», «Новий слаг стає публічним одразу після створення», «Панель з полем Price і вікном дзвінків», «Межі вікна дзвінків» — усі зняті.
- **Scope · AC23** — рядок замінити на `- AC23 «Години дзвінків видно; покупець не міняє їх у блоці» → this round: покупець на /auto-match бачить СВОЇ години AutoConnect (один GET /api/v2/user/auto-connect-preferences за сторінку, лише з увімкненою WT-програмою) видимим рядком одразу під «Warm transfers: on» і тим самим фактом у ⓘ, з підказкою «Change them in Profile → AutoConnect.»; без збережених годин (null — user-auto-connect-preference.controller.ts:22-37) або при збої — «Calling hours: not set yet — set your AutoConnect hours in Profile → AutoConnect.», жодного вигаданого 8–21; у блоці жодного контролу крім ⓘ; адмін-діалог і картка для адміна — рядка годин і ⓘ-факту НЕМА, доки BE не віддає години власника (### BE needs № 1); жодного запиту на /auto-connect-preferences від адміна` · scenarios: «Власні години AutoConnect на картці покупця», «Один запит годин за сторінку; адмін на списку без рядка годин», «Годин власника в адмін-діалозі нема, доки BE не віддає їх», «Рядок годин дзвінків», «Рядок годин на картці», «Запит годин лише покупцю з WT-програмою».
- **Scope · Files to modify** — зняти зі списку всі файли `/settings` (повертаються до origin/main, нижче) і `settings.service.ts`; додати `src/app/pages/auto-match-list/auto-match-list.component.spec.ts` (новий describe) · scenarios: none — інвентар.
- **Scope · Out of scope** — додати: «сторінка Profile → AutoConnect не змінюється — вона і є місце, де покупець задає свої години; маршрут BE для годин власника в адмін-діалозі — пізніша поправка після BE» · scenarios: none.
- **Foundation 1 (модель)** — overrides: `WARM_TRANSFER_SETTING_SLUGS = ['warm_transfer_total_price'] as const` (як origin/main); прибрати `ICallingWindow`; повернути `export type TCallingHoursAudience = 'self' | 'owner'`; додати `export type TCallingHoursView = { kind: 'hidden' } | { kind: 'shown'; audience: TCallingHoursAudience; hours: ICallingHours | null }` і `export const CALLING_HOURS_HIDDEN: TCallingHoursView = { kind: 'hidden' }` (дискримінована спілка замість трьох булевих входів r1 — `rules/code-typescript.md`); `ICallingHours` (`warm-transfer.model.ts:141`) — єдина форма годин для покупця й адміна · scenarios: «Рядок годин дзвінків», «Рядок годин на картці», «Годин власника в адмін-діалозі нема, доки BE не віддає їх».
- **Foundation 2 (утиліти)** — overrides: видалити `callingWindowFromSettings`, `callingWindowLine`, `TSettingEntry`, `readWindowHour` (`warm-transfer.utils.ts:262-287`); повернути `export function callingHoursLine(hours: ICallingHours | null, whose: TCallingHoursAudience): string` через наявні `hourLabel` (`:145`), `daysLabel` (`:175`), `timezoneLabel` (`:197`): з годинами — `callingHoursTemplate`; без — `callingHoursNotSet[whose]` (не 8–21); `buyerHoursLabel` (`:254`) без змін · scenarios: «Рядок годин дзвінків».
- **Foundation 3 (копі)** — overrides: у `warm-transfer.copy.ts` прибрати `callingWindowTemplate` / `callingWindowNotSet` / `callingWindowHint`; повернути `callingHoursTemplate: "Calling hours: {range} {tz}, {days} ({whose} AutoConnect hours); the seller's state rules also apply. {where}"`, `callingHoursWhose: { self: 'your', owner: "the buyer's" }`, `callingHoursWhere: { self: 'Change them in Profile → AutoConnect.', owner: '' }`; замість `callingHoursDefault` — `callingHoursNotSet: { self: 'Calling hours: not set yet — set your AutoConnect hours in Profile → AutoConnect.', owner: 'Calling hours: not set yet — the buyer has no AutoConnect hours.' }`. Підказка «Change them in Profile → AutoConnect.» ЛИШАЄТЬСЯ: години тепер за продуктом і є годинами AutoConnect покупця, блок лишається read-only (контролу в ньому нема — AC 23 «no control» тримається на блоці), а без підказки покупець бачить «your AutoConnect hours» і не знає, де вони задаються; r1-код зняв її лише тому, що тоді вікно мало бути глобальним · scenarios: «Рядок годин дзвінків», «Власні години AutoConnect на картці покупця».
- **Foundation 4 (читання налаштування)** — ЗНЯТИ: `settings.service.ts` без `warmTransferCallingWindow` і без імпорту з `warm-transfer.utils` (як origin/main); `warm-transfer.service.ts` `IWarmTransferSettingsView = { totalPrice }`, `settingsView()` → `{ totalPrice }`; `warm-transfer.service.spec.ts` повертається до `{ warmTransferTotalPrice: () => 250 }` і `toEqual({ totalPrice: 250 })` (файл = origin/main) · scenarios: none — файл більше не змінюється.
- **Foundation 5 (popover)** — overrides: `warm-transfer-terms-popover.component.ts` вхід `callingHours = input<TCallingHoursView>(CALLING_HOURS_HIDDEN)` замість `callingWindow`; `facts` — факт `clock` з `testId: 'warm-transfer-calling-hours'` лише при `kind === 'shown'` (`callingHoursLine(view.hours, view.audience)`), інакше факт відсутній (фільтр `text !== null`, як у r1); порядок і `warm-transfer-recorded` останнім без змін · scenarios: «Ціна й умови видно до збереження, решта за іконкою», «Рядок годин на картці», «Попередження про запис дзвінків у панелі умов».
- **AC22 · крок 9 (settings.store)** — ЗНЯТО: `settings.store.ts` без контролів `warm_transfer_calling_start_hour` / `_end_hour` і без `callingWindow(...)` у `validators` (файл = origin/main); `warm-transfer.validators.ts` — видалити `callingWindow` і `isFilled`, лишити розширений `usPhoneWhenEnabled` (AC 20) · scenarios: «Межі вікна дзвінків» — знята.
- **AC22 · крок 10 (панель)** — ЗНЯТО: `warm-transfer-settings.component.{ts,html,scss,spec.ts}` повертаються до origin/main (вхід `serverError: string | null`, лише поле Price, спек «Панель лише з полем Price»); `fpm-settings.component.ts:48` → `warmTransferError = input<string | null>(null)`, `.html:184` → `[serverError]="warmTransferError()"`; `settings.component.html:31` → `[warmTransferError]="serverErrors()['warm_transfer_total_price'] ?? null"` · scenarios: «Панель з полем Price і вікном дзвінків», «Відмова BE під полем Price» (r2-версія) — зняті; живий спек лишається дослівно.
- **AC22 · крок 11 (запис)** — ЗНЯТО: `settings.component.ts:449-454` (фільтр `add` без значення) і `:483-496` (`create → switchMap → update { public: true }`) повертаються до `create(createData)` без другого запиту; імпорти `of`, `switchMap` прибрати; `PUBLIC_WARM_TRANSFER_SLUGS` (`:71`) лишається з одним слагом ціни, як було; `settings.component.spec.ts` (новий у r2) — видалити · scenarios: «Новий слаг стає публічним одразу після створення», «Нове вікно видно в діалозі й на картці без reload» — зняті.
- **AC23 · крок 12 (адмін-форма)** — overrides: `warm-transfer-program-fields.component.ts:59` вхід `callingHours = input<TCallingHoursView>(CALLING_HOURS_HIDDEN)` замість `callingWindow`; `callingHoursLine = computed(() => view.kind === 'shown' ? callingHoursLine(view.hours, view.audience) : null)`; `.html:70-76` рядок `data-testid="warm-transfer-calling-window"` рендериться лише `@if (callingHoursLine(); as line)`; `.html:9-14` → `[callingHours]="callingHours()"`. `subscription2-admin.component.ts` — `protected readonly ownerCallingHours = computed<TCallingHoursView>(() => CALLING_HOURS_HIDDEN)` з коментарем WHY (BE ще не віддає години власника адміну) — єдина точка, яку пізніша поправка замінить на `toSignal` запиту; `.html:203` → `[callingHours]="ownerCallingHours()"`. Жодного сервісного методу під невідомий URL: рекомендую НЕ прошивати контракт зараз — маршруту в monorepo нема (єдиний контролер `user-auto-connect-preferences` читає лише `@UserId()`), e2e-здогадка `**/auto-connect/admin/warm-transfer/user/*/calling-hours` (`warm-transfer-admin.spec.ts:138`) — вигадка r1; метод під вигаданий URL при мержі був би мертвим кодом або 404. Готовність FE = вхід `TCallingHoursView` + копі `owner` + один computed; пізніша поправка = метод сервісу + `toSignal` у `subscription2-admin` + мок у e2e · scenarios: «Годин власника в адмін-діалозі нема, доки BE не віддає їх», «Ціна й умови видно до збереження, решта за іконкою».
- **AC23 · крок 13 (список покупця)** — overrides: повернути в `auto-match-list.component.ts` r1-код, який r2 зняв (`r2-diff.patch:1183-1209`): `inject(AutoConnectPreferencesService)`, `hasWarmTransferProgram`, `callingHours = toSignal(toObservable(computed(() => hasWarmTransferProgram() && !isAdmin())).pipe(switchMap(fetch ? get().pipe(catchError(() => of(null))) : of(null))), { initialValue: null })`; новий `callingHoursView = computed<TCallingHoursView>(() => isAdmin() ? CALLING_HOURS_HIDDEN : { kind: 'shown', audience: 'self', hours: callingHours() })`; `.html:32` → `[warmTransferCallingHours]="callingHoursView()"`; зняти `callingWindow` computed. Адмін на списку бачить картки багатьох покупців — N запитів годин власників без BE-маршруту неможливі, тому для адміна `hidden` (те саме, що живий спек «без рядка годин») · scenarios: «Запит годин лише покупцю з WT-програмою», «Один запит годин за сторінку; адмін на списку без рядка годин».
- **AC23 · крок 14 (картка і блок)** — overrides: `automatch-program-card.component.ts:56` вхід `warmTransferCallingHours = input<TCallingHoursView>(CALLING_HOURS_HIDDEN)`; `.html:410-414` → `[callingHours]="warmTransferCallingHours()"`; `warm-transfer-read-only-block.component.ts` вхід `callingHours = input<TCallingHoursView>(CALLING_HOURS_HIDDEN)`, `callingHoursLine = computed(() => … | null)`; `.html:12-14` рядок `data-testid="warm-transfer-calling-window"` (testId лишаю — Page Object `automatch-admin-program.page.ts:51` на нього спирається) лише `@if (callingHoursLine(); as line)`, той самий `__line` одразу після `__head` (sibling parity L-077 як у r2); popover через `[callingHours]` · scenarios: «Рядок годин на картці», «Власні години AutoConnect на картці покупця», «Блок у коробці картки, як сусідні ряди».
- **e2e · крок 15** — overrides: `warm-transfer.fixtures.ts:7-11` — `WARM_TRANSFER_SLUGS` лише `totalPrice`; `CALLING_HOURS_FIXTURE` лишається (покупець); `warm-transfer-settings.page.ts` — зняти `callingStartHourInput` / `callingEndHourInput` / `callingEndHourError` / `typeHour` / `navigateWithinApp` (їх читав лише UPDATE-17); `mockSettings` — без `public`-перемикання POST→PATCH, як до r2; `UI-AUTOMATCH-UPDATE-17` — видалити цілком (перевіряв зняту панель; id не перевикористовувати); `UI-AUTOMATCH-UPDATE-19` — переписати за сценаріями нижче (★ AC23); `UPDATE-18` без змін; правки `READ-03` / `UPDATE-08` за `### e2e to check`; Subsystem Map `Documentation/subsystems/ui-auto-match.md:47-51` (згадки вікна) узгодити в тому ж коміті · scenarios: «Власні години AutoConnect на картці покупця», «Один запит годин за сторінку; адмін на списку без рядка годин», «Годин власника в адмін-діалозі нема, доки BE не віддає їх».
- **Decisions** — зняти пункти про два слаги, POST+PATCH, «not set yet» замість дефолту 8–21 для вікна, очищення PATCH null, `callingWindowOrder` на `end`, «рядок вікна видимий у блоці…», `callingWindowFromSettings` чиста функція. Додати: (а) «Години = AutoConnect покупця — продуктове рішення 01.11, погоджено із Сергієм (Sergey Maystrenko); `TCallingHoursView` замість трьох входів r1 (`callingHours` / `hoursAudience` / `showCallingHours`) — одна спілка, стан `hidden` явний, адмін-гілка готова до BE-маршруту без мертвого коду»; (б) «Підказка «Change them in Profile → AutoConnect.» лишається (крок 3)»; (в) «Без збережених годин — «not set yet …», не 8–21: BE-дефолт не доведений (`### BE needs` № 6), а `WARM_TRANSFER_SKIP_REASON` має `calling_window_unavailable` (`warm-transfer.copy.ts:117-118`) — натяк, що без годин BE радше пропускає, ніж дзвонить 8–21»; (г) «Адмін-діалог: рядок схований до BE, без прошитого URL (крок 12)» · scenarios: none — рішення.
- **Risks** — зняти ризики про порожній запис слага, два запити на перший запис; лишити «`AutoConnectPreferencesService` має інших споживачів» (повертається на `/auto-match`; `autoconnect-banner`, `autoconnect-work-hours-form`, `profile/autoconnect` без змін); додати: «e2e-мок `**/api/v2/user/auto-connect-preferences` (`warm-transfer-admin.spec.ts:149`) не перекриє майбутній адмін-маршрут `…/user/admin/auto-connect-preferences/:userId` — інший шлях, колізії нема» · scenarios: none.
- **Open question [x] 31.10** — застаріла: замінити на «[x] (гейт 01.11, погоджено із Сергієм (Sergey Maystrenko)) глобальне вікно зняте; мерж у dev чекає BE-маршрут годин власника (`### BE needs` № 1)» · scenarios: none.
- **Measurement** — без змін (`n/a`): на `/auto-match` повертається один GET лише покупцю з WT-програмою, як було на r1 · scenarios: none.

- **Foundation 3 · AC23 (гейт рев'ю 01.11 — підказка)** — overrides крок 3 / Foundation 3: підказка й «not set yet»-хвіст для `self` — «My Profile → AutoConnect» (як `autoconnect-work-hours-dialog.component.html:33`) і лише коли GrowthBook `auto-connect` увімкнений (`GrowthBookService.autoConnect()`; без нього `/profile/autoconnect` редиректить на `/profile/account` — `auto-connect-access.guard.ts`); без прапорця: рядок годин без підказки, «Calling hours: not set yet.» без хвоста; `owner` без змін · scenarios: «Рядок годин дзвінків», «Власні години AutoConnect на картці покупця», «Рядок годин на картці», «Блок увімкненої програми на картці»
### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7895/scenarios.md

### Open questions (block implementation until answered)
- [x] (гейт 01.11, погоджено із Сергієм (Sergey Maystrenko)) глобальне вікно зняте; мерж у dev чекає BE-маршрут годин власника (`### BE needs` № 1)
- [ ] (до гейта /dev-push — текст Jira/FE-IMPACT, код не блокує) Чи писати в коментарі Jira до ISTL-7896 (і у FE-IMPACT), що D5 Ivan 26.10 («Buyers can't narrow it in v1», `ticket.md:162`) і AC 23 «buyers have no control to change it» (`:176`) тепер читаються як «у блоці контролу нема; години дзвінків = години AutoConnect покупця, які він задає в Profile → AutoConnect (підказка в блоці веде туди)» — рішення 01.11, погоджено із Сергієм (Sergey Maystrenko)? Рекомендую: так, одним рядком, щоб QA не повернув тікет за підказкою «Change them in Profile → AutoConnect» утретє (ISTL-7896 `:374` називає її суперечністю з AC 23). Приклад: покупець із годинами 9–18 ET бачить «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours)… Change them in Profile → AutoConnect.», міняє їх у профілі на 10–17 — і дзвінки, і рядок на картці йдуть за новими годинами. Альтернатива: прибрати підказку — покупець бачить «your AutoConnect hours» і не знає, де їх задати; AC 23 формально «чистіший», але це приховування, а не контроль.

## Brief

Орієнтація: `work/ISTL-7895/research.md` — `digest` (що людина затвердила на Research) · `user-context` (чинні рішення, у т. ч. доробка QA FAIL з ISTL-7896). Дочірній тікет: `.claude/work/ISTL-7896/{ticket.md,research.md,attachments/INDEX.md}`.

Правила, що зв'язують: `rules/flow-tdd-bdd.md` · `rules/code-angular-conventions.md` · `rules/code-component-patterns.md` · `rules/code-scss-bem.md` · `rules/code-forms-data.md` · `rules/code-signal-store.md` · `rules/code-async-signals.md` · `rules/code-typescript.md` · `rules/code-naming-structure.md` · `rules/code-accessibility.md` · `rules/code-domain-knowledge.md` · `rules/flow-e2e-repo.md` · `rules/flow-verify-design.md`

### Index
Index was origin/main (no warm-transfer code); reseeded the worktree to `.claude/work/ISTL-7895/project.db` and used that. Rows below are confirmed in the worktree.

**Services / utils / model**
- `src/app/core/services/warm-transfer/warm-transfer.service.ts:22` — `WarmTransferService`, injects HttpClient, SettingsService. Used by AutoMatchListComponent, OrderEditComponent, Subscription2AdminComponent, WarmTransferAdminDetails/ResolveDialog/ResultComponent.
- `src/app/core/services/warm-transfer/warm-transfer.service.ts:30` — GET `/auto-connect/admin/warm-transfer/order/${orderId}` (v2).
- `src/app/core/services/warm-transfer/warm-transfer.service.ts:34` — POST `.../resolve`.
- `src/app/core/services/warm-transfer/warm-transfer.service.ts:42` — `programWarmTransfer()` normalises the program's warm_transfer.
- `src/app/core/services/warm-transfer/warm-transfer.service.ts:57` — `settingsView()` returns `{ totalPrice }` from SettingsService.
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts:202` — `callingHoursLine(hours, whose)`; builds the calling-hours copy from `callingHoursTemplate` / `callingHoursWhere`.
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts:274` — `buyerHoursLabel()`.
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts:49` — `callingHoursTemplate` / `callingHoursDefault`.
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts:57` — `callingHoursWhere.self` = "Change them in Profile → AutoConnect." (the hint the research says to drop).
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts:117-118` — skip-reason labels `outside_calling_window`, `calling_window_unavailable`.
- `src/app/core/services/warm-transfer/warm-transfer.validators.ts` — `usPhoneWhenEnabled`.
- `src/app/core/interfaces/warm-transfer.model.ts` — `WARM_TRANSFER_SETTING_SLUGS`, `ICallingHours`, `TCallingHoursAudience`, skip-reason and outcome types.
- `src/app/core/services/v2/auto-connect/auto-connect.service.ts:21` — `warm_transfer_phone: string | null` on the AutoConnect model.
- `src/app/core/services/settings.service.ts` — `warmTransferTotalPrice()` (read via the service above).

**Admin: program form (AC 20, AC 9, phone)**
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts:33` — `WarmTransferProgramFieldsComponent`, selector `app-warm-transfer-program-fields`; used by Subscription2AdminComponent (template) and Subscription2AdminModule.
- same file `:59-60` — form controls `enabled`, `phone`.
- same file `:89-96` — prefill from stored values (`phone: stored.phone ?? ''`).
- same file `:116-119` — `payload()`: phone is sent only when enabled and a valid US E.164 (the AC 20 "phone when off" issue).
- same file `:146-162` — `onEnabledChange` / `syncPhoneAvailability` (phone enable/disable, profile phone prefill).
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts:52` — `callingHours` input.
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.html:12` — passes `[callingHours]`.
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:58-64` — injects WarmTransferService; `warmTransfer` and `warmTransferSettings` computeds.
- same file `:275-293` — two-request save: main program save, then `saveWarmTransfer` (the AC 20 non-atomic path).
- same file `:319-331` — `saveWarmTransfer()`; error mapping on `warm_transfer_*` types.
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.html:200-202` — renders the warm-transfer fields with `[value]` and `[totalPrice]`.

**Admin: global settings (AC 22/23, calling window)**
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.ts:10` — `WarmTransferSettingsComponent`, selector `app-warm-transfer-settings`, injects SettingsStore; only has the total-price control (its spec says "no providers or calling-hours controls").
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.html:7` — `warm_transfer_total_price` input.
- `src/app/pages/admin/settings/fpm-settings/fpm-settings.component.ts:48` — `warmTransferError` input.
- `src/app/pages/admin/settings/fpm-settings/fpm-settings.component.html:184` — renders `<app-warm-transfer-settings>`.
- `src/app/pages/admin/settings/settings.store.ts` and `settings.component.ts/.html` — settings store/page (grep hit, not opened).
- `src/app/pages/admin/providers/provider/provider-warm-transfer/provider-warm-transfer.component.ts:6` — `ProviderWarmTransferComponent`, selector `app-provider-warm-transfer`, slide toggle; used by ProviderComponent.
- `src/app/pages/admin/providers/provider/provider.component.ts` / `.html` — host of the provider toggle.
- `src/app/pages/admin/settings/orders-settings/autoconnect-settings/autoconnect-settings.component.ts` — AutoConnect admin settings (existing per-state hours, not warm-transfer specific).

**Buyer: AutoMatch list / read-only block**
- `src/app/pages/auto-match-list/components/automatch-program-card/warm-transfer-read-only-block/warm-transfer-read-only-block.component.ts` — `WarmTransferReadOnlyBlockComponent` (buyer read-only block; `.html` / `.scss` alongside).
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts` — `AutomatchProgramCardComponent`; used by AutoMatchListComponent (imports + template).
- `src/app/pages/auto-match-list/components/automatch-admin-settings-dialog/automatch-admin-settings-dialog.component.ts` — `AutomatchAdminSettingsDialogComponent` (grep hit on warm transfer).
- `src/app/pages/auto-match-list/auto-match-list.component.ts` / `.html` / `auto-match-list.store.ts` — list page and store (warm-transfer references).
- `src/app/core/components/main/main.routes.ts:382` — route `/auto-match` → AutoMatchListComponent.
- `src/app/core/guards/auto-match-list.guard.ts` — `autoMatchListGuard`.
- `src/app/shared/components/warm-transfer-terms-popover/warm-transfer-terms-popover.component.ts` — `WarmTransferTermsPopoverComponent`; used by WarmTransferProgramFieldsComponent.

**Buyer / order: AutoConnect profile and order views**
- `src/app/pages/profile/pages/autoconnect/autoconnect.component.ts` / `.html` — buyer AutoConnect hours page (the "Profile → AutoConnect" target; grep hit on warm transfer in the html).
- `src/app/core/services/v2/user/auto-connect-preferences.service.ts` — AutoConnectPreferencesService (buyer hours source; warm-transfer grep hit).
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts` / `.html` — OrderEditComponent (injects WarmTransferService).
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.ts` — `WarmTransferResultComponent`.
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-admin-details.component.ts` — `WarmTransferAdminDetailsComponent`.
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-resolve-dialog/warm-transfer-resolve-dialog.component.ts` — `WarmTransferResolveDialogComponent`.
- `src/app/pages/my-leads/order-data/order-edit/autoconnect-banner/autoconnect-banner.component.ts` — AutoConnect banner on orders (warm-transfer grep hit).

**Styles (scss)**
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.scss`
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.scss`
- `src/app/pages/admin/providers/provider/provider-warm-transfer/provider-warm-transfer.component.scss`
- `src/app/pages/auto-match-list/components/automatch-program-card/warm-transfer-read-only-block/warm-transfer-read-only-block.component.scss`
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.scss`
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.scss`
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-admin-details.component.scss`

**Not in the FE tree**
- `lockUserInResponse.js` (AC 9 "locked" phone) is BE per the research; no FE hit checked.

### Тести поруч

#### Unit
## Unit-spec map for ISTL-7895 (read-only, worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7895`)

**`src/app/core/services/warm-transfer/warm-transfer.service.ts`** → spec `src/app/core/services/warm-transfer/warm-transfer.service.spec.ts`
- `:10` Scenario "Застарілий перемикач моків нічого не змінює": `SettingsService` faked as `{ warmTransferTotalPrice: () => 250 }` (`:17`); HttpClient real via `provideHttpClientTesting` (`:14-16`).
- `:25` given an order without warm_transfer → `orderWarmTransfer()` returns null.
- `:31` given the admin details call → one GET to `/api/v2/auto-connect/admin/warm-transfer/order/ord_1` (`:39`), response returned as-is, `http.verify()`.
- `:48` `settingsView()` → `{ totalPrice: 250 }`.
- Gap in this spec: no test for `resolve()` or `programWarmTransfer()`.

**`src/app/core/services/warm-transfer/warm-transfer.utils.ts`** → spec `warm-transfer.utils.spec.ts`
- `:45-99` price and calling-hours line: number slot read as number, 0 kept as 0 (`:62`); "off" line for 0 (`:80`); "not set" without price (`:84`); total shown (`:88`); no example for 0 (`:94`).
- `:100-124` `toE164` table; `:125-139` missing warm_transfer normalised to off block with no phone (`:129`); `:139` contract field returned as-is.
- `:152-171` funding label (`:153`, `:157`); 300 split into 120/180 (`:163`); null without price (`:167`).
- `:173-240` calling-hours line for own hours (`:184`: range, zone, days, Profile hint); unknown zone kept as IANA string (`:208`); 0–24 → "12:00 AM – 12:00 AM" (`:214`); admin reads buyer hours (`:222`); default sentence without hours (`:226`, `:234`).
- `:242-318` outcome labels (Calling now, Connected, Client didn't answer, fee states, skip-reason labels, unknown reason passthrough `:313`).
- `:319-406` analysis rows: 10 rows with Unknown for missing (`:326`); Yes/No/Unknown mapping (`:356-372`).
- `:408-514` attempts table: empty (`:422`), numbered 1..3 (`:428`), duration/end reason (`:441`), "In progress" (`:451`), events join (`:486-507`).
- `:515-556` buyer's own hours: "Any time" for UTC 24h (`:532-536`), null → "Unknown" (`:550`).
- `:557-593` magic-question rows: buyer gets 8 rows (`:568`), admin gets 10 (`:587`).
- No fakes: pure functions. Fixtures are inline and loose (comment `:23`).

**`src/app/core/services/warm-transfer/warm-transfer.validators.ts`** → spec `warm-transfer.validators.spec.ts`
- `:16` on + empty phone → invalid with `phoneRequired` (`:17`).
- `:25` on + non-US phone → error (`:25-39`); `:40` valid US number → valid.
- `:52` fixing the phone clears the error (`:53`); `:63` off + empty → valid (`:64`).

**`src/app/core/services/warm-transfer/warm-transfer.copy.ts`** (`:49`, `:57`, `:117-118`) → **none**. Copy is only exercised through the utils and component specs.

**`src/app/core/interfaces/warm-transfer.model.ts`** → **none** (types only).

**`src/app/core/services/settings.service.ts`** (`warmTransferTotalPrice()`) → spec `src/app/core/services/settings.service.spec.ts`
- No warm-transfer reference (grep confirmed). Sibling methods the ticket may touch: `:55-99` bonus figures from cache; `:101-149` lead-source lists; `:173-` publish window.

**`src/app/core/services/v2/auto-connect/auto-connect.service.ts`** (`:21`) → **none**.
**`src/app/core/services/v2/user/auto-connect-preferences.service.ts`** → **none**.

**Subscription2 program fields** `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.ts` → spec `warm-transfer-program-fields.component.spec.ts`
- `:60` Scenario validator: on + empty → invalid, `phoneRequired` (`:62`); phone in various shapes → E.164 in payload (`:73`, `:92`); off + empty → valid (`:102`); server-rejected phone stays visible on blur (`:113`).
- `:140-202` prefill: owner phone empty/non-US → no prefill (`:141`); any US format → prefilled (`:162`); stored active phone wins over owner phone (`:180`); typed number kept across off/on (`:190`); late owner-phone change does not touch stored number (`:205`).
- `:224-288` payload: on → `enabled, topup_only, phone` (`:226`); off → no phone key, typed number kept in field (`:240`); on + empty → no phone, invalid (`:256`); off/on refills stored phone (`:270`).
- `:289` blocked save shows phone mat-error after `revealErrors` (`:291`).
- Setup `:31-58`: real component via `render`, inputs `value/ownerPhone/totalPrice/callingHours` (`:33-38`); `CALLING_HOURS` fixture `:18-23`; `ICallingHours` import `:1`.

**`subscription2-admin.component.ts`** (`:58-64`, `:275-293`, `:319-331`) → spec `subscription2-admin.component.spec.ts`
- Grep found no warm-transfer reference. Existing describes cover Active zips and save refusal (`:118-265`), so the two-request save path (`:275-293`) is not pinned here.

**`subscription2-admin.component.html`** (`:200-202`) → no spec references it.

**`src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.ts`** → spec `warm-transfer-settings.component.spec.ts`
- `:31-55` only the total-price field renders (`:33`); no providers or calling-hours controls (`:40`); 0 explained as "off" (`:48`).
- `:57-94` validity for 0 (`:58`), 250 (`:68`), negative → `min` (`:77`), fractional → integer error (`:86`).
- `:96-110` empty → required message (`:97`); `:112-125` backend refusal shown under the field (`:113`), none without refusal (`:121`).
- Setup `:9-29`: `SettingsStore` faked as `{ form }` (`:20`) with a real `FormGroup`; `CustomValidators` from `@shared/validators/custom-validators` (`:3`).

**`fpm-settings.component.ts`** (`:48`) / **`fpm-settings.component.html`** (`:184`) → no warm-transfer spec. Existence of `fpm-settings.component.spec.ts` not checked.

**`src/app/pages/admin/settings/settings.store.ts`** → spec `settings.store.spec.ts`
- No warm-transfer reference. Relevant siblings: `:39-68` burnout window, `:69-170` expiration period, `:172-215` bonus validation.

**`src/app/pages/admin/providers/provider/provider-warm-transfer/provider-warm-transfer.component.ts`** (`:6`) → **none**. Sibling `provider-rev-share.component.spec.ts` has no warm reference.

**Buyer card** `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts` → spec `automatch-program-card.component.spec.ts`
- `:127-210` action-required / payment-error card states; `:212-374` GEO column.
- `:376-414` warm block: shown when enabled with phone and price line (`:378`); terms toggle is the only button (`:390`); shown to admin viewers (`:398`); hidden phone row when no phone (`:406`); price from input, not hard-coded (`:415`).
- `:423-456` top-up-only payment line (`:424`, `:437`); null price hides price line (`:450`).
- `:458-473` no block when disabled (`:459`) or no field (`:469`).
- `:475-530` terms popover: floating card (`:476`), recorded-calls notice last (`:491`), calling-hours line with default sentence (`:505`), Escape closes and refocuses (`:520`).
- Fakes: `UserStore` as `{ user: signal(null) }` (`:369`); `ICallingHours` type import (`:13`).

**`warm-transfer-read-only-block.component.ts`** (`src/app/pages/auto-match-list/components/automatch-program-card/warm-transfer-read-only-block/`) → **none**; its behavior is only pinned through the card spec above.

**`warm-transfer-terms-popover.component.ts`** (`src/app/shared/components/warm-transfer-terms-popover/`) → **none**.

**`auto-match-list.component.ts` / `.html` / `auto-match-list.store.ts`** → `auto-match-list.component.spec.ts` exists but has no warm reference (`:108-185`, filter-driven fetch). Store has no spec.

**`auto-match-list.guard.ts`** (`src/app/core/guards/`) → **none**.

**`automatch-admin-settings-dialog.component.ts`** → **none**.

**Order edit** `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts` → spec `order-edit.component.spec.ts`
- `:112-140` Resolve with refetched order keeps Rent/Callr/CSAT, refund reasons follow the new order; `:142-166` new status goes to the form control; `:168-182` PATCH thin order keeps records; `:184-191` takes only the new warm_transfer; `:197-215` resolved output emits the full order; `:216` refetch failure shows reload hint.
- Fakes: `WarmTransferService` as `{ orderWarmTransfer: ... }` (`:329-332`) and `OrdersService` / `OrderDataService` / `MatSnackBar` as object literals (`:346-349`). `RefundRequestService` uses a `Proxy` (`:284`). Test order objects are cast `as unknown as IOrder` (`:357`).

**`warm-transfer-result.component.ts`** → spec `warm-transfer-result.component.spec.ts`
- `:66-119` split and fee state: declined → lead price, returned fee, total (`:68`); connected → no held/returned suffix (`:79`); unknown outcome → fee held (`:90`); needs_review → Calling now (`:99`); buyer on skipped order → nothing (`:111`).
- `:121-171` admin sees fee sources, buyer does not (`:125`, `:138`, `:151`, `:162`).
- `:173-237` analysis rows: 10 rows with Unknown (`:180`, `:192`); Unknown/voicemail contact (`:204`); CSAT re-emit keeps rows (`:226`).
- `:238-275` Magic-question: buyer gets 8 rows (`:253`, `:262`); admin gets 10 (`:270`).
- Fake: `WarmTransferService` `useValue` object (`:44-45`).

**`warm-transfer-admin-details.component.ts`** → spec `warm-transfer-admin-details.component.spec.ts`
- `:49` Resolve as Connected → refetch replaces the open order (`:51`); admin switched order before refetch → keeps the new one (`:65`); dismiss without resolve → no refetch (`:76`).
- Fakes: `WarmTransferService` (`:23-24`), `MatDialog` as `afterClosed` stub (`:40`), `OrdersService.getById` (`:41`), `OrderDataService.openedOrder` (`:42`).

**`warm-transfer-resolve-dialog.component.ts`** → spec `warm-transfer-resolve-dialog.component.spec.ts`
- `:26-43` 500 → dialog stays open with message (`:28`); network error same (`:46`); 409 → closes as resolved (`:61`); Cancel disabled while submitting (`:73`).
- Fakes: `MAT_DIALOG_DATA` `{ orderId, attempts: [] }` (`:15`), `MatDialogRef` (`:16`), `WarmTransferService` `{ resolve }` (`:17`), `DialogService` `{ showError }` (`:18`).

**`autoconnect-banner` and `autoconnect-work-hours-dialog` / `autoconnect-info-dialog`** → **none**. `autoconnect-transcript-dialog.component.spec.ts` exists but has no warm reference.

**`src/app/pages/profile/pages/autoconnect/autoconnect.component.ts`** → **none**.

**Living specs citing the spec files** (`git -C /home/ilya/WebstormProjects/ispeedtolead grep`):
- `warm-transfer-settings.component.spec.ts`, `warm-transfer.utils.spec.ts`, `warm-transfer-program-fields.component.spec.ts`, `warm-transfer.validators.spec.ts`, `automatch-program-card.component.spec.ts`: `.claude/specs/automatch-warm-transfer/spec.md:37,81,110,165`.
- `warm-transfer-result.component.spec.ts`, `warm-transfer.service.spec.ts`, `warm-transfer.utils.spec.ts`, `autoconnect-transcript-dialog.component.spec.ts`, `order-edit.component.spec.ts`: `.claude/specs/mycrm-warm-transfer-result/spec.md:22,39,65,97`.
- `automatch-program-card.component.spec.ts`, `subscription2-admin.component.spec.ts`: also cited by `.claude/specs/automatch-pause-resume/spec.md:218,253,276` (not warm-specific).
- `settings.store.spec.ts`: `.claude/specs/admin-settings-balance-packages/spec.md:38,114,137`, `.claude/specs/game-mode-entry/spec.md:117`.
- `settings.service.spec.ts`: `.claude/specs/search-filters/spec.md:2309`.
- Not cited: `warm-transfer-admin-details`, `warm-transfer-resolve-dialog`, `warm-transfer-settings` (cited by automatch-warm-transfer only via the first line above), `auto-match-list.component.spec.ts`.

#### e2e
## E2E coverage for the ISTL-7895 warm-transfer FE surface

**Verdict: only one UI spec reaches this area, and it does not touch warm transfer.** No test reaches any warm-transfer component, selector, route, or label. The rows below are the nearest neighbours.

### Selectors and routes

| FE component / selector (ticket) | E2E locator | Test reaches it? |
|---|---|---|
| `app-warm-transfer-program-fields` | none | no test reaches it |
| `app-warm-transfer-settings` | none | no test reaches it |
| `app-provider-warm-transfer` | none | no test reaches it |
| `app-warm-transfer-read-only-block` | none | no test reaches it |
| `app-warm-transfer-terms-popover` | none | no test reaches it |
| `app-warm-transfer-result`, `-admin-details`, `-resolve-dialog` | none | no test reaches it |
| `app-autoconnect-banner` | none | no test reaches it |
| `app-automatch-program-card` (parent of read-only block) | `pages/auto-match/auto-match.page.ts:39` `listLocator.locator('app-automatch-program-card.automatch-program-card--active')` | yes, indirectly (see below) |
| `app-auto-match-list` (parent of the card) | `pages/auto-match/auto-match.page.ts:31` | yes, indirectly |
| route `/auto-match` → AutoMatchListComponent (`main.routes.ts:382`) | `pages/auto-match/auto-match.page.ts:50` `goto(${baseUrl}/auto-match)` | yes, indirectly |
| `app-subscription2-admin` / admin program form | none | no test reaches it |
| `app-fpm-settings` / admin settings page | none | no test reaches it |
| `app-provider` (provider page, toggle host) | none | no test reaches it |
| AutoConnect profile page, order-edit page | none | no test reaches it |

Visible labels: no spec or Page Object asserts any warm-transfer copy. Searching for `Warm`, `warm_transfer`, `calling window`, `outside_calling_window` across `pages/`, `utils/`, `tests/` returned no hits. `calling_hours`, `Profile → AutoConnect` also have no hits.

No `data-testid` / `data-test*` attribute is used in any Page Object under `pages/**` for these areas. `getByTestId` appears nowhere in `pages/` for them.

### UI specs reaching the neighbouring code

- `tests/ISTL/UI/Auto-Match/auto-match-smoke.spec.ts:16-17` — `UI-AUTOMATCH-FLOW-01 Auto-Match can be launched with a test card`, tags `@ui-smoke`, `@user`. Desktop Chrome only (`:9-14`).
  - User path: registers a fresh user via `playwrightApiClientHelper.registerUser` (`:27`), logs in (`:30`), opens `/auto-match` (`:31`), starts setup (`:32`), selects Texas and the first county (`:33`), continues through target area, lead parameters, price budget (`:34-36`), fills a Visa test card and clicks "Save and launch AutoMatch", confirms the launch dialog (`:37`).
  - Asserts: the active program card (`app-automatch-program-card.automatch-program-card--active`) or the `app-subscription2-view` is visible within 60 s (`:39-42`).
  - Does not exercise: program phone/enable toggles, calling-hours copy, warm-transfer block, admin settings, or order views.
  - Page Object: `pages/auto-match/auto-match.page.ts` (`:9-100`); `confirm-launch.dialog.ts:16` (`app-auto-match-subscription-confirm-launch-dialog`).

No spec exercises the AutoMatch admin program form (`Subscription2AdminComponent`) or the global settings page.

### Test-id vocabulary (`scripts/test-id-registry.json`)

- `:4-31` `domains` — `AUTOMATCH` at `:30` is the fitting domain. `SUBSCRIPTION` at `:23` is the adjacent one. No `WARM_TRANSFER`, `AUTOCONNECT`, `SETTINGS` or `PROVIDER` domain exists, so any new warm-transfer test id would be a vocabulary change.
- `:34-47` `groups` — `FLOW` (`:46`), `ACTION` (`:39`), `PAGE` (`:42`), `CREATE`/`READ`/`LIST`/`UPDATE`/`DELETE`, `SEARCH`/`FILTER`, `SEC`/`CONC`/`PERF`. The existing UI id is `UI-AUTOMATCH-FLOW-01`.
- Grammar at `:2`: `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.

### API client for arranging data

- `utils/clients/http/ispeedtolead/routes/api/subscriptions/subscriptions.ts:253-257` — `createSubscriptionPrice` → POST `/api/subscriptions/price` (AutoMatch program price/settings). Body type `CreateSubscriptionPriceBody` at `utils/clients/http/ispeedtolead/routes/api/subscriptions/requests.ts:208-249`.
  - Fields lacking for warm transfer: no `warm_transfer`, `warm_transfer_phone`, `warm_transfer_enabled`, or calling-hours field in `:208-249`. The phone/enable pair the ticket changes is not in the type.
- `subscriptions.ts:161-164` — `createSubscription` → POST `/api/subscriptions` (`CreateSubscriptionBody`, `requests.ts:43`). Not checked field by field.
- `subscriptions.ts:179-180` — `updateSubscription` → PATCH `/api/subscriptions/${id}` (`UpdateSubscriptionBody`, `requests.ts:76`). Not checked field by field.
- `subscriptions.ts:116,132,147` — `/api/subscriptions/all`, `/id/{id}`, `/user-list` (reads).
- `utils/clients/http/ispeedtolead/routes/api/settings/settings.ts:64` — GET `/api/settings/admin`; `:100` — PATCH `/api/settings/${settingId}` with `body: data.body`.
  - `UpdateAdminSettingBody` at `utils/clients/http/ispeedtolead/routes/api/settings/requests.ts:7-9` has only `value?: boolean | string`. It has no slug, so a `warm_transfer_total_price` update is not typed by name. Callers pass a settingId, and the slug is not in the body type.
- AutoConnect: no API client under `utils/clients/**` (no `autoconnect` / `auto-connect` file in `ls-files`). The AutoConnect model's `warm_transfer_phone` cannot be arranged through an existing client.
- Warm-transfer endpoints (`/auto-connect/admin/warm-transfer/order/{id}`, `.../resolve`): no client exists.

### Limits

- Scout reads only. `pages/` was grepped for warm-transfer selectors, not for every label on the AutoMatch wizard, so whether the wizard's program card shows warm-transfer copy is not confirmed.
- The `UI-AUTOMATCH-FLOW-01` spec was read; the `Subscription2` view it can land on (`app-subscription2-view`) was not traced into the FE.

### Уроки з повернень
- L-113 · system · automatch-* — Capability trap (AutoMatch buyer page): the buyer's program in the new design is the automatch-program-card on /auto-match; subscription2-view is the old design the user never sees, and new blocks never go there
