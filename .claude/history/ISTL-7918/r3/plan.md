# План — ISTL-7918
Смуга: M — 12 файлів, без нового екрана (стилі, шаблон і спек `istl-pagination`, клас «біля кінця сторінки» в `HideOnScrollService` + його спек, 5 сусідніх SCSS, спрайт, README). Worktree: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7918`. Дельта поверх `034f3eee7`.

## Розуміння
- Чому фіча при скролі пропала: її прибрав коміт `034f3eee7` (фікс-раунд 11.11). План того раунду записав «не липка на телефоні» як вирішене (`state.md:11`), бо Artem повернув її дефектом 3, а тікет каже «not sticky нижче 768px». У коді: хост на ≤ 767 має `position: static` (`istl-pagination.component.scss:31-37`), а спек вимагає, щоб `bars-hidden` у стилях не було (`istl-pagination.component.spec.ts:637-646`). Ховання меню не чіпали (`hide-on-scroll.service.ts:216-220`, `bottom-nav.component.scss:12-14`) — зникла лише реакція смуги.
- Що вже є на гілці (PR #1009, рев'ю PASS): стрілки 36×36 без тексту, 8 з 9 функціональних дефектів Artem виправлено (F7 — у коміті мержу), смуга на телефоні в потоці, відступ у кінці стрічки «меню + пілюля + 8px».
- Що змінюється для користувача:
  - телефон: гортаєш униз — меню ховається, смуга пагінації виїжджає на його місце; гортаєш угору — меню повертається, смуги посеред списку нема. Так на /leads і в усіх таблицях, як у `c99668902`;
  - біля кінця списку (останні ~280px) з показаним меню смуга стоїть над меню й пілюлею Sort / Filter і не з'їжджає під них, коли гортаєш угору (дефект 2 — стан зі скриншота F2 — не повертається); вище цієї зони смуга плавно ховається вниз;
  - у кінці списку зі схованим меню під смугою лишається порожній відступ під меню (на /leads ще й під пілюлю) — як сьогодні;
  - клік по номеру сторінки повертає меню (перехід скидає стан), список стрибає до початку — як сьогодні;
  - телефон: стрілки 44×44, номери не менші за 40×44, «…» 20×44 (V5);
  - без тіні над смугою (V1); на ≥ 1280 між стрілкою і першим номером 12px (V2); «…» 28×36 звичайної ваги, чотиризначний номер 58px, решта 36 (V3/V4) — ширина пейджера тепер залежить від сторінки;
  - Go to page: підказка 13px #A0A3BD, число 13px 500 (V6), стрілка з древком (V7), помилка за 6px над полем (V10);
  - hover: лише фон #F5F7FA, без блідості (V8); неактивна стрілка не реагує, підказки нема (V9).
- Чого не робимо:
  - V11: на планшеті «Showing …» лишається 12px (`state.md:37`).
  - Глобальне `button:hover` (`styles.scss:385-388`) і символ `arrow-right` у `icons.svg:54-56` (ще 6 читачів) не чіпаємо.
  - Від'ємний `margin-bottom` у стрічці з `c99668902` не повертаємо — це причина дефекту 2.
  - Коли меню ховається й повертається (пороги 40 / 16px, `FOCUS_REVEAL`) — без змін; у сервіс додаємо лише другий клас. BE, F7 (коміт мержу, `state.md:12`), обхід `?page=999999` — без змін.
  - V2 на планшеті: лишається 16px, бо так у вузлі eFV0S (`history/ISTL-7918/r2/design.md:45`).
  - Чат і «+ Add» у стані «меню показане, смуга докована» не піднімаємо: вони лишаються там, де сьогодні стоять у кінці списку.
- Суперечності:
  - **Липка смуга на телефоні** — Ilya, research gate 11.11 17:10: «повернути поведінку з c99668902» (`state.md:39`) ↔ Dmytro, тікет 28.10: «Below 768px: not sticky … the task owner's decision», AC3 «At 375px the bar is not sticky» (`ticket.md:79, 103, 131`) ↔ Dmytro, 05.11: апрув PR #980 без коментаря, у PR уже був `c99668902` (`git.md:38-39`; Ilya 11.11 17:13: «тож Dmytro за неї», `state.md:41`) ↔ Artem, QA 11.11, дефект 3 (`ticket.md:269-283`).
  - **V11, «Showing …» на планшеті** — Ilya, research gate 11.11: «лишити 12px, навмисне» (`state.md:37`) ↔ Artem, QA 11.11: «Ожидается: 13px, как на остальных ширинах» (`ticket.md:499-507`) і тікет «Look and states exactly as in the handoff» (`ticket.md:45`).
  - **Тризначний номер** — Ilya, 02.11: «тризначні сторінки 36×36 квадрат» (`history/ISTL-7918/r1/state.md:152`) ↔ handoff: «Page: min 36×36 · padding 0 10» (`history/ISTL-7918/r2/design.md:14`), тобто ≈ 46px. Відповідь 11.11 «100% як в дизайні» називає лише 36 / 28 / 58 (`state.md:36`).
  - **Відступ у кінці стрічки** — Ilya, plan gate 11.11: «меню + пілюля + 8px» (`state.md:13`) ↔ Dmytro, тікет 28.10: «bottom menu height + safe-area inset» (`ticket.md:89`). Вирішено на plan gate 11.11; дельта на нього спирається.

## Контракт FE↔BE
Запитів нема: дельта — стилі, шаблон, спрайт і клас на `body`. Жоден запит не додається й не змінюється. Прокрутка стрічки покупця й сьогодні шле `POST /leads_view_buckets/save` — облік переглянутих карток (`leads-list.component.ts:1563-1582, 1304-1308`, `leads-view-buckets.service.ts:15-16`); дельта його не чіпає.

## Хто ще це використовує
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| `.pagination--sticky` на ≤ 767 (знову липка: `bars-hidden` → низ екрана, `bars-near-end` → над меню) | `istl-pagination.component.scss:31-42` | міняємо — AC3 |
| | `istl-table-bulk-bar.component.scss:15-18, 36-40`; спроектована в смугу на `my-leads.component.html:714-722` і `closer-program-admin.component.html:193-201` | міняємо — панель над смугою лише коли смуга на екрані (`bars-hidden` або `bars-near-end`); інакше як сьогодні: fixed 80px над меню |
| | `closer-program-admin.component.scss:55-63` — обгортка `__footer` нижче 768px статична й містить лише смугу, тож смуга там не липне, а клас `pagination--sticky` стоїть (`istl-pagination.component.ts:50`) | міняємо — на ≤ 767 обгортка `display: contents`, смуга липне як у решті таблиць; інакше панель вибраних зникла б з екрана посеред списку |
| | решта 49 шаблонів з `<istl-pagination … sticky>` (grep `<istl-pagination` −B2): смуга — прямий сусід `istl-table` / списку, обгортки нема | не чіпаємо |
| | `states.component.html:60` (панель без пагінації) | не чіпаємо, бо правило діє лише всередині `.pagination--sticky` |
| | `styles.scss:4092-4097` (чат на телефоні 75px), `:1139-1143` (`.post-controls`) | міняємо — телефонний блок: при `bars-hidden` і липкій смузі чат і «+ Add» над нею |
| | `styles.scss:4114-4131`, `:4134-4137` (≥ 768 і ≥ 1200) | не чіпаємо, крім коментаря `:4116` «the phone bar is not sticky» |
| | `leads-list.component.scss:1140-1161` (пілюля «Show N new leads») | міняємо — при `bars-hidden`, коли пілюля внизу і смуга показана, вона над смугою |
| | `leads-list.component.scss:2235-2240` (відступ 58px під пілюлю) | міняємо — те саме число віддаємо смузі змінною `--pagination-dock-gap`; від'ємний margin не повертаємо |
| | `leads-list.component.scss:2227-2232` (20px до смуги), `_containers.scss:26-28` | не чіпаємо |
| | `main.component.scss:150-153` (70px + safe-area під меню) | не чіпаємо; лінія докування смуги повторює це число — коментар у SCSS |
| | `bottom-nav.component.scss:12-14`, `filters-floating.component.scss:19, 43-46` | не чіпаємо — вони задають, де меню й пілюля |
| | `homepage2.component.scss:148`, `feedback-call-popup.component.scss:188`, `micro-survey-widget.component.scss:264` | не чіпаємо — на цих сторінках липкої смуги нема (`leads.component.ts:50` — єдиний хост стрічки з `stickyPagination`) |
| | `shared/ui/table/README.md:329` | міняємо — речення про телефон |
| | `istl-pagination.component.spec.ts:637-646` | міняємо — тест навпаки |
| `HideOnScrollService` — новий клас `body.bars-near-end` | `main.component.ts:128, 132` (єдиний провайдер); читачі `bars-hidden` (10 SCSS з grep) | не чіпаємо — `bars-hidden` ставиться за тими самими правилами |
| | `hide-on-scroll.service.spec.ts:16-100` | міняємо — нові сценарії; наявні лишаються зеленими |
| ширина слотів `pagination__pager--digits-N` (`scss:102-194`) | `istl-pagination.component.html:13`, `.ts:96` | клас лишається (кроки шрифту для 5–6 цифр); правила ширини міняємо |
| | спек `:196-282, :551-578` (однакова ширина всіх слотів, 36px на телефоні) | міняємо |
| | `pagination__*` поза компонентом | grep порожній — ніхто не стилізує |
| відступ стрілки (`scss:196-210`) | спек `:446-459` (планшет 16 «без override»), `:534-549` (телефон 12) | міняємо перший, другий лишається |
| помилка Go to page (`scss:368-381`) | спек `:592-618` (`top: 4px`, `line-height: 14px`) | міняємо |
| іконка Go | `icons.svg#arrow-right` — ще `game-mode-crm.component.html:89`, `crm-connect-banner.component.html:31`, `leads-auto-match-banner.component.html:27`, `enter-game-mode-banner.component.html:28`, `game-mode-lead-card.component.html:62`, `email-campaigns-edit-select-menu.component.html:17` | не чіпаємо — новий символ додаємо в `lucide-icons.svg` |
| `ICONS_TS` (`icon.component.ts:3`) | `icon.component.ts:17` — усі `app-icon`; прямі `<use>` без `ts` (`partnership-manager-banner.component.html:45-69`) | міняємо значення — інакше кешований спрайт без нового символу |
| hover кнопок | глобальне `button:hover` (`styles.scss:385-388`) | не чіпаємо — перекриваємо в компоненті |

## Кроки
### AC3 — телефон: смуга виїжджає при скролі вниз, біля кінця стоїть над меню й пілюлею
Джерело правил `bars-hidden` — `git -C <worktree> show c99668902 -- <файл>`: відновити телефонні блоки, крім від'ємного margin стрічки й тіні. Докування біля кінця — нове.
- `src/app/core/services/hide-on-scroll.service.ts:122-171, 211-220` — другий клас `bars-near-end` на `body`: стоїть, коли сервіс увімкнений (`isEnabled`, `:173-177`) і `maxY − y ≤ 280` (280 ≥ відступ 128 + смуга до 133: на виході із зони місце смуги вже нижче екрана). Рахувати на початку `update()`, до ранніх `return`, незалежно від `hidden`; `reset()` його не чіпає. Знімати на `NavigationEnd` (`:105-110`) і в `onDestroy` (`:112-119`).
- `src/app/shared/ui/pagination/istl-pagination.component.scss:31-42` — на ≤ 767 хост `.pagination--sticky`: `position: sticky`, `bottom: -140px`, `transition: bottom var(--motion-base) var(--ease-standard)`; при `:host-context(body.bars-near-end)` — `bottom: calc(70px + env(safe-area-inset-bottom) + var(--pagination-dock-gap, 0px))` (лінія = місце смуги в кінці списку); при `:host-context(body.bars-hidden)` — `bottom: 0`, правило стоїть останнім і перемагає. Без `box-shadow` (V1). `margin-inline` і `margin-bottom: 0` лишаються.
- `src/app/pages/leads/leads-list/leads-list.component.scss:2235-2240` — у `:host(.leads-list--floating-actions)` додати `--pagination-dock-gap: 58px` (те саме, що `padding-bottom`); `:1145-1148` — при `bars-hidden` пілюля `.new-leads-button--above-bar` без `--under-sticky` не їде вниз, а стає за 16px над смугою.
- `src/app/shared/ui/table/components/istl-table-bulk-bar/istl-table-bulk-bar.component.scss:36-40` — на ≤ 767 для `body.bars-hidden .pagination--sticky` і `body.bars-near-end .pagination--sticky`: панель над смугою, як правило `:23-33` для ≥ 768, з `translate: none`. В інших станах — як зараз.
- `src/app/pages/admin/closer-program/closer-program-admin.component.scss:55-69` — на ≤ 767 `__footer` → `display: contents`, його `margin-top: 16px` перенести на `__pagination`.
- `src/styles.scss:4114-4131` — телефонний блок: `body.bars-hidden:has(istl-pagination.pagination--sticky)` піднімає `.post-controls` і чат так, щоб їхній низ був за 16px над смугою (у `c99668902` 120px; після V5 ≈ 128px — зміряти на 375); оновити коментар `:4116`.
- `src/app/shared/ui/table/README.md:329` — виправити речення про телефон.
- Стани: порожньо — смуги нема (`pagination--hidden`), правила не діють · завантаження — до першої відповіді смуги нема; `bars-near-end` з'являється лише з першим кадром прокрутки, до нього смуга стоїть на своєму місці в потоці · помилка BE — не стосується · мобілка — меню сховане посеред списку: низ смуги = низ екрана; меню сховане в кінці: смуга на своєму місці, під нею порожній відступ; меню показане посеред списку: смуги нема; меню показане в останніх 280px: смуга над пілюлею й меню (на /leads низ 684 при верху пілюлі 688 на 375×812), не рухається з вмістом; вихід із зони вгору — з'їжджає вниз за 250 мс. 768–1279 і ≥ 1280 — як зараз (клас на планшеті ставиться, правила лише в телефонному media). Уже ламалось (ISTL-7711 r1): панель вибраних (/my-leads покупця, /admin/closer-program), чат, «+ Add» (/users-selections), пілюля нових лідів — подивитись в обох станах меню посеред і біля кінця списку; чат у кінці таблиці заходить на праву стрілку смуги й сьогодні — лишається · роль/флаг/гість — /leads покупця і таблиці адміна однаково; homepage2, get-leads, bookmarks без `stickyPagination` — у потоці; webview (`hide-on-scroll.service.ts:173-177`) — класів нема, смуга в потоці · повернення на крок — клік по сторінці = `router.navigate` (`leads-list.component.ts:655-659`, таблиці — `page-query-sync.service.ts:140-146`) → `NavigationEnd` → `reset()` (`hide-on-scroll.service.ts:105-110, 211-214`): меню повертається, `bars-near-end` знімається, смуга ховається; список стрибає до початку · клавіатура — Tab у пейджер прокручує сторінку до смуги; у `FOCUS_REVEAL` не додаємо.

### AC1 · V1, V2, V3/V4, V8, V9 — вигляд пейджера на десктопі й планшеті
- `istl-pagination.component.scss:18-21` — прибрати `box-shadow`; лінія зверху — наявний `border-top` (`:52`).
- `…scss:196-210` — між стрілкою і першим / останнім номером 12px на ≥ 1280 (margin 8 + gap 4); на 768–1279 лишається 16 окремим media; телефон 12 як є.
- `…scss:102-194, 251-253, 275-290` і `istl-pagination.component.html:30-39` — слоти: номер `min-width: 36px` без бічних відступів; номер від 1000 — клас `pagination__page--wide` (`[class…]="page.value >= 1000"`) з `padding: 0 10px` і шириною за текстом («2,005» = 58); «…» — `width: 28px`, `font-weight: 400`. Правила ширини `--digits-1…6` і зменшення шрифту для `--digits-4` прибрати; кроки шрифту для 5–6 цифр на ≤ 1279 лишити.
- `…scss:236-249` — hover лише для активних: `&:hover:not([aria-disabled='true'])` → фон #F5F7FA і `opacity: 1`; те саме `opacity: 1` для `&__goto-submit:hover:not(:disabled)` (`:353-355`).
- `istl-pagination.component.html:18, 47` — `[matTooltipDisabled]` на неактивній стрілці.
- Стани: порожньо — смуги нема · завантаження — не стосується · помилка BE — не стосується · мобілка — див. V5 · роль/флаг/гість — однаково (48 таблиць, стрічка, AutoMatch) · повернення на крок — ширина пейджера змінюється між сторінками (на 1 000-й три номери по 58), стрілки зсуваються — так у макеті · клавіатура — неактивна стрілка лишається у фокусі Tab з `aria-disabled`; кільце `:focus-visible` без змін. Пастка: нове правило hover специфічніше за `&__page--current:hover` (`:261-263`) — поточна сторінка на hover має лишатись #FDEEEE; неактивна стрілка — 40% і білий фон.

### AC3 · V5 — цілі натискання на телефоні
- `istl-pagination.component.scss:229-234, 266-273, 287-289` — у `@media (max-width: 767px)`: стрілки 44×44; номери `min-width: 40px; height: 44px`, широкий номер `padding: 0 6px`; «…» `width: 20px; height: 44px`.
- Стани: порожньо — не стосується · завантаження — не стосується · помилка BE — не стосується · мобілка — 375: найширший ряд «1 … 1,003 … 2,005» ≈ 308px у 343px; на 320px ряд не влазить і сьогодні (322px) · роль/флаг/гість — однаково · повернення на крок — не стосується · клавіатура — не стосується. Смуга вища на 8px — від цього числа в кроці AC3 (−140, 128, 280).

### AC4 · V6, V7, V10 — Go to page
- `istl-pagination.component.scss:318-337` — поле: `font-size: 13px; font-weight: 500`; `&::placeholder` — 13px, 400, #A0A3BD, `opacity: 1`.
- `src/assets/icons/lucide-icons.svg` — символ `arrow-right` (lucide, 24×24, stroke); `istl-pagination.component.html:83` — `file="lucide-icons"`; `src/app/shared/ui/icon/icon.component.ts:3` — нове значення `ICONS_TS`.
- `istl-pagination.component.html:59-94` і `…scss:368-381` — поле й помилка в обгортці `pagination__goto-field` (`position: relative`); помилка: `bottom: 100%; margin-bottom: 6px; left: 0; line-height: 12px` — рівно 6px над полем, по його лівому краю (`history/ISTL-7918/r2/design.md:43`).
- Стани: порожньо — не стосується · завантаження — не стосується · помилка BE — не стосується · мобілка — Go to page сховане на ≤ 1279 · роль/флаг/гість — однаково · повернення на крок — помилка зникає з наступним символом, як зараз · клавіатура — Enter і кнопка як зараз; `aria-describedby` далі вказує на помилку. Уже ламалось (r2 fix-list:94): текст помилки не має виходити за верхню лінію смуги — з `line-height: 12px` його верх на рівні лінії.

## Тексти з тікета
| AC | Де на екрані | Дослівно |
|---|---|---|
| AC1 | підказка активної стрілки назад / вперед | `Previous page` · `Next page` |
| AC4 | помилка над полем Go to page | `Enter 1–{N}` (приклад QA: `Enter 1–647`) |
| AC4 | підпис поля | `Go to page` |
| AC1 | діапазон (без змін) | `Showing {from}–{to} of {total} {items}` |
| AC3 | посилання QA, телефон | `/leads` · `/leads?unholded=true` · `/users` |
| AC1 | посилання QA, V4 | `/transactions` |

Маршрути: `/leads` → `LeadsModule` (`core/components/main/main.routes.ts:49-53`), стрічка з `stickyPagination` (`pages/leads/leads.component.ts:48-57`); `/users` → `UsersListComponent` (`:173-177`); `/transactions` (`:486-490`); `/my-leads` → `MyLeadsModule` (`:72-76`); `/users-selections` (`:580-584`).

## Дизайн
| AC | Екран | Елемент | Що змінюється на екрані | Макет |
|---|---|---|---|---|
| AC3 | leads (375) | `istl-pagination.pagination--sticky` | меню сховане — смуга внизу екрана; меню показане — лише в останніх ~280px списку, над пілюлею й меню | макета нема (рішення Ilya 11.11); «було» — `attachments/34471_ISTL-7918_F3.png`, заборонений стан — `34470_ISTL-7918_F2.png` (смуга під пілюлею й меню) |
| AC1 | users | `istl-pagination.pagination--sticky` | без тіні, лише лінія 1px #E2E4E9 | `attachments/34478_ISTL-7918_V1.png` |
| AC1 | users | `[data-testid="pagination-prev"]` | 12px до «1» на ≥ 1280; неактивна — без hover і підказки | `34479_ISTL-7918_V2.png`, `34486_ISTL-7918_V9.png` |
| AC1 | users | `.pagination__ellipsis` | 28×36, вага 400 | `34480_ISTL-7918_V3.png` |
| AC1 | transactions | `.pagination__page` | «1»–«5» 36×36, «2,005» 58×36 | `34481_ISTL-7918_V4.png` |
| AC1 | users | `.pagination__page` | hover: фон #F5F7FA, цифра #1B2132 | `34485_ISTL-7918_V8.png` |
| AC3 | leads (375) | `.pagination__pager` | стрілки 44×44, номери ≥ 40×44, «…» 20×44 | `34482_ISTL-7918_V5.png` |
| AC4 | users | `[data-testid="pagination-goto-input"]` | підказка 13px #A0A3BD, число 13px 500 | `34483_ISTL-7918_V6.png` |
| AC4 | users | `[data-testid="pagination-goto-submit"]` | стрілка з древком | `34484_ISTL-7918_V7.png` |
| AC4 | users | `.pagination__goto` (помилка — новий елемент-обгортка всередині) | «Enter 1–N» за 6px над полем | `34487_ISTL-7918_V10.png` |
- Ширини: 1440 — усе; 1024 — без тіні, відступ стрілки 16, діапазон 12px; 375 — телефон. `design/shots.json` і «before» нема (`design.md:5`); ліва половина скриншотів QA — макет, права — dev до фіксу.

## Тести
- AC3 · телефон ★ QA: 375×812, покупець `/leads?unholded=true` і адмін `/users`. Гортати колесом кроками по ~300px (не одним `scrollTo`: стрибок, більший за екран, за кадр сервіс вважає скриптом і меню не ховає — `hide-on-scroll.service.ts:147-156, 167-169`). Після 5–6 кроків → на body `bars-hidden`, низ смуги = низ екрана, меню й пілюлі не видно. Вгору на 100px → меню видно, смуги на екрані нема. Кінець списку, потім вгору на 20–40px, пауза 300 мс → меню видно, низ смуги не нижчий за верх пілюлі Sort / Filter (на /leads) і верх меню, номери натискаються; вгору ще на 100px — те саме. Прокрутка не шле запиту списку (`POST /api/leads/all`, `GET …/users/all`); `POST /leads_view_buckets/save` на стрічці — очікуваний облік переглядів. Клік «2» при схованому меню → меню повертається. Unit: `hide-on-scroll.service.spec.ts` — `bars-near-end` є при `maxY − y ≤ 280`, нема вище, нема на ширині ≥ 1200, знімається на `NavigationEnd`; `istl-pagination.component.spec.ts` — у телефонному media `position: sticky` не скасовано, є від'ємний `bottom`, правила з `bars-near-end` і `bars-hidden` у цьому порядку; `box-shadow` нема.
- AC3 · лишається «1024 і 1440 липка, на 1024 без Go to page» ★ unit: `istl-pagination.component.spec.ts` — базове `position: sticky; bottom: 0` поза media + наявні `:391-415`.
- AC10 · телефон ★ QA: 375, покупець `/my-leads`, вибрати рядок: меню показане посеред списку — панель видно над меню; меню сховане — панель над смугою; біля кінця — над смугою. Те саме на `/admin/closer-program` (адмін).
- AC3 · V5 ★ QA: 375, /leads — стрілки 44×44, номери ≥ 40×44, «…» 20×44. Unit: значення в телефонному media.
- AC1 · V3/V4 ★ QA: 1440, `/transactions` — «1»–«5» 36×36, «…» 28×36, «2,005» 58×36; `/users` — усі номери 36. Unit: номер 36, широкий `padding: 0 10px` без фіксованої ширини, «…» 28.
- AC1 · V1 ★ QA: 1440 і 1024, `/users`, середина списку — `box-shadow: none`, зверху лінія 1px.
- AC1 · V2 ★ QA: 1440 — від правого краю стрілки до «1» 12px. Лишається планшет 16px ★ unit: спек `:446-459`, оновлений під media.
- AC1 · V8/V9 ★ QA: 1440, /users сторінка 1 — hover на «2»: `opacity: 1`, фон rgb(245, 247, 250); hover на поточній «1»: фон #FDEEEE; hover на лівій стрілці: фон білий, 40%, підказки нема; на сторінці 2 підказка `Previous page` є. Unit: hover на неактивній стрілці не дає `.mat-mdc-tooltip`; наявний `:916-931` лишається.
- AC4 · V6, V7, V10 ★ QA: 1440, /users — порожнє поле: підказка 13px rgb(160, 163, 189); введено «3»: 13px, 500; у кнопці `<use>` на `lucide-icons.svg…#arrow-right`; «648» + Enter → «Enter 1–647», 6px від низу тексту до верху поля, текст у межах смуги; запиту списку нема. Unit: оновлений `:592-618`.
- V11 · лишається 12px на планшеті ★ unit: спек — `font-size: 12px` у media 768–1279 для `.pagination__range`.

## Рішення
- Липкість — через зміну `bottom` у sticky, як у `c99668902`: три значення за двома класами body (−140 / лінія над меню / 0), анімація діє лише на прилиплу смугу.
- Дефект 2: самого відступу в потоці мало — меню повертається після 16px руху вгору (`hide-on-scroll.service.ts:15, 158-164`), і смуга за цей час з'їжджає під пілюлю (зазор 4px; так і на нинішній гілці, `verify.md:38`). Тому біля кінця смуга докується над меню. Чистим CSS «лише біля кінця» не виразити; позицію вже рахує `HideOnScrollService` у кожному кадрі — додаємо клас там, а не другий слухач прокрутки в компоненті.
- Ціна: порожній відступ під смугою в кінці списку зі схованим меню лишається; при малому русі вгору (16–40px) смуга підтягується на місце наприкінці анімації меню.
- closer-program: смуга стає липкою, як у решті таблиць — правила панелі й чату ключуються за класом, а не за тим, чи смуга справді липне.
- Ширина за слотом, а не за пейджером: у макеті «1» і «2,005» в одному ряду різні, тож правила `--digits-N` для цього не годяться. Іконка — новий символ у `lucide-icons.svg`: `icons.svg#arrow-right` читають ще 6 місць. V2 беремо лише на ≥ 1280: за кодом там 16px при будь-якій ширині стрілки (`scss:94, 197, 205`), у handoff 12 (`history/ISTL-7918/r2/design.md:12`).

## Measurement
measure: not needed — стилі одного компонента, телефонний блок у `styles.scss` і одне порівняння з перемиканням класу в наявному обробнику кадру; шлях першого завантаження не змінюється.

## Open questions
- **Липка смуга на телефоні — проти дефекту 3 Artem і тексту тікета (твоя дія).** Ти 11.11 17:10: повернути виїжджання при скролі; 17:13: Dmytro апрувнув PR #980 з цією поведінкою, погодити лише з Artem. У тікеті (Dmytro 28.10) досі «not sticky нижче 768px», апрув був без коментаря. План — за твоїм рішенням. Повідомлення для Artem: «По ISTL-7918, телефон (< 768px), дефект 3. Лишаємо так, як було в PR #980, який Dmytro апрувнув 05.11: гортаєш униз — нижнє меню ховається, смуга пагінації виїжджає на його місце; гортаєш угору — меню повертається, смуга лишається тільки біля кінця списку, над меню й кнопкою Sort / Filter. Приклад: /leads на 375px, середина стрічки — видно «Showing 1–24 of 744 leads» і сторінки, не треба гортати 24 картки до кінця. Дефект 2 (смуга під меню в кінці стрічки) виправлено. Ще два місця не як у тікеті й макеті: відступ у кінці стрічки = меню + кнопка Sort / Filter + 8px (у тікеті «меню + safe-area»); «Showing …» на планшеті лишаю 12px (у макеті 13px). Ок так? https://ispeedtolead.atlassian.net/browse/ISTL-7918». Надсилаємо й робимо, не чекаючи відповіді, чи чекаємо? І чи просити Dmytro виправити AC3 у тікеті?
- **V11, 12px на планшеті.** Ти 11.11: «лишити, навмисне». Artem 11.11 чекає 13px, тікет: «exactly as in the handoff». План — 12px, рядок про це в повідомленні вище. Підтверджуєш?
- **Тризначний номер сторінки: 36 чи ≈ 46?** 02.11 ти просив «тризначні 36×36 квадрат», 11.11 — «100% як в дизайні» для 36 / 28 / 58. За формулою макета (текст + 10px з боків) «647» вийде ≈ 46px. План — 36: Artem на «647» не скаржився, і пейджер не змінює ширину на списках до 999 сторінок. Лишаємо 36?
- **Макет не звірено в цьому раунді.** `design.md` раунду 3 без картинок макета й «before» і досі каже «візуальні поза скоупом». Значення V2 (12 на desktop, 16 на планшеті) і V10 взято із запису `history/ISTL-7918/r2/design.md:12, 43, 45` та скриншотів QA. Перед Implement — `/dev-design ISTL-7918` за pen.dev «Pagination — Dev Handoff» (вузли i375jR, eFV0S, qPHW4, u0cFgC).
- ❓ план vs кейс: AC3: телефон, посеред списку, меню сховане: план — ««телефон: гортаєш униз — меню ховається, смуга пагінації виїжджає на його місце»; Крок AC3: «на ≤ 767 хост `.pagination--sticky` знову `position: sticky` … при `:host-context(body.bars-hidden)` — `bottom: 0`»»; кейс — «TC14: «посеред списку смуги на екрані нема: вона `position: static`, її верх нижче низу в'юпорта. Видно її лише після останнього рядка чи картки»» (Відомий конфлікт між людьми, код його не розв'язує. За тікетом: «Below 768px: not sticky», AC3 «At 375px the bar is not sticky» (`ticket.md:79, 103, 131`), дефект 3 Artem (`ticket.md:269-283`). За рішенням Ilya на research gate 11.11: «повернути поведінку з c99668902» (`state.md:39`). Зараз на коді `position: static` (`istl-pagination.component.scss:31-37`), і TC14 сам зазначає «База: вже так». План іде за Ilya і виносить це в Open questions. Обидва документи тут розходяться свідомо, вибрати має людина на plan gate.)
- ✓ вирішено на plan gate 11.11 (TC14 знято) — з кейсів: суперечність, друге прочитання: на телефоні посеред списку смуги нема (Dmytro / Artem)
- ❓ з кейсів: суперечність: Ilya (research gate 11.11: на телефоні смуга виїжджає на місце меню, c99668902) vs Dmytro (опис і AC3 28.10: «At 375px the bar is not sticky», рішення власника задачі) і Artem (C1 F3 11.11: «посреди списка пагинации на экране нет»). TC8, TC9 і TC13 написані за рішенням Ilya, TC14 — за тікетом і F3.
- ❓ з кейсів: суперечність: pen.dev i375jR і Artem C1 V2 (12px стрілка → сторінки) vs pen.dev K2KGZ (16px при стрілках з текстом) і eFV0S (16px на планшеті при квадратних 36×36). Від цього залежить, чи TC11 входить у раунд.

## Критик
- ## Хто ще це використовує — рядок `istl-table-bulk-bar.component.scss:15-18, 36-40` / `closer-program-admin.component.scss:55-62` («не чіпаємо — смуга лишається в потоці»); Кроки AC3, bulk-bar: «міняємо — при липкій смузі й схованому меню панель над смугою»; для `/admin/closer-program` «не чіпаємо — смуга лишається в потоці, її батько-футер статичний нижче 768px» — Правило, яке відновлюють із c99668902 (`git show c99668902:…/istl-table-bulk-bar.component.scss`, видалене в 034f3eee7), — `:host-context(body.bars-hidden .pagination--sticky) { position: absolute; bottom: 100%; translate: none }`. Воно спрацьовує за класом, а не за тим, чи смуга справді липне. На closer-program у хоста є `sticky` і проєктований bulk-bar (`closer-program-admin.component.html:192-201`), тож клас `pagination--sticky` стоїть (`istl-pagination.component.ts:50`). Але обгортка `.closer-program-admin__footer` нижче 768px статична й містить лише смугу (`closer-program-admin.component.scss:55-63`), тому смуга не липне. Після кроку панель вибраних при `bars-hidden` стає absolute над смугою в кінці списку й зникає з екрана посеред списку. Сьогодні вона fixed `bottom: 80px` і лише зсувається на 68px (`istl-table-bulk-bar.component.scss:15-18, 36-40`), тобто лишається видимою. Телефонне правило в `styles.scss` (`body.bars-hidden:has(istl-pagination.pagination--sticky)`) так само підніме чат над смугою, якої на цій сторінці внизу екрана нема.
- ## Тести — AC3 · телефон: «Вниз на ~1800px → на body `bars-hidden`, низ смуги = низ екрана» — `hide-on-scroll.service.ts:147-156`: перший кадр лише ставить якір, а стрибок більший за `innerHeight` (812 на 375×812) за один кадр вважається скриптом: якір переставляється, `setHidden(true)` не викликається. Якщо прокрутити одним `scrollTo`/`scrollBy` на 1800px, `bars-hidden` не з'явиться і смуга лишиться за екраном (`bottom: -140px`). Клас ставиться лише після прокрутки кроками до 812px кожен, загалом ≥ 40px після якоря (`:167-169`). Інакше verify отримає хибний FAIL.
- [codex] Кроки → AC3 → Стани → повернення на крок: «клік по сторінці стрибає до початку списку, стан меню не змінюється» — src/app/pages/leads/leads-list/leads-list.component.ts:655 виконує router.navigate зі зміненим page. src/app/core/services/hide-on-scroll.service.ts:105 підписується на NavigationEnd і викликає reset(); :211 скидає hidden у false, а :216 перемикає body.bars-hidden. Отже, після переходу на іншу сторінку сховане меню повертається. Правило :152 про великий стрибок прокрутки цього скидання не скасовує.
- [codex] Тести → AC3 · телефон: «Запитів від прокрутки нема.» — src/app/pages/leads/leads-list/leads-list.component.ts:1563 створює IntersectionObserver; :1580 для переглянутого непроданого ліда без замовлення викликає leadViewportChange(). У цьому методі :1304 через секунду виконується bucketsService.save(). src/app/core/services/leads-view-buckets.service.ts:16 надсилає POST /leads_view_buckets/save. Отже, прокрутка стрічки авторизованого покупця спричиняє запити збереження переглядів.
- pre-mortem: це повернеться від QA, бо на /admin/closer-program на телефоні правило з c99668902 `:host-context(body.bars-hidden .pagination--sticky)` прив'яже панель «Contracts selected» до смуги, яка там не липне (футер static, closer-program-admin.component.scss:55-63). Коли меню сховане посеред списку, панель вибраних опиниться в кінці списку й зникне з екрана, хоча сьогодні вона видна на 12px від низу.
- pre-mortem: [codex] Це повернеться з QA, бо залишений без змін HideOnScrollService після вибору сторінки показує сховане меню всупереч обіцяній поведінці.
