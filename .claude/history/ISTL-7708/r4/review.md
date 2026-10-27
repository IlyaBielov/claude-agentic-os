## round 1 · 2026-10-26T12:24:07+02:00 · tree 4fdae25bf1ab57b7b0a70a4b6980ae57dacd776f · panel (base HEAD 7db69762b = round-3 tip)

blocking 5 (confirmed by refuter, 0 refuted) · total 14 · clean: rxjs-signals, security, spec-tamper · coverage gap: coderabbit — SKIP: 423 reviewable files would take 4 CodeRabbit reviews (> 3) — not reviewed

- 🔴 [correctness] `src/app/pages/company/company-users/company-users.component.html:3` — У кнопці mat-stroked-button іконка стає над текстом «Invite team member», а не поруч із ним
  - failing-input `company-users.component.html:3`: Відкрити сторінку Company → Users: на кнопці Invite team member іконка circle-plus стоїть окремим рядком над підписом
  - fix: Позначити іконку `matButtonIcon` (тоді Material проєктує її поза label, у слот для іконки) або в компоненті задати `::ng-deep .mdc-button__label { display:inline-flex; align-items:center; gap:5px }`, як у leads-empty-state; клас `icon-label` з кнопки прибрати
- 🔴 [correctness] `src/app/pages/leads/lead-edit/lead-edit.component.html:752` — У кнопці Resurrect (mat-stroked-button) іконка recycle стає над текстом
  - failing-input `lead-edit.component.html:752`: Відкрити lead-edit для ліда з правом leads_update: кнопка Resurrect показує іконку рядком вище за слово Resurrect
  - fix: Додати `matButtonIcon` на `<app-icon>` або стилізувати `.mdc-button__label` як inline-flex у цьому компоненті
- 🔴 [correctness] `src/app/modules/properties/components/property-item/property-item-components/property-item-dates/property-item-dates.component.html:5` — У бейджах дат/переглядів картки об’єкта іконка стоїть окремим рядком над текстом (views, Created date, Publish date)
  - failing-input `property-item-dates.component.html:5`: Увійти адміном і відкрити список об’єктів: бейдж «N views» і бейджі дат стають двоповерховими (іконка над текстом)
  - fix: Додати `icon-label` до трьох `<p class="property-item-dates-item">` (рядки 4, 25, 34) або задати `.property-item-dates-item { display:flex; align-items:center; gap:5px }`
- 🔴 [correctness] `src/app/pages/company/company-users/company-users.component.html:32` — Іконка-підказка ролей (circle-question-mark-filled) у заголовку колонки Role переноситься на окремий рядок
  - failing-input `company-users.component.html:32`: Відкрити Company → Users з хоча б одним юзером: в заголовку Role іконка «?» стоїть під текстом
  - fix: Додати іконці клас `inline-block` (так зроблено в lead-edit.component.html для такої ж іконки) або обгорнути th-вміст у `.icon-label`
- 🔴 [correctness] `src/app/pages/subscription2/subscription2-edit/subscription2-edit-params/subscription2-param/subscription2-param.component.html:29` — Іконка «?» після тексту «Exclude for $X to your lead price» / «Excluded» падає на новий рядок
  - failing-input `subscription2-param.component.html:29`: Відкрити редагування AutoMatch-підписки з параметром, що має paramIncrease: іконка «?» опиняється під текстом ціни
  - fix: Додати `icon-label` до `<span class="param-value">` або клас `inline-block` до `<app-icon>`
- ⚪ [correctness] `src/app/modules/properties/components/buyers-modal/buyer-import/buyer-import.component.html:54` — Довга назва CSV-файлу більше не обрізається з «…»: `.icon-label` (inline-flex) ламає text-overflow: ellipsis
  - failing-input `buyer-import.component.html:54`: У модалці імпорту покупців вибрати файл з назвою на кшталт `very-long-buyers-export-2026-10-26-final-final-v3.csv`: текст обрізаний на краю без «…»
  - fix: Загорнути `{{ selectedFile.name }}` у `<span>` з `overflow:hidden; text-overflow:ellipsis; white-space:nowrap; min-width:0`, або прибрати `icon-label` і показувати іконку через `inline-block`
- ⚪ [a11y] `src/app/shared/components/social/social.component.html:4` — Посилання на соцмережі (YouTube/Instagram/Facebook/LinkedIn) — icon-only `<a>` без accessible name.
  - failing-input `social.component.html:4`: Screen reader на футері: чотири посилання озвучуються як "link" без назви.
  - fix: Додати до `socials` поле `label` ('YouTube', 'Instagram', 'Facebook', 'LinkedIn') і `[attr.aria-label]="soc.label"` на `<a>`. Для `target="_blank"` можна додати `rel="noopener"`.
- ⚪ [rules-conformance] `src/app/modules/properties/pages/buyers/buyers.component.scss:301` — Літерал #828d9e дублює наявний токен var(--color-grey-new)
  - fix: color: var(--color-grey-new);
- ⚪ [rules-conformance] `src/app/modules/properties/pages/buyers/buyers.component.scss:363` — #fff замість var(--color-white) (також hot-jar-mode:288, property-inquiries:274, learning:2 і 43)
  - fix: Замінити #fff/#FFF на var(--color-white) у buyers.component.scss:363, hot-jar-mode.component.scss:288, property-inquiries.component.scss:274, learning.component.scss:2 і 43.
- ⚪ [rules-conformance] `src/app/pages/learning/learning.component.scss:1` — Крок міграції іконок змішаний з повним переформатуванням SCSS-файлів (відступи 4→2, лапки, нулі, видалені порожні рядки)
  - fix: Винести чисто форматувальні зміни в окремий коміт або відкотити їх для файлів, де міняється лише кілька рядків.
- ⚪ [spec-quality] `src/app/shared/components/leads-filters/leads-filters.component.spec.ts:289` — Перевірка «muted» для #bell-off занадто слабка: className не дорівнює порожньому рядку
  - fix: Перевіряти точний клас: `expect(iconsB[0].closest('span')).toHaveClass('saved-filters-item__bell--off')`. Рядки шукати за стабільним data-testid або за точним текстом назви фільтра.
- ⚪ [spec-quality] `src/app/pages/leads/lead-edit/certificate-record/certificate-record.component.spec.ts:8` — Підроблений ILead через небезпечний каст `lead as ILead`
  - fix: Тип параметра: `Pick<ILead, 'activeprospect_certificate_url'>`, а input передавати через типізований хелпер без `as ILead`. Або використати наявну фабрику лідів, якщо вона є.
- ⚪ [spec-delta] `scenarios.md:142` — Рядок spec map посилається на сценарій «The merged tree is green» у вимозі «Legacy svg-icons component is removed», якого немає ні в delta, ні в живій специфікації.
  - fix: Або додати «### Requirement: Legacy svg-icons component is removed» у `## MODIFIED` з тілом сценарію «The merged tree is green» і повним переліком існуючих сценаріїв. Або перенести рядок до «Font Awesome classes are replaced in user-facing templates» і дати йому там сценарій із тілом (там уже є «The merged tree has no unmoved ISTL-7705 file»).
- ⚪ [spec-delta] `src/assets/icons/icons.svg:1` — Спрайт 271 638 Б (407 символів) лишається поза бюджетом 180 КБ, а MODIFIED/живий сценарій «Sprite size is inside the budget» цього не оголошує.
  - fix: Переконатися, що FE-Impact називає відхилення з числом 271 638 і числом merged tree. Окремо на /dev-close вирішити, чи правити сценарій розміру через MODIFIED.

### Settled at the gate (agent)
- buyer-import.component.html:54 ellipsis — non-blocking, user-reachable, code this round wrote → 🔴 fix item
- the rest of the non-blocking (tokens, SCSS reformat, spec strength, spec-map row, sprite size note, social aria-label) — counted, not fixed (loop budget)
- verify FAILED «compare.md records the three chunks with reasons» — resolved at gate (agent: AC11 deferred to step 5 by the person at the plan gate; perf.sh's top-15 lazy table cannot show the small leads-filters/comping chunks and the untouched tree for a new `before` is gone — step 5 measures them with PERF_TRACK on both sides)


## round 2 · 2026-10-26T12:58:08+02:00 · tree 3f6cdfd44dda3927c3a02db05ba7c2b15d52e79b · reviewer (fix delta 4fdae25bf..3f6cdfd44)

### Repro re-check
- company-users:3 Invite — fixed (matButtonIcon projects outside .mdc-button__label, Material 22.1.6)
- lead-edit:752 Resurrect — fixed
- property-item-dates badges — fixed
- company-users:32 Role «?» — fixed
- subscription2-param:29 «?» — fixed (static; browser route unreachable on dev data)
- buyer-import:54 ellipsis — fixed

### Blocking
- 🔴 `closer-program-choose-lead.component.scss:42`, `closer-program-submission.component.scss:118` — the new prefix-padding BEM classes copy Material's padding but the inline app-icon host makes it fall on empty line fragments; the svg still touches the outline — fix: `display: block;` (or flex) in both classes
- 🔴 `company-users.component.html:3`, `lead-edit.component.html:752` — 0px gap between the matButtonIcon app-icon and the label (Material's spacing targets `.mat-icon` only) — fix: a BEM class on each `<app-icon matButtonIcon>` with `margin-right: 8px`

### Non-blocking (counted)
- property-create-general-info.component.scss:148 duplicates the ::ng-deep rule at :1
- fix-round spec describe names say «Social links…» instead of the glyph-box scenario; no spec pins the button gap

### Settled (agent)
- fix-scope DRIFT 6 files (closer-program ×2, property-create-general-info) — the Check stage fixed lib-css scan hits; part of the round, one line

## round 3 · 2026-10-26T13:26:54+02:00 · tree 0debd4e6148431af131311c1db1e738541332975 · reviewer (fix delta 3f6cdfd44..0debd4e61)

### Repro re-check
- closer-program prefix inset — fixed (the earlier :host ::ng-deep display:flex rule already gave 12px; the new display:block is overridden, harmless)
- Invite / Resurrect 8px gap — fixed (no Material margin rule targets [matButtonIcon]/app-icon)

### Blocking
- none

### Non-blocking (counted)
- closer-program BEM classes duplicate the :host ::ng-deep prefix rule (dead display:block)
- two fix specs assert stylesheet text, not computed style; lead-edit spec regex-reads SCSS
- reformatting noise in company-users / lead-edit scss
