## round 1 · tree 21d6adeb72355e59512bdac1be0580a40bdb88b4 · reviewer

## Review: ISTL-7902 — запис warm transfer у блоці Warm transfer (MyCRM, покупець і адмін)

Обсяг: робота гілки ISTL-7902 — це незакомічений diff (10 файлів) у гілці `feature/ISTL-7895-warm-transfer-v1-ai-calls`. Гілку обрала людина. Коміти `origin/main...HEAD` належать до ISTL-7895 і вже пройшли там своє рев'ю. Їх я переглянув лише там, де вони стикаються з цією зміною: `currentOrder` linkedSignal, `hasWarmTransfer`, `cardShown`/`shown`. Невідстежених файлів немає.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/shared/components/call-records/call-records.component.html:3` — дату запису видно лише з `call_data.start`, а не-адміну BE `call_data` не віддає (`callr_actions.controller.js:15-22`). Тому покупець у блоці Warm transfer побачить аудіо й транскрипт без дати. Це та сама поведінка, що й в Info → Call records, але в плані написано «аудіо + транскрипт + дата». Для покупця дати не буде, і це варто врахувати в QA-кейсі TC1.
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts:344` — запис без `source` потрапляє в `other` і далі показується в Info. На stl-dev 19 записам поле проставили вручну. На проді старі WT-записи (до деплою BE 00a17753b) лишаться в Info, а блок Warm transfer для них буде порожнім. Так вирішила людина на гейті, але при push це варто згадати в FE-Impact: потрібен бекфіл на проді, якщо старі записи мають переїхати.
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.html:76` — блок записів стоїть під `shown()`, тож для skipped WT адмін записів не бачить. При skipped дзвінка немає, тож і запису `warm_transfer` бути не повинно. Втрат немає, просто фіксую, що так задумано.
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts:192` — на `proxyCallRecords`, тобто на те, що WT-запис зникає з Info, немає юніт-тесту. `splitCallRecords` покрито, а на рівні order-edit це доводить лише QA-кейс.
- `src/app/core/services/warm-transfer/warm-transfer.copy.ts:46` — `'Call recording'` в однині, хоча плеєрів може бути до трьох. Це лише копірайт.
- `call-records.component.html:28` — `[innerHTML]` разом із `| safe` для транскрипту. Так було й до тікета: компонент тепер просто з'являється ще в одному місці. Зміни в діфі нема.

### Verified OK
- Контракт: FE лише читає `callr_actions[].source` з `GET /api/orders/:id`. Поле додано в `ICallrAction` як опційне, значення з enum BE (`proxy_phone` | `warm_transfer`). Жодного POST/PUT, polling чи нових запитів немає, тож AC2 (пізній запис не змінює статус, гроші й SMS) з боку FE не порушено.
- AC1: `recordings` у `warm-transfer-result` — `computed` від `order().callr_actions`. `currentOrder` після refetch/resolve отримує повний ордер (`onWarmTransferResolved` → `currentOrder.set(order)`), тож записи підхоплюються, а при повторному відкритті ліда приходить і пізній запис. Один `app-call-records` на кожен запис у порядку з BE (asc за `date_created`), `track record._id`.
- Info → Call records: `@if`/`@for` перейшли на `proxyCallRecords()`. Якщо записів лише WT, секції Call records немає взагалі, порожнього акордеону не залишається. `track $index` замінено на `track _id`.
- AC3: плеєр живе в ордері, який BE віддає лише власнику або адміну. Адмін бачить той самий блок над `app-warm-transfer-admin-details`. Адмінську `pages/leads/lead-edit` не змінено, як і обіцяє план.
- `CallRecordsComponent` standalone, правильно доданий в `imports`. SCSS у px, БЕМ того самого блоку, без Tailwind.
- Spec: два WT і один proxy дають 2 плеєри для покупця й для адміна, без WT-записів секції немає; `splitCallRecords` зберігає порядок і відносить запис без `source` до `other`. `check.md` round 1: tsc, lint, suite і build PASS.
