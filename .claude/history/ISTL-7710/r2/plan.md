## Plan: ISTL-7710 · раунд r2 (QA-повернення) — touchstart у директиві preload-on-intent

### Scope
- Files to modify:
  - `src/app/shared/directives/preload-on-intent.directive.ts` — додати `touchstart` (passive) до pointerenter/focus
  - `src/app/shared/directives/preload-on-intent.directive.spec.ts` — RED-спеки на touchstart і на passive-реєстрацію
  - e2e (гілка `feature/ISTL-7710-route-preloading-tiered-network-role` у `e2e-tests/.worktrees/ISTL-7710/`, worktree перестворює `e2e.sh setup ISTL-7710` — `rules/e2e-repo.md:149`): `tests/ISTL/UI/LeadFeed page/route-preloading.spec.ts` (новий `UI-LEADFEED-PERF-14`, крок touchstart у `UI-LEADFEED-PERF-08`), `pages/main-menu/main.menu.ts` (метод touch-наміру на пункті), Subsystem Map LeadFeed UI (їхній pre-commit hook)
- Files to read for context:
  - `src/app/core/preloading/flag-based-preloading.strategy.ts:78-91` — `preloadRoute`: `registry`, `started` (один раз на маршрут), `networkMode() === 'none'` (Data Saver / 2g), гість, роль — усі гейти живуть тут, директива їх не дублює
  - `src/app/core/components/sidebar/sidebar-menu/sidebar-menu.component.html:98-110` — `a.sidebar-menu-nav-item[routerLink]` обгортає `app-sidebar-menu-item`; саме на цьому `<a>` висить директива
  - `src/app/core/hammer-gestures.plugin.ts:49-51, 53-54` — Hammer-плагін бере лише жести; `touchstart` іде в `DomEventsPlugin`
  - `node_modules/@angular/core/fesm2022/_debug_node-chunk.mjs:16356` (`ɵɵlistener(eventName, listenerFn, eventTargetResolver)`) і `:8254` (`renderer.listen(target, eventName, wrappedListener)` без options) — host-binding в Angular 22 не вміє `passive`
  - `node_modules/@angular/core/types/_debug_node-chunk.d.ts:3992, 4008-4012` — `Renderer2.listen(…, options?: ListenerOptions { capture, once, passive })`; `platform-browser/fesm2022/_dom_renderer-chunk.mjs:682-694 → :84-86 → :26-28` — options доходять до `element.addEventListener`
  - `src/app/shared/ui/tooltip/tooltip.directive.ts:132`, `src/app/shared/ui/table/istl-table.component.ts:174` — прецеденти passive-слухачів у проєкті
  - `.claude/history/ISTL-7710/r1/scenarios.md:132-139`, `r1/verify.md:147-184` — як PERF-08/11/12 доводили hover/focus; `r1/plan.md:62` — файл e2e-тестів і хелпер network-recorder
- Acceptance criteria:
  - AC1 «Фон на /leads: лише tier 1/2, після idle; Data Saver — нуль» → already true: `UI-LEADFEED-PERF-07/08` на e2e-гілці, r1 verify PASS; 0.35–0.41 MB замість ~0.5–1 MB — вирішено на Research-гейті як економія, не регрес (research.md:148), цей раунд не чіпає стратегію
  - AC2 «/leads → MyCRM без запиту JS-чанка» → already true: `UI-LEADFEED-PERF-10` (r1 verify.md:147 PASS), маршрути й tier-прапорці не змінюються
  - AC3 «Hover на пункті без прапорця тягне чанк один раз» → this round: `preload-on-intent.directive.ts` — touchstart (passive) як третій тригер того самого `onIntent()`; ★ `UI-LEADFEED-PERF-11` (існуючий), touchstart — підкритерій `AC3*` (опис крок 2, ticket.md:71; QA TC-REQ-16.1)
  - AC4 «Tab-фокус теж запускає preload, AXE без нових помилок» → already true: `UI-LEADFEED-PERF-12` (r1 verify.md:183), AXE — ручна перевірка 🟤 прийнята в r1 (verify.md:184); diff не додає DOM/ARIA
  - AC5 «Admin-група: 404 не-admin, 58 екранів admin, /lead-hub» → later: крок 3 «optional — needs a product decision» (ticket.md:77), рішення нема (research.md:60); поза цим раундом за Research-гейтом
  - AC6 «lint і test зелені, є spec стратегії» → every commit: `fe-check.sh ISTL-7710 gate` наприкінці Implement (tsc · lint · suite · build); `flag-based-preloading.strategy.spec.ts` існує з r1
- Out of scope (вирішено на Research-гейті, не планувати): пункт «CRM Integration» (`sidebar-main-menu.ts:145-149`, ISTL-7815 з main) · Datadog RUM (`main.ts:13`, `environment.dev.ts:25`, ISTL-7745 з main) · трафік нижче AC1 · Kanban drag без підтвердження (`my-leads.component.ts:1396-1427`, поведінка як раніше; правка тексту FE-IMPACT — справа `/dev-push`) · legacy `header` без директиви (не рендериться) · хости директиви (sidebar, sidebar-submenu, header-new) — жодного файлу компонентів не чіпаємо.

### Steps
#### AC3 — Hover на пункті без прапорця тягне чанк один раз
1. Додати passive-слухач `touchstart` — `src/app/shared/directives/preload-on-intent.directive.ts` — `host` лишає `(pointerenter)` і `(focus)` (`:12`); для touchstart `inject(ElementRef<HTMLElement>)` + `inject(Renderer2).listen(el, 'touchstart', () => this.onIntent(), { passive: true })` у конструкторі, повернену функцію відписки віддати `inject(DestroyRef).onDestroy(...)`. Один рядок WHY-коментаря: host-binding Angular 22 не приймає listener options (`_debug_node-chunk.mjs:8254`). Жодного `preventDefault`, жодного `window`/`document`, без Hammer (`hammer-gestures.plugin.ts:49-51` touchstart туди й не потрапляє). Doc-коментар директиви (`:9`) — «pointer, touch or keyboard intent».
2. Розширити спек — `src/app/shared/directives/preload-on-intent.directive.spec.ts` — у тому ж файлі, тими ж `renderLink` / `StrategyFake` (`:8`, `:47-62`): (a) `new Event('touchstart')` на `control` → `preloadRoute` один раз із `FOO_ROUTE`; на `go` з `[routerLink]="null"` → лічильник не росте; (b) `vi.spyOn(EventTarget.prototype, 'addEventListener')` ДО `render`, після — виклик `('touchstart', expect.any(Function), expect.objectContaining({ passive: true }))`; `vi.restoreAllMocks()` в `afterEach`, щоб шпигун не витік у сусідні спеки. Існуючі `it` (`:66-122`) не чіпати.
#### e2e
3. e2e-author — `e2e.sh setup ISTL-7710` (worktree після `/dev-close` знесено; гілка запушена) → у `tests/ISTL/UI/LeadFeed page/route-preloading.spec.ts` новий `UI-LEADFEED-PERF-14` (та сама сесія wholesaler на `/leads`, той самий network-recorder, що й PERF-11): `touchstart` через `locator.dispatchEvent('touchstart')` на `buildOptionLocator('DealSpeed')` (`main.menu.ts:37-41`; подія спливає до `a[routerLink]`, `sidebar-menu.component.html:98`) — не `tap()`, бо tap породжує click і навігацію, а треба «до кліку». Метод Page Object `MainMenu.touchOption(name)` (у спеку сирих селекторів не буває). У `UI-LEADFEED-PERF-08` — другий крок touchstart після hover-кроку. Subsystem Map LeadFeed UI reconciled у тому ж коміті.

### Decisions
- `Renderer2.listen(..., { passive: true })` замість `fromEvent` / сирого `addEventListener` — йде через Angular `EventManager` (zone, cleanup-функція, типізований `ListenerOptions`), не торкається `document`; `fromEvent` (прецедент `tooltip.directive.ts:132`) працював би так само, але потребує `takeUntilDestroyed`. · Альтернатива нічого не міняє для користувача.
- Глобальний `__zone_symbol__PASSIVE_EVENTS = ['touchstart']` (`zone.js:1356, 1409`) відкинуто — зробив би passive КОЖЕН touchstart у застосунку (Kanban drag Syncfusion, Hammer-жести, ckeditor): їхній `preventDefault` став би мовчазним no-op. У `src/` цього прапора нема (grep 0).
- ★ для AC3 лишається існуючий `UI-LEADFEED-PERF-11` (INHERITED: текст AC3 — hover, він уже доведений); touchstart — підкритерій `AC3*`, який тримає AC3 червоним, поки PERF-14 не PASS. · Зробити PERF-14 зіркою означало б переписати заголовний тест під те, чого в AC3 нема.
- Data Saver для touch — крок у `UI-LEADFEED-PERF-08`, не окремий тест: та сама сесія з `saveData=true`, гейт один і той самий (`strategy.ts:83`), один файл менше. · Окремий тест подвоїв би setup.
- Passive доводиться unit-шпигуном на реєстрації (`addEventListener` з `{ passive: true }`): jsdom не покаже скрол-поведінку, а директива не кличе `preventDefault`, тож інший спостережуваний слід відсутній; у браузері passive видно лише як відсутність Chrome `[Violation] non-passive … touchstart` — рядок консолі, не критерій.
- Touch у e2e — `dispatchEvent('touchstart')` на проєкті Desktop Chrome (без `hasTouch`), як це зробила QA у TC-REQ-16.1; реальний tap на пристрої дає `pointerenter` + `touchstart` поспіль, другий виклик — no-op через `started` (`strategy.ts:82`) — це доводить другий крок PERF-14 (повторний touchstart + pointerenter → 0 чанків).

### Risks
- На реальному touch-пристрої `pointerenter` вже спрацьовує перед `pointerdown`, тож touchstart практично не дає ранішого моменту — вимога тікета виконується, подвійного завантаження нема (`strategy.ts:79-89`) → другий крок PERF-14 це фіксує.
- Шпигун на `EventTarget.prototype.addEventListener` під zone.js обгортає вже пропатчену функцію — працює, але лише якщо встановлений до `render` і знятий після → `afterEach(vi.restoreAllMocks)`.
- e2e-гілка на origin, worktree знесено: якщо `e2e.sh setup` не знайде гілку — драйвер verify веде PERF-14 руками через `playwright-cli` (`dispatchEvent`), e2e-author пише тест із її відновлення.
- `UI-LEADFEED-PERF-12` флейкав у r1 (setup timeout `waitForLeadsListResponse`, verify.md:162) → повторний прогін наодинці, не правка тесту.

### Measurement
measure: n/a — один слухач подій у вже наявній директиві (десятки байтів у initial), жодного маршруту, `index.html`, `main.ts` чи модуля не торкаємось.

### BDD Scenarios + Spec map

Сценарії і spec map → work/ISTL-7710/scenarios.md

### Open questions (block implementation until answered)
- [x] **Вирішено на plan gate 2026-10-28 — Passive, поза host (рекомендований шлях).** Було питання до Dmytro Ovcharenko (reporter): крок 2 опису (ticket.md:71, 2026-09-29) каже «on pointerenter / touchstart (passive) / focus … host bindings through host». В Angular 22 ці дві частини несумісні для touchstart: host-binding не приймає listener options (`ɵɵlistener(eventName, listenerFn, eventTargetResolver)`, `_debug_node-chunk.mjs:16356`; `renderer.listen(target, eventName, wrappedListener)` без options, `:8254`), тож слухач через `host` буде non-passive. Рекомендую залишити «passive» і повісити лише touchstart через `Renderer2.listen(el, 'touchstart', …, { passive: true })` всередині директиви (pointerenter/focus лишаються в `host`; native event, без Hammer — як просить опис). Альтернатива — буква «through host»: `host: { '(touchstart)': 'onIntent()' }` без passive. Що бачить користувач: в обох варіантах дотик до пункту меню тягне чанк однаково; різниця — на телефоні при свайпі по sidebar у варіанті з `host` Chrome чекає наш обробник перед стартом скролу й пише в консоль `[Violation] Added non-passive event listener to a scroll-blocking 'touchstart' event` на кожен пункт меню; у рекомендованому варіанті скрол стартує одразу, консоль чиста. Без відповіді план іде рекомендованим шляхом як відхилення від літери опису.

## Brief

- **Orientation:** `work/ISTL-7710/research.md` — `digest` (що затвердили на Research) · `user-context` (рішення: спершу фікс touchstart; CRM Integration, Datadog, трафік, Kanban, legacy header — поза раундом).
- **Binding rules:** `.claude/rules/angular-conventions.md` · `.claude/rules/async-signals.md` · `.claude/rules/forms-data.md` (`**/*.ts`) · `.claude/rules/tdd-bdd.md` · `.claude/rules/e2e-repo.md` (PERF-14, PERF-08).

### Index
- `src/app/shared/directives/preload-on-intent.directive.ts:12` — host-слухачі (pointerenter, focus; touchstart нема)
- `src/app/shared/directives/preload-on-intent.directive.spec.ts` — наявний unit-спек директиви
- `src/app/core/preloading/flag-based-preloading.strategy.ts:78-91` — `preloadRoute`: `started` (раз на маршрут), `networkMode() === 'none'`
- `src/app/core/components/sidebar/sidebar-menu/sidebar-menu.component.html:98-110` — `a.sidebar-menu-nav-item[routerLink]` з директивою
- `src/app/shared/ui/tooltip/tooltip.directive.ts:132` · `src/app/shared/ui/table/istl-table.component.ts:174` — прецеденти passive-слухачів

### Тести поруч
- Unit: `src/app/shared/directives/preload-on-intent.directive.spec.ts` — `:64` describe `PreloadOnIntentDirective`; `:66` pointerenter + focus → `FOO_ROUTE`; `:83` null-лінк; `:94` /nowhere; `:107`/`:115` відносні маршрути. Фейки: `FlagBasedPreloadingStrategy` → `Mocked<{ preloadRoute }>` (`:8`, `:27`, `:48`, `useValue` `:33`/`:54`); `ActivatedRoute` — літерал (`:35-41`, `:56-58`); реальні `provideRouter`, `RouterLink`, `matchRoute`; `render`/`screen` з `@testing-library/angular` (`:3`). Сусіди: `src/app/core/preloading/flag-based-preloading.strategy.spec.ts`, `src/app/core/preloading/match-route.spec.ts`.
- e2e (гілка тікета в `e2e-tests/.worktrees/ISTL-7710/`, `e2e.sh setup ISTL-7710`): `tests/ISTL/UI/LeadFeed page/route-preloading.spec.ts` — `UI-LEADFEED-PERF-07…13`; Page Object `pages/main-menu/main.menu.ts:23,37-41` (`//app-sidebar`, `buildOptionLocator`). У main жоден UI-спек не торкається директиви чи header-компонентів.
