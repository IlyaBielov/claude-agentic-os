# План — ISTL-7895 (раунд r4, повернення 04.11)
Смуга: S — 6 файлів (1 модель, 1 шаблон, 3 spec-фікстури, 1 scss), нового екрана нема, повернення після QA.

## Розуміння
- Що змінюється для користувача:
  - Адмін у картці замовлення (блок «Admin» під warm transfer) далі бачить рядок «Callr <номер> · From <номер>», але тепер номери приходять з деталей дзвінка (GET admin/warm-transfer/order/:orderId), а не з самого замовлення. Поки дзвінок не стартував (BE віддає 404) — рядок показує «—» без «From», як сьогодні для замовлення без номера.
  - Адмін на /auto-match → Settings відкриває діалог «Admin settings» і прокручує його одним скролом: Save досяжний, зайвого другого скролбара нема.
- Чого не робимо: решта полів `order.warm_transfer` (outcome, reason, fee, total, paid_from, call, sms_*, settled_at, resolved_*), фільтри, earnings, resolve-роут, результат для покупця — без змін (user-context 04.11). Опис епіка і AC 22/23 в ISTL-7896 не правимо — вирішено в retro-2. Текст «No warm transfer on this order» при 404 — лишаємо як є, якщо людина не скаже інакше (Open question 1).
- Суперечності: нема (у цьому раунді один голос — контракт BE 3.11 і Artem/Мейс 04.11; суперечність опису епіка з коментарем 30.10 закрита у retro-2 і не стосується r4).

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId` | читає `callr_number: string`, `from_number: string \| null` (НОВІ) + наявні `buyer_hours`, `attempts` | віддає номери програми Callr і from-номер дзвінка; **до старту дзвінка → 404** | контракт BE 3.11 у `research.md` user-context; FE-клієнт `warm-transfer.service.ts:29-31`; 404 → `status: 'missing'` уже обробляється `warm-transfer-admin-details.component.ts:91-93`. BE-код — **не перевірено**: локальні `ispeedtolead-be` / `istl-monorepo` на `main`, `warm_transfer` там нема взагалі |
| `GET /api/orders/:id` (і список замовлень) | читає `order.warm_transfer` | більше НЕ шле `checked_at`, `callr_number`, `from_number` | контракт BE 3.11 (user-context); у FE поля є лише в `warm-transfer.model.ts:49,55,56` та в `…admin-details.component.html:24-27`; `.ts`-логіка їх не читає (grep по `src/`) |
| `GET /auto-connect/banner` (`from_number`) | `autoconnect-banner.component.ts:87`, `auto-connect.service.ts:19,51` | інша фіча (AutoConnect-банер), контракт не змінюється | не чіпаємо |

Наслідок для шаблону: номери живуть у `details()` (є лише у стані `ready`); у `loading` / `missing` / `error` рядок падає в `copy.eventsEmpty` ('—', `warm-transfer.copy.ts:95`) — це і є «наявний порожній стан».

## Кроки
### AC1 — номери адміна з admin details, старі поля геть
- `src/app/core/interfaces/warm-transfer.model.ts` — з `IOrderWarmTransfer` (рядки 47-61) прибрати `checked_at`, `callr_number`, `from_number`; в `IWarmTransferAdminDetails` (рядки 82-85) додати `callr_number: string; from_number: string | null;`.
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-admin-details/warm-transfer-admin-details.component.html` — рядки 22-28: `wt.callr_number || copy.eventsEmpty` → `details()?.callr_number || copy.eventsEmpty`; `@if (wt.from_number)` → `@if (details()?.from_number; as from)` і вивести `from`. Рядок лишається в `__head` (поза `@switch`), щоб при 404 показувався «—». `data-testid="warm-transfer-admin-callr"` зберегти.
- `…/warm-transfer-admin-details/warm-transfer-admin-details.component.spec.ts` — рядки 31-32 прибрати з фікстури `orderWarmTransfer`; у `getAdminDetails` (рядок 37) додати `callr_number`, `from_number` у відповідь.
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.spec.ts` — рядки 337-338 прибрати; `getAdminDetails` (рядок 343) доповнити тими ж полями.
- `…/order-edit/warm-transfer-result/warm-transfer-result.component.spec.ts` — рядок 33 (`checked_at`) прибрати; `getAdminDetails` (рядок 39) доповнити полями, бо тип тепер їх вимагає.

### AC2 — один скрол у діалозі «Admin settings» (/auto-match → Settings)
- `src/app/pages/auto-match-list/components/automatch-admin-settings-dialog/automatch-admin-settings-dialog.component.scss` — у `&__content` (рядки 31-34) прибрати `max-height: 90vh; overflow-y: auto` і поставити `max-height: none; overflow: visible` (перебиває дефолт MDC `.mat-mdc-dialog-content` 65vh/auto). Єдиним скрол-контейнером стає `.mat-mdc-dialog-surface` (висоту обмежує `maxHeight: '90vh'` панелі, `auto-match-list.component.ts:306`). `auto-match-list.component.ts` і `stl-material-dialog.scss` не чіпаємо.
- Перевірка в браузері за retro-3: eval — лише один із `.mat-mdc-dialog-surface` / `.automatch-admin-settings-dialog__content` має `scrollHeight > clientHeight + 1`; якщо після правки скролить ще й `.cdk-global-overlay-wrapper` (`stl-material-dialog.scss:33-36`, overflow: auto) — це той самий дефект з іншою парою, тоді додатково `overflow: hidden` для `.automatch-admin-settings-dialog-panel` у `stl-material-dialog.scss` за зразком `.voice-search-dialog` (рядки 29-31). Яка саме пара скролить зараз — не перевірено в браузері.

## Тести
- AC1 ★ unit: `warm-transfer-admin-details.component.spec.ts` — новий сценарій: `getAdminDetails` → `{ callr_number: '+15550001111', from_number: '+15550002222', … }` → у `[data-testid="warm-transfer-admin-callr"]` є номер і є «From»; `getAdminDetails` → `throwError(() => new HttpErrorResponse({ status: 404 }))` → у рядку «—» і «From» нема. Решта правок фікстур — компіляція (`fe-check tsc`). QA: TC на картку замовлення з warm transfer (ready → номери; 404 → «—»; на dev 404 ловиться або на замовленні до старту дзвінка, або мок `page.route` на admin-роут).
- AC2 ★ QA: кейс R5 з retro-3 — 1280×720, 1440×900, 390×844, warm transfer увімкнено з рядками помилок; eval scrollHeight/clientHeight по обох контейнерах, Save досяжний, × видно при відкритті. Unit-тест не доводить (jsdom не рахує CSS).

## Рішення
- Номери читаємо з `details()` прямо в шаблоні (один рядок), без нового `computed` — логіки нема, лише fallback на `copy.eventsEmpty`.
- Старі поля прибираємо з інтерфейсу повністю, не роблю їх optional: тип має відповідати контракту, інакше наступний spec знову підсуне мертве поле.
- Скрол: прибираю обмеження з внутрішнього контейнера, а не з панелі — панель (`maxHeight: '90vh'`) і padding поверхні спільні для всіх діалогів; правка лишається в BEM-блоці компонента. Ціна: кнопка × скролиться разом із контентом (вона у `:host`, `position: absolute`), як і в інших діалогах.
- Фікстури `getAdminDetails` у трьох spec доповнюю полями, щоб `useValue` відповідав новому типу, навіть де компонент їх не рендерить.

## Measurement
measure: not needed — зміна типів, одного рядка шаблону і одного CSS-правила; продуктивність не зачеплена.

## Open questions
- нема. Текст «No warm transfer on this order» при 404 лишається: контракт BE 3.11 каже «404, as today: show the existing empty state» (user-context 04.11).
