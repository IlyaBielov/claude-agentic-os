---
key: ISTL-7856
retro: 1
kind: session
round: live
date: 2026-10-22T15:42:04+03:00
sessions: 2
lost: 96
---
# ISTL-7856 · ретро сесії 1 — дев'ять раундів implement на одну компоненту; п'ять дефектів людина знайшла руками вже після PASS

## Як пройшло
- шлях: research → plan → implement ×7 (раунди fix-list 1–9) · review ×7 (PASS о 13:31, потім ручний тест людини і ще 6 раундів) · push → merge → close. Посередині implement людина чотири рази розширила скоуп: скелетони, пошук на blur/Escape/застосування, × скидає пошук, підсвітка recent на всю ширину.
- час: робота ~4:05 · чекання на людину ~0:46 (за трасою: plan 13 хв, implement 28 хв) · втрачено на тертя ~96 хв
- точність: перший PASS (verify 11/11, 13:31) пропустив блимання й стрибок при закритті панелі, яке знайшла людина. Пізніше вона ще знайшла, що × не скидає застосований пошук, а після входу за URL `search=` лишається в URL. Обидва дефекти з'явились у поправках, які написав сам main loop. Невидимий скелетон і білу смугу на recent-рядку теж знайшла людина, але це нова робота за її ж запитом і CSS, що був до тікета (§ Без уроку).

## Тертя 1 · system · `.claude/scripts/fe-check.sh` · `ac <n>` судить по файлу: червоні тести іншого критерію в спільному spec тримали AC1 червоним
- що сталось: усі критерії мають один файл `istl-search.component.spec.ts`. У раунді 1 Green двічі зупинявся на AC1. Його власні тести були зелені, а червоними були старі тести того самого файлу (`:802 :1104 :1119 :1147`, потім `:625 :660 :2168`). У раунді 2 регресійні тести AC2, червоні за задумом, тримали `ac 1` червоним, і workflow до AC2 так і не дійшов. Далі була зупинка, селектор, людина обрала «Змінити план», поверх ішов імпровізований селектор плану, guard відмовив («Ні, продовжити раунд» не називає команду), і знадобився ще один селектор (E18–E23). Того ж моменту прийшло «Що з тобою сталось зроби задачу вже».
- доказ: `state.md` — «implement stopped — green: AC1 fix + its red spec done, ac 1 red only on the 4 AC2 regression specs of the same file (AC2 not reached — the workflow runs AC1 first)» · `state.md` — «implement stopped — green: AC1 code done, 4 legacy specs the plan rewrites are still red» · `session-trace.md` E22 — «phase-launch-guard.sh: the last label of the latest selector answer ('Ні, продовжити раунд') does not name /dev-implement»
- ціна: ~25 хв. Раунд 2: від зупинки о 12:52 до повторного запуску о 13:03 це три селектори (1.5 + 4.5 + 4.5 хв очікування), плюс повторний прогін до 13:11. Раунд 1: два зайві перезапуски Green із respawn spec-author, ~10 хв.
- причина: `fe-check.sh ac` кладе файл у `red`, щойно в ньому впав будь-який тест (`grep -q "^ FAIL  $p"`). Тоді як `red-proof.sh` уже тримає критерій лише до власних сценаріїв: коментар у `fe-check.sh:505` каже «not to a red neighbour in the same file». L-042 додає до критерію сусідній spec кожного файлу з фікс-пункту, тож у фікс-раунді спільний файл трапляється ще частіше.
- тип: bug
- урок: червоний тест у файлі, який ділять кілька критеріїв, зараховується критерію лише тоді, коли належить одному з ЙОГО сценаріїв. Решту судить suite на Check.
- зміна: script · `.claude/scripts/fe-check.sh` § ac (після заповнення `red`, обидві гілки) + `.claude/scripts/lib/red-scenarios.py` — новий режим `owns`, та сама відповідність заголовків, що й у `check`
  ```bash
  # a red file shared by several criteria is AC<n>'s only when one of ITS scenarios went red;
  # a red test of another criterion or outside every Scenario: block → «red elsewhere», the suite judges it (L-049)
  if [ ${#red[@]} -gt 0 ]; then
    keep=()
    for p in "${red[@]}"; do
      ent="$(python3 -I "$HERE/lib/red-scenarios.py" extract "$LOGS/ac.log" "$p" 2>/dev/null)"
      [ -n "$(python3 -I "$HERE/lib/red-scenarios.py" owns "$WORK/scenarios.md" "$AC_N" "$ent" 2>/dev/null)" ] && keep+=("$p")
    done
    [ ${#keep[@]} -eq ${#red[@]} ] || echo "🔵 red elsewhere in a shared spec, not AC$AC_N's scenarios: $(printf '%s\n' "${red[@]}" | grep -vxF -f <(printf '%s\n' "${keep[@]}" ) | tr '\n' ' ')"
    red=("${keep[@]}")
  fi
  ```
  `owns <scenarios.md> <n> <entries>` друкує ті entries, які починаються з назви unit-рядка AC<n>. Плани, старші за 2026-10-18 (`legacy` у `ac-specs.ts`), лишаються на судженні по файлу. Історія йде в `.claude/rationale/fe-check.md` § L-049.
- спрацювало б: так. У раунді 2 `ac 1` дав би PASS, бо тести AC2 названо своїми сценаріями, і workflow перейшов би до AC2. У раунді 1 старі тести поза будь-яким `Scenario:` блоком перейшли б у Check одним списком `stillRed` замість двох зупинок Green (а Тертя 4 переписало б їх без зупинки).
- повторюється: `.claude/scripts/fe-check.sh` — ISTL-7689. Сусідня зона `implement-flow.js` вже трапилась 3× (ISTL-7708, ISTL-7787, ISTL-7793).
- існуючий урок: L-042 — не провал: він розширив набір spec критерію у фікс-раунді, і саме через це спільний файл у раунді 2 став видимим

## Тертя 2 · system · `.claude/rules/phase-report.md` · поправки посеред implement писав main loop без planner, тож продуктове рішення про × і вхід за URL обійшли планувальні перевірки
- що сталось: о 14:08 людина попросила застосовувати пошук на blur/Escape/застосування, а не в реальному часі. Main loop сам дописав рядок `### Amendments`, сценарій і пункт fix-list. Він же вирішив, що «× clears the text without searching (the next blur applies it)», і підписав це як `(user)`. Людина цього не казала й о 14:47 скасувала («Хрестик не стирає пошук а повинен»). Поправку про × знову написав main loop. Сценарію для входу за URL `/leads?search=…` → × не було, тож раунд 8 полагодив лише шлях після Enter. Людина двічі знайшла, що `search=` лишається в URL (14:52 і 15:04), і знадобився раунд 9.
- доказ: `fix-list.md` round 7 — «the × clears the text without searching (the next blur applies it) (user)» · `state.md` — «critic: AC2 × then blur runs an empty search (by design, user told)» · `state.md` — «user: × + blur leaves search=іва in the URL → repro added to the round 8 × item» · `session-trace.md` E60 — «Нажимаю хрестик і досі бачу» · агенти раундів 5–9 у `session-trace.md`: жодного `planner` (для відповіді Сергія planner був: «Apply Sergey's answer to plan»)
- ціна: ~25 хв. Раунд 9 від повторного звіту о 15:04 до review PASS о 15:19 це ~16 хв. Частка × у раунді 8 ~10 хв. Ще двічі людина тестувала руками.
- причина: `phase-report.md` § 4 віддає поправку main loop («the main loop appends the section»). Через це не спрацьовують ні Do 2 у planner (URL read ⇄ write), ні правило «продуктове рішення — це Open question», ні перевірки plan-critic. Продуктове питання (що × робить із застосованим пошуком) вирішив агент, а не людина (§ 3).
- тип: adherence — `.claude/agents/plan-critic.md:94` (L-005 URL read ⇄ write, «after one × / clear»), а також `.claude/agents/planner.md` § Do 2. Правило існувало, але поправки його оминають.
- урок: поведінкову поправку пише planner (amend). Тоді його Do 2 і Open questions діють і для того, що людина додала посеред раунду.
- зміна: rule · `.claude/rules/phase-report.md` § 4 — абзац про поправку переписаний коротше · −25 B
  ```diff
  -New behavior the approved plan never had is an amendment, not a fix: one line under `plan.md
  -### Amendments` (the main loop appends the section at the gate — the planner's template has none), its
  -scenarios in `scenarios.md`, then the same loop.
  +New behavior the approved plan never had is an amendment, not a fix: one `planner` spawn writes its `plan.md
  +### Amendments` line, scenarios and Open questions (its Do 2 checklist binds), then the same loop. (L-050)
  ```
  Історія йде в `.claude/rationale/phase-report.md` § L-050.
- чому не скрипт: скрипт може перевірити лише, що planner запустився. Які продуктові питання відкриває поправка (× і застосований пошук) і через які входи вона досяжна (URL, Enter, збережений фільтр), вирішує читання коду й тікета.
- спрацювало б: так. Planner із L-005 у Do 2 дає «кожен ключ, що читається з URL → Then для URL після ×». Це і є вхід `?search=іва` → ×. А «що робить × із застосованим пошуком» за Hard rules planner стає Open question, а не «(user)», вигаданим агентом.
- повторюється: `.claude/rules/phase-report.md` — ISTL-7689, ISTL-7787 (інші пункти файлу). Сама зона URL — ISTL-7691 (L-005).
- існуючий урок: L-005 (2026-10-12, раніше за цей раунд). Він не спрацював, бо поправки не проходять ні через planner, ні через plan-critic.

## Тертя 3 · system · `.claude/agents/plan-critic.md` · інвентар L-004 не перевірив закриття панелі, звідси блимання і стрибок
- що сталось: план зняв `suggestions().length` з умови `recentSearches`. На main при закритті ця умова прибирала Recent разом із рядками, і панель зникала одним кадром. Тепер при закритті панель на кадр стискається до Recent, а кожен recent-рядок грає свій `recent-row-leave`. Verify (раунди 1–3, PASS 11/11) міряв лише enter-анімації. Людина знайшла дефект на ручному тесті перед пушем. Після цього раунд 5 спіймав ще й Clear all.
- доказ: `plan.md:97` — «умова `recentSearches` (`.ts:110-115`) гарантувала «без збігів — без панелі» для набраного тексту… свідомо знято» (поведінка при закритті не названа) · `scenarios.md:80` — Requirement «…and out for at most 80 ms when it unmounts», але жоден `#### Scenario:` не має Then для закриття · `fix-list.md` round 4 — «on origin/main that also emptied `recentSearches` … so the whole panel left at once, but now Recent stays» · `plan-critic.md` — «Lesson L-004 not met» (лише про Enter по старих рядках)
- ціна: ~21 хв. Раунди 4–5: 13:37 → 13:58 (implement + review двічі). Точність теж постраждала: PASS о 13:31 з видимим дефектом AC4.
- причина: L-004 питає «чи план називає кожну поведінку, яку давала знята умова», але не каже, на яких переходах її шукати. Planner і critic перевірили набір і Enter, а закриття не перевірив ніхто.
- тип: adherence — `.claude/agents/plan-critic.md:86` (L-004 Removal)
- урок: для знятої умови інвентар перебирає кожен перехід, що її читає (відкриття, оновлення, закриття, очищення, навігація). Кожен перехід отримує сценарій, Decision або парний негатив.
- зміна: consolidate · `.claude/agents/plan-critic.md` § Lesson checks — рядок L-004 переписаний коротше, перелік переходів замість прикладів · −110 B
  ```diff
  -- **L-004 Removal / host navigations** — for every input, attribute, guard, flag, provider or condition
  -  the plan removes or loosens (`[skipUrlSync]`, `[readonly]`, `disable*`): grep its reads; does the
  -  plan name each behavior it provided and each caller, with a kept scenario, a Decision, or a
  -  paired-negative row? For an opt-out that stopped a shared component from navigating: does each host's
  -  constructor / `ngOnInit` `navigate` survive (a `canActivate` guard + a row for the user it stops)?
  +- **L-004 Removal** — for every input, guard, flag or condition the plan removes or loosens: grep its reads;
  +  does what it gave on EACH transition that reads it (open, update, close, clear, navigate) keep a scenario,
  +  a Decision or a paired-negative row? A removed opt-out keeps each host's `navigate` (`canActivate` + a row). (L-051)
  ```
- чому не скрипт: щоб знати, що давала знята умова на кожному переході, треба читати семантику computed і шаблону. Grep знаходить місця, де умова читається, але не те, що вони гарантували.
- спрацювало б: так, але впевненість середня. Critic уже запускав L-004 на цьому плані й знайшов дефект Enter. Явне «close» у питанні ставить перед ним `closeSuggestions()` → `suggestions.set([])` → `recentSearches`, а це рівно та гарантія, яку знято.
- повторюється: `.claude/agents/plan-critic.md` — ISTL-7710 (інша причина)
- існуючий урок: L-004 (2026-10-12) спрацював частково: перевірка покрила набір і Enter, закриття — ні

## Тертя 4 · system · `.claude/workflows/implement-flow.js` · старий spec, який план сам змінює, виводив потік на селектор замість переписування в потоці
- що сталось: Red заборонено чіпати наявні тести («no change to an existing test»). Тому старі spec, які план міняє, ламались по одному вже після коду. Це `istl-search` (план їх перелічує: «переписані сім наявних тестів `:733`, `:775`, `:1094`…») і `filters-search.component.spec.ts` (його хост `filters-search.component.ts` план називає). Ліміт «Settle it yourself first — once per `/dev-implement`» був вичерпаний, тож suite FAIL на `filters-search` пішов на селектор «Усі 4 критерії зелені, але впав один сусідній тест». На ньому людина чекала 6 хв і обрала очевидне «Спек застарів — оновити».
- доказ: `state.md` — «implement stopped — check: AC1–AC4 PASS · critics OK · tsc/lint PASS · suite FAIL on filters-search.component.spec.ts (pins one call per typed query = debounce)» · `state.md` — «implement gate: Спек застарів — оновити (filters-search one-call spec)» · `workflows/implement-flow.js:372` — «a red spec … is a finding, listed in `stillRed` … the flow stops there and the person decides»
- ціна: ~10 хв (6 хв очікування на селекторі + повернення в `/dev-implement` і повторний Check). Після виправлення Тертя 1 сюди ж прийшли б і старі тести з двох зупинок Green раунду 1.
- причина: SKILL визначає «старий spec на зміненій темі» механічно (файл є в кроці плану або під MODIFIED/REMOVED). Але рішення живе в прозі main loop з лімітом один раз на виклик, а не у workflow.
- тип: gap
- урок: `stillRed`-spec, чий файл або джерело поруч названо в `### Scope`/`### Steps` плану чи в Target MODIFIED/REMOVED рядка, workflow сам переписує (spec-author без freeze) і запускає Check ще раз. Селектор отримує лише решта.
- зміна: script · `.claude/workflows/implement-flow.js` § Check (після `const check = …`) · мінус пункт у `.claude/skills/dev-implement/SKILL.md` § Stopped 2 «an EXISTING spec the change broke (`stillRed`) whose subject the plan changes…» · −260 B у SKILL
  ```js
  // a stillRed spec whose file or source sibling the plan names (A.planned: Scope/Steps + MODIFIED/REMOVED Target
  // basenames, passed by /dev-implement) is outdated, not a finding: rewrite in-flow, check once more (L-052)
  const planned = s => { const f = s.split(/\s/)[0]; const b = f.slice(f.lastIndexOf('/') + 1); return (A.planned || []).some(p => p === b || p === b.replace('.spec.ts', '.ts')) }
  let chk = check
  const outdated = (chk?.stillRed || []).filter(planned).map(s => s.split(/\s/)[0])
  if (chk && outdated.length > 0 && outdated.length === chk.stillRed.length) {
    await agent(`${INPUTS}\n\nRewrite these existing specs to the new behavior the plan names (the step or MODIFIED scenario that changes each): ${outdated.join(', ')}. ` +
      'Do NOT run spec-tamper snapshot/accept; append nothing to specs.red.md. Return the files.', { label: 'outdated:spec-author', phase: 'Check', agentType: 'spec-author', schema: RED_SCHEMA })
    chk = await agent(CHECK_PROMPT, { label: 'check:gate', phase: 'Check', agentType: 'implementer', schema: CHECK_SCHEMA })
  }
  const ok = chk && chk.result === 'PASS' && chk.stillRed.length === 0
  return { stage: ok ? 'done' : 'check', red, acs: done, check: chk, outdated, proof: proofOf() }
  ```
  `/dev-implement` пише `note: outdated spec rewritten: <path>` для кожного `outdated`, як і раніше. Історія йде в `.claude/rationale/implement-flow.md` § L-052.
- спрацювало б: так. `filters-search.component.ts` і `istl-search.component.spec.ts` план називає, тож усі три «Спек застарів» раунду 1 закрились би в потоці без селектора.
- повторюється: `.claude/workflows/implement-flow.js` — ISTL-7708, ISTL-7787, ISTL-7793
- існуючий урок: немає

## Тертя 5 · system · `.claude/scripts/lib/criteria.ts` · дошка показувала виконаний AC6 як «відкрито», а позитивний контроль як «≈»
- що сталось: на ручному тесті людина побачила на панелі AC6 «відкрито», хоча повний suite пройшов на тому самому дереві («Що з цим?», «Ну так це ж не правильно…», «Причом пуш до виконаного AC?»). Рядок «Набір не закриває панель (позитивний контроль)» висів на ≈, бо matcher віддавав його назву чужому рядку. Виправлення `criteria.ts` спершу заблокував класифікатор auto mode («Self-Modification»). Половину правки довелось відкотити, і людині довелось сказати «Я дозволяю тобі».
- доказ: `session-trace.md` E31–E34 — «Причом пуш до виконаного AC?» · E34 — «Permission for this action was denied by the Claude Code auto mode classifier. Reason: [Self-Modification]» · E55 — «Мені не подобається ось це що воно не дороблено " ≈ Набір не закриває панель (позитивний контроль)»
- ціна: ~12 хв (розмова й правка 13:33–13:41, плюс 14:46 повторна скарга і spawn spec-author із дослівною назвою блоку)
- причина: `shippedGreen` (L-017) зараховує «кожен коміт» лише після `ship done`. Доказ (`check.md` PASS на поточному дереві) з'являється раніше за пуш. `looseRow` віддавав рядок, що назвою містить інший сценарій, не тому сценарію.
- тип: bug
- урок: критерій «кожен коміт» зелений, коли останній раунд `check.md` дав PASS на поточному дереві. Рядок verify, що називає інший сценарій карти, належить тому сценарію.
- зміна: script · `.claude/scripts/lib/criteria.ts` — `checkedGreen` + guard `others` у `looseRow`. Вже застосовано в цій сесії, не закомічено (`git diff .claude/scripts/lib/criteria.ts`, а також `lib/ac-status.ts`). Урок лише фіксує це.
  ```ts
  const isShippedGreen = shippedGreen(docs.state ?? '') || checkedGreen(docs.check ?? '', docs.state ?? '', docs.tree)
  ```
  Історія йде в `.claude/rationale/criteria.md` § L-053 (новий файл).
- спрацювало б: так. Після правки AC6 зелений на дереві з PASS, а позитивний контроль матчиться за власною назвою. Людина бачила б рівно те, що вже доведено.
- повторюється: вперше (`criteria.ts`). Попередник `dev-hud/hooks/criteria.ts` — ISTL-7706 (L-017).
- існуючий урок: L-017 — саме його правило («every-commit ticks on ship done») людина відкинула. `checkedGreen` розширює його, а не дублює.

## Тертя 6 · system · `.claude/scripts/fix-scope.sh` · після fast-forward на origin/main fix-scope порахував 61 файл main як дрейф
- що сталось: людина на гейті «Гілка» обрала «Підтягнути», і гілку перемотали на `origin/main` (13 комітів). Review раунду 8 отримав від `fix-scope.sh` «NEEDS-DECISION (61 file(s) outside the fix list…)». Main loop розібрав це сам: власний diff тікета — 4 файли.
- доказ: `session-trace.md` E59 — «NEEDS-DECISION (61 file(s) outside the fix list — each is a dispute at the review gate)» · `state.md` — «review settled — fix-scope's 61 files outside the fix list are the 13 origin/main commits of the fast-forward»
- ціна: ~3 хв (розбір і нотатка; гейт не показувався)
- причина: `fix-scope.sh:244` порівнює дерево з деревом (`diff-tree FROM TO`). Тому все, що принесла перемотка на main, виглядає як зміна раунду.
- тип: bug
- урок: дрейфом фікс-раунду є лише файли з власного diff тікета (merge-base з origin/main → worktree). Те, що прийшло з main, не рахується.
- зміна: script · `.claude/scripts/fix-scope.sh` § після `mapfile -t CHANGED`
  ```bash
  # a file the ticket's own diff (merge-base with origin/main → worktree) does not touch came in with origin/main (L-054)
  mapfile -t OWN < <(git -C "$WT" diff --name-only "$(git -C "$WT" merge-base origin/main HEAD)" 2>/dev/null)
  mapfile -t CHANGED < <(printf '%s\n' "${CHANGED[@]}" | grep -xF -f <(printf '%s\n' "${OWN[@]}") || true)
  ```
  Історія йде в `.claude/rationale/fix-scope.md` § L-054.
- спрацювало б: так. Із 61 файлу лишились би 4 файли тікета, і всі вони в fix-list.
- повторюється: `.claude/scripts/fix-scope.sh` — ISTL-7710, ISTL-7787, ISTL-7793
- існуючий урок: немає (L-044 і L-046 — це правила RULE_FIX того самого скрипта, інша функція)

## Що спрацювало
- Питання до Сергія через гейт плану. DM пішов о 10:59, відповідь прийшла о 11:16 посеред Red, planner вніс її до специфікацій, і жоден код не пішов у смітник (`state.md` — «Sergey answered mid-Red (no files written), plan amended before specs»).
- Review раунду 1 знайшов три справжні блокери з failing-input, серед них правило тікета «Stale rows must never be applied by Enter». `fix-scope.sh` (E16) не дав загубити 4 failing-input при записі fix-list: у `fix-list.md` round 2 вони всі є.
- `merge-to-dev.sh` правильно назвав червоний dev «не через нас» (stub `filters-more` без `getLeadSourceLabels`), і фікс увійшов у merge-коміт. Verify раунду 6 відтворив баг людини з URL як FAILED-рядок, а раунд 7 прогнав вхід за URL, Back/Forward і збережений фільтр.

## Без уроку
- Selector «rowValues helper» (11:41, 12.5 хв очікування) — справжня помилка в RED-спеку spec-author. За SKILL це рішення людини. Один випадок; якщо повториться, кандидат на авто-виправлення через spec-author (`phase-report.md` § 3: спосіб доказу вирішує агент).
- Відмова guard на «Ні, продовжити раунд» (E22) — guard спрацював правильно. Ціна (~4.5 хв) вже входить у Тертя 1.
- Класифікатор auto mode «Self-Modification» на `criteria.ts` (E34) — це поведінка Claude Code, а не OS. Правка коду OS посеред тікета потребує слова людини, і людина його дала.
- Невидимий скелетон (#f6f8fa → #fafafa) — нова робота за запитом людини. Вона сама побачила дефект ще до verify, і його закрили в тому ж запуску implement (~5 хв).
- Біла смуга на recent-рядку — CSS, що був до тікета; полагоджено на прохання людини.
- Червоний dev на мерж-гейті — інший тікет. Скрипт показав це правильно.
- «Навіщо це тест якщо ми перевірили через e2e» — людина сама сказала лишити позитивний контроль (`note: ship gate: Other — … тест-позитивний контроль лишити`).
