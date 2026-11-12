
## round 1 · 2026-11-03 · tree 833a935b5d54c400651b3bbe348b7048e7066f28
Збереження фільтрів (POST /user_filters) перехоплено `page.route` з підміною відповіді — у dev-БД нічого не писалось, тому «БД»-перевірки збереження — BLOCKED (дані). Тіло запиту читав з `request-body`.
- TC1 — PASS: Lead Feed → All filters → Source: Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, SMS, 3× Call Verified; YouTube Ads і Retargeting Leads нема.
  shot: screens/r1/tc1.png
- TC2 — PASS: AutoMatch (чернетка) → Lead Parameters → Sources: Digital Sources, Triple Verified, SMS, Call Verified ×3; без YouTube Ads / Retargeting.
  shot: screens/r1/tc2.png
- TC3 — PASS: /autobuy-coupon-club → Edit properties → Select the sources: Digital Sources, Triple Verified Call Leads, SMS, Call Verified ×3; тих двох нема.
  shot: screens/r1/tc3.png
- TC4 — PASS (mocked відповідь; БД не читалась — запису не було): вибрав SMS, Save filter «qa-sms» → POST /api/user_filters, query = {"unholded":"true","source":"SMS"}; `page` у query нема. Помилки валідації нема.
  shot: screens/r1/tc4.png
- TC5 — PASS (mocked відповідь): URL з utm_source, _gl, page=3, sort_*, open_lead, bookmark, state=TX + вибраний county → POST query = {unholded, county_slugs}; жодного службового ключа. `state` у запиті нема, бо сам застосунок замінив state=TX на county_slugs (усі TX-округи + harris-ga) ще в URL до збереження — не код цього тікета. Побічно: utm/bookmark/open_lead з URL показуються чіпами «Selected» і open_lead=123 відкриває діалог «lead no longer available» — до збереження, поза кейсом.
  shot: screens/r1/tc5.png
- TC6 — BLOCKED (дані): PATCH можливий лише як «Replace This Save Filter» поверх існуючого фільтра людини (ilya-7573-tmp); перезапис чужого запису в dev заборонено (дію заблокував permission-шар), своїх фільтрів для PATCH нема, бо save йде в mock. Код шляху PATCH (`user-filters.service.ts:109`) бере query з того ж `toSavedFilterQuery` у `leads-filters-save.component.ts`, але в браузері не перевірено.
- TC7 — PASS (mocked відповідь): lot size max=0.5 у слайдері (один суцільний діапазон; два окремих у UI вибрати не можна) → URL `lot_size_range=0-0.25;0.25-0.5`, POST query.lot_size_range = "0-0.25;0.25-0.5".
  shot: screens/r1/tc7.png
- TC8 — PASS (mocked відповідь): діапазон 5…20+ → POST query.lot_size_range = "5-10;10-20;20+" (новий формат, без «1,5;5,inf» і «N - M acre»).
  shot: screens/r1/tc8.png
- TC9 — PASS (mocked відповідь): Selling urgency = ASAP → POST `lead_details[sell_fast]` = "ASAP"; ASAP + 1 month → "ASAP;1 month"; після зняття обох URL без ключа. «[object Object]» нема.
  shot: screens/r1/tc9.png
- TC10 — BLOCKED (дані): прямий POST з невалідними ключами записав би документ у dev-БД; запис заборонено, мок до BE не дістає.
- TC11 — BLOCKED (дані): PATCH на dev-фільтр — запис у dev-БД, заборонено.
- TC12 — PASS: POST /api/leads/all (read-only пошук) з токеном wholesaler: без фільтра totalDocs=775; `lead_details[owned_years]=50+` → 40; `lead_details[square]=5000+` → 47 (count > 0). Що саме цей ендпоінт іде через legacy query builder — не підтверджено; вміст лідів не звіряв.
- TC13 — BLOCKED (середовище: BE-скрипт міграції, нема копії user_filters; на dev не писати)
- TC14 — FAILED (код): Lead Feed → All filters → Property type показує «Ranch, 2-story, Mobile home owned land, …» (DOM `[data-testid=filters-field-multifamily]`) — 2-story є. Причина: ця секція будується з `param.enum` відповіді GET /api/leads/params (`filters-more.component.html:504-515`, `multifamilyParam`), а правка прибрала 2-story лише з `leadsService.typeOfPropertyOptions`, що читає тільки Lead Hub (`filters-more.component.ts:691`, `leadHubTypeOfProperty`). Очікувалось: пункту 2-story нема. (Якщо enum віддає BE — потрібен фільтр на FE або BE-зміна; рішення Sergey «прибирайте» лишається в силі.)
  shot: screens/r1/tc14.png
- TC15 — PASS: URL ?page=2&sort_field=date без параметрів → кнопки «Save filter» і блоку Selected нема, POST не йде (на сторінці лише дефолтний unholded, чіпа нема).
- TC16 — BLOCKED (середовище: міграція BE; на dev не писати)
### Побічний ефект
Крок TC2 «Create New AutoMatch» сам створив чернетку підписки на dev: POST /api/subscriptions + PATCH /api/subscriptions/6ae9a4486b0edb39b6917f6a (штат Georgia, всі округи). Прибрати вручну, якщо заважає.
### Вердикт: FAIL (1 код)

## round 2 · 2026-11-03 · tree ef5e44dad0d6dc0b6ebedeb7b3ed9bad8b35c164
- TC14 — PASS: Lead Feed → All filters → Property type (`filters-field-multifamily`): Ranch, Mobile home owned/rented land, Multifamily, Single family, Bungalow, Cottage, Townhouse, Condominium, Duplex, Farmhouse, Split-level home, Land, Commercial; «2-story» нема (пошук по снапшоту — 0 збігів). GET /api/leads без multifamily=2-story (фільтр не вибирався).
  shot: screens/r2/tc14.png
### Вердикт: PASS

## round 3 · 2026-11-04 · tree 8234323555aaac61012da4b84ec3836913d1ba74
- TC14 — PASS: Lead Feed → All filters → Property type: 14 пунктів (Ranch, Mobile home x2, Multifamily, Single family, Bungalow, Cottage, Townhouse, Condominium, Duplex, Farmhouse, Split-level home, Land, Commercial), 2-story нема. Запит списку лідів — POST /leads/all без вибору типу, тож multifamily=2-story не йде.
  shot: screens/r3/tc14.png
### Вердикт: PASS
