## round 1 · 2026-10-21T17:10:20+03:00 · tree f5a95daa7f0dc855acf9bdfac4addfc26a9be26b · panel

## Review (panel · 10 dimensions · bundle-based · + CodeRabbit)

CodeRabbit: `READY: coderabbit — 1 findings (0 critical, 0 major, 1 minor or less)`

### 🟡 Non-blocking (optional — recorded, fixed only if the gate picks it; NOT adversarially refuted)
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts:121` — Continue у режимі штатів перевіряє лише наявність counties, а не придатного штату. Активна програма зі states: [''] і counties: [c1] проходить крок Target Area. → У цьому раунді гілку ZIP-режиму переведено на usableGeoValues(sub.zips), а гілка штатів і далі дивиться тільки на `counties.length`. Живе правило (automatch-pause-resume «Usable target area follows the backend matching rule») каже, що одні лише counties не рахуються. Отже, програма, яку картка позначає «No target area selected», через кнопку «Add target area» відкриває цей крок, і Continue пускає далі без жодної зміни: geo так і лишається непридатною. Сценарії R3 вимагають цього лише для ZIP-режиму, тому це прогалина, а не порушений критерій. → **failing input:** subscription() = { active: true, active_zips: false, states: [''], counties: [c1], zips: [], top_cities: null }; користувач тисне Continue на кроці Target Area -> setCurrentStepError(null) і goToNextStep() викликано, помилки кроку немає → **fix:** У гілці штатів вимагати також `usableGeoValues(sub?.states).length > 0` (або `hasUsableGeo(sub)`) і показувати selectCounty, якщо придатного штату немає. _[correctness]_
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-checkbox/auto-match-subscription-checkbox.component.ts:22` — Контрольований чекбокс одразу повертає DOM до старого стану. Для джерел, де стан оновлюється лише після відповіді PATCH, клік візуально нічого не змінює, поки триває запит. → `onChange` викликає emit, а потім пише `input.checked = this.checked()`. Значення input ще старе, бо батьківський стан не перерендерився. Для states-counties, params і confirm-launch батько оновлює стан синхронно, і наступний CD ставить нове значення, тож там усе гаразд. Але `AutoMatchSubscriptionSourcesComponent.toggleSource` лише викликає `store.updateSubscription`, а `selectedSources` рахується з `subscription()`, тобто змінюється тільки після відповіді HTTP. До цієї зміни нативний чекбокс перемикався одразу, тепер він повертається назад і перемикається лише після відповіді. На повільній мережі це виглядає як клік, що не спрацював, і провокує повторні кліки (switchMap скасує попередній запит і надішле той самий payload). → **failing input:** Крок Sources, PATCH /api/subscriptions/:id відповідає із затримкою 2 с; користувач клікає непозначене джерело -> чекбокс одразу лишається непозначеним і позначається лише через 2 с → **fix:** Повертати DOM лише тоді, коли зміну справді відхилено (наприклад, батько повідомляє про відмову, або повертати після CD через afterNextRender, якщо checked() не змінився). Інший варіант: зробити оптимістичний локальний стан у SourcesComponent, як у states-counties. _[correctness]_
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-checkbox/auto-match-subscription-checkbox.component.ts:20` — Небезпечний каст `event.target as HTMLInputElement` і метод `onChange` без `protected` → typescript.md забороняє непідтверджені касти (`as X` лише коли звуження доведене). `event.target` типізований як `EventTarget | null`, тож каст нічим не підтверджений. Обробник шаблону не `protected`, хоча в сусідніх компонентах diff (automatch-program-card) обробники шаблону оголошені `protected`. → **fix:** Передати елемент із шаблону (`#cb` + `(change)="onChange(cb)"` з типом `HTMLInputElement`) або звузити через `instanceof HTMLInputElement`. Зробити `onChange` `protected`. _[rules-conformance]_
- `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.spec.ts:90` — formLoad читається через `as unknown as { formLoad: () => boolean }` — зайвий обхідний каст замість публічного поля → У компоненті `formLoad = signal(false)` публічний (subscription2-admin.component.ts:55), каст до unknown у typescript.md заборонений і приховує дрейф типу. До того ж стан лоадера вже перевіряється через DOM (data-testid subscription-admin-loader), тож утвердження formLoad() дублює це, а спека читає внутрішній стан. Також `mockReturnValue(null as never)` для MatDialog.open — неповноцінна заглушка. → **fix:** Прибрати каст (admin.formLoad() напряму) або покладатися лише на DOM; для dialog.open повертати типізований DialogRef-stub. _[rules-conformance, spec-quality]_
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:758` — Багаторядковий JSDoc-блок на `updateTargetArea` повторює те, що видно з коду → angular-conventions.md (WHY, не WHAT): віддавати перевагу одному стислому рядку про причину. Блок із 5 рядків частково переказує логіку (isLive, перевірка hasUsableGeo, збереження чернетки). Те саме для 2-рядкового JSDoc `resyncFromStored` у states-counties.component.ts. → **fix:** Скоротити до одного рядка з причиною: активна/запланована програма не зберігається без придатного geo, бо бекенд поверне 400. _[rules-conformance]_
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.html:156` — Кнопка «Add target area» повторно використовує BEM-модифікатор `--fix`, що означає виправлення оплати → scss-bem.md: модифікатор має описувати стан або варіант елемента. `--fix` у картці означає «Fix Payment», тож другий семантично інший CTA ділить із ним модифікатор. Стилі змінювати в майбутньому для однієї з кнопок неможливо без впливу на іншу. → **fix:** Додати власний модифікатор (наприклад `--add-target-area`) або загальніший `--attention`, якщо стиль має бути спільним. _[rules-conformance]_
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-states-counties/auto-match-subscription-states-counties.component.spec.ts:45` — Спек керує компонентом через публічні методи (`showStateByName`, `toggleCounty`, `resyncFromStored`, `geoChanged.subscribe`), а не через DOM → tdd-bdd.md вимагає black-box спеків: запити за роллю або `data-testid`. Три з чотирьох тестів викликають внутрішні методи й читають сигнали (`selectedCountyIds`, `selectedSummary`), тож рефакторинг цих методів зламає тести без зміни поведінки. Лише останні два тести ходять через `.ams-checkbox__input`. → **fix:** Перевести перші два сценарії на DOM: клік по чекбоксу county, перевірка стану input і наступного емітованого `geoChanged`. _[rules-conformance]_
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.spec.ts:296` — Справжній зв'язок «відхилений save → resyncFromStored()» (onGeoChanged) не покритий жодним спеком → У setup шаблон кроку замінено на '' і imports: [], тож геo-компонент не рендериться. Гілка `if (!saved) this.geoComponent()?.resyncFromStored()` (target-area.component.ts:93-96) жодним тестом не виконується. Якщо видалити цей виклик, жоден спек не впаде. Тест states-counties:289 сам емулює цей зв'язок у спеку (`cmp.geoChanged.subscribe(() => cmp.resyncFromStored())`), тобто сертифікує зв'язок, який написав сам спек, а не продакшн-код. → **failing input:** Видалити `this.geoComponent()?.resyncFromStored()` у onGeoChanged — усі спеки лишаються зеленими. → **fix:** Додати спек зі справжнім дочірнім geo-компонентом (або з typed-stub із viewChild), де updateTargetArea повертає false, і перевірити, що resyncFromStored викликано, а при true — не викликано. _[spec-quality]_
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-states-counties/auto-match-subscription-states-counties.component.spec.ts:289` — Тест «checkbox знову checked після відхилення» сам підписує resyncFromStored на geoChanged, а перші два тести б'ють по публічних методах, а не по DOM → Зв'язок «geoChanged → resync» створює сам спек (рядок 289), тому тест сертифікує власний wiring. Тести на рядках 253-280 керують компонентом через showStateByName/toggleCounty/resyncFromStored, а не через DOM. Фейк CitiesService (рядок 240) — `useValue` з `vi.fn()` без типу Pick<CitiesService,'getCounties'>, може тихо розійтися з реальним сервісом. Назви без Given/When/Then і без `Scenario:` describe, тож ac-specs.ts не знайде їх за заголовком сценарію. → **fix:** Типізувати фейк як Pick<CitiesService,'getCounties'>, перейменувати describe/it у форму Scenario/When/Should, а wiring перевіряти на рівні батьківського кроку. _[spec-quality]_
- `src/app/pages/auto-match-subscription/auto-match-subscription.component.spec.ts:247` — Новий параметр setupComponent(options.user) ніде не використовується, нова гілка requestedStep === 'target-area' без тесту → У диф спека змінено лише setup: додано `options: { user }`, але жоден виклик його не передає. Додана в auto-match-subscription.component.ts гілка `requestedStep === 'target-area'` → setCurrentStep(TARGET_AREA) не має сценарію й тесту. Мертва зміна фікстури створює видимість покриття. → **failing input:** Видалити гілку `else if (requestedStep === 'target-area')` у конструкторі компонента — спеки лишаються зеленими. → **fix:** Або додати тест (query-параметр step=target-area → рендериться крок target-area), або прибрати невикористаний options. _[spec-quality]_
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.spec.ts:259` — Фейк AutoMatchSubscriptionStore — літерал без типу (не Mocked/Pick/satisfies), коментар каже «typed-subset» → Об'єкт store зібрано вручну й передано через useValue без прив'язки до типу реального стору. Перейменування чи зміна сигнатури (наприклад, updateTargetArea, setCurrentStepError) не зламе компіляцію спека. Те саме в auto-match-subscription-summary.component.spec.ts:378, де у шапці теж заявлено «typed-subset fake». → **fix:** Типізувати як `Pick<InstanceType<typeof AutoMatchSubscriptionStore>, ...>` або `satisfies Partial<...>`. _[spec-quality]_
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-zips/auto-match-subscription-zips.component.spec.ts:44` — buildSubscriptionsServiceFake названо «Typed subset of the real service», але нічого не типізовано; `refuse()` кидає звичайний об'єкт замість HttpErrorResponse → Фейк повертає літерал з vi.fn без Pick<SubscriptionsService,...>, тож дрейф сигнатур update/getById не буде піймано. Помилка в refuse() — плоский {status,error}, а не HttpErrorResponse (як у admin-спеку), тобто форма помилки може розійтися з реальним HTTP-шаром. Той самий патерн дубльовано в summary-geo spec (рядок 40). → **fix:** Типізувати фейк через Pick<SubscriptionsService,'update'|'getById'|'setHasConfiguredAutomatchProgram'>, а помилку будувати через new HttpErrorResponse. _[spec-quality]_
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary-geo/auto-match-subscription-summary-geo.component.ts:9` — CodeRabbit (minor): Route the summary-sheet removals through `store.updateTargetArea`. → This PR adds `updateTargetArea` as the client-side guard against an empty target area on a live program. The Target Area step uses it. `removeState` and `removeCounty` still call `store.updateSubscription` directly, so they skip that guard. Example: an active program has one state. When the user removes that state from the summary sheet, the client sends the request and the backend refuses it. The user then sees the generic `store.error()` message. The user does not see the `activeProgramNeedsTargetArea` or `scheduledProgramNeedsTargetArea` step message. The backend still rejects the save, so no data is lost. The impact is inconsistent feedback and an extra failed request. Before you apply this change, confirm that the summary sheet shows `currentStepErrorMessage`. If it does not, the refusal message will not be visible there. → **fix:**    removeState(stateId: string): void {
     const sub = this.store.subscription();
     const counties = (sub?.counties ?? []).filter(c => c.state_id !== stateId);
     const states = (sub?.states ?? []).filter(s => s !== stateId);
 
-    this.store.updateSubscription({
-      data: [
-        { key: 'states', value: states },
-        { key: 'counties', value: counties.map(c => c._id) },
-      ],
-      recalculatePrice: true,
-    });
+    this.store.updateTargetArea({ states, countyIds: counties.map(c => c._id) });
   }
 
   removeCounty(county: ICounty): void {
     const sub = this.store.subscription();
     const counties = (sub?.counties ?? []).filter(c => c._id !== county._id);
     const states = (sub?.states ?? []).filter(s => counties.some(c => c.state_id === s));
 
-    this.store.updateSubscription({
-      data: [
-        { key: 'states', value: states },
-        { key: 'counties', value: counties.map(c => c._id) },
-      ],
-      recalculatePrice: true,
-    });
+    this.store.updateTargetArea({ states, countyIds: counties.map(c => c._id) });
   } _[coderabbit]_

### 🟣 Pre-existing (not caused by this diff — fix in this ticket or drop)
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-states-counties/auto-match-subscription-states-counties.component.ts:137` — effect() пише сигнал: localStates/localCounties синхронізуються з input-ів через effect(() => this.localStates.set(this.formStates())), а не через linkedSignal → rules/async-signals.md прямо забороняє effect, який пише інший сигнал. Цей патерн з'явився до цього диффу, але раунд на нього спирається: новий resyncFromStored() (рядки 173-176) існує саме тому, що відмовлене збереження не змінює formStates/formCounties, тож ефект синхронізації не перезапускається. Поведінкового дефекту у r3 немає, бо resync імперативний і синхронний, проте два шляхи запису (effect плюс ручний resync) в одні й ті самі локальні сигнали ускладнюють міркування про стан. → **fix:** Замінити пару signal + effect на linkedSignal({ source: this.formStates, computation: s => [...s] }) (аналогічно для counties), а resyncFromStored залишити як явний .set() зі збереженого значення для випадку відмовленого збереження. _[rxjs-signals]_

### Dimensions clean
- security, a11y, ui-parity, spec-tamper, spec-delta, requirements


## round 2 · 2026-10-21T17:55:20+03:00 · tree 5a05c1ec8f923c046c71f4ff35846f6aeeb5c028 · reviewer
Дельта f5a95daa..5a05c1ec (раунд виправлень 3: target-area, sources, program-card spec).

### Repro re-check
- `auto-match-subscription-target-area.component.ts:121` — fixed: states [''] + counties → selectCounty, goToNextStep не викликано; контроль ['AZ'] іде далі (spec :92-125).
- `auto-match-subscription-checkbox.component.ts:22` — fixed для одиночного кліку: оптимістичний набір у SourcesComponent, відмова BE знімає позначку (sources spec :72-109).
- `automatch-program-card.component.spec.ts:207` — fixed: 4 сценарії GEO червоні на origin/main (red-proof PROVED).

### Blocking
- 🔴 `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:36` — toggleSource рахує next від store.selectedSources(), а показано shownSources(): друге перемикання під час PATCH (клавіатура, Space) робить протилежне видимому; інше джерело губить перший клік — fix: `const current = this.shownSources();`
- 🔴 `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:30` — optimisticSources ніколи не скидається, а shownSources вмикає його за спільним store.isLoading(): після відмови BE будь-який наступний запит кроку (lead-параметр, Next) знову показує відхилене джерело позначеним — fix: скидати оптимістичний стан, коли запит завершився (effect на !isLoading → set(null) через untracked)

### Non-blocking (2)
- sources spec :36 — фейк service не типізований (Pick<SubscriptionsService, …>).
- sources spec :31 — `as unknown as ISubscription` у фабриці.

### Pre-existing
- 🟣 `auto-match-subscription.store.ts:325` — один updateSubscription через switchMap: PATCH lead-параметра скасовує PATCH джерел. Не чіпаємо (мінімальний обсяг).

### Settled
- spec-tamper: CHANGED subscription2-view / card / target-area specs — setup moved, no assertion lost → accept.
- unit-red: UNPROVEN AC5 — лише контрольний тест (states ['AZ'] іде далі), зелений на базі за задумом; власні сценарії критерію червоні на origin/main → прийнято.
- fix-scope DRIFT: sources .ts/.html/.spec — дозволена альтернатива пункту own (оптимістичний стан у SourcesComponent), частина виправлення.
- dev-conflicts: target-area .ts/.spec — розв'язується в merge-коміті на /dev-merge.

## round 3 · 2026-10-21T18:07:24+03:00 · tree bf339ebe32277a0cc5c9bde50c228759a2629ab6 · reviewer
Дельта 5a05c1ec..bf339ebe (раунд виправлень 4: sources .ts + spec).

### Repro re-check
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:36` — fixed: toggleSource рахує від shownSources(); друге натискання під час PATCH знімає позначку, інше джерело надсилає обидві зміни.
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:30` — fixed: optimisticSources скидається після відповіді/відмови; наступний запит іншого контролу не повертає позначку.

### Blocking
- 🔴 `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:45` — effect() пише в інший сигнал (optimisticSources.set(null)) — порушення rules/async-signals.md:13; підхід продиктовано текстом fix-list round 4 — fix: linkedSignal({ source: store.isLoading, computation: (loading, prev) => loading ? (prev?.value ?? null) : null }), прибрати constructor/effect/untracked

### Non-blocking (2)
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:62` — шлях гостя: optimistic лишається старим, видимий лише якщо isLoading стане true (submitGuestFlow), поки крок змонтовано; низький ризик.
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:40` — теоретичний перехід true→false→true без CD; шляху в коді не знайдено.

### Pre-existing
- 🟣 store.ts:325 switchMap (вже записано) · 🟣 sources.html:19 hasNoSources() від store, не від shownSources().

### Settled
- spec-tamper: CHANGED subscription2-admin.spec — setup moved, no assertion → accept.
- unit-red: UNPROVEN AC5 — sources spec поза spec map AC5, red-proof не бачить нових тестів; спек-автор прогнав 3 нові тести червоними на перевірках через fe-check test → прийнято.
- dev-conflicts: target-area .ts/.spec — /dev-merge.

## round 4 · 2026-10-21T18:21:51+03:00 · tree ab0c2aa208f3b318db9e3aaebd2277e96c71cfab · reviewer
Дельта bf339ebe..ab0c2aa2 (раунд виправлень 5: effect → linkedSignal; Check змінив shownSources на optimisticSources() ?? store.selectedSources()).

### Repro re-check
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:45` — fixed: effect/untracked/constructor прибрано, linkedSignal від store.isLoading.
- раунд 4 (друге натискання під час PATCH; відмова, потім запит іншого контролу) і раунд 3 (клік видно одразу; відмова знімає) — fixed для авторизованого користувача.

### Blocking
- 🔴 `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:34` — у гостя оптимістичний набір лишається назавжди і перекриває store: гостьова гілка updateSubscription не чіпає isLoading, крок живе весь візард ([class.hidden]); shownSources більше не залежить від isLoading, тож пізніші зміни sources (Summary «Include all») не видно, а наступний клік мовчки їх відкочує — fix: читати linkedSignal завжди, показувати лише поки йде запит: computed(() => { const optimistic = this.optimisticSources(); return this.store.isLoading() && optimistic ? optimistic : this.store.selectedSources(); })

### Non-blocking (1)
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:30` — скидання linkedSignal потребує читання між isLoading false і true; синхронного шляху без рендера не знайдено.

### Settled
- spec-tamper CLEAN · unit-red: regression not written для round 5 — чистий рефакторинг, 6 тестів тримають поведінку.
- scan left: tsc advisory unused у subscription2-view.component.ts (не наш код у цьому раунді) — лишаємо.
- dev-conflicts: target-area .ts/.spec — /dev-merge.
- 🔵 UI-AUTOMATCH-UPDATE-04 червоний у suite (прогін чекав heavy lock іншого тікета), повторний одиночний — зелений; дельта ZIP-поля не чіпала → flake

## round 5 · 2026-10-21T18:34:35+03:00 · tree c82a57877a90dc0ac5631a9989b022ca1847d434 · reviewer
Дельта ab0c2aa..c82a578 (раунд виправлень 6: shownSources показує оптимістичний набір лише поки йде запит + гостьовий тест).

### Repro re-check
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:34` (гість, «Include all», клік SMS) — fixed; повторно простежено входи раундів 3–5 — усі fixed, effect у файлі нема.

### Blocking
Немає.

### Non-blocking (3)
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:29` — коментар «resets once loading ends» неточний для гостя (набір приховує умова, не скидання).
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:36` — у гостя isLoading true лише під час реєстрації на Payment; крок Sources тоді прихований — недосяжно.
- sources spec setupGuest — нетипізований фейк service, як і в наявному setup().

### Settled
- spec-tamper: CHANGED sources.spec — setup moved, no assertion; гостьовий тест доданий спек-автором до фіксу → прийнято.
- unit-red: UNPROVEN AC5 — sources spec поза spec map AC5; прогін спек-автора: гостьовий тест червоний до фіксу → прийнято.
- dev-conflicts: target-area .ts/.spec — /dev-merge.
