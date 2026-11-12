# План — ISTL-7911
Смуга: S — 3 файли (1 рядок логіки у store + 2 спеки), нового екрана нема

Корінь коду: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911` (далі `LC/` = `src/app/shared/components/lead-checkout/`). BE: `/home/ilya/WebstormProjects/ispeedtolead/ispeedtolead-be`.

## Розуміння
- Що змінюється для користувача: у групі A (і у fallback, який показує той самий екран) крок «Lead hold» відкривається з уже обраною карткою «Unlimited hold». У підсумку одразу є рядок «Unlimited hold +$X», Total — ціна з Unlimited. «Continue to payment» одразу веде на оплату, помилка «Please select one option to continue» більше не з'являється. Перемкнутись на 1-hour можна, як і раніше.
- Побічний наслідок (як у групі B сьогодні): купон з URL або Coupon Club, обмежений іншим hold (лише 1 Hour / 48 Hours), при відкритті не застосовується — під полем купона текст BE «This coupon only applies to leads with a hold time of …». Досі в A такий купон приймався до вибору картки.
- Гілка: `git.md` — `decision: NEW`, нова гілка від `origin/main`; дерево = код до зміни, комітів цієї зміни ще нема.
- Чого не робимо: групу B, кошик, гостя, sale/buy-out, `is_hold_period_hide`; прапор `checkout_exclusive_variant` і сам A/B (гейт 10.11: «хай так і буде»); «Free 1-hour hold» для non-premium; залишки 8 QA-пунктів Danylo; тексти й верстку кроку; BE.
- Суперечності: Serhii Maystrenko 10.11 (Slack #99-technical): «за замовчанням обрати Ексклюзів і зробити пул реквест в мейн» — проти AC 9 тікета («No option is preselected on open»), яке 09.11 підтвердили Danylo Lozenko («так задумано по задачі 7911, описано в АС») і Oleksandr Kasianov («на грумінгу говорили… щоб юзер звертав увагу на unlimited hold»). Закрито: Serhii — останній голос, після нього ніхто не заперечив; Ilya на гейті дослідження 10.11 запустив роботу за його словом (`state.md:3`, `state.md:6`). AC 9 і AC 10 для A зняті.

## Контракт FE↔BE
| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| `POST /api/leads/price/:id` — тепер перший і єдиний запит при відкритті A йде з 666 | `{ "hold_time": "666", "early_bird_discount": "false", "company": "<id>" }` (усі значення рядками) | `200 { "sale_price": 100, "hold_time_48h_price": 125, "hold_time_exclusive_price": 128, "take_from": { "balance": 0, "card": 128, "balances": {…} }, "lead_status": "exclusive" }` — обидві ціни hold BE рахує за будь-якого `hold_time`; `sale_price` від `hold_time` не залежить; `take_from` рахується від `hold_time_exclusive_price`, коли `hold_time > 48` | HTTP-помилка → FE `leadPrices: null`: Unlimited лишається обраним, ціна на картці — скелетон, Total = базова `leadPrice`. Виняток у BE → `200` без тіла | FE `src/app/core/services/leads.service.ts:1361-1366`, `:1186-1190`; BE `utils/leadPrice.js:181-200`, `:269`, `:388-391`, `:87-89`; `controllers/leads.js:4002-4003`; FE `LC/lead-checkout.store.ts:555-557`, `:379` |
| `GET /api/coupons/code/:code` — лише коли є `?coupon=` в URL або Coupon Club; тепер в A несе hold | `?lead=<id>&hold_total_time=666&company=<id>` (досі в A без `hold_total_time`) | `200 { "_id": "…", "code": "EXCLUSIVE", "lead_hold_time": [], "amount": 99, "amount_type": "percentage", … }` — купон без обмеження hold проходить | `403 { "message": "This coupon only applies to leads with a hold time of 1 Hour.", "status": "coupon_lead_hold_time" }`, коли `lead_hold_time` непорожній і не містить 666; без `hold_total_time` BE цю перевірку пропускає | FE `src/app/core/services/coupons.service.ts:80-96`, `LC/features/coupon.feature.ts:22-28`, `:155-163`; BE `controllers/coupons.js:957-966`; dev DB: купон Coupon Club для exclusive `68946fd746f4dd6190ebc670` має `lead_hold_time: []` — на dev клубна знижка не зникає |
| Оплата (payload з `buildPaymentData` / `buildGooglePayData`) — шлях не міняємо | `hold_total_time: 666` без жодного кліку по картці (досі A без вибору до оплати не доходив) | BE бере `hold_total_time` як `hold_time` для ціни; `> 48` → лід стає `soldout` | не стосується зміни | FE `LC/lead-checkout.store.ts:974-975`, `:1041-1042`; BE `controllers/payment2.js:1257`, `controllers/orders.js:2353` |

## Хто ще це використовує
Що змінюємо: початкові `selectedHoldTime` і `priceFilter.hold_time` у гілці A/fallback (`LC/lead-checkout.store.ts:1476`).
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| `selectedHoldTime` (A: `null` → 666) | `LC/lead-checkout.store.ts:1449` → `LC/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.html:12,25` | це і є зміна: картка Unlimited обрана |
| | `LC/lead-checkout.store.ts:1423` → `LC/lead-checkout-components/lead-checkout-order-summary/lead-checkout-order-summary.component.html:20` | це і є зміна: рядок «Unlimited hold +$X» одразу |
| | `LC/features/coupon.feature.ts:159-162`, `:218-221` | міняється свідомо, як у B: пошук купона несе `hold_total_time=666`; спеки переписуємо |
| | `LC/lead-checkout.store.ts:855` (перевірка в `nextStep`) | не чіпаємо, бо лишається запобіжником; в A стає недосяжною |
| | `LC/lead-checkout.store.ts:974`, `:1041` (payload оплати) | не чіпаємо, бо 666 без кліку — потрібна поведінка |
| | `LC/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.ts:41` | не чіпаємо, бо клік по вже обраній Unlimited — без запиту і без події |
| | `LC/features/analytics.feature.ts:163,174,213`, `LC/lead-checkout-datalayer.service.ts:190` | не чіпаємо, бо `product_name` = `exclusive_hold` для покупки без кліку — правда |
| | `LC/lead-checkout.component.ts:111` (екран «order complete») | не чіпаємо, бо показує те, що куплено |
| | `LC/features/hold-time.feature.ts:41` | не чіпаємо, бо рахує від обраного hold, як після кліку |
| | `LC/lead-checkout.store.ts:538-541` (після відповіді ціни шукає обраний hold знову) | не чіпаємо, бо 666 знаходиться, вибір не губиться |
| `priceFilter.hold_time` (A: 1 → 666) | `LC/lead-checkout.store.ts:374-390` `totalPrice` → мобільний Total (`lead-checkout-hold-choice.component.ts:30`), `cart_total` у подіях | не чіпаємо, бо Total = ціна Unlimited — потрібна поведінка |
| | `LC/lead-checkout.store.ts:510` (перший запит ціни), `:516-521` (`originalPrices` з першої відповіді) | не чіпаємо, бо `sale_price` і ціни hold від `hold_time` не залежать (BE `utils/leadPrice.js:269`), у B так уже працює |
| | `LC/features/analytics.feature.ts:125` (`PUT /purchase_attempts/upsert`) | не чіпаємо: перша спроба — `null`, як була; наступні в A без кліку — `'666'` замість `'1'`; спеку оновлюємо |
| | `LC/features/analytics.feature.ts:144-146` (`payment_popup_view`) | не чіпаємо, бо `charged_to_card` стає ціною з Unlimited, `amount_due` лишається `sale_price` — рівно як у B |
| подія `cart_lead_hold_option_click` | `lead-checkout-hold-choice.component.ts:69-72`, `:82` — лише з кліку | не чіпаємо, бо вибір ставить store, подія на відкритті не летить |

## Кроки
### AC9 — у групі A Unlimited hold обрано одразу, ціна показана (нова редакція AC 9)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/shared/components/lead-checkout/lead-checkout.store.ts` — `applyCheckoutVariant` (`:1462-1477`): гілка не-B, крім `checkoutVariant` і `activeStep: 'lead-hold'`, ставить `selectedHoldTime: findHoldTime(UNLIMITED_HOLD)` і `priceFilter: { ...store.priceFilter(), hold_time: UNLIMITED_HOLD }` — ті самі два поля, що гілка B (`:1471-1472`). Кроки не чіпаємо. Оновити коментарі `:327-329` і `:1461` (без ключа тікета). Нового запиту не додаємо: `loadInitialPrice` (`:1546-1547`) викликається після `applyCheckoutVariant` і йде вже з 666.
- Шаблон і стилі не міняємо: стан «обрано» вже є (`lead-checkout-hold-choice.component.scss:67-71`, `:112-115`, мобілка `:206-208`).
- Стани: порожньо — не стосується (дві сталі опції) · завантаження — до відповіді GrowthBook (до 5 с) кроку нема, як зараз; далі картка обрана одразу, «+$X» на картці й у рядку підсумку — скелетон до відповіді ціни (`lead-checkout-hold-choice.component.html:29-30`, `lead-checkout-order-summary.component.html:24-25`) · помилка BE — ціна не прийшла: Unlimited обрано, ціна на картці скелетоном, Total = базова; купон відхилено 403 — текст BE під полем купона, купон не застосовано, Unlimited обрано · мобілка — картки стовпчиком, липкий Total показує суму з Unlimited · роль/флаг/гість — A і fallback однаково (AC 4: fallback «gets Variant A»); B, гість, sale/active, `is_hold_period_hide` — без змін (`:1463-1475`, `:1515-1520`, `:1536-1541`, `:330`); non-premium — ліва картка «No hold», за замовчанням усе одно Unlimited · повернення на крок — обрав 1-hour → Payment → Go back: лишається 1-hour (AC 12, `:883-894` вибір не скидає); закрив і відкрив checkout знову — новий store (`lead-checkout.component.ts:64`), знову Unlimited · клавіатура — Tab стає на обране радіо Unlimited (нативна радіогрупа `name="holdTime"`), стрілка перемикає на 1-hour і шле запит ціни, як зараз.

### AC10 — «Continue to payment» одразу веде на оплату (нова редакція AC 10)
- Коду не додаємо: `nextStep` (`lead-checkout.store.ts:852-878`) пропускає далі, бо вибір уже є. Перевірку `:855-860` і блок помилки в шаблоні (`lead-checkout-hold-choice.component.html:54-56`) лишаємо.
- Стани: порожньо — не стосується · завантаження — Continue натиснуто до відповіді ціни: переходить на оплату, як сьогодні після кліку по картці · помилка BE — ціна не прийшла: Continue переходить (у `nextStep` перевірки ціни нема), як сьогодні після вибору картки · мобілка — та сама кнопка · роль/флаг/гість — як у AC9 · повернення на крок — Go back не показує помилку (`:890`) · клавіатура — кнопка `type="button"`, Enter / Space на ній.

### AC11 — перемикання між картками перераховує ціну (регрес, без коду)
- Коду не міняємо: клік по 1-hour іде тим самим шляхом (`lead-checkout-hold-choice.component.ts:41-58`), тепер із початкового стану «Unlimited обрано».
- Стани: як у AC9; клік по вже обраній Unlimited — без запиту і без події.

### AC12 — повернення з Payment зберігає вибір (регрес, без коду)
- Коду не міняємо: Go back вибір не скидає (`lead-checkout.store.ts:883-894`); лишається і Unlimited за замовчанням, і змінений 1-hour.
- Стани: як у AC10.

### AC15 — група B і Coupon Club без змін (регрес, без коду)
- Коду не міняємо: гілка B в `applyCheckoutVariant` (`lead-checkout.store.ts:1463-1475`) не зачеплена.
- Стани: не стосується — екран B той самий.

### Спеки (обидва критерії)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts` — переписати сценарії, що стверджують «нічого не обрано» в A / fallback: `:223-233` (A: обрано 666, `hold_time` 666) · `:306-310` (перший запит: A і fallback → 666) · `:402-415` (Unlimited обрано до і після відповіді, Total 150) · `:417-430` і `:892-902` (Continue без кліку → `payment`, помилки нема) · `:432-452` (Back після Payment зберігає вибір, помилки нема) · `:584-598` (fallback: обрано 666) · `:674-687` (пошук URL-купона несе `holdTotalTime: '666'`) · `:689-704` (купон лише на 48 в A → 403, текст BE, купон не застосовано — дзеркало сценарію B `:762-781`) · `:875` (наступна спроба в A без кліку → `'666'`) · `:904-910` (додати рядки «A без кліку» і «fallback без кліку» → payload 666) · `:920-930` (після Cancel і нового відкриття — знову 666, навіть якщо перед тим обрали 1-hour). `:477-496` — перевести на вибір 1-hour, бо 666 уже стоїть.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.spec.ts` — `:101-117`: рендер з `unlimitedCard(true)`: радіо Unlimited позначене, No hold — ні.

## Тексти з тікета
Нових текстів нема: Slack-рішення тексту не дає, екран показує наявні.
| AC | Де на екрані | Дослівно |
|---|---|---|
| AC 8 | назва обраної картки і бейдж | `Unlimited hold` · `Recommended` |
| AC 11 | рядок у Order summary, видно одразу | `Unlimited hold` + ціна `+$X` (або `Included` / `Free`, коли різниця 0) |
| AC 10 (знято для A) | під картками — більше не з'являється | `Please select one option to continue.` |

## Дизайн
| AC | Екран | Елемент | Що змінюється на екрані | Макет |
|---|---|---|---|---|
| AC9 | крок Lead hold, група A (`design/shots.json` нема) | `[data-testid="checkout-hold-option-unlimited"]` | при відкритті має `.lead-checkout-hold-choice__option--selected`: червона рамка, рожеве тло, радіо заповнене — наявний стан, досі з'являвся лише після кліку | нема; стан уже у коді (`lead-checkout-hold-choice.component.scss:67-71`) |
| AC9 | той самий | `.lead-checkout-order-summary__lead` (новий рядок `.lead-checkout-order-summary__lead--option-row` при відкритті) | рядок «Unlimited hold +$X» і Total з Unlimited видно одразу | нема |
- Ширини: 1280 і 390 — наявні стилі, нічого нового не верстаємо.

## Тести
- AC9 ★ unit: `LC/lead-checkout.store.spec.ts` — A і fallback відкриваються з 666, перший `/leads/price` з `hold_time` 666, пошук купона з `holdTotalTime: '666'`, payload оплати 666 без кліку. QA: група A (прапор false або GrowthBook заблокований), exclusive лід → картка Unlimited обрана, рядок «Unlimited hold +$X» і Total = `hold_time_exclusive_price` з відповіді; при відкритті рівно один `POST /api/leads/price/:id` з `hold_time=666`; у dataLayer нема `cart_lead_hold_option_click` до першого кліку; сума на екрані = `take_from` з відповіді (Coupon Club теж).
- AC10 ★ QA: одразу «Continue to payment» → крок Payment, помилки нема, кнопка Pay показує суму з Unlimited. unit: той самий spec — `nextStep()` без вибору → `payment`.
- AC11 ★ QA: клік 1-hour → запит з `hold_time=1`, рядок Unlimited зникає; назад на Unlimited → `hold_time=666`; подія `cart_lead_hold_option_click` лише на клік. unit: `LC/lead-checkout.store.spec.ts` `:477-496` (вибір 1-hour з початкового 666).
- AC12 ★ unit: `LC/lead-checkout.store.spec.ts` `:432-452` — Back після Payment зберігає вибір. QA: Go back з Payment зберігає і Unlimited, і змінений 1-hour.
- AC15 ★ unit: `LC/lead-checkout.store.spec.ts` — наявні сценарії B (`:762-781` та сусідні) лишаються зеленими без правок. QA: група B і Coupon Club («Included») без змін.

## Рішення
- Початковий вибір ставить store в `applyCheckoutVariant`, а не компонент кроку: один запит ціни при відкритті (а не 1, потім 666), жодної події кліку, і B робить так само.
- Fallback отримує те саме, що A: це той самий екран (AC 4), інакше частина людей далі бачила б «нічого не обрано».
- Купон перевіряється з 666, як у B: якщо шукати його без hold, купон «лише 1 Hour» показав би знижку на Unlimited, якої оплата не дасть (BE `controllers/coupons.js:957`).
- Перевірку «нічого не обрано» і блок помилки не видаляємо — найменший diff для PR у main.
- PR — і в main, і в dev (гейт дослідження 10.11, `state.md:4`); FE-IMPACT оновлюється на кроці push.

## Measurement
measure: not needed — швидкодія не зачеплена: при відкритті той самий один запит ціни, верстка без змін (`.claude/rules/flow-measurement.md`)

## Open questions
- нема: макет не потрібен — картка відкривається у вже наявному стані «обрано» (вирішено без питання).
