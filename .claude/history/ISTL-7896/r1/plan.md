# План — ISTL-7896
Смуга: M — 6 файлів (3 коду + 3 spec), нового екрана нема; за кількістю файлів вище S.

## Розуміння
- Що змінюється для користувача: число в адмінці Settings → AutoMatch → Warm transfer → «Price» тепер означає НАДБАВКУ за warm transfer поверх ціни ліда (лід 150 + wt 200 = 350), а не загальну ціну з лідом. Під полем зникає підказка про стару модель. Покупець у картці програми, адмін у формі програми, обидва в поп-овері умов і в результаті warm transfer читають текст під нову модель: «fee поверх ціни ліда», бюджети рахують лід + fee, при зриві повертається fee, приклад «$150 lead + $200 fee = $350 total».
- Чого не робимо: логіку списання (BE, Oleksii); поле, його валідацію (ціле ≥ 0, required) і слаг `warm_transfer_total_price` не чіпаємо; мобільний застосунок (Oleksii 05.11 згадав, що налаштування публічне і мобілка може його показувати — не наш репозиторій); опис тікета в Jira не редагуємо.
- Суперечності: опис тікета (Sergey/Ivan, 25–29.10, розділ Copy: «This is the entire total, not an extra {configured total} on top of the normal lead price», приклад «$300 = $120 lead + $180 fee») проти Oleksii 05.11 16:15 (Slack: число — надбавка поверх ціни ліда). Людина на research-гейті 05.11 прийняла модель Oleksii — планую за нею; опис тікета лишається застарілим (див. Open questions).

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `GET /settings` (публічні) | читає `warm_transfer_total_price` як число → `settingsService.warmTransferTotalPrice()`; далі це значення FE показує як fee | на dev зараз `value: "250"`, `public: true` | `src/app/core/services/settings.service.ts:177-180`; DB `stl-dev.settings` `_id 6ae32cb7…` |
| `PATCH /settings/:id` | шле `warm_transfer_total_price: <ціле ≥ 0>` (без змін у цьому тікеті) | зберігає; чи BE валідує 0 — не перевірено | `src/app/pages/admin/settings/settings.store.ts:411-414`; `settings.service.ts:395-401` |
| `GET` замовлення (`IOrder.warm_transfer`) | читає `total`, `fee`, `paid_from`, `outcome`, `reason`; картка результату показує Lead price = `order.price`, fee, Total | **на dev досі СТАРА модель**: `price 50, total 250, fee 200` (fee = total − lead). Під новою має бути `fee = 250, total = 300` — чи BE далі заповнює обидва поля саме так — не перевірено (у локальному `ispeedtolead-be` коду warm transfer немає: grep `warm_transfer` → 0 файлів) | `src/app/core/interfaces/warm-transfer.model.ts:47-58`; `warm-transfer-result.component.ts:71-82`; DB `orders` `6aeb3aae…`, `6aeb288f…` |
| `warm_transfer.reason = lead_price_not_below_total` | читає як причину пропуску, показує лейбл | під надбавкою така причина неможлива; на dev 0 замовлень із нею; чи BE прибирає enum — не перевірено | `warm-transfer.copy.ts:124`; DB count = 0 |
| програма (`warm_transfer.enabled/phone/topup_only`) | без змін | без змін | `warm-transfer.model.ts:3-10` |

## Кроки
### AC1 — Підказка під «Price» в адмінці зникає
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.html` — прибрати `<mat-hint data-testid="warm-transfer-price-hint">` (рядок 13); решта поля як є.
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts` — видалити ключ `priceHint` (рядки 40-41); інших споживачів нема (grep `priceHint` → лише цей шаблон).
- `src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.spec.ts` — тест «should explain that 0 turns…» (48-54) замінити на «no hint under the price» (`queryByTestId('warm-transfer-price-hint')` → null).

### AC2 — Текст для покупця й адміна під модель «надбавка»
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts`:
  - `priceTemplate` → `'Warm-transfer fee: ${total} per eligible lead, added on top of the lead price.'`
  - `totalNotSet` → `'Warm-transfer fee: not set yet'`
  - `billingConditions[0]` → `'…the fee applies even if you miss the call.'`; `[1]` → `'If the transfer fails, you keep the lead at its normal AutoMatch price. The fee is returned to your Top-Up balance, including when paid by card.'`
  - `budgets` → `'Your daily and monthly budgets count the lead price plus the warm-transfer fee.'`
  - `howPricingItems[0]` → `'The lead price and the warm-transfer fee are collected before calling.'` (пункти 2-3 лишаються — вони вже про fee окремо)
  - `exampleTemplate` → `'Example: ${lead} lead + ${fee} transfer fee = ${total} total; a failed transfer returns ${fee} to Top-Up.'`
  - `totalLabel: 'Total'`, `feeLabel`, `leadPrice` — без змін: у картці результату «Lead price / Warm-transfer fee / Total» уже читається як лід + fee = total.
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts` — `priceExample(fee)` (155-159): замість `lead = 40 % від total` повертати `{ lead: EXAMPLE_LEAD_PRICE (150), fee, total: 150 + fee }`; `exampleLine` (167-174) підставляє `lead`, `fee`, `total` з цього об'єкта. `priceLine` (161-165) без змін логіки — лише новий шаблон.
- Споживачі міняти не треба (беруть рядки з copy/utils): `warm-transfer-read-only-block.component.ts:35-37`, `warm-transfer-program-fields.component.ts:83`, `warm-transfer-terms-popover.component.ts:65,76`, `warm-transfer-result.component.html:27-55`.
- `src/app/core/services/warm-transfer/warm-transfer.utils.spec.ts` — оновити очікування: `priceLine(300)` (92-96), `priceLine(null)` (89), `priceExample(300)` → `{ lead: 150, fee: 300, total: 450 }` (168), додати `exampleLine(200)` → `'Example: $150 lead + $200 transfer fee = $350 total; …'` (цифри Oleksii).
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.spec.ts` — рядки 389, 421, 457: `'Warm-transfer total…'` → `'Warm-transfer fee: $300 per eligible lead…'`, `'…fee: $250…'`, `not.toContain('Warm-transfer fee:')`.

### AC3 — Лейбл причини пропуску `lead_price_not_below_total`
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts:124` — ключ лишити (старі замовлення можуть його нести), лейбл → `'Lead price not below the total (old pricing)'`; `warm-transfer.utils.spec.ts:234` оновити.

### AC4 — Ціна 0 більше не означає «вимкнено» (рішення людини на plan-гейті 05.11)
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts` — видалити `priceOff`; `priceRequired` → `'Enter a price'` (без «0 turns warm transfer off»).
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts` — `priceLine(0)` більше не повертає «off»: 0 — звичайна надбавка ($0) за `priceTemplate`; `priceExample(0)` → приклад не показуємо (fee 0 — нічого пояснювати), як і зараз.
- Споживачі `priceOff` (grep) — прибрати гілку «off» там, де вона є; spec-и оновити (`priceLine(0)`).

## Тести
- AC1 ★ unit: `warm-transfer-settings.component.spec.ts` — під полем Price нема вузла `warm-transfer-price-hint`; QA: адмінка Settings → AutoMatch → Warm transfer.
- AC2 ★ unit: `warm-transfer.utils.spec.ts` — `priceLine(250)` і `exampleLine(200)` дають нові рядки, `priceExample` рахує total = 150 + fee; QA: картка програми покупця (блок warm transfer + поп-овер ⓘ), адмінська форма програми, результат warm transfer у замовленні.
- AC3 ★ unit: `warm-transfer.utils.spec.ts` — `skipReasonLabel('lead_price_not_below_total')` → новий лейбл.

## Рішення
- Увесь текст живе в `warm-transfer.copy.ts` + двох утилітах — компоненти й шаблони не чіпаємо, зміна доходить до всіх 4 екранів одразу.
- Приклад лишаємо (тікет: «label it as an example, never a fixed tariff»): лід $150 — із прикладу Oleksii; fee — з налаштування, total рахується.
- Внутрішні назви `warmTransferTotalPrice` / `totalPrice` і слаг не перейменовую: слаг — контракт з BE, рейм інпутів дав би diff у ~10 файлах без користі для користувача.
- Лейбл поля «Price» лишаю, підказки не додаю — людина попросила саме прибрати.
- Рядки про 0 (`priceOff`, хвіст `priceRequired`) прибираємо — рішення людини 05.11 (AC4).

## Measurement
measure: not needed — лише текст і один `<mat-hint>`, без змін рендеру списків чи запитів.

## Open questions (закриті на plan-гейті 05.11)
- 0 → рядки про «вимкнено» прибираємо (AC4) · реліз — звичайний потік, мерж у dev · опис тікета — коментар у Jira на push-гейті.

<!-- було: -->
- Чи 0 у полі Price і далі вимикає warm transfer для всіх програм (Oleksii 05.11 не відповів)? Якщо так — `priceOff` і `priceRequired` лишаються як є; якщо ні — обидва рядки прибираємо в цьому ж тікеті, інакше покупець з ціною 0 бачитиме «Warm transfers are off», а дзвінки йтимуть.
- На dev замовлення досі рахуються за старою моделлю (price 50 → total 250, fee 200). FE-текст іде одразу на прод: випускати його лише разом із BE-зміною Oleksii чи раніше? До BE-релізу покупець читатиме «fee $250 поверх ліда», а з нього спишуть 250 разом із лідом.
- Опис тікета (Copy, Sergey/Ivan 25–29.10) досі каже протилежне («the entire total, not an extra … on top»). Хто повідомляє Sergey / оновлює опис — Artem (він приніс зміну 05.11) чи ми коментарем у Jira на push-гейті?