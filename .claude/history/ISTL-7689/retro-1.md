---
key: ISTL-7689
retro: 1
kind: session
round: live
date: 2026-10-15T16:08:50+03:00
sessions: 2
lost: 68
---
# ISTL-7689 · ретро сесії 1 — фікс-раунд після QA: три додаткові раунди виправлень, два з них через хибні передумови плану

## Як пройшло
- шлях: research → workspace → plan → specs → implement ×4 → verify ×4 → review ×4 (третій понад ліміт, за рішенням користувача) → push ×2 → impact ×2 → merge
- час: робота ~1:13 · чекання на людину ~0:32 · втрачено на тертя ~68 хв
- точність: план прийняв дві хибні передумови: правило підпису автора пішло всупереч хендофу BE, а 403 від BE нібито «не залежить від типу тікета». Обидві спіймали до мержу (рев'ю r1 і FE-Impact), тож у dev пішла правильна поведінка. Остаточна точність не постраждала, постраждав час.

## Тертя 1 · system · `.claude/agents/planner.md` · правило підпису автора вирішили як технічний вибір розробника всупереч хендофу BE, а BA обрала правило з хендофу через три години
- що сталось: Vladimir у хендофі (14.10) і QA (13.10) запропонували одне правило: ім'я автора, коли `!is_from_admin && user._id !== issue.user`. План записав його як Decision і рекомендував правило на кожен вигляд. Гейт плану спитав про це розробника, і той прийняв рекомендацію. На FE-Impact це розходження спливло знову (E34). Користувач відповів: «Кому це питання можна задати бо я не можу сам приймати рішення» (E36), а потім «Не сильно зрозумілий текст» (E37). Upload відклали, сесія закрилась, Natalia відповіла «як пропонує Вова». Далі ще один повний цикл: implement → verify → review → push → impact.
- доказ: `plan.md` § Decisions — «chose per-view rules over the single Jira rule `user._id !== issue.user` for both: the single rule would stop labeling the Owner's messages for a buyer, which the living spec requires» · транскрипт `405a10f6:554`, гейт плану — «Єдине правило з Jira «автор ≠ власник тікета» для всіх прибрало б у Buyer ім'я Owner…», варіанти `Правило на кожен вигляд` · `Одне правило з Jira` · `ticket.md:488` — «Показувати ім'я автора, коли !message.is_from_admin && message.user._id !== message.issue.user» · `session-trace.md` E36 · `state.md` — «note: report-back gate: Автор — Natalia (Slack 2026-10-15): one rule as Vladimir proposed; fix-list round 3»
- ціна: ~27 хв. Раунд 3 від `implement started 15:32:02` до `report-back gate 15:57:07` — це ~25 хв (implement 5 · verify 3 · review 1 · другий push 3 · другий impact 1,5 разом із чеканням на гейтах). Ще ~2 хв пішло на незрозумілу суперечку на FE-Impact (E34→E37). Чекання на відповідь BA тут не враховано: якби спитали на Plan, вона прийшла б паралельно з реалізацією.
- причина: планувальник побачив, що правило з тікета суперечить поведінці, яку ми самі випустили в раунді 1 (living spec), і вирішив це як Decision. За Decision гейт питає розробника. Те, що правило належить людям тікета, а розбіжність стосується того, що бачить користувач, тобто це питання до BA, не до розробника, нічого в системі не відрізнило. Гейт не назвав ні автора правила, ні того, хто має вирішувати. Головний цикл знайшов Natalia через `team.json` лише на кроці 9.
- урок: якщо план відходить від правила, яке люди тікета записали про те, що бачить користувач (опис, AC, хендоф BE, коментар QA), це Open question до репортера тікета, а не Decision. Рекомендованим іде правило тікета, і до питання додається приклад, що бачить кожен глядач.
- зміна: agent · `.claude/agents/planner.md` § Decisions — абзац під шаблоном `### Decisions`
  ```
  A call that departs from a rule the ticket's own people wrote down for what a user sees — the
  description, an AC, a BE handoff or a QA comment — is not a Decision: the developer cannot own it.
  Write it under ### Open questions, addressed by name to the ticket's reporter (the digest's
  `… · <reporter> → <assignee>` line), the ticket's rule FIRST and recommended (its author, date and
  quote), the plan's alternative second, and one concrete example of what each viewer sees under each
  rule — the developer forwards it as is. That our own earlier round shipped the other behavior is a
  reason in the question, never the recommendation. ISTL-7689: «одне правило з Jira» (Vladimir's BE
  handoff 14.10, QA 13.10) was a Decision recommended against at Plan; the BA chose it 3 h later — a
  fix round, a second push and a second FE-IMPACT.
  ```
- спрацювало б: так. Гейт плану поставив би рекомендованим варіантом правило Vladimir із питанням до Natalia, і AC1 реалізували б один раз саме за правилом, яке вона потім обрала. Раунду 3 і суперечки на FE-Impact не було б.
- повторюється: ISTL-7684, ISTL-7706, ISTL-7793 (`.claude/agents/planner.md`, 5× · ~71 хв)
- існуючий урок: L-015 стосується лише урізання скоупу на непідтвердженій підставі. Тут скоуп не урізали, тож урок не спрацював і не мав спрацювати.

## Тертя 2 · system · `.claude/agents/planner.md` · рішення про поле відповіді спиралося на неперевірене твердження про BE і зайвий раунд виправлень
- що сталось: план стверджував, що BE дає 403 на пост support без `issues_update` «незалежно від типу тікета». На цьому трималося питання гейту плану «Відповідь», і користувач обрав рекомендоване «На будь-якому тікеті». Рев'ю r1 прочитало guard у BE і показало, що це неправда: власник тікета і члени компанії проходять. Через це був fix-list round 1.
- доказ: `plan.md` § Decisions — «the BE 403 on a support post does not depend on the ticket type» · `review.md:7` — «The plan Decision «BE 403 does not depend on the ticket type» is wrong: `ispeedtolead-be/controllers/issueMessages.js:212-221` returns 403 only when `!fromUser && !isSupport`» · `research.md` user-context, review gate — «plan-gate pick «на будь-якому тікеті» rested on a wrong premise»
- ціна: ~14 хв. Раунд виправлень 1 тривав від `implement started 13:51:43` до `review done 14:05:03`: implement 5 · verify 5 · review 1,5 разом із гейтами.
- причина: правило «Premises are checked» вимагає `file:line` лише для Then, що описує наявну поведінку FE. Твердження про поведінку BE всередині Decision чи Open question під нього не підпадає, тож планувальник написав його з пам'яті. Скаут мав 6 збоїв (E9, E10) і guard BE не знайшов.
- урок: якщо Decision чи Open question спирається на те, що робить BE, вони цитують `file:line` guard-а в BE. Інакше передумова в питанні позначається як неперевірена.
- зміна: agent · `.claude/agents/planner.md` § Do 2 — пункт «Premises are checked, not assumed.» доповнити
  ```
  - **Premises are checked, not assumed.** A Then that claims existing behavior ("as on main",
    "a plain search is not a filter") cites the `file:line` that proves it. So does a Decision or an
    Open question that rests on what the BE does («BE 403s regardless of …», «BE accepts only …»): cite
    the BE guard's `file:line` (WebStorm MCP, else grep `ispeedtolead-be`), or say in the question that
    the premise is unproven. ISTL-7689: «the BE 403 on a support post does not depend on the ticket type»
    decided the reply-box pick at the gate; `issueMessages.js:212-221` accepts the owner and the
    company's members — review round 1 caught it, one fix round.
  ```
- спрацювало б: так. Guard на 10 рядків прямо показує умову `fromUser = owner OR canWriteToCompanyIssue`, тож Decision одразу був би «лише на чужому тікеті», і раунду 1 не було б.
- повторюється: ISTL-7684, ISTL-7706, ISTL-7793 (`.claude/agents/planner.md`)
- існуючий урок: немає. L-015 стосується передумов урізання скоупу, а не рішень на гейті.

## Тертя 3 · decision · — · старий баг з `canReply` (роль null) виправили в цьому тікеті, і це дало ще один раунд і третій раунд рев'ю
- що сталось: у рев'ю r2 знайшли старий баг (🟣): поки роль ще null, `canReply` дорівнює true навіть для observer. Рекомендовано було «Відкинути», користувач обрав «Виправити в цьому тікеті» (E24, E25). Після цього раунд виправлень 2 і рев'ю r3 понад ліміт, теж за рішенням користувача.
- доказ: `session-trace.md` E24 — «Старі баги: «Виправити в цьому тікеті» — варіант 2/2 (не рекомендований)» · `state.md` — «note: review gate: Раунд 3 на дельту — user lifted the 2-round cap»
- ціна: ~14 хв, від `implement started 14:06:28` до `review gate: approved 14:20:17`. Натомість у dev не пішов реальний баг.
- причина: свідомий вибір з повною інформацією. Селектор назвав і стан, і `Раунд виправлень: 1 · раунд рев'ю 2 з 2`. Вибір збігається зі сталим правилом користувача «фікс у цьому тікеті або відкинути, без follow-up задач».
- урок: немає. Рішення людини з видимою ціною, і система показала все, що треба.
- спрацювало б: ні → урок не пропоную
- повторюється: вперше
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/fe-check.sh` · `ac <n>` обрізає перший символ у шляхах спеків інших критеріїв, і цикл по критерію не працював у жодному з 4 раундів implement
- що сталось: кожен `fe-check.sh ISTL-7689 ac <n>` падав (E13, E19, E28, E40) з повідомленням «warm runner does not know 1 spec file(s): rc/app/pages/…». Шлях, який він показує, належить іншому критерію, тому здавалося, що файли AC переплутано. Implementer щоразу обходив це через `suite`, і `ac-runs.md` має лише штампи suite.
- доказ: `session-trace.md` E19 (`a:ae30e73a:50`) — «warm runner does not know 1 spec file(s): rc/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.store.spec.ts — restarting the warm runner … RESULT: FAIL (ac) in 67 s» · `state.md` — «note: implement — fe-check ac <n> could not resolve spec-map paths (rc/app/… mangled, AC1/AC2 files swapped)» · `lib/ac-specs.ts` на тому ж дереві повертає правильні шляхи (`AC1\tsrc/app/…`). Ламає їх `fe-check.sh:382` — `elif [[ "$p" != !* ]]; then p="${p#?}"; others+=("$p")`: `${p#?}` знімає БУДЬ-ЯКИЙ перший символ, а не лише префікс `?`.
- ціна: ~6 хв. Це 4 пусті запуски по 52–70 с разом із перезапуском warm runner, плюс обхідні дії implementer. Точність теж постраждала: вердикту по критерію, заради якого існує `ac <n>`, не було жодного разу.
- причина: у шаблоні bash параметр `?` означає будь-який один символ. Рядок мав прибрати сигіл `?` (сценарій без тесту), а прибирає `s` у `src/`. Той самий недолік у циклі `kfiles`: `?`-рядок потрапляє туди з префіксом. Селфтесту для `ac` з двома критеріями немає.
- урок: сигіл у рядку вердикту знімають як літерал (`${p#\?}`), ніколи як `?`. Шлях, що йде в раннер, перевіряють `-f` до запуску.
- зміна: script · `.claude/scripts/fe-check.sh` § step_ac — рядки 382 і цикл `kfiles` нижче
  ```diff
  -    elif [[ "$p" != !* ]]; then p="${p#?}"; others+=("$p"); [[ " ${other_keys[*]} " == *" $key "* ]] || other_keys+=("$key")
  +    elif [[ "$p" != !* ]]; then p="${p#\?}"; others+=("$p"); [[ " ${other_keys[*]} " == *" $key "* ]] || other_keys+=("$key")
  …
  -      for line in "${AC_LINES[@]}"; do IFS=$'\t' read -r key p _ <<<"$line"; [ "$key" = "$k" ] && [[ "$p" != !* ]] && kfiles+=("$p"); done
  +      for line in "${AC_LINES[@]}"; do IFS=$'\t' read -r key p _ <<<"$line"; [ "$key" = "$k" ] && [[ "$p" != !* ]] && kfiles+=("${p#\?}"); done
  ```
- спрацювало б: так. `others` отримає `src/app/…`, warm runner знає цей файл, і `ac 1`/`ac 2` дають власний вердикт замість FAIL.
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · system · `.claude/rules/phase-report.md` · на «Обговорити» головний цикл відповів прозою, а не селектором, і користувач мусив вимагати AskUserQuestion
- що сталось: на гейті Research обидві суперечки отримали «Обговорити» (E3, E4). Цикл записав нотатки й відповів текстом разом із повторним дайджестом. Користувач написав «Задай питання через AskUserQuestion» (E5) і лише тоді отримав селектор. На FE-Impact «Обговорити» теж дало прозове пояснення, після якого користувачу знову довелося питати самому (E36).
- доказ: `session-trace.md` E5 — «Задай питання через AskUserQuestion» · транскрипт `405a10f6:250` — текстова відповідь замість `AskUserQuestion` · `rules/phase-report.md` § 4 пропонує `Обговорити` в кожній суперечці, але § After the answer не каже, що з ним робити (є лише «An option without a command … do it, present again»)
- ціна: ~4 хв, від 13:16:20 до steer 13:21:13, мінус читання
- причина: `Обговорити` читається як запрошення до розмови. Правило «free text → present the same selector again» стосується вільного тексту, а не вибраної опції, тож на цей варіант воно не поширилось.
- урок: «Обговорити» означає повторно показати той самий селектор, у якому спірне питання переписане прикладом і наслідками, а не відповідати прозою.
- зміна: rule · `.claude/rules/phase-report.md` § After the answer, крок 2 «Act» — додати речення
  ```
  `Обговорити` is not an invitation to answer in prose: present the same call again with that question
  rewritten — one concrete example instead of the rule, what each option changes for the user, and who
  decides when it is not the developer's call — so the next answer is a pick again.
  ```
- спрацювало б: так. E5 не знадобився б, бо після «Обговорити» одразу пішов би переписаний селектор.
- повторюється: вперше
- існуючий урок: немає. У пам'яті є `feedback_gates.md` («every decision via AskUserQuestion»), але на «Обговорити» вона не поширилась.

## Тертя 6 · system · `.claude/scripts/lib/ac-ledger.ts` · `--carry` не може назвати ручний рядок, у якого та сама назва, що й у ★ unit-рядка
- що сталось: у verify r2 цикл хотів перенести ручний рядок AC1 через `ac-ledger.sh open --carry`. Скрипт двічі відмовив (E21), бо назва «неоднозначна», і рядок прогнали заново.
- доказ: `session-trace.md` E21 — «REFUSED: --carry: «Teammate replies… · Support sees which teammate wrote» is ambiguous — use «Requirement · Scenario»» (це вже повна форма `Requirement · Scenario`) · `scenarios.md` Spec map — той самий `Teammate replies… · Support sees which teammate wrote` у рядку `★ unit` і в рядку `verify·manual` · `ac-ledger.ts` `titles()` — `names.filter(n => n === raw || short(n) === raw)`, де `names = map.map(m => m.name)` включає unit-рядки · `state.md` — «note: verify — ac-ledger --carry refused the AC1 manual row … drove it»
- ціна: ~2 хв: два відхилені виклики і зайвий прогін одного ручного рядка агентом verify
- причина: `--drive` і `--carry` працюють лише з runtime-рядками, але кандидатів шукають серед усіх рядків мапи. Unit-рядок ★ і його ручний двійник мають однакову назву за задумом (рядок verify — це живий прогін того самого сценарію), тож будь-яка назва для них неоднозначна.
- урок: назви для `--drive`/`--carry` шукають лише серед runtime-рядків мапи.
- зміна: script · `.claude/scripts/lib/ac-ledger.ts` § titles the caller forces
  ```diff
  -    const hit = names.filter(n => n === raw || short(n) === raw)
  +    // --drive / --carry pick runtime rows only: a ★ unit row sharing its verify twin's title is no candidate
  +    const hit = [...new Set(map.filter(m => m.route !== 'unit').map(m => m.name))].filter(n => n === raw || short(n) === raw)
  ```
- спрацювало б: так. Runtime-рядок із цією назвою один, тож `--carry` переніс би рядок і агент його не проганяв би.
- повторюється: ISTL-7706, ISTL-7793 (`.claude/scripts/lib/ac-ledger.ts`)
- існуючий урок: L-009 і L-019 правили `unmapped` і `changedSince`, а не пошук назв. До цього випадку вони не стосуються.

## Що спрацювало
- Рев'юер r1 перевірив `canReply` проти guard у BE (`issueMessages.js:212-221`, `review.md:7` і матриця відповідності в `review.md:36`) і зловив хибну передумову плану до push, а не після QA. Це той самий крок, який урок 2 переносить на Plan, і з рев'ю його прибирати не треба.
- `/dev-impact` виніс розходження з хендофом BE як суперечку перед upload (E34). Після питання користувача головний цикл знайшов у `team.json`, хто вирішує (Natalia, репортерка тікета), і дав готове повідомлення з прикладом. Рішення BA прийшло до мержу, а не як повернення від QA.
- `fe-check suite` проштампував обидва критерії (`ac_stamp_all`), тож `ac-runs.md` і HUD показували правду навіть зі зламаним `ac <n>`. Implementer обійшов збій без зупинки фази.

## Без уроку
- E2 — `research-write` відхилив takeaway на 163 символи при ліміті 160. Наступний виклик це виправив, тож це шум.
- E9, E10 — скаут натрапив на `;` у scout-bash-guard і на відсутній Grep. `agents/scout.md` виправлено того ж дня в 145fd05 (14:44), уже після цього запуску (13:24).
- Чекання CI вручну: цикл очікування в головному циклі прочитав порожній `conclusion` як «готово» і раз перезапустився. Це tech, ~15 с, і скрипт під таку ціну не потрібен.
- E47 — `phase-launch-guard` відмовив запускати `/dev-merge` після набраного тексту «Коли CI пройде то роби merge to dev». Guard правий, бо вільний текст не запускає фазу, а селектор з'явився за 11 с.
- E33 — python надрукував «0» на FE-Impact. Шум.
- Перерва сесії 14:41 → 15:26 через чекання на відповідь BA — це бізнесове чекання. Його причина вже врахована в терті 1, окремого виправлення в ОС немає.
