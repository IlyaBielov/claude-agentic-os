# План — ISTL-7939
Смуга: S — дельта 2 файли (до 4, якщо відповідь на питання 2 змінить рядки стану), нового екрана нема. Основний обсяг (21 файл) уже в коміті `e419fed51`.

Шляхи: FE = `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7939/` (далі `src/app/…`) · BE = `/home/ilya/WebstormProjects/ispeedtolead/ispeedtolead-be/` (далі `be/…`; локальний чекаут на гілці `dev`, PR #994 у ньому є).

## Розуміння
- Що змінюється для користувача: адмін на сторінці AutoMatch-програми (блок warm transfer) має тогл «Limit regular sales» і число «Regular leads between warm transfers» (0 = лише warm transfer); під числом бачить, скільки звичайних лідів програма вже взяла і чи вони на паузі. У налаштуваннях (AutoMatch → Warm transfer) є «Regular-sales limit timeout, minutes». Покупець нічого з цього не бачить.
- Гілка вже має (`git.md`: CONTINUE, 1 коміт `e419fed51`, rebase на `origin/main`): усе з AC11–AC15 і юніти AC16 — тогл, поле, валідацію, payload, рядки стану, поле таймауту, назву причини. Минуле рев'ю — PASS 16/19 на моках, 3 BLOCKED через BE не в dev.
- Що нове з того часу: (1) BE PR #994 у dev — контракт нижче звірено з кодом dev, розбіжностей з FE не знайдено; (2) на dev з'явився рядок `warm_transfer_quota_timeout_minutes = "4320"`, `public: false` (читання `stl-dev.settings` 11.11) — поле таймауту тепер видно без мока; (3) rebase приніс з main поле «Caller ID» у той самий рядок налаштувань — тепер там три поля в сітці на два; (4) коментар C1 (Oleksii Tupota, 10.11): при ліміті 0 таймаут не діє.
- Дельта цього плану: відступ для третього поля в налаштуваннях (AC14) · C1 — код уже поводиться так, як BE на dev, лишається питання продукту · перевірка кейсів на справжньому BE.
- Входи тікета: `/auto-match/:id` → `AutoMatchSubscriptionComponent` (`src/app/core/components/main/main.routes.ts:391-396`; `/subscription/:id` — redirect, `:379`) → `app-subscription2-admin` (`src/app/pages/auto-match-subscription/auto-match-subscription.component.html:11-13`) → `app-warm-transfer-program-fields` (`src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.html:198-208`). `/settings` → `settings.component.html:31-35` → `fpm-settings.component.html:184-188` → `app-warm-transfer-settings`.
- Чого не робимо: AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC9, AC10 (логіка продажу — BE; сам таймаут восьмого критерію теж рахує BE — FE лише показує дату, крок C1) · per-buyer і окреме право — гейт плану 10.11: «Роби як каже Сергій» · AC15 — лише назва «Regular sales limit used up» у словнику, сторінку ліда й раунди не чіпаємо (гейт плану 10.11; причина на замовлення не пишеться — `be/modules/warm_transfer/warm_transfer.enums.js:42-43`) · формат дати паузи — як на сторінці програми (гейт дослідження 10.11; у профілі адміна абревіатура `EST`, читання `stl-dev.users` 11.11) · неблокуючі нотатки рев'ю (aria-live на рядках стану, коментар над `quotaTimeoutAvailable`) · відкриті BE-пункти 1–6 з коментаря 10.11 — на поля й тексти FE не впливають.
- Суперечності: Sergey Maystrenko (опис, 02.11, AC8) — після 4320 хв без зарахованого warm transfer звичайні ліди відновлюються, ліміт 0 не виключено ↔ Oleksii Tupota (коментар 10.11, «team lead's decision on 2026-11-09») — при ліміті 0 таймаут не діє, пауза до зарахованого warm transfer; сам просить підтвердження продукту. BE на dev зроблено за другим (`be/modules/warm_transfer/warm_transfer.quota.js:48-49`).

## Контракт FE↔BE
| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| `GET /api/subscriptions/id/:id` (адмін; на `/auto-match/:id` іде двічі — сторінка і форма) | — | `200 { …, "warm_transfer": { "enabled": true, "phone": "+18147079522", "topup_only": false, "regular_limit_enabled": true, "regular_limit": 2, … }, "regular_limit_state": { "limit": 2, "count": 1, "paused": false, "paused_until": null } }`; пауза: `{ "limit": 2, "count": 2, "paused": true, "paused_until": 1794000000000 }` (мс; на паузі `count` = `limit`); ліміт 0: `{ "limit": 0, "count": 0, "paused": true, "paused_until": null }` — дати нема ніколи | `regular_limit_state: null` — ліміт або WT вимкнено, platform total не задано, BE не зміг прочитати стан (не 500) · стара програма: полів `regular_limit*` нема (dev, `6ae5ccaf8f51923e0f6815d9`: `warm_transfer: { enabled: false, topup_only: false }`) → FE підставляє `false` / `0` · без `subscriptions_list`: ключа й полів ліміту нема | `be/modules/autobuy/autobuy.controller.js:505-520`, `:156-174`; `be/modules/warm_transfer/warm_transfer.quota.js:46-49`, `:57-58`, `:104-116`; `be/modules/warm_transfer/warm_transfer.enums.js:45-47` |
| `PATCH /api/subscriptions/:id/warm-transfer` | `{ "enabled": true, "phone": "+18147079522", "topup_only": false, "regular_limit_enabled": true, "regular_limit": 2 }` | `200 { …програма без populate…, "regular_limit_state": { "limit": 2, "count": 0, "paused": false, "paused_until": null } }` — зберігає обидва поля; відлік починається заново, коли ліміт увімкнули, змінили число або знову ввімкнули WT; `regular_limit` не надіслано → лишається збережене число | `400 { "status": 400, "message": "Enter a whole number, 0 or more.", "type": "warm_transfer_regular_limit_invalid", "field": "regular_limit" }` на `-1`, `1.5`, `""`, `null`, `"2"` (рядок) — перевіряється першим і навіть коли `regular_limit_enabled: false`; нічого не збережено · `403` без ролі admin + `subscriptions_update` | `be/modules/warm_transfer/warm_transfer.program.js:24-28`, `:37-42`, `:87-113`; `be/modules/warm_transfer/warm_transfer.quota.js:97-101` |
| `PATCH /api/subscriptions/:id` (другий запит того самого Save) | як сьогодні; BE викидає з тіла все `warm_transfer*` | `200` програма без `regular_limit_state` | падає після успішного WT → «Warm transfer settings were saved, but the other program fields were not: …»; стан ліміту вже взято з відповіді WT | `be/modules/autobuy/autobuy.controller.js:856-877`, `:519` (єдине місце, що додає стан); `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts:415-436` |
| `GET /api/settings/admin` | — | `[ …, { "_id": "6af32d6a81cf14198cb7bc35", "slug": "warm_transfer_quota_timeout_minutes", "value": "4320", "public": false } ]` — справжній рядок dev | рядка нема → поля нема, контрол вимкнений і не блокує Save · `403` без `settings_managing` | `be/controllers/settings.js:131-149`; `be/scripts/seedWarmTransferSettings.js:21`; `src/app/pages/admin/settings/settings.component.ts:160-162`, `:199-202` |
| `PATCH /api/settings/:id` | `{ "value": 4320 }` (число; `public` не шлемо) | `200`; у БД `value: "4320"` — BE приводить до рядка | `400 { "message": "warm_transfer_quota_timeout_minutes: must be a whole number of minutes above 0" }` на `""`, `0`, `-5`, `1.5`, `"abc"` | `be/modules/warm_transfer/warm_transfer.settings.js:28-35`; `be/controllers/settings.js:204-223`; `src/app/pages/admin/settings/settings.component.ts:475-488` |

`POST /api/settings` для таймауту не йде: без рядка контрол вимкнений (`src/app/pages/admin/settings/settings.store.ts:423-426`).

## Хто ще це використовує
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| глобальний `.form-row.form-row-2` (`src/styles.scss:155-166`) | `fpm-settings.component.html:11,32,129,156`; `subscription2-admin.component.html:25,42,84,105` та інші форми | не чіпаємо — відступ іде у власний BEM-елемент `warm-transfer-settings` |
| `regularLimitLines` (`src/app/core/services/warm-transfer/warm-transfer.utils.ts:66`) — лише якщо відповідь на питання 2 «показувати 0 of 0» | `warm-transfer-program-fields.component.ts:101` | міняємо разом з функцією — за відповіддю |
| | `warm-transfer.utils.spec.ts:768-772` | міняємо очікування — за відповіддю |
| зроблене в коміті (модель, `normalizeProgramWarmTransfer`, тип `updateWarmTransfer`) | `automatch-program-card.component.ts:58`, `warm-transfer.service.ts:43` | не чіпаємо — у дельті не змінюється; картка покупця нових полів не читає |
| `WARM_TRANSFER_SKIP_REASON_LABELS`, `WARM_TRANSFER_SETTING_SLUGS` | `search-filters.constant.ts:184`; `settings.component.ts:75,478` | не чіпаємо — нова назва й slug таймауту свідомо поза ними |

## Кроки
### AC11, AC12, AC13, AC15, AC16 — уже в коміті, коду не міняємо
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.{ts,html}`, `subscription2-admin.component.ts:113-141`, `:401-439`, `src/app/core/services/warm-transfer/warm-transfer.{utils,copy}.ts` — звірено з BE на dev: число йде числом і лише коли поле видно (`…fields.component.ts:184-198`), 400 `regular_limit` стає текстом під полем (`:175-177`), стан береться з `getById` на `_id` і з відповіді PATCH (`subscription2-admin.component.ts:117-141`, `:415-417`).
- Стани: порожньо — стара програма без полів → тогл вимкнено, 0; `regular_limit_state: null` → рядків нема · завантаження — рядки з'являються після відповіді `getById`; Save під `formLoad` · помилка BE — 400 → текст BE під полем, решта полів не збережена; `getById` упав → рядків нема, форма працює · мобілка — ≤ 767 одна колонка (`…fields.component.scss:29-32`) · роль/флаг/гість — форма лише з `subscriptions_update`; coupon-club блоку не має (`subscription2-admin.component.html:198`); власнику BE полів не віддає · повернення на крок — WT вимкнули → тогл, поле й рядки зникають, число не шлемо; ліміт вимкнули → число лишається в полі й у БД. Тут уже ламалося (ISTL-7895 R4 — збереження двома запитами): WT іде першим, його відмова лишає все незбереженим; якщо другий запит упав — окреме повідомлення, а стан ліміту вже з відповіді WT · клавіатура — тогл Space, поле Tab; літери в `type=number` дають порожнє → помилка.

### C1, AC8 — ліміт 0: пауза без дати (FE показує дату, лише коли BE її віддає)
- Коду не міняємо: при `paused_until: null` форма показує «Regular leads paused until a warm transfer» без дати (`src/app/core/services/warm-transfer/warm-transfer.utils.ts:80-90`), при ліміті 0 рядка лічильника нема (`:72`). Якщо продукт вирішить, що таймаут діє і при 0, BE почне віддавати дату — FE покаже її без змін. Підказка під полем лишається дослівно з тікета: про таймаут вона каже лише для N.
- Стани: порожньо — `null` → рядків нема · завантаження — як AC13 · помилка BE — як AC13 · мобілка — текст переноситься в колонці · роль/флаг/гість — лише адмін · повернення на крок — після Save з числом 0 рядок паузи з'являється з відповіді PATCH без перезавантаження · клавіатура — не стосується (текст). Чи показувати «0 of 0…» і чи лишати текст без дати — питання 2.

### AC14 — таймаут у налаштуваннях: третє поле в рядку після rebase
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.html:2` — рядок `form-row form-row-2` тепер має Price, Caller ID і таймаут. На ≥ 992 це flex з переносом без вертикального проміжку (`src/styles.scss:155-166`), усі три поля з `subscriptSizing="dynamic"`, тож таймаут переноситься під Price і стає впритул до його підказки. Додати рядку власний клас `warm-transfer-settings__row`.
- `…/warm-transfer-settings.component.scss` — `&__row { row-gap: 20px; }` (px; той самий крок, що `&__row` у `warm-transfer-program-fields.component.scss:11-13`).
- Решта (контрол, валідатори, помилки, прокидання входів) — у коміті, без змін.
- Стани: порожньо — рядка налаштування нема → поля нема, Save інших налаштувань працює · завантаження — як сьогодні (`isLoading`) · помилка BE — 400 → текст BE під рядком (`…component.html:54-62`) + наявна модалка «The server rejected these settings» (`settings.component.ts:499-508`) · мобілка — < 992 рядок не flex, поля йдуть стовпчиком, як Price і Caller ID на main; відступ перевірити на екрані · роль/флаг/гість — сторінка лише для `settings_managing` · повернення на крок — після відмови BE в полі лишається введене до перезавантаження, як у Price · клавіатура — Tab: Price → Caller ID → таймаут.

## Тексти з тікета
| AC | Де на екрані | Дослівно |
|---|---|---|
| AC12 | тогл у блоці warm transfer | `Limit regular sales` — є, `warm-transfer.copy.ts:26` |
| AC12 | підпис поля | `Regular leads between warm transfers` — є, `:27` |
| AC12 | підказка під полем | `0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer or the timeout passes.` — є, `:28-29` |
| AC12 | помилка BE під полем | `Enter a whole number, 0 or more.` (текст BE, `be/modules/warm_transfer/warm_transfer.program.js:40`) — є, `:30` |
| AC13 | рядок під підказкою | `X of N regular leads since the last warm transfer` — є, `:31` |
| AC13 | рядок паузи | `Regular leads paused until a warm transfer or <date, time>` — є, `:32` |
| AC14 | підпис поля в налаштуваннях | `Regular-sales limit timeout, minutes` — є, `:34` |
| AC14 | відмова BE | `warm_transfer_quota_timeout_minutes: must be a whole number of minutes above 0` — показуємо як прийшло |

Не з тікета, вже в коді: `Regular leads paused until a warm transfer` (пауза без дати — питання 2) · `Regular sales limit used up` (гейт плану 10.11) · `Enter a whole number of minutes above 0`.

## Дизайн
| AC | Екран | Елемент | Що змінюється на екрані | Макет |
|---|---|---|---|---|
| AC14 | settings-wt (нема в `shots.json`, знімка «before» нема) | `.warm-transfer-settings .form-row` | третє поле «Regular-sales limit timeout, minutes» стоїть другим рядком під Price, на пів ширини, з відступом 20px від підказки Price | макета нема — за полем Price |
| AC13 | program-wt | `.warm-transfer-program-fields__controls` | лише якщо відповідь на питання 2 «показувати»: при ліміті 0 над рядком паузи з'являється «0 of 0 regular leads since the last warm transfer» | макета нема |
- Ширини: 1280 — блок програми в дельті не змінюється (знімки `design/shots/before|after/program-wt--default--1280.png` відрізняються лише тоглом «Limit regular sales» під «Top-up only») · ≤ 767 — одна колонка; рядка `mobile:` у `design.md` нема.
- Рядок `design.md` «показується у warm-transfer-admin-details» хибний: причина на замовлення не пишеться.

## Тести
- AC11 ★ unit (є): `warm-transfer-program-fields.component.spec.ts:682` — WT вимкнено → тогла й поля нема, числа в payload нема, прихована хибна цифра не блокує форму.
- AC12 ★ unit (є): той самий spec `:695-774` — поле з 0, число числом, `-1` / `1.5` / порожнє невалідні, 400 під полем. «Вимкнення зберігає число» (лишається як є) ★ unit (є) `:741`. QA: у запиті `regular_limit_enabled: true, regular_limit: 0` числом, одним PATCH warm-transfer; у БД програми ті самі значення.
- AC13 ★ unit (є): `warm-transfer.utils.spec.ts:743-777`. QA: «1 of 2…», пауза з датою — лише з моком GET: на dev жодної програми з увімкненим лімітом і продажами нема (`stl-dev.subscriptions`, 11.11).
- C1, AC8 ★ unit (є): `warm-transfer.utils.spec.ts:768` (і рядок паузи з датою, коли BE її віддав — `:743-777`) — ліміт 0 → лише рядок паузи без дати; очікування змінюється за відповіддю на питання 2. QA: після Save з 0 рядок паузи без «Invalid Date» / «null».
- AC14 ★ unit (є): `warm-transfer-settings.component.spec.ts:157-199`. QA: на dev без мока — три поля, таймаут 4320 не впритул до підказки Price; зміна значення → `PATCH /api/settings/6af32d6a81cf14198cb7bc35` з `{ "value": <число> }`; 0 / -5 / 1.5 / порожнє — запит не йде.
- AC15 ★ unit (є): `warm-transfer.utils.spec.ts:256`; на екрані показати нічим (причина не доходить до замовлення).
- AC16 ★ — це юніти AC12 і AC14.

## Рішення
- Зроблене не переписуємо: звірка з BE на dev розбіжностей не дала; дельта — лише розкладка рядка налаштувань.
- Відступ — власним BEM-елементом, а не правкою глобального `.form-row-2`, яким користуються інші форми.
- Поле таймауту й далі ховається, коли рядка налаштування нема: на проді його створює seed з деплою BE.
- Стан ліміту форма тримає сама (свій `getById` + відповідь PATCH), зі стора не читає — стор на `/auto-match/:id` переписують відповіді без стану.

## Measurement
measure: not needed — стиль одного компонента й поля в адмін-формах, перший екран не зачеплено (`.claude/rules/flow-measurement.md`).

## Open questions
- Вирішено на гейті 2026-11-11: таймаут при ліміті 0 — як Олексій (таймаут не діє, пауза до зарахованого warm transfer; BE на dev так і працює); FE без змін, дату показуємо лише коли BE її віддає. Продукту — повідомити.
- Вирішено на гейті 2026-11-11: при ліміті 0 — один рядок «Regular leads paused until a warm transfer», без «0 of 0 …»; код і `warm-transfer.utils.spec.ts:768` без змін.
- Ivan vs Serhii і назва причини у фільтрі /orders — гейт плану 2026-11-10.
