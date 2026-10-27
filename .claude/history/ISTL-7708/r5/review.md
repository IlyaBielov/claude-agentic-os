
## round 1 · 2026-10-26T17:02:14+02:00 · tree cd65ade83a21af6213f94fa990069644dda659db · panel

## Review (panel · 10 dimensions · bundle-based · + CodeRabbit)

CodeRabbit: `SKIP: 615 reviewable files would take 5 CodeRabbit reviews (> 3) — not reviewed`

### 🔴 Blocking (must fix — confirmed by an independent refuter)
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:63` — Нове правило `::ng-deep .mat-mdc-form-field-icon-suffix > app-icon { display: inline-block }` перебиває `.--hidden { display: none }`, тому прихована suffix-іконка пошуку знову стає видимою → Після компіляції з емуляцією інкапсуляції правило стає `[_nghost-xxx] .mat-mdc-form-field-icon-suffix > app-icon`, його специфічність (0,2,1). `.--hidden` (рядок 74) компілюється в `.--hidden[_ngcontent-xxx]` зі специфічністю лише (0,2,0). У istl-search.component.html:40-44 `<app-icon matSuffix name="svg-search" [class.--hidden]="mode() !== 'simple' || showButton() || !!value">` проєктується в `.mat-mdc-form-field-icon-suffix` як його прямий нащадок, тож нове правило до нього застосовується. Через це display:inline-block виграє, і `--hidden` перестає ховати іконку. До цього диффу `.--hidden` (0,2,0) перемагав host-стиль app-icon (0,1,0), тобто регресію спричинив саме цей дифф. → **failing input:** Будь-який istl-search у режимі simple без кнопки: ввести текст у поле, тобто value стає непорожнім. Очікується, що в суфіксі буде лише кнопка Clear (svg-close). Насправді поруч із нею лишається видимою і suffix-іконка svg-search. Те саме відбувається в mode='advanced' та при showButton()=true: іконка svg-search показується разом із кнопкою підказки або з окремою кнопкою Search. → **fix:** Не перезаписувати display у новому правилі: прибрати `display: inline-block` (host уже має inline-flex) або виключити приховані іконки через `> app-icon:not(.--hidden)`. Інший варіант: підняти специфічність `.--hidden`, наприклад `:host ::ng-deep .mat-mdc-form-field-icon-suffix > app-icon.--hidden { display: none; }`. _[correctness]_
- `src/app/shared/ui/form/istl-search/istl-search.component.scss:62` — Нове правило `> app-icon { display: inline-block }` перебиває `.--hidden { display: none }`, тому прихована іконка пошуку в суфіксі знову показується. → У istl-search.component.html іконка пошуку це `<app-icon matSuffix name="svg-search" [class.--hidden]="mode() !== 'simple' || showButton() || !!value">`. Вона прямий нащадок `.mat-mdc-form-field-icon-suffix`. Скомпільований селектор нового правила `[_nghost] .mat-mdc-form-field-icon-suffix > app-icon` має специфічність (0,2,1). Правило `.--hidden[_ngcontent]` на рядку 74 має (0,2,0). Нове правило виграє, і `display: inline-block` з `padding: 0 12px` показує іконку там, де вона мала бути схована. До diff host був `display: inline`, і `.--hidden` працював. Нові стани слоту: режим advanced, showButton=true, або є введений value (поруч з кнопкою Clear). Тоді в суфіксі з'являється зайва лупа з відступами 24px, і ширина та вирівнювання суфікса відрізняються від стану «hidden». → **failing input:** `<app-istl-search>` у mode='advanced' (або mode='simple' з `showButton=true`, або після введення тексту, коли value непорожнє): `app-icon[matSuffix].--hidden` отримує `display: inline-block`, і лупа видима поруч з кнопками Info/Clear. → **fix:** Не задавати `display` у цьому правилі, бо `:host` вже дає `inline-flex`. Лишити тільки `padding`/`box-sizing`. Або виключити приховану іконку: `> app-icon:not(.--hidden)`. Або підняти специфічність `.--hidden` / додати `&.--hidden { display: none }` у цей же блок. _[ui-parity]_

### 🟡 Non-blocking (optional — recorded, fixed only if the gate picks it; NOT adversarially refuted)
- `src/app/shared/components/lead-components/lead-buy-button-old/lead-buy-button-old.component.scss:61` — Літерал `#fff` дублює існуючий токен; diff лише змінив регістр рядка, а не замінив на токен → hexAudit: `#fff` вже має токен var(--color-white) (rules/figma.md § Tokens). Крок торкнувся цього рядка (`#FFF` → `#fff`), але залишив літерал. Решта змін регістру hex (#007bff, #fa9a07 на рядках 91-106) не стосуються іконок — зайвий шум у diff, а для цих кольорів токена немає (питання, не знахідка). → **fix:** `stroke: var(--color-white);` _[rules-conformance]_
- `.claude/work/ISTL-7708/scenarios.md:93` — Команди сценаріїв «Near-duplicates» і «No duplicate ids, no symbol without a viewBox, no symbol lost» рахують `grep -c` по однорядковому спрайту, тому дають 1 замість очікуваного → icons.svg не має жодного переводу рядка (`wc -l` = 0 і на базі 7f3359dc0, і зараз; у ньому 427 `<symbol ` і 273 `fill="currentColor"`). `grep -c` рахує рядки, а не входження. Тому `grep -cE 'id="(user|info|map-pin)"'` друкує 1, а сценарій вимагає 3. `grep -c '<symbol '` і `grep -c 'fill="currentColor"'` до і після svgo теж дають 1 і 1, тож «лічильник до = після» і «currentColor не менший» виконуються тривіально, нічого не доводячи. Так само `grep -oE 'id="(eye|…)-filled"[^>]*'` для порядку списку не страждає, бо це `-o`. Після merge-back у living spec потраплять невиконувані або порожні Then. → **failing input:** grep -cE 'id="(user|info|map-pin)"' src/assets/icons/icons.svg  → друкує 1 (очікується 3); grep -c '<symbol ' src/assets/icons/icons.svg → 1 (очікується 407+N) → **fix:** Замінити на `grep -oE … | wc -l` (`grep -o '<symbol ' … | wc -l` = 427, `grep -o 'fill="currentColor"' … | wc -l` = 273, `grep -oE 'id="(user|info|map-pin)"' … | wc -l` = 3) у scenarios.md перед merge-back. _[spec-delta]_
- `.claude/work/ISTL-7708/scenarios.md:137` — Сценарій «Sprite size is inside the budget» жорстко вимагає 122 880–184 320 Б, а спрайт на гілці — 231 506 Б; вимога водночас дозволяє назване відхилення → Текст вимоги (:133) каже, що розмір поза бюджетом після svgo називається відхиленням у FE-Impact. Then сценарію (:137) цього не припускає: «обидва числа ≥ 122 880 та ≤ 184 320». При 231 506 Б сценарій буде червоним, хоча вимога виконана. Сценарій :140 вже описує відхилення, тож :137 суперечить йому і самій вимозі. Живий spec (:52) має ту саму жорстку формулу, і дельта її не пом'якшила. → **failing input:** stat -c %s src/assets/icons/icons.svg → 231506 (> 184320) → **fix:** Або привести Then у :137 до «≤ 184 320 або відхилення названо у FE-Impact з топ-30», або винести ★-перевірку бюджету так, щоб verify не позначав його FAIL за наявного відхилення. _[spec-delta]_
- `.claude/work/ISTL-7708/scenarios.md:198` — Рядок spec map «Legacy svg-icons component is removed · The merged tree is green» посилається на сценарій, якого нема ні в дельті, ні в living spec → Requirement «Legacy svg-icons component is removed» існує в living spec (:129), і сценарій «Dead consumers swapped mechanically still compile» теж (:141). Але requirement не оголошено ні в ADDED, ні в MODIFIED, а сценарій «The merged tree is green» ніде не визначено (:198 його лише згадує). Merge-back його не побачить, і рядок мапи стане висіти без Given/When/Then. Фантомного MODIFIED/REMOVED тут нема, бо всі п'ять MODIFIED-назв точно збігаються з living spec. → **fix:** Додати сценарій «The merged tree is green» під MODIFIED-блок «Legacy svg-icons component is removed» (з його власними сценаріями) або прибрати рядок :198 / оголосити його `own` без префікса requirement. _[spec-delta]_
- `maintenance/maintenance.css:189` — Сторінка обслуговування досі містить правило `blockquote:before { content: "\f10d"; font-family: 'Font Awesome 5 Free' }`, хоча diff правив саме цей файл, щоб прибрати FA → AC8/AC9 (у плані повна форма: FA прибрати з усіх сторінок, `maintenance.html` взято в скоуп, бо AC9 каже «any page»). Diff видалив CDN-`<link>` і замінив `.maintenance__icon i` на svg у `maintenance.css:1038`, але залишив у тому ж файлі гліф FA через псевдоелемент. Сьогодні `<blockquote>` у `maintenance.html` немає, тож правило мертве і мережевого запиту не робить. Проте це останнє посилання на FA-шрифт у репозиторії: якщо цитата колись з'явиться, на її місці намалюється порожній квадрат. Крок 14 плану грепає лише `src --include='*.scss'`, тому `check-icons` (e) і ★ AC8 цього не ловлять. → **failing input:** grep -rn "Font Awesome" maintenance/ → maintenance/maintenance.css:189  font-family: 'Font Awesome 5 Free'; → **fix:** Видалити блок `blockquote:before` (maintenance.css:187-197) або хоча б рядки `content`/`font-family`/`font-weight`: на сторінці немає жодного `<blockquote>`. _[requirements]_
- `src/assets/icons/icons.svg:1` — Після svgo спрайт важить 231 506 Б (427 символів), тобто більше за норму AC2 у 184 320 Б, а записаного відхилення з топ-30 у `work/ISTL-7708/ISTL-7708-FE-IMPACT.md` поки немає (файлу нема) → AC2 «Спрайт 120–180 КБ». За відповіддю на OQ1 (plan gate 2026-10-26) план приймає svgo-прохід і відхилення з топ-30 у FE-Impact, поки Дмитро не дасть відповідь. Код-частину виконано: svgo пройшов (271 638 → 231 506 Б), `check-icons --sizes` друкує топ-30, (c) і (f) дорівнюють 0, символів 407+20=427. Але друга половина рішення (число й топ-30 у FE-Impact, кроки 7/18) ще не записана, а на merged tree число буде ще більшим (dev вже має 288 693 Б до svgo). Блокером це не є, бо FE-Impact пише `dev-impact.sh` на пізнішій фазі. Нагадування: без цього запису AC2 лишиться порушеним без пояснення. → **fix:** На Push записати у FE-Impact `stat -c %s` спрайта на гілці й на merged tree та вивід `node scripts/check-icons.mjs --sizes` (топ-30) як відхилення від AC2 до відповіді на OQ1. _[requirements]_

### 🟣 Pre-existing (not caused by this diff — fix in this ticket or drop)
- `src/app/pages/admin/providers/provider/provider.component.html:868` — Кнопки лише з іконкою (trash/pencil/search/x у pages/admin/**) не мають aria-label; <app-icon> має aria-hidden="true", тож доступного імені немає. → Diff лише міняє <i class="fas ..."> на <app-icon>, без змін щодо a11y: у FA <i> теж не було імені, жодного aria-label/title/role/data-testid не видалено (перевірено grep по diff). Регресії немає. accessibility.md вимагає aria-label на icon-only кнопках, а tooltip="Remove" не є доступним іменем. Те саме з тултіп-іконкою circle-question-mark-filled (рядок 181): не фокусована, тултіп недосяжний з клавіатури. Ця поведінка була й до зміни. → **fix:** Окремим тікетом додати aria-label на icon-only <button> і зробити тултіп-тригер фокусованою кнопкою. _[a11y]_

### ⚠ Coverage gaps (UNREVIEWED — the finder crashed, this is NOT "clean")
- **coderabbit — SKIP: 615 reviewable files would take 5 CodeRabbit reviews (> 3) — not reviewed** — did not complete; nothing was reviewed for this dimension.

### Dimensions clean
- rxjs-signals, security, spec-quality, spec-tamper


## round 2 · 2026-10-26T17:52:27+02:00 · tree 552d2f691338b7d181cad0b9f82a07fff844ae9e · reviewer

### Repro re-check
- istl-search.component.scss:63 — fixed (блок прибрано, файл = origin/main; .--hidden знову перемагає)
- istl-search.component.scss:62 — fixed
- AC13 repro — fixed за кодом, браузер — verify раунду 2
- maintenance/maintenance.css:189 — fixed (grep FA/f10d порожньо; CSS-маска)

### Blocking (must fix)
Немає.

### Verified OK
- prefix/suffix > app-icon у property-create-general-info, closer-program-choose-lead/submission: жоден шаблон не ховає app-icon класом — видимої прихованої іконки немає

## round 3 · 2026-10-26T18:28:08+02:00 · tree 260df3e87fd54959d7ffaba1407d0a26dd9dbb51 · reviewer

Дельта: лише maintenance/maintenance.html (husky prettier reflow при коміті).

### Blocking (must fix)
Немає.

### Verified OK
- Після нормалізації токенів (html.parser) 552d2f69 і HEAD збігаються повністю: void-теги self-closing, регістр hex, пробіли в style/SVG style, `function ()` — без впливу на рендер; `<pre>/<textarea>/<text>` у файлі немає; script з коментарем закривається коректно
- Відносно origin/main рівно дві правки: CDN-link Font Awesome прибрано, fa-cog → inline svg у .maintenance__icon

## round 8 · 2026-10-27T09:50:00+02:00 · tree ef0b792dff94ad4447ee4929552e7d0d0d09191d · reviewer (amendment delta: eslint.config.js +20, README.md +10)

Код правила — без дефектів: селектори `Element[name=/^(:svg:)?svg$/]`, `TextAttribute`/`BoundAttribute[name="file"]` під `app-icon` перевірені на AST template-parser 22.5.0; inline `template:` покрито; override хоста — одне правило, один файл; наявний `no-restricted-syntax` не перезаписано; повний прогін 730 warning, 0 errors.

### Blocking
- resolved at gate (agent: контракт, не код — scenarios.md/plan.md виправлено) `scenarios.md` ★ AC12 — фікстура без пробілу перед `/>` давала prettier error
- resolved at gate (agent: контракт, не код — поріг 733 → 730: закоментовані `<svg>` і хост не рахуються) `scenarios.md` «Existing inline svgs are warnings, never errors»
- resolved at gate (agent: контракт, не код — регекс `inline \`?<svg>`) `README.md:111-117` лічильник grep 3 < 4

### Non-blocking (4, не виправляються)
- `README.md:112-113` — не згадано `[file]`
- `README.md:116-117` — svgo не в devDependencies, версія не вказана
- `eslint.config.js:46-61` — SVG-рядки в `.ts` через innerHTML правило не бачить (за скоупом AC12)
- `eslint.config.js:64-67` — override вимикає все `no-restricted-syntax` у хості (зараз безпечно)

CodeRabbit: не запускався (дельта з 2 файлів, без коду застосунку).
