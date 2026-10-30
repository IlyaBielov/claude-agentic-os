# Capability: Automatch warm transfer
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: Warm transfer global settings
The admin settings page (`/settings`, FPM panel «Warm transfer») SHALL let an admin save the total warm-transfer price as the setting `warm_transfer_total_price` (a whole number ≥ 0, label «Price», the hint «Total the buyer pays for a lead with a live transfer… 0 turns warm transfer off for all programs.» under it), SHALL refuse Save with an empty field (the form-errors modal, no request), SHALL treat `0` as warm transfer off for all programs (the admin form and the buyer block read «Warm transfers are off for all programs (price 0).»), SHALL send `{ value, public: true }` on update so the buyer's public settings list carries it, SHALL show a backend 400 `message` under the field and the existing rejection modal, SHALL show the saved value after reload, and a price missing from the public list SHALL read as «not set» everywhere rather than a default; the provider side of eligibility SHALL be the per-provider «Warm transfer friendly» toggle, with no provider list in settings.

#### Scenario: Збереження ціни
- Given адмін на `/settings`, `GET /settings/admin` зі слагом `warm_transfer_total_price: '300'` (як після сіду) · When FPM → «Warm transfer», стирає поле і набирає посимвольно «2», «5», «0», Save · Then `PATCH /settings/<id>` з тілом `{ value: '250', public: true }`; після повторного `GET /settings/admin` поле показує 250; `[data-testid=warm-transfer-price-hint]` містить «Total the buyer pays for a lead with a live transfer.» і «0 turns warm transfer off for all programs.»

#### Scenario: Ціна видима покупцю через публічний список
- Given `GET /settings` (публічний) з `{ slug: 'warm_transfer_total_price', value: '300', public: true }` · When власник на `/auto-match` з WT-програмою · Then блок покупця показує «$300»; Given `GET /settings` без слага (непублічний) · Then блок без рядка ціни і без прикладу, адмін-форма «Total price: not set yet»

#### Scenario: Межі ціни
- Given та сама панель зі слагом `'300'` · When ціна −1 або 299.99 (посимвольно), Save · Then модалка називає «Warm Transfer Total Price», 0 запитів; When 1 · Then `PATCH` з `'1'`; When 0 · Then `PATCH` з `'0'` (`page.route` → 200), модалки нема

#### Scenario: Порожнє поле ціни не зберігається
- Given слаг `'300'` уже є · When адмін стирає поле і тисне Save · Then `mat-error` під полем «Enter a price; 0 turns warm transfer off for all programs», модалка `showFormErrors` називає «Warm Transfer Total Price», 0 запитів на `/settings`; When набирає «3», «0», «0», Save · Then `PATCH` з `'300'`

#### Scenario: Нуль вимикає warm transfer для всіх
- Given слаг `'300'`, `page.route` `PATCH /settings/<id>` → 200 і далі `GET /settings/admin`, `GET /settings` віддають `'0'` · When адмін набирає «0», Save, reload · Then поле показує 0, модалки нема; When адмін відкриває діалог WT-програми · Then замість «Warm-transfer total: …» рядок «Warm transfers are off for all programs (price 0).», прикладу нема; When власник на `/auto-match` з увімкненою WT-програмою · Then блок покупця є, рядок ціни — те саме речення off, прикладу нема

#### Scenario: Відмова BE під полем Price
- Given слаг є · When адмін набирає «5», «0», Save, `page.route` → 400 `{ message: 'Price must be above the highest lead price' }` · Then `mat-error` під «Price» з цим текстом (`[data-testid=warm-transfer-price-error]`, `role="alert"`) і модалка; When адмін змінює значення · Then `mat-error` зникає; When Save → 200 · Then `mat-error` нема; Given замість цього `page.route` → 400 `{ message: 'must be a number greater than 0' }` на `'0'` (BE до правки Oleksii) · Then те саме місце з цим message

#### Scenario: Налаштування читаються як число або null
- Given `settingsSignal` з `warm_transfer_total_price: '300'` · When `warmTransferTotalPrice()` · Then 300; Given `'0'` · Then `0`; Given слага нема, `'abc'` або `''` · Then `null`; Given `priceLine(0)` · Then «Warm transfers are off for all programs (price 0).»; `priceLine(null)` · Then «Total price: not set yet»; `exampleLine(0)` · Then `null`

#### Scenario: Панель лише з полем Price
- Given панель «Warm transfer» · When рендер · Then є `[data-testid=warm-transfer-total-price]`, `[data-testid=warm-transfer-price-hint]` і (при `serverError`) `[data-testid=warm-transfer-price-error]`; контролів `warm_transfer_start_hour` / `warm_transfer_end_hour` / `[data-testid=warm-transfer-providers]` нема; Given контрол порожній · Then `required`; `-1` → `min`; `2.5` → помилка цілого; `0` → valid

#### Scenario: Тогл провайдера Warm transfer friendly
- Given адмін на `/providers/<id>` з AutoMatch friendly on · When вмикає «Warm transfer friendly», Save · Then `PUT /providers/<id>` з `warm_transfer_enabled: true` (`page.route` → 200); після reload тогл on; Given AutoMatch friendly off · Then тогл схований, PUT шле `warm_transfer_enabled: false`; Given панель `/settings` → «Warm transfer» · Then `[data-testid=warm-transfer-providers]` нема

_Provenance:_ ISTL-7895 · `warm-transfer-settings.component.spec.ts` · unit · ISTL-7895 · `warm-transfer.utils.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-READ-03` · e2e · ISTL-7895 · `UI-AUTOMATCH-UPDATE-07` · e2e · ISTL-7895 · `UI-AUTOMATCH-UPDATE-08` · e2e · ISTL-7895 · `UI-AUTOMATCH-UPDATE-14` · e2e

### Requirement: Admin program form controls warm transfer
The admin program form (`app-subscription2-admin`, in the `/auto-match` card dialog and on `/auto-match/:id`) SHALL show an «Enable warm transfers» toggle with an ⓘ terms button beside it, a US phone field holding the number as E.164 with the person/SMS hint, a «Top-up only» checkbox, the always-visible price line and the two billing conditions, a read-only «Callr number» line («Releasing…» while `callr.releasing`), SHALL open the remaining terms in an in-flow panel on click and on Enter/Space with the general «Calling hours» sentence (the AutoConnect default for the buyer's time zone — no owner-hours request, the backend has no such endpoint) and, as the panel's last fact, the recording notice «Warm-transfer calls are recorded.», SHALL send `PATCH /subscriptions/:id/warm-transfer { enabled, phone?, topup_only }` after the program's own PATCH succeeds and only when the admin touched these fields, SHALL merge only `warm_transfer` from that response into the populated program, and the Coupon Club form SHALL carry none of it.

#### Scenario: Увімкнення з телефоном і Top-up only зберігається
- Given адмін на `/auto-match`, `GET /subscriptions/all` з програмою без `warm_transfer` і `user: { _id, phone: '(813) 555-0142', name }`, `GET /settings` з ціною 300 · When Settings на картці → тогл on, телефон «8135550142» посимвольно, blur, чекбокс Top-up only, Save · Then спершу `PATCH /subscriptions/<id>` без ключа `warm_transfer`, потім `PATCH /subscriptions/<id>/warm-transfer` з тілом `{ enabled: true, phone: '+18135550142', topup_only: true }`; `page.route` відповідає lean-програмою `{ …, user: '<id>', warm_transfer: { enabled: true, phone: '+18135550142', topup_only: true, callr: { number: '+13055550199', releasing: false } } }`; модалка «AutoMatch updated»; When діалог закрито і відкрито знову · Then тогл on, поле «+18135550142», чекбокс відмічений, рядок «Callr number: +13055550199», ім'я власника видно, картка в списку з власником (не «undefined»); When тогл off → on · Then prefill з програми, не з порожнього `user`

#### Scenario: Збережене видно після reload на сторінці програми
- Given адмін на `/auto-match/<id>`, `GET /subscriptions/id/<id>` з `warm_transfer: { enabled: true, phone: '+18135550142', topup_only: false, callr: { number: null, releasing: true } }` · When сторінка перезавантажена · Then тогл on, поле «+18135550142», чекбокс не відмічений, рядок Callr показує «Releasing…»

#### Scenario: Стару програму без дотику до WT збережено без другого запиту
- Given діалог програми без `warm_transfer` · When адмін змінює лише ціну і Save · Then один `PATCH /subscriptions/<id>` без `warm_transfer`, 0 запитів на `/warm-transfer`, тогл off

#### Scenario: Ціна й умови видно до збереження, решта за іконкою
- Given той самий діалог, ціна 300 · When тогл on · Then без скролу видно «Warm-transfer total: $300 per eligible lead. Includes the lead price.» і обидві billing-умови; `[data-testid=warm-transfer-terms]` відсутній, тригер `aria-expanded="false"`; When клік · Then панель показує explanation, рядок оплати, рядок `[data-testid=warm-transfer-calling-hours]`, budgets, receiving-phone note, останнім фактом `[data-testid=warm-transfer-recorded]` = «Warm-transfer calls are recorded.», «How pricing works» з трьома пунктами, другий — «…covers the lead price only; the fee is never part of a lead refund.», `[data-testid=warm-transfer-example]` = «Example: $300 total = $120 lead + $180 transfer fee; a failed transfer returns $180 to Top-Up.»; When Escape · Then панель зникла, фокус на тригері; When Tab + Enter, потім Space · Then відкривається/закривається; hover не відкриває; те саме на 1280 і 390

#### Scenario: Години власника в адмін-діалозі
- Given адмін відкрив діалог програми власника `user._id = U1` на `/auto-match` (page.route лічить запити на `**/api/v2/auto-connect/admin/warm-transfer/user/*/calling-hours` і `**/api/v2/user/auto-connect-preferences`) · When ⓘ · Then `[data-testid=warm-transfer-calling-hours]` = «Calling hours: 8:00 AM – 9:00 PM in the buyer's time zone (AutoConnect default); the seller's state rules also apply.», без хвоста «Change them in Profile → AutoConnect.»; 0 запитів на `/calling-hours`, 0 на `/user/auto-connect-preferences`; When Save WT-полів і повторне відкриття панелі · Then той самий рядок, запитів годин і далі 0; Given `/autobuy-coupon-club/<id>` · Then 0 запитів на обидва шляхи, `[data-testid=warm-transfer-calling-hours]` нема

#### Scenario: Ціна і приклад ідуть від налаштування
- Given `GET /settings` з `warm_transfer_total_price: '250'` · When діалог і картка покупця · Then «$250», приклад «$250 … $100 … $150», «$300» на сторінці нема; Given слага нема · Then «Total price: not set yet», прикладу і рядка ціни нема

#### Scenario: Копі оплати залежить від Top-up only
- Given діалог, чекбокс off, панель відкрита · Then «Warm transfers are paid from your Top-Up balance, then your card.»; When чекбокс on · Then «Warm transfers are paid only from your Top-Up balance.»; Given картка покупця `topup_only: false` / `true` · Then відповідно перше / друге речення

#### Scenario: Підказка біля телефону
- Given діалог · Then `[data-testid=warm-transfer-phone-hint]` = «The number should be answered by a person, not an AI answering bot, and be able to receive SMS.» (копі ISTL-7896:40 — plan gate 2026-10-29, до відповіді Сергія)

#### Scenario: Поля SMS-номера немає
- Given діалог (панель відкрита) і картка покупця · When рендер · Then жодного контролу чи рядка з «SMS number»; `[data-testid*=sms]` count 0

#### Scenario: Payload форми
- Given форма зі значенням `{ enabled: false, phone: '+12125550199', topup_only: false }` · When тогл on, телефон набрано посимвольно «3055550100» (по одній цифрі через input-події) · Then `payload()` = `{ enabled: true, topup_only: false, phone: '+13055550100' }`; When тогл off · Then `payload()` = `{ enabled: false, topup_only: false }` без ключа `phone`; Given `phone: null`, тогл on, поле порожнє · Then `payload()` без `phone` і форма invalid

#### Scenario: Нормалізація відсутнього поля
- Given `normalizeProgramWarmTransfer({})` · Then `{ enabled: false, phone: null, topup_only: false, callr: undefined }`; Given `{ warm_transfer: { enabled: true, phone: '+18135550142', topup_only: true, callr: { number: '+1305…', releasing: false } } }` · Then усі поля як є; Given `fundingLabel(false)` / `(true)` · Then два речення оплати; Given `priceExample(300)` · Then `{ lead: 120, fee: 180 }`; `priceExample(null)` · Then `null`

#### Scenario: Coupon Club форма без warm transfer
- Given адмін на `/autobuy-coupon-club/<id>` · When Save · Then PATCH через `subscriptionsCcService`, 0 запитів на `/warm-transfer`, модалка «Auto Coupon Club updated», жодного `[data-testid^=warm-transfer-]`

#### Scenario: Видалення під час звільнення номера
- Given адмін на `/auto-match`, програма з `warm_transfer.enabled: true` · When Delete на картці, confirm, `page.route` `DELETE` → 409 `{ type: 'warm_transfer_number_releasing', message: 'Callr number is being released. Warm transfer was switched off; retry the delete in a minute.' }` · Then модалка з цим message, програма лишається в списку, `GET /subscriptions/all` перечитано (відповідь з `enabled: false`) і картка без «Warm transfers: on»; When Delete знову → 200 · Then програми нема

_Provenance:_ ISTL-7895 · `warm-transfer-program-fields.component.spec.ts` · unit · ISTL-7895 · `warm-transfer.utils.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-READ-03` · e2e · ISTL-7895 · `UI-AUTOMATCH-UPDATE-08` · e2e · ISTL-7895 · `UI-AUTOMATCH-UPDATE-11` · e2e · ISTL-7895 · `UI-AUTOMATCH-UPDATE-13` · e2e

### Requirement: Warm transfer needs a valid US phone when enabled
The admin program form SHALL refuse Save while warm transfer is on and the phone is not a valid US number, showing the error next to the phone field and sending no request; a backend refusal of the warm-transfer PATCH (`{ type, message, field }`) SHALL show `message` under the field it names (`phone` → under the phone, `enabled` → under the toggle), keep the admin's values and hide the loader; off SHALL send no `phone` and keep the typed phone in the form so the next switch-on shows it.

#### Scenario: Порожній номер блокує збереження
- Given діалог, тогл on, поле порожнє · When Save · Then `mat-error` «Enter a valid US phone number» під полем, 0 PATCH, лоадер схований

#### Scenario: Помилка під час набору зникає на десятій цифрі
- Given діалог, тогл on · When «813555014» посимвольно · Then `mat-error` видима; When «2» · Then нема; When blur · Then «+18135550142»; When вставлено «+1 (813) 555-0142» · Then після blur «+18135550142», тіло `/warm-transfer` з `'+18135550142'`; When стерто все · Then `mat-error` знову

#### Scenario: Відмова BE під полем телефону
- Given діалог, тогл on, телефон «8135550142» посимвольно · When Save, `PATCH /subscriptions/<id>` → 200, `PATCH …/warm-transfer` → 400 `{ status: 400, message: 'This phone is already used by another warm-transfer program', type: 'warm_transfer_phone_duplicate', field: 'phone' }` · Then модалка з цим message, `mat-error` з тим самим текстом під телефоном, тогл on, поле «+18135550142», лоадер схований, діалог відкритий; When адмін змінює номер · Then server-помилка зникає; Given замість цього 400 `{ type: 'warm_transfer_phone_invalid', field: 'phone', message: 'Phone must be a US number in E.164' }` · Then те саме під телефоном з цим текстом; Given 409 `{ type: 'warm_transfer_in_progress', field: 'phone', message: 'A transfer is in progress; change the phone later' }` · Then те саме під телефоном

#### Scenario: Відмова BE під тоглом
- Given те саме · When `…/warm-transfer` → 502 `{ type: 'warm_transfer_callr_failed', field: 'enabled', message: 'Callr did not give a number' }` · Then `[data-testid=warm-transfer-enabled-error]` з message, `role="alert"`, тогл on як був; Given 409 `{ type: 'warm_transfer_number_releasing', field: 'enabled' }` · Then те саме місце з його message; Given 400 `{ type: 'warm_transfer_no_callr_number', field: 'enabled', message: 'No Callr number available' }` · Then те саме місце

#### Scenario: Вимкнення лишає телефон і підставляє його знову
- Given програма `warm_transfer: { enabled: true, phone: '+18135550142', topup_only: false }` · When тогл off, Save · Then `…/warm-transfer` з `{ enabled: false, topup_only: false }` без `phone`; `page.route` відповідає програмою з тим самим `phone` і `enabled: false`; When повторно відкрити, тогл on · Then поле «+18135550142» без введення

#### Scenario: Набраний номер переживає off→on у сесії
- Given діалог без `warm_transfer`, `user.phone: '(813) 555-0142'` · When тогл on, поле → «3055550100» посимвольно, off, on (без Save) · Then «+13055550100»; When стерто, off, on · Then «+18135550142»

#### Scenario: Валідатор форми
- Given форма · When `enabled: true, phone: ''` · Then invalid, `phone.errors.phoneRequired`; `'+44 20 7946 0958'` → invalid; `'(813) 555-0142'` → valid; `'813555014'` → invalid; `'8135550142'` → valid; `'18135550142'` → valid, payload `'+18135550142'`; `'28135550142'` → invalid; `'0135550142'` → invalid; When `enabled: false, phone: ''` · Then valid

#### Scenario: toE164 таблиця
- Given `toE164` · When `undefined`, `null`, `''`, `'5550142'`, `'813555014'`, `'181355501423'`, `'+44 20 7946 0958'` · Then `null`; When `'(813) 555-0142'`, `'8135550142'`, `'18135550142'`, `'+1 813 555 0142'` · Then `'+18135550142'`

_Provenance:_ ISTL-7895 · `warm-transfer-program-fields.component.spec.ts` · unit · ISTL-7895 · `warm-transfer.utils.spec.ts` · unit · ISTL-7895 · `warm-transfer.validators.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-UPDATE-09` · e2e

### Requirement: Receiving phone prefills once from the owner's profile
The admin program form SHALL, on the switch-on with an empty phone, fill the field with the program's stored `warm_transfer.phone`, else with the owner's `user.phone` normalised to E.164, else leave it empty; it SHALL never overwrite a filled phone and SHALL not re-read `user.phone` afterwards.

#### Scenario: Профільний телефон підставляється і редагується
- Given діалог без `warm_transfer`, `user.phone: '(813) 555-0142'` · When тогл on · Then поле «+18135550142»; When стерти і набрати посимвольно «3055550100», Save · Then тіло `/warm-transfer` з `'+13055550100'`

#### Scenario: Збережений номер важливіший за профільний
- Given `warm_transfer: { enabled: false, phone: '+12125550199' }`, `user.phone: '(813) 555-0142'` · When тогл on · Then «+12125550199»

#### Scenario: Порожній або не-US профіль не підставляється
- Given `user.phone: ''`, `'+44 20 7946 0958'` або без `phone` · When тогл on · Then поле порожнє, Save → помилка біля поля, 0 запитів

#### Scenario: Prefill-таблиця
- Given `ownerPhone` ∈ {`undefined`, `null`, `''`, `'5550142'`, `'555-0142'`, `'813555014'`, `'181355501423'`, `'+44 20 7946 0958'`, `'0135550142'`} · When тогл on · Then `phone === ''`; Given `ownerPhone` ∈ {`'+1-813-555-0142'`, `'18135550142'`, `'8135550142'`, `'+1 (813) 555-0142'`, `'(813) 555-0142'`} · Then `'+18135550142'`; Given збережений `'+12125550199'` і `ownerPhone: '(813) 555-0142'` · Then `'+12125550199'`; Given поле вже `'+13055550100'` · When off → on · Then `'+13055550100'`

#### Scenario: Пізня зміна профілю не чіпає збережений номер
- Given форма зі значенням `{ phone: '+12125550199' }`, `ownerPhone` змінився після рендеру · When жодних дій · Then поле «+12125550199», `payload()` без змін

_Provenance:_ ISTL-7895 · `warm-transfer-program-fields.component.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-UPDATE-10` · e2e

### Requirement: Buyer sees a read-only warm transfer block
The program card on the `/auto-match` list SHALL, when `warm_transfer.enabled`, show between its stats and footer a read-only block with «Warm transfers: on», the current price line (the off sentence when the price is 0), `warm_transfer.phone`, the payment line by `topup_only`, the two billing conditions and an ⓘ button opening the same terms panel as the admin form with a «Calling hours» line built from the viewer's own AutoConnect hours (one `GET /api/v2/user/auto-connect-preferences` per page, only when a warm-transfer program is enabled and the viewer is not an admin; the default sentence when not set or unavailable) and the recording notice «Warm-transfer calls are recorded.» as its last fact, with no other control; when off or absent it SHALL show nothing new; an admin viewing the list SHALL see the block without the hours line; `app-subscription2-view` SHALL never carry it; the buyer wizard SHALL carry no warm-transfer controls and a buyer's own save SHALL leave the block as the admin set it.

#### Scenario: Блок увімкненої програми на картці
- Given власник `ilya-wholesaler@`, `GET /subscriptions/user-list` з однією програмою, `GET /subscriptions/all` з `warm_transfer: { enabled: true, phone: '+18135550142', topup_only: true }` (без `callr` — не адмін), `GET /settings` з 300 · When `/auto-match` · Then у `#automatch-card-<id>` `[data-testid=warm-transfer-buyer-block]` показує «Warm transfers: on», рядок ціни, «Receiving phone: +18135550142», «Warm transfers are paid only from your Top-Up balance.», обидві умови; єдиний `button` — ⓘ; жодного рядка «Callr»; When клік ⓘ · Then панель з тим самим текстом, що в адмін-формі, плюс рядок годин (сценарій «Власні години на картці покупця»)

#### Scenario: Власні години на картці покупця
- Given власник на `/auto-match` з увімкненою WT-програмою, `page.route` `GET **/api/v2/user/auto-connect-preferences` → `{ timezone: 'America/New_York', work_hours_start: 9, work_hours_end: 18, work_days: [1,2,3,4,5], selected_phone: '+18135550142' }` · When ⓘ на картці · Then `[data-testid=warm-transfer-calling-hours]` = «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours); the seller's state rules also apply. Change them in Profile → AutoConnect.»; рівно один запит на `/auto-connect-preferences` за сторінку (дві WT-картки — все одно один); Given route → `null` (не налаштовано) або 500 · Then «Calling hours: 8:00 AM – 9:00 PM in your time zone (AutoConnect default); the seller's state rules also apply. Change them in Profile → AutoConnect.», консоль без uncaught

#### Scenario: Попередження про запис дзвінків у панелі умов
- Given власник на `/auto-match` з увімкненою WT-програмою · When ⓘ на картці · Then у `[data-testid=warm-transfer-terms]` останній факт `[data-testid=warm-transfer-recorded]` = «Warm-transfer calls are recorded.», з іконкою в тій самій рамці 26px, що й решта фактів; Given `ilya-admin@` відкрив діалог програми, тогл on · When ⓘ · Then той самий рядок на тому самому місці; Given `ilya-admin@` на списку `/auto-match` (без рядка годин) · When ⓘ на картці · Then рядок про запис є, рядка годин нема; Given `/autobuy-coupon-club/<id>` · Then `[data-testid=warm-transfer-recorded]` нема

#### Scenario: Години не запитуються без WT-програми і не показуються адміну на картці
- Given власник на `/auto-match`, усі програми без `warm_transfer` або з `enabled: false` · When сторінка завантажена · Then 0 запитів на `/auto-connect-preferences`; Given `ilya-admin@` на `/auto-match` з чужою WT-програмою · Then блок покупця є, `[data-testid=warm-transfer-calling-hours]` у попапі картки нема, 0 запитів на `/auto-connect-preferences`

#### Scenario: Рядок годин дзвінків
- Given `callingHoursLine({ timezone: 'America/New_York', work_hours_start: 9, work_hours_end: 18, work_days: [1,2,3,4,5] }, 'self')` · Then «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours); the seller's state rules also apply. Change them in Profile → AutoConnect.»; Given `work_days: [1,3,5]` · Then «Mon, Wed, Fri»; `[1,2,3,4,5,7]` · Then «Mon–Fri, Sun»; `[]` · Then «no days»; Given `timezone: 'America/Phoenix'` · Then «Mountain Time»; невідомий `'Europe/Kyiv'` · Then «Europe/Kyiv» як є; Given `work_hours_start: 0, work_hours_end: 24` · Then «12:00 AM – 12:00 AM»; Given `(null, 'owner')` · Then «Calling hours: 8:00 AM – 9:00 PM in the buyer's time zone (AutoConnect default); the seller's state rules also apply.» без хвоста про Profile; Given `(hours, 'owner')` · Then «(the buyer's AutoConnect hours)»

#### Scenario: Вимкнена або без поля, нічого
- Given `enabled: false` або без поля · Then блоку нема; Given власник на `/auto-match/<id>` з `enabled: true` · Then `app-subscription2-view` без `[data-testid=warm-transfer-buyer-block]`

#### Scenario: У wizard покупця немає WT-контролів
- Given власник натискає Edit · When кожен крок wizard · Then 0 `[data-testid^=warm-transfer-]`; autosave `PATCH /subscriptions/<id>` без `warm_transfer`, 0 запитів на `/warm-transfer`

#### Scenario: Збереження бюджету покупцем лишає блок
- Given власник у wizard програми з WT on · When змінює бюджет, autosave відповідає програмою з тим самим `warm_transfer`, повертається на `/auto-match` · Then картка показує «Warm transfers: on», «+18135550142», той самий рядок оплати

#### Scenario: Картка показує блок лише при enabled
- Given `AutomatchProgramCardComponent` з `program.warm_transfer: { enabled: true, phone: '+18135550142', topup_only: false }`, `warmTransferTotalPrice: 300` · When рендер · Then блок є і містить «+18135550142»; Given `enabled: false` або без поля · Then нема; Given `warmTransferTotalPrice: null` · Then блок є, рядка ціни нема; Given `phone: null` · Then рядка «Receiving phone» нема

#### Scenario: Блок у коробці картки, як сусідні ряди
- Given картка з блоком поруч із карткою без нього · When сторінка `/auto-match` відкрита на 1280 і 390 · Then ті самі padding/radius/фон, що `__admin-row`/`__warn-banner`; ⓘ по центру рядка статусу (L-077); footer без зсуву

_Provenance:_ ISTL-7895 · `automatch-program-card.component.spec.ts` · unit · ISTL-7895 · `warm-transfer.utils.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-READ-03` · e2e · ISTL-7895 · `UI-AUTOMATCH-UPDATE-08` · e2e · ISTL-7895 · verify · running app @ `/auto-match` × 1280 і 390
