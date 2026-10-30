---
key: ISTL-7895
retro: 1
kind: session
round: live
date: 2026-10-30
sessions: 9
lost: 210
---
# ISTL-7895 · ретро сесії 1 — warm transfer v1 дійшов до dev за 4 дні, 13 раундів Implement і Review

## Як пройшло
- шлях: research ×3 → plan ×3 (r1 на прогнозі BE, r2 під FE Spec Олексія, амендмент seller_contact) → implement ×13 · review ×13 (раунди fix-list 1–12) → push ×3 (10-27 і 10-29 — лише коміт, 10-30 — PR #973) → merge → close; сесія 10-28 без фазових команд (3 год дизайну з Сергієм через артефакти)
- час: робота ~9:36 (active із trace) · чекання на людину ~4:16 · втрачено на тертя ~210 хв (з них ~95 — зміни BE і дизайну під час роботи, не ОС)
- точність: ★ AC22 пішов у push «з причиною»: e2e UI-AUTOMATCH-FILTER-01 червоний на кроці «Needs review» на реальних даних dev; scenarios.md рахував 19 чіпів замість 22, поки його не виправив головний цикл на рев'ю; unit-red AC17 UNPROVEN прийнято; PR тестів e2e відкладено («later»)

## Тертя 1 · business · — · BE-контракт і дизайн рухались під тікетом: план r1 на прогнозі, потім r2 і шість амендментів
- що сталось: на Research 10-27 людина обрала «Мокати самому» (E6) і «спочатку UI, потім підключимо API» (E8). План r1 будувався на прогнозі контракту (`plan.r1-forecast.md`). 28.10 прийшов FE Spec Олексія, і план переписали в r2: 7 спеків r1 переписав spec-author. Далі йшли амендменти: BE-контракт 13:40, magic question лише адміну, попередження про запис, enum seller_contact, зняття мок-шару і ще +3 причини пропуску після мержу BE. Дизайн блоків ітерували з Сергієм у сесії 10-28 (E61–E78). План-гейт 10-29 стояв ~2 год у чеканні на Сергія й Олексія (E104 → E113)
- доказ: `session-trace.md` E6 — «Контракт BE: «Мокати самому» — варіант 2/2 (не рекомендований) · нотатка: мокаємо самі. Як буде готовий бекенд переробимо» · `state.md` — «note: plan gate: Поки що зупинитися — чекаємо Oleksii Tupota (Q1 провайдери, Q2 Resolve/earnings) і Sergey Maystrenko (Q3 години, Q4 поля BE, Q6 копі)» · `plan.md ### Amendments` — 7 рядків, 2026-10-29…2026-10-30
- ціна: ~95 хв · план r2 35 хв active + переписування 7 спеків r1 6 хв + 4 planner-спавни амендментів (4+4+1+4 хв) + раунд 11 зняття моків (implement 28 хв + review 16 хв)
- причина: фронтенд робили паралельно з бекендом, і контракт та копі вирішувались по ходу роботи. Система показувала це чесно: `be-forecast.md`, питання в Open questions, `Спитати Сергія` з текстом у preview
- урок: немає — це ціна свідомого рішення робити FE паралельно з BE; ОС кожну зміну провела через амендмент і гейт
- повторюється: вперше
- існуючий урок: немає

## Тертя 2 · system · `.claude/workflows/implement-flow.js` · спеки самого тікету, застарілі після амендменту, п'ять разів зупиняли Green, і кожен раз треба було два кліки людини
- що сталось: 10-29 Green зупинявся на спеках, які написав сам тікет і які застаріли після нового плану чи амендменту: r1-спеки під Foundation (10:08), helper у result.spec (10:50), `utils.spec.ts:480` на старій формі events, TS2353 (12:56), `automatch-program-card.component.spec.ts:460` чекав 4 факти замість 5 (13:21). 10-30 Check зупинився на `filters-more.component.spec.ts:1904` (19 → 22 чіпи). In-flow перепис L-092 / L-107 спрацював лише в останньому випадку, але spec-author повернув `"red":1`, flow цього не перевірив і вдруге прогнав gate. Щоразу був selector «Спек застарів — оновити», окремий spec-author, потім ще «Повторити»
- доказ: `state.md` — «note: implement stopped — green: AC21 — utils.spec.ts:480 still on the old events shape (TS2353, whole test build red)» · «note: implement stopped — check: suite 1 red filters-more.component.spec.ts:1904 (19 → 22 chips after the 3 new skip reasons); AC23/2/7/1/17 ✓, critics OK; outdated spec-author spawn left it red» · результат workflow `w41nskx2r` — `outdated:spec-author` → `{"files":[…filters-more.component.spec.ts],"red":1,"green":77,…}`, одразу за ним `check:gate` → `FAIL (suite)` · `session-trace.md` E197 — «slow 4m» (окремий re-check)
- ціна: ~45 хв · 10 selector-ів «Спек застарів» / «Повторити» з очікуванням 37+25+10+31+713+193+719+450+20+18 с ≈ 37 хв (транскрипти `673ba0ca`, `8dbe7385`) + ~8 хв на перезапуски workflow і зайвий прогін gate 10-30 (92 с) + re-check 6,5 хв
- причина: in-flow перепис спрацьовує за трьома вузькими правилами. L-092 спрацьовує, коли пункт fix-list називає source-сусіда спека (амендмент називав `warm-transfer.model.ts`, а не `utils.ts` чи `card.ts`). L-107 — лише в першому раунді й лише на TS-помилці. L-052 — лише на Check, для basename, які план називає. Спек тікету, контракт якого зсунув амендмент, не підпадає під жодне з них. До того ж `rewriteOutdated` не отримує рядка падіння (expected 19, got 22) і не перевіряє, чи став перепис зеленим
- тип: gap
- урок: якщо стоп Green чи Check припадає на спек, що належить spec map тікету (Target будь-якого критерію) або source якого називає пункт fix-list, — це застарілий спек: spec-author переписує його in-flow, отримавши рядок падіння; якщо після перепису спек лишився червоним — стоп без повторного gate
- зміна: script · `.claude/workflows/implement-flow.js` § Green stale + § Check stillRed + `rewriteOutdated` — одне правило замість трьох вузьких гілок L-092/L-107; scout `outdated:planned` повертає й усі Target `*.spec.ts` зі spec map
  ```diff
  -const rewriteOutdated = (specs, stage) => agent(`${INPUTS}\n\nRewrite these existing specs to the new behavior the plan ` +
  -  `or this round's fix items name (the step, fix item or MODIFIED scenario that changes each): ${specs.join(', ')}. ` +
  +const rewriteOutdated = (specs, stage, failing) => agent(`${INPUTS}\n\nRewrite these existing specs to the new behavior the plan ` +
  +  `(its latest ### Amendments line first) or this round's fix items name: ${specs.join(', ')}. They failed with:\n${failing}\n` +
  +  `Run each with \`${FE_CHECK} test <spec>\` until it is green. ` +
     'Do NOT run spec-tamper snapshot/accept; append nothing to specs.red.md. Return the files.',
  …
  -  const stale = !r || r.verdict === 'PASS' ? []
  -    : isFix ? [...new Set((String(r.stopReason || '').match(/[\w./-]+\.spec\.ts/g) || []))].filter(sp => items.some(f => f.includes(base(sp))))
  -    : /\bTS\d{4}\b/.test(said) ? missingOf(`AC${ac.n}\t?`).map(l => l.split('\t')[1].slice(1))
  -        .filter(p => (said.match(/[\w-]+(?:\.[\w-]+)*\.spec\.ts/g) || []).some(n => p.endsWith(n))) : []
  +  // a stop on a spec the ticket's spec map owns, or whose source a fix item anchors, is outdated (L-052 · L-092 · L-107 · L-112)
  +  const named = !r || r.verdict === 'PASS' ? [] : [...new Set(said.match(/[\w./-]+\.spec\.ts/g) || [])]
  +  const owned = named.length > 0 ? (await mapOf()).specs : []
  +  const stale = named.filter(sp => owned.some(p => p.endsWith(sp.slice(sp.lastIndexOf('/') + 1))) || (isFix && items.some(f => f.includes(base(sp)))))
     if (stale.length > 0) {
  -    await rewriteOutdated(stale, 'Green')
  +    const w = await rewriteOutdated(stale, 'Green', said)
  +    if (!w || w.red > 0) return { stage: 'green', red, acs: [...done, { n: ac.n, verdict: 'STOPPED', stopReason: `outdated rewrite left red: ${stale.join(', ')}` }], check: null, outdated, proof: proofOf() }
  …
  -    await rewriteOutdated(stale, 'Check')
  +    const w = await rewriteOutdated(stale, 'Check', check.stillRed.join('\n'))
  +    if (!w || w.red > 0) return { stage: 'check', red, acs: done, check, outdated: [...outdated, ...stale], proof: proofOf() }
  ```
  (`mapOf()` — scout `outdated:planned`, викликається лише раз; до його схеми `{ basenames }` додається `specs`: кожен `*.spec.ts` із Target-клітинок spec map)
- спрацювало б: так — 4 стопи з 5 (10:50, 12:56, 13:21 і 10-30 filters-more) називають спек зі spec map тікету, і перепис отримав би рядок падіння («expected 19 chips, got 22»), як окремий spawn `a404cb5f`, що впорався за 29 с. Стоп 10:08 був зупинкою критика, а не fe-check, тож його це правило не покриває
- повторюється: `.claude/workflows/implement-flow.js` — ISTL-7793, ISTL-7856, ISTL-7858, ISTL-7911
- існуючий урок: L-092, L-107 (обидва діяли до раунду) — не спрацювали, бо вузькі: L-092 вимагає, щоб fix-пункт назвав source-сусіда, а L-107 діє лише в першому раунді й на TSxxxx; L-052 спрацював 10-30, але без рядка падіння і без перевірки `red`. Ця зміна зводить три гілки в одну

## Тертя 3 · system · `.claude/agents/planner.md` · план r1 поставив блок покупця на сторінку старого дизайну `subscription2-view`
- що сталось: план r1 вбудував read-only блок warm transfer покупця (AC7) у `subscription2-view` — сторінку старого дизайну, якої юзер не бачить. Людина виправила це на рев'ю 10-27 (E20), з'явився амендмент A1: блок переїхав на `automatch-program-card` на `/auto-match`. 10-28 агент знову дав лінки на стару сторінку (E61)
- доказ: `plan.r1-forecast.md` — «AC7 … `warm-transfer-read-only-block.component` у `subscription2-view.component.html`» · `session-trace.md` E20 — «Ти шщось напутав цієї сторінки не повинно бути видно юзеру бо це тарий дезайн» · E61 — «Це не правильно сторінка. ЇЇ не повинно бути» · `fix-list.md` round 1 — «AC7 · 🔴 amendment A1 — блок покупця прибрати з `app-subscription2-view` (старий дизайн) і показати на картці програми в списку `/auto-match`»
- ціна: ~30 хв · пункти A1 у fix round 1 (AC7, AC6 і 7 червоних з 9 у card.spec) — приблизно третина з 73 хв implement цього раунду; ще ~5 хв на E61 10-28
- причина: у коді обидві сторінки маршрутизовані й живі, і що `subscription2-view` — застарілий дизайн, знають лише люди. Planner вибрав компонент, ім'я якого найкраще підходило
- урок: пастка capability (сторінка покупця AutoMatch): програма покупця в новому дизайні — це картка `automatch-program-card` на `/auto-match`; `subscription2-view` — старий дизайн, юзер його не бачить, і нові блоки туди не йдуть
- зміна: brief · `lessons.md` (scope automatch-*) — planner бачить це через `plan.md § Brief` для тікетів у цьому скоупі
- чому не скрипт: обидва маршрути існують і рендеряться; яка сторінка «стара», в коді не записано — це знання продукту
- спрацювало б: так — planner r1 отримав би цей рядок у Brief до вибору Target для AC7
- повторюється: `.claude/agents/planner.md` — ISTL-7706, ISTL-7708, ISTL-7710, ISTL-7793
- існуючий урок: немає

## Тертя 4 · system · `.claude/agents/reviewer.md` · оновлення замовлення після Resolve чинили по одному полю чотири раунди поспіль
- що сталось: після Resolve на `needs_review` дані замовлення в OrderEditComponent лишались застарілими. Кожен раунд рев'ю знаходив наступне поле. Раунд 6: копіювати лише `warm_transfer`. Раунд 7: статус і refund → `(resolved)` + `currentOrder.set`. Раунд 8: `refund_block_reasons`, `updatePropertyFromOrder`, `updateOrderSource`. Раунд 9: `assignForm()`, «as refund() does». Повний шлях оновлення (`refund()`, `order-edit.component.ts:557-561`) існував від початку
- доказ: `fix-list.md` round 6 — «fix: update only `warm_transfer` (`currentOrder.update(o => ({ ...o, warm_transfer: opened.warm_transfer }))`) or a `(resolved)` output…» · round 9 — «onWarmTransferResolved does not call assignForm() … — fix: call this.assignForm() after currentOrder.set(order), as refund() does (:557-561)»
- ціна: ~20 хв · раунд 9 повністю (implement 4 хв + review 10 хв + гейт) і частина раунду 8, що стосувалась AC21 (раунд 8 був би й так — через витік DOM)
- причина: `fix:` у рев'ю лагодить лише симптом, який побачив рев'юер, і не каже взяти наявний шлях, яким інша мутація того самого компонента вже оновлює сутність повністю
- тип: gap
- урок: `fix:` для стану, застарілого після мутації, називає наявний у компоненті шлях оновлення після іншої мутації і всі його кроки, а не одне поле
- зміна: agent · `.claude/agents/reviewer.md` § Output (абзац під шаблоном) — злити з рядком L-089; зі «Start with the diff» прибрати дубль правила `-C`, яке вже є в § Bash shape · ~+75 B / −105 B
  ```diff
  -run `git -C <worktree> diff origin/main...HEAD` (and `git -C <worktree> diff --staged`) to see exactly what changed — always `-C` the repo you were handed: a bare `git diff` from the workspace root hits the Agentic OS repo. Review the change, but read surrounding code for context.
  +run `git -C <worktree> diff origin/main...HEAD` (and `git -C <worktree> diff --staged`) to see exactly what changed. Review the change, but read surrounding code for context.
  …
  -A **fix:** that swaps an RxJS operator or adds an error branch names what queued items see meanwhile and which step's error it catches (L-089).
  +A **fix:** that swaps an RxJS operator or adds an error branch names what queued items see meanwhile and which step's error it catches (L-089); one for state stale after a mutation reuses the path another mutation of that component already refreshes it by, every step (L-113).
  ```
- чому не скрипт: чи є в компоненті інший шлях оновлення і які в нього кроки — питання семантики коду, рядком не перевірити
- спрацювало б: так — `fix:` раунду 6 чи 7 назвав би `refund()` з усіма кроками, включно з `assignForm`, і раунд 9 не знадобився б
- повторюється: вперше (у stats немає)
- існуючий урок: L-089 — інший клас (RxJS і гілки помилок); зміна дописує до нього, а не дублює. У робочому дереві в `reviewer.md` уже є незакомічена правка цього рядка — застосовувати поверх неї

## Тертя 5 · system · `.claude/rules/phase-report.md` · амендмент після мержу BE написав сам головний цикл — scenarios.md і e2e лишились на 19 чіпах
- що сталось: 10-30 BE змерджили, і в нього стало +3 причини пропуску. На старті `/dev-implement` головний цикл сам дописав рядок у `plan.md ### Amendments` (python у транскрипті `8dbe7385:156`) і пункт AC17 у fix-list, без planner-спавну. Сценарії (`scenarios.md` :123, 197, 230, 254, 340) і e2e FILTER-01 далі рахували 19 чіпів, і в'язка «застарілий спек → червоний перепис» з тертя 2 спрацювала саме на цьому. Сценарії головний цикл виправив лише на рев'ю
- доказ: транскрипт `8dbe7385:156` — python дописує `- 2026-10-30 · BE #114/#958 змерджено в dev …` у plan.md; в агентах сесії немає жодного planner · `fix-list.md` round 12 — «resolved at gate (agent: main loop updated scenarios.md :123,197,230,254,340 — 12 reasons / 22 chips)» · правило, яке не спрацювало: `.claude/rules/phase-report.md:134` — «New behavior the approved plan never had is an amendment, not a fix: one `planner` spawn returns its `plan.md ### Amendments` line, scenarios and Open questions»
- ціна: ~10 хв · зайвий прогін gate (92 с) + 2 selector-и + окремий spawn + re-check 6,5 хв (частину зарахувати тертю 2 не можна: перепис був червоним саме тому, що сценарії казали 19)
- причина: нова поведінка прийшла не з відповіді на гейті, а з мержу BE; головний цикл сприйняв її як «контракт, правка», а правило L-050 живе одним реченням у § 4 і в момент старту Implement ніщо його не перевіряє
- тип: adherence — `.claude/rules/phase-report.md:134`
- урок: рядок амендменту закінчується `· scenarios: <змінені назви> | none — <чому>`; scenarios-lint ловить рядок без цього хвоста, і Implement не стартує, поки planner його не допише
- зміна: script · `.claude/scripts/scenarios-lint.sh` § 7c (новий) + consolidate `.claude/rules/phase-report.md` § 4 + `.claude/skills/dev-implement/SKILL.md` § 1 крок 2 і § 3 · ~+300 B / −310 B
  ```diff
  # scenarios-lint.sh — після § 7
  +# ── 7c. an Amendments line names its scenario sweep: a line without `· scenarios:` was written past the planner
  +# (phase-report § 4) and the scenarios / e2e rows it moves still say the old behavior (ISTL-7895: 19 → 22 chips)
  +awk '/^### Amendments/{a=1;next} /^#/{a=0} a && /^- / && !/· scenarios: /{print "7c amendment without a scenarios sweep: " substr($0,1,90)}' "$PLAN"
  # rules/phase-report.md § 4
  -New behavior the approved plan never had is an amendment, not a fix: one `planner` spawn returns its `plan.md
  -### Amendments` line, scenarios and Open questions (its Do 2 binds; the main loop saves them), then the same loop. (L-050)
  +New behavior the approved plan never had — a gate answer, a BE merge — is an amendment: one `planner` spawn returns
  +its `### Amendments` line ending `· scenarios: <titles> | none — <why>`, scenarios and Open questions. (L-050, L-114)
  # skills/dev-implement/SKILL.md § 1 step 2, new bullet
  +   - `bash .claude/scripts/scenarios-lint.sh <KEY>` — a `7c` line → the planner spawn of `phase-report.md` § 4 first;
  # skills/dev-implement/SKILL.md § 3 — the two parentheticals the workflow now owns (тертя 2)
  -`outdated` (a
  -`stillRed` spec the plan names: the workflow rewrote it and re-ran the gate, L-052), then all of these
  +`outdated`, then all of these
  -   **Settle it yourself first — once per `/dev-implement`, no selector** (`rules/phase-report.md` § 3; a `stillRed`
  -   spec the plan names never gets here — the workflow rewrites those itself and returns them in `outdated`):
  +   **Settle it yourself first — once per `/dev-implement`, no selector** (`rules/phase-report.md` § 3):
  ```
- чому не скрипт: — (це скрипт; прозу лише стиснуто)
- спрацювало б: так — scenarios-lint на prepare 10-30 вивів би `7c` для рядка «BE #114/#958 змерджено», а planner-спавн переписав би 19 → 22 у scenarios.md і в e2e-рядку FILTER-01 ще до Green. Перепис filters-more став би зеленим з першої спроби, а e2e-оновлення пішло б у раунд 11
- повторюється: `.claude/rules/phase-report.md` — ISTL-7787, ISTL-7856, ISTL-7858
- існуючий урок: L-050 (діяв з 2026-10-22, до раунду) — не спрацював: правило — одне речення в § 4, у момент амендменту його ніхто не читає, і механічної перевірки немає. Звідси перехід на скрипт

## Тертя 6 · system · `.claude/workflows/verify-flow.js` · власний e2e-тест, застарілий після амендменту, не має шляху оновлення в рев'ю — вийшов зайвий fix-раунд 12
- що сталось: на рев'ю раунду 11 triage правильно діагностував, що FILTER-01 застарів («e2e-author має оновити до 22»). Але FILTER-01 — власний тест тікету, а для власних тестів контракт передбачає лише `redRows`: рядки прогнали руками (PASS), `stale: []`, тест лишився червоним. Рев'юер дав 🔴 → fix round 12. Там Red-стадія взяла e2e-пункт за unit-регресію (`isRegressItem` не відсіює шляхи e2e) і зупинилась, головний цикл перезапустив раунд як ownFix. Після цього червоним став крок «Needs review»: BE тепер фільтрує насправді, а тест не має своїх даних. Людина: «Ігноруй це. Трепе іти далі»
- доказ: `verify.md` round 12 — «- planned: UI-AUTOMATCH-FILTER-01 — STALE: крок «19 чіпів» (`toHaveCount(19)`) застарів, у застосунку 22 … e2e-author має оновити до 22» · результат verify-flow `wxl68mfy8` — `"e2eRed": [ «UI-AUTOMATCH-FILTER-01 — … driven by hand; its test is red» ×3 ], "stale": []`, агенти лише `rows, suite:ticket, triage, drive:e2e-red` · `.claude/agents/verify.md:76-81` — STALE передбачено лише для planned (чужого) тесту · `state.md` — «note: implement stopped — red: AC22 unspecced — the item is an e2e assertion edit (e2e repo), not a red unit spec»
- ціна: ~10 хв · раунд 12 (12:41 → 12:50: implement 9 хв зі стопом Red і перезапуском) + selector; втрата точності: ★ AC22 пішов з червоним e2e
- причина: у verify-flow стан «власний тест червоний, а його рядки руками PASS» означає застарілий тест, але йде як `e2eRed` 🟠 — e2e-author запускається лише для `stale` від чужих тестів і для `author`-рядків
- тип: gap
- урок: власний e2e-тест, червоний за умови, що всі його рядки руками PASS, — STALE: e2e-author оновлює його в тому самому раунді рев'ю, own re-run це засвідчує
- зміна: script · `.claude/workflows/verify-flow.js` § Triage → Author
  ```diff
  +let ownStale = []
   })().then(async s => {
     if (s.red.length > 0) await driveGroup('e2e-red', s.red, 'drive')
  +  // an own test red while every row it carries PASSes by hand is old, not the app: STALE for the author (L-115)
  +  const byTest = new Map()
  +  for (const r of s.red) byTest.set(r.testId, [...(byTest.get(r.testId) || []), r])
  +  for (const [id, rows] of byTest) if (rows.every(r => (outcomes.get(r.k) || {}).outcome === 'PASS'))
  +    ownStale.push(`${id} — STALE: own test red while its rows PASS by hand (${rows.map(r => `«${r.name}»`).join(', ')})`)
     return s
   })
  …
  -const stale = (triage && triage.stale) || []
  +const stale = [...((triage && triage.stale) || []), ...ownStale]
  ```
- спрацювало б: так — у раунді 11 e2e-author отримав би FILTER-01 як STALE (усі 3 рядки PASS руками), оновив би його до 22 чіпів, а own re-run показав би червоний крок «Needs review» як `knownRed` (seed) — одне питання на гейті замість fix-раунду 12, Red-стопу і перезапуску
- повторюється: суміжна зона `.claude/agents/verify.md` — ISTL-7707, ISTL-7708, ISTL-7711, ISTL-7793
- існуючий урок: немає

## Що спрацювало
- `merge-to-dev.sh --verify` на змердженому дереві до push виявив обидві поломки злиття: dev-файли, взяті через `--take-dev` (`growthbook.service.ts`, 2 спеки `lead-item-provider-*`), зламалися від змін main у файлах, що злилися без конфлікту, а в ручному об'єднанні `filters-more.component.spec.ts` загубились закривні дужки `describe`. Після правки в merge commit — 3586/3586 тестів dev зелені (`state.md` — «merge gate: fixes folded — ask again»)
- Амендменти через planner-спавн (L-050) працювали, коли ними користувались: амендмент BE-контракту 13:40 → «1 new scenario …, 13 rows rewritten; scenarios-lint CLEAN 13/82» (`state.md`), і далі без жодного стопу на сценаріях
- Автогейти рев'ю → push/implement пройшли без жодного зайвого selector-а: 10-30 `auto-fix` раунду 12 і `auto — PASS` раунду 13 (`state.md` :239, :250); людина дивилась лише на push і merge

## Без уроку
- Fix round 11: AC23 видалив мок-API раніше, ніж AC2/AC7/AC1 прибрали його викликачів, і дерево не компілювалось (~5 хв, workflow `w24a27x4n`). Головний цикл наступним кроком сам переставив порядок («callers first») без людини — це звичайна фактура роботи. Дешевий скрипт можливий (Green відкладає критерій, чиї TS-помилки лежать у файлах, які називають пункти пізніших критеріїв цього раунду), але за ціною ~5 хв окремого уроку не пропоную
- Red-стадія взяла e2e-пункт за unit-регресію (`implement-flow.js` `isRegressItem` не перевіряє шляхи e2e, на відміну від `specAnchored`). Головний цикл обійшов це за 17 с. З тертям 6 цей шлях зникає, а виправлення в один regex (`&& !/e2e-tests\/|tests\/ISTL\//.test(f.split('\n')[0])`) можна додати разом із ним
- Злиття main і dev при `/dev-merge` (13 файлів взято з dev, зміни main у файлах, що злилися без конфлікту, зламали взяті файли; ~6 хв). Причина — розбіжність гілок `main`/`dev` (tech), а `--verify` поломку виявив; дешевшої перевірки, ніж уже наявний прогін змердженого дерева, немає
- Витік DOM у спеках тікету в раундах 7–8 (корінь із `[id]` host binding перейменовує `#rootN`, і ATL cleanup його не прибирає) — tech-пастка jsdom/ATL. Глобальну правку `test-setup.ts` людина свідомо відхилила («Локально»), а локальну зробили за два раунди
- Червоний крок «Needs review» у FILTER-01 на реальних даних dev — тест покладався на параметр, який BE до мержу ігнорував. Людина свідомо лишила це на потім («Ігноруй це»)
