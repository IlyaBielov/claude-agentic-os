## Plan: ISTL-7858 · r2 — прибрати тултіп і іконку «?» біля Priority на кроці 03 Price & Budget

### Scope
- Files to modify:
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.html` (:15 — елемент `<i class="far fa-question-circle priority__info" [tooltip]="tooltipText">`)
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts` (:2 імпорт `TooltipDirective`, :14 `imports: [TooltipDirective]`, :22-23 `tooltipText`)
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.scss` (:13-17 `&__info`)
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.spec.ts` (:79-90 блок «Тултіп пріоритету без поради підняти ціну» → новий регресійний сценарій)
  - e2e-репо (ворктрі `e2e-tests/.worktrees/ISTL-7858`, створюється цього раунду — гілки r1 не існує, див. Risks): `pages/auto-match/auto-match.page.ts`, `tests/ISTL/UI/Auto-Match/ISTL-7858.pending.spec.ts`, `scripts/test-id-registry.json`, `Documentation/subsystems/ui-auto-match.md`
- Files to read for context: `steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:41-43` (єдине місце рендеру `app-auto-match-subscription-priority`), `src/app/shared/ui/tooltip/tooltip.directive.ts:23-32` (`(pointerenter)` слухається на ВЛАСНОМУ хості директиви — на `<i>`, не на батьківському `div`; тому наведення на `role="status"` тултіпа не створює навіть на поточному коді) і `:241-269` (тултіп = `role="tooltip"` у `document.body` + `aria-describedby` на хості), `.claude/specs/automatch-setup-wizard/spec.md:275-296`, `.claude/history/ISTL-7858/retro-2.md`, `.claude/history/ISTL-7858/r1/scenarios.md:80-107` (чотири e2e-рядки r1, з яких відновлюються тести)
- Acceptance criteria:
  - AC1 «$100 у заблокованому полі, без (min. $…), з підказкою» → already true: QA 2026-10-28 «AC 1–4 на dev проходят» (ticket.md:131); r1 verify PASS `UI-AUTOMATCH-READ-01` (`r1/verify.md:31`); зелені unit `price-budget.component.spec.ts:120-175`
  - AC2 «Пріоритет біля заблокованого поля як у звичайного» → this round: QA FAIL TC-2.3 подано саме під AC-2 (ticket.md:129-143, скрін 34326) — іконка «?» і тултіп лишились; формула пріоритету не змінюється, ★ `UI-AUTOMATCH-READ-02` пишеться заново з двома новими expect, а прибирання — рядки `AC2 · own — retro-2`
  - AC3 «Бюджет, Continue, запуск, ліди за показаною ціною» → already true: QA (ticket.md:131); r1 verify PASS `UI-AUTOMATCH-FLOW-02` (`r1/verify.md:12`)
  - AC4 «Після зняття кастомної ціни поле знову редаговане з мінімумом» → already true: QA (ticket.md:131); r1 verify PASS `UI-AUTOMATCH-UPDATE-06` (`r1/verify.md:13`)
- Out of scope: формула пріоритету (`priority.component.ts:39-54`) і її пороги; весь крок Price & Budget поза дочірнім блоком Priority (підписи, хелпер-тексти, замок — AC1/3/4 працюють на dev); «?» у `auto-match-subscription-billing-info.component.html:71` (інший тултіп, не Priority); сама `TooltipDirective` та інші її споживачі; міграція `fa-` → `app-icon`, яка живе на dev (ISTL-7708, коміт 7f3359dc0 — зачіпає лише html і ts цього компонента); `PRICE_BUDGET_LOGIC.md` (тултіп у ньому не згадано — grep порожній); BE (нічого не змінюється, BE-контракт у вхідних фактах).

### Steps
#### AC2 — Пріоритет біля заблокованого поля як у звичайного
1. Переписати застарілий блок спека — `…auto-match-subscription-priority.component.spec.ts:79-90` («Тултіп пріоритету без поради підняти ціну» асертить `tooltipText`, якого більше не буде) → `describe('Scenario: Блок пріоритету без іконки «?» і тултіпа')` з трьома `it`, через існуючі `buildStore()` / `renderPriority()` (:18-38):
   - `it` 1 — стор `hasCustomPrice: true, minLeadPrice: 150`, `price` 100; `it` 2 — стор `hasCustomPrice: false, minLeadPrice: 50`, `price` 155. Асерти чорною скринькою: `screen.getByRole('status')` є; у `container` немає `.priority__info`, жодного `i` / `app-icon` і жодного `[aria-describedby]` — **це головний асерт, саме він червоний на поточному коді**. Друга нога — захист від тултіпа будь-якою іншою дорогою: `userEvent.hover` по черзі на КОЖНОМУ нащадку блоку (`container.querySelectorAll('[role="status"], [role="status"] *')`), а не лише на `role="status"` — директива слухає `pointerenter` на власному хості `<i>` (`tooltip.directive.ts:26`), і наведення на батька його не викликає; після паузи > 1 мс (`showDelay` 1 мс, `:46`) у `document` немає `[role="tooltip"]` і тексту «Your priority level depends». Так hover-нога теж червона на поточному коді (наведення на `<i>` створює тултіп), а на дереві dev з `<app-icon … [tooltip]>` — так само.
   - `it` 3 — стор без порогів (`lowPriorityPrice`/`highPriorityPrice` = 0 або undefined): гілка `@if (lowPrice() && highPrice())` (`component.html:1`) не рендерить нічого — у `container` немає `[role="status"]`, іконки й тултіпа. Це позитивний контроль гілки, зелений уже на поточному коді (іконка жила всередині `@if`); червоний доказ блоку дають `it` 1–2 — spec-author позначає це в `specs.red.md`.
   — Red-стадія, spec-author (застарілий існуючий спек названо тут явно, L-052).
2. Видалити елемент — `…priority.component.html:15` — `<i class="far fa-question-circle priority__info" [tooltip]="tooltipText"></i>`; решта шаблону (`@if` на :1, `role="status"`, `aria-label`, `priority__label`, `priority__boxes`, `priority__value`) не торкається.
3. Прибрати мертвий код — `…priority.component.ts:2,14,22-23` — імпорт `TooltipDirective` і запис у `imports` (інакше NG8113 «не використано в шаблоні», `angular-conventions.md`), поле `tooltipText` (єдиний читач — видалений елемент; grep по `src` дає лише цей компонент і його спек). При розв'язанні мерж-конфлікту з dev у цьому ж файлі прибрати і `IconComponent` (`import { IconComponent } from '@ui/icon/icon.component'` та запис у `imports: [IconComponent, TooltipDirective]` на `origin/dev`) — інакше на змерженому дереві лишиться невикористаний імпорт і той самий NG8113 (див. Risks).
4. Прибрати мертвий BEM-елемент — `…priority.component.scss:13-17` — `&__info`. Висоту рядка задає `&__value` (`font-size: 16px; line-height: 1.5` = 24px, :45-49), ширину блоку — `.priority { width: 91px }` (:5-6): обидва лишаються, тож блок Priority стоїть на одній лінії з полем так само, як на мокапі 34242 (`component-patterns.md` § UI state parity — сусідній стан того ж слота без зміни висоти). SCSS на dev не розходиться (diff `a2bbf1074..origin/dev` по папці — лише html і ts), конфлікту тут не буде.
#### e2e
5. e2e-тестів цей раунд не пише (standing decision: на малих фікс-раундах — без e2e, ISTL-7691): READ-02 і READ-03 зі spec map Verify проводить у браузері руками (наведення на КОЖЕН нащадок блоку Priority, не лише на `status`), обидва — `e2e-todo` для `/dev-close`. e2e-ворктрі не створюється.

### Decisions
- AC2 → `this round`, а не «усі already true + голий `own`» — chose AC2 over bare own: QA подав FAIL як AC-2/TC-2.3 і перевірятиме знову саме AC2; до того ж `implement-flow.js:365-382` дає імплементера голим `own`-пунктам лише з fix-list, а раунд без жодного критерію `this round` написав би червоний спек, який нікому зеленити. Тег ретро збережено: рядок іде як `AC2 · own — retro-2`. · B: Red пише спек, Green нікого не запускає, Check червоний.
- Регресійний спек асертить DOM і результат наведення, а не `tooltipText` — chose DOM over property: поле зникає (інакше TS-помилка компіляції), і асерт має лишатись правдивим на дереві dev, де іконка вже `<app-icon name="circle-question-mark" … [tooltip]>` (ISTL-7708, 7f3359dc0; `r1/round.md:35`) — селектори `.priority__info`, `i, app-icon`, `[aria-describedby]`, `[role="tooltip"]` не залежать від реалізації іконки. · B: спек, що ламається на мерж-коміті.
- Hover-нога — другорядний захист, головний асерт — кількість іконок; наведення йде на кожного нащадка блоку, не на `role="status"` — chose per-descendant hover over a single hover: `pointerenter` не спливає від батька до дитини (`tooltip.directive.ts:26`), один hover на блок був би зелений і до, і після зміни — доводив би нічого. · B: хибно-зелена нога в unit і в e2e.
- Браузерний доказ: READ-02 з двома новими expect і новий READ-03 для звичайного користувача — chose e2e over «лише unit»: повернення було саме браузерним недоглядом (скрін 34326), а скрін Natalia 34260 — звичайний користувач (min. $155), тож обидва глядачі отримують тривалий тест; той самий Page Object. · B: звичайний користувач лишається на ручному наведенні.
- Видалити `tooltipText`, імпорт директиви і `&__info`, а не залишити — chose removal over leftovers: NG8113 на невикористаному імпорті блокує тач-файл, мертвий текст запрошує «повернути як було». · B: порушення `angular-conventions.md` і зайвий рядок у ревʼю.
- Живий спек: MODIFIED `Priority next to the locked price` (пороги лишаються, зникає лише речення про тултіп і його сценарій через `_Was:_`), не REMOVED — chose MODIFIED over REMOVED: requirement описує й формулу, яка жива. · B: spec-sync видалив би й пороги.
- `UI-AUTOMATCH-FLOW-01` у `### e2e to check` як must-not-break — chose include over skip: його Page Object тримає `priceBudgetLocator`, усередині якого наш блок; тест нічого з блоку не читає, але це єдиний чужий спек на кроці, один прогін. · B: регрес на кроці побачили б лише в CI на stage.
- Усі e2e-id r1 трактуються як `new` — chose new over existing: у `e2e-tests` немає ні гілки, ні рефа, ні ворктрі `*7858*` (`packed-refs`, `refs`, `.worktrees` — порожньо; ship gate r1 «e2e — Не пушити», `r1/state.md:40`), тести r1 існують лише як рядки `r1/scenarios.md`. · B: Review чекав би на тест, якого ніде немає (`e2e-wait` без кінця).
- Dev DB не опитувався — зміна лише в шаблоні/стилях (`dev-db.md`: пропускати для copy/layout).

### Risks
- Конфлікт при мержі в dev на `…priority.component.html:15` і `…priority.component.ts`: гілка r1 тримає `<i class="far fa-question-circle">`, dev після ISTL-7708 (коміт 7f3359dc0) — `<app-icon name="circle-question-mark" … [tooltip]>` з `import { IconComponent } from '@ui/icon/icon.component'` і `imports: [IconComponent, TooltipDirective]` у ts → розвʼязується в мерж-коміті `merge-to-dev.sh`: елемент видаляється з обох боків, а в ts прибираються ОБИДВА імпорти — `TooltipDirective` і `IconComponent` (крок 3), інакше NG8113 на змерженому дереві (`angular-conventions.md:20`); SCSS між гілками не розходиться, конфлікту там немає. Регресійний спек не залежить від виду іконки, тож suite на змерженому дереві доводить результат. Інші гарячі файли dev (`auto-match-subscription-input`, `store.ts`, `save-button`, `src/assets/icons/*.svg`, `styles.scss`, `index.html`) цей раунд не чіпає.
- (не цей раунд) Тести r1 відновлювались би з рядків `r1/scenarios.md`, не з коду: e2e-гілки r1 ніде немає (факт, не припущення — див. Decisions), тож e2e-author пише з описів і `r1/verify.md`. `FLOW-02` містить запуск програми з карткою (`fillCardAndLaunch`) — платіжні e2e на dev історично нестабільні; якщо він червоний з причини поза нашим diff, це `STALE`/середовище, не регрес блоку Priority. Обсяг відновлення — Open question 1.
- Після implement — перезапустити serve перед verify (застарілий бандл після видалення елемента; serve-trap у памʼяті).
- `ship-preflight` сканує `fa-icon` лише в доданих рядках — diff цей рядок видаляє, хіта не буде.

### Measurement
measure: n/a — видалення одного елемента в lazy-кроці майстра; бандл, vitals і мережу не рухає

### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7858/scenarios.md

### Open questions (block implementation until answered)
- немає (обсяг e2e вирішено: `note: plan settled` — пам'ять «e2e skipped on small fix rounds», ISTL-7691)

## Brief

- **Orientation:** `work/ISTL-7858/research.md` — `digest` (затверджене на Research) · `user-context` (постійні рішення + регресійний сценарій retro-2).
- **Binding rules:** `rules/angular-conventions.md` · `rules/component-patterns.md` · `rules/accessibility.md` · `rules/naming-structure.md` · `rules/typescript.md` · `rules/async-signals.md` · `rules/forms-data.md` · `rules/scss-bem.md` · `rules/figma.md` · `rules/domain-knowledge.md` (`*subscription*`) · `rules/tdd-bdd.md` · `rules/verify-design.md`

### Index
The `uses` and `component` rows and the `route` row are confirmed against the worktree with `git grep`. Priority and price-budget are both rendered by their parents (see `uses` rows). Lines marked "worktree" are confirmed in `.worktrees/ISTL-7858`, not just the index.

Priority component and tooltip:
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts:19 — AutoMatchSubscriptionPriorityComponent (imports TooltipDirective at :2)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts:22 — tooltipText, two-sentence string still including "Raise your lead price…" in the source (the ticket says it should go)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts:45 — priority calc: price < minPrice && !hasCustomPrice (custom-price bypass)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.html:15 — `<i class="far fa-question-circle priority__info" [tooltip]="tooltipText">`, the "?" icon QA flagged (to remove with tooltip)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.html:7 — "Priority" label
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.scss:54 — .priority__box / priority__boxes styles (:54–67)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.spec.ts:81 — "should read the two-sentence tooltip" test, asserts tooltipText and not 'Raise your lead price' (:84–87); the ticket asks to replace this with a no-tooltip check
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.spec.ts:58,69 — renderPriority fixtures with hasCustomPrice true/false

Price & Budget step (locked field, labels, helper text):
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.ts:40 — AutoMatchSubscriptionPriceBudgetComponent (selector app-auto-match-subscription-price-budget)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.ts:47 — imports AutoMatchSubscriptionPriorityComponent
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.ts:68 — `isLeadPriceLocked = this.store.hasCustomPrice`
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.ts:104,240,249 — lock guards on the price control (validity, save path, null return)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:7–11 — locked branch: title "Lead price" vs "Lead price (min. ${{ store.minLeadPrice() }})" at :11
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:16 — `@if (isLeadPriceLocked())` custom-rate helper text branch
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:23 — regular "Higher price = higher priority…" helper text (to be replaced in locked state)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:34 — `[locked]="isLeadPriceLocked()"` passed to the price input
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:48 — "Monthly budget (min. …)" (stays editable)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.spec.ts:154–175 — locked label / "Lead price (min. $150)" assertions
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.spec.ts:520 — asserts "Higher price = higher priority" is shown (regular copy)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/PRICE_BUDGET_LOGIC.md:83 — doc: custom price shown as is, disabled, lock icon, custom-rate hint

Store / feature (custom price source):
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/features/with-pricing.feature.ts:50 — lockedLeadPrice computed (custom price from subscription)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/features/with-pricing.feature.ts:56 — hasCustomPrice = lockedLeadPrice() !== null
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/features/with-pricing.feature.ts:64 — minLeadPrice computed (source of "min. $…")
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/features/with-pricing.feature.ts:91 — lockedPrice used in a store method
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/features/with-pricing.feature.spec.ts:68–135 — hasCustomPrice / lockedLeadPrice cases (true at 150, 123.23, 100; null when removed)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:204,218,779 — userLeadPrice from final_lead_price on load
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:262–309 — finalLeadPrice computed via price API (drives Setup Summary price)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/auto-match-data-layer.service.ts:33 — leadPriceChanged analytics payload

Summary (Setup Summary Lead price):
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-lead-price/auto-match-subscription-lead-price.component.ts:5 — AutoMatchSubscriptionLeadPriceComponent (selector app-auto-match-subscription-lead-price), label "Lead price" at :9
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary-price-budget/auto-match-subscription-summary-price-budget.component.ts:7,17 — AutoMatchSubscriptionSummaryPriceBudgetComponent (empty class, renders the lead-price stat)
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary.component.ts:10,17 — imports and renders the summary price-budget component
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-summary-preview/auto-match-subscription-summary-preview.component.ts — imports and renders the lead-price component (uses row)

Parents, route and wiring:
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/auto-match-subscription.component.ts:47,56 — AutoMatchSubscriptionComponent imports and renders the price-budget step
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/core/components/main/main.routes.ts:392 — `/auto-match/:id` → AutoMatchSubscriptionComponent (lazy loader)

Other (not in the ticket's touched surface, but adjacent):
/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858/src/app/pages/auto-match-subscription/components/auto-match-subscription-billing-info/auto-match-subscription-billing-info.component.html:71 — `circle-question-mark` icon, a different "?" (not the Priority tooltip)

Notes: the index describes origin/main, and PR #951 is already merged there, so the locked-field behaviour exists. The tooltip removal is the remaining gap. `claude-db.sh uses` returned no rows for `AutoMatchSubscriptionStore`, so the store was located by grep only.

### Тести поруч
#### unit
**Priority component** (`.../auto-match-subscription-priority/auto-match-subscription-priority.component.ts`)

Spec: `.../auto-match-subscription-priority/auto-match-subscription-priority.component.spec.ts`
- :40 `describe AutoMatchSubscriptionPriorityComponent`
- :43 `it` thresholds: given no custom price, price 100/200 → low, 201/302 → medium, 303 → high (`aria-label` on role=status)
- :57 `it should show none`: given `minLeadPrice` 150, `hasCustomPrice` false, price 100 → "Priority level: none"
- :67 `it should show low, never none`: given locked custom price 75 below minimum 150 → low, and still low at 100
- :81 `it should read the two-sentence tooltip without the raise-your-price advice`: asserts `fixture.componentInstance.tooltipText` equals the two-sentence string and does not contain "Raise your lead price". This is the test the ticket asks to replace with a no-tooltip check.
- Fakes: `FakePriorityStore` typed subset (:4-9), `buildStore()` (:11-19), `renderPriority()` (:21-31) provides `AutoMatchSubscriptionStore` via `useValue`, drives `price` input through `rerender`. No `Mocked<T>`, no shared fixtures.
- Living specs citing it: `.claude/specs/automatch-setup-wizard/spec.md:296`

**Price & Budget step** (`.../steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.ts`)

Spec: `.../steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.spec.ts`
- :28 `REGULAR_HINT` "Higher price = higher priority…"; :26 `LOCKED_HINT`
- :113 `describe AutoMatchSubscriptionPriceBudgetComponent`
- :120 locked 100 vs base 150 → disabled input, lock icon, price not pulled to 150
- :133 lock drawn as sprite icon, no `.fa-lock`
- :154 locked program → title "Lead price", custom-rate hint, no regular copy (:160 asserts `Higher price =` absent)
- :168 unlocked 175 → title "Lead price (min. $150)", regular hint
- :179 typing 120 key by key → minimum error, no autosave
- :197 locked 75 below minimum → Continue passes, no minimum error
- :220 custom price equal to base 150 → locked, plain title
- :235 locked 100000 → no maximum error, advances
- :253 custom 123.23 → shown unrounded, no whole-number error
- :273 custom 0 / null / use_custom_price off → editable
- :286 PATCH returns final_lead_price 175 for locked program → stays 100, low priority
- :309 locked custom 100, final 175 → priority fed 100, not 175
- :322 Continue on locked program → step error cleared, next step once
- :344 budget retyped and debounced → one autosave, no `price` key sent, leads per month updated
- :379 weekend toggle on locked program → saved, price stays 100
- :405–:446 budget vs price/minimum: 120 passes, 100 passes, 90 blocked (exceeds), 99 blocked (min budget)
- :456 locked 2000 vs budget 1500 → exceeds-budget error
- :473 admin changes custom price to 120 → locked 120, priority low then medium
- :501 custom price removed → editable 175, minimum enforced, regular hint shown at :520
- Fakes: `buildSubscription()` (:33), `renderStep()` (:55-96) with `service` object of `vi.fn`s for `getById/update/getPriceByValue/setHasConfiguredAutomatchProgram`, `settings.getSettingsCacheValue` vi.fn, `analytics = { leadPriceChanged: vi.fn() }` provided as `AutoMatchDataLayerService`, real `AutoMatchSubscriptionStore`. Settings: `fpm_priority_low` 120, `fpm_priority_high` 160 (:58-59). Imports `SubscriptionsService`, `SettingsService` from `@core/services/...`.
- Living specs citing it: `.claude/specs/automatch-setup-wizard/spec.md:273`, `:325`, `:339`

**Pricing feature** (`.../features/with-pricing.feature.ts`)

Spec: `.../features/with-pricing.feature.spec.ts`
- :60 `describe withPricing — custom price`
- :63 custom price equals base 150 → locked at that value
- :76 fractional custom price → unrounded
- :89 / :98 / :109 custom 0, null, or `use_custom_price` off → not locked
- :120 custom 100, budget 1500, calculated 175 → custom price shown, leads = trunc(budget / custom)
- :140 `use_custom_price` off → calculated price, not locked
- Fakes: `setup()` (:33-58) with `service` of `vi.fn`s (`getById` returns subscription, `update`, `getPriceByValue` → 175), `settings.getSettingsCacheValue` → undefined, real store via `TestBed`.
- Living specs citing it: `.claude/specs/automatch-setup-wizard/spec.md:273`, `:325`

**Store** (`.../auto-match-subscription.store.ts`, no `uses` rows; located by grep)

Spec: `.../auto-match-subscription.store.spec.ts`
- :64 `activateSubscription` describe (:75 isLaunching true in flight, :97 cleared on success, :113 cleared on failure, :129 second launch ignored)
- :144 `updateSubscription failure surfaces as the step error`: :163 backend message shown, :179 generic fallback, :191 success stores response
- :205 `a later save clears the stale save error` (:217, :233)
- Fakes: `buildSubscription()` (:23), `buildSubscriptionsServiceFake()` (:36-44, a `Subject` `update$` plus `vi.fn`s), `setup()` (:46-62) real store with `SubscriptionsService` as `useValue`. Sibling method for the price work: `updateSubscription` at :144-203.
- Living specs citing it: `.claude/specs/automatch-setup-wizard/spec.md:118`, `:127`, `:149`, `:201`; `.claude/specs/automatch-signup/spec.md:350`, `:365`

**Data layer** (`.../auto-match-data-layer.service.ts`)
- Spec: none in worktree. Consumed as a fake in the price-budget spec at :71 and :82, and in the parent spec at `auto-match-subscription.component.spec.ts:315`.

**Lead-price component** (`.../components/auto-match-subscription-lead-price/auto-match-subscription-lead-price.component.ts`)
- Spec: none.

**Summary price-budget and summary components** (`.../components/auto-match-subscription-summary/...`)
- Spec: none in the worktree.

**Summary preview component** (`.../components/auto-match-subscription-summary-preview/...`)
- Spec: none.

**Parent component** (`src/app/pages/auto-match-subscription/auto-match-subscription.component.ts`)

Spec: `src/app/pages/auto-match-subscription/auto-match-subscription.component.spec.ts`
- :379 `launch exit view selection` describes (:383, :393, :404, :412, :426, :448, :471, :500, :533). None pins the price step or priority copy.
- Fakes: `RouterFake extends Mocked<Pick<Router,'navigate'>>` (:227), `subscriptionsService: Mocked<…>` (:236, :255), `analytics: Mocked<…>` (:239, :262), providers (:307-341) with `{}` placeholders for unused services.
- Living specs citing it: `.claude/specs/automatch-setup-wizard/spec.md:41`, `:76`, `:88`

**Route** (`src/app/core/components/main/main.routes.ts`, `/auto-match/:id`)
- Spec: `src/app/core/components/main/main.routes.spec.ts`. Its describes at :52-73 cover only the lead-hub `leads_create` route. No `/auto-match` case found.
- Living specs citing it: `.claude/specs/dependency-hygiene/spec.md:219`, `.claude/specs/header-saved-lists/spec.md:88`, `.claude/specs/lead-hub-filters/spec.md:145` (all for other routes)

**PRICE_BUDGET_LOGIC.md** (doc, no spec)

Notes:
- The ticket's fixture lines differ slightly from the worktree. The `it` blocks are at :57 and :67, not :58 and :69.
- The scout hook refused piped `sed` calls. I read those files with the Read tool instead.

#### e2e (лише для ручного проходу Verify — тести цього раунду не пишуться)
## E2E coverage for ISTL-7858 (Priority tooltip removal, locked lead price)

**Verified:** no test reaches the Priority component, its "?" tooltip, or the Setup Summary lead-price stat. One UI smoke spec walks through the price-budget step, but asserts none of its labels or helper copy.

### Selector and route coverage

| Selector / route / label | Page Object (path:line) | UI spec | What the browser flow does today |
|---|---|---|---|
| `app-auto-match-subscription-price-budget` | `pages/auto-match/auto-match.page.ts:35` (`priceBudgetLocator`), `:85`, `:88-91` (`continueFromPriceBudget`, clicks Continue) | `tests/ISTL/UI/Auto-Match/auto-match-smoke.spec.ts:36` | UI-AUTOMATCH-FLOW-01: lands on the step, clicks Continue, reaches payment. No assertion on the lead-price field, its lock, or its helper text. |
| `app-auto-match-subscription` (wizard root) | `pages/auto-match/auto-match.page.ts:30` (`wizardLocator`) | `auto-match-smoke.spec.ts:31-37` | Wizard opens from the landing, runs to launch, and asserts the active program is visible (`:39-42`). |
| `app-auto-match-subscription-priority` | no test reaches it | none | no test reaches it |
| "?" icon `.priority__info` / tooltip text | no test reaches it | none | no test reaches it |
| Label "Lead price" / "Lead price (min. $…)" | no test reaches it | none | no test reaches it |
| Helper "Higher price = higher priority…" | no test reaches it | none | no test reaches it |
| Monthly budget ("Monthly budget (min. …)") | no test reaches it | none | no test reaches it |
| `app-auto-match-subscription-lead-price` / summary price-budget | no test reaches it | none | no test reaches it |
| Route `/auto-match/:id` | the page object opens `/auto-match` (list) instead: `pages/auto-match/auto-match.page.ts:50` | `auto-match-smoke.spec.ts:31` | The wizard is reached via the landing / "Create New AutoMatch" (`auto-match.page.ts:55-67`), never by the `:id` route. |
| `data-testid` values in these components | none in `pages/auto-match/**` | none | Page Object uses role and text locators only, no `getByTestId`. |

Other UI specs that reach these components: none. The only other AutoMatch-related spec found is the API `post-leads.spec.ts:25-28`, which only seeds a lead that AutoMatch must not buy.

### Test-id vocabulary

- `scripts/test-id-registry.json:30` — domain `AUTOMATCH` (the only domain that fits this area; no `PRICE` or `PRIORITY` domain exists).
- `scripts/test-id-registry.json:33-40` — groups; `FLOW` is used by the existing `UI-AUTOMATCH-FLOW-01` (`scripts/test-id-registry.json:1907`). Confirm the group list beyond line 40 before adding a new group.
- Grammar: `scripts/test-id-registry.json:3` — `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.
- Existing id for this area: `UI-AUTOMATCH-FLOW-01` (`scripts/test-id-registry.json:1907`). A new locked-price or no-tooltip test would be a new `UI-AUTOMATCH-<GROUP>-NN` id.

### API client methods to arrange AutoMatch data

- `utils/clients/http/ispeedtolead/routes/api/subscriptions/subscriptions.ts:158-170` — `createSubscription` (`POST /api/subscriptions`), body type `CreateSubscriptionBody` at `routes/api/subscriptions/requests.ts:43-70`.
- `subscriptions.ts:174-185` — `updateSubscription` (`PATCH /api/subscriptions/:id`), body type `UpdateSubscriptionBody` at `requests.ts:76-106`.
- `subscriptions.ts:251-260` — `setSubscriptionPrice` (`POST /api/subscriptions/price`), body type `CreateSubscriptionPriceBody` at `routes/api/subscriptions/requests.ts:208-249`, request wrapper at `:255-258`.
- `subscriptions.ts:113-120` — `getAllSubscriptions`; `:144-153` — `getMySubscriptions` (reads for assertions).
- `subscriptions.ts:207-216` — `sellLeadFpm` (admin trigger, not a setup path).

Fields the body types lack for the ticket's entities:
- `CreateSubscriptionBody` (`requests.ts:43-70`) has no `final_lead_price` or `use_custom_price`/`custom_price`; `UpdateSubscriptionBody` has `final_lead_price` (`:102`) but no `use_custom_price`/`custom_price`.
- `CreateSubscriptionPriceBody` (`requests.ts:208-249`) has `use_custom_price` and `custom_price` (`:242-243`) but no `priority` field, and no min-lead-price field.
- `priority` exists only on `CreateSubscriptionBody` (`:69`) and `UpdateSubscriptionBody` (`:98`), not on the price body.

### Limits

- No Page Object or spec in the e2e repo covers the Priority component, the tooltip, or the summary lead-price stat. Any new coverage for ISTL-7858 starts from zero.
- `e2e-repo.md` says new tests arrive with new tickets; the existing AUTOMATCH smoke is the only UI spec in this area.
