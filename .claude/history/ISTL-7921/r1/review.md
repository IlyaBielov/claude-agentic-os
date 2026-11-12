## round 1 · tree b56f9c90c402fd1f381f1dc91d7c23cf4b60bc57 · reviewer

## Review: ISTL-7921 — статус «Action Required – Continue Follow-Up» у My Tickets

Блокуючих проблем немає. Уся зміна — один новий запис у списку статусів і один новий unit-тест.

### Blocking
- нема

### Notes (not blocking)
- **Зміна ще не закомічена.** `git diff origin/main...HEAD` порожній. Правка в `src/app/core/services/issues.service.ts` лежить у робочому дереві як `M`, а `src/app/shared/pipes/issue-status-style.pipe.spec.ts` — як `??`. Перед push/PR треба закомітити обидва файли, інакше PR вийде порожнім.
- **Ширина колонки Status (для QA, AC3).** `src/app/pages/issues/issues.component.scss:77-88`: у `.issue-status-color` стоїть `white-space: nowrap`, а «ACTION REQUIRED – CONTINUE FOLLOW-UP» — найдовший підпис серед статусів. Бейдж буде в один рядок і може розширити колонку або дати горизонтальний скрол на вузькому екрані. Це візуальна перевірка, а не баг у логіці, бо поведінка така сама, як у «CLOSED – NO RESPONSE».
- **Колір узято з «Pending».** `issues.service.ts:101-106`: `#FFFF00`/`#000000` збігається з «Pending», тож у таблиці ці два статуси відрізняються лише текстом. Так вирішено в плані (жовтий бейдж на скріншоті #2, окремого мокапа нема). Залишаю як примітку для дизайну.

### Verified OK
- **Збіг рядка з BE.** Перевірив байти: `name` = `'action required – continue follow-up'`. Усі літери малі, тире — en dash U+2013 (`e2 80 93`), той самий символ, що в `closed – no response`. `title` = `'Action Required – Continue Follow-Up'`. Це точно те, що просив BE (коментар Timonin 03.11, п.1).
- **Колір бейджа.** `IssueStatusStylePipe` (`src/app/shared/pipes/issue-status-style.pipe.ts:12`) шукає статус за точним `name`, тому новий статус отримує жовтий фон і чорний текст. Це працює в таблиці My Tickets (`issues.component.html:150-157`), на сторінці тікета і в result-details-card. Компонент один і для користувача, і для адміна (AC2).
- **Фільтр статусів (AC3).** `ISSUE_STATUSES` (`src/app/modules/search-filters/constants/search-filters.constant.ts:80-85`) будується з `IssuesService.issueStatuses()`, тому з'являється опція з `label`/`chipsLabel` = title і `value` = name. У `status=` передається саме значення, з яким BE робить `$in`.
- **«Awaiting 10-Day Follow-Up» ніде не показується.** Мапінгу агентської назви у FE немає, і BE її не надсилає (AC2).
- **«Не Solved» (AC4).** Галочка Solved і фільтри `solved=true/false` залежать лише від `date_solved`. FE ніде не перевіряє рядок статусу на «solved»: grep по `issueStatuses` і порівняннях статусів знайшов лише пайп і константу фільтра. Отже, якщо BE залишає `date_solved` порожнім, тікет показується серед відкритих.
- **Unit-тест.** Новий spec перевіряє стиль для назви з en dash і fallback на білий фон, коли в назві звичайний дефіс. Це ловить одруківку в тире. Тест створює чистий пайп без DI — це коректно, бо `issueStatuses` статичний сигнал.
- **Перевірка gate.** Раунд 1 у `check.md`: tsc, lint, тести і build — PASS.
- **Безпека.** Немає `innerHTML`, URL чи секретів. Нових підписок/RxJS або Tailwind/template-driven форм теж немає.
- **Фікс-раунд.** У `fix-list.md` немає жодного раунду фіксів (лише позначка плану), тож перевіряти нічого.
## round 2 · tree 93955d681e21e4f4410d2765760ea5839cfd3b6b · fix delta

## Review: ISTL-7921 — fix round 1 (delta b56f9c9..93955d6)

### Fix-round check
- R1 / TC2 — fixed. У `src/app/core/services/issues.service.ts:104-105` статус `'action required – continue follow-up'` тепер має `hex: '#FFF0C2'` і `color: '#7A5300'`. Раніше там були `#FFFF00`/`#000000`. Я подивився `attachments/34336_image-20261029-094027.png`: там блідо-жовтий бейдж із темно-жовтим/коричневим текстом, тож нові значення йому відповідають. `src/app/shared/pipes/issue-status-style.pipe.spec.ts:9-10` очікує ті самі значення. Тест на дефіс замість en dash з fallback `#FFFFFF` не змінювався.

### Blocking
- нема

### Notes (not blocking)
- Повідомлення користувача, з якого почався цей запуск: «Прибери бекграуд і додай іконку фільтра [Image #4]». Ця дельта його не стосується. Вона лише міняє кольори бейджа, а фон залишається (`#FFF0C2`), і іконки фільтра не додано. Image #4 я не бачу, тому не можу сказати, до якого елемента цей запит і чи він стосується ISTL-7921. Якщо він про цей бейдж, то «прибрати фон» суперечить скріншоту #2 з тікета. Це має вирішити людина, а не рев'ю коду, тому до blocking не відношу.
- Примітка з попереднього рев'ю про те, що колір збігався з «Pending» (`#FFFF00`), більше не актуальна: тепер у статусу своя палітра.

### Verified OK
- Дельта зачіпає 2 файли і 10 рядків. `name` і `title` не змінено, en dash U+2013 на місці, тож контракт із BE (`status=` у `GET /api/issues/all`) не зачеплено.
- grep по `src/`: старі `#FFFF00`/`#000000` для нового статусу більше ніде не використовуються, інших spec, які б перевіряли ці значення, нема.
- Споживачі `issueStatuses` (пайп кольору бейджа, опції фільтра статусів) отримують нові кольори автоматично. Логіка не змінювалась, тож нових станів, RxJS чи проблем із безпекою дельта не додає.
## round 3 · tree d86cf4be7677a4becf474aa33358068056c80cb1 · fix delta

## Review: ISTL-7921, раунд фіксів 2 (delta 93955d6..d86cf4b)

Блокерів немає. Бейдж «Action Required – Continue Follow-Up» на My Tickets тепер у два рядки з розривом після тире, як просили.

### Fix-round check
- R2 / TC2: виправлено.
  - Клітинка Status (`src/app/pages/issues/issues.component.html:156`) тепер виводить `issue?.status | issueStatusBadge`.
  - Для `'action required – continue follow-up'` пайп `src/app/shared/pipes/issue-status-badge.pipe.ts` повертає `badgeText` (`'action required –\ncontinue follow-up'`, `src/app/core/services/issues.service.ts:106`).
  - `white-space: pre` (`src/app/pages/issues/issues.component.scss:87`) показує `\n` як розрив рядка, тому бейдж виходить у два рядки з розривом після тире.
  - `text-transform: uppercase` і кольори #FFF0C2 / #7A5300 з раунду 1 не змінилися.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/pages/issues/issues.component.scss:87`: `pre` замість `nowrap` діє на всі статуси. Пробіли навколо інтерполяції не потраплять у бейдж, бо `>{{ … }}</span` стоїть впритул, і інші статуси й далі в один рядок, як було з `nowrap`. Регресії не бачу.
- `src/app/pages/issue-view/components/issue-view-status/issue-view-status.component.html` і `result-details-card.component.html` теж показують статус, але не через новий пайп. Там бейдж лишається в один рядок. Fix-list стосується лише My Tickets, тож це не блокер. Якщо дизайн хоче два рядки й на сторінці тікета, туди треба окремий фікс.
- `issue-status-badge.pipe.ts`: `standalone` не вказано, але в Angular 22 це і так standalone за замовчуванням. Пайп у `imports` компонента підключено правильно. `issue-status-style.pipe.ts` має явне `standalone: true`, це лише питання стилю.
- Пайп чистий і читає статичний signal `IssuesService.issueStatuses()`. Так само працює наявний `IssueStatusStylePipe`, тож це прийнятно.

### Verified OK
- Порожній статус (`null` / `''`) показує `N/A`, як і до зміни (`issue.status || 'N/A'`). Невідомий статус показується як є.
- `name` збігається з ключем у `issueStatuses` (en dash U+2013), тож пошук пайпа і стилю знаходить однаковий запис.
- Spec пайпа покриває перенос, інші статуси й N/A.
- Нових запитів, `innerHTML`, підписок чи Tailwind у змінах немає.
