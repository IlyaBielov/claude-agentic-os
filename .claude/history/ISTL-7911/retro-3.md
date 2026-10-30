---
key: ISTL-7911
retro: 3
kind: session
round: live
date: 2026-10-30T11:40:00+02:00
sessions: 2
lost: 48
---
# ISTL-7911 · ретро сесії 3 — фікс-раунд r2 після повернення QA дійшов до dev, але Implement тричі спіткнувся об MODIFIED-спеки r1, verify двічі ганяв повний own-набір, а ★ e2e пішли в коміт без зеленого прогону

## Як пройшло
- шлях: research → retro (R1) → plan → implement ×4 запуски (3 зупинки на Green) → review r5 FAIL (verify скасовано і перезапущено) → implement (фікс r6) → review r6 PASS → пауза на слово людини → research → review (resume, auto) → push → merge (dev зрушив під час гейту) → close
- час: робота ~6:15 (стіна; з неї ~1:07 простою після скасованого verify, 17:42→18:49) · чекання на людину ~1:21 (план 29 хв, мерж 43 хв, push 7 хв) · втрачено на тертя ~48 хв
- точність: ★ FLOW-13 / FLOW-19 / FLOW-34 пішли в коміт без зеленого прогону на поточному e2e-коді («Комітити з причиною»), red-proof FLOW-34 не запускався; у `e2e-runs.tsv` 14 хибно червоних рядків від перерваного прогону

## Тертя 1 · system · `.claude/scripts/lib/ac-specs.ts` · рядки spec map з `MODIFIED` не пройшли Red: Green тричі зупинявся на застарілих твердженнях r1, один раз питали людину
- що сталось: план r2 прямо позначив п'ять юніт-рядків як `MODIFIED` наявних спеків r1 (AC24, AC26, AC28). Red пропустили, бо блоки сценаріїв у файлах уже були. Green для AC24, AC26 і AC28 впирався в старі твердження, workflow зупинявся. AC26 пішов на гейт людині, AC28 main loop закрив за аналогією. Implement запускали 4 рази (E116–E119; workflow 16:45 · 17:01 · 17:09 · 17:15).
- доказ: `workflow wf_6c153a91 / wf_5cda4485` — «Red skipped — this round has no unit scenario without a test and no fix item asking for one» · `state.md` — «note: implement stopped — green: AC26 — два застарілі твердження r1 у lead-checkout-datalayer.service.spec.ts (фолбек на вибір), spec map каже MODIFIED → null» · `scenarios.md:176` — «(service, MODIFIED: рядок :184 «falls back to selected 1» → null…)» · `state.md` — «note: implement gate: Реалізація — Спек застарів — оновити»
- ціна: ~20 хв · три зайві запуски implement-flow (6 + 5 + 7 хв), два spawn-и spec-author, гейт людини (~1 хв) і обробка в main loop. Ще один побічний ефект: fe-check зарахував червоні AC26/AC28 у спільному `lead-checkout.store.spec.ts` як регресію AC20 (E117)
- причина: `ac-specs.ts` вважає рядок покритим, щойно файл має блок `describe('Scenario: …')`. Позначку `MODIFIED` у клітинці Target він не читає, тож очікування, яке план змінює, виглядає як уже написаний тест. Red його не переписує, а Green падає на старому твердженні.
- тип: gap
- урок: рядок spec map, який позначає наявний спек як MODIFIED, лишається тестом, який ще треба написати, доки файл не змінився від бази раунду. Red переписує його до Green.
- зміна: script · `.claude/scripts/lib/ac-specs.ts` § emit — MODIFIED-рядок без змін від `implement-base` виводиться як `?<path>\t<scenario>`
  ```ts
  // a MODIFIED row is a test whose expectation the plan changes: owed until its spec file moved since the round's
  // base (work/<KEY>/implement-base, last line), so Red rewrites it before Green (L-<nnn>)
  const baseTree = (read('implement-base').trim().split('\n').pop() ?? '').split(' ')[1] ?? ''
  const untouched = (p: string) => {
    if (baseTree === '') return false
    try { execFileSync('git', ['-C', wt, 'diff', '--quiet', baseTree, '--', p]); return true } catch { return false }
  }
  const emit = (key: string, hit: Hit, scenario: string, row: MapRow) => {
    const modified = 'path' in hit && /\bMODIFIED\b/.test(row.targetCell) && untouched(hit.path)
    const line = !('path' in hit) ? `${key}\t!${hit.miss}\t${hit.why}`
      : !modified && namesScenario(hit.path, scenario, row) ? `${key}\t${hit.path}`
      : `${key}\t?${hit.path}\t${scenario}${modified ? ' — MODIFIED: rewrite its assertions to the Assert cell' : ''}`
    if (!seen.has(line)) { seen.add(line); out.push(line) }
  }
  ```
- спрацювало б: так. Усі три зупинки сталися на рядках, де в Target написано `MODIFIED` (`scenarios.md:167`, `:176`, `:182`). Червоні рядки `?` уводять AC24/26/28 у `redAcs`, і spec-author переписує твердження до Green, як L-092 робить у фікс-раунді. Ці твердження падають на коді r1, тож це чесний RED.
- повторюється: той самий клас застарілого спека в `.claude/workflows/implement-flow.js` — ISTL-7856 (L-052), ISTL-7911 r1 (L-092), ISTL-7858 (L-107)
- існуючий урок: L-052, L-092 і L-107 не спрацювали, бо латають той самий клас на інших етапах. L-052 спрацьовує на Check (stillRed), L-092 — на Green лише з якорем fix-item, L-107 — на Green лише при помилці компіляції. Зупинка на твердженні в плановому раунді (не фікс) не підпадає під жодну з умов, а цей урок закриває причину ще на Red.

## Тертя 2 · system · `.claude/workflows/verify-flow.js` · Certify ганяв повний own-набір до lint, тож після правок lint набір пройшов ще раз
- що сталось: verify r5 після перезапуску тривав 115 хв на 4 рядки. За журналом `wf_3303d697`: `suite:own` 19:36→20:01, `e2e:lint` FAIL 20:01 (unsafe `any` у нових тестах, повтори test id), `author:lint` 20:02→20:23, потім `suite:own` знову 20:23→20:44 (E120–E125).
- доказ: `wf_3303d697 journal` — «554:72 error Unsafe member access .hold_time on an `any` value» · `verify.md` r5 — «changed: checkout-variant.spec.ts, cart-hold-options.spec.ts — lint: response/request bodies typed …; one test per id (the id check refuses repeats)» · `verify-flow.js:355-371` — `await certifyOwn()` перед `lint = await lintOnce()`, а після `author:lint` знову `await certifyOwn()`
- ціна: ~21 хв · другий повний own-прогін (20:23→20:44) лише для того, щоб перевірити правки lint
- причина: порядок у Certify дорогий-дешевий-дорогий. Lint займає секунди і майже завжди змушує редагувати тести, але стоїть після 20-хвилинного own-прогону, а будь-яка правка lint «рухає» тестовий код і вимагає ще одного own-прогону.
- тип: gap
- урок: дешеві статичні перевірки тестового коду йдуть до прогону, який його доводить. Own-набір запускається один раз, після правок lint.
- зміна: script · `.claude/workflows/verify-flow.js` § certify — lint і `author:lint` перед `certifyOwn()`; lint ще раз лише тоді, коли repair змінив код
  ```diff
   if (changed.length > 0) {
     phase('Certify')
  -  await certifyOwn()
     const lintOnce = () => agent(
  @@
     lint = await lintOnce()
     if (lint && lint.verdict === 'FAIL' && A.author) {
       const res = await agent(
  @@
  -    // a lint fix that moved test code moves what the own run proved: its users run once more
  -    if (res && (res.changed || []).length > 0) { changed.push(...res.changed); await certifyOwn() }
  +    if (res) changed.push(...(res.changed || []))
       lint = await lintOnce()
     }
  +  // lint (seconds) before the own run (20+ min): its fixes land before the one run that proves them (L-<nnn>)
  +  const moved = changed.length
  +  await certifyOwn()
  +  if (changed.length > moved) lint = await lintOnce()   // a repair moved test code after lint
     if (lint === null || lint.verdict !== 'PASS') coverage.push(…)
  ```
- спрацювало б: так. Правки `author:lint` (типи, перенумерація id) лягли б до першого own-прогону, і другий (21 хв) не знадобився б. Lint на FAIL коштує ~1 хв.
- повторюється: вперше
- існуючий урок: L-091 (lint проходить усі гейти) і L-058 (lint на незакоміченому дереві) відпрацювали: саме вони знайшли повтори id. Порядок відносно own-прогону ніхто не задавав.

## Тертя 3 · system · `.claude/scripts/lib/e2e-results.py` · прогін e2e-author обірвався на 600 с, 14 тестів, які не пройшли, записано як `failed`, і ★ пішли в коміт без зеленого прогону
- що сталось: після verify r6 PASS `ac-status --ship` знайшов ★ AC26 без власного тесту. e2e-author дописав FLOW-34 у `checkout-variant.spec.ts` і запустив `e2e.sh run … --grep UI-LEADFEED-FLOW-34`. Файл змінився, тому L-058 законно додав до прогону всі 29 тестів файлу (~20 хв). Bash-ліміт агента 600 с обірвав Playwright: перші 15 у порядку файлу зелені, усі 14 після FLOW-34 записано як `failed`. Main loop написав «e2e.sh ignored --grep … 14 other tests red (undiagnosed)». 30.10 до 13:00 за Києвом прогін повторити не можна було (вікно публікації, L-012). `ship-preflight` видав «ac: 3 headline(s) unproven», і людина 6,5 хв розбирала диспут «Докази».
- доказ: `agent aa20fee1` — «did not finish within its 600s timeout and was moved to the background» · `results.json` 28.10 — «'duration': 599768.241, 'expected': 15, 'unexpected': 14» · `e2e-runs.tsv` 2026-10-28T21:57 — FLOW-06…FLOW-34 `passed`, далі FLOW-13, 09, 11, 27, 28, 10, 29, 14, 30, 31, 32, 07, 19, 33 `failed` · `state.md` — «note: ship gate: Докази — Комітити з причиною: … the 21:57 reds were the 600 s whole-file timeout; re-run blocked until 13:00 Kyiv» · E138
- ціна: ~7 хв (вибір у «Докази» 10:19:37→10:26:08) + точність: 14 хибно червоних рядків у реєстрі прогонів, червоний діагноз без розбору в state.md, і ★ AC19/AC26/AC28 пішли в коміт без зеленого прогону на поточному e2e-коді
- причина: `e2e-results.py:34-38` визначає статус тесту за `test.status`. Перерваний Playwright позначає тести, які не встигли пройти, як `unexpected`, і скрипт пише їх `failed`, а вердикт `e2e.sh` каже `FAIL`. Агент не відрізнив «не запускався» від «червоний», тож не перезапустив решту id у другому виклику (його ж правило: «re-run only the red ids»), поки вікно ще було відкрите.
- тип: bug
- урок: тест, який перерваний або не стартував, нічого не доводить. Реєстр пише його як `skipped`, а вердикт прогону — `PARTIAL` з id, які треба догнати.
- зміна: script · `.claude/scripts/lib/e2e-results.py` § walk + `.claude/scripts/e2e.sh` § cmd_run (рядок вердикту)
  ```python
          # a run cut short (the caller's timeout → SIGINT, Playwright's interrupt) proves nothing either way:
          # a test whose results are all `interrupted`, or none, did not run → skipped, never failed (L-<nnn>)
          ran = [r for t in tests for r in (t.get("results") or []) if r.get("status") != "interrupted"]
          if not states or not ran or all(s == "skipped" for s in states):
              st = "skipped"
  ```
  ```bash
  # e2e.sh cmd_run — before the playwright call: run_iso="$(date -Iseconds)"
# before `say "$result"`: a cut-short run is PARTIAL with the ids still owed, never a red verdict (L-<nnn>)
  if grep -qE '^  [0-9]+ (interrupted|did not run)' "$run_log"; then
    owed="$(awk -F'\t' -v t="$run_iso" '$4 >= t && $2 == "skipped" {print $1}' "$led" | sort -u | paste -sd'|')"
    result="${c_yel}PARTIAL${c_rst}  $scope — not run: $owed (run them: --grep '$owed')"
  fi
  ```
- спрацювало б: так. 28.10 о 21:58 агент отримав би `PARTIAL` з 14 id замість «14 red» і за своїм же правилом догнав би їх другим викликом (~9 хв), поки вікно публікації було відкрите. Тоді FLOW-13/19 були б зелені на поточному коді, а диспуту «Докази» 30.10 не було б. Навіть якби ні, реєстр і гейт не показали б хибних червоних.
- повторюється: `.claude/scripts/e2e.sh` — ISTL-7708, ISTL-7787, ISTL-7858, ISTL-7911 (r1, L-091)
- існуючий урок: L-058 (розширення прогону на тести того самого файлу) спрацював правильно: старі зелені на попередньому коді файлу не доводять нічого. Помилка в тому, як записано перерваний прогін, а не в розширенні.

## Що спрацювало
- Реєстр verify і кеш прогонів: після того як людина скасувала verify r5 (`wf_08972322` · `status: killed`, 15 хв), перезапуск не повторював жодного рядка з 6 уже записаних, а ticket-набір відповів «CACHED — same code, tests and arguments as the run 62 min ago».
- `ac-status --ship` після PASS r6 зловив, що ★ AC26 не має власного тесту («тест не був написаний: FLOW-18 зайняв Toggle block B»), і FLOW-34 дописали до push, а не після QA.
- `merge-to-dev.sh` відмовився пушити (rc 3), коли origin/dev зрушив під час 43-хвилинного гейту мержу і зачепив той самий спек. Об'єднання перебудували на новому dev за 2,5 хв без нового питання.

## Без уроку
- Перерване рев'ю r2 (пункт 1 від main loop): 28.10 о 21:55 людина попросила закінчити сесію, і рядок `review done` не записався. Resume 30.10 зайняв 4 хв: bundle FRESH, вердикт verify r6 узято з реєстру, авто-гейт. Шлях відновлення спрацював.
- Вікно публікації (пункт 3, BE ISTL-7658): на цьому тікеті ранкова сесія вже вдруге шле ★ e2e без доказу (r1 — `state.md:102`, r2 — `state.md:183`). L-012 відпрацював як задумано, а єдиний важіль — догнати прогін увечері 28.10 — описано в Тертя 3.
- Дайджест «Рішення: порожньо» (пункт 4, `research.md:17`): `jira-ticket` судить лише тікет, рішення гейту плану r2 лежать у `user-context`. Main loop закрив це одним рядком `research settled`, гейт research не показувався, ціна < 1 хв.
- Повторний штамп `last_touched` (пункт 5): хук e2e-репо відхилив коміт, повторний штамп за 10 с без участі людини. Хук зробив свою роботу.
- origin/dev зрушив під час гейту мержу (пункт 6): див. «Що спрацювало». Нового питання не було, 2,5 хв.
- Скасований verify r5: о 18:49 main loop відповів «перевірка ще працює» про workflow, убитий о 17:42. Сповіщення про `killed` у main loop не дійшло, це поведінка harness, а не OS. Ціна — один обмін репліками.
- `floor: 1` і `dev-conflicts` NEEDS-DECISION на кожному `begin`: закриті попередніми відповідями через пошук за § 3, по кілька секунд, без участі людини.
- `rg` не існує в shell агентів workflow (це функція в профілі людини): драйвер check-рядка перейшов на `grep`, наступний виклик це виправив.
- Відкриті очікування на людей (Danylo — `?coupon=`, Yevhenii — buy-out за AC28) лишилися відкритими на мержі. Це business-залежність, OS тут нічого не виправить.
