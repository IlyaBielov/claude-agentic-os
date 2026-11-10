## round 1 · tree f09e6d9ccdc7e3e41e1ad42cfabb83fa3a6c4f38 · reviewer

## Review: ISTL-7952 — не показувати Low для кастомної ціни (AutoMatch, крок 03 Price & Budget)

Нічого не блокує. Це повний раунд, тож перевірки fix-round нема. Комітів поверх origin/main нема, уся зміна лежить у working tree: 5 змінених файлів, untracked нема.

### Blocking
- нема

### Notes (not blocking)
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:41-43` — коли блок сховано, обгортка `.at-sub__lead-price-input--priority` лишається в DOM порожньою. Візуально її не видно: це тільки зайвий flex gap 16px праворуч від поля, і план це свідомо прийняв.
- `auto-match-subscription-priority.component.ts:53-56` — поки програма не завантажилась, `currentLeadPrice` дорівнює 0. Якщо `hasCustomPrice` вже `true`, `value()` на цей час дає LOW і блок короткочасно ховається, а коли ціна встановиться (Medium або High), з'являється. Раніше на цьому місці на мить показувалось «low», тож тепер стало навіть краще. Регресії тут нема.

### Verified OK
- **AC1.** Блок ховається, коли кастомна ціна заблокована і `value() === LOW`. `isHidden` бере `store.hasCustomPrice()` (джерело — `with-pricing.feature.ts:60-66`: `use_custom_price && custom_price > 0`). `@if` прибирає весь блок: label, value і `role="status"` з aria-label. Іконки «?» в шаблоні вже нема, тож AC «label, value and info icon» виконано повністю.
- **AC2.** Medium і High з кастомною ціною показуються як раніше. Розрахунок `value()` не змінився, межі такі: `<= lowPrice` — Low, `<= highPrice` — Medium.
- **Без кастомної ціни нічого не змінилось.** Для `hasCustomPrice=false` `isHidden` завжди `false`, тож None/Low/Medium/High показуються як і раніше. Це покриває новий тест «should still show low».
- **Межі.** Ціни 75 (нижче мінімуму) і 200 (рівно на порозі Low) ховаються, 201 показує Medium, 303 — High. Тести збігаються з логікою `value()`.
- **Де вживається компонент.** Він стоїть тільки в кроці price-budget (`auto-match-subscription-price-budget.component.html:42`), тож інших екранів зміна не зачіпає.
- **Контракт FE↔BE.** Нових запитів і полів нема, зміна стосується лише рендеру. Заблокована ціна не PATCH-иться, як і раніше.
- **Spec кроку.** Чотири очікування `low` при кастомній ціні замінено на `queryByRole('status')` дорівнює null. Перевірка `medium`, коли custom_price змінюється на 120, лишилась — це доказ AC2 на рівні кроку.
- `describe.each` для блоку без іконки тепер для заблокованої ціни бере 250 (Medium), тож тест не перевіряє порожній DOM.
- **Правила проєкту.** Signals і `computed` вжито як слід, стоїть OnPush, Tailwind і template-driven форм нема, `innerHTML` і небезпечних URL нема.
- **Gate.** У `work/ISTL-7952/check.md` round 3 пройшов: tsc, lint, suite і build зелені. Червоні round 1 і 2 впали через таймаути у специфікаціях, які ця зміна не зачіпає, коли машину вантажив інший тікет (ISTL-7930).
- `PRICE_BUDGET_LOGIC.md` оновлено одним пунктом про смугу Low.
## round 2 · tree f09e6d9ccdc7e3e41e1ad42cfabb83fa3a6c4f38 · reviewer

## Review: ISTL-7952, ховаємо індикатор Priority «Low» для кастомної ціни (крок 03 Price & Budget)

Блокерів немає. Зміна мала, і обидва AC виконано.

Обсяг: `origin/main...HEAD` порожній, комітів на гілці ще немає. Уся зміна лежить у робочому дереві (`git diff`): 5 змінених файлів, нових (untracked) файлів немає. `fix-list.md` містить тільки заголовок, без раунду фіксів, тому це повний раунд.

### Blocking
- нема

### Notes (not blocking)
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:41-43`: обгортка `.at-sub__lead-price-input--priority` лишається в DOM порожньою, коли блок схований. План каже, що flex gap 16px без контенту нічого не зсуває. Якщо QA на скріншоті побачить зайвий відступ праворуч від заблокованого поля, це місце варто перевірити, але кроків, щоб це відтворити, у мене немає.
- `auto-match-subscription-priority.component.ts`, `isHidden`: межа «Low» спільна з `value()` (`price <= lowPrice`). Тому кастомну ціну вище за `minLeadPrice`, але не більшу за `fpm_priority_low` (наприклад, 180 при min 150 і low 200), теж сховано. Це відповідає AC («priority Low»), хоча контекст тікета говорить лише про ціну «нижче стандартної». Записую як уточнення для QA, не як баг.
- Зміни ще не закомічені. Перед push їх треба закомітити, інакше `origin/main...HEAD` лишиться порожнім.

### Verified OK
- AC1: `isHidden = hasCustomPrice() && value() === LOW`. Шаблон рендерить блок через `@if (lowPrice() && highPrice() && !isHidden())`, тож разом із блоком зникають label, value, `role="status"` та aria-label. Іконки «?» в main уже немає.
- AC2: для Medium і High `isHidden` дорівнює false, тож блок рендериться як раніше. Розрахунок `value()` і SCSS не змінено.
- Без кастомної ціни поведінка та сама: `hasCustomPrice` false дає `isHidden` false, і None/Low/Medium/High показуються, як і раніше. Тест на price 100 без custom дає `low`.
- `hasCustomPrice` (`with-pricing.feature.ts:60-66`) — те саме джерело, що й `isLeadPriceLocked` у кроці. Отже, блок ховається лише тоді, коли поле справді заблоковане. Ціна, яку бачить компонент (`currentLeadPrice`), — це кастомна ціна, а не `final_lead_price`, і це покрито spec кроку (100 проти 175).
- Контракт FE↔BE не змінився: нових полів і запитів немає, зміна стосується лише рендеру.
- Компонент використовується лише на кроці Price & Budget (`auto-match-subscription-price-budget.component.html:42`), тож на інших екранах ефекту немає.
- Signals: `computed` без side-effects, OnPush, нових підписок немає, тож RxJS-ризиків немає. `innerHTML` і небезпечних URL у зміні немає.
- Spec-и оновлено під нову поведінку: значення 75/100/200 сховано, 201/250 дають medium, 303 дає high. Кейс у `describe.each` перенесено на 250, щоб він не перевіряв порожній DOM. Чотири очікування в spec кроку змінено на `queryByRole('status')` null, а перехід 100 на 120 (medium) лишився як доказ AC2 на рівні кроку.
- У `PRICE_BUDGET_LOGIC.md` у розділі Locked custom price додано пункт про нове правило.

