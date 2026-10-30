# Capability: Mycrm warm transfer result
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: Warm transfer outcome badge on the order
The order details SHALL show a top-level «Warm transfer» tab (between Details and Battle Card) for every order carrying `warm_transfer` with `outcome !== 'skipped'` (an admin also for `skipped`), with one badge per `outcome` — «Calling now» (`null`, `needs_review`, unknown), «Connected», «Client didn't answer», «Seller not reached», «Seller declined», «Seller opted out», «Seller asked to call back», «Technical failure» — the same labels in the admin block, never labelling `buyer_missed` as connected; the badge SHALL reflect the order as last fetched (reopen, deep link, the messenger socket refetch) with no polling.

#### Scenario: Лейбли outcome
- Given `outcomeView` · When `null` · Then «Calling now», tone progress; `needs_review` · Then «Calling now»; `connected` · Then «Connected»; `buyer_missed` · Then «Client didn't answer»; кожен з 5 інших · Then свій лейбл; невідоме `'zzz'` · Then «Calling now»; Given `feeState` · When `null`/`needs_review` · Then `'held'`; `connected`/`buyer_missed` · Then `'kept'`; 5 інших · Then `'returned'`; `skipped` · Then `null`; Given `skipReasonLabel` · When кожне з 12 BE-значень (8 із be-fe-spec:33 + `outside_calling_window` + `calling_window_unavailable`, `agent_not_configured`, `autoconnect_live`, `warm_transfer.enums.js` SKIP_REASONS, BE `aa555e40d`) · Then лейбл (`program_not_ready` → «Program has no Callr number», `outside_calling_window` → «Outside calling hours»), невідоме → сире

#### Scenario: Скасований трансфер показано як Client didn't answer
- Given покупець на `/my-leads?open_order=<id>`, `GET /orders/id/<id>` з `price: 120, warm_transfer: { outcome: 'buyer_missed', total: 300, fee: 180, paid_from: { topup: 180, card: 0 }, call: {…}, settled_at }` · When відкрито вкладку «Warm transfer» · Then `[data-testid=warm-transfer-badge]` = «Client didn't answer», тексту «Connected» нема; When `outcome: 'connected'` · Then «Connected»; When `outcome: null` · Then «Calling now»

#### Scenario: Outcome оновлюється після повторного відкриття
- Given покупець відкрив замовлення з `outcome: null` (бейдж «Calling now», fee «(held)») · When `page.route` `GET /orders/id/<id>` тепер віддає `outcome: 'connected'`, а замовлення лишається відкритим 5 с · Then бейдж далі «Calling now», 0 нових `GET /orders/id` (polling нема); When закрити і відкрити знову (або deep link) · Then «Connected», fee без суфікса; When замість цього прийшло `messenger/new_message` з `phone` · Then `GET /orders/id` перечитано і бейдж «Connected»

#### Scenario: Бейдж в одній лінії з іконкою
- Given бейдж будь-якого outcome · When вкладка «Warm transfer» відкрита · Then іконка по центру тексту, висота однакова для всіх варіантів (L-077)

_Provenance:_ ISTL-7895 · `warm-transfer.utils.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-READ-04` · e2e · ISTL-7895 · verify · running app @ `/my-leads?open_order=<id>` × 3 outcome

### Requirement: Price split shows lead price and fee state
The «Warm transfer» tab SHALL show the lead price (`order.price`) and the warm-transfer fee with its state — «(held)» while `outcome` is null, no suffix when kept (`connected`, `buyer_missed`), «returned to Top-Up» when returned — and the total; the buyer SHALL see `needs_review` exactly like `outcome: null` — badge «Calling now» and the fee «(held)»; an admin (`orders_list`) SHALL additionally see the fee sources from `paid_from` («paid from Top-Up $100 · Credit card $80», zero sources omitted) in the fee row, while a buyer SHALL see no sources even though the order carries `paid_from`; both billing lists SHALL render the `warm_transfer_fee` / `warm_transfer_fee_returned` transactions under their enum labels, the return as a positive credit row.

#### Scenario: Розбиття і стан fee
- Given `price: 120`, `warm_transfer: { outcome: 'seller_declined', total: 300, fee: 180, paid_from: { topup: 180, card: 0 } }` · When відкрито · Then split «Lead price $120», «Warm-transfer fee $180 returned to Top-Up», «Total $300»; Given `connected` · Then «Warm-transfer fee $180» без суфікса; Given `outcome: null` · Then «Warm-transfer fee $180 (held)»; Given `needs_review` · Then бейдж «Calling now», «Lead price $120», «Warm-transfer fee $180 (held)», «Total $300»

#### Scenario: Адмін бачить джерела fee, покупець ні
- Given `ilya-admin@`, `outcome: 'buyer_missed', fee: 180, paid_from: { topup: 100, card: 80 }` · When вкладка · Then `[data-testid=warm-transfer-fee-sources]` = «paid from Top-Up $100 · Credit card $80»; Given `paid_from: { topup: 180, card: 0 }` · Then «paid from Top-Up $180»; Given `paid_from: { topup: 0, card: 0 }` (in progress) · Then рядка джерел нема; Given покупець `ilya-wholesaler@` на тому самому замовленні **з** `paid_from: { topup: 180, card: 0 }` · Then `[data-testid=warm-transfer-fee-sources]` відсутній

#### Scenario: Рядки в білінгу покупця
- Given `/profile/billing`, `GET /settings/enums` з `{ value: 'warm_transfer_fee', label: 'Warm transfer fee' }` і `{ value: 'warm_transfer_fee_returned', label: 'Warm transfer fee returned' }`, `GET /transactions/my` з рядками `{ destination: 'warm_transfer_fee', amount: -180 }` і `{ destination: 'warm_transfer_fee_returned', amount: 180, balance_type: 'card' }` · When список · Then обидва лейбли видно, другий «+$180.00» у класі кредитного рядка

#### Scenario: Рядки в адмінському списку транзакцій
- Given `ilya-admin@`, `GET /transactions/all` з тими самими рядками · When `/transactions` · Then обидва лейбли видно

_Provenance:_ ISTL-7895 · `warm-transfer-result.component.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-READ-04` · e2e · ISTL-7895 · `UI-AUTOMATCH-READ-06` · e2e

### Requirement: Call analysis is shown for every outcome
The «Warm transfer» tab SHALL show «What the call returned» from `order.warm_transfer.call` for every non-skipped warm transfer, without a separate request: the summary in full, then Who answered (`answered_name`), Address confirmed (`address_confirmed`: Yes / No), Seller reached (`seller_contact`: `live_seller` → Yes, `other_person` → «Someone else answered», `voicemail` → «Voicemail», `unknown` → «Unknown» — the agent's full set per Vladyslav Khoroshykh 2026-10-29; any other non-empty string as is), Seller declined, Opted out, Callback requested, Callback time (the seller's words, unparsed) — eight rows for the buyer; an admin (`orders_list`) SHALL additionally see the two Magic-question rows, Other buyers called in the last 30 days (Yes / No / Not asked) and What the seller said about other buyers, as rows nine and ten; the buyer SHALL never see those two even when the order carries their values; each missing or null value renders as «Unknown», never a hidden row.

#### Scenario: Рядки аналізу з Unknown
- Given `analysisRows({ summary: 'Seller wants to sell fast', analysis: { seller_contact: 'live_seller', seller_declined: false, callback_time_text: null, other_buyers_called_last_30_days: 'not_asked' } }, 'admin')` · Then 10 рядків у порядку: summary з текстом, «Who answered: Unknown», «Address confirmed: Unknown», «Seller reached: Yes», «Seller declined: No», «Opted out: Unknown», «Callback requested: Unknown», «Callback time: Unknown», «Other buyers called in the last 30 days: Not asked», «What the seller said about other buyers: Unknown»; Given `answered_name: 'Maria', address_confirmed: true` · Then «Who answered: Maria», «Address confirmed: Yes»; `address_confirmed: false` · Then «No»; `answered_name: ''` · Then «Unknown»; Given `seller_contact: 'other_person'` · Then «Someone else answered»; `'voicemail'` · Then «Voicemail»; `'unknown'` · Then «Unknown»; `'no_answer'` (агент такого не шле — Владислав 2026-10-29) · Then «no_answer» як є, не «No»; `null` · Then «Unknown»; Given `analysisRows(null, 'admin')` · Then усі 10 «Unknown»; `analysisRows(null, 'buyer')` · Then усі 8 «Unknown»; Given `other_buyers_called_last_30_days: 'yes'` (admin) · Then «Yes»; `callback_time_text: 'tomorrow after lunch'` · Then як є

#### Scenario: Magic question лише адміну
- Given `analysisRows({ summary: 'Seller wants to sell fast', analysis: { seller_contact: 'live_seller', other_buyers_called_last_30_days: 'yes', other_buyers_contact_response_detail: 'Two investors called last week' } }, 'buyer')` · Then рівно 8 рядків у тому ж порядку, що перші 8 адмінських, жодного з лейблом «Other buyers called in the last 30 days» або «What the seller said about other buyers», хоч значення є; Given той самий виклик з `'admin'` · Then 10 рядків, дев'ятий «Other buyers called in the last 30 days: Yes», десятий «What the seller said about other buyers: Two investors called last week»; Given `WarmTransferResultComponent` з `order.warm_transfer.call.analysis` із цими двома ключами і `admin: false` · When рендер · Then у `[data-testid=warm-transfer-analysis]` 8 `li`, тексту «Other buyers called» і «What the seller said» нема; Given `admin: true` · Then 10 `li`, обидва рядки з цими значеннями; Given покупець `ilya-wholesaler@` на `/my-leads?open_order=<id>`, `GET /orders/id/<id>` з `outcome: 'connected'` і тим самим `analysis` · When вкладка «Warm transfer» · Then 8 рядків аналізу, 0 входжень «Other buyers called» / «What the seller said»; Given `ilya-admin@` на тому самому замовленні · Then 10 рядків, «Other buyers called in the last 30 days: Yes», «What the seller said about other buyers: Two investors called last week»

#### Scenario: Блок є навіть без з'єднання
- Given `ilya-admin@`, `outcome: 'seller_not_reached', call: null` · When вкладка · Then `[data-testid=warm-transfer-analysis]` з 10 рядками «Unknown», 0 запитів на `/auto-connect/`; Given `connected`, summary на 600 символів, `answered_name: 'Maria'` · Then весь текст видимий без обрізання, «Who answered: Maria»; Given покупець `ilya-wholesaler@`, `outcome: 'seller_not_reached', call: null` · Then блок є, 8 рядків «Unknown», 0 запитів на `/auto-connect/`

#### Scenario: Skipped для покупця як звичайне замовлення
- Given `warm_transfer: { outcome: 'skipped', reason: 'program_not_ready', fee: 0, total: 300, paid_from: { topup: 0, card: 0 } }`, `GET /transactions/my` без fee-рядків · When покупець відкриває замовлення · Then вкладки «Warm transfer» нема, 0 `[data-testid^=warm-transfer-]`, 0 запитів на `/auto-connect/`; When `/profile/billing` · Then жодного «Warm transfer fee»

#### Scenario: Замовлення без warm transfer без змін
- Given замовлення без поля `warm_transfer` · When покупець і адмін відкривають · Then вкладки «Warm transfer» нема, жодного `[data-testid^=warm-transfer-]`, Details і Info без слів «Warm transfer»

#### Scenario: AutoConnect-банер не дублює WT-дзвінок
- Given WT-замовлення `outcome: 'connected'`, `page.route` ендпоінта банера AutoConnect віддає порожню відповідь (BE не повертає `kind: 'warm_transfer'` — ticket.md:591) · When покупець відкриває Details · Then банера AutoConnect нема, дзвінок видно лише у вкладці «Warm transfer»; Given звичайне AutoConnect-замовлення без `warm_transfer` з `last_attempt` · Then банер як сьогодні, вкладки «Warm transfer» нема, «Transcript» банера шле `GET /auto-connect/attempt/<id>/transcript`

#### Scenario: Застарілий перемикач моків у браузері нічого не змінює
- Given у `localStorage` лежить `istl.warm-transfer-mocks = '1'` (залишок попередніх збірок у браузері тестувальника) · When `orderWarmTransfer({ _id })` для замовлення без `warm_transfer`, `getAdminDetails(id)` і `settingsView()` · Then `null`; рівно один реальний `GET /api/v2/auto-connect/admin/warm-transfer/order/<id>` і його відповідь як є; `totalPrice` = `SettingsService.warmTransferTotalPrice()` — жодної фікстури з коду

_Provenance:_ ISTL-7895 · `warm-transfer-result.component.spec.ts` · unit · ISTL-7895 · `warm-transfer.service.spec.ts` · unit · ISTL-7895 · `warm-transfer.utils.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-READ-04` · e2e · ISTL-7895 · `UI-AUTOMATCH-READ-05` · e2e · ISTL-7895 · `UI-AUTOMATCH-READ-06` · e2e

### Requirement: Admin sees the warm transfer details on the order
The admin «Warm transfer» tab (`orders_list`) SHALL show from the order a summary row — Status (In progress / Needs review / Settled), Settled at, SMS (`sms_status` with `sms_reason`), Callr (`callr_number`), From (`from_number`), «Resolved by … at …» when present — and from `GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId` a table of attempts in the order the BE returns (0…3; #, Call ID, Dialed, Duration or «In progress» without `ended_at`, State, End reason = `fail_reason`, Events from `events[]` (`{ event, received_at }`, ms) as «HH:MM event» joined by commas or «—» when absent or empty (orders older than 90 days come empty), a «Buyer hours at the call» line from the details' `buyer_hours` (the buyer's AutoConnect hours at the time of the call — `0–24` + `UTC` reads «Any time», missing reads «Unknown»), Transcript opening the inline `transcription`, disabled when null), «No calls yet» for an empty list, a «Resolve» button only for `outcome: 'needs_review'`, a skipped order SHALL show only its `reason`, a 404 SHALL read «No warm transfer on this order», any other failure «Call details unavailable», and a buyer SHALL see none of it and trigger no details request.

#### Scenario: Деталі warm-transfer замовлення
- Given `ilya-admin@`, `warm_transfer: { outcome: 'connected', fee: 180, paid_from: { topup: 180, card: 0 }, settled_at, callr_number: '+13055550199', from_number: '+13055550100', sms_status: 'refused', sms_reason: 'STOP', call: {…} }`, `GET /api/v2/auto-connect/admin/warm-transfer/order/<id>` з `{ buyer_hours: { timezone: 'America/Chicago', work_hours_start: 8, work_hours_end: 20, work_days: [1,2,3,4,5,6] }, attempts: [{ _id: 'att_1', state: 'success', retell_call_id: 'call_1', dialed_at, transferred_at, ended_at, fail_reason: null, transcription: 'Agent: Hi…', events: [{ event: 'transfer_started', received_at: <dialed_at + 20000> }] }] }` · When вкладка · Then `[data-testid=warm-transfer-admin]` показує «Status Settled», settled_at, «SMS refused (STOP)», «Callr +13055550199», «From +13055550100», `[data-testid=warm-transfer-admin-buyer-hours]` = «Buyer hours at the call 8:00 AM – 8:00 PM Central Time, Mon–Sat», рядок спроби #1 з `call_1`, тривалістю, «success», End reason «—», Events «<HH:MM> transfer_started»; кнопки Resolve нема; When «Transcript» · Then діалог з текстом «Agent: Hi…», 0 запитів на `/auto-connect/attempt/`

#### Scenario: Таблиця спроб: нуль, три, триває, без транскрипту
- Given `attempts: []` (`outcome: null`, щойно продано) · Then «No calls yet», рядків 0, «Status In progress»; Given 3 спроби oldest first (`fail_reason: 'no_answer'`, `'no_answer'`, `null` — остання `state: 'success'`), у всіх `events: []` (замовлення старше 90 днів) · Then рядки #1, #2, #3 у цьому порядку, перші два з «no_answer», третій «—», колонка Events у всіх «—»; Given одна спроба з `ended_at: null` · Then Duration «In progress», кнопка Transcript disabled; Given спроба з `transcription: null` · Then кнопка Transcript disabled; Given `attemptRows` (unit) з тими самими входами · Then `n` 1..3, `duration`, `endReason`, `events: '—'` без ключа і з `[]`, `'<HH:MM> transfer_started'` з однією подією `{ event: 'transfer_started', received_at }`, дві події через «, », `callId: 'Unknown'` для `retell_call_id: null`

#### Scenario: Години покупця на момент дзвінка
- Given admin GET → `buyer_hours: { timezone: 'UTC', work_hours_start: 0, work_hours_end: 24, work_days: [1,2,3,4,5,6,7] }` · When вкладка · Then `[data-testid=warm-transfer-admin-buyer-hours]` = «Buyer hours at the call Any time»; Given `buyer_hours: null` або без ключа · Then «Buyer hours at the call Unknown»; Given → 500 або 404 · Then рядка `[data-testid=warm-transfer-admin-buyer-hours]` нема (лише текст помилки); Given `buyerHoursLabel` (unit) · When `{ 'America/New_York', 9, 18, [1,2,3,4,5] }` · Then «9:00 AM – 6:00 PM Eastern Time, Mon–Fri»; `{ 'UTC', 0, 24, [1..7] }` · Then «Any time»; `{ 'UTC', 0, 24, [1,2,3] }` · Then «Any time» (дні не впливають); `{ 'America/Chicago', 0, 24, [1..7] }` · Then «12:00 AM – 12:00 AM Central Time, Mon–Sun»; `null` / `undefined` · Then «Unknown»

#### Scenario: Адмін бачить той самий лейбл outcome
- Given `outcome: 'buyer_missed'` · When вкладка · Then бейдж «Client didn't answer», не «buyer_missed» і не «Connected»

#### Scenario: needs_review показує стан
- Given `outcome: 'needs_review'` · When вкладка · Then «Status Needs review», бейдж «Calling now», fee-рядок з «(held)» в адмінському блоці, кнопка `[data-testid=warm-transfer-resolve]` є; Given `outcome: null` або `connected` · Then кнопки нема

#### Scenario: Skipped для адміна лише причина
- Given `outcome: 'skipped', reason: 'program_not_ready'` · When вкладка · Then «Warm transfer skipped: Program has no Callr number», 0 запитів на `/auto-connect/admin/`, бейджа/split нема; Given `reason: 'outside_calling_window'` · Then «Warm transfer skipped: Outside calling hours»

#### Scenario: Ендпоінт деталей недоступний або 404
- Given admin GET → 500 · Then дані з замовлення і «Call details unavailable», консоль без uncaught; Given → 404 · Then «No warm transfer on this order»

#### Scenario: Покупець не бачить адмінських деталей
- Given `ilya-wholesaler@` на connected-замовленні · When вкладка · Then `[data-testid=warm-transfer-admin]` відсутній, 0 запитів на `/auto-connect/admin/`

#### Scenario: Діалог транскрипту приймає обидві форми входу
- Given `AutoconnectTranscriptDialogComponent` з `data: { transcription: 'Agent: Hi…' }` · When ініціалізація · Then текст показано, `getTranscript` не викликано; Given `data: { attemptId: 'att_1' }` · Then `getTranscript('att_1')` викликано один раз і текст з відповіді показано; Given `{ transcription: null }` · Then стан «порожньо» без запиту

_Provenance:_ ISTL-7895 · `autoconnect-transcript-dialog.component.spec.ts` · unit · ISTL-7895 · `order-edit.component.spec.ts` · unit · ISTL-7895 · `warm-transfer.utils.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-READ-04` · e2e · ISTL-7895 · `UI-AUTOMATCH-READ-05` · e2e · ISTL-7895 · `UI-AUTOMATCH-READ-06` · e2e

### Requirement: Admin resolves a needs_review order
The admin «Warm transfer» tab SHALL, for `outcome: 'needs_review'`, open a «Resolve» dialog showing the call details and a radio list of the 7 final outcomes each with its fee effect (kept / returned to Top-Up), SHALL require a second confirmation for `seller_opt_out` («blacklists the seller's phone, marks the lead sold out, refunds the lead price»), SHALL send `POST /api/v2/auto-connect/admin/warm-transfer/order/:orderId/resolve { outcome }`, on 204 or 409 refetch the order (409 without a toast), on 400 show the form error, on 404 a toast; and the admin dashboard's Income «Today» and «Yesterday» cards SHALL carry a «Warm-transfer fees: $N» line from `GET /api/orders/warm-transfer-earnings` with the same period filters as the card's earnings.

#### Scenario: Resolve як Connected
- Given `ilya-admin@`, `outcome: 'needs_review'` · When «Resolve» → «Connected» (підпис «fee kept») → Resolve · Then `POST …/resolve { outcome: 'connected' }`; `page.route` → 204, `GET /orders/id/<id>` перечитано з `outcome: 'connected'`, бейдж «Connected», кнопки Resolve нема

#### Scenario: Seller opted out потребує підтвердження
- Given той самий діалог · When «Seller opted out» → Resolve · Then другий крок з текстом про blacklist / sold out / refund, 0 POST; When Confirm · Then POST з `'seller_opt_out'`

#### Scenario: Помилки resolve
- Given POST → 400 `{ message }` · Then помилка у діалозі, діалог відкритий; → 404 · Then toast, діалог закритий; → 409 · Then замовлення перечитано, toast нема

#### Scenario: Fees у картках Income дашборду
- Given `ilya-admin@`, `page.route` `GET **/api/orders/warm-transfer-earnings*` → `540` для `date_start` сьогодні і `120` для вчорашнього діапазону · When дашборд відкрито · Then у картці Income «Today» рядок «Warm-transfer fees: $540.00» після «Credit cards: $…», у «Yesterday» — «$120.00»; обидва запити з `removed=false`, `status=completed` і тими самими `date_start`/`date_end`, що `/orders/earnings` тієї ж картки; → 500 · Then рядок у стані помилки віджета, решта дашборду як була

_Provenance:_ ISTL-7895 · `UI-AUTOMATCH-UPDATE-12` · e2e
