# План — ISTL-7952
Смуга: S — 5 файлів (2 коду, 2 spec, 1 doc), нового екрана нема, BE не чіпаємо

## Розуміння
- Що змінюється для користувача: на кроці 03 Price & Budget у користувача з кастомною ціною (поле Lead price заблоковане) блок «Priority — Low» поруч із полем зникає цілком. Якщо кастомна ціна дає Medium або High — блок лишається як зараз. Для користувачів без кастомної ціни нічого не змінюється.
- Чого не робимо: не чіпаємо звичайний (незаблокований) режим і значення None/Medium/High; не чіпаємо Setup Summary (там пріоритету нема); не чіпаємо окремий Priority-компонент сторінок subscription2 (`pages/subscription2/.../subscription2-edit-your-price-priority`) — тікет про AutoMatch setup; не міняємо пороги чи розрахунок пріоритету; BE — нічого.
- Іконка «?» з AC: в origin/main її вже нема — шаблон `auto-match-subscription-priority.component.html:1-17` без іконки, а spec `auto-match-subscription-priority.component.spec.ts:80-117` прямо доводить відсутність `.priority__info` і тултіпа. Скріншот QA (attachments #1) зроблений зі старішої збірки. Ховаємо весь блок — покриває і label, і value, і будь-яку іконку.
- Суперечності: нема. Питання Ilya → Natalia в Slack (~23.10, по ISTL-7858: прибирати речення тултіпа для заблокованої ціни?) лишилося без відповіді, але воно вичерпане: тултіпа в main уже нема, а цей тікет (04.11) вирішує випадок Low повністю.

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `GET /api/subscriptions/id/:id` (`core/services/subscriptions.service.ts:233`) | читає `use_custom_price`, `custom_price` → `lockedLeadPrice` / `hasCustomPrice` | віддає документ програми з цими полями (schema) | `ispeedtolead-be/modules/autobuy/autobuy.routes.js:119`, `autobuy.schema.js:213-220`; FE `features/with-pricing.feature.ts:60-66` |
| settings cache (`core/services/settings.service.ts:203-205`) | читає `fpm_priority_low`, `fpm_priority_high` → пороги Low/Medium/High | публічні settings; на stl-dev `fpm_priority_low=200`, `fpm_priority_high=302` (читання `settings` по `slug`) | FE `with-pricing.feature.ts:87-92`; БД stl-dev `settings` (public: true) |
| — | FE нічого не шле: зміна суто в рендері | — | `auto-match-subscription-price-budget.component.ts:104-113` — locked price ніколи не PATCH-иться |

Контрактних ризиків нема: обидва вхідні поля вже споживаються ISTL-7858, нових полів не з'являється.

## Кроки
### AC1 — Custom price + Low → індикатор не показується
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts` — додати `readonly isHidden = computed(() => this.store.hasCustomPrice() && this.value() === PriorityValue.LOW)` поруч із `value` (рядки 34-49); розрахунок `value` не чіпати.
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.html` — рядок 1: `@if (lowPrice() && highPrice() && !isHidden())`. Порожня обгортка `.at-sub__lead-price-input--priority` у кроці лишається — вона невидима (flex gap 16px без контенту, `auto-match-subscription-price-budget.component.scss:2-7`), SCSS не чіпаємо.
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/PRICE_BUDGET_LOGIC.md` — у розділі «Locked custom price» (рядки 94-102) один пункт: при `custom_price` у смузі Low блок Priority не рендериться.

### AC2 — Custom price + Medium/High → індикатор як раніше
- Той самий `isHidden`: для `value() !== LOW` він `false`, блок рендериться без змін (стилі `priority--medium` / `priority--high` з `auto-match-subscription-priority.component.scss:53-64` не чіпаємо). Окремого коду не потрібно — доводимо тестами.

## Тести
- AC1 ★ unit: `auto-match-subscription-priority.component.spec.ts` — сценарій «Заблокована ціна нижче мінімуму показує Low» (рядки 66-78) переписати на «…не рендерить блок»: `hasCustomPrice: true`, price 75 і 100 при low 200 → `queryByRole('status')` null; у `describe.each` (рядки 81-84) кейс `['a locked custom price', true, 100]` перевести на ціну 250 (Medium), інакше він тепер тестує порожній DOM. QA: TC для користувача з `use_custom_price: true, custom_price ≤ 200` на dev — блок відсутній поруч із заблокованим полем.
- AC2 ★ unit: там само — новий сценарій: `hasCustomPrice: true`, price 250 → `Priority level: medium`, price 303 → `Priority level: high`; `hasCustomPrice: false`, price 100 → `low` показується (регресія звичайного режиму). QA: TC для користувача з `custom_price` 201–302 → «Priority Medium» видно, > 302 → «High».
- Спец кроку `auto-match-subscription-price-budget.component.spec.ts` (`renderStep` рендерить справжній Priority, рядки 342-360): чотири очікування `Priority level: low` при custom price (рядки 582, 590, 608, 778) стають `expect(screen.queryByRole('status')).toBeNull()`; рядок 786 (`medium` після зміни custom_price на 120 при low 110) лишається — це і є доказ AC2 на рівні кроку.

## Рішення
- Умова живе в самому Priority-компоненті, а не в шаблоні кроку: він уже інжектить store і володіє `value()` (джерело «Low»), тож крок не дізнається про нове правило; `setup()`-хелпер зі стабом (spec кроку, рядки 91-98) не зачіпається.
- Ховаємо через `@if`, а не через CSS-модифікатор: `role="status"` з aria-label «Priority level: low» теж не має озвучуватись.
- Межа «Low» — та, що вже є в `value()` (`price <= lowPrice`): кастомна ціна рівно 200 на dev — Low → сховано; 201 — Medium → видно. Окремого порога тікет не вводить.

## Measurement
measure: not needed — одна умова рендеру без запитів і без списків; продуктивність не зачеплена.

## Open questions
- нема

