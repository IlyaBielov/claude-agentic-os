# План — ISTL-7930
Смуга: S — 2 файли, лише стилі й розмір іконки в уже змерженому компоненті; нового екрана нема

## Розуміння
- Що змінюється для користувача: у шапці колонки Lead type іконка фільтра більше не сидить у світло-синьому квадраті — це маленька сіра воронка в один рядок із заголовком, як стрілки сортування біля Date і Source. Коли фільтр увімкнено (вибрано Exclusive або Sale), воронка — як на мокапі: синя на світло-синій квадратній підкладці з маленькою синьою крапкою у верхньому правому куті (скриншот людини 05.11). Поки меню відкрите, а фільтр не вибрано, — сіра воронка на світло-синій підкладці, без крапки (другий скриншот людини). Чип «Lead type: <type>» переїжджає з окремого рядка над таблицею в рядок тулбара — праворуч, перед «Customize Columns» (скриншот людини 05.11, під час implement); колір чипа — як активна іконка: `var(--blue-lighter)` фон, `var(--blue-base)` текст і «×» (локально в my-leads, спільний `app-chip` не чіпаємо). Усе інше (меню, порожній стан, мобільна кнопка «Lead type») лишається як у r1.
- Чого не робимо: не чіпаємо меню `mat-menu`, чип `app-chip`, порожній стан «No leads match this filter.», мобільну кнопку (`variant="button"`), логіку запиту і BE. Не змінюємо підписи опцій.
- Суперечності: мокап Natalia Dirieieva (30.10, `attachments/INDEX.md` #1) показує воронку на синій підкладці; людина (05.11, `research.md` user-context + research gate) просить без підкладки, активний стан — синя іконка. Розв'язано на гейті плану (людина, 05.11): у спокої — сіра без підкладки (скриншот людини), активний стан — як на мокапі.

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| GET /api/orders/all (та /kanban, /count) | `lead_status=exclusive\|sale` — без змін у цьому раунді | фільтрує до пагінації, PR #978 у dev | FE: `src/app/core/services/orders.service.ts:233`; BE: коментар Vladimir Timonin 03.11 у `ticket.md:188–216`, код BE не перевіряв — контракт не рухається |

Цей раунд контракт не змінює: правка суто CSS/розмір іконки.

## Кроки
### AC7 (вигляд) — іконка фільтра як іконки сортування, активний стан — синя іконка
- `src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.scss` — `&__trigger`: прибрати `width/height: 24px`, `border-radius`, `background: var(--blue-lighter)`; лишити `display: inline-flex; align-items: center; padding: 0; border: none; background: none; cursor: pointer; color: inherit` (сірий `var(--text-sub-500)` приходить від `istl-table__header-cell`, `src/app/shared/ui/table/istl-table.component.scss:72`, так само як у `__sort-button` `:112–122`). `&--active`: як на мокапі — квадрат 20×20px, `border-radius: 6px`, `background: var(--blue-lighter)`, `color: var(--blue-base)`, плюс крапка-індикатор 6×6px `var(--blue-base)` у верхньому правому куті (`position: relative` на кнопці, елемент `__dot` у шаблоні лише при активному фільтрі); у спокої той самий розмір кнопки з прозорим фоном, щоб шапка не стрибала. `&--open` (меню відкрите; прапорець з `(menuOpened)`/`(menuClosed)` тригера): `background: var(--blue-lighter)`, колір іконки лишається сірим, якщо фільтр не активний. `:host gap: 6px` → `4px` — як `gap: 4px` у `__sort-button` (`:115`). `__button` (мобільна) не чіпати.
- `src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.html` — у гілці `header` додати `<span class="lead-type-filter__dot">` всередині тригера при активному фільтрі; іконка `[size]="14"` → `11` (людина 05.11: на 1px менше за 12) (розмір активної стрілки сортування, `istl-table.component.html:48–50`). Клас `lead-type-filter__trigger--active`, `aria-label`, `data-testid` лишаються — spec і QA-хуки не ламаються.

### Чип у тулбарі (додано людиною під час implement)
- `src/app/pages/my-leads/my-leads.component.html` — `app-chip` першим у `my-leads__toolbar-right`, обгортку `my-leads__active-filters` прибрати; `my-leads.component.scss` — прибрати `&__active-filters`. Колір чипа — як активна іконка (людина 05.11): клас `my-leads__lead-type-chip`, `::ng-deep .chip` → `var(--blue-lighter)` фон, `var(--blue-base)` текст і «×»; спільний `app-chip` не чіпаємо.

## Тести
- AC7 ★ QA: кейс на шапку колонки Lead type — у спокої воронка сіра, без підкладки, в рядок із «Lead type», тієї ж висоти що стрілки біля Date/Source; після вибору Exclusive — воронка синя на світло-синій підкладці з синьою крапкою в куті, чип над таблицею є. Unit: наявний `lead-type-filter.component.spec.ts:42–58` і далі доводить перемикання класу `--active`; CSS у jsdom не перевіряється, тому екран — доказ.

## Рішення
- Еталон — `istl-table__sort-button` / `__sort-icon`: той самий підхід (кнопка без фону/рамки, `color: inherit`, gap 4px). Розмір 11px (людина 05.11 попросила на 1px менше за 12px, які спершу брали, бо іконка сортування в активному стані 12px, у спокої 10px — воронка на 10px стає нечитабельною.
- Сигнал активного стану — колір іконки + чип «Lead type: <type>» над таблицею (текстовий дублер за `code-accessibility.md`), тому окремого `aria-pressed` не додаємо.
- Spec не змінюємо: він перевіряє клас, не стилі.

## Measurement
measure: not needed — зміна лише в SCSS і розмірі іконки, без впливу на запити чи рендер списку.

## Open questions
- Немає: вигляд активного стану вирішено на гейті плану.
