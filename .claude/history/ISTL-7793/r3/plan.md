## Plan: ISTL-7793 · AutoMatch: active programs can lose their target area and look "Cancelled" — раунд 3 (повернення QA)

### Scope
- Files to modify:
  - `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts` (`geoLabel`, :103-113), `.html` (:77, :293 — `data-testid`), `.spec.ts`
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-zips/auto-match-subscription-zips.component.ts` (:23-25), `.spec.ts`
  - `src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary-geo/auto-match-subscription-summary-geo.component.ts` (:64), `.spec.ts`
  - `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts` (:54, :201, :291-296, :319-334), `.html` (:161, :222, :257), новий `.spec.ts`
  - e2e-worktree `e2e-tests/.worktrees/ISTL-7793/`: `tests/ISTL/UI/Auto-Match/auto-match-target-area.spec.ts` (+ UPDATE-04), новий `tests/ISTL/UI/Auto-Match/auto-match-list.spec.ts` (LIST-01, UPDATE-05), `pages/auto-match/auto-match.page.ts`, новий `pages/auto-match/admin-settings.dialog.ts`, карта підсистеми + `scripts/test-id-registry.json` за правилами репо
- Files to read for context: `src/app/shared/utils/automatch-geo.ts` (`usableGeoValues` :6 — уже експортована, правило BE), `src/app/pages/auto-match-list/components/automatch-admin-settings-dialog/automatch-admin-settings-dialog.component.ts` (OnPush-хост :15, `close()` :54-56), `src/app/pages/auto-match-list/auto-match-list.component.ts` (:295-317 відкриття діалогу і `updateProgramInList` після закриття), `src/app/pages/auto-match-subscription/auto-match-subscription.component.html` (:12 — другий хост адмін-форми, OnPush `auto-match-subscription.component.ts:74`), `src/app/pages/subscription2/subscription2.component.html` (:27 — третій хост, Eager `subscription2.component.ts:36`), `src/app/pages/subscription2/subscription2-view/subscription2-view.component.html` (:37-63 — сирі `states.length` / `zips.join`, див. Open questions), `src/app/pages/auto-match-list/auto-match-list.store.ts` (:139-147 `/subscriptions/all`), `src/app/core/guards/auto-match-list.guard.ts` (:13-18), `src/app/shared/components/modals/info/info.component.html` (:21 текст помилки), `src/app/shared/ui/form/istl-chip-input/istl-chip-input.component.ts`
- Acceptance criteria:
  - AC1 «Активна програма не зберігає порожню geo, крок показує помилку» → already true: r1/r2 — `auto-match-subscription.store.spec.ts:172,283`, `UI-AUTOMATCH-UPDATE-01` (e2e-гілка тікета). Під ним — додана на research-гейті FE-частина адмін-тогла «Active zips» (`AC1 · user`): той самий «редагує активну програму, BE відмовив, geo лишається» — окрема група кроків, без ★
  - AC2 «Чернетка зберігає порожню geo як раніше» → already true: `auto-match-subscription.store.spec.ts:185,297`
  - AC3 «Клік на збережений фільтр ставить штати фільтра» → later: Володимир Тимонін 12 жовтня попросив закреслити цей критерій. Клікати нема на що: блок збережених фільтрів на кроці Target Area користувачі ніколи не бачили, і ми його прибрали. Якщо фільтри в редакторі таки потрібні, це окрема задача
  - AC4 «Активна програма без geo: Action Required і Add target area» → already true: `automatch-program-card.component.spec.ts:125-150`, `automatch-status.spec.ts:25`
  - AC5 «Лише counties або пробільні значення = нема geo (і на картці, і в редакторі)» → this round: статус-гілка з r1 лишається (`automatch-status.spec.ts:32-43`); цього раунду — лічильник GEO на картці (`automatch-program-card.component.ts:103-113`) і пробільний ZIP у полі/зведенні (`auto-match-subscription-zips.component.ts:23`, `…summary-geo.component.ts:64`), за рішенням research-гейту (research.md:39)
  - AC6 «Програми з придатною geo показують статус як раніше» → already true: `automatch-status.spec.ts:69-85`; контрольні рядки лічильника і змішаних списків нижче не дають зсунутись
- Out of scope: логіка «що слати» з адмін-тогла і перемикання режиму без нової geo (user-context: «без змін»; BE відмовляє в обидва боки, `autobuy.controller.js:887-891`, обходу для адміна нема — `autobuy.routes.js:940`); локальна відмова у полі ZIP до запиту (Timonin ticket.md:231 «Optional … Not needed for correctness», див. Decisions); AC 3; дані 22 QA-програм на dev; Continue на кроці ZIP при списку лише з пробілів (`auto-match-subscription-target-area.component.ts:113-118`, див. Decisions); секція 02 зведення, що відкривається за сирим `zips.length` (`auto-match-subscription-summary.component.html:23-27`); `/many` і cron-resume на BE (tech debt, ticket.md:233-237). Перегляд активної програми `app-subscription2-view` — не вирішено, Open question.

### Steps
#### AC1 — адмін-тогл «Active zips»: після відмови BE лоадер зникає, тогл повертається (рішення research-гейту)
1. `formLoad` → `signal(false)`; `.set(true)` :201, `.set(false)` :291/:295 і в `onExport` :319/:329/:334; шаблон :257 `@if (formLoad())` — `src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.ts`, `.html` — компонент змонтовано у трьох хостах: діалог зі списку `automatch-admin-settings-dialog.component.html:11` (OnPush, `:15`), адмін-перегляд у візарді `auto-match-subscription.component.html:12` (OnPush, `auto-match-subscription.component.ts:74`) і legacy `/subscription2` `subscription2.component.html:27` (Eager, `subscription2.component.ts:36`). Під OnPush-хостом просте поле, записане в колбеку HTTP, не перемальовується (хост не брудний, CD до дитини не доходить); успішний шлях живий лише тому, що `subscriptionStore.subscription.set(res)` (:283) читається шаблоном (:52) і сигнал сам позначає view. Сигнал `formLoad` робить те саме для лоадера в усіх трьох хостах одним механізмом; Eager-хост `/subscription2` — тривіальний випадок. Запасний варіант — `cdr.markForCheck()` у тому ж колбеку, якщо браузер усе ще крутить лоадер.
2. У гілці помилки :293-296: якщо `err.error?.type === 'target_area_required'` → `this.form.controls.active_zips.setValue(!!this.subscription()?.active_zips)`; `showError(err.error.message)` лишається; жодне інше поле форми не чіпати (BE нічого не зберіг — `assignForm` викликається лише в `ngOnInit` :109, тож правки адміна в budget/custom_rate/providers лишаються у формі, і він зберігає їх ще раз) — `subscription2-admin.component.ts` — збережена програма не змінилась (BE відмовив), тогл має показувати її режим.
3. `data-testid="subscription-admin-active-zips"` на `mat-slide-toggle` (:161), `data-testid="subscription-admin-save"` на кнопці Save (:222), `data-testid="subscription-admin-loader"` на `.form-load` (:258) — `subscription2-admin.component.html` — гачки для e2e/verify (`angular-conventions.md`).
4. Новий `subscription2-admin.component.spec.ts` (spec-author): TestBed з тестовим **OnPush-хостом** (`@Component({ template: '<app-subscription2-admin />', changeDetection: OnPush })`, імпортує `Subscription2AdminModule`) — саме він відтворює механізм «нескінченного лоадера» детерміновано: з простим полем `.form-load` після `error` лишається в DOM і після `fixture.detectChanges()`, із сигналом — зникає; фейки `SubscriptionsService.update → Subject`, `SubscriptionsCcService.update → Subject`, `MatDialog.open → vi.fn`, `ProvidersService.getAll → of({docs: []})`, `UserStore`; `Subscription2StoreService` справжній (`providedIn: 'root'`, сигнал `subscription` :7); важкий legacy-шаблон з Material — через `TestBed.overrideTemplate` до форми (тогл `active_zips`, `daily_budget`, Save) + лоадера, бо юніт — це payload, модалка, лоадер і значення контролів, а не дерево Material. Spec не імпортує нічого, чого нема у worktree: на `origin/dev` компонент додатково `inject(AdminDialogsService)` (ISTL-7705, root-сервіс з `inject(MatDialog)` + `inject(ErrorHandlerService)`); при мержі в dev він збирається з фейковим `MatDialog` як root-провайдер — перевіряється прогоном на зведеному дереві (`merge-to-dev.sh`); якщо DI впаде — у merge-коміті додається `{ provide: AdminDialogsService, useValue: { … } }` (Risks).

#### AC5 — лічильник GEO на картці і пробільний ZIP
5. `geoLabel` (:103-113): `usableGeoValues(p.states).length` → `N State(s)`; counties лише коли придатних штатів ≥ 1; `usableGeoValues(p.zips).length` → `1 Zip` / `N Zips`; top cities без змін (`top_cities > 0`, інакше нічого); порожньо → `—` — `automatch-program-card.component.ts`, імпорт з `@shared/utils/automatch-geo` — те саме правило, що й статус (`automatch-status.ts:22`), Danylo ticket.md:255.
6. `data-testid="automatch-geo-caption"` (:77) і `data-testid="automatch-geo"` (:293) — `automatch-program-card.component.html` — на десктопі видимий stat (`.scss:749-751` ховає його лише на вузькому екрані, caption навпаки :315, :744).
7. Нові describe-блоки лічильника у `automatch-program-card.component.spec.ts` (фікстури — з QA-програм на dev: P11 `states: [""]`, P16 `["", "  "]`, P12 `zips: ["  "]`, P15 `["90001", "  "]`, P10 counties-only; межі: `["", "AZ"]`, `[" AZ "]`, `states: [""], counties: [c1]`, `top_cities` 0 / null / 1; змішані списки — бейдж «Active», без банера).
8. `storedZips` (:23-25) → `usableGeoValues(this.store.subscription()?.zips)` — `auto-match-subscription-zips.component.ts` — поле показує лише придатні ZIP; `linkedSignal` (:28-34) не чіпати: ідентичність `stored` і далі міняється лише зі зміною `subscription()`; відмова BE повертає відфільтрований `stored`, тож після видалення `90001` з P15 чип `90001` повертається, а не порожній.
9. Describe-блоки у `auto-match-subscription-zips.component.spec.ts` (фікстура `zips: ['90001', '  ']`: рендер, додавання `85002`, видалення `90001` з відмовою 400 — за зразком `:92-106`).
10. `zips` (:64) → `usableGeoValues(this.store.subscription()?.zips)` — `auto-match-subscription-summary-geo.component.ts` — зведення поруч з полем показувало б той самий порожній чип і лічильник «2».
11. Describe-блок у `auto-match-subscription-summary-geo.component.spec.ts` (ZIP-режим).
12. `onNextStep` (:113-118): у ZIP-режимі `zips.length === 0` → `usableGeoValues(sub.zips).length === 0` — `auto-match-subscription-target-area.component.ts`; новий `auto-match-subscription-target-area.component.spec.ts` (spec-author: фейковий store з `subscription`, `setCurrentStepError`, `goToNextStep`) — крок не пускає далі без придатного ZIP (ticket.md:25, AC5; рішення plan-гейту).
13. `Subscription2ViewComponent`: два `computed()` — `usableStates = usableGeoValues(subscription()?.states)`, `usableZips = usableGeoValues(subscription()?.zips)`; counties показуються лише поруч із ≥1 придатним штатом — `src/app/pages/subscription2/subscription2-view/subscription2-view.component.ts`; шаблон :36-63 читає їх замість сирих `states.length` / `counties.length` / `zips.join` — `.html` (plan gate 2026-10-21 «Беремо»).
14. Новий `subscription2-view.component.spec.ts` (spec-author): `Subscription2StoreService` справжній (root, сигнал `subscription`), решта залежностей — типізовані фейки; важкий шаблон — `TestBed.overrideTemplate` до блоку Geo, якщо повний не збирається.
15. Секція 02 зведення (`auto-match-subscription-summary.component.html:23-27`) → `computed hasGeoSection` у `auto-match-subscription-summary.component.ts`: `usableGeoValues(states).length || counties.length || usableGeoValues(zips).length` — `zips: ['  ']` секцію не відкриває (plan gate 2026-10-21 «Ховаємо»); describe-блок у новому `auto-match-subscription-summary.component.spec.ts`.

#### e2e
12. У e2e-worktree: `UI-AUTOMATCH-UPDATE-04` у `auto-match-target-area.spec.ts` (за зразком UPDATE-02 — підміна `GET /api/subscriptions/id/<id>`); новий `auto-match-list.spec.ts` з `UI-AUTOMATCH-LIST-01` (підміна `GET /api/subscriptions/user-list` для guard-а і `GET /api/subscriptions/all` для списку, сім карток) та `UI-AUTOMATCH-UPDATE-05` (адмін `autotest+admin@`, список підмінений, `PATCH` → 400, потім закриття діалогу «Close» і перевірка картки); PO: `programCardByName()`, `geoLabelOf()`, `issueTitleOf()`, `settingsButtonOf()` в `auto-match.page.ts`, новий `admin-settings.dialog.ts` (тогл, Save, лоадер, кнопка Close `aria-label="Close"`, текст інфо-модалки). Усе — за правилами e2e-репо (`rules/e2e-repo.md`).

### Decisions
- Тогл повертається лише на `type === 'target_area_required'` — chose «тільки ця відмова» over «будь-яка помилка»: лише ця відмова описує збережену програму (її режим не змінився — тогл має це показати); `validation_error` 400, `name_duplicate` 403 і `concurrent_update` 409 (`autobuy.routes.js:943-944` — «the switch-on, resume date or target area this update was checked against changed») не кажуть, у якому режимі програма зараз: на 409 збережена програма змінилась між читанням і записом, і єдине чесне — лишити правки адміна, показати текст і дати йому перечитати/повторити; скидання тогла на 409 показало б застарілий режим так само впевнено, як і новий · B скидав би тогл при кожній відмові, у т.ч. коли програма вже в новому режимі.
- Один механізм для трьох хостів — chose `formLoad` як сигнал over `cdr.markForCheck()` у кожному колбеку: сигнал, прочитаний у шаблоні, позначає view брудним незалежно від стратегії хоста (діалог і візард — OnPush, `/subscription2` — Eager); напрям проєкту (`async-signals.md`); юніт із OnPush-хостом (крок 4) відтворює механізм для найсуворішого випадку, UPDATE-05 — у браузері для діалогу; хост візарда (`/auto-match/<id>` для адміна) і `/subscription2` окремого e2e не отримують: той самий компонент, той самий сигнал · B — запасний варіант, якщо лоадер у браузері все ще висить.
- Auto Coupon Club (`/autobuy-coupon-club`, `subscriptionsCcService` :278) — той самий колбек, та сама поведінка: відкат тогла на `target_area_required`, інакше правки лишаються; чи повертає CC-ендпоінт цей `type`, не перевіряв (unproven) — unit-рядок із `isCouponClub: true` не додаю, бо гілка в колбеку одна.
- Інші поля того самого submit після 400 — chose «лишити у формі як є» over «перечитати з `subscription()`»: BE нічого не зберіг (`subscription()` незмінний), адмін виправляє і натискає Save ще раз; `assignForm` лише в `ngOnInit` (:109), тож без коду це вже так — рядок у юніті фіксує · B стирав би правки адміна разом із тоглом.
- Counties показуються лише поруч із придатним штатом — chose «ховати без штату» over «рахувати завжди»: без штату матчер counties не використовує (ticket.md:65), «1 County» поруч із банером — саме знахідка Danylo · B лишав би «3 Counties» для програми без лідів.
- Фільтр у полі ZIP і зведенні, не в `IstlChipInputComponent` — chose домен over shared UI: правило «usable geo» — AutoMatch-ове, чип-інпут спільний (інших споживачів не перевіряв) · B змінив би поведінку всіх полів з чипами.
- Видалення єдиного придатного ZIP поруч із пробільним (P15 → `zips: []`) — chose «запит іде, BE відмовляє, `linkedSignal` повертає відфільтрований `stored`» over «локальна відмова через `updateTargetArea`»: `onValueChange` (:36-41) іде напряму в `updateSubscription`, Timonin ticket.md:223 каже, що 400 уже покриває поле, :231 — локальна відмова «Optional … Not needed for correctness»; живий spec :162 покриває механізм без пробілів, новий рядок доводить його з пробільною фікстурою (MODIFIED нижче) · B — одна умова в полі + помилка кроку без round-trip, але це переписування `onValueChange`, якого гейт не просив.
- Continue на кроці ZIP при лише пробільних ZIP (`zips: ['  ']`) показує помилку кроку `enterZip`, як і при порожньому списку — settled at plan: правило опису «the Target Area step won't let the user continue without a geo» (ticket.md:25) + AC5 «only blank or whitespace entries … treated the same». Новий spec-файл кроку дасть add/add-конфлікт з ISTL-7799 при мержі в dev — розв'язується в merge-коміті (`merge-to-dev.sh`).
- Секція 02 зведення для програми лише з пробільних ZIP ховається, як для програми без ZIP — plan gate 2026-10-21 «Ховаємо» → крок 15.
- ★ AC5 — e2e на підмінених відповідях `user-list` + `all`: активну програму без geo через API не створити (`autobuy.controller.js:711-712` відмовляє `active:true` без geo), на dev такої своєї нема — `dev-db.md:123-124`: підміняти, не писати · B — ручна перевірка на QA-програмах P10–P16 (спільні дані, ★ не рахується).
- Адмін-e2e логінить спільний `autotest+admin@` (є на stl-dev з `subscriptions_list`/`subscriptions_update`, лише читання; PATCH підмінений) — chose e2e over `unit (no e2e)`: браузер усе бачить · жоден UI-spec репо ще не логінив адміна через UI (Risks).
- Новий spec адмін-форми без `AdminDialogsService` — chose «мінімальні провайдери, root-сервіси збираються самі» over «фейк класу, якого у worktree нема»: імпорт неіснуючого символу зламав би tsc гілки; на зведеному дереві з dev `AdminDialogsService` (root) будується з фейковим `MatDialog`, `ErrorHandlerService` — root без зовнішніх залежностей, наскільки видно з критикового diff · B неможливий до мержу.
- AC1 лишається `already true`, але з групою кроків `#### AC1`: робота додана рішенням гейту, рядки `AC1 · user` стримують критерій (`criteria.ts:619-621`), `fe-check ac 1` бере їхні unit-spec (`ac-specs.ts:137`) · B — відкрити AC1 як `this round` без власного ★ тікета, що лінт відхилить.

### Risks
- Механізм «нескінченного лоадера» (OnPush-хост + просте поле в колбеку) відтворюється юнітом з OnPush-хостом (крок 4), у браузері — UPDATE-05; якщо лоадер висить і з сигналом, крок 1 → `markForCheck()` у тому ж колбеку.
- UI-логін адміна в e2e-репо не прокладений (жоден spec не бере `provideAdminWholesalerUser` :48-62) → verify-агент додає його за їхніми правилами; якщо логін упирається у 2FA/редирект — рядок стає питанням review-гейту, не тихим `manual`.
- Legacy NgModule-компонент (`standalone: false`, Eager CD, `UntypedFormGroup`) без жодного spec → unit через `overrideTemplate`; шаблон з Material/анімаціями в jsdom не є юнітом.
- dev vs main (hot): на dev змінені `auto-match-subscription-target-area.component.ts`, `auto-match-subscription.store.ts` (ISTL-7799, `spec.md:149,160`), а також `subscription2-admin.component.ts` (ISTL-7705: `+ private readonly adminDialogs = inject(AdminDialogsService)`) і `automatch-program-card.component.html` (ISTL-7708) → план не чіпає перші два; у `subscription2-admin.component.ts` наші правки — `formLoad` (:54) і колбеки (:291-296, :319-334), не поле ін'єкцій — текстовий конфлікт малоймовірний, але новий spec на зведеному дереві може впасти на DI `AdminDialogsService` → прогон `merge-to-dev.sh` на зведеному дереві; падіння → `{ provide: AdminDialogsService, useValue }` у merge-коміті; `data-testid` на :77/:293 картки — звірити з dev-версією html при мержі (`--take-dev` не підходить, файл наш).
- DB: пробільні значення на dev — два пробіли `"  "` (P12, P15, P16), порожній рядок `""` (P11, P22), counties-only P10; `usableGeoValues` (`automatch-geo.ts:10`) відкидає і padded `" CA"` → фікстури саме такі, а `" CA"` / `" AZ "` — окремий кейс у unit.
- `UI-AUTOMATCH-FLOW-01` чекає `app-automatch-program-card.automatch-program-card--active` (`auto-match.page.ts:43`) → клас не змінюється; `data-testid` додаються, нічого не прибирається.

### Measurement
measure: n/a — логіка всередині лініво завантажених компонентів AutoMatch і legacy-адмінки, first-load не торкається

### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7793/scenarios.md

### Open questions (block implementation until answered)
- [x] Перегляд активної програми (`app-subscription2-view`) — plan gate 2026-10-21: «Беремо» → кроки 13–14.

## Brief

- **Orientation:** `work/ISTL-7793/research.md` — `digest` (що затвердили на Research) · `user-context` (рішення гейтів, обовʼязкові).
- **Binding rules:** `rules/angular-conventions.md` · `rules/component-patterns.md` · `rules/async-signals.md` · `rules/forms-data.md` (subscription2-admin — reactive form) · `rules/typescript.md` · `rules/naming-structure.md` · `rules/accessibility.md` (`.html`) · `rules/signal-store.md` (zips/summary читають store) · `rules/e2e-repo.md` (e2e-гілка) · `rules/tdd-bdd.md` · `rules/verify-design.md`.

### Index
Worktree already contains the #906/#917 changes (`hasUsableGeo`, `isLive` guard, `onFilterClick` gone). Index is origin/main and was used only for `uses`/`route`/`component`; line numbers below are confirmed in the worktree.

**Status / shared helper**
- `src/app/shared/utils/automatch-geo.ts:19` — `hasUsableGeo()`, the shared usable-geo rule (counties don't count)
- `src/app/shared/utils/automatch-geo.spec.ts:5` — `hasUsableGeo` specs (blank/whitespace cases)
- `src/app/shared/utils/automatch-status.ts:22` — `active && !hasUsableGeo` → `'no-target-area'` reason
- `src/app/shared/utils/automatch-status.ts:26` — `deriveAutomatchStatus()` (only consumer: program card `.ts:66`)
- `src/app/shared/utils/automatch-status.ts:41,46,53,57` — `hasGeo` local and the active / draft branches
- `src/app/shared/utils/automatch-status.spec.ts:24` — `deriveAutomatchStatus` specs

**Target-area step (Scope 1 and 2)**
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts:32` — `AutoMatchSubscriptionTargetAreaComponent`; injects `AutoMatchSubscriptionStore`, `AutoMatchDataLayerService`, `Router`, `DialogService`
- same file `:88` — `onGeoChanged()` calls `store.updateTargetArea(...)`
- same file — `onFilterClick()` absent in worktree (removed with the saved-filters block)
- `.../auto-match-subscription-target-area.component.html:21` — `(geoChanged)="onGeoChanged($event)"`
- `.../auto-match-subscription-target-area.component.scss` — styles (no class-level hits checked)
- `src/app/pages/auto-match-subscription/auto-match-subscription.component.ts:49` — imports the target-area step
- `src/app/pages/auto-match-subscription/auto-match-subscription.component.ts:152` — `requestedStep === 'target-area'` routing
- `src/app/pages/auto-match-subscription/auto-match-subscription.component.ts:104,163,170` — reads `store.isSubscriptionActive()`

**Store**
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:164` — `isSubscriptionActive` computed; `:167` uses `hasUsableGeo(sub) && budget && stripe_card && active`
- same file `:360` and `:381` — `analytics.geoSaved(...)` on save paths
- same file `:764` — `updateTargetArea(geo)`; returns boolean
- same file `:768` — `isLive = sub.active || !!sub.autorestart` (paused-with-resume guard already present)
- same file `:769-773` — `hasUsableGeo` refusal; picks `activeProgramNeedsTargetArea` vs `scheduledProgramNeedsTargetArea` message
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.spec.ts:150` — `updateTargetArea` active-program specs
- same file `:229` — `isSubscriptionActive` shared-rule specs
- same file `:258` — paused-program `updateTargetArea` specs
- same file `:349` — "no geoSaved after 400" spec
- `src/app/pages/auto-match-subscription/auto-match-data-layer.service.ts:25` — `geoSaved(subscription)`
- Uses of `AutoMatchSubscriptionStore` (22 injectors): `AutoMatchSubscriptionComponent`, `...TargetAreaComponent`, `...ZipsComponent`, `...SummaryComponent`, `...SummaryGeoComponent`, `...SummaryPreviewComponent`, `...NextButtonComponent`, `...SaveButtonComponent`, plus about 14 other step/summary components

**ZIP field (paused / 400 reset item)**
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-zips/auto-match-subscription-zips.component.ts:18` — `AutoMatchSubscriptionZipsComponent`
- same file `:36` — `onValueChange(zips)` sets local signal before request
- `.../auto-match-subscription-zips.component.html:14` — `(valueChange)="onValueChange($event)"`
- `.../auto-match-subscription-zips.component.spec.ts:66` — spec with `geoSaved` mock
- `.../auto-match-subscription-zips.component.scss` — styles

**Summary geo (analytics-after-400 item)**
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary-geo/auto-match-subscription-summary-geo.component.ts:30` — `AutoMatchSubscriptionSummaryGeoComponent`
- same file `:145` — `removeState(stateId)`
- same file `:163` — `removeCounty(county)`
- `.../auto-match-subscription-summary-geo.component.html:67` and `:83` — remove-button clicks
- `.../auto-match-subscription-summary-geo.component.spec.ts:96-162` — geoSaved expectations
- `.../auto-match-subscription-summary-geo.component.scss` — styles

**Program card (Scope 3, GEO counter, Add target area)**
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.ts:14` — `AutomatchProgramCardComponent` (selector `app-automatch-program-card`)
- same file `:56` — `addTargetAreaClick` output
- same file `:76` — `isCancelled` computed
- same file `:109` — counties part (`"N Counties"`), the GEO counter the ticket flags
- same file `:111` — zips part (`"N Zips"`, pluralisation bug from Danylo)
- same file `:182-185` — `isActionRequired` no-target-area / other branches
- same file `:188` — `issueTitle` computed; `:194-195` returns `'No target area selected'`
- same file `:201` — `issueBody` computed
- same file `:228` — `onAddTargetArea()` emits `addTargetAreaClick`
- `.../automatch-program-card.component.html:65` — "Cancelled" badge
- same file `:147` — "Fix Payment" button label
- same file `:155-160` — `data-testid="automatch-add-target-area"` button, label "Add target area"
- same file `:279` and `:282` — `{{ issueTitle() }}` / `{{ issueBody() }}`
- `.../automatch-program-card.component.scss` — styles
- `.../automatch-program-card.component.spec.ts:68` — `NO_TARGET_AREA_TITLE`; `:143`, `:154`, `:177-194` specs
- Used by `AutoMatchListComponent` (imports and template, `src/app/pages/auto-match-list/auto-match-list.component.ts`)

**List page / routing**
- `src/app/pages/auto-match-list/auto-match-list.component.ts:232` — `onAddTargetArea(program)` → `store.navigateToEditStep(program, 'target-area')`
- `src/app/pages/auto-match-list/auto-match-list.component.html:168` — `(addTargetAreaClick)="onAddTargetArea($event)"`
- `src/app/core/components/main/main.routes.ts:382` — `/auto-match` → `AutoMatchListComponent`

**Admin "Active zips" toggle (Danylo item, likely out of scope)**
- `src/app/pages/auto-match-list/components/automatch-admin-settings-dialog/automatch-admin-settings-dialog.component.ts` — admin settings dialog (`.html`, `.scss`, `.model.ts` alongside); toggle text "Active zips" not matched in worktree, so the exact line is unconfirmed
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts:110` — `onNextStep()` (крок 12, plan gate)

- `src/app/pages/subscription2/subscription2-view/subscription2-view.component.html:36-63` — сирі states/counties/zips у блоці Geo (кроки 13–14)
- `src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary.component.html:23-27` — умова секції 02 (крок 15)

### Тести поруч

#### Unit
### Unit specs for the ISTL-7793 source files (worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7793`)

**`src/app/shared/utils/automatch-geo.ts`**: spec `src/app/shared/utils/automatch-geo.spec.ts`. Pure function, no fakes.
- `:5` describe hasUsableGeo
- `:9-13` states only → usable
- `:15-19` ZIPs only → usable
- `:21-33` top cities 50 → usable; top cities 0 or null → not usable
- `:35-48` counties alone → not usable
- `:50-66` blank or whitespace-padded state/ZIP not counted; one valid entry beside a blank → usable
- `:68-73` missing lists → false, no throw

**`src/app/shared/utils/automatch-status.ts`**: spec `src/app/shared/utils/automatch-status.spec.ts`. Fakes: `makeProgram` at `:9-22` (`as unknown as` cast, defaults active, budget 500, card set, no geo).
- `:25-30` active, budget and card, no target → `no-target-area` (`:26`)
- `:32-36` counties only → `no-target-area`
- `:38-43` blank entries only → `no-target-area`
- `:45-51` balance exhausted and no geo → `no-target-area` ranks above budget-reached (`:46`)
- `:53-59` card declined, no geo → `payment-error` kept (`:54`)
- `:61-66` inactive, disabled → disabled (`:62`)
- `:69-85` active with usable geo → active above threshold (`:70`), budget-low at or below threshold (`:74`), budget-reached when low_balance (`:80`)
- `:87-107` inactive: draft without geo and card (`:88`); paused with usable geo and future autorestart (`:94`); cancelled with usable geo and no autorestart (`:102`)
- `:109-112` inactive with blank-only geo → draft, not cancelled (`:110`)

**`automatch-status.ts` `deriveAutomatchStatus` (`:26`), program card consumer (`:66`)**: no separate spec beyond the above.

**Target-area step** (`steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts`, `.html`, `.scss`): **none**. No spec file exists in the directory.

**`src/app/pages/auto-match-subscription/auto-match-subscription.store.ts`**: spec `src/app/pages/auto-match-subscription/auto-match-subscription.store.spec.ts`.
- Fakes: `buildSubscription` `:24-34`; `buildSubscriptionsServiceFake` `:37-45` (`update$` Subject, `update: vi.fn` returning it, `getById`, `setHasConfiguredAutomatchProgram`); analytics `{ geoSaved: vi.fn() }` at `:51`; `setup()` `:50-68` (real store, service and `AutoMatchDataLayerService` provided as fakes, `provideRouter([])`).
- `:70` describe activateSubscription (sibling, exhaustMap; not in the ticket's change set): `:81`, `:103`, `:119`, `:135`.
- `:150` describe updateTargetArea (active program never autosaves empty target):
  - `:172` only county deselected → no update, step error set, geo kept, returns false
  - `:185` inactive, emptied → saves empty, no error, returns true
  - `:201` blocked empty, then usable selection → error cleared, saved
  - `:218` active with top cities, emptied → save still sent, no error
- `:229` describe isSubscriptionActive shared rule: `:242` blank-only states not configured; `:248` usable states configured; `:252` ZIPs only configured
- `:258` describe updateTargetArea on paused program: `:283` paused with resume date, last county removed → scheduled-to-resume error, returns false; `:297` paused without resume date → saves like draft; `:313` paused with resume date and ZIPs → save sent
- `:324` describe geo analytics fire only for accepted save: `:349` backend 400 → no geoSaved, message exposed; `:365` accepted → geoSaved exactly once, after response; `:384` save without geo key → no geoSaved; `:400` guest-mode draft → no request, geoSaved once

**`src/app/pages/auto-match-subscription/auto-match-data-layer.service.ts`**: **none**.

**Zips component** (`components/auto-match-subscription-zips/…component.ts`, `.html`, `.scss`): spec `…component.spec.ts`.
- Fakes: `buildSubscription` `:29-41`; `buildSubscriptionsServiceFake` `:44-56` (`requests` array of Subjects, one per `update` call); `refuse()` `:58-62` (400 with `target_area_required`); `setup()` `:64-86` (real store, analytics fake `:66`, `render` with providers `:68-79`); `chips()` `:88-89`
- `:92` only ZIP removed, save refused → chip restored, stored list kept, error = target-area message (`:93`)
- `:109` only ZIP removed, save accepted → field and stored list empty, no error (`:110`)
- `:122` ZIP added after refusal, retry pending → both ZIPs kept while pending and after success (`:123`)

**Summary geo component** (`…summary-geo/…component.ts`, `.html`, `.scss`): spec `…summary-geo.component.spec.ts`.
- Fakes: `buildSubscriptionsServiceFake` `:40-49` (`update$`, `update`, `getById`, `getPriceByValue`); analytics `:53` (root-level, counts both component and store callers, per the comment at `:19-21`); `setup()` `:51-72`; `badRequest()` `:74-78`
- `:81` describe Remove on AL group: `:87` one update with remaining states/counties, no report before answer; `:100` 400 → no geo save reported; `:111` success → reported once
- `:126` describe × on county c2: `:132` one update with AZ dropped, no report before answer; `:144` 400 → no report; `:155` success → reported once

**Program card** (`automatch-program-card.component.ts`, `.html`, `.scss`): spec `automatch-program-card.component.spec.ts`.
- Fakes: `CheckCredentialsStubPipe` `:19-24`; stub components `UserNameStubComponent` `:26-34`, `IconStubComponent` `:36-45`, `ToggleStubComponent` `:47-55`; `CARD_IMPORTS` `:57-66`; `NO_TARGET_AREA_TITLE` `:68`. The `renderCard` host helper (around `:70-123`, host template at `:102`) was not read in full.
- `:125` active, budget, card, no target → "Action Required" badge `:126`; issue title/body are the no-target strings `:132`; "Add target area" shown, no Fix Payment `:143`
- `:153` payment error → payment title/body and Fix Payment button kept `:154`; still payment reason with no geo `:167`
- `:177` "Add target area" click → `onAdd` called once with the program, not `onFix`/`onEdit` `:178`
- `:190` busy → "Add target area" disabled `:191`

**`src/app/pages/auto-match-subscription/auto-match-subscription.component.ts`**: spec `auto-match-subscription.component.spec.ts`, describes `:384` (launch exit never renders legacy view), `:428` (failed list navigation releases leaving state), `:535` (coupon-club keeps in-place view). Not mapped to the target-area or geo behavior.

**Target-area component, `auto-match-list.component.ts`, `main.routes.ts`, `automatch-admin-settings-dialog/*`, `auto-match-data-layer.service.ts`**: **none** (no spec file in those directories).

### Living specs citing these unit specs (`.claude/specs`)
- `automatch-geo.spec.ts`: `.claude/specs/automatch-pause-resume/spec.md:182`
- `automatch-status.spec.ts`: `.claude/specs/automatch-pause-resume/spec.md:203`
- `automatch-program-card.component.spec.ts`: `.claude/specs/automatch-pause-resume/spec.md:218`
- `auto-match-subscription.store.spec.ts`: `.claude/specs/automatch-setup-wizard/spec.md:118,127,149,192`; `.claude/specs/automatch-signup/spec.md:350,365`
- `auto-match-subscription-states-counties.component.spec.ts`: `.claude/specs/automatch-setup-wizard/spec.md:118`
- `auto-match-subscription-zips.component.spec.ts`: `.claude/specs/automatch-setup-wizard/spec.md:173`
- `auto-match-subscription-summary-geo.component.spec.ts`: `.claude/specs/automatch-setup-wizard/spec.md:192`
- `auto-match-subscription.component.spec.ts`: `.claude/specs/automatch-setup-wizard/spec.md:41,76,88`
- `auto-match-subscription-save-button.component.spec.ts`: `.claude/specs/automatch-signup/spec.md:350`

#### e2e
## E2E coverage for ISTL-7793 (read-only map)

**Summary:** One UI spec reaches this area: the AutoMatch smoke test, which only walks the happy-path wizard into an active program. The program card, GEO counter, Add target area button, zips field, summary geo removal and admin toggle have no test.

### Page Objects (selectors the ticket's files render)
- `app-auto-match-list` (list page; FE `auto-match-list.component`): `pages/auto-match/auto-match.page.ts:31`, `:39`, `:62`, `:97`
- `app-automatch-program-card.automatch-program-card--active`: `pages/auto-match/auto-match.page.ts:39-40`
- `app-auto-match-subscription` (wizard host): `pages/auto-match/auto-match.page.ts:30`, `:33`, `:65`
- `app-auto-match-subscription-target-area`: `pages/auto-match/auto-match.page.ts:34`, `:41`, `:66`, `:70`, `:75`, `:79`
- `app-auto-match-subscription-lead-parameters` / `-price-budget` / `-payment-method`: `pages/auto-match/auto-match.page.ts:36-37`, `:84`, `:89`
- `app-auto-match-landing` ("Set up AutoMatch"): `pages/auto-match/auto-match.page.ts:29`, `:32`, `:56-60`
- `app-auto-match-subscription-confirm-launch-dialog`: `pages/auto-match/confirm-launch.dialog.ts:16`
- `app-subscription2-view` (not rendered by the ticket's files): `pages/auto-match/auto-match.page.ts:38`, `:40`
- Labels used: "Create New AutoMatch" `:62`, "Save and launch AutoMatch" `:33`, state button by exact name `:70`, "Continue" `:79`, `:84`, `:89`
- Route `/auto-match`: `pages/auto-match/auto-match.page.ts:50` (`open()`)
- `data-testid="automatch-add-target-area"`, "Add target area", "No target area selected", "N Counties" / "N Zips", "Cancelled", "Fix Payment", "Active zips", `app-automatch-program-card` (other than `--active`), `app-automatch-admin-settings-dialog`, `app-auto-match-subscription-zips`, `app-auto-match-subscription-summary-geo`: no test reaches it.

### UI specs
- `tests/ISTL/UI/Auto-Match/auto-match-smoke.spec.ts:16-43` — `UI-AUTOMATCH-FLOW-01 Auto-Match can be launched with a test card` (tags `@UI-AUTOMATCH-FLOW-01`, `@user`; `@ui-smoke`, Desktop Chrome only, `:8-14`).
  - Path: registers a fresh user (`:24-28`), logs in, opens `/auto-match`, starts setup, picks Texas and the first county, continues through target area, lead parameters and price budget, fills a Visa test card, clicks Save and launch, confirms the dialog (`:30-37`).
  - Asserts: the active program card or `app-subscription2-view` is visible within 60 s (`:39-42`). Behaviour today: a new user can launch a Texas-county AutoMatch from the wizard.
- No other spec under `tests/**/Auto-Match/**` or `tests/ISTL/UI/**` references AutoMatch, target area, zips, or the program card.

### Test-id vocabulary (`scripts/test-id-registry.json`)
- Grammar: `scripts/test-id-registry.json:2`
- Domain `AUTOMATCH`: `scripts/test-id-registry.json:30`
- Domain `SUBSCRIPTION` (API ids exist, e.g. `API-SUBSCRIPTION-READ-01` at `:1865`): `scripts/test-id-registry.json:22`
- Groups `CREATE`, `READ`, `LIST`, `UPDATE`, `DELETE`, `ACTION`, `SEARCH`, `FILTER`, `PAGE`, `SEC`, `CONC`, `PERF`, `FLOW`: `scripts/test-id-registry.json:32-46`. `FLOW` fits the existing spec id.
- Existing id: `UI-AUTOMATCH-FLOW-01` at `scripts/test-id-registry.json:1907`
- Existing `data-testid` hooks in the e2e repo for AutoMatch: none. The page object uses roles, labels and tag names.

### API client methods (subscriptions, `utils/clients/http/ispeedtolead/routes/api/subscriptions/`)
- `subscriptions.ts:160` `createSubscription` → POST `/api/subscriptions`. Body `CreateSubscriptionBody` at `requests.ts:43-70`; has `states` (`:65`) and `counties` (`:67`), `active` (`:51`). Lacks `zips`, `autorestart`, `paused`.
- `subscriptions.ts:176` `updateSubscription` → PATCH `/api/subscriptions/:id`. Body `UpdateSubscriptionBody` at `requests.ts:76-106`; has `active` (`:80`), `paused` (`:100`), `reset` (`:103`), `states` (`:94`), `counties` (`:96`). Lacks `zips`, `autorestart`.
- `subscriptions.ts:253` `createSubscriptionPrice` → POST `/api/subscriptions/price`. Body `CreateSubscriptionPriceBody` at `requests.ts:208-249`; has `zips` (`:222`), `counties` as `SubscriptionCounty[]` (`:217`), `active` (`:232`), `autorestart` as `string | null` (`:234`). Lacks `paused`, `reset`, `geo`-level fields.
- `subscriptions.ts:129` `getSubscriptionById` → `SubscriptionResponse` at `responses.ts:39`; has `active` (`:52`), `paused` (`:54`), `states` (`:68`), `counties` (`:70`). Lacks `zips` and `autorestart`.
- `subscriptions.ts:144` `getMySubscriptions` (`/api/subscriptions/user-list`); `subscriptions.ts:223` `startSubscription`, `:238` `stopSubscription` (`requests.ts:190`, `:199`).
- The smoke spec arranges no subscription data through the API. It creates its own user with `playwrightApiClientHelper.registerUser` (`tests/ISTL/UI/Auto-Match/auto-match-smoke.spec.ts:27`) and `dataGenerator.generateNewUser()` (`:24`).
