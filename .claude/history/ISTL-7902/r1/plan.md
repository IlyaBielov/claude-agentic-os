# План — ISTL-7902
Смуга: M — ~10 файлів (інтерфейс, utils + spec, copy, WT-картка ts/html/scss + spec, order-edit ts/html), нового екрана нема

## Розуміння
- Що змінюється для користувача: у деталях ліда MyCRM на вкладці Warm transfer, під «What the call returned», з'являється блок «Call recording» з аудіоплеєром і транскриптом розмови (той самий вигляд, що зараз у Info → Call records). Якщо записів кілька (до 3 спроб) — по плеєру на кожен, у порядку надходження. Адмін бачить той самий блок у тій самій картці (над таблицею спроб). У Info → Call records лишаються лише записи проксі-дзвінків; запис warm transfer там більше не дублюється.
- Пізній запис: FE нічого не опитує — запис показується при наступному відкритті ліда / перезавантаженні; статус, гроші й SMS FE не чіпає (жодного запиту на запис).
- Чого не робимо: не чекаємо BE-поле у `attempts` (рішення 04.11 — розділяємо `callr_actions.source`); не захищаємо прямий URL запису (публічний Uploadcare-лінк — як і для проксі-дзвінків сьогодні, зона BE); не чіпаємо адмінську сторінку ліда `pages/leads/lead-edit` (там Call records показують усі записи, як і було); не додаємо polling; записи без `source` (старі) лишаються в Info.
- Суперечності: Sergey Maystrenko (опис, 26.10): плеєр «у деталях ліда MyCRM і в адмінці» vs Karmanov Artem (коментар 04.11): записи мають бути «в розділі варм трансферу». Закрито рішенням людини 04.11 (`research.md` user-context): блок Warm transfer, записи розділяти за `callr_actions.source`. Context («buyers and support») vs AC3 («buyer and admins») — один автор; код віддає записи власнику або адміну (`controllers/orders.js:2120-2123`), FE це не змінює.

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `GET /api/orders/:id` | читає `callr_actions[]`: `_id`, `transcription`, `transcription_link`, `date_created`, `call_data` (адмін), **`source`** (`proxy_phone` \| `warm_transfer`) | віддає лише власнику ордера або адміну; інакше 403 | `ispeedtolead-be/controllers/orders.js:2120-2123, 2171-2174, 2186-2187` |
| те саме | не-адмін | лише записи з `transcription != null`, без `call_data` і `ai_response`; сортування `date_created` asc → покупець бачить запис тільки після `transcription_ready` від Callr | `ispeedtolead-be/modules/callr_actions/callr_actions.controller.js:15-22` |
| те саме | `source` | поле є на `origin/dev` BE: коміт 00a17753b (Oleksii Tupota, 04.11 15:35) — `callr_action.schema.js` `source` enum, default `proxy_phone`, WT-записи мітить `warm_transfer`; локальний чекаут `dev` відстає (422 коміти). На stl-dev 0 документів `callr_actions` із `source` (04.11), запис ордера 6aea0276e13aaa5cfe10b009 (`_id 6aea02fd7b15fde063e2016d`, 03.11) — без `source` → старі записи не бекфілено | `git -C ispeedtolead-be show origin/dev:modules/callr_actions/callr_action.schema.js:39-44` · stl-dev |
| `GET /api/v2/auto-connect/admin/warm-transfer/order/:id` | адмін: `attempts[]` без поля запису | без змін | `warm-transfer.model.ts:67-84`, `warm-transfer.service.ts:29-31` |
| `GET https://ucarecdn.com/<uuid>/` | `<audio src>` з `transcription_link` | публічний файл Uploadcare, без авторизації | рядок stl-dev вище; `callr_actions.controller.js:110-131` |
| записи | нічого не шле: POST/PUT на запис нема | — | — |

## Кроки
### AC1 — запис у блоці Warm transfer (покупець і адмін)
- `src/app/core/interfaces/callr-action.interface.ts` — `CALLR_ACTION_SOURCE = { proxyPhone: 'proxy_phone', warmTransfer: 'warm_transfer' } as const`, тип `TCallrActionSource`, поле `source?: TCallrActionSource` в `ICallrAction`.
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts` — `splitCallRecords(actions: readonly ICallrAction[]): { warmTransfer: ICallrAction[]; other: ICallrAction[] }` — `source === 'warm_transfer'` → `warmTransfer`, усе інше (включно з відсутнім `source`) → `other`; порядок збережено.
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts` — `recordingsTitle: 'Call recording'` (у стилі `analysisTitle`).
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.ts` — `recordings = computed(() => splitCallRecords(this.order().callr_actions ?? []).warmTransfer)`; `imports` + `CallRecordsComponent` (`@components/call-records/call-records.component`).
- `…/warm-transfer-result.component.html` — після блоку analysis, усередині `@if (shown())`: `@if (recordings().length)` → `<div class="warm-transfer-result__recordings" data-testid="warm-transfer-recordings">` з `<p class="warm-transfer-result__label">{{ copy.recordingsTitle }}</p>` і `@for (record of recordings(); track record._id) { <app-call-records class="warm-transfer-result__recording" [callrAction]="record" /> }`. Без запису — секції нема (TC8). Адмін: та сама секція над `app-warm-transfer-admin-details`.
- `…/warm-transfer-result.component.scss` — `&__recordings { margin-top: 16px; padding-top: 16px; border-top: 1px solid #e2e4e9; }`, `&__recording { display: block; } &__recording + &__recording { margin-top: 12px; }` (px, той самий блок).
### AC1 — Info → Call records без WT-записів
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts` — `proxyCallRecords = computed(() => splitCallRecords(this.currentOrder()?.callr_actions ?? []).other)`.
- `…/order-edit.component.html:676-691` — `@if (proxyCallRecords().length)` і `@for (callrAction of proxyCallRecords(); track callrAction._id)` замість `currentOrder()?.callr_actions` / `track $index`.
### AC2 — пізній запис не змінює статус / гроші / SMS
- FE-коду нема: жоден із кроків не шле запитів; доводиться QA-кейсом.
### AC3 — лише покупець і адміни
- FE-коду нема: плеєр живе в ордері, який BE віддає лише власнику або адміну (`orders.js:2120-2123`); адмінський вигляд — та сама картка з `admin=true` (`order-edit.component.html:650-659`).

## Тести
- AC1 ★ unit: `src/app/core/services/warm-transfer/warm-transfer.utils.spec.ts` — `splitCallRecords`: `warm_transfer` → warmTransfer; `proxy_phone` і без `source` → other; порядок збережено. `…/warm-transfer-result.component.spec.ts` — ордер з 2 WT-записами + 1 proxy → 2 `app-call-records` у `warm-transfer-recordings`; без WT-записів — секції нема; покупець і адмін | QA: TC1, TC2, TC8, TC9
- AC1 (пізній запис) ★ QA: TC3 (unit не доводить — дані BE)
- AC2 ★ QA: TC4 (у мережі FE жодного запиту, що пише)
- AC3 ★ QA: TC5, TC6, TC7

## Рішення
- Плеєр — наявний `app-call-records` (аудіо + транскрипт + дата): один компонент, той самий вигляд, що в Info; нового плеєра не пишемо.
- Запис без `source` лишається в Info — без евристик за номерами; WT-блок показує тільки `source === 'warm_transfer'`.
- Polling нема: AC каже «з'являється на ліді», не «наживо»; повторне відкриття ліда вже перечитує ордер.
- Скріншот «після» (ті самі ракурси, ордер 6aea0276e13aaa5cfe10b009): на dev його запис без `source`, тому поки BE не бекфілить — `page.route` на `GET /api/orders/6aea0276…` з `source: 'warm_transfer'` у записі; про мок сказати в рев'ю.
- Гілка: feature/ISTL-7895-warm-transfer-v1-ai-calls (рішення людини 04.11), без нової від main.

## Measurement
measure: not needed — логіка всередині однієї вкладки деталей ліда, first-load path не торкаємо.

## Open questions
- Старі записи без `source`: на stl-dev жоден `callr_actions` не має `source` (04.11), у т.ч. запис QA-ордера 6aea0276e13aaa5cfe10b009 (03.11). З планом він лишиться в Info, і WT-блок для Artem буде порожнім. Просимо Oleksii Tupota бекфілити `source` для записів WT-ордерів (рекомендую; FE тим часом показує «після» через мок) — чи приймаємо, що записи до деплою BE лишаються в Info?
- AC3 і прямий лінк: аудіо — публічний Uploadcare-URL (як і для проксі-дзвінків сьогодні): плеєр бачать лише власник і адмін, але той, хто має лінк, відкриє файл. Лишаємо як є (рекомендую — так працюють усі записи, окрема BE-задача за потреби) чи ставимо BE задачу на підписаний/проксований URL до релізу?
