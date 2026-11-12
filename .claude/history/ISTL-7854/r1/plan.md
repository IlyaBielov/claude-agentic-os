# План — ISTL-7854
Смуга: M — 6 файлів (5 коду + 1 spec), нового екрана нема; на один файл більше за межу S

## Розуміння
- Що змінюється для користувача: адмін бачить біля імені користувача ще одну іконку — Game Mode — коли підписка оплачена (`game_mode_end` у майбутньому, trial теж). При наведенні — «Game Mode subscriber». Іконка стоїть у ряду з Premium / Coupon Club / DealSpeed у кожній адмін-таблиці зі спільним іменем користувача. У модалці «Edit user» рядок Game Mode замість порожнього місця показує ту саму іконку.
- Іконка — `closer-academy` з `menu-icons`, тимчасово до мокапа (research gate, Ilya, 10.11). Час — логіка `hasGameModeAccess()` (state.md: `research settled`). Гілка від `origin/main`, конфлікт з ISTL-7708 розв'язує merge-to-dev (research gate, 10.11).
- Чого не робимо: BE; окремий значок для trial; фільтр Game Mode у Users; редизайн наявних іконок; `fa-gamepad` у підмножину FontAwesome не повертаємо. У таблицях, де BE не віддає полів підписок (Upsell orders, Subscription cancellations — `publicSelect`, `ispeedtolead-be/utils/userFields.js:394-422`), іконок підписок нема й сьогодні — так і лишається.
- Гілка: `decision: NEW`, комітів 0 — планується вся зміна.
- Суперечності:
  - Тікет (Sergey Maystrenko, 21.10): «ISTL-7708 FE In progress, branch does not touch these files yet», у модалці має бути та сама іконка, що біля імені. Факт: ISTL-7708 влитий у dev 28.10 (`.claude/history/ISTL-7708/r6/round.md:10-11`), і його мапа міняє `fas fa-gamepad` на `gamepad-2` (`.claude/history/ISTL-7708/r4/.work/review-bundle/sources/scripts/fa-icon-map.json:72`) — тобто в dev рядок модалки вже має іншу іконку, ніж обрана на research gate 10.11 (`closer-academy`). → Open question 1.
  - Тікет, AC4 («every admin table») проти «Out of scope: Backend changes» і «game_mode_end is already returned with the user in admin lists»: для власника компанії BE віддає `premium_end`, `coupon_club_end`, але не `game_mode_end` (`ispeedtolead-be/controllers/companies.js:47`). → Open question 2.
  - Slack 26.10 (Ilya): «ждать релізу рефакторингу» проти research gate 10.11 (Ilya): «робимо зараз» — та сама людина, новіше рішення; не питання.

## Контракт FE↔BE
Нових запитів нема — читаємо поле `game_mode_end` з відповідей, які таблиці вже отримують.

| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| `GET /api/users/all` (Users) | `?page=1&limit=24` | `200 { "docs": [{ "_id": "…", "name": "Dustin", "premium_end": 1790000000000, "game_mode_end": 1795000000000 }], "totalDocs": 1 }` — unix ms, віддає як є | помилка списку — як сьогодні · `game_mode_end: null` (default моделі) → іконки нема | `ispeedtolead-be/controllers/users.js:325`, `utils/userFields.js:267`, `models/User.js:421-424` |
| `GET /api/orders/all` (Orders) | `?page=1` | `docs[].user.game_mode_end: 1795000000000`; `docs[].user_from_company` — лише `_id name surname email image premium_end current_entity` | у `user_from_company` поля нема → іконки нема (як і Coupon Club / DealSpeed там) | `controllers/orders.js:105,566-575`, `utils/userFields.js:142,423-431` |
| `GET /api/transactions/all` (Transactions) | `?page=1` | `docs[].user.game_mode_end`, `docs[].admin.game_mode_end` | `user: null` → «User was removed», як сьогодні | `controllers/transactions.js:261-273`, `utils/userFields.js:142` |
| `GET /api/companies/all` (Companies) | `?page=1` | `docs[].owner` — `_id email name surname role premium_end coupon_club_end balance_*`, без `game_mode_end` | іконка Game Mode там не з'явиться ніколи, хоч Premium / Coupon Club є | `controllers/companies.js:41-48` → Open question 2 |
| Модалка «Edit user» | — | іконка в рядку статична, від відповіді не залежить | — | `users-edit.component.html:340-343` |

## Хто ще це використовує
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| шаблон `app-user-name` (нова іконка в блоці адміна) | 42 шаблони (55 вживань): `pages/admin/**` (users, transactions, logs, premiums, coupon-club-list, game-mode-subscription-list, companies, upsale-orders, …), `modules/properties/pages/**` | не чіпаємо хости — іконку дає сам компонент там, де у `user` є `game_mode_end` (AC4) |
| | `pages/my-leads/my-leads.component.html:223,264`, `pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.html:199`, `pages/issues/issues.component.html:79` — сторінки, які бачать і не-адміни | не чіпаємо, бо новий блок стоїть усередині наявного `@if (currentUser()?.role === 'admin')` (`user-name.component.html:14`) — AC5 |
| `UserNameModule.imports` (+ pipe, + `IconComponent`) | усі, хто імпортує `UserNameModule` | не чіпаємо, бо `exports` не міняється |
| `hasGameModeAccess` (`core/store/user.store.ts:33`) | `enter-game-mode-banner.component.ts:32`, `users-edit.component.ts:717`, `gms-details.component.ts:45`, `user.store.ts:37` | лише читаємо, функцію не міняємо |
| `.premium-label` (`src/styles.scss:1906`), `.user-label` (`user-name.component.scss:16`) | `user-name.component.html`, `users-edit.component.html`; `filters-label` має власний `.premium-label` | лише вживаємо, стилі не міняємо |
| `fas fa-gamepad` | єдине вживання — `users-edit.component.html:342` | прибираємо — AC7 |

## Кроки
### AC1–AC3 — іконка біля імені, тултіп, без іконки для порожнього чи минулого `game_mode_end`
- `src/app/shared/pipes/is-game-mode-subscriber/is-game-mode-subscriber.pipe.ts` (новий) — standalone pipe `isGameModeSubscriber`, `transform(user: IUser | null | undefined): boolean` повертає `hasGameModeAccess(user)` з `@core/store/user.store`. Без NgModule-обгортки (`code-angular-conventions.md`: нових NgModule не створюємо).
- `src/app/shared/components/user-name/user-name.module.ts` — в `imports` додати `IsGameModeSubscriberPipe` і `IconComponent` (`@ui/icon/icon.component`), як уже стоїть standalone `RefundRatePipe` (:25).
- `src/app/shared/components/user-name/user-name.component.html` — після блоку DealSpeed (:49), перед `isVip` (:50): `@if (user() | isGameModeSubscriber)` → `<span tooltip="Game Mode subscriber" class="user-label premium-label" data-testid="user-name-game-mode"><app-icon name="closer-academy" file="menu-icons" [size]="14" /></span>`.
- Стани: порожньо — `game_mode_end` null / нема / у минулому → іконки нема; `user` нема → «User was removed», як сьогодні · завантаження — не стосується (компонент малює переданого користувача) · помилка BE — не стосується, запитів не додаємо · мобілка — іконки в одному inline-ряду, переносяться як сьогодні · роль/флаг/гість — лише `role === 'admin'` · повернення на крок — pipe чистий: після Extend / Retrieve у модалці іконка в таблиці оновиться, коли рядок отримає новий об'єкт користувача, як Premium і Coupon Club сьогодні; поведінку не міняємо · клавіатура — іконка не фокусується, як інші мітки; Enter / Space на імені працюють як сьогодні.

### AC4 — усі адмін-таблиці зі спільним компонентом
- Змін у хостах нема (див. «Хто ще це використовує»). Users, Orders, Transactions отримують поле з BE (див. «Контракт»).
- Стани: порожньо — таблиця без рядків, як сьогодні · завантаження / помилка BE — не стосується · мобілка — як сьогодні · роль — адмін · повернення на крок — не стосується · клавіатура — не стосується. Таблиця Companies → Open question 2.

### AC5 — не-адмін іконку не бачить
- Новий блок усередині наявного `@if (currentUser()?.role === 'admin')` (`user-name.component.html:14`); окремої перевірки не додаємо.
- Стани: роль — buyer / wholesaler / agent / гість (`currentUser()` null) → іконки нема; решта — не стосується.

### AC6 — кілька підписок в одному ряду
- Та сама обгортка `.user-label` (`display: inline-block; margin: 0 2px`, `user-name.component.scss:16-19`), розмір 14px як у DealSpeed (:26-31). SCSS не міняємо; якщо на екрані іконка не стане на базову лінію — один рядок у `user-name.component.scss` за зразком `.dealspeed-label`.
- Стани: мобілка / вузька колонка — ряд переноситься, не обрізається, як сьогодні (`.user-name` має `min-width: 160px` лише від 1200px, :41-45); решта — не стосується.

### AC7 — рядок Game Mode у модалці «Edit user»
- `src/app/pages/admin/users/users-edit/users-edit.component.html:342` — `<i class="fas fa-gamepad premium-label"></i>` замінити на `<span class="inline-block premium-label"><app-icon name="closer-academy" file="menu-icons" [size]="14" /></span>` (svg в `app-icon` — `display: block`, тому потрібна inline-block-обгортка; `.inline-block` — наявна утиліта, `src/styles.scss:1923`; inline-стилів не додаємо).
- `src/app/pages/admin/users/users-edit/users-edit.component.ts:94-125` — додати `IconComponent` в `imports`.
- Стани: порожньо — іконка в рядку завжди, з підпискою чи без, як у Premium / Coupon Club · завантаження — `formLoad`, як сьогодні · помилка BE — не стосується · мобілка — діалог як сьогодні · роль — модалку відкриває лише той, хто має `users_update` (`user-name.component.ts:33`) · повернення на крок — після Extend рядок перечитується (`users-edit.component.ts:719-733`), іконка не змінюється · клавіатура — не стосується.

## Дизайн
| AC | Екран | Елемент | Що змінюється на екрані | Макет |
|---|---|---|---|---|
| AC1, AC2, AC6 | список Users (адмін) | `app-user-name .user-name__main` (новий `span.user-label.premium-label` після `.dealspeed-label`) | жовта іконка `closer-academy` 14px у ряду з іншими мітками; тултіп «Game Mode subscriber» | мокапа нема |
| AC4 | Orders, Transactions (адмін) | `app-user-name .user-name__main` (новий) | те саме | мокапа нема |
| AC7 | модалка «Edit user» | `.user-data__title .fa-gamepad` | порожнє місце → та сама жовта іконка 14px перед «Game Mode:» | мокапа нема |
- Ширини: 1280 — як сусідні іконки сьогодні · 390 — `design.md` нема, відповіді про мобілку нема; ряд переноситься як сьогодні.
- Скрін з тікета (`attachments/34226_image-20261021-081255.png`) показує ряд з короною і мітками біля імені, але рядка Game Mode модалки на ньому нема — еталоном не є.

## Тести
- AC1 ★ QA: адмін, Users — користувач з `game_mode_end` у майбутньому має іконку поруч з іншими
- AC2 ★ QA: наведення на іконку → «Game Mode subscriber»
- AC3 ★ unit: `src/app/shared/components/user-name/user-name.component.spec.ts` (новий) — адмін + `game_mode_end` null / у минулому → `[data-testid="user-name-game-mode"]` нема; у майбутньому → є
- AC4 ★ QA: та сама іконка в Orders і Transactions для того самого користувача
- AC5 ★ unit: той самий spec — `role: 'buyer'` і `currentUser = null` з майбутнім `game_mode_end` → іконки нема (браузером не довести: не-адмін не має сторінки з повним `user` у `app-user-name`)
- AC6 ★ QA: користувач з Premium + Coupon Club + Game Mode — усі іконки в одному ряду, верстка ціла
- AC7 ★ QA: «Edit user» — у рядку Game Mode іконка є, як у Premium / Coupon Club / DealSpeed

## Рішення
- Pipe — standalone, а не пара «pipe + NgModule» як у `is-coupon-club` (правило проєкту сильніше за «same style» у тікеті). `hasGameModeAccess` живе в `core/store/user.store.ts:33`, не в `user.model.ts`, як написано в тікеті.
- Колір — `.premium-label` (жовтий), бо цей клас уже стоїть на рядку Game Mode (`users-edit.component.html:342`) і на Premium / Coupon Club; розмір 14px як у DealSpeed. SCSS не чіпаємо.
- Місце іконки — після DealSpeed, перед Elite: далі від рядків корони, квитка і refund-alert, які ISTL-7708 переписав у dev, — менший конфлікт.
- Мерж у dev (merge-to-dev): у dev один спрайт і `file=` під lint-правилом (`.claude/history/ISTL-7708/r5/plan.md:75-76`) — у мерж-коміті прибрати `file="menu-icons"` з обох нових `app-icon`, звірити, що символ `closer-academy` є в `icons.svg` dev, рядок модалки — за відповіддю на Open question 1.

## Measurement
measure: not needed — одна inline-іконка з уже наявного спрайта, запитів і бандла не додає (`.claude/rules/flow-measurement.md`)

## Open questions
- Яка іконка лишається після мержу в dev? У dev рядок Game Mode модалки вже має `gamepad-2` від ISTL-7708 (влитий 28.10; доказ — мапа `fas fa-gamepad → gamepad-2`, саме дерево dev з гілки від main не видно), а research gate 10.11 обрав `closer-academy`; тікет (Sergey, 21.10) хоче одну іконку і біля імені, і в модалці. Варіанти: `closer-academy` в обох місцях (рекомендую — як скрізь у Game Mode; `gamepad-2` у спрайті dev стає зайвим і прибирається в мерж-коміті) або `gamepad-2` в обох (у спрайтах main її нема — до мержу гілка покаже порожнє місце).
- Таблиця Companies: BE віддає власнику `premium_end` і `coupon_club_end`, але не `game_mode_end` (`ispeedtolead-be/controllers/companies.js:47`) — іконки Premium / Coupon Club там є, Game Mode не буде. Лишаємо так (BE поза скоупом, рекомендую — і сказати Sergey / BE) чи чекаємо BE, щоб AC4 виконувався буквально?
- `design.md` нема: мокапа нема, дизайнер іконку не підтвердив, «before»-знімків нема. Іти без `/dev-design` (колір і розмір — як у сусідніх іконок) чи спершу зняти «before»?

## Критик
- pre-mortem: символ `closer-academy` у `src/assets/icons/menu-icons.svg` має `fill-opacity="0.4"` на 3 з 5 path — під `.premium-label` (#ffca00) у 14px іконка вийде блідою, а не суцільною, як корона чи квиток поруч (AC6, TC1/TC8).
