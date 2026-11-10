# План — ISTL-7930
Смуга: S — 1 файл, одна CSS-декларація; повернення QA, нового екрана нема

## Розуміння
- Що змінюється для користувача: на вузькому екрані (картковий режим таблиці замовлень, ширина контейнера < 768 px) кнопка «Lead type» поруч із чіпом «Lead type: Exclusive» зараз синя з темно-сірими текстом та іконкою — нечитабельна. Після фікса текст і іконка-лійка на активній кнопці білі, як задумано в PR #988 (білий на #375dfb ≈ 5:1 контрасту).
- Чого не робимо: не чіпаємо десктопний тригер у заголовку колонки (`&__trigger--active` працює, токени існують), чіп, випадайку, логіку фільтра. Два інші місця з `--bg-white-0` (`make-an-offer-modal.component.scss:76`, `lead-best-call-time.component.scss:5`) мають fallback `#fff` і не зламані — лишаємо (людина 2026-11-06: «скоуп — лише цей колір»).
- Суперечності: нема. Невизначеності дослідження («який колір», «чи WCAG») закриває код: базова кнопка вже на синіх токенах, а в `--active` явно хотіли білий — токен просто названо неправильно.

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| — | нічого: зміна лише в SCSS, жодного запиту не додається і не змінюється | — | `lead-type-filter.component.html:1-12` — кнопка лише перемикає `mat-menu`; значення фільтра і запит `GET /api/orders/all?lead_status=…` з PR #987 не торкаємось |

## Кроки
### AC7 — активна кнопка «Lead type» (card mode) читабельна
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7930/src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.scss:62` — у `&__button--active` замінити `color: var(--bg-white-0);` на `color: var(--color-white);`.
  Причина: токена `--bg-white-0` ніде не оголошено (grep по `src/` дає лише 3 згадки, жодна не `:`-оголошення); `var()` без fallback робить `color` недійсним → `unset` → успадкований темно-сірий хоста. Токен `--color-white: #ffffff` є в `src/assets/css/_variables.scss:6`.
  Іконку окремо правити не треба: `src/assets/icons/icons.svg:371` — `filter-funnel` малюється `stroke="currentColor"`, тож бере `color` кнопки.
- Коміт поверх `feature/ISTL-7930-add-lead-type-filter-orders` (`work/ISTL-7930/git.md`: CONTINUE, гілка в dev, не в main).

## Тести
- AC7 ★ QA: TC — viewport ≤ 767 px на `/my-leads` (list view, колонка Lead type видима → `my-leads.component.html:74-79` рендерить `variant="button"`; `istl-table.component.ts:29,108` — card mode при ширині контейнера < 768), обрати Exclusive → у кнопки `[data-testid="lead-type-filter-mobile-trigger"]` computed `color` = `rgb(255, 255, 255)`, `background-color` = `rgb(55, 93, 251)`; іконка та текст білі на скріні. Unit-спеку не додаємо: jsdom не рахує CSS, існуючий `lead-type-filter.component.spec.ts:60-64` і далі покриває рендер варіанта.

## Рішення
- Беремо наявний токен `var(--color-white)`, а не хардкод `#fff` і не fallback `var(--bg-white-0, #fff)`: правило «без hex, що дублює токен», а новий токен `--bg-white-0` у `_variables.scss` заводити заради одного рядка не варто.
- Десктопний `&__trigger--active` (`:30-33`) лишаємо: там `--blue-lighter`/`--blue-base` існують (`_variables.scss:72-73`), дефекту нема.

## Measurement
measure: not needed — одна CSS-декларація без впливу на рендер-шлях чи запити (`.claude/rules/flow-measurement.md`).

## Open questions
- нема
