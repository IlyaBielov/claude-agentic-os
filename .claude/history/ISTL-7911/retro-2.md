---
key: ISTL-7911
retro: 2
returns: R1
round: r1
date: 2026-10-28T15:32:22+02:00
verdict: mixed
---
# ISTL-7911 · ретро 2 — QA повернув 8 пунктів: три наші (buy-out без 48, статичний hold_price, hold_total_time 1 замість null), решта — рішення гейтів, BE або старе

## Що повернули
- R1 · jira · Danylo Lozenko · 2026-10-28 — 8 пунктів (коментар 37466, `work/ISTL-7911/ticket.md:343-359`). Сортування нижче, у «Чиє це».

## Чиє це
Усе відтворюється на HEAD гілки `2bb985099` (у dev через `c7672a431`). Код тікета — коміт `41c9cba08`, база — `4425e6294` (гілка ISTL-7853). Вимога після шипу не змінилась: архівний `r1/ticket.md` = живий `work/ISTL-7911/ticket.md`, різниця лише в коментарях.

| # | що | чиє | доказ |
|---|---|---|---|
| 1 | non-premium бачить «No hold» з одним закресленим пунктом, підказка B — текст HOLD_TIME[0] | **рішення гейту** + **питання PM** (open question 3: міняти copy чи BE) | `r1/state.md:5` — `research gate: 1h холд — не-premium бачить існуючий текст HOLD_TIME.title «No hold» … AC 21 тікета ще каже «1-hour hold для всіх»`; BE сам скидає холд: `ispeedtolead-be/controllers/orders.js:2353-2357` |
| 2 | buy-out (sale) шле `hold_time=1`, `product_name 'lead'` замість `48_hours_hold` | **наше** → втеча 1; **питання PM** (AC27 проти AC28) | `41c9cba08` `lead-checkout.store.ts`: `isDefault`-преселект 48 прибрано (`selectedHoldTime = isHoldPeriodHidden ? … : null`), `hold_time: … ?? 1` замість `?? 0`; `analytics.feature.ts:197` `HOLD_ANALYTICS_TYPE[holdTime] \|\| 'lead'` |
| 3 | «Step 1 of 2» сховано на ≤991px | **старе + рішення гейту**, питання до дизайну | ≤767 ховав ще ISTL-7853 (`lead-checkout-steps.component.scss`, `&__counter { display: none }`); 768–991 — наш `41c9cba08` (767 → 991, поправка D6, `r1/state.md` — `plan gate: Затвердити → /dev-implement (amendments D1–D8 approved)`); `r1/design.md:27` — «Праворуч «Step 1 of 2» … (на mobile нема)» |
| 4 | `cart_lead_hold_option_click` шле статичний `hold_price` (50 / 0) | **наше** → втеча 2 | `41c9cba08` `lead-checkout-hold-choice.component.ts`: `HOLD_TIME.find(item => item.holdTimeValue === option.value)`. Старий `select-hold` передавав запис зі `store.holdTime()` з цінами з /leads/price (`41c9cba08^:…/lead-checkout-select-hold.component.html:7`) |
| 5 | purchase для non-premium шле `hold_total_time 1`, а в замовленні null | **наше** → втеча 3 | `41c9cba08` `analytics.feature.ts` `hold_total_time: order.hold_total_time ?? holdTime ?? null` (так само в `lead-checkout-datalayer.service.ts`); BE поле видаляє: `orders.js:2355-2356` `req.body.hold_total_time = 0; delete req.body.hold_total_time;` |
| 6 | thank-you у Coupon Club: «Free» замість «Included», $235 замість $155 | **старе** (є на main) | `41c9cba08` не чіпає `pages/lead-checkout-order-complete/**`; «Free» без гілки CClub — `lead-checkout-order-complete-summary.component.html` на `41c9cba08^`; `leadPrice: originalPrice() \|\| leadPrice()` — `lead-checkout.component.ts:107` (`767c57811`); пласка ціна CClub у checkout — `598a1f48b` (ISTL-7129, у main) |
| 7 | помилка Apply купона зі старими назвами «1 Hour» / «Exclusive» | **не наше — BE** + **питання PM** | текст 403 від BE: `ispeedtolead-be/controllers/coupons.js:958-959`; `r1/plan.md:168` — «FE показує текст 403 від BE як є … текст — BE-контракт»; AC19 вимагає нових назв лише в діалозі попередження, а FE-діалог їх має (`hold-coupon-warning.ts`) |
| 8 | `?coupon=` з URL не застосовується | **не підтверджено** — питання до QA (точка входу, варіант, акаунт) | `UI-LEADFEED-FLOW-14` passed 5× (останній на `7a799f04`, 2026-10-27 22:35, `work/ISTL-7911/e2e-runs.tsv`); `r1/verify.md:106` — «/leads?coupon=TEST20 … у summary «Coupon applied: TEST20» і рядок Discount −$39» |

## Втеча 1 · plan · buy-out змінено всупереч AC28 рішенням планувальника, гейт про це не спитав
- де мали зловити: Plan. План сам знайшов конфлікт AC27 («нічого в single-lead checkout не шле 48») з AC28 («buy-out без змін»): з `isDefault` зникає 48-преселект, тож sale не може лишитися як був. Конфлікт двох критеріїв вирішує автор тікета, тобто це Open question до Yevhenii. План записав його як Decision.
- доказ: `r1/plan.md:157` — «Не-exclusive checkout (sale/active) без `isDefault` отримує `selectedHoldTime: null`, `priceFilter.hold_time: 1` — свідома зміна … альтернатива (лишити 48 для sale) суперечить AC27» · `r1/plan-critic.md:30-32` — «**28** · missing-scenario · planner — Не вказано початковий холд sale/active-checkout … ✎ … Зміну product_name з '48_hours_hold' на інше значення записати в Decisions як свідому» · `r1/state.md` — серед `plan gate:` / `plan settled` нотаток нема жодної про buy-out
- чому пропустили: критик побачив зміну, але класифікував її як `missing-scenario · planner`, а не `contradicts-ticket · person`, і сам порадив «записати в Decisions». Decision з'явилася на проході Revise, після критики, тому її вже ніхто не перевіряв. Decisions на гейті не питають (`rules/phase-report.md` § 3). FE-IMPACT суперечить сам собі: `:18` «sale / buy-out leads … keep their current flow», а `:46` «sale checkout now prices with `hold_time=1`».
- тип: adherence — `.claude/agents/planner.md:23-24` (Hard rule 4: відступ від правила тікета — Open question, ніколи не Decision) · `.claude/agents/plan-critic.md:53-66` (Decision проти правила людей → `contradicts-ticket`)
- урок: Decision, що відступає від критерію тікета або зважує один критерій проти іншого і не цитує відповіді з гейту, ловить лінтер перед гейтом плану. Її переносять в Open questions.
- scope: *
- зміна: script · `.claude/scripts/scenarios-lint.sh` § 7 (новий, перед `# ── report`) — перевірка `### Decisions` у сусідньому `plan.md`; історію записати в `.claude/rationale/scenarios-lint.md` `## L-102`
  ```bash
  # ── 7. plan.md Decisions: one that departs from or weighs the ticket's criteria is the reporter's call
  # (planner.md Hard rule 4) unless it cites a gate answer — a Decision is never asked at the gate (L-102)
  P="$(dirname "$F")/plan.md"
  decisions() { awk '/^### Decisions/{d=1;next} d&&/^###? /{d=0} d{print NR":"$0}' "$P"; }
  if [ -f "$P" ]; then
    while IFS=: read -r ln _; do
      N=$((N+1)); printf '%s:%s  %s\n' "$P" "$ln" "a Decision departs from a criterion — move it to ### Open questions, the ticket's rule recommended (planner.md Hard rule 4), or cite the gate answer"
    done < <(decisions | grep -E 'AC ?[0-9]+' | grep -iE 'суперечить|всупереч|відступ|свідом[аий] змін|contradict|depart' | grep -viE '\buser\b|gate|гейт')
  fi
  ```
- спрацювало б: так. Бектест на 28 архівних `plan.md` дав рівно одне спрацювання, і це `ISTL-7911/r1/plan.md:157` (без хибних). Знахідка lint повертає план планувальнику (`skills/dev-plan/SKILL.md` § gate: «Findings → send the planner back»). Open question потім питають на гейті завжди, тож AC27 проти AC28 потрапило б до Іллі або Yevhenii до коду, а FE-IMPACT мав би одне рішення замість двох суперечливих рядків.
- існуючий урок: L-023 (2026-10-15, до `archived:` раунду) — не спрацював. Правило є і в planner, і в критику, але Decision народилась на Revise після критика, а критик сам її туди й направив. Тут потрібна механіка, а не ще один абзац.

## Втеча 2 · plan · новий крок A передає в подію статичний запис HOLD_TIME, а не живий зі store
- де мали зловити: Plan, інвентаризація того, що прибирається. Старий `lead-checkout-select-hold` викликав `setHoldTime` і `cartLeadHoldOptionClick` з записом зі `store.holdTime()` (ціни з /leads/price). План замінює його на view-model `holdChoiceOptions` без ціни і не каже, звідки береться аргумент виклику. Сценарій події пінить лише `hold_type`.
- доказ: `r1/plan.md:94` — «`@for (option of store.holdChoiceOptions(); track option.value)` … інакше гейт купона (step 7) → `store.setHoldTime(holdTime)` + `datalayer.cartLeadHoldOptionClick` (AC24)» · `r1/scenarios.md:168` — «When клік по картці · Then `cart_lead_hold_option_click` з `hold_type`» · `r1/verify.md:128` — «клік «Unlimited hold» → `cart_lead_hold_option_click` з hold_type `exclusive_hold`, hold_price 50, cart_total 411» (lead_price 321, тобто справжня надбавка 90)
- чому пропустили: сценарій назвав одне поле payload, і спека написана так само: `lead-checkout-hold-choice.component.spec.ts:179-181` `expect.objectContaining({ holdTimeValue: 666 })`. Статична копія її проходить. Verify мав неправильне число у власному доказі (50 при надбавці 90) і поставив PASS, бо перевіряв лише `hold_type`.
- тип: adherence — `.claude/agents/planner.md:44-47` (Removal inventory: «Deleting, replacing … list EVERY behavior it provided») · `.claude/agents/plan-critic.md:86-88` (лінза L-004 називає input / guard / flag / condition, але не компонент і не аргументи його викликів)
- урок: компонент, який план замінює, — теж «removal». Кожен його виклик (метод store, подія аналітики) зберігає джерело аргументів, або план записує зміну.
- scope: *
- зміна: consolidate · `.claude/agents/plan-critic.md` § Mode `lessons` — лінзу L-004 розширено на замінений компонент і джерело аргументів його викликів. Речення-історію з шапки режиму перенести в `.claude/rationale/plan-critic.md` `## L-103` · −56 B (+75 / −131)
  ```diff
  -them). Return one `checks` entry per item (`id` = the L-id, `pass` · `gap` · `n/a` with evidence). The planner carries each of these as a rule and still missed them (the writer reads its plan through the
  -reasoning that wrote it). Answer each one that the ticket touches against the plan in your prompt AND the
  +them). Return one `checks` entry per item (`id` = the L-id, `pass` · `gap` · `n/a` with evidence). Answer each one that the ticket touches against the plan in your prompt AND the
  @@
  -- **L-004 Removal** — for every input, guard, flag or condition the plan removes or loosens: grep its reads;
  -  does what it gave on EACH transition that reads it (open, update, close, clear, navigate) keep a scenario,
  -  a Decision or a paired-negative row? A removed opt-out keeps each host's `navigate` (`canActivate` + a row). (L-051)
  +- **L-004 Removal** — for every input, guard, flag, condition or component the plan removes, replaces or loosens:
  +  grep its reads and its calls; does what it gave on EACH transition (open, update, close, clear, navigate),
  +  each call's arguments from the same source, keep a scenario, a Decision or a paired-negative row? A removed
  +  opt-out keeps each host's `navigate` (`canActivate` + a row). (L-051, L-103)
  ```
- чому не скрипт: «звідки береться аргумент виклику в новому компоненті» — це семантика плану проти старого коду. Grep може знайти, що компонент видалено, але не те, що view-model втратив ціну.
- спрацювало б: так, середня впевненість. Лінза в режимі `lessons` ґрепнула б виклики `lead-checkout-select-hold` (`store.setHoldTime(holdTime)`, `cartLeadHoldOptionClick(holdTime)`, де `holdTime` — з `@for … of store.holdTime()`). Крок 16 бере опцію з `holdChoiceOptions` без ціни, тож це gap `missing-scenario` із Then «`hold_price` — ціна з /leads/price». Спека з таким Then червона на `HOLD_TIME.find`.
- існуючий урок: L-004 / L-051 (до раунду) — не спрацювали. Лінза не називає «компонент» і «аргументи виклику», а критик знайшов з того ж компонента лише no-op повторного кліку (`r1/plan-critic.md` — «**24** … Повторний клік по вже обраній картці A»).

## Втеча 3 · plan · `hold_total_time` у purchase зроблено з фолбеком на вибір через хибно прочитаний BE
- де мали зловити: Plan, перевірка передумов. Decision сама каже, що передумова не доведена. Планувальник мав доступ до stl-dev (Do 6) і до коду BE. Наступний рядок після `= 0` видаляє поле, тож у замовленні немає нічого, і фолбек пише вибраний 1.
- доказ: `r1/plan.md:175` — «`hold_total_time` у purchase — спочатку з відповіді BE (`order.hold_total_time`), потім з `selectedHoldTime`: для не-premium з холдом 1 BE скидає холд (orders.js:2351-2357 → 0 у :2384/:2391), і подія має писати 0, а не 1 … Чи повертає `/orders` це поле — не доведено (шейп відповіді не знайдено), тому spec пінить обидві гілки» · `r1/scenarios.md:317` — «order `{hold_total_time: 0}` + selected 1 → `hold_total_time 0`; order без поля → 1» · `orders.js:2355-2356` — `req.body.hold_total_time = 0; delete req.body.hold_total_time;`
- чому пропустили: Decision, яка сама визнає передумову недоведеною, пройшла далі як Decision. Premise prover її не взяв (у `r1/plan-critic.md` § Premises refuted / unproven її нема), а свої DB-передумови позначив «агент має лише read-only git … перевірити не можу». Хибне «BE скидає в 0» пішло в critic (`r1/plan-critic.md:6`), у план (`:172`) і в FE-IMPACT (`:71` «turns a 1-hour hold into 0»). Verify водив AC26 лише на premium-акаунті, тож non-premium гілку не бачив ніхто.
- тип: adherence — `.claude/agents/plan-critic.md:74` («Only `refuted` and `unproven` become gaps») · `.claude/agents/planner.md:73-76` (Do 6: «field exists, real type, nullability … one real document»)
- урок: Decision, яка спирається на передумову, що сама називає недоведеною, ловить лінтер перед гейтом. Її доводять (код BE, один документ stl-dev) або питають.
- scope: *
- зміна: script · `.claude/scripts/scenarios-lint.sh` § 7 (той самий блок, що в уроці L-102, всередині `if [ -f "$P" ]`); історію записати в `.claude/rationale/scenarios-lint.md` `## L-104`
  ```bash
    # 7b. a Decision resting on a premise it calls unproven: prove it (BE code, one stl-dev document) or ask it (L-104)
    while IFS=: read -r ln _; do
      N=$((N+1)); printf '%s:%s  %s\n' "$P" "$ln" "a Decision rests on a premise it calls unproven — prove it (BE code, one stl-dev document) or make it an Open question"
    done < <(decisions | grep -iE 'не доведено|не перевірено|не встановлено|unproven' | grep -viE 'інакше|leave')
  ```
- спрацювало б: так, середня впевненість. Бектест на 28 архівних планах дав 2 спрацювання: `ISTL-7911/r1/plan.md:175` (ця втеча) і `ISTL-7706/r1/plan.md:68` (справжня неперевірена DB-передумова). Хибних нема після виключення «не доведено інакше» / «would leave … unproven». Повернутий планувальник має `mcp__mongodb__find`: одне non-premium замовлення з холдом показало б, що поля нема. Тоді фолбек на вибір прибрали б (`?? null`) або спитали б. Чи дочитав би він `delete` у коді — не гарантовано, тому «середня».
- існуючий урок: L-024 (до раунду) — формально виконано: Decision цитує `file:line` і каже «не доведено». Урок не вимагає довести передумову перед гейтом, тож він не міг цього зловити, і L-104 закриває саме цю щілину.

## Регресійний сценарій для фіксу
- Given A, `/leads/price` повернув `sale_price 321`, `hold_time_exclusive_price 411` / When клік по картці Unlimited / Then `cart_lead_hold_option_click` несе `hold_price` з цієї відповіді, а не 50 з `HOLD_TIME` — unit · AC24
- Given non-premium покупець, відповідь замовлення без `hold_total_time` / When стріляє `purchase` / Then `hold_total_time` null, а не 1 — unit · AC26
- Given sale (buy-out) лід / When checkout відкрито й оплачено / Then `/leads/price`, purchase-attempts і `purchase.product_name` такі, як вирішить відповідь на питання AC27 проти AC28 (до відповіді — не змінювати) — unit · AC28

## Без уроку
- П. 1 — рішення Іллі на research-гейті з відкритою розбіжністю перед очима (нотатка гейту прямо каже «AC 21 тікета ще каже «1-hour hold для всіх»»). Critic підготував питання Yevhenii (`r1/plan-critic.md:6`), план його закрив як `settled` відповіддю людини (`r1/state.md:10`). Система показала все; лишається open question 3 до PM: copy чи BE.
- П. 3 — ≤767 сховав ще ISTL-7853, а дизайн прибирає лічильник на мобільному (`design.md:27`). Розширення до 991 — поправка D6, затверджена на гейті плану. Питання до дизайну про планшетну ширину, не втеча.
- П. 6 — є на main (ISTL-7129 і старіший thank-you summary), диф його не чіпає. Чи лагодити в цьому тікеті — рішення людини.
- П. 7 — текст формує BE (`coupons.js:958-959`), план це задокументував (`plan.md:168`), тікет каже «Backend: not required». Питання до PM: перейменувати рядки на BE чи мапити на FE.
- П. 8 — наші докази кажуть протилежне (e2e FLOW-14 ×5, ручний verify A). У звіті нема точки входу, варіанта й акаунта, і QA сам питає. Спершу кроки відтворення, потім вердикт.
