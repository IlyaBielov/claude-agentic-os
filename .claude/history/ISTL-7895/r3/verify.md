
## round 1 · 2026-11-01 · tree 6c103307c52cfbe53dbb83891852080b66168e53
Усі записи у dev (PATCH програми й warm-transfer) підмінено через page.route, у stl-dev нічого не писалось; БД не перевірялась. Тестова програма адміна: 6adb21dabaed561f842bc4be (власник buyer, профільний телефон +11231231245 — не валідний US, timezone null).
- TC1 — PASS (mocked: warm_transfer.phone=null у відповіді програми, GET sensitive → +14774347377, бо реальний профільний номер не проходить US-перевірку): тогл on → один GET /api/users/sensitive/<userId>?type=phone, поле = +14774347377, редаговане, «locked» нема, Save активний. Save → PATCH …/warm-transfer {enabled:true, topup_only:false, phone:'+14774347377'}, потім PATCH програми.
  shot: screens/r1/tc1.png
- TC2 — PASS: програма зі збереженим +12133243242 → поле = збережений номер, запиту sensitive нема.
  shot: screens/r1/tc2.png
- TC3 — PASS: поле при вимкненому тоглі disabled, тому «ввести до тоглу» неможливо; тогл on (один GET sensitive, відповідь затримано 5 с), ввів +12125550100 → після відповіді значення не перетерто; PATCH …/warm-transfer з phone '+12125550100'. Відхилення від тексту кейсу: GET sensitive усе ж іде (поле було порожнє в момент тоглу), але нічого не перезаписує.
  shot: screens/r1/tc3.png
- TC4 — PASS: sensitive → 403 (mock): поле порожнє, «locked» нема, один GET без повторів; клік Save → модалка «Form invalid. Check the warm transfer phone number» + «Enter a valid US phone number», PATCH не йде. Кнопка Save візуально не disabled, але збереження блокується валідацією.
  shot: screens/r1/tc4.png
- TC5 — PASS (mocked: user.phone='+14774347377' у відповіді програми): тогл on → поле = +14774347377, GET sensitive не йде.
  shot: screens/r1/tc5.png
- TC6 — PASS: програма користувача з prefs (NY, 9–18, пн–чт), адмін: «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Thu (the buyer's AutoConnect hours); the seller's state rules also apply.», без «default». Один GET /api/v2/user/admin/auto-connect-preferences/<userId> → 200. Таймзона показана як «Eastern Time», не IANA-ім'я.
  shot: screens/r1/tc6.png
- TC7 — PASS (mocked user.timezone=America/New_York; prefs реально null, 200 без тіла): «Calling hours: 8:00 AM – 9:00 PM (Eastern Time), every day — default», «not set yet» нема, окремого запиту профілю нема.
  shot: screens/r1/tc7.png
- TC8 — PASS (mocked: programs у списку покупця з warm_transfer.enabled, auth/token з timezone America/Los_Angeles; prefs реально null): «8:00 AM – 9:00 PM (Pacific Time), every day — default», власний маршрут GET /api/v2/user/auto-connect-preferences (не admin), один запит. Підказка «My Profile → AutoConnect» не показана, бо GrowthBook `auto-connect` для цього акаунта off (гілка «on» не перевірена).
  shot: screens/r1/tc8.png
- TC9 — PASS: адмін (prefs null, timezone null) → «Calling hours: any time — default; …», без 8–21 і «not set yet»; покупець (те саме) → «any time — default», один GET /user/auto-connect-preferences, інших запитів нема.
  shot: screens/r1/tc9.png
- TC10 — FAILED (код): prefs непридатні за BE (`WarmTransferWindowUtil.buyerHours`: валідна timezone, непорожні work_days, end > start), а FE показує їх як є. Підміна GET prefs: (a) timezone 'Not/AZone' → «9:00 AM – 6:00 PM Not/AZone, Mon–Wed (the buyer's AutoConnect hours)»; (b) work_days [] → «9:00 AM – 6:00 PM Central Time, no days (…)»; (c) start 18, end 9 → «6:00 PM – 9:00 AM Central Time, Mon, Tue (…)». Очікувалось «8:00 AM – 9:00 PM (America/Denver), every day — default». NaN нема.
  shot: screens/r1/tc10.png
- TC11 — PASS: GET prefs → 500 (mock): сторінка працює, Save доступний, один запит без повторів. Відхилення від тексту кейсу: рядок годин при збої адміна зовсім прихований (catchError → CALLING_HOURS_HIDDEN, так у плані AC2), а не «not set yet»; вигаданих годин нема. Не FAILED — це задокументоване рішення плану.
  shot: screens/r1/tc11.png
- TC12 — PASS (частково): покупець у своєму кабінеті — власні години, жодного GET /user/admin/auto-connect-preferences. Частина «адмін без subscriptions_update» не перевірена: для ilya-company-user нема збереженого логіну (є лише admin / wholesaler / company-owner), пароль агент не читає.
- TC13 — PASS (mocked PATCH-и): змінив daily_budget, тогл on, Save; PATCH …/warm-transfer → 400 (Callr) — основний PATCH програми НЕ відправляється (WT іде першим, «a refusal leaves every other field unsaved»), модалка показує лише повідомлення BE, «updated» нема. Дзеркальний збій (WT 200, основний 500) → модалка «Warm transfer settings were saved, but the other program fields were not: …». Порядок запитів відрізняється від тексту кейсу (там основний проходить), але повідомлення «updated» без застережень немає.
  shot: screens/r1/tc13.png, screens/r1/tc13b.png
### Вердикт: FAIL (1 код)

## round 2 · 2026-11-01 · tree 682503dc7fa3b79b21d377a546810684bc346f6e
Усі записи у dev (PATCH програми й warm-transfer) і підміни даних — через page.route, у stl-dev нічого не писалось; БД не перевірялась. Тестова програма адміна: 6adb21dabaed561f842bc4be (власник buyer, user.phone у відповіді 'locked', timezone null, збережений WT-телефон +12133243242).
- TC1 — PASS (mocked: warm_transfer.phone=null, GET sensitive → +14774347377): тогл on → один GET /api/users/sensitive/<userId>?type=phone, поле = +14774347377 (редаговане), Save → PATCH …/warm-transfer {enabled:true, topup_only:false, phone:'+14774347377'}, потім PATCH програми. Слово «(locked)» є лише в імені користувача на кнопці «User: … (locked)», не в полі.
  shot: screens/r2/tc1.png
- TC2 — PASS: програма зі збереженим +12133243242, тогл on → поле = збережений номер, GET sensitive не йде.
  shot: screens/r2/tc2.png
- TC3 — PASS (mocked): тогл on (поле порожнє → один GET sensitive), ввів +12125550100, off/on → нового GET нема, значення лишилось; PATCH …/warm-transfer {enabled:true, topup_only:false, phone:'+12125550100'}. Поле при вимкненому тоглі disabled, тож ввести до першого тоглу неможливо.
  shot: screens/r2/tc3.png
- TC4 — PASS (mocked 403): поле порожнє, «locked» нема, один GET без повторів; Save → модалка «Form invalid. Check the warm transfer phone number», PATCH не йде. Кнопка Save візуально не disabled, блокує валідація.
  shot: screens/r2/tc4.png
- TC5 — PASS (mocked user.phone='+14774347377'): тогл on → поле = +14774347377, GET sensitive не йде.
  shot: screens/r2/tc5.png
- TC6 — PASS (mocked prefs Chicago 9–18 пн–пт): «Calling hours: 9:00 AM – 6:00 PM Central Time, Mon–Fri (the buyer's AutoConnect hours); …», без «default», один GET /api/v2/user/admin/auto-connect-preferences/<userId>. Таймзона показана як «Central Time», не IANA-ім'я.
  shot: screens/r2/tc6.png
- TC7 — PASS (mocked user.timezone=America/New_York, prefs 200 без тіла): «8:00 AM – 9:00 PM (Eastern Time), every day — default», «not set yet» нема, окремого запиту профілю нема.
  shot: screens/r2/tc7.png
- TC8 — PASS (mocked: список програм покупця з WT on, timezone America/Los_Angeles, prefs 200 порожнє): «8:00 AM – 9:00 PM (Pacific Time), every day — default», один GET /api/v2/user/auto-connect-preferences (не admin). Підказки нема, бо GrowthBook auto-connect для покупця off; гілка «on» не перевірена.
  shot: screens/r2/tc8.png
- TC9 — PASS: адмін (prefs null, timezone null) → «any time — default», без 8–21 і «not set yet»; покупець (mocked timezone null) → теж «any time — default», один GET prefs, інших запитів нема.
  shot: screens/r2/tc9.png
- TC10 — PASS: підміна prefs (timezone 'Not/AZone'; work_days []; start 18 > end 9) при профільній America/Denver → у всіх трьох «8:00 AM – 9:00 PM (Mountain Time), every day — default», без NaN. Виправлено проти r1.
  shot: screens/r2/tc10.png
- TC11 — PASS: GET prefs → 500: сторінка працює, один запит без повторів, вигаданих годин нема. Адмін: рядок прихований (за планом, catchError → hidden), не «not set yet»; покупець: «Calling hours: not set yet.» (рішення review 01.11). Відхилення від тексту кейсу для адміна — задокументоване рішення плану.
  shot: screens/r2/tc11.png, screens/r2/tc11b.png
- TC12 — PASS (частково): покупець бачить власні години «(your AutoConnect hours)», жодного запиту /user/admin/auto-connect-preferences. Частина «адмін без subscriptions_update» не перевірена: для ilya-company-user нема збереженого логіну, пароль агент не читає.
- TC13 — PASS (mocked): змінив Daily budget, тогл on, Save; PATCH …/warm-transfer → 400 — основний PATCH програми не відправляється (WT іде першим, коментар у коді: «a refusal leaves every other field unsaved»); модалка показує лише повідомлення BE, «updated» нема. Порядок відрізняється від тексту кейсу (там основний проходить першим); дзеркальний збій перевірено в r1.
  shot: screens/r2/tc13.png
### Вердикт: PASS
