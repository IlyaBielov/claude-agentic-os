# Capability: AutoMatch Pause/Resume
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Resume action label
The AutoMatch program card SHALL label the resume action "Resume Now" (disambiguating it from automatic resumption).

#### Scenario: Paused non-admin sees Resume Now
- Given a paused program viewed by a non-admin user
- When the card renders
- Then the resume button reads "Resume Now"

_Provenance:_ ISTL-7252 · manual QA · mockup 30663 (Certify skipped — no unit spec)

### Requirement: Paused-until label visibility
The AutoMatch program card SHALL show the "Paused until [date]" badge to all users (not only admins) when a resume date exists, and SHALL fall back to "Paused" when none exists.

#### Scenario: Non-admin with resume date
- Given a paused program with a resume date, viewed by a non-admin user
- When the card renders
- Then the paused badge reads "Paused until <formatted date>"

#### Scenario: Non-admin without resume date
- Given a paused program with no resume date, viewed by a non-admin user
- When the card renders
- Then the paused badge reads "Paused"

#### Scenario: Admin with resume date
- Given a paused program with a resume date, viewed by an admin
- When the card renders
- Then the paused badge reads "Paused until <formatted date>"

_Provenance:_ ISTL-7252 · manual QA · mockup 30663 (Certify skipped — no unit spec)

### Requirement: Pause-started admin-only visibility
The AutoMatch program card SHALL show the "Pause started: [date]" line only to admins.

#### Scenario: Non-admin hidden
- Given a paused program with a pause-started date, viewed by a non-admin user
- When the card renders
- Then no "Pause started:" text is present

#### Scenario: Admin visible
- Given a paused program with a pause-started date, viewed by an admin
- When the card renders
- Then the "Pause started: <formatted date>" line is present

_Provenance:_ ISTL-7252 · manual QA · mockup 30663 (Certify skipped — no unit spec)

### Requirement: Pause-modal subheader copy
The temporarily-pause modal SHALL display the subheader "Your AutoMatch will automatically resume on the date you select. Lead buying will restart on its own — no action needed from you.", with the product name conditional on subscription type (Auto Coupon Club for coupon-club, otherwise AutoMatch).

#### Scenario: Subheader text
- Given the temporarily-pause modal for an AutoMatch subscription
- When it opens
- Then the subheader shows the new auto-resume sentence

_Provenance:_ ISTL-7252 · manual QA · mockup 30664 (Certify skipped — no unit spec)

### Requirement: Auto-resume pill label
The temporarily-pause modal SHALL label the selected-date pill "Auto-resumes on: [date]".

#### Scenario: Resume pill text
- Given the temporarily-pause modal with a selected date
- When it renders
- Then the pill reads "Auto-resumes on: <formatted date>"

_Provenance:_ ISTL-7252 · manual QA · mockup 30664 (Certify skipped — no unit spec)

### Requirement: Pause-modal subheader color
The temporarily-pause modal subheader SHALL render in dark navy rgb(30, 53, 78), scoped to this modal only (other modals' descriptions unchanged).

#### Scenario: Subheader color fidelity
- Given the temporarily-pause modal open in the running app
- When compared to mockup 30664
- Then the subheader text is dark navy rgb(30, 53, 78) and the pause-scheduled / want-to-cancel / pause-menu modal descriptions remain the original gray

_Provenance:_ ISTL-7252 · verify · mockup 30664

### Requirement: Resume pill background color
The temporarily-pause modal resume pill SHALL use background #D3E4F5.

#### Scenario: Pill background fidelity
- Given the temporarily-pause modal open in the running app
- When compared to mockup 30664
- Then the "Auto-resumes on:" pill background is #D3E4F5

_Provenance:_ ISTL-7252 · verify · mockup 30664

### Requirement: Admin pause control visibility
The AutoMatch program card viewed by an admin SHALL show a Pause button only when the program is pausable (active, budget-low, or budget-reached) and SHALL hide it for incomplete (draft), action-required, cancelled, and already-paused programs.

#### Scenario: Admin sees Pause on an active configured program
- Given an admin viewing a program whose derived status is active
- When the card renders
- Then a Pause button (`data-testid="automatch-pause"`) is present

#### Scenario: Admin does not see Pause on an incomplete program
- Given an admin viewing a program whose derived status is draft (missing budget/geo/card)
- When the card renders
- Then no Pause button is present

#### Scenario: Admin does not see Pause on an action-required program
- Given an admin viewing a program whose derived status is action-required
- When the card renders
- Then no Pause button is present

_Provenance:_ ISTL-7251 · verify · video 30623 (Certify skipped — no unit spec)

### Requirement: Admin resume control visibility
The AutoMatch program card viewed by an admin SHALL show a Resume button (and no Pause button) when the program is paused.

#### Scenario: Admin sees Resume on a paused program
- Given an admin viewing a paused program (active false, autorestart set)
- When the card renders
- Then a Resume button (`data-testid="automatch-resume"`) is present and no Pause button is present

_Provenance:_ ISTL-7251 · verify · video 30623 (Certify skipped — no unit spec)

### Requirement: Admin pause confirmation modal
When an admin clicks Pause the card SHALL emit a pause request that opens a one-step confirmation modal titled "Pause AutoMatch program?" with body "The user will stop receiving new AutoMatch leads until the program is resumed.", a secondary Cancel action, and a destructive Pause action.

#### Scenario: Pause opens the confirmation modal with the AC copy
- Given the admin pause flow is invoked for a program
- When the flow runs
- Then a confirm dialog is opened whose title is "Pause AutoMatch program?", whose body is "The user will stop receiving new AutoMatch leads until the program is resumed.", whose primary destructive label is "Pause" and secondary label is "Cancel"

_Provenance:_ ISTL-7251 · verify · mockup 30624 (Certify skipped — no unit spec)

### Requirement: Admin pause cancel is a no-op
When an admin dismisses the pause confirmation via Cancel, the program SHALL remain unchanged and no update request SHALL be sent.

#### Scenario: Cancel leaves the program active
- Given the admin pause confirmation modal is open
- When the admin chooses Cancel
- Then no subscription update is dispatched and the flow yields no updated program

_Provenance:_ ISTL-7251 · verify · mockup 30624 (Certify skipped — no unit spec)

### Requirement: Admin pause transitions the program to Paused
When an admin confirms Pause, the flow SHALL send an update setting the program inactive with a resume date so the program's derived status becomes Paused.

#### Scenario: Confirm pauses the program
- Given the admin pause confirmation modal is open
- When the admin chooses Pause
- Then a subscription update is dispatched with active=false, an empty disable_reason, and a future autorestart date, and the returned program is applied to the list

#### Scenario: Paused card renders the paused affordances for admin
- Given an admin viewing a program with active=false, a resume date, and a pause-started date
- When the card renders
- Then a Resume button replaces the Pause button (the paused badge and "Pause started:" line render per the existing "Paused-until label visibility" and "Pause-started admin-only visibility" requirements)

_Provenance:_ ISTL-7251 · verify · browser + `stl-dev` read-back (Certify skipped — no unit spec)

### Requirement: Admin resume is immediate and unconfirmed
When an admin clicks Resume, the program SHALL be reactivated immediately with no confirmation modal.

#### Scenario: Resume reactivates without a dialog
- Given an admin viewing a paused, fully-configured program
- When the admin clicks Resume
- Then the program is updated with active=true and no confirmation dialog is opened

_Provenance:_ ISTL-7251 · verify · browser + `stl-dev` read-back (Certify skipped — no unit spec)

### Requirement: Usable target area follows the backend matching rule
The AutoMatch FE SHALL consider a program to have a usable target area only when it has at least one non-blank, untrimmed-equal state or ZIP entry, or `top_cities > 0`; counties alone and blank or whitespace-padded entries SHALL NOT count.
#### Scenario: States only
- Given a program with `states: ['AZ']`, `zips: []`, `top_cities: null` · When `hasUsableGeo` is evaluated · Then it is true
#### Scenario: ZIPs only
- Given `states: []`, `zips: ['85001']` · When evaluated · Then true
#### Scenario: Top cities only
- Given `states: []`, `zips: []`, `top_cities: 50` · When evaluated · Then true; given `top_cities: 0` or `null` instead · When evaluated · Then false
#### Scenario: Counties alone do not count
- Given `states: []`, `counties: [3 counties]`, `zips: []`, `top_cities: null` · When evaluated · Then false
#### Scenario: Blank and padded entries do not count
- Given `states: ['']` or `states: [' AZ ']` or `zips: ['   ']`, nothing else · When evaluated · Then false; given `states: ['', 'AZ']` · When evaluated · Then true
#### Scenario: Missing lists
- Given a program with `states` and `zips` undefined and `top_cities` undefined · When evaluated · Then false (no throw)

_Provenance:_ ISTL-7793 · `automatch-geo.spec.ts` · unit

### Requirement: Active program without a usable target area derives action-required
`deriveAutomatchStatus` SHALL return `action-required` for an `active: true` program whose target area is not usable, ranked above `budget-reached` and below the payment/disabled reasons, instead of falling through to `cancelled`; `deriveActionRequiredReason` SHALL report `no-target-area` for it, after `payment-error` (`stripe_card_error`) and `disabled` (`disable_reason` on an inactive, not-paused program). As for any `action-required` status, the admin Pause control is hidden for it (so an active no-geo program with an exhausted budget, formerly `budget-reached` and pausable, no longer offers admin Pause).
#### Scenario: Active, budget, card, no geo
- Given `active: true, budget: 500, stripe_card: 'card_1', states: [], zips: [], top_cities: null, autorestart: null, low_balance: false, is_balance_exhausted: false` · When the status is derived · Then it is `action-required` (not `cancelled`) and the reason is `no-target-area`
#### Scenario: Active with counties only
- Given the same program with `counties: [3 counties]` and `states: []` · When derived · Then `action-required` / `no-target-area`
#### Scenario: Active with blank entries only
- Given the same program with `states: ['']` · When derived · Then `action-required` / `no-target-area`
#### Scenario: No target area outranks Budget Reached
- Given an active program with no usable geo and `low_balance: true, is_balance_exhausted: true` · When derived · Then the status is `action-required` with reason `no-target-area`, not `budget-reached`
#### Scenario: Payment error still wins
- Given an active program with `stripe_card_error: true` and no geo · When derived · Then `action-required` with reason `payment-error`
#### Scenario: Usable geo keeps the previous statuses
- Given active programs with `states: ['AZ']` and (a) balance above the low threshold, (b) balance at or below it, (c) `low_balance: true` · When derived · Then (a) `active`, (b) `budget-low`, (c) `budget-reached` — unchanged
#### Scenario: Inactive programs are not affected by the new branch
- Given `active: false`, no geo, `autorestart: null`, no card · When derived · Then `draft`; given `active: false` with usable geo, card and budget and `autorestart: <future>` · When derived · Then `paused`; with `autorestart: null` · When derived · Then `cancelled`
#### Scenario: Inactive program with blank-only geo is incomplete, not cancelled
- Given `active: false, states: [''], stripe_card: 'card_1', budget: 500, autorestart: null` · When derived · Then `draft` (was `cancelled` under the inline check)

_Provenance:_ ISTL-7793 · `automatch-status.spec.ts` · unit

### Requirement: Program card explains a missing target area
When the derived status is `action-required` because of `no-target-area`, the AutoMatch program card SHALL show the "Action Required" badge, the issue box titled "No target area selected" with body "This program can't receive leads until you select states or ZIP codes.", and an "Add target area" button in place of "Fix Payment"; the payment-error and disabled reasons SHALL keep today's title/body and the "Fix Payment" button.
#### Scenario: No-target-area card
- Given a card for an active program with budget, card and `states: []` · When it renders · Then the badge text is "Action Required", `[data-testid=automatch-issue-title]` reads "No target area selected", `[data-testid=automatch-issue-body]` reads the body text, `[data-testid=automatch-add-target-area]` is present with label "Add target area" and `[data-testid=automatch-fix-payment]` is absent
#### Scenario: Payment-error card is unchanged
- Given a card for a program with `stripe_card_error: true` (geo irrelevant) · When it renders · Then the title is "Payment declined — update your card to resume", the body is "Update your card to resume receiving leads.", `[data-testid=automatch-fix-payment]` is present and `[data-testid=automatch-add-target-area]` is absent
#### Scenario: Add target area emits the program
- Given the no-target-area card · When "Add target area" is clicked · Then `addTargetAreaClick` emits the card's program once and `fixPaymentClick` / `editClick` do not emit
#### Scenario: Add target area is disabled while busy
- Given the no-target-area card with `busy: true` · When it renders · Then the "Add target area" button is disabled
#### Scenario: Add target area matches the Fix Payment slot
- Given the no-target-area card next to a payment-error card in the running list · When the two are compared · Then both buttons share the same height (32px), padding, accent fill and position in the actions row — no layout shift between the two states

_Provenance:_ ISTL-7793 · `automatch-program-card.component.spec.ts` · unit; ISTL-7793 · verify · /auto-match list, Add target area vs Fix Payment slot

### Requirement: Add target area opens the editor on the Target Area step
Clicking "Add target area" on a program card SHALL navigate to `/auto-match/<id>?step=target-area&edit=true` without the Edit autosave dialog, and the wizard SHALL open on the Target Area step.
#### Scenario: Deep link lands on Target Area
- Given a seeded active program without a target area in `ilya-wholesaler@`'s list · When the user clicks "Add target area" · Then no autosave dialog opens, the URL is `/auto-match/<id>` with `step=target-area` and `edit=true`, and the Target Area step (states/counties picker) is the visible step
#### Scenario: Fix Payment deep link still lands on Payment Method
- Given a card with "Fix Payment" · When it is clicked · Then the URL carries `step=payment` and the Payment Method step is visible — unchanged

_Provenance:_ ISTL-7793 · `ISTL-7793.spec.ts` · e2e; ISTL-7793 · verify · Fix Payment deep link (no stripe_card_error fixture on dev)

### Requirement: Program card GEO column counts only usable entries
The AutoMatch program card's GEO label SHALL count only usable state and ZIP entries (the shared `usableGeoValues` rule: non-blank, not whitespace-padded), SHALL list counties only beside at least one usable state, SHALL read "1 Zip" / "N Zips", SHALL keep "N Top cities" as today (only for `top_cities > 0`), SHALL show "—" when nothing usable remains, and a usable entry beside a blank one SHALL count as geo (status "Active", no banner).

#### Scenario: Порожні та пробільні штати не рахуються
- Given картка активної програми з бюджетом і карткою · When `states` дорівнює `[""]`, або `["", "  "]`, або `[" CA"]`, або `[" AZ "]` (`counties: [], zips: [], top_cities: null`) · Then `[data-testid=automatch-geo]` читається «—» у кожному з чотирьох випадків, а не «1 State» / «2 States»

#### Scenario: Пробільний ZIP не рахується, один ZIP в однині
- Given та сама картка · When `zips: ["  "]` · Then «—»; When `zips: ["90001"]` · Then «1 Zip»; When `zips: ["90001", "  "]` · Then «1 Zip»; When `zips: ["90001", "90002"]` · Then «2 Zips»

#### Scenario: Лише counties без придатного штату не показуються
- Given та сама картка з `counties: [c1]`, `states: []` · When вона рендериться · Then «—» (не «1 County»), і банер `[data-testid=automatch-issue-title]` поруч читається «No target area selected»; Given `states: [""]`, `counties: [c1]` · Then «—» і той самий банер; Given `states: ["CA"]`, `counties: [c1, c2]` · Then «1 State | 2 Counties»

#### Scenario: Top cities рахуються лише від одиниці
- Given та сама картка без штатів і ZIP · When `top_cities: 0` · Then «—»; When `top_cities: null` · Then «—»; When `top_cities: 1` · Then «1 Top cities» (як сьогодні, без зміни тексту)

#### Scenario: Придатне значення поруч із порожнім рахується як geo
- Given активна програма `states: ["", "AZ"]` (`counties: []`) · When рендериться · Then «1 State», бейдж «Active», `[data-testid=automatch-issue-title]` відсутній; Given `active_zips: true, zips: ["90001", "  "]` · Then «1 Zip», бейдж «Active», банера нема

#### Scenario: Придатна geo показується як раніше
- Given активні програми з `states: ["CA"], counties: [c1]`, з `top_cities: 5`, з `zips: ["90001", "90002"]` · When рендеряться · Then «1 State | 1 County», «5 Top cities», «2 Zips» відповідно, і бейдж «Active»

#### Scenario: Браузер, картки без придатної geo показують тире поруч із банером
- Given свіжий користувач e2e, `GET /api/subscriptions/user-list` підмінений одним документом з `date_end` у майбутньому (guard `auto-match-list.guard.ts:16-17`), `GET /api/subscriptions/all` підмінений сімома активними програмами: counties-only, `states: [""]`, `states: ["", "  "]`, `zips: ["  "]`, `zips: ["90001", "  "]` (`active_zips: true`), `states: ["AZ", ""]` і контрольна `states: ["CA"]` + 1 county · When користувач відкриває `/auto-match` · Then перші чотири картки показують «—» в `[data-testid=automatch-geo]` і «No target area selected» в `[data-testid=automatch-issue-title]`, п'ята — «1 Zip» без `automatch-issue-title` і з бейджем «Active», шоста — «1 State» без банера, контрольна — «1 State | 1 County» без банера

_Provenance:_ ISTL-7793 · `automatch-program-card.component.spec.ts` · unit · ISTL-7793 · `UI-AUTOMATCH-LIST-01` · e2e

### Requirement: Admin settings save refused by the backend
The admin "Settings" form (`app-subscription2-admin`, in every host it is mounted in) SHALL, when `PATCH /api/subscriptions/:id` fails, hide its loader, show the response's `message` in the info modal, leave the stored program as it was and keep every other edit of the same submit in the form (nothing was saved); when the refusal is `type: 'target_area_required'` it SHALL put the "Active zips" toggle back to the stored program's mode; any other refusal (including `409 concurrent_update`) SHALL leave the toggle as the admin set it; the toggle's payload SHALL stay as today (no local refusal). When the backend accepts the save (a draft, or a program already without a target area) the toggle SHALL stay in its new position.

#### Scenario: Увімкнення Active zips на активній програмі відхилено
- Given адмін-форма на активній програмі `active_zips: false, states: ["CA"], counties: [c1], daily_budget: null` · When адмін вмикає «Active zips», ставить `daily_budget` 50 і натискає Save, а запит падає `400 { message: "Select at least one state or ZIP code — this program is active and can't receive leads without a target area.", type: 'target_area_required' }` · Then `update` викликано один раз з `_id` програми і даними, що містять `{ key: 'active_zips', value: true }`, `{ key: 'states', value: [] }`, `{ key: 'counties', value: [] }`, `{ key: 'top_cities', value: 'null' }`, `{ key: 'daily_budget', value: 50 }`; `MatDialog.open` викликано з `InfoComponent` і `{ msg: <message>, error: true }`; `formLoad()` — false; контрол `active_zips` знову false; контрол `daily_budget` і далі 50; `subscriptionStore.subscription()` той самий об'єкт, що й до запиту (`daily_budget: null`)

#### Scenario: Вимкнення Active zips на активній ZIP-програмі відхилено
- Given адмін-форма на активній програмі `active_zips: true, zips: ["90001"]` · When адмін вимикає тогл, зберігає, запит падає тим самим 400 · Then дані запиту містять `{ key: 'active_zips', value: false }` і `{ key: 'zips', value: 'null' }`; після відмови контрол `active_zips` знову true, лоадер знятий, модалка з повідомленням показана

#### Scenario: Лоадер зникає під OnPush-хостом
- Given та сама форма, змонтована в тестовому хості з `ChangeDetectionStrategy.OnPush` · When Save, запит падає 400 `target_area_required`, хост перевіряється (`fixture.detectChanges()`) · Then `[data-testid=subscription-admin-loader]` відсутній у DOM (з простим полем він лишався б — хост не брудний)

#### Scenario: Інша відмова лишає правки адміна
- Given та сама форма, тогл увімкнено · When запит падає `400 { message: 'Custom rate is invalid', type: 'validation_error' }` · Then модалка показує «Custom rate is invalid», `formLoad()` — false, контрол `active_zips` лишається true; When натомість запит падає `409 { message: '…', type: 'concurrent_update' }` · Then модалка показує цей текст, `formLoad()` — false, контрол `active_zips` лишається true, `subscription()` незмінний

#### Scenario: Прийняте збереження лишає тогл у новому положенні
- Given адмін-форма на чернетці `active: false, active_zips: false, states: []` · When адмін вмикає тогл, зберігає, запит відповідає програмою `{ _id, active_zips: true, states: [], zips: [] }` · Then `subscriptionStore.subscription()` дорівнює відповіді, контрол `active_zips` — true, `formLoad()` — false, `MatDialog.open` викликано з `{ msg: 'AutoMatch updated', success: true }`; Given активна програма, що вже без geo (`active: true, states: [""]`, ticket.md:211 — BE не відмовляє) · When те саме · Then те саме

#### Scenario: Браузер, адмін вмикає Active zips на активній програмі без ZIP
- Given адмін `autotest+admin@` залогінений, `GET /api/subscriptions/all` підмінений однією активною програмою `states: ["CA"]` + 1 county, `active_zips: false`, `PATCH /api/subscriptions/<id>` підмінений `400 { message, type: 'target_area_required' }` · When адмін натискає Settings на картці, вмикає `[data-testid=subscription-admin-active-zips]`, натискає `[data-testid=subscription-admin-save]` · Then рівно один PATCH надіслано, інфо-модалка показує повідомлення з 400, `[data-testid=subscription-admin-loader]` схований, тогл знову не увімкнений, діалог налаштувань і далі відкритий; When адмін закриває інфо-модалку і діалог кнопкою «Close» · Then картка програми показує «1 State | 1 County» в `[data-testid=automatch-geo]`, `[data-testid=automatch-issue-title]` відсутній, бейдж «Active», другого PATCH не було

_Provenance:_ ISTL-7793 · `subscription2-admin.component.spec.ts` · unit · ISTL-7793 · `UI-AUTOMATCH-UPDATE-05` · e2e
