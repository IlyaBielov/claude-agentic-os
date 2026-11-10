# План — ISTL-7921
Смуга: S — 2 файли (1 правка в сервісі + 1 новий spec), нового екрана нема

## Розуміння
- Що змінюється для користувача: у My Tickets (і на сторінці тікета) тікет, який у Zendesk стоїть в «Awaiting 10-Day Follow-Up», показується жовтим бейджем «ACTION REQUIRED – CONTINUE FOLLOW-UP» у колонці Status — і для користувача, і для адміна. Такий тікет лишається серед відкритих: без галочки «Solved», не потрапляє у фільтр «Solved». У фільтрі статусів з'являється опція «Action Required – Continue Follow-Up».
- Чого не робимо: синк із Zendesk і порожню `date_solved` (AC1, AC4) — це BE, PR #977 уже в dev; назву «Awaiting 10-Day Follow-Up» ніде не показуємо і не мапимо (BE її не шле); окремого випадаючого списку для ручної зміни статусу у FE нема і не додаємо (FE уміє лише solve/unsolve — `src/app/pages/issue-view/issue-view.store.ts:194-219`).
- Суперечності: нема. Опис (Natalia, 28–29.10) і коментар BE (Timonin, 03.11) кажуть одне й те саме; DM Timonin 04.11 лише підтверджує «бекенд на деві».

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `GET /api/issues/all` | шле `status=<csv>` (значення = `name` зі списку статусів), `solved=true|false`; читає `docs[].status` (сирий рядок) і `docs[].date_solved` | `status` ділить по комі → `$in` (значення має збігтися символ у символ, en dash U+2013); `solved=true` → `date_solved != null`, `false` → `date_solved == null` | `ispeedtolead-be/controllers/issues.js:120-124, 129-130` |
| те саме — новий статус | читає `status === 'action required – continue follow-up'` | зберігає тікет із цим `name`, `date_solved` лишає порожньою; «Awaiting 10-Day Follow-Up» не зберігає | Timonin 03.11 (PR #977, merged → dev 04.11). Локальний BE-checkout (`dev`) PR ще не містить: `ispeedtolead-be/utils/enums/issue.enum.js:1-15` — 13 статусів, `utils/enums/issues.js:66-71` solved_status без нового — **не перевірено локально** |
| `GET /api/issues/id/:id` | читає `status` → бейдж на сторінці тікета | те саме поле | `src/app/pages/issue-view/components/issue-view-status/issue-view-status.component.html:1-9` |
| `GET /api/settings/enums` → `issues.status` | FE **не читає** `issues.status` для підписів/кольорів — бере лише `entity_name`, `lead_refund_reason`; підписи й кольори статусів — з хардкод-списку `IssuesService.issueStatuses` | BE віддає новий статус у enums (Timonin) — FE його ігнорує, тому без запису у FE бейдж буде без кольору (білий/чорний fallback) | `src/app/core/services/issues.service.ts:196-211`; `src/app/shared/pipes/issue-status-style.pipe.ts:12-16` |

Де `issueStatuses` споживається (інвентар grep, усі три місця отримують новий статус автоматично):
- `src/app/shared/pipes/issue-status-style.pipe.ts:12` — колір бейджа за точним `name` (таблиця `issues.component.html:150-157`, сторінка тікета, `result-details-card.component.html:17-18`);
- `src/app/modules/search-filters/constants/search-filters.constant.ts:80-85` — опції фільтра статусів (`filters.component.ts:119`, `filters-more.component.ts:871`), chips-підписи через `title` (`search-filters-schema.constant.ts:443-447`).
Колонка Status друкує сирий `issue.status`, а не `title` (`issues.component.html:156`), верхній регістр — CSS (`issues.component.scss:83`, `white-space: nowrap` :87) — тобто «ACTION REQUIRED – CONTINUE FOLLOW-UP», як на скріншоті #2. Галочка «Solved» у колонці Unread і колонка Rating залежать лише від `date_solved` (`issues.component.html:31, 173`) — AC4 на FE виконується автоматично, коли BE лишає дату порожньою.

## Кроки
### AC2 + AC3 — бейдж «Action Required – Continue Follow-Up» у Status (користувач і адмін)
- `src/app/core/services/issues.service.ts` — у `issueStatuses` після `'closed – no response'` (рядок 100) додати `{ name: 'action required – continue follow-up', title: 'Action Required – Continue Follow-Up', hex: '#FFFF00', color: '#000000' }`. `name` — малі літери, en dash U+2013 (як у `closed – no response`, рядок 96); колір — палітра наявного «Pending» (рядки 41-46), бо скріншот #2 показує жовтий бейдж, а окремого мокапа нема (research `overall`).
- Нічого більше: фільтр статусів і пайп підхоплюють запис самі (інвентар вище). Один і той самий компонент служить користувачу й адміну (`issues.component.html:76, 179` — різниця лише в колонках за `issues_list`).
### AC1, AC4 — синк і «не Solved»
- FE-змін нема: BE (PR #977). FE лише не повинен заважати: `solved=true/false` і галочка Solved читають `date_solved`, а не статус — підтверджено вище.

## Тести
- AC1 ★ QA: TC — тікет із Zendesk у «Awaiting 10-Day Follow-Up» на dev має `status = 'action required – continue follow-up'`, `date_solved` порожня (БД read-only). На stl-dev зараз жодного такого документа (статуси в `issues`: new 581 · solved 399 · null 301 · refunded 154 · rejected 11) → без вебхука кейс `BLOCKED (дані)`, не код.
- AC2 ★ unit: `src/app/shared/pipes/issue-status-style.pipe.spec.ts` (новий) — `'action required – continue follow-up'` → `#FFFF00` / `#000000`; той самий рядок із дефісом `-` → fallback `#FFFFFF` / `#000000` (доводить, що збіг іде за en dash, і ловить одруківку в `name`). QA: TC — My Tickets з відповіддю `/issues/all`, де один doc має новий статус (справжній тікет dev, підготовлений основною сесією) → жовтий бейдж «ACTION REQUIRED – CONTINUE FOLLOW-UP», «Awaiting 10-Day Follow-Up» ніде нема; те саме під адміном.
- AC3 ★ QA: TC — бейдж у колонці Status має ті ж метрики, що NEW/REFUNDED (uppercase, 10px, 4px 12px, один рядок); у фільтрі статусів є опція «Action Required – Continue Follow-Up», вибір її шле `status=action%20required%20%E2%80%93%20continue%20follow-up`, chip підписаний title.
- AC4 ★ QA: TC — той самий doc із `date_solved: null`: у колонці Unread годинник/ключ, а не галочка Solved; фільтр «Solved» (`solved=true`) його не містить, `solved=false` — містить.

## Рішення
- Один запис у хардкод-списку — підхід, який BE назвав явно (Timonin 03.11, пункт 1) і який уже використовують усі три споживачі; жодного нового механізму (BE enums `issues.status` FE для підписів не читає — лишаємо як є, це поза тікетом).
- Колір = палітра «Pending» (#FFFF00/#000000): скріншот #2 показує жовтий бейдж, мокапа нема; «per design» від BE закрито скріншотом (research `overall`).
- Дані для перевірки екрана — справжні тікети dev (рішення Іллі 05.11): основна сесія перед verify ставить 1–2 тікетам тестового акаунта `status = 'action required – continue follow-up'`, `date_solved = null` (рівно як вебхук PR #977), старі значення — у `work/ISTL-7921/db-seed.json`, після verify повертає. Verify агент БД лише читає.
- Spec — лише на пайп: єдина логіка, яку варто довести, — точний збіг з en dash.

## Measurement
measure: not needed — статичний запис у списку констант, жодного нового запиту чи рендер-шляху (`.claude/rules/flow-measurement.md`).

## Open questions
- нема
