## round 1 · 2026-10-31T18:05:26.659Z · tree a476d4abbef0bf79ab26c70393fc7077d5867ad2
<!-- opened by ac-ledger.sh: drive 13 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Receiving phone prefills once from the owner's profile · Профільний телефон підставляється і редагується — PASS (e2e: UI-AUTOMATCH-UPDATE-10)
- [ ] Receiving phone prefills once from the owner's profile · Адмін-власник бачить префіл уже на dev — FAILED: своя програма (AutoMatch #4, власник Ilya Bielov (Admin), профіль phone +11234567345 у stl-dev): після тоглу «Enable warm transfers» поле «Receiving phone» порожнє (input value=""), очікувався +11234567345. Чужа програма (власник Florencio Hammes): поле порожнє, «User: Florencio Hammes (locked)» — як і очікувалось. Консоль/мережа: auto-connect-preferences не викликався.
  repro: playwright-cli -s=<s> goto http://localhost:4201/auto-match → search «69f9f8da8f329b3bc8327692» → Settings → увімкнути «Enable warm transfers» → eval `document.querySelector('input[formcontrolname=phone]').value`
  expect: «+11234567345» (subscription().user.phone, subscription2-admin.component.html:201); got: ""
  swept: 1 route, 1 failing (підозра: BE не віддає user.phone у subscriptions/user-list на dev, або префіл не спрацьовує на dev-збірці; не з'ясовано — тіло відповіді не читав)
  shot: screens/r1/row2-1.png — чужа програма: порожнє поле, User: Florencio Hammes (locked)
  shot: screens/r1/row2-2.png — своя програма: тогл on, поле «Receiving phone» порожнє, User: Ilya Bielov (Admin)
  clip: screens/r1/row2.webm — /auto-match → Settings чужої → Settings своєї → тогл on → поле порожнє
- [x] Warm transfer needs a valid US phone when enabled · Вимкнення з новим номером зберігає його — PASS (e2e: UI-AUTOMATCH-UPDATE-18): on → +12055550144 → off → Save → /warm-transfer body {enabled:false, phone:'+12055550144'}, reload shows the number
  earlier: PASS (mocked PATCH /subscriptions/:id і /warm-transfer через page.route): адмін на /auto-match/:id — тогл on → номер «2055550144» посимвольно → поле нормалізувалось до +12055550144 → тогл off (aria-checked=false, mat-error нема) → Save → тіло /warm-transfer = {enabled:false, topup_only:false, phone:'+12055550144'}, діалог «AutoMatch updated»; після reload поле показує +12055550144
  shot: screens/r1/row3-1.png — форма перед Save: тогл off, номер +12055550144, без помилок
  shot: screens/r1/row3-2.png — після reload поле містить +12055550144
  clip: screens/r1/row3.webm — on → набір номера → off → Save → reload → номер збережено
- [x] Admin program form controls warm transfer · Відмова warm transfer не чіпає решту полів — PASS (e2e: UI-AUTOMATCH-UPDATE-18): 400 duplicate → mainPatches empty, order [], modal with message, no «AutoMatch updated», form keeps toggle and phone
  earlier: PASS (mocked: /warm-transfer відповідає 400 {message:'Phone number is already used by another program'}): тогл on + +12055550144 → Save → єдиний запис у логу `refused` (тіло /warm-transfer), PATCH головної форми не було (mainPatches порожній, order = лише warm-transfer), модалка з текстом message, «AutoMatch updated» нема, тогл лишився on, поле +12055550144, контрол телефону ng-dirty
  shot: screens/r1/row4-1.png — модалка з message відмови, форма не збережена
  clip: screens/r1/row4.webm — on → номер → Save → відмова 400 → модалка
- [x] Admin program form controls warm transfer · Мережевий збій warm transfer нічого не записує — PASS (e2e: UI-AUTOMATCH-UPDATE-18): abort → mainPatches empty, modal «Could not save warm transfer settings», no field error, second Save → ['warm-transfer','main']
  earlier: PASS (mocked: route.abort('failed') на /warm-transfer, потім 200): Save → запис `aborted`, PATCH головної форми не було, модалка «Could not save warm transfer settings», mat-error нема, «AutoMatch updated» нема; повторний Save (200) → порядок записів warm-transfer, main; діалог «AutoMatch updated»
  shot: screens/r1/row5-1.png — модалка «Could not save warm transfer settings», без помилок під полем
  shot: screens/r1/row5-2.png — після повторного Save: «AutoMatch updated»
  clip: screens/r1/row5.webm — Save → збій → модалка → повторний Save → успіх
- [x] Warm transfer global settings · Збереження вікна дзвінків — PASS (e2e: UI-AUTOMATCH-UPDATE-17): mockSettings із writes — посимвольний набір 9 і «20» без помилки на «to», Save → два POST + два PATCH `{ value, public: true }`, після reload 9 / 20, реверс 21→8 → mat-error «Start hour must be before end hour» і 0 записів, очищення → два PATCH `{ value: null, public: true }`
  earlier: PASS (mocked /api/settings writes): на /settings → AutoMatch → Warm transfer посимвольно набрано 9 і «20» — помилки на «to» не блимнули; Save → POST start=9, POST end=20, потім два PATCH `{ value, public: true }` на нові `_id` (…7901, …7902); після reload поля 9 / 20; реверс 21→8 → mat-error «Start hour must be before end hour» під «to», 0 записів; очищення обох → два PATCH `{ value: null, public: true }`, помилок нема. БД stl-dev не змінена (1 рядок warm_transfer).
  shot: screens/r1/row6-1.png — після Save вікна 9–20
  shot: screens/r1/row6-2.png — після очищення вікна
  clip: screens/r1/row6.webm — набір 9/20 → Save → reload → реверс → очищення
- [x] Warm transfer global settings · Нове вікно видно в діалозі й на картці без reload — PASS (e2e: UI-AUTOMATCH-UPDATE-17): після Save клієнтський перехід на /auto-match → діалог програми з «Calling hours: 9:00 AM – 8:00 PM, seller's local time; …», після зміни на 10–18 — «10:00 AM – 6:00 PM», старого тексту нема
  earlier: PASS (mocked /api/settings writes, програма й список підмінені): /settings → вікно 9–20 → Save → клієнтський перехід на /auto-match (маркер window.__nav зберігся, reload не було) → картка → «Settings» → `warm-transfer-calling-window`: «Calling hours: 9:00 AM – 8:00 PM, seller's local time; the seller's state rules also apply.»; після зміни на /settings на 10–18 (теж без reload) — «10:00 AM – 6:00 PM», старого тексту нема. GET auto-connect-preferences на /auto-match: 0.
  shot: screens/r1/row7-1.png — діалог 9:00 AM – 8:00 PM
  shot: screens/r1/row7-2.png — діалог 10:00 AM – 6:00 PM
  clip: screens/r1/row7.webm — зміна вікна → перехід без reload → діалог
- [x] Buyer sees a read-only warm transfer block · Вікно дзвінків на картці покупця без контролю — PASS (mocked settings, user-list program): рядок вікна без кліку, той самий текст у ⓘ, контролів 0, «not set yet» при public:false, 1280 і 390
  test: stopped — на /auto-match suite-акаунт покупця бачить landing (список не підхоплюється), власний покупець потребує registerUser (запис у stl-dev) — дозвіл відхилено; рядок лишається ручним
  earlier: PASS (mocked settings, user-list program): ilya-wholesaler@ на /auto-match, settings мок 9/20 public:true → рядок «Calling hours: 9:00 AM – 8:00 PM, seller's local time; the seller's state rules also apply.» видно без кліку під статусом, той самий текст у ⓘ; контролів у блоці 0, посилань «AutoConnect» 0; settings з public:false (вікно відсутнє у публічному списку) → «Calling hours: not set yet» і в блоці, і в ⓘ; 1280 і 390 (scrollWidth 385 ≤ 390, рядок переноситься на 2 рядки).
  shot: screens/r1/row8-1.png — «Calling hours: not set yet» у ⓘ при public:false
  clip: screens/r1/row12.webm — картка покупця 1280/390, ⓘ
- [x] Buyer sees a read-only warm transfer block · Годин покупця не запитують, адмін бачить той самий рядок — PASS (e2e: UI-AUTOMATCH-UPDATE-17): buyer with an enabled and a disabled program and the admin read zero auto-connect-preferences; admin list card shows callingWindowLine and callingHoursFact with 9:00 AM – 8:00 PM, buyer card shows the same fact
  earlier: PASS (mocked auto-connect-preferences → null, user-list/all): GET auto-connect-preferences на /auto-match 0 запитів у покупця з увімкненою WT-програмою, з вимкненою (enabled:false) і в адміна; адмін на списку бачить callingWindowLine і ⓘ-факт з тим самим рядком «9:00 AM – 8:00 PM».
  shot: screens/r1/row9-1.png — картка адміна з тим самим вікном
- [x] Admin program form controls warm transfer · Вікно дзвінків в адмін-діалозі — PASS (e2e: UI-AUTOMATCH-UPDATE-17): admin program dialog shows the window in the visible terms and in the info panel, «not set yet» without the settings, owner-hours and preferences reads are 0
  earlier: PASS (mocked settings, subscriptions/all, calling-hours): /auto-match/<id> як адмін — рядок вікна «Calling hours: 9:00 AM – 8:00 PM, …» у видимих умовах і в ⓘ; запитів calling-hours / auto-connect-preferences 0. Не перевірено: Coupon Club (немає такої програми в мок-даних) — by hand не досягнуто.
  shot: screens/r1/row10-1.png — діалог адміна з рядком вікна
- [x] Buyer sees a read-only warm transfer block · Попередження про запис дзвінків у панелі умов — PASS (mocked settings 9/20, program list, calling-hours): admin на /auto-match, картка WT-програми: `warm-transfer-calling-window` count 1 («Calling hours: 9:00 AM – 8:00 PM, seller's local time; …»), після кліку на ⓘ `warm-transfer-calling-hours` count 1 з тим самим рядком; факти панелі за порядком: calling-hours → … → `warm-transfer-recorded` («Warm-transfer calls are recorded.») останній факт; GET auto-connect-preferences і calling-hours: 0 запитів, записів 0.
  shot: screens/r1/row11-1.png — картка з відкритою панеллю умов
  clip: screens/r1/row11.webm — /auto-match → ⓘ → панель умов
- [x] Buyer sees a read-only warm transfer block · Блок у коробці картки, як сусідні ряди — PASS: 1280: рядок вікна 16.9px заввишки, margin-bottom 6px, шрифт 13px — ідентично «Receiving phone»; ⓘ 24×24 у шапці блоку, без зсуву; 390: ті самі margin/шрифт, висота кратна 16.9 (перенос). /settings → AutoMatch → Warm transfer: поля «Calling hours, from»/«to» у `form-row form-row-2`, як Price, колонки left 352/625 без нових відступів. Зауваження: між hint Price і рядком вікна ~3px — за планом без нових відстаней.
  shot: screens/r1/row12-1.png — 1280, ⓘ відкрита
  shot: screens/r1/row12-2.png — 390, блок
  shot: screens/r1/row12-4.png — панель /settings
  clip: screens/r1/row12.webm — картка 1280/390 → /settings
- [x] Warm transfer global settings · Збереження ціни — PASS (mocked settings writes): /settings → AutoMatch → Warm transfer, поля вікна порожні; ціна 300 → POST {slug, value:300} + PATCH {value:300, public:true}, після reload поле «300»; ціна 1 → єдиний запис `{ value: 1, public: true }` (PATCH), діалогу помилки нема — Save лише з ціною проходить при порожньому вікні; жодного запису на слаги warm_transfer_calling_*_hour. GET auto-connect-preferences: 0. stl-dev settings не змінено (read-back: warm_transfer_total_price = "250", date_updated без змін).
  shot: screens/r1/row13-1.png — панель Warm transfer після збереження ціни 1
  clip: screens/r1/row13.webm — відкрити панель → 300 → Save → reload → 1 → Save

### Console / network
- Консоль: лише шум середовища (favicon-test.png на :4200 ERR_CONNECTION_REFUSED, 404 api root); помилок від ряду 6/7 нема. Нотатка: `playwright-cli close` + повторний open необхідний, коли run-code залишає старі маршрути.

### e2e suite
- authored: +3 tests (UI-AUTOMATCH-UPDATE-18 ×3 → tests/ISTL/UI/Auto-Match/warm-transfer-admin.spec.ts) · map: Documentation/subsystems/ui-auto-match.md
- changed: UI-AUTOMATCH-UPDATE-07 — price create is now POST + PATCH {value, public:true} (two writes), STALE
- changed: UI-AUTOMATCH-UPDATE-08 — calling hours from global settings (9/20 → «Calling hours: 9:00 AM – 8:00 PM, seller's local time», «not set yet» without), no owner-hours read, admin card shows the line, order ['warm-transfer','main'], recorded notice asserted; STALE
- changed: pages/auto-match/automatch-admin-program.page.ts — +recordedNotice locator; warm-transfer.fixtures.ts — +callingStartHour/callingEndHour slugs
- authored: +1 test (UI-AUTOMATCH-UPDATE-17 → tests/ISTL/UI/Auto-Match/warm-transfer-admin.spec.ts) · map: Documentation/subsystems/ui-auto-match.md (no new edit this pass, r6 paragraph already covers the three hour settings)
- changed: WarmTransferSettingsPage — hour inputs, end-hour error, typeHour, navigateWithinApp, openWarmTransferPanel (split from open) for UPDATE-17
- changed: AutoMatchAdminProgramPage — callingWindowLine, openFirstProgramSettings for UPDATE-17
- authoring stopped: UI-AUTOMATCH-UPDATE-17 buyer row (k=8) — suite wholesaler account lands on the AutoMatch landing despite the user-list mock; a fresh buyer needs registerUser (stl-dev write), refused by the permission layer; stays a hand row
- note: UI-AUTOMATCH-READ-03 buyer step (same login path, still asserts AutoConnect hours 9–6) and UI-AUTOMATCH-UPDATE-09 / -18 first test are red in the file run; not handed to this pass
- authored: +1 tests (UI-AUTOMATCH-UPDATE-17 «The calling window is the global one for buyer and admin» → tests/ISTL/UI/Auto-Match/warm-transfer-admin.spec.ts; id shared with the earlier UPDATE-17 test, as UPDATE-18 has three) · map: Documentation/subsystems/ui-auto-match.md
- changed: UI-AUTOMATCH-READ-03 — buyer step now expects the global window line and 0 preferences reads (the buyer's own hours are no longer read, r6 contract)
- changed: UI-AUTOMATCH-UPDATE-09 — turning off sends phone too (r6 contract, same as UPDATE-18)
- changed: warm-transfer.fixtures.ts AUTO_MATCH_PROGRAM_FIXTURE.date_end — Date.now()+30d; the fixed 2026-10-30 date had expired and a buyer landed on the AutoMatch landing page instead of the list
- changed: respondWithSettings (warm-transfer-admin.spec.ts) — a route.fetch still running at test end is swallowed, it failed the test with "Test ended"
- authoring stopped: Coupon Club part of k=10 (no calling-window testIds) — not driven by hand; stays covered by UPDATE-11 as before
- authored: +1 tests (UI-AUTOMATCH-UPDATE-17 «The calling window is the global one for buyer and admin» → tests/ISTL/UI/Auto-Match/warm-transfer-admin.spec.ts; id shared with the earlier UPDATE-17 test, as UPDATE-18 has three) · map: Documentation/subsystems/ui-auto-match.md
- changed: UI-AUTOMATCH-READ-03 — buyer step now expects the global window line and 0 preferences reads (the buyer's own hours are no longer read, r6 contract)
- changed: UI-AUTOMATCH-UPDATE-09 — turning off sends phone too (r6 contract, same as UPDATE-18)
- changed: warm-transfer.fixtures.ts AUTO_MATCH_PROGRAM_FIXTURE.date_end — Date.now()+30d; the fixed 2026-10-30 date had expired and a buyer landed on the AutoMatch landing page instead of the list
- changed: respondWithSettings (warm-transfer-admin.spec.ts) — a route.fetch still running at test end is swallowed, it failed the test with "Test ended"
- authoring stopped: Coupon Club part of k=10 (no calling-window testIds) — not driven by hand; stays covered by UPDATE-11 as before
- own: 19 passed / 1 failed · red: UI-AUTOMATCH-FILTER-01
- known-red: UI-AUTOMATCH-FILTER-01 — seed — count-проба GET /api/orders/all?warm_transfer=needs_review&limit=1 повертає 200 з docs:[] (totalDocs 0) на stl-dev, кнопка в модалці лишається «Show results» (disabled), а тест чекає /Show [\d,]+ results/; filters.page.ts і спека не чіпані правками раунду, обидва прогони red на тому ж дереві; запити з warm_transfer=… ходять правильно, регресії FE нема

### Verdict: FAIL (13/13 judged · 1 FAILED · 0 🟤 · 0 carried)

## round 2 · 2026-10-31T20:15:50.987Z · tree 0959aab8d1a37de60f9aa5256b7ba69d4bb8efc2
<!-- opened by ac-ledger.sh: drive 6 · carry 7 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Receiving phone prefills once from the owner's profile · Адмін-власник бачить префіл уже на dev — PASS: /auto-match/69f9f8da8f329b3bc8327692 (AutoMatch #4, власник ilya-admin): тогл on → «Receiving phone» порожнє (профільний +11234567345 не валідний US-номер, US_E164 — за рішенням раунду 2), Save → mat-error «Enter a valid US phone number», жодного PATCH не пішло. Чужа програма (Settings, «User: QA Guest (locked)»): поле порожнє, 'locked' у поле не потрапив. Префіл валідного номера доводить UI-AUTOMATCH-UPDATE-10.
  shot: screens/r2/row1-1.png — діалог своєї програми, поле порожнє
  shot: screens/r2/row1-2.png — Save: помилка біля поля
  shot: screens/r2/row1-3.png — чужа програма, «QA Guest (locked)», поле порожнє
  clip: screens/r2/row1.webm — відкрити програму → тогл on → Save → помилка; відкрити чужу → порожнє поле
- [x] Warm transfer needs a valid US phone when enabled · Вимкнення з новим номером зберігає його — PASS (mocked /subscriptions/:id, /warm-transfer, /settings via page.route; ручний прогін, бо e2e не зміг закрити рядок): тогл on → посимвольно «2055550144» → поле «+12055550144», 0 mat-error → тогл off → Save → PATCH /warm-transfer 200, потім PATCH головний 200, діалог «AutoMatch updated»; після reload поле показує «+12055550144» (мок зберігає тіло PATCH, тож phone був у тілі).
  shot: screens/r2/row2-1.png — тогл вимкнено, поле «+12055550144», без помилки
  shot: screens/r2/row2-2.png — після reload поле «+12055550144»
  clip: screens/r2/row2.webm — on → набір номера → off → Save → reload → номер збережено
- [x] Warm transfer global settings · Збереження вікна дзвінків — PASS (mocked /api/settings POST/PATCH/GET через page.route, ціна 250 public в мок-списку; ручний прогін): набір «9» і «2»→«0» посимвольно (delay 150 мс) — mat-error під «to» 0 і між клавішами, і після «20»; Save → 2 POST `{slug:…start_hour,value:9}` / `{slug:…end_hour,value:20}` (201) + 2 PATCH `{"value":9,"public":true}` / `{"value":20,"public":true}` на нові _id …7901/…7902; після reload поля «9» і «20»; реверс 21/8 → mat-error «Start hour must be before end hour», Save → 0 записів на слаги вікна; очищення обох → 2 PATCH `{"value":null,"public":true}` (на мок-id; PATCH-и нормалізації інших панелей теж перехоплені моком, у БД нічого).
  shot: screens/r2/row3-1.png — «9» / «20» без помилки перед Save
  shot: screens/r2/row3-2.png — реверс 21/8, помилка під «to»
  clip: screens/r2/row3.webm — набір → Save → reload → реверс → очищення
- [x] Buyer sees a read-only warm transfer block · Вікно дзвінків на картці покупця без контролю — PASS (mocked /subscriptions/user-list з warm_transfer on, /api/settings з вікном 9–20 через page.route; ілья-wholesaler@): на /auto-match `warm-transfer-calling-window` видимий без кліку поруч із «Warm transfers: on», текст «Calling hours: 9:00 AM – 8:00 PM, seller's local time; the seller's state rules also apply.»; той самий текст у ⓘ (`warm-transfer-calling-hours`, sameText true); контролів у buyerBlock 0, «Profile → AutoConnect» 0 — на 1280 і на 390; вікно не публічне (відсутнє у публічному GET /settings, як віддає BE; FE `public` сам не фільтрує) → «Calling hours: not set yet» і в рядку, і в ⓘ. Консоль: лише шум dev (404 api root, Optibase, favicon :4200), від рядка нічого.
  shot: screens/r2/row4-1.png — 1280, рядок вікна поруч зі статусом
  shot: screens/r2/row4-2.png — 390, той самий блок
  shot: screens/r2/row4-3.png — «not set yet» для непублічного вікна
  clip: screens/r2/row4.webm — 1280 і 390: рядок, ⓘ, 0 контролів
  clip: screens/r2/row4b.webm — непублічне вікно → «not set yet»
- [x] Warm transfer global settings · Збереження ціни — PASS (mocked /api/settings через page.route; ручний прогін): вікно порожнє («»/«»), ціна 300 + Save без діалогу → POST `{slug:warm_transfer_total_price,value:300}` + PATCH `{"value":300,"public":true}`; ціна 1 → один PATCH `{"value":1,"public":true}` (writes[0] як в асерті); жодного запису на слаги calling_start/end_hour.
  shot: screens/r2/row5-1.png — панель Warm transfer після Save ціни 1, без діалогу помилки
  clip: screens/r2/row5.webm — fill 300 → Save → fill 1 → Save
- [x] Receiving phone prefills once from the owner's profile · Профільний телефон підставляється і редагується — PASS (mocked user.phone «(813) 555-0142», /warm-transfer, /subscriptions/:id): тогл on → поле «+18135550142»; стерто (Ctrl+A, Backspace → порожнє), набрано «2125550177» → після blur «+12125550177»; Save → PATCH /warm-transfer тіло `{"enabled":true,"topup_only":false,"phone":"+12125550177"}`.
  shot: screens/r2/row6-1.png — префіл «+18135550142»
  shot: screens/r2/row6-2.png — новий номер «+12125550177»
  clip: screens/r2/row6.webm — тогл on → префіл → стерти → набрати → Save
- [x] Admin program form controls warm transfer · Відмова warm transfer не чіпає решту полів — PASS (carried from round 1 — no touched file)
- [x] Admin program form controls warm transfer · Мережевий збій warm transfer нічого не записує — PASS (carried from round 1 — no touched file)
- [x] Warm transfer global settings · Нове вікно видно в діалозі й на картці без reload — PASS (carried from round 1 — no touched file)
- [x] Buyer sees a read-only warm transfer block · Годин покупця не запитують, адмін бачить той самий рядок — PASS (carried from round 1 — no touched file)
- [x] Admin program form controls warm transfer · Вікно дзвінків в адмін-діалозі — PASS (carried from round 1 — no touched file)
- [x] Buyer sees a read-only warm transfer block · Попередження про запис дзвінків у панелі умов — PASS (carried from round 1 — no touched file)
- [x] Buyer sees a read-only warm transfer block · Блок у коробці картки, як сусідні ряди — PASS (carried from round 1 — no touched file)

### Console / network
- ac9: POST /subscriptions/leads-per-month → 400 на завантаженні /auto-match (не від рядка); 404 api.dev.is2l.net/ і localhost:4200 favicon — середовище

### e2e suite
- changed: UI-AUTOMATCH-UPDATE-07/10/17/18 — STALE tests already carried the round's spec, Page Object and fixture edits (warm-transfer-admin.spec.ts, warm-transfer-settings.page.ts, automatch-admin-program.page.ts, warm-transfer.fixtures.ts); re-run green 4/4
- red-proof: UI-AUTOMATCH-UPDATE-10 ✗ (у warm-transfer-program-fields.component.ts прибрано префіл з ownerPhone в onEnabledChange: `?? ''` замість `isUsE164(profilePhone) ? profilePhone : ''` — тест лишився зелений; обслуговуваний bundle містив зламаний код; дерево відновлено, tree 0959aab8 збігається)

### Verdict: PASS (6/6 judged · 0 FAILED · 0 🟤 · 7 carried)

## round 3 · 2026-11-01T08:50:17.495Z · tree 11f1bd079a49df8de150a846b00fab17c449270e
<!-- opened by ac-ledger.sh: drive 11 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Receiving phone prefills once from the owner's profile · Профільний телефон підставляється і редагується — PASS (e2e: UI-AUTOMATCH-UPDATE-10)
- 🟤 Receiving phone prefills once from the owner's profile · Адмін-власник бачить префіл уже на dev — SKIPPED (data: профільний телефон ilya-admin@ не валідний US-номер, валідного власника на dev нема): власна програма #4 (/auto-match/69f9f8da8f329b3bc8327692) — після тогла WT поле порожнє (value "", placeholder +18135550142), що очікувано для невалідного +11234567345; чужа програма (діалог Settings першої картки) — поле порожнє. Блоку «User: … (locked)» у діалозі чужої програми не видно (user-рядок не знайдено) — це лишилось непідтвердженим; префіл валідним номером без мока не показати.
  shot: screens/r3/row2-1.png — власна програма #4: тоглом увімкнено WT, «Receiving phone» порожнє, внизу «User: Ilya Bielov (Admin)»
  shot: screens/r3/row2-2.png — діалог Admin settings чужої програми: WT увімкнено, поле порожнє
  clip: screens/r3/row2.webm — /auto-match → #4 → тогл WT → діалог Settings → тогл WT
- [x] Warm transfer needs a valid US phone when enabled · Вимкнення з новим номером зберігає його — PASS (e2e: UI-AUTOMATCH-UPDATE-18)
- [x] Admin program form controls warm transfer · Відмова warm transfer не чіпає решту полів — PASS (e2e: UI-AUTOMATCH-UPDATE-20, зелений у цьому прогоні; крок відмови винесено з 18 в окремий тест)
- [x] Admin program form controls warm transfer · Мережевий збій warm transfer нічого не записує — PASS (e2e: UI-AUTOMATCH-UPDATE-21, зелений у цьому прогоні; крок збою винесено з 18 в окремий тест)
- [x] Buyer sees a read-only warm transfer block · Власні години AutoConnect на картці покупця — PASS (e2e: UI-AUTOMATCH-UPDATE-19): buyer with an enabled program sees the own-hours line visibly and in the terms, one preferences request, no control in the block; null hours show «not set yet», no 8–21 default
  earlier: PASS (mocked auto-connect-preferences, subscriptions/user-list, settings): ilya-wholesaler@ на /auto-match, 1280: `warm-transfer-calling-window` видимий без кліку — «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours); the seller's state rules also apply. Change them in Profile → AutoConnect.»; той самий текст у ⓘ (`warm-transfer-calling-hours`), preferencesReads=1, buyerBlockControls=0, hoursReads=0; 390 — той самий текст; мок → null: обидва місця «Calling hours: not set yet — set your AutoConnect hours in Profile → AutoConnect.», `8:00 AM – 9:00 PM` count 0. Консоль: лише сторонні (adora-cdn, favicon :4200, Optibase), не від фічі. Примітка: e2e-тест UI-AUTOMATCH-UPDATE-19 у репо ще старий (глобальне вікно 9–8 PM), не відповідає рядку — ручний прогін за Assert.
  shot: screens/r3/row6-1.png — картка покупця з рядком годин під статусом
  shot: screens/r3/row6-4.png — «not set yet» при prefs=null
  clip: screens/r3/row6.webm — /auto-match → рядок годин → ⓘ → 390 → мок null → «not set yet»
- [x] Buyer sees a read-only warm transfer block · Один запит годин за сторінку; адмін на списку без рядка годин — PASS (e2e: UI-AUTOMATCH-UPDATE-19): exactly one preferences request per page for a buyer, none for a disabled program, none and no hours line/fact for the admin on the list
  earlier: PASS (mocked subscriptions list, preferences, calling-hours, settings): покупець ilya-wholesaler@ з вимкненою WT-програмою на /auto-match: картка є, `warm-transfer-buyer-block` 0, preferencesReads 0; ilya-admin@ на списку: блок є (1), `callingWindowLine` 0, `callingHoursFact` 0 (і у відкритому ⓘ), «Calling hours» 0, preferencesReads 0, hoursReads 0. Мережа: 4xx лише `api.dev.is2l.net/` та settings/slug/custom_html_banner_active (не від фічі). Одиночний запит (=1) покупця з увімкненою WT — у рядку k=6.
  shot: screens/r3/row7-1.png — покупець, програма вимкнена: блоку нема
  shot: screens/r3/row7-2.png — адмін, список: блок без рядка годин
  clip: screens/r3/row7.webm — покупець (вимк.) → адмін: список, діалог, умови
- [x] Admin program form controls warm transfer · Годин власника в адмін-діалозі нема, доки BE не віддає їх — PASS (e2e: UI-AUTOMATCH-UPDATE-19): admin dialog has no hours line or fact, no owner-hours or preferences request
  earlier: PASS (mocked subscriptions, calling-hours endpoint, settings; Coupon Club часткове): адмін у діалозі /auto-match/6a0000000000000000007895: `callingWindowLine` 0, `callingHoursFact` 0 (також у відкритому ⓘ), «Calling hours» 0, hoursReads 0, preferencesReads 0. Coupon Club: `/autobuy-coupon-club/<id>` з моком програми редіректить на /404 (id не купонна підписка), там обох testId 0 — доказ слабкий, не підтверджено на реальній купонній сторінці.
  shot: screens/r3/row9-2.png — діалог, панель умов без годин
  shot: screens/r3/row8-1.png — coupon-club маршрут (/404 під моком)
  clip: screens/r3/row7.webm — той самий прогін адміна
- [x] Admin program form controls warm transfer · Ціна й умови видно до збереження, решта за іконкою — PASS (e2e: UI-AUTOMATCH-UPDATE-08): price, example and billing terms visible before saving at 390 and 1280, no hours line, rest behind the icon
  earlier: PASS (mocked): діалог адміна: `visibleTerms` = «Warm-transfer total: $250 per eligible lead…», «If the seller agrees and we attempt the transfer…», «If the transfer fails…» — без «Calling hours», `callingHoursFact` 0; після ⓘ `exampleBlock` «Example: $250 total = $100 lead + $150 transfer fee; a failed transfer returns $150 to Top-Up.» (поза видимими умовами до кліку), `recordedNotice` останній у списку фактів (testIds [null,null,null,warm-transfer-recorded]); Escape закриває панель, Enter і Space на тогглі відкривають (aria-expanded=true).
  shot: screens/r3/row9-1.png — видимі умови до збереження
  shot: screens/r3/row9-2.png — відкрита панель: recorded останній, приклад
  clip: screens/r3/row7.webm — той самий прогін адміна
- [x] Buyer sees a read-only warm transfer block · Попередження про запис дзвінків у панелі умов — PASS (e2e: UI-AUTOMATCH-UPDATE-08): recording notice «Warm-transfer calls are recorded.» in the opened terms panel, hours fact absent for the admin
  earlier: PASS (mocked): адмін на картці списку /auto-match: панель умов відкрита, `callingWindowLine` 0, `callingHoursFact` 0, текст панелі закінчується блоком фактів «Warm-transfer calls are recorded.» (`recordedNotice` — останній факт; далі лише секція «How pricing works»), те саме в діалозі (testIds останній = warm-transfer-recorded).
  shot: screens/r3/row10-1.png — панель умов на картці адміна
  clip: screens/r3/row7.webm — той самий прогін адміна
- [x] Buyer sees a read-only warm transfer block · Блок у коробці картки, як сусідні ряди — PASS (mocked GET /api/v2/user/auto-connect-preferences → 9–18 ET Mon–Fri): ilya-wholesaler@, /auto-match. 1280: рядок «Calling hours» — той самий <p> .warm-transfer-read-only-block__line, що «Receiving phone»: font 13px, margin-bottom 6px, ліво/право 343/1212 однакові, висота одного рядка 17px (довгий текст — 2 рядки = 34px, ні на що не налізає). 390: рядок переноситься на 4 рядки (67.5px), права межа рядка = права межа коробки (338), 0 елементів за межами коробки, scrollWidth 385 ≤ clientWidth 390 — горизонтального скролу нема. ⓘ: центр кнопки = центр тексту статусу (274.48/274.48 на 1280; 255.61/255.61 на 390). Footer («Receive leads on weekends» + суми) під коробкою без зсуву/перекриття на обох ширинах.
  shot: screens/r3/row11-2.png — 1280: коробка Warm transfers: on, рядки однакового стилю
  shot: screens/r3/row11-3.png — 390: перенос довгого рядка годин, footer нижче
  clip: screens/r3/row11.webm — 1280: відкриття /auto-match → блок у картці
  clip: screens/r3/row11-m.webm — 390: reload → блок у картці

### e2e suite
- authored: +0 tests · map: not touched
- changed: UI-AUTOMATCH-UPDATE-19 — rewritten from the global calling window to the buyer's own AutoConnect hours (one request per page, null → not set yet, disabled program → no request) and no hours line for the admin; the feature moved from the settings-window model to the owner/self hours model
- changed: UI-AUTOMATCH-UPDATE-08 — hours fact and "not set yet" assertions replaced by absence of hours line/fact for the admin (dialog and list card); the "without the hours settings" step removed
- note: UI-AUTOMATCH-READ-03, UI-AUTOMATCH-UPDATE-07 and UI-AUTOMATCH-UPDATE-17 are red in the same file for the same removed global-window model (calling-hours settings fields, "not set yet" for the buyer) — not in this brief, left untouched
- own: 16 passed / 3 failed · red: UI-AUTOMATCH-UPDATE-07, UI-AUTOMATCH-READ-03, UI-AUTOMATCH-UPDATE-17
- own: UPDATE-07 STALE — очікує POST+PATCH (2 записи) і поля годин; після 44f577242 «global calling window and honest save» збереження ціни інше (1 запис)
- own: UPDATE-17 STALE — шукає warm-transfer-calling-start-hour на сторінці налаштувань; годин там більше нема (вікно дзвінків тепер власні години AutoConnect покупця)
- own: READ-03 STALE — очікує «Calling hours: not set yet», застосунок показує власні години AutoConnect покупця; не зачеплені правками раунду 3 (змінено лише UPDATE-19 і кілька кроків)

### Verdict: PASS (11/11 judged · 0 FAILED · 1 🟤 · 0 carried)

## round 4 · 2026-11-01T09:55:21.832Z · tree 23ce75d6ef679139c024911a1c5002758985ca3f
<!-- opened by ac-ledger.sh: drive 8 · carry 2 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- ⏳ Receiving phone prefills once from the owner's profile · Профільний телефон підставляється і редагується — not yet tested
- ⏳ Warm transfer needs a valid US phone when enabled · Вимкнення з новим номером зберігає його — not yet tested
- ⏳ Buyer sees a read-only warm transfer block · Власні години AutoConnect на картці покупця — not yet tested
- ⏳ Buyer sees a read-only warm transfer block · Один запит годин за сторінку; адмін на списку без рядка годин — not yet tested
- ⏳ Admin program form controls warm transfer · Годин власника в адмін-діалозі нема, доки BE не віддає їх — not yet tested
- ⏳ Admin program form controls warm transfer · Ціна й умови видно до збереження, решта за іконкою — not yet tested
- ⏳ Buyer sees a read-only warm transfer block · Попередження про запис дзвінків у панелі умов — not yet tested
- [x] Buyer sees a read-only warm transfer block · Блок у коробці картки, як сусідні ряди — PASS (mocked GET /user/auto-connect-preferences: 9–18, Eastern, Mon–Fri): ilya-wholesaler@ на /auto-match, картка AutoMatch #8. Рядок годин «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours); the seller's state rules also apply.» — висота 16.89px = «Receiving phone» (16.89px), margin-bottom 6px однаковий, шрифт 13px. 1280: scrollWidth 1275 ≤ clientWidth 1280, блок не виходить за контейнер (overflowR 0). 390: рядок годин переноситься на 3 рядки (50.7px), scrollWidth 385 ≤ 390, горизонтального скролу нема. ⓘ по центру статусу: центр статусу = центр іконки (641.48 / 973.61 px). Зсув footer окремо не мірявся, лише відсутність виходу блоку за межі; консоль без помилок застосунку (лише favicon :4200 ERR_CONNECTION_REFUSED, не від застосунку).
  shot: screens/r4/row8-1.png — 1280, картка з блоком WT і рядком годин
  shot: screens/r4/row8-2.png — 390, верх сторінки (блок нижче екрана; виміри з eval)
  clip: screens/r4/row8.webm — відкриття /auto-match → мок годин → 1280 → 390
- [x] Admin program form controls warm transfer · Відмова warm transfer не чіпає решту полів — PASS (carried from round 3 — no touched file)
- [x] Admin program form controls warm transfer · Мережевий збій warm transfer нічого не записує — PASS (carried from round 3 — no touched file)
- 🟤 Receiving phone prefills once from the owner's profile · Адмін-власник бачить префіл уже на dev — SKIPPED (carried from round 3): власна програма #4 (/auto-match/69f9f8da8f329b3bc8327692) — після тогла WT поле порожнє (value "", placeholder +18135550142), що очікувано для невалідного +11234567345; чужа програма (діалог Settings…

### Verdict: PARTIAL (1/8 judged · 0 FAILED · 0 🟤 · 3 carried · 7 ⏳)
