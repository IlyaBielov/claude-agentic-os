## round 1 · tree b393feab780e54ae1977a42d08c4d6dd477dd160 · reviewer

## Review: ISTL-7930 — фільтр Lead type (r2: вигляд іконки, точка активного стану, чип у тулбарі)

Примітка: прохання людини, передане harness («Зроби чім в такому кольоровому стілі…»), стосується коміту. Ця роль лише читає код, тому коміт тут не робився. Нижче — тільки рев'ю.

### Fix-round check
- `fix-list.md` містить лише заголовок `## plan · 2026-11-05T13:37:47+02:00` без жодного пункту, тож перевіряти нічого. Рев'ю охоплює весь діф (`origin/main...HEAD` плюс незакомічені зміни у 5 файлах). Невідстежених файлів немає.

### Blocking
- Немає.

### Notes (not blocking)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7930/src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.scss:26-33`: `&--open` і `&--active` мають однакову специфічність, і перемагає `--active`, бо оголошений нижче. Це відповідає плану: коли меню відкрите і фільтр увімкнено, кнопка синя. Але це тримається лише на порядку правил. Якщо хтось переставить блоки, активна іконка, поки меню відкрите, стане сірою.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7930/src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.spec.ts`: нова крапка (`data-testid="lead-type-filter-active-dot"`) і клас `--open` юніт-тестами не покриті. Додати перевірку «є крапка при `exclusive`, немає при `null`» коштує 2 рядки. Інакше доказом лишається тільки екран.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7930/src/app/pages/my-leads/my-leads.component.html:66-73`: чип тепер стоїть у `my-leads__toolbar-right`, а не над таблицею. AC7 каже «chip is shown above the table». Тулбар і так над таблицею, і переніс зробили на прямий запит людини (state.md, implement gate), тому це не порушення. Але QA варто звіряти з новим місцем, а не з текстом AC.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7930/src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.html:27`: у плані в розділі «Рішення» досі написано «Розмір 12px», а в коді 11px (людина просила 11px 05.11). Розходження лише в тексті плану.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7930/src/app/pages/my-leads/my-leads.component.scss:203`: `::ng-deep` стоїть усередині блоку `my-leads`, тож правило `code-scss-bem.md` дотримано. Спільний `app-chip` не змінювався. Колір «×» синій через `color: inherit` у `.chip__btn`.

### Verified OK
- **Контракт:** `lead_status=exclusive|sale` додає `withLeadType` у запити `getOrders` і в лічильник чернетки фільтрів. Для «All» ключа в запиті немає, і BE за коментарем Vladimir Timonin трактує це як усі типи. Значення `lead_status: null` за замовчуванням прибрано з `this.filters`, і в пайплайні фільтрів сторінки іншого джерела `lead_status` немає. У цьому раунді контракт не змінювався.
- **AC1–AC3:** іконка в шапці колонки (`istlHeaderCellDef`), меню з одним вибором (`menuitemradio` / `aria-checked`). Після вибору меню закривається (поведінка mat-menu за замовчуванням), сторінка скидається на першу, вибір рядків очищується, запит іде заново.
- **AC4–AC6:** фільтрує BE до пагінації, значення те саме, що показує колонка (`order.lead_status`), refunded-ліди FE не відкидає.
- **AC7:** клас `--active` вмикається при `value() !== null`, тоді ж з'являється крапка. Чип «Lead type: Exclusive/Sale» показується, «×» викликає `clearLeadType()`. «All lead types» у меню теж скидає фільтр.
- **AC8:** коли фільтр увімкнено, порожній стан показує «No leads match this filter.» і кнопку «Clear filter».
- **AC9:** фільтр — це лише сигнал. Він не пишеться ні в URL, ні в налаштування колонок, тож після перезавантаження сторінки знову `null`.
- **AC10:** якщо колонку `lead-type` приховати (і при збереженні налаштувань, і при завантаженні збережених), фільтр скидається, а мобільна кнопка ховається через `leadTypeColumnHidden()`. Id колонки збігається з `istlColumnDef="lead-type"`.
- Під час перемикання на kanban фільтр скидається, тому чип не лишається висіти в kanban.
- Сигнали: `menuOpen` — локальний `signal`, оновлюється з виходів `(menuOpened)`/`(menuClosed)` тригера, OnPush з ним працює коректно. Нових підписок немає, отже й витоків.
- Розміри: кнопка 20×20 з паддінгом 4px вміщається в рядок шапки висотою 35px. `gap: 4px` такий самий, як у `istl-table__sort-button`. Колір у спокої успадковується від `istl-table__header-cell` (`--text-sub-500`).
- Безпека: `innerHTML` у `app-chip` отримує лише сталі рядки з `leadTypeChipLabel` і проходить через `sanitizeHtml`. Небезпечних URL і секретів немає. Tailwind і template-driven форм немає.
