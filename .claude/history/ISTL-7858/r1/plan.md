## Plan: ISTL-7858 · [AutoMatch] Показати адмінську кастомну ціну ліда в налаштуванні та заблокувати поле Lead price

### Scope
Worktree: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7858` (шляхи нижче — від кореня FE-репо).
- Files to modify:
  - `src/app/pages/auto-match-subscription/features/with-pricing.feature.ts` — `hasCustomPrice` / `lockedLeadPrice` computed (джерело блокування)
  - `src/app/pages/auto-match-subscription/features/with-pricing.feature.spec.ts` — новий
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-input/auto-match-subscription-input.component.{ts,html,scss}` — opt-in `locked` + `testId` входи, іконка замка
  - `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.{ts,html,scss}` — заблокована гілка
  - `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.spec.ts` — новий
  - `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/PRICE_BUDGET_LOGIC.md` — узгодити з заблокованим полем
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts` — locked-ціна нижча за мінімум → Low, не none (ticket.md:39, мокап 34242); `tooltipText` без останнього речення «Raise your lead price…» (plan gate)
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.spec.ts` — новий
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-save-button/auto-match-subscription-save-button.component.spec.ts` — існуючий, +1 тест (PATCH запуску з locked-програмою); код кнопки не змінюється
- Files to read for context: `auto-match-subscription.store.ts:196-239, 327-406` (завантаження й PATCH: `:218` і `:385` пишуть `userLeadPrice = res.final_lead_price`), `auto-match-subscription.component.ts:132-152` (`?step=budget&edit=true`), `components/auto-match-subscription-save-button/*.ts:139-151` (PATCH запуску), `components/auto-match-subscription-weekend/*.ts:23-29` (тогл вихідних, PATCH `accept_leads_on_weekend`), `components/auto-match-subscription-lead-price/*.ts`, `components/auto-match-subscription-leads-per-month/*.ts`, `auto-match-list/components/automatch-program-card/automatch-program-card.component.ts:110-114` (прецедент ISTL-6977), `subscription2/subscription2-admin/subscription2-admin.component.ts:179-225` (адмінський запис `use_custom_price`/`custom_price`), `core/interfaces/subscription.model.ts:31-32`; BE (локальний checkout, лише читання): `ispeedtolead-be/modules/autobuy/autobuy.service.js:267-270, 321-327` (ціна покупки = `custom_price`), `autobuy.controller.js:757-760` (create: `base_lead_price = fpm_min_lead_price`), `:1137-1141` (update: `final_lead_price` підтягується до `base_lead_price`).
- Acceptance criteria:
  - AC1 «$100 у заблокованому полі, без (min. $…), з підказкою про кастомну ставку» → this round: `with-pricing.feature.ts` + `price-budget.component.*` + `input.component.*`
  - AC2 «Пріоритет біля заблокованого поля як у звичайного користувача» → this round: крок передає `custom_price` у `app-auto-match-subscription-priority`; пороги low/medium/high без змін; locked-ціна нижча за `base_lead_price` → Low (ticket.md:39); тултіп без «Raise your lead price…» (plan gate)
  - AC3 «Бюджет редагується, Continue, запуск, ліди за показаною ціною» → this round: FE доводить, що крок проходить без цінових PATCH-ів до Continue, PATCH запуску несе збережений `final_lead_price` (нешкідливий — нижче), зведення/картка показують $100; саму ціну покупки бере BE `autobuy.service.js:267-270` (`getSubscriptionPrice` повертає `custom_price`), FE на неї не впливає
  - AC4 «Адмін зняв кастомну ціну → редаговане поле зі стандартним мінімумом» → this round: той самий sync-ефект на `hasCustomPrice() === false` вмикає контрол і повертає `Validators.min`; джерело — наступний `GET /api/subscriptions/id/:id` (`store.ts:211-219`); зміна ціни адміном (100 → 120) — та сама гілка, нове значення в заблокованому полі (ticket.md:45 «changes or removes»)
- Out of scope: блок Monthly budget і Weekend lead delivery (`…price-budget.component.html:29-52`, лишаються як є — ticket.md:43; їх редагованість на locked-програмі доводиться сценаріями AC3); адмінська форма категорії/програми (`admin/categories`, `subscription2-admin`); гостьовий флоу (чернетка гостя завжди `use_custom_price: false`, `store.ts:125-126`); картка списку (ISTL-6977 уже готова); пропагація зміни ціни категорії на існуючі програми (BE gap, рядок 5 контракту — не FE); BE-guard проти запису `custom_price` клієнтом (Open question 2 — не FE).

### Steps
#### Foundation
1. У `withPricing()` додати `hasCustomPrice = computed(() => !!sub?.use_custom_price && (sub?.custom_price ?? 0) > 0)` і `lockedLeadPrice = computed(() => hasCustomPrice() ? sub.custom_price : null)`; `displayPrice` (`with-pricing.feature.ts:79-82`) читає `lockedLeadPrice()` замість власної перевірки — `features/with-pricing.feature.ts` — одне джерело правди для кроку, зведення (`lead-price.component.ts:14`), Leads/month (`:114-118`), confirm-діалогу (`save-button.component.ts:122-124`) і пріоритету; червоний спек `with-pricing.feature.spec.ts` за зразком `with-lead-params.feature.spec.ts` (межі: 0, `null`, рівно `base_lead_price`, > `MAX_LEAD_PRICE`, дробове).
#### AC1 — $100 у заблокованому полі, без (min. $…), з підказкою
2. `AutoMatchSubscriptionInputComponent`: входи `locked = input(false)` і `testId = input<string|null>(null)` (як у `auto-match-subscription-checkbox.component.html:5`); у шаблоні після `<input>` при `locked()` — `<i class="fas fa-lock ams-input__lock" aria-hidden="true">` (FA вже в проєкті: `priority.component.html:15`), модифікатор `ams-input--locked`, `[attr.data-testid]="testId()"` на `<input>`; стиль `&__lock` у `input.component.scss` (px, BEM-елемент) — `components/auto-match-subscription-input/**` — замок із мокапа 34242 усередині поля; opt-in, інші виклики (`budget`, інші кроки) не змінюються.
3. `price-budget.component.ts`: `readonly isLeadPriceLocked = this.store.hasCustomPrice`; у `setupLeadPriceSyncEffect` (`:126-163`) ПЕРШОЮ умовою читати `lockedLeadPrice()`: locked → `applyLeadPrice(custom)` (без `syncToStore`), `leadPriceControl.disable({ emitEvent: false })`, валідатори не ставити, `return` до гілки `storePrice !== currentFormValue` (`:145-147`), інакше відповідь PATCH бюджету з `final_lead_price: 175` (`store.ts:385`) підставила б 175 у поле й у пріоритет; unlocked → `enable({ emitEvent: false })` і наявна гілка (`Validators.min` + підтягування до мінімуму) без змін. `isLeadPriceValid` → `isLeadPriceLocked() || control.valid` (disabled-контрол має `valid === false`, інакше `onNextStep` дасть «Enter a valid lead price to continue», `:294-297`, і `reportStepValidity` поверне false). `leadPriceError` → `null` при locked. `persistLeadPrice` (`:101-108`) — `if (this.isLeadPriceLocked()) return` — `steps/auto-match-subscription-price-budget/*.ts` — ticket.md:33-35: поле показує кастомну ціну й не редагується; мінімум не застосовується (ticket.md:25, $75). `onNextStep` (`:304-310`) читає `leadPriceControl.value` = `custom_price` (у disabled-контролі `value` лишається) — порівняння з бюджетом іде за кастомною ціною, не за мінімумом.
4. `price-budget.component.html:5-27`: `@if (isLeadPriceLocked())` → title «Lead price», опис «Your lead price is a custom rate set by our team, so it can't be changed here. Contact us if you have questions.»; `@else` → сьогоднішні title/опис; `<app-auto-match-subscription-input … [locked]="isLeadPriceLocked()" testId="automatch-lead-price-input">`; `data-testid="automatch-lead-price-title"` / `automatch-lead-price-hint` на title/опис (обгортки `<div>`); `testId="automatch-budget-input"` на поле бюджету (e2e вводить бюджет посимвольно); блоки бюджету й вихідних без змін — `steps/auto-match-subscription-price-budget/*.html` — ticket.md:35-37.
5. `PRICE_BUDGET_LOGIC.md`: новий розділ «Locked custom price» (без мінімуму/максимуму/цілого числа, без автозбереження ціни, відповідь PATCH не перезаписує поле, Continue проходить, PATCH запуску несе збережений `final_lead_price`) — та сама тека — документ уже описує min-clamp, який для locked не діє.
#### AC2 — Пріоритет як у звичайного користувача
6. Крок передає `currentLeadPrice()` = `custom_price` (крок 3, `applyLeadPrice` пише `currentLeadPrice`, `:321-325`). Пороги low/medium/high (`priority.component.ts:47-52`) без змін. Гілка `price < minPrice → NONE` (`:45-46`, `minPrice` = `subscription.base_lead_price`, `with-pricing.feature.ts:53-57`) для locked-ціни — за Open question 1: рекомендовано `if (price < minPrice && !this.store.hasCustomPrice()) return NONE` (компонент уже інжектить стор, `:20`), щоб $75/$100 при `base_lead_price` 150 показали Low; відповідь «формула як є» → код не чіпати, сценарій «нижче мінімуму» очікує `none`. Червоний спек `auto-match-subscription-priority.component.spec.ts` пінить формулу з межами: 100 при min 50 → low, 200 → low, 201 → medium, 302 → medium, 303 → high; звичайна ціна 100 при min 150 → none (paired negative) — `components/auto-match-subscription-priority/**`.
#### AC3 — Бюджет, Continue, запуск
7. У `onNextStep` (`:283-314`) з locked: гілки `leadPriceError` не спрацьовують (крок 3), перевірка `leadPrice > budget` бере `custom_price` — без змін коду, лише спеки (межі: бюджет == ціна проходить, бюджет між ціною і `base_lead_price` проходить, бюджет < ціни блокує); `persistBudget` (`:110-116`) і `onBudgetChange` (`:272-277`, `budgetChange$` на кожну валідну проміжну цифру, debounce 400) без змін; тогл вихідних (`weekend.component.ts:23-29`) без змін — `steps/auto-match-subscription-price-budget/*.ts` — ticket.md:41-43, 53.
8. PATCH запуску (`save-button.component.ts:139-151`) не чіпати: `final_lead_price = userLeadPriceForApi() ?? subscription.final_lead_price ?? 0`; для locked `userLeadPrice` = `res.final_lead_price` з GET (`store.ts:218`), тож іде збережений `final_lead_price` (175 у фікстурі; 0 для свіжої чернетки без нього) — нешкідливий: BE бере за лід `custom_price` (`autobuy.service.js:267-270`), а `final_lead_price` нижчий за `base_lead_price` сам підтягує (`autobuy.controller.js:1139-1141`); `custom_price`/`use_custom_price` FE не шле ніколи. Один тест у наявному `save-button.component.spec.ts` (поруч із `:211-240`) з locked-програмою — `components/auto-match-subscription-save-button/**` — living spec automatch-signup «Confirm launches with the activation payload» (`spec.md:235-238`) пінить цей ключ, він лишається.
#### AC4 — Зняття або зміна кастомної ціни
9. Той самий sync-ефект (крок 3): при `hasCustomPrice()` → false: `enable()`, валідатори `min/max/integer`, підтягування значення до `minLeadPrice()`, title знову «Lead price (min. $…)»; при зміні `custom_price` 100 → 120 — `applyLeadPrice(120)`, поле лишається disabled; спек у `price-budget.component.spec.ts` патчить `subscription` locked → unlocked і 100 → 120 — `steps/auto-match-subscription-price-budget/*.ts` — ticket.md:45 «changes or removes».
#### e2e
10. Verify-агент у `e2e-tests/.worktrees/ISTL-7858` (гілка від `origin/main` e2e-репо — хелперів `arrangeUserWithProgram` / `openProgramTargetArea` на main НЕМАЄ, вони на гілці ISTL-7793; відтворити у своїй гілці, не посилатися як на наявні): розширити `UpdateSubscriptionBody` (`utils/…/subscriptions/requests.ts:76-106`) полями `use_custom_price?: boolean; custom_price?: number | null`; у `pages/auto-match/auto-match.page.ts` — `openProgramPriceBudget(id)` (`/auto-match/<id>?step=budget&edit=true`, `auto-match-subscription.component.ts:147-152`), локатори `getByTestId('automatch-lead-price-input' | '-title' | '-hint' | 'automatch-budget-input')`, `typeBudget(value)` через `pressSequentially` (посимвольно, L-010), тогл вихідних, пріоритет через `priceBudgetLocator.getByRole('status', { name: /Priority level/ })` (`priority.component.html:5`); спек `tests/ISTL/UI/Auto-Match/auto-match-price-budget.spec.ts` з 4 тестами: `UI-AUTOMATCH-READ-01` (AC1), `UI-AUTOMATCH-READ-02` (AC2), `UI-AUTOMATCH-FLOW-02` (AC3), `UI-AUTOMATCH-UPDATE-06` (AC4: зміна 100 → 120, потім зняття; на main e2e лише `FLOW-01`, на гілці ISTL-7793 зайняті `UPDATE-01…05` і `LIST-01` — верифікатор звіряє реєстр обох гілок перед вибором номерів); групи `READ`/`UPDATE`/`FLOW` уже в `test-id-registry.json:33-47` — нового словника немає; дані: свіжий користувач + власна чернетка через `createSubscription`, кастомна ціна — PATCH адмінським клієнтом `playwrightApiClientHelper.createAdminClient()` (`utils/helpers/playwright-api-client.helper.ts:26`) на програму тестового користувача — пишемо лише створені тестом записи; `Documentation/subsystems/ui-auto-match.md` реконсилювати в тому ж коміті.

### Decisions
- Джерело кастомної ціни — програма (`subscription.use_custom_price` + `custom_price`, `subscription.model.ts:31-32`, BE `autobuy.schema.js:213-220`), як на картці ISTL-6977 (`automatch-program-card.component.ts:110-114`) — chose програму over категорію (`categories.model.ts:33-34`): адмін ставить ціну саме на програму (`subscription2-admin.component.ts:194-225` шле ці ключі в PATCH), а категорія AutoMatch на dev (`6245899b564ab4284800b3d5`) кастомної ціни не має (DB: єдина категорія з `use_custom_price` — `624589a9…b3d7`, $569) · категорія дала б лише створення (BE рядок 2) і не дала б AC4.
- Межа блокування — `use_custom_price && custom_price > 0` (0 і `null` не блокують, як на картці ISTL-6977 і в BE `autobuy.service.js:268, 322`: `custom_price` falsy → звичайна ціна) — chose ту саму межу, що в BE, over «будь-яке `use_custom_price`»: інакше FE замкнув би поле на $0, а BE брав би `final_lead_price`.
- Блокування = `FormControl.disable()` (CVA `setDisabledState` → нативний `disabled`, сірий фон `ams-input--disabled` уже є в `input.component.scss:29-32`) — chose disabled over readonly: тікет каже «is disabled» (ticket.md:33); readonly лишав би поле фокусованим.
- Locked-гілка — перша умова sync-ефекту з раннім `return` — chose це over доповнення наявних гілок: відповідь будь-якого PATCH пише `userLeadPrice = res.final_lead_price` (`store.ts:385`), і гілка `storePrice !== currentFormValue` (`:145-147`) підмінила б 100 на 175 у полі й у `[price]` пріоритету; окрема умова на початку також мінімізує конфлікт із переписаним ефектом dev (Risks).
- Пріоритет: пороги low/medium/high без змін; locked-ціна нижча за `base_lead_price` — Open question 1 (research settled лише «та сама формула», `state.md:5`, без гейта — людина цього не вирішувала; ticket.md:39 обіцяє «a low custom price can show low priority», мокап 34242 показує $100 → Low). На dev `fpm_min_lead_price = 50`, `fpm_priority_low = 200`, `fpm_priority_high = 302` (DB `settings`), create пише `base_lead_price = fpm_min_lead_price` (`autobuy.controller.js:757-760`), але update може підняти його (`:1137`), тож e2e не покладається на `base ≤ 100`: за відповіддю «Low» 100 ≤ 200 дає Low незалежно від base; за відповіддю «як є» тест читає `base_lead_price` з `getSubscriptionById` і ставить `custom_price = base_lead_price` (Low, поки base ≤ 200; інакше очікування рахується з прочитаного base і порогів).
- Дробова кастомна ціна (DB: 183 програми з `custom_price: 123.23`) і ціна понад `MAX_LEAD_PRICE` (99999, `with-pricing.feature.ts:17`) показуються як є; `CustomValidators.integer()` / `Validators.max` на locked не ставимо — chose «як є» over округлення/обмеження: це ціна, яку бере BE (`getSubscriptionPrice`), показувати іншу = брехати.
- PATCH запуску лишає `final_lead_price` (збережений, `save-button.component.ts:140-141`), `custom_price` не шле — chose «не чіпати» over «слати `custom_price` як `final_lead_price`»: BE клампить `final_lead_price` до `base_lead_price` (`autobuy.controller.js:1139-1141`), а за лід бере `custom_price` (`autobuy.service.js:267-270`), тож ключ нешкідливий, а living spec automatch-signup «Confirm launches with the activation payload» лишається істинним · альтернатива зламала б той спек без виграшу.
- Тултіп пріоритету (`priority.component.ts:22-23`): останнє речення «Raise your lead price to increase priority and get more leads.» прибираємо для всіх користувачів — plan gate, Natalia Dirieieva (Slack, 2026-10-23): «прибираємо зовсім», допише коментом у тікет.
- e2e-дані: реальний PATCH адмін-клієнтом на власну програму тесту замість `page.route` — chose реальні дані over мок: після PATCH бюджету відповідь BE замінює `subscription` у сторі (`store.ts:381-387`), мок GET без мока PATCH зняв би замок посеред тесту, а мок PATCH зробив би запуск (AC3) фейковим · альтернатива при відмові адмін-PATCH на dev: мок GET+PATCH за зразком `UI-AUTOMATCH-UPDATE-04` (гілка ISTL-7793), AC3 тоді без реального запуску.
- e2e-перевірка «жоден PATCH не несе ціни» звужена до PATCH-ів ДО кліку Continue (тіло без `active: true`) — PATCH запуску несе `final_lead_price` за дизайном (вище), і без звуження перевірка впала б на правильному коді.
- Гостьовий флоу і адмінський режим (`isAdminMode` рендерить `Subscription2AdminModule`, `auto-match-subscription.component.ts:93-104`) не змінюються.

### Risks
- Hot-file drift (ISTL-7824 на dev, не в main): `features/with-pricing.feature.ts` (+70, «lead price follows the minimum both ways»; ефект на dev читає `effectiveLeadPrice`, `applyLeadPrice` без `syncToStore`, коміт `b1eedd1af`), `features/with-pricing.feature.spec.ts` (+130 на dev — на main спеку немає, наш новий файл матиме ту саму назву), `steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.ts` (+40, «skip autosave of an invalid or empty lead price draft»; sync-ефект переписано повністю), `…component.spec.ts` (+280, та сама колізія назви), `PRICE_BUDGET_LOGIC.md` → мерж у dev конфліктуватиме в усіх п'ятьох, і locked-гілку, написану під ефект main, доведеться переносити вручну: план мержу — locked-умова стає першою в dev-ефекті перед читанням `effectiveLeadPrice`, dev-ський `persistLeadPrice` (шле `user_lead_price`, BE `autobuy.controller.js:935-939` на dev) закривається тим самим `if (isLeadPriceLocked()) return`, обидва spec-файли зливаються як об'єднання `describe`-блоків (наші тести не перетинаються з тестами мінімуму); після мержу перевірити, що `user_lead_price` не надсилається з locked-кроку і що PATCH запуску на dev (`save-button.component.ts:143`, `user_lead_price`) так само нешкідливий.
- Також на dev: `auto-match-subscription.store.ts/spec`, `auto-match-subscription.component.ts/spec` (ISTL-7793) — ми їх не чіпаємо; `automatch-program-card/*` — не чіпаємо; `save-button.component.spec.ts` — наш +1 тест додається в кінець `describe`, щоб мерж був адитивним.
- BE рядок 8 (dev): `final_lead_price` = `max(user_lead_price, base_lead_price)` ігнорує `custom_price` → FE не показує `final_lead_price` для locked (ми показуємо `custom_price`); `userLeadPrice` у сторі (`store.ts:218, 385`) далі дорівнює `final_lead_price`, але `displayPrice` його не читає, поки є кастомна ціна, а locked-гілка ефекту його не підхоплює (сценарій «Після збереження бюджету…»).
- DB: усі 236 програм з `use_custom_price` на dev неактивні; серед них є `custom_price: 1`, `12`, `50` — ціна нижче `base_lead_price` реальна, не теоретична (Open question 1 стосується живих даних).
- `leadPriceControl.disable()` — `reportStepValidity` і `onNextStep` читають `control.valid`; якщо крок 3 пропустити, Continue дасть помилку — покрито unit-рядками AC3.
- e2e на dev: `base_lead_price` створеної програми може перевищити 100 після першого PATCH (`autobuy.controller.js:1137`) — покрито Decision «Пріоритет» (тест читає base, не припускає його).

### Measurement
measure: n/a — логіка в одному lazy-кроці майстра, first-load не торкається

### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7858/scenarios.md

### Open questions (block implementation until answered)
- [x] **Пріоритет для кастомної ціни, нижчої за мінімум програми** — settled: ticket.md:39 (Natalia Dirieieva, 2026-10-22, «a low custom price can show low priority») + мокап 34242 ($100 → «Low»): заблокована ціна нижче порогу low показує «Low», ніколи «none» (крок 6).
- [ ] **BE дозволяє клієнту самому виставити собі кастомну ціну** — критик підтвердив (origin/dev `autobuy.controller.js:845-870`: для не-адміна вирізаються `custom_rate`/`tags`/…, а `custom_price`/`use_custom_price` — ні), хоча тікет каже «don't let the client change it» (ticket.md:23). FE цих ключів не шле (сценарії AC3), тож для цього тікета це не блокер. Чи повідомити BE / завести BE-тікет — твоє рішення. Рекомендую: так, одне повідомлення BE з посиланням на тікет і рядками контролера (клієнт через API може зробити собі $1 за лід; FE не відправляє, але не захищає). Альтернатива: лишити як є — FE готовий, дірка живе на BE.
## Brief

- **Orientation:** `work/ISTL-7858/research.md` — `digest` (що затверджено на Research) · `user-context` (постійні рішення); `state.md` `settled` notes.
- **Binding rules:** `angular-conventions.md` · `typescript.md` · `async-signals.md` · `forms-data.md` · `naming-structure.md` · `component-patterns.md` · `accessibility.md` · `figma.md` · `scss-bem.md` · `domain-knowledge.md` (`*subscription*`) · `tdd-bdd.md` · `verify-design.md` · `e2e-repo.md` (verify).
- **Dev drift:** ISTL-7824 (with-pricing, price-budget) і ISTL-7793 (summary, save-button, store) на `origin/dev` — див. `### Risks`.

### Index

Index (origin/main) matches the worktree for all rows below. Custom-price fields exist already (ISTL-6977 pattern); the setup step has no custom-price handling yet.

**Setup step (Set your lead price and monthly budget)**
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.html:5-27` — lead price block: "Lead price (min. $…)" label at :7, helper "Higher price = higher priority…" at :10, price input at :15-22, priority at :25. Only this block is changed by the ticket.
- same dir `…price-budget.component.html:29-49` — Monthly budget block (stays editable).
- same dir `…price-budget.component.html:50-52` — weekend block (stays editable).
- same dir `…price-budget.component.ts:39-57` — `AutoMatchSubscriptionPriceBudgetComponent` (selector `app-auto-match-subscription-price-budget`); injects `AutoMatchSubscriptionStore`, `AutoMatchDataLayerService`.
- same dir `…price-budget.component.ts:61-66` — `leadPriceControl` built with `Validators.min(this.store.minLeadPrice())`, the min-validator that a locked custom price would collide with (research open question 2).
- same dir `…price-budget.component.ts:126-141` — lead-price sync effect; re-sets validators with `Validators.min(effectiveMin)` and pulls value up to minimum.
- same dir `…price-budget.component.ts:240` — error text `Minimum $${minLeadPrice()}`.
- same dir `…price-budget.component.ts:101-108` — `persistLeadPrice` → `store.updateSubscription({ data: [{ key: 'final_lead_price' … }], recalculatePrice: true })`.
- same dir `…price-budget.component.scss` — `&__lead-price-input` styles (lines 2-8); no disabled/locked style exists yet.
- same dir `…steps/auto-match-subscription-price-budget/PRICE_BUDGET_LOGIC.md` — documents min-clamp on blur and on filter change (must be reconciled for a locked field).

**Priority next to the field**
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.ts:23` — priority helper copy ("A higher price gives you higher priority…").
- same dir `…priority.component.ts:41` — reads `store.minLeadPrice()` to compute priority; AC2 requires priority to match a regular user's for the same price.
- injected by `AutoMatchSubscriptionPriceBudgetComponent` (template, `…price-budget.component.html:25`).

**Store / pricing (state source)**
- `src/app/pages/auto-match-subscription/features/with-pricing.feature.ts:25-28` — `userLeadPrice` / `finalLeadPrice` state.
- same file `:53-57` — `minLeadPrice` = `subscription.base_lead_price` ?? settings `fpm_min_lead_price` (default 100).
- same file `:76-99` — `displayPrice`; `:79-82` already returns `custom_price` when `use_custom_price && custom_price` (the locked price source).
- same file `:124-125` — `setUserLeadPrice`.
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:125-126` — default `use_custom_price: false`, `custom_price: 0`.
- same file `:204`, `:218`, `:385`, `:432`, `:779` — `userLeadPrice` set from `final_lead_price` on load/API responses.
- same file `:262-309` — `finalLeadPrice` calc via API (`final_lead_price` sent at :277); the ticket's Setup Summary/Leads-per-month path depends on this.
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts` — `AutoMatchSubscriptionStore` (injected by 22 components per `uses`, incl. `AutoMatchSubscriptionPriceBudgetComponent`, `…SummaryComponent`, `…LeadPriceComponent`, `…LeadsPerMonthComponent`, `…MonthlyBudgetComponent`, `…SaveButtonComponent`, `…NextButtonComponent`).
- `src/app/pages/auto-match-subscription/auto-match-data-layer.service.ts:33-35` — `AutoMatchDataLayerService.leadPriceChanged` (analytics; `trackPriceChanged` used in price-budget at :107).
- `src/app/core/interfaces/subscription.model.ts:31-32` — `use_custom_price: boolean; custom_price: number;` on `ISubscription`.
- `src/app/pages/auto-match-subscription/auto-match-subscription.component.spec.ts:197-198` and `…save-button…spec.ts:54-55` — fixtures with custom-price fields (specs to extend).

**Setup Summary (price + Leads/month)**
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary-price-budget/auto-match-subscription-summary-price-budget.component.ts:7-17` — `AutoMatchSubscriptionSummaryPriceBudgetComponent`; imports Lead price, Leads/month, Monthly budget.
- same dir `…summary-price-budget.component.html:3` — renders `<app-auto-match-subscription-lead-price />`.
- `…/auto-match-subscription-lead-price/auto-match-subscription-lead-price.component.ts:9` — "Lead price" stat label; `:37` class `AutoMatchSubscriptionLeadPriceComponent` (injects `AutoMatchSubscriptionStore`).
- `…/auto-match-subscription-leads-per-month/auto-match-subscription-leads-per-month.component.ts` — Leads/month (injects the store; computes from price).
- `…/auto-match-subscription-summary.component.ts:10` / `.html:19` — parent renders `app-auto-match-subscription-summary-price-budget`.
- `…/auto-match-subscription-summary-preview/auto-match-subscription-summary-preview.component.html:53` — second renderer of Lead price (preview), `:4` import.

**Container / routing**
- `src/app/pages/auto-match-subscription/auto-match-subscription.component.ts:47` and `.html:50` — `AutoMatchSubscriptionComponent` renders the price-budget step (step enum `enums/auto-match-subscription-steps.ts:2` `PRICE_BUDGET = 'price-budget'`).
- `src/app/pages/auto-match-subscription/auto-match-subscription.component.ts` — container; injects the store.
- Routes: none in index for these (step is inside the AutoMatch subscription page; `route` lookup returned 0 rows for the component).

**Reference implementation (ISTL-6977 card)**
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts:110-112` — `leadPrice` computed: `if (p.use_custom_price && p.custom_price) return p.custom_price;` (pattern to mirror).
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.html:279-282` — "Lead price" stat rendering.

**Admin source of the custom price (read-only context)**
- `src/app/pages/admin/categories/category/category.component.html:375-398` — admin `use_custom_price` toggle + `custom_price` input (not touched by the ticket).
- `src/app/core/interfaces/categories.model.ts:33-34`, `src/app/core/interfaces/cc-autobuy.model.ts:37-38` — other custom-price interfaces (not on the setup path).

**Global styles / tokens**
- No dedicated locked-field style in the repo yet; `at-sub__*` BEM classes live in `…steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.scss`.

**Not found**
- No Figma link in the ticket; design is only the attachment `attachments/INDEX.md`.
- `claude-db.sh uses` for `AutoMatchSubscriptionSummaryPriceBudgetComponent` and `AutoMatchSubscriptionLeadPriceComponent` covered above; no route rows.

### Тести поруч

#### unit

#### Unit specs for the ISTL-7858 source files (read-only)

Only three spec files sit on this path, and none covers the price-budget step, the price fields or the pricing feature.

**`steps/auto-match-subscription-price-budget/*.component.{html,ts,scss}` (price-budget step)**
- Spec: none. The directory has only `PRICE_BUDGET_LOGIC.md`, `.html`, `.scss`, `.ts`.
- Nothing pins the `leadPriceControl` min-validator (`…price-budget.component.ts:61-66`) or the sync effect (`:126-141`).

**`components/auto-match-subscription-priority/*.component.ts` (priority)**
- Spec: none.

**`components/auto-match-subscription-summary/**` (summary, summary-price-budget, lead-price, leads-per-month, geo, params, payment)**
- Spec: none in these directories.
- `auto-match-subscription-summary-preview` also has no spec.

**`features/with-pricing.feature.ts`**
- Spec: none. The feature specs present are `with-lead-params.feature.spec.ts` and `with-lead-sources.feature.spec.ts`, which do not cover pricing.

**`auto-match-subscription.store.ts`**
- Spec: `src/app/pages/auto-match-subscription/auto-match-subscription.store.spec.ts`
- Fakes:
  - `buildSubscription` (`:23-33`) builds an `ISubscription` with `final_lead_price: 175`.
  - `buildSubscriptionsServiceFake` (`:36-44`) is a typed subset of `SubscriptionsService` (`update`, `getById`, `setHasConfiguredAutomatchProgram`).
  - `setup` (`:46-62`) uses real `provideHttpClient` / `provideHttpClientTesting`, `provideRouter([])`, `provideNgxStripe`, and the real store.
- Describes and its (titles only, bodies not read):
  - `:64` activateSubscription. `:75` in-flight → `isLaunching` true. `:97` success → clears `isLaunching`, marks just-activated. `:113` failure → clears `isLaunching`, surfaces error. `:129` second launch while in flight → ignored.
  - `:144` updateSubscription failure. `:163` backend message → step and store error, subscription unchanged. `:179` no message → generic text. `:191` success → no step error, response stored.
  - `:205` stale save error. `:217` next success clears the error. `:233` validation text kept on update start.
- Sibling of the ticket's changed method: `updateSubscription` (used by `persistLeadPrice`) is covered at `:144-203`. No test covers `setUserLeadPrice`, `finalLeadPrice` or `displayPrice`.

**`auto-match-subscription.component.ts` (container)**
- Spec: `src/app/pages/auto-match-subscription/auto-match-subscription.component.spec.ts`
- Fakes:
  - `RouterFake` (`:227`) is `Mocked<Pick<Router,'navigate'>>`.
  - `subscriptionsService` is `Mocked<…>` (`:236`, `:255`); `analytics` is `Mocked<…>` (`:239`, `:262`).
  - Providers (`:307-341`): `Router`, `AutoMatchDataLayerService` = analytics (`:315`), `HelpersService`, `SettingsService`, `StripePaymentState`, `Subscription2StoreService`, `UserStore`, `SubscriptionsService`, `MatSnackBar`. Several are `useValue: {}`.
- Describes (titles only):
  - `:379` launch exit view selection. `:383`, `:393`, `:404`, `:412` cover leaving the wizard and not rendering the legacy view.
  - `:423` failed navigation releases leaving state (`:426`, `:448`, `:471`, `:500`).
  - `:530` coupon-club launch keeps the in-place view (`:533`).
- Nothing here covers the price-budget step.

**`components/auto-match-subscription-save-button/*.component.ts` (reference for launch path, not changed by the ticket)**
- Spec: `…save-button.component.spec.ts`. Describes `:171-399` pin the confirm dialog, `activateSubscription` called once on confirm, Stripe card wait, and the "no card" error (`:399`).
- I did not read its fakes.

**`auto-match-data-layer.service.ts`**
- Spec: none. It is faked as `useValue` in the container spec (`…component.spec.ts:315`).

**`auto-match-list/components/automatch-program-card/*.component.ts` (ISTL-6977 reference)**
- Spec: none.

**`core/interfaces/subscription.model.ts`**
- Spec: none (interface only). Fixtures with the custom-price fields are at `…component.spec.ts:197-198` and `…save-button…spec.ts:54-55`.

**Living specs citing these spec files** (`.claude/specs`)
- `auto-match-subscription.store.spec.ts`: `automatch-setup-wizard/spec.md:118,127,149,201`; `automatch-signup/spec.md:350,365`.
- `auto-match-subscription.component.spec.ts`: `automatch-setup-wizard/spec.md:41,76,88`.
- `auto-match-subscription-save-button.component.spec.ts`: `automatch-signup/spec.md:240,255,295,305,350`.
- `auto-match-subscription-confirm-launch-dialog.component.spec.ts`: `automatch-signup/spec.md:295`.
- `auto-match-subscription-target-area.component.spec.ts`: `automatch-setup-wizard/spec.md:160`.
- `with-lead-params` / `with-lead-sources` feature specs: no citations found.

#### e2e

#### E2E coverage for the ISTL-7858 setup step (read-only)

**Verified:** only one UI spec reaches the price-budget step, and it never touches the lead-price field. No test reaches the lead-price input, its label or helper, the priority copy, the Setup Summary price, or Leads/month.

**Page Object locators**
- `pages/auto-match/auto-match.page.ts:30` `wizardLocator` = `app-auto-match-subscription`.
- `pages/auto-match/auto-match.page.ts:35` `priceBudgetLocator` = `app-auto-match-subscription-price-budget`. This is the only selector from the ticket's list that a Page Object locates.
- `pages/auto-match/auto-match.page.ts:85` waits for `priceBudgetLocator` to be visible; `:88-91` `continueFromPriceBudget()` clicks the "Continue" button inside it.
- `pages/auto-match/auto-match.page.ts:33` "Save and launch AutoMatch" button, reached only after the price-budget step.
- `app-auto-match-subscription-lead-price`, `-leads-per-month`, `-summary-price-budget`, `-summary-preview`, `-priority`, `-monthly-budget`: no test reaches them (no Page Object or spec reference).
- "Lead price", "Minimum $", "Higher price" labels: no test reaches them (grep finds nothing in `pages/` or `tests/`).
- `data-testid` / `data-test*` on these components: none referenced anywhere in the e2e repo; the Page Object uses tag and role locators only.

**UI specs**
- `tests/ISTL/UI/Auto-Match/auto-match-smoke.spec.ts:16` `UI-AUTOMATCH-FLOW-01` (tags `@UI-AUTOMATCH-FLOW-01`, `@user`, `@ui-smoke`; Desktop Chrome only, `:9-14`). Path: log in as a fresh registered user, open `/auto-match`, start setup, pick Texas and the first county, continue through target area and lead parameters, click Continue on price-budget without editing it (`:36`), fill a test card and launch. Asserts only that the active program card or `app-subscription2-view` is visible after launch (`:39-42`). It does not assert any price, budget or priority value.

**Feature flag**
- `data/ab-features.ts:31-36` `lockLeadPrices` = `lock-lead-prices` (variants default, variation_1, variation_2). No test references it (grep finds only the definition).

**Test-id vocabulary**
- `scripts/test-id-registry.json:3` grammar `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.
- `scripts/test-id-registry.json:30` domain `AUTOMATCH` (the fit for this ticket); `:23` domain `SUBSCRIPTION` (the API side).
- `scripts/test-id-registry.json:33` groups list starts `CREATE, READ, LIST, UPDATE, DELETE, ACTION, SEARCH, …` (the rest not re-read; `FLOW` is the group in use by `UI-AUTOMATCH-FLOW-01`, `:1907`).

**API client (arranging subscription data)**
- `utils/clients/http/ispeedtolead/routes/api/subscriptions/subscriptions.ts:104` `createSubscriptionPrice` → `POST /api/subscriptions/price` (`:250-263`); body type `CreateSubscriptionPriceBody` at `requests.ts:208-249`, wrapped by `CreateSubscriptionPriceRequest` at `requests.ts:255-257`.
- `requests.ts:242-245` `CreateSubscriptionPriceBody` carries `use_custom_price`, `custom_price`, `base_lead_price`, `final_lead_price`.
- `subscriptions.ts:176` `updateSubscription` → `PATCH /api/subscriptions/:id`; body `UpdateSubscriptionBody` at `requests.ts:76`, which has `final_lead_price` (`:102`) but no `use_custom_price` or `custom_price` in the lines read.
- `subscriptions.ts:160` `createSubscription` → `POST /api/subscriptions` (comment `:54-56` says "unused for now"), body `CreateSubscriptionRequest` at `requests.ts:~160`.
- `subscriptions.ts:129` `getSubscriptionById` → `GET /api/subscriptions/id/:id`; `subscriptions.ts:144` `getMySubscriptions` → `GET /api/subscriptions/user-list`.
- Fields no body type has, in the lines read: any lock flag for a custom price (no `locked`-style field seen in `requests.ts:76-105` or `208-249`). `SubscriptionResponse` field coverage was not checked.
- Existing usage: `tests/ISTL/API/crud/subscriptions/charge-fpm-subscription.spec.ts:87` sets `final_lead_price: 100` (API spec, not run locally per `rules/e2e-repo.md`).

**Limits**
- The `lockLeadPrices` flag and the `UpdateSubscriptionBody` / `CreateSubscriptionPriceBody` field lists were read partially; the lines not read were not checked.
- The UI spec runs only on stage through its CI; local runs are the user's choice.
