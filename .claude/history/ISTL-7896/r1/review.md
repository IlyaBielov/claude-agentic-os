## round 1 · tree 808bbc2f353cc642dadddbbb068ebfab8dfe9067 · reviewer

## Review: ISTL-7896: текст warm transfer під модель «fee поверх ціни ліда» і прибрана підказка під Price

Комітів у `origin/main...HEAD` нема. Уся зміна лежить у незакомічених правках: 6 файлів, з них 3 з кодом і 3 spec. Нових (untracked) файлів нема. За `check.md` раунд 1 пройшов: tsc, lint, suite і build зелені. Блокерів не знайшов.

### Blocking
Немає.

### Notes (not blocking)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7896/src/app/core/services/warm-transfer/warm-transfer.utils.ts:164` — при ціні 0 текст тепер такий: «Warm-transfer fee: $0 per eligible lead, added on top of the lead price.». Блок покупця, форма програми в адмінці і `totalNotSet`/`priceLine` показують цей рядок. Так і задумано за AC4 плану (рішення людини на plan-гейті 05.11). Але QA-кейс TC5 у `qa-cases.md` очікує, що покупець «не бачить +$0». Треба привести TC5 у відповідність до AC4, інакше QA позначить це як FAIL. Як BE поводиться з 0, досі не підтверджено.
- Ризик релізу, у коді його нема. За контрактом плану BE на dev ще рахує за старою моделлю (`price 50, total 250, fee 200`). Якщо FE вийде раніше за BE-зміну, покупець прочитає «fee $250 поверх ліда», а з нього спишуть 250 разом із лідом. Картка результату (`warm-transfer-result`) бере `order.price`, `fee` і `total` прямо від BE, тож тут вона не помиляється. Розбіжність буде лише в описових рядках. Варто викладати разом із BE.
- `warm-transfer.utils.ts:164,169`: параметр у `priceLine(total)`/`exampleLine(total)` і плейсхолдер `{total}` у `priceTemplate` тепер насправді несуть fee. Поведінка правильна, це лише назви. План свідомо не перейменовує слаг та інпути.
- Опис тікета в Jira (розділ Copy, «not an extra … on top», приклад $120+$180) досі каже протилежне. За планом це закривається коментарем на push-гейті.

### Verified OK
- AC1: `<mat-hint data-testid="warm-transfer-price-hint">` прибрано з `warm-transfer-settings.component.html`. Ключ `priceHint` видалено, інших його споживачів нема (перевірив grep по `src` і `e2e`). Spec перевіряє, що вузла нема.
- AC2: оновлено `priceTemplate`, `billingConditions`, `budgets`, `howPricingItems[0]`, `exampleTemplate` і `totalNotSet`. `priceExample(fee)` повертає `{lead:150, fee, total:150+fee}`, а `exampleLine` підставляє `parts.total`: для 200 виходить «$150 lead + $200 transfer fee = $350 total», як у прикладі Oleksii. Компоненти, що показують ці рядки (read-only block, program fields, terms popover), беруть їх із copy та utils, тож нічого ніде не лишилось захардкодженим. Grep не знайшов у `src`/`e2e` старих формулювань: «Includes the lead», «$120 lead», «full price applies», «difference is returned», «Total price: not set».
- AC3: ключ `lead_price_not_below_total` лишився, тож старі замовлення далі показують лейбл. Новий лейбл: «(old pricing)», spec оновлено.
- AC4: `priceOff` видалено, споживачів у нього не лишилось. `priceRequired` = «Enter a price». Нуль більше ніде в коді не означає «off». Read-only block ховає рядок ціни лише для `null`, а `settingsService.warmTransferTotalPrice` приймає `>= 0`.
- Контракт FE↔BE не змінився. `PATCH /settings` шле той самий `warm_transfer_total_price`, валідація форми (required, min, pattern) та сама. Нових запитів, підписок, `innerHTML` чи URL нема. Порушень правил проєкту (Tailwind, template-driven forms) нема.
