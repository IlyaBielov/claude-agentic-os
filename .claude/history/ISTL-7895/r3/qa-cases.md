# QA-кейси — ISTL-7895 (раунд r3, переплан: години за замовчуванням як BE)
Джерела: опис епіка · AC 9 і AC 22/23 ISTL-7896 (через коментарі) · коментарі Oleksii Tupota 30.10 і 01.11 (BE-1, BE-2, BE-5) · рішення людини r3 і retro-2 · макетів немає

## TC1 · P1 · AC9 — вмикання warm transfer префілить справжній телефон власника
- Хто: адмін з `users_list` і `subscriptions_update`. Покупець з телефоном профілю +14774347377 і програмою без `warm_transfer.phone` (на dev такий акаунт може бути відсутній).
- Кроки: 1. Відкрити `/auto-match/<id>` → Settings. 2. Увімкнути «Enable warm transfers». 3. Поле «Receiving phone» не чіпати. 4. Save.
- Екран: після кроку 2 «Receiving phone» = «+14774347377», поле можна редагувати. Слова «locked» ніде нема. Save активний. Після Save успіх.
- Запит: `GET /api/subscriptions/id/:id` віддає `user.phone: "locked"`. Далі рівно один `GET /api/users/sensitive/<userId>?type=phone` → `{ value }`. На Save йде `PATCH /api/subscriptions/<id>/warm-transfer` з `{ enabled: true, phone: '+14774347377', topup_only }`.
- БД: `subscriptions.<id>.warm_transfer.phone = '+14774347377'`, `warm_transfer.enabled = true`.

## TC2 · P1 · AC9 — для програми зі збереженим телефоном запиту розкриття нема
- Хто: адмін як у TC1. Програма з уже збереженим `warm_transfer.phone`, наприклад +15551234567, а warm transfer вимкнений.
- Кроки: 1. Відкрити Settings програми. 2. Увімкнути «Enable warm transfers».
- Екран: поле «Receiving phone» = збережений +15551234567, телефон профілю не підставляється.
- Запит: не йде `GET /api/users/sensitive/...`.
- БД: —.

## TC3 · P1 · AC9 — адмін ввів телефон сам, розкриття не перетирає його
- Хто: адмін як у TC1, `user.phone === 'locked'`.
- Кроки: 1. Ввести +12125550100 у «Receiving phone» (за потреби тоглом off/on). 2. Увімкнути тогл. 3. Save.
- Екран: у полі лишається +12125550100.
- Запит: `GET /api/users/sensitive/...` не йде, бо поле не порожнє. `PATCH /api/subscriptions/<id>/warm-transfer` з `phone: '+12125550100'`.
- БД: `warm_transfer.phone = '+12125550100'`.

## TC4 · P2 · AC9 — помилка маршруту розкриття
- Хто: адмін як у TC1. Відповідь `GET /api/users/sensitive/<userId>?type=phone` підміняється на 403 або 500 (DevTools override).
- Кроки: 1. Увімкнути «Enable warm transfers».
- Екран: поле порожнє, слова «locked» нема, Save заблоковано до валідного номера.
- Запит: один `GET /api/users/sensitive/<userId>?type=phone` з помилкою, без повторів. `PATCH` не йде.
- БД: —.

## TC5 · P2 · AC9 — телефон профілю не «locked»
- Хто: користувач, у якого `GET /api/subscriptions/id/:id` повертає справжній номер, а не `locked`. Для адміна з правами `users_list` таке можливе; перевірити, чи є такий на dev.
- Кроки: 1. Увімкнути тогл.
- Екран: поле префілиться номером із відповіді.
- Запит: `GET /api/users/sensitive/...` не йде.
- БД: —.

## TC6 · P1 · AC22/23 — адмін бачить години AutoConnect покупця
- Хто: адмін з `subscriptions_update`. Покупець з AutoConnect-налаштуваннями, наприклад timezone America/Chicago, 9:00–18:00, пн–пт.
- Кроки: 1. Відкрити `/auto-match/<id>` програми цього покупця. 2. Знайти рядок годин дзвінків у діалозі/блоці warm transfer (новий рядок BE-1).
- Екран: рядок годин видно (раніше був схований). Показано 9:00 AM – 6:00 PM (America/Chicago), Mon–Fri, без слова «default». Підказка не веде на глобальне налаштування вікна.
- Запит: `GET /api/v2/user/admin/auto-connect-preferences/<userId>` -> `{ timezone, work_hours_start, work_hours_end, work_days }`. Одне завантаження без повторів.
- БД: — (лише читання).

## TC7 · P1 · AC22/23 — адмін: покупець без AutoConnect prefs, таймзона профілю є
- Хто: адмін. Покупець без AutoConnect-налаштувань, у профілі timezone, наприклад America/New_York (на dev акаунт може бути відсутній).
- Кроки: 1. Відкрити програму цього покупця. 2. Подивитись рядок годин.
- Екран: «8:00 AM – 9:00 PM (America/New_York), every day — default». Тексту «not set yet» нема. Години не 9–18 і не вигадані.
- Запит: `GET /api/v2/user/admin/auto-connect-preferences/<userId>` -> 200 з порожнім тілом (null). Таймзона береться не з цього запиту, а з профілю власника програми (user.timezone у відповіді програми); окремого запиту профілю нема.
- БД: —.

## TC8 · P1 · AC22/23 — покупець бачить дефолт на своїй картці програми
- Хто: покупець (не адмін) без AutoConnect-налаштувань, у профілі timezone America/Los_Angeles, програма з warm transfer on.
- Кроки: 1. Відкрити картку програми AutoMatch (read-only блок warm transfer). 2. Подивитись рядок годин.
- Екран: «8:00 AM – 9:00 PM (America/Los_Angeles), every day — default» замість «not set yet». Підказка «Change them in My Profile → AutoConnect.» лишається лише коли GrowthBook auto-connect = on; при off підказки нема.
- Запит: власний маршрут покупця на AutoConnect prefs (не адмінський `/user/admin/...`) -> null. Таймзона береться з профілю (user.timezone) без додаткових запитів.
- БД: —.

## TC9 · P1 · AC22/23 — покупець без prefs і без таймзони профілю (адмін і покупець)
- Хто: адмін, потім покупець. Покупець без AutoConnect-налаштувань і без timezone у профілі (на dev такого акаунта може не бути; інакше підміна відповіді в DevTools: `user.timezone` = null/порожньо).
- Кроки: 1. Відкрити програму як адмін. 2. Відкрити картку як покупець.
- Екран: як BE (buyerHours: «open all day», 0–24 щодня, UTC): рядок «any time» (або еквівалент «any time, every day»), без «8:00 AM – 9:00 PM» і без «not set yet», без підстановки таймзони браузера.
- Запит: GET prefs -> null, інших запитів нема.
- БД: —.

## TC10 · P2 · AC22/23 — prefs непридатні (як BE): дефолт, не «битий» рядок
- Хто: адмін. Покупець, у якого prefs є, але непридатні за BE: невалідна timezone, порожні work_days або work_hours_end <= work_hours_start (дані можна підмінити відповіддю GET), timezone профілю America/Denver.
- Кроки: 1. Відкрити програму.
- Екран: як для «без prefs»: «8:00 AM – 9:00 PM (America/Denver), every day — default». Без NaN, порожніх годин чи «0:00 – 0:00».
- Запит: GET `/api/v2/user/admin/auto-connect-preferences/<userId>` з такою відповіддю.
- БД: —.

## TC11 · P2 · AC22/23 — помилка маршруту годин
- Хто: адмін. Відповідь GET годин підміняється на 400/500.
- Кроки: 1. Відкрити програму.
- Екран: сторінка працює, налаштування й Save доступні. Рядок годин не ламає екран і не показує вигаданих годин, за рішенням review 01.11 лишається «not set yet» саме при збої (не плутати з відсутніми prefs, де тепер дефолт).
- Запит: GET з помилкою, решта запитів без змін, без повторів.
- БД: —.

## TC12 · P2 · AC22/23 — права: адмінський маршрут годин лише для адміна
- Хто: адмін без `subscriptions_update`; покупець у своєму кабінеті.
- Кроки: 1. Відкрити програму (адмін) або read-only блок (покупець).
- Екран: у адміна без права рядок годин прихований. Покупець бачить власні години (або дефолт з TC8).
- Запит: у покупця і в адміна без права нема `GET /api/v2/user/admin/auto-connect-preferences/...`.
- БД: —.

## TC13 · P2 · AC20 — регресія: часткове збереження показує модалку
- Хто: адмін. Відповідь `PATCH /api/subscriptions/<id>/warm-transfer` підміняється на помилку (Callr не дав номер); основне оновлення програми проходить.
- Кроки: 1. Змінити будь-яке поле програми й увімкнути тогл. 2. Save.
- Екран: модалка помилки каже, яка частина збережена, а яка ні. Повідомлення «updated» без застережень нема. Атомарності у v1 нема (Oleksii 01.11, BE-3).
- Запит: основний запит оновлення програми успішний, `PATCH /api/subscriptions/<id>/warm-transfer` з помилкою.
- БД: основні поля програми збережені, `warm_transfer.enabled` без змін.
