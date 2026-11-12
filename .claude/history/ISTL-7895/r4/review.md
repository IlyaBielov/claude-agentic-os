## round 1 · tree 7aad714586fd6e3f347a02b283d9100575d7cabf · reviewer

## Review: ISTL-7895, раунд r4 (повернення 04.11). Некомічена дельта (6 файлів) поверх повного діфа `origin/main...HEAD`

Дерево робочої копії `7aad714586fd6e3f347a02b283d9100575d7cabf` збігається з деревом, на якому `check.md` round 1 дав PASS (tsc, lint, suite, build). Отже, зелений gate стосується саме цього стану. Попередні раунди (r2, r3) уже перевіряли закомічену частину. Цей раунд я дивився уважно по дельті r4 і швидко пройшовся по її споживачах у повному діфі.

### Blocking
Немає.

### Notes (not blocking)
- `warm-transfer-admin-details.component.html:24`: поки йде запит admin details (`loading`), у рядку Callr стоїть «—», а з відповіддю на його місці з'являється номер. Помилки тут нема, але адмін бачить коротке блимання.
- `warm-transfer-admin-details.component.html:63`: при 404 (дзвінок ще не стартував) під рядком номерів виводиться `copy.noWarmTransfer`, тобто «No warm transfer on this order». У замовленні при цьому warm transfer є, і текст звучить дивно. Plan залишив його свідомо, бо контракт BE 3.11 каже «as today». Варто показати людині під час QA (TC4).
- `warm-transfer.model.ts:80`: `callr_number` типізовано як `string` (не nullable). Якщо BE усе ж надішле `null`, шаблон завдяки `||` покаже «—». Це безпечно.
- `automatch-admin-settings-dialog.component.scss:33-34`: тепер скролиться лише `.mat-mdc-dialog-surface`, бо в MDC у нього `overflow-y: auto; height: 100%`, а висоту обмежує inline `maxHeight: 90vh` панелі. Inline-стиль перебиває глобальне `.cdk-overlay-pane { max-height: none }`. Правило компонента з атрибутом емуляції (0,2,0) перебиває дефолт `.mat-mdc-dialog-content` (65vh/auto). Host як flex-елемент не стискається нижче вмісту, тож другого скролу не буде. Кнопка × тепер прокручується разом із контентом, Plan це прийняв. У браузері на трьох роздільностях (TC5/TC6) це ще не перевірено.
- `automatch-admin-settings-dialog.component.scss:74-101`: тут лише переформатування prettier, поведінка не змінюється.
- Коментар Artem в ISTL-7902 (записи дзвінків WT зберігаються не в блоці warm transfer): на implement gate позначено «Обговорити». Коду цього раунду він не стосується, у дельті нічого про записи нема. Це питання для людини або власника продукту, не для фіксу.

### Verified OK
- Контракт FE↔BE: `IOrderWarmTransfer` більше не має полів `checked_at`, `callr_number`, `from_number`. Grep по `src/` (крім spec) не знаходить жодного читача цих полів у `order.warm_transfer`. Решта `from_number` належить AutoConnect-банеру та налаштуванням `auto_connect_default_from_number`, тобто іншій фічі.
- `IWarmTransferAdminDetails` отримав `callr_number: string; from_number: string | null`. Шаблон читає їх через `details()`, а значення там є лише у стані `ready`. При `loading`/`missing`/`error` показується «—» без «From». Рядок лишився в `__head` поза `@switch`, `data-testid` збережено.
- Для `from_number: null` блок «From» прихований (`@if (details()?.from_number; as from)`), рядка «null» на екрані нема (TC3).
- 404 перетворюється на `status: 'missing'` у `catchError`, стрім `switchMap` від цього не вмирає. HTTP-інтерсептори (auth, unauthorized, datadog) не показують тост на 404 (TC4).
- Пропущений (`skipped`) warm transfer, як і раніше, рядка номерів не показує.
- Нові unit-сценарії в `warm-transfer-admin-details.component.spec.ts`: ready, де видно обидва номери і «From», та 404, де «—» і без «From». Фікстури трьох spec узгоджено з новим типом.
- `getAdminDetails` має лише одного споживача, `WarmTransferAdminDetailsComponent`. Ніде більше нові поля не потрібні.
- Заборонених патернів у дельті нема: ні Tailwind, ні template-driven forms, ні `innerHTML`.
## round 2 · tree 7aad714586fd6e3f347a02b283d9100575d7cabf · reviewer

## Review: ISTL-7895, раунд r4 (повернення 04.11). Повний діф `origin/main...HEAD` плюс некомічена дельта з 6 файлів

Дерево робочої копії зараз `7aad714586fd6e3f347a02b283d9100575d7cabf` (порахував через тимчасовий індекс). Воно збігається з деревом, на якому `check.md` round 1 дав PASS (tsc, lint, suite, build) і на якому писався попередній review. `fix-list.md` не має жодного `## round`, тож це не фікс-раунд. Закомічену частину (r1–r3) я переглянув вибірково: сервіси, модель і збереження програми в `subscription2-admin`. Детально дивився дельту r4 та всіх, хто її використовує.

### Blocking
- `automatch-admin-settings-dialog.component.scss:33`: після r4 у діалозі «Admin settings» скролиться `.mat-mdc-dialog-surface`. Цей елемент не `CdkScrollable`, на відміну від `mat-dialog-content`, у якого він є через `hostDirectives` (`dialog.mjs:757`). `ScrollDispatcher` слухає лише `document` scroll без capture (`scrolling.mjs:224`). Через це картка `app-warm-transfer-terms-popover` (`cdkConnectedOverlay`, reposition, без backdrop) під час прокрутки діалогу більше не рухається за ⓘ.
  - Відтворення: /auto-match → Settings → «Admin settings» → клік ⓘ біля «Enable warm transfer» → прокрутити коліщатком над діалогом. Вміст їде, картка висить на старому місці над іншими полями.
  - До r4 скролився `mat-dialog-content`, тож картка трималася біля ⓘ. Це регресія, яку внесла дельта.
  - У браузері я цього не відтворював (verify BLOCKED через логін). Висновок зроблено з коду CDK і Material 22.1.6.
  - Fix: єдиним скролером зробити `mat-dialog-content`. У `stl-material-dialog.scss` додати `.automatch-admin-settings-dialog-panel .mat-mdc-dialog-surface { overflow: hidden }`. У компоненті поставити `:host` як flex-колонку з `min-height: 0`, а `__content` дати `flex: 1 1 auto; min-height: 0; overflow-y: auto`. Простіший варіант: `__content { max-height: calc(90vh - 48px); overflow-y: auto }`. В обох варіантах × лишається видимим. Після правки повторити eval R5.

### Notes (not blocking)
- `warm-transfer-admin-details.component.html:63`: при 404 (дзвінок ще не стартував, статус «In progress») під рядком номерів показується `copy.noWarmTransfer`, тобто «No warm transfer on this order». Але warm transfer у замовленні є. План свідомо лишив цей текст, бо так каже контракт BE 3.11 («as today»). Варто показати людині під час QA (TC4).
- `warm-transfer-admin-details.component.ts:72-80`: `detailsKey` залежить лише від `id` і `outcome`. Якщо адмін відкрив замовлення до старту дзвінка (404 → «—»), а дзвінок почався, поки `outcome` ще `null`, номери з'являться лише після зміни outcome або перезавантаження. Для v1 це прийнятно, просто знати.
- `warm-transfer-admin-details.component.html:24`: поки йде `loading`, у рядку Callr стоїть «—», а з відповіддю там з'являється номер. Помилки тут нема, лише коротке блимання.
- `warm-transfer.model.ts:80`: `callr_number` має тип `string` (не nullable). Якщо BE усе ж пришле `null`, `||` покаже «—», тож це безпечно.
- `automatch-admin-settings-dialog.component.scss:74-101`: тут лише переформатування prettier, поведінка не змінюється.
- Записи дзвінків WT (коментар Artem в ISTL-7902) на implement gate позначені «Обговорити», зараз чекаємо на Sergey. У коді цього раунду про записи нічого нема. Це питання для людини, не для фіксу.
- Поза r4 (уже переглянуто в r2/r3): `saveWarmTransferFirst` у `subscription2-admin.component.ts` правильно обробляє збереження двома запитами. Якщо перший падає, не зберігається нічого. Якщо падає другий, WT лишається збереженим, у store і `markAsPristine` вливається лише `warm_transfer`, а адмін бачить явне повідомлення «Warm transfer settings were saved, but the other program fields were not…».

### Verified OK
- Контракт FE↔BE (рядок `GET /api/orders/:id`): у `IOrderWarmTransfer` більше нема `checked_at`, `callr_number`, `from_number`. Grep по `src/` не знаходить жодного читача цих полів у `order.warm_transfer`. Решта збігів з `from_number` належить AutoConnect-банеру та налаштуванню `auto_connect_default_from_number`, тобто іншій фічі.
- Контракт FE↔BE (рядок `GET /api/v2/auto-connect/admin/warm-transfer/order/:orderId`): `IWarmTransferAdminDetails` отримав `callr_number: string; from_number: string | null`. Шаблон читає їх через `details()`, де значення є лише у стані `ready`. У `loading`/`missing`/`error` показується «—» без «From». Рядок лишився в `__head` поза `@switch`, `data-testid` збережено. `getAdminDetails` має одного споживача.
- Для `from_number: null` блок «From» прихований (`@if (details()?.from_number; as from)`), рядка «null» на екрані нема (TC3).
- 404 перетворюється на `missing` у `catchError` всередині `switchMap`, стрім не вмирає і запит не повторюється в циклі (TC4).
- Пропущений (`skipped`) warm transfer, як і раніше, рядка номерів не показує.
- Подвійний скрол (AC r4-2): правило компонента (0,2,0 з атрибутом емуляції) перебиває дефолт `.mat-mdc-dialog-content` (65vh/auto). Висоту surface обмежує inline `maxHeight: 90vh` панелі, яке сильніше за глобальне `.cdk-overlay-pane { max-height: none }`. Host як flex-елемент із `min-height: auto` не стискається, тож друга смуга прокрутки зникає. Проблему з popover описано в Blocking. `mat-select` і datepicker у формі мають backdrop, тому їх це не зачіпає.
- Нові unit-сценарії в `warm-transfer-admin-details.component.spec.ts`: ready показує обидва номери і «From», 404 показує «—» без «From». Фікстури трьох spec узгоджено з новим типом.
- Заборонених патернів нема: ні Tailwind, ні template-driven forms, ні `innerHTML`.
## round 3 · tree 2310b1aafc4b1e02bca96dbdf2976b57ba2d5e4f · fix delta

## Review: ISTL-7895, фікс-раунд 1 (дельта 7aad714..2310b1a, 1 файл scss)

### Fix-round check
- R1: **fixed** (за кодом, у браузері не перевірено). У `automatch-admin-settings-dialog.component.scss:33-35` замість `max-height: none; overflow: visible` тепер `max-height: calc(90vh - 48px); overflow-y: auto`. Це варіант «простіший» з fix-list. Ланцюжок висот я перевірив:
  - `maxHeight: '90vh'` задається inline-стилем на pane (`auto-match-list.component.ts:306`). Глобальне `.cdk-global-overlay-wrapper .cdk-overlay-pane { max-height: none }` його не перебиває, бо inline-стиль сильніший.
  - Далі `max-height: inherit` передається через `.mat-mdc-dialog-container`, потім `.mat-mdc-dialog-inner-container`, потім `.mat-mdc-dialog-surface`. Surface має `box-sizing: border-box` і `padding: 24px` (`src/theme/stl-material-dialog.scss:22`), тому під вміст лишається рівно 90vh − 48px.
  - `:host` має `display: block`. Кнопка × у ньому стоїть `absolute` з `top: -10px`, тобто в межах padding surface, і висоти не додає. Тому surface не переповнюється, а скролиться лише `mat-dialog-content`. Він має `hostDirectives: [CdkScrollable]`, тож `RepositionScrollStrategy` картки ⓘ знову отримує події через `ScrollDispatcher.scrolled()`.
  - Специфічність: `.automatch-admin-settings-dialog__content[_ngcontent-…]` (0,2,0) перебиває Material-ове `.mat-mdc-dialog-content { max-height: 65vh }` (0,1,0). Інших правил для `mat-dialog-content` у `src/theme` немає.
  - Бонус: × лежить у `:host` поза скрол-контейнером і лишається видимим під час прокрутки.

### Blocking
Немає.

### Notes (not blocking)
- `automatch-admin-settings-dialog.component.scss:34`: значення 48px вручну зав'язане на глобальний `padding: 24px` у `stl-material-dialog.scss:22`. Якщо padding surface колись зміниться, surface знову почне скролитися сам, і регресія з карткою ⓘ повернеться без жодної помилки. Надійніше було б flex-варіант з fix-list (`.automatch-admin-settings-dialog-panel .mat-mdc-dialog-surface { overflow: hidden }` + flex у `:host`). Зараз поведінка правильна, тому це не блокує.
- При дробових значеннях 90vh можливе субпіксельне округлення, і тоді в surface `scrollHeight` перевищить `clientHeight` на 1px. Eval із R5 має допуск +1, а видимого скролу це не дає.
- Ще не перевірено в браузері: eval «лише `__content` має `scrollHeight > clientHeight + 1`» і те, що картка ⓘ їде разом із кнопкою під час прокрутки діалогу при 1280×720. Verify раніше впирався в логін, тож це варто пройти, коли буде доступ.

### Verified OK
- Дельта зачіпає тільки цей scss. Логіки, запитів, RxJS чи сигналів у ній немає, тож контракт FE↔BE і AC тікета вона не змінює.
- Немає Tailwind, `innerHTML` чи нових `::ng-deep` поза вже наявним блоком.
- Порівняно з `HEAD` (до r4 було `max-height: 90vh`): нове значення точніше, бо враховує padding surface. Із 90vh діалог переповнювався б на 48px, і surface теж мав би власний скрол.

Файли: /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7895/src/app/pages/auto-match-list/components/automatch-admin-settings-dialog/automatch-admin-settings-dialog.component.scss, /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7895/src/theme/stl-material-dialog.scss, /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7895/src/app/pages/auto-match-list/auto-match-list.component.ts
