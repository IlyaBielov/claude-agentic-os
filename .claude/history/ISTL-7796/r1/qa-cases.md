# QA-кейси — ISTL-7796
Джерела: опис · AC1–AC8 · коментарів немає · макетів немає · рішення людини: скоуп лише веб, мобільний перевіряє Yevhen; 2-story — відкрите питання до Sergey (дефолт: не чіпати)

## TC1 · P1 · AC1 — Lead Feed: у виборі Source немає YouTube Ads і Retargeting Leads
- Хто: покупець із доступом до Lead Feed
- Кроки: 1. Відкрити Lead Feed. 2. Відкрити фільтр Source і переглянути всі пункти.
- Екран: немає «YouTube Ads» і «Retargeting Leads»; є Google Ads PPC, Google Search SEO, Facebook, Triple Verified Call Leads, SMS (і нові Call Verified, якщо вони в списку).
- Запит: —
- БД: —

## TC2 · P1 · AC1 — AutoMatch: у виборі Source немає YouTube Ads і Retargeting Leads
- Хто: покупець із доступом до AutoMatch
- Кроки: 1. Відкрити AutoMatch, створення/редагування правила. 2. Відкрити список Source.
- Екран: тих двох пунктів немає, SMS є.
- Запит: —
- БД: —

## TC3 · P1 · AC1 — subscription2: у виборі Source немає YouTube Ads і Retargeting Leads
- Хто: покупець на сторінці subscription2
- Кроки: 1. Відкрити subscription2. 2. Відкрити список Source.
- Екран: тих двох пунктів немає, SMS є.
- Запит: —
- БД: —

## TC4 · P1 · AC7 — SMS можна вибрати і зберегти у фільтр
- Хто: покупець
- Кроки: 1. У Lead Feed вибрати Source = SMS. 2. Save filter з назвою «qa-sms».
- Екран: фільтр збережено без помилки, у списку збережених видно SMS.
- Запит: POST /api/user_filters — query.source містить «SMS» (не відкинуто валідацією).
- БД: user_filters.query.source = "SMS".

## TC5 · P1 · AC3 — збереження фільтра з URL-сміттям не пише службові ключі
- Хто: покупець; відкрити Lead Feed за URL з ?utm_source=x&_gl=1&page=3&sort_field=date&sort_direction=desc&open_lead=123&bookmark=1&state=TX
- Кроки: 1. Додатково вибрати county. 2. Save filter.
- Екран: фільтр збережено; після відкриття збереженого фільтра параметри state/county застосовані.
- Запит: POST /api/user_filters — query без utm_*, _gl, page, sort_field, sort_direction, open_lead, bookmark, amp;status, amp;state; state і county_slugs на місці.
- БД: user_filters.query не має жодного з цих ключів.

## TC6 · P1 · AC3 — оновлення існуючого фільтра теж не пише сміття
- Хто: покупець із уже збереженим фільтром; відкритий за URL з page=2 і utm_campaign
- Кроки: 1. Відкрити збережений фільтр. 2. Змінити status. 3. Зберегти зміни.
- Екран: фільтр оновлено.
- Запит: PATCH /api/user_filters/:id — query лише з параметрами фільтра, без page/utm_*/sort_*.
- БД: user_filters.query без службових ключів, status оновлений.

## TC7 · P1 · AC4 — lot size зберігається лише в новому форматі
- Хто: покупець
- Кроки: 1. У фільтрі Lot size вибрати два діапазони (напр. 0–0.25 і 0.25–0.5 acre). 2. Save filter.
- Екран: фільтр збережено; після повторного відкриття вибрані ті самі діапазони.
- Запит: POST /api/user_filters — query.lot_size_range = "0-0.25;0.25-0.5" (формат «a-b;c-d», без пробілів навколо «-»).
- БД: user_filters.query.lot_size_range = "0-0.25;0.25-0.5"; немає «0 - 1 acre» і «1,5;5,inf».

## TC8 · P1 · AC4 — вибір верхнього діапазону lot size не дає 1,5;5,inf
- Хто: покупець
- Кроки: 1. Вибрати найбільший (відкритий зверху) діапазон lot size. 2. Save filter.
- Екран: фільтр збережено.
- Запит: POST /api/user_filters — lot_size_range у новому форматі, не «1,5;5,inf» і не «N - M acre».
- БД: user_filters.query.lot_size_range у новому форматі.

## TC9 · P1 · AC3 — sell_fast не стає [object Object]
- Хто: покупець
- Кроки: 1. У More filters вибрати «How fast» (Selling timeline) = ASAP. 2. Save filter. 3. Повторити, вибравши кілька значень, а потім очистивши.
- Екран: фільтр зберігається; після відкриття значення відображається коректно.
- Запит: POST /api/user_filters — query["lead_details[sell_fast]"] = рядок (напр. "ASAP"), не об'єкт; при очищенні ключа немає.
- БД: user_filters.query["lead_details[sell_fast]"] ≠ "[object Object]".

## TC10 · P1 · AC2 — BE відхиляє/відкидає невідомі ключ і значення при створенні
- Хто: покупець; запит напряму (API-клієнт) з валідним JWT
- Кроки: 1. POST з query {"foo":"bar","source":"YouTube Ads","lead_details[property_conditions]":"x","state":"TX"}.
- Екран: або 4xx з повідомленням, або 200 зі збереженим лише «state».
- Запит: POST /api/user_filters — відповідь не містить foo, YouTube Ads, lead_details[property_conditions].
- БД: user_filters.query без цих ключів/значень (або документа не створено при відхиленні).

## TC11 · P1 · AC2 — ті ж правила на PATCH і мікс валідних/невалідних джерел
- Хто: покупець із фільтром source="Facebook"
- Кроки: 1. PATCH з query.source = "Facebook,YouTube Ads,SMS".
- Екран: 4xx або 200 з видаленим YouTube Ads.
- Запит: PATCH /api/user_filters/:id — у відповіді source містить Facebook і SMS, без YouTube Ads.
- БД: user_filters.query.source = "Facebook,SMS" (або запис без змін при відхиленні).

## TC12 · P1 · AC8 — legacy query builder знаходить owned_years=50+ та square=5000+
- Хто: адмін/виклик count/many/getPublic/provider; потрібні ліди з owned_years=50+ і square=5000+ (на dev можуть бути відсутні, інакше unit-тест)
- Кроки: 1. Запит із lead_details[owned_years]=50+. 2. Запит із lead_details[square]=5000+.
- Екран: —
- Запит: count/many із цими фільтрами — повертають ліди з відповідним значенням, count > 0.
- БД: —

## TC13 · P1 · AC5/AC6 — міграція: dry-run і реальний прогін (BE, довідково для FE-перевірки прод)
- Хто: потрібна копія user_filters із мертвими значеннями; на dev не писати
- Кроки: 1. Запустити скрипт із --dry-run. 2. Запустити без нього на тестовій копії.
- Екран: лог: id, before, after для кожного зміненого; окремо перелік фільтрів із вимкненими сповіщеннями і видалених.
- Запит: —
- БД: dry-run нічого не міняє; після прогону немає retired sources, «;» у source/county_slugs, ключів lead_details[source|property_conditions|predictor_rate|owner|mortgage], «…non-occupied house», [object Object], старого lot_size_range; фільтр лише з retired sources лишає решту query і notification_active = false; порожній query — документ видалено; SMS без змін.

## TC14 · P1 · 2-story — у виборі типу нерухомості нема 2-story
- Хто: покупець
- Кроки: 1. Lead Feed → All filters → Property type.
- Екран: пункту 2-story нема; Ranch, Single family та інші типи на місці.
- Запит: GET /api/leads без multifamily=2-story.
- БД: —

## TC15 · P2 · AC3 — зберегти фільтр без жодних параметрів після очищення сміття
- Хто: покупець; URL лише з ?page=2&sort_field=date
- Кроки: 1. Натиснути Save filter без вибору параметрів.
- Екран: фільтр не створюється з порожнім query (повідомлення/кнопка неактивна) або створюється без сміттєвих ключів.
- Запит: якщо йде POST — query без page/sort_*.
- БД: немає документа зі сміттєвими ключами.

## TC16 · P2 · AC6 — фільтр, у якого були лише retired sources, після міграції
- Хто: потрібен тестовий фільтр: source="YouTube Ads,Retargeting Leads", state=TX, notification_active=true
- Кроки: 1. Прогнати міграцію. 2. Відкрити Lead Feed → збережені фільтри.
- Екран: фільтр є, без Source, сповіщення вимкнені.
- Запит: GET /api/user_filters — query.state = TX, без source.
- БД: user_filters.query = {state:"TX"}, notification_active = false.

🟢 2-story: Sergey 03.11 — «прибирайте» (TC14).
