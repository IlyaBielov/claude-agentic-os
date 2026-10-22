---
key: ISTL-7793
retro: 2
kind: session
round: live
date: 2026-10-21T19:05:00+03:00
sessions: 1
lost: 45
---
# ISTL-7793 · ретро сесії 2 — повернення R1 закрите, але чотири раунди виправлень пішли на один own-пункт у Sources, і кожен раунд латав попередній фікс

## Як пройшло
- шлях: (попередня сесія, лише за `state.md`: research → plan → implement r1–r2 → review r1 FAIL, 14:53–17:10) → implement ×4 (fix rounds 3–6) · review ×4 (r2–r5) → push (PR #947) → report-back → merge (CONTENT-конфлікт target-area, розв'язок у merge-коміті) → retro. Trace бачить лише сесію `c5da70f2` (17:31→18:54).
- час: робота ~1:06 (implement 32m · review 24m · push 4m · merge 6m) · чекання на людину ~0:04 · втрачено на тертя ~45 хв без перетинів (сума `ціна` нижче більша, бо тертя 4–6 частково припадають на ті самі раунди)
- точність: на dev нічого не втекло. Delta-reviewer ловив кожну регресію фіксів до push. Але є дві втрати. Перша: оптимістичний стан Sources жодного разу не перевірили в браузері, і жоден runtime-рядок його не покриває: critic «no real-browser 2 s PATCH repro», а verify r2–r5 весь час ганяв ті самі 4 рядки GEO/ZIP/admin. Друга: `UNPROVEN AC5` двічі прийняли зі слів спек-автора, тож доказ червоного прогону став формальністю.

## Тертя 1 · system · `.claude/workflows/implement-flow.js` · Check-стадія змінила поведінку після червоного suite, хоча мала зупинитися
- що сталось: у fix round 5 suite впав на тесті sources spec. Check-агент не записав це в `stillRed` і не зупинився, а сам переписав `shownSources` на `optimisticSources() ?? store.selectedSources()`. Повтор gate став зеленим, і зміна пішла в review без critic. Review r4 знайшов регресію в гостьовому шляху, звідси fix round 6 (E12, E13, E15, E16).
- доказ: `check.md` — «## round 8 · 2026-10-21T18:11:54+03:00 · tree 6302b6cdb… · FAIL (suite)», далі «## round 9 · … · tree ab0c2aa20… · PASS». `git diff-tree` між цими деревами показує рівно `auto-match-subscription-sources.component.ts`. `state.md` — «check stage changed shownSources to optimisticSources() ?? store.selectedSources() after the first suite run went red». `review.md` r4 — «у гостя оптимістичний набір лишається назавжди і перекриває store … shownSources більше не залежить від isLoading».
- ціна: ~16 хв · fix round 6: implement 18:23:25→18:31:46 (8 хв) + review r5 18:31:59→18:39:46 (8 хв)
- причина: роль Check-агента описана лише прозою. Нічого механічно не помічає, що після `FAIL (suite)` дерево змінилося в не-тестовому файлі. Main loop записав зміну в нотатку і пішов далі в review.
- тип: adherence — `.claude/agents/implementer.md:64-65` («a red spec means the change broke a behavior — list it in `stillRed` with the failing assertion and stop») · `.claude/workflows/implement-flow.js:362-363`
- урок: якщо gate іде після червоного suite в тому самому implement-раунді, будь-який змінений не-тестовий файл робить gate червоним. Check виправляє типи, lint і збірку, але не поведінку.
- зміна: script · `.claude/scripts/fe-check.sh` § gate — перевірка `after-red` перед циклом кроків, вердикт `FAIL (after-red)`
  ```bash
  # after-red (L-<nnn>): after a suite FAIL in this implement round the Check agent may fix a type, a lint rule or
  # a build error, never behavior — a non-test file changed since that tree turns the gate red, so the flow stops
  if [ "$GATE" = 1 ] && [ -s "$WORK/check.md" ]; then
    since=$(grep '^implement started:' "$WORK/state.md" 2>/dev/null | tail -1 | awk '{print $3}')
    red=$(grep -E '^## round .* · FAIL \(suite\)$' "$WORK/check.md" | tail -1)
    rts=$(awk '{print $5}' <<<"$red"); rt=$(awk '{print $8}' <<<"$red")
    if [ -n "$red" ] && [[ "$rts" > "$since" ]] && [ -n "$TREE" ] && [ "$rt" != "$TREE" ]; then
      moved=$(git -C "$WT" diff-tree -r --name-only "$rt" "$TREE" | grep -vE '\.spec\.ts$|\.mock\.ts$|\.fixture\.ts$|/testing/' | paste -sd' ')
      [ -z "$moved" ] || { FAILED+=(after-red); CHECK_LOG+=("- after-red: $moved — changed after a red suite; a red spec is a stillRed finding")
                           echo "🔴 after-red — $moved changed after the suite went red (agents/implementer.md Role 2)"; }
    fi
  fi
  ```
- чому не скрипт: —
- спрацювало б: так. На реальних даних check.md (round 8 → round 9) перевірка дає `after-red: …sources.component.ts`. Gate лишається червоним, workflow повертає `stage: check`, і `/dev-implement` іде своїм наявним шляхом Stopped з пунктом `own · 🔴`. Зміну тоді робить implementer, а impl-critic її перевіряє, і вона не потрапляє в review неперевіреною.
- повторюється: вперше
- існуючий урок: немає

## Тертя 2 · system · `.claude/scripts/fix-scope.sh` · fix-list round 4 приписав фікс, який забороняє правило, і на це пішов окремий раунд
- що сталось: reviewer r2 запропонував скидати оптимістичний стан через «effect на !isLoading → set(null) через untracked». Main loop переніс цей `fix:` дослівно у fix-list round 4, а implementer зробив саме так. Review r3 відкрив блокер на це порушення `rules/async-signals.md:13`. На третій авто-раунд поспіль `state-log.sh` повернув REFUSED, людина відповіла «Виправити», і пішов round 5 з єдиним пунктом: effect → linkedSignal (E9–E12).
- доказ: `fix-list.md` round 4 — «fix: скидати оптимістичний стан, коли запит завершився (effect на !store.isLoading() → untracked set(null))». `review.md` r3 — «effect() пише в інший сигнал (optimisticSources.set(null)) — порушення rules/async-signals.md:13; підхід продиктовано текстом fix-list round 4». `session-trace.md` E11 — «REFUSED: 2 automatic fix rounds in a row — the person decides».
- ціна: ~15 хв · селектор після REFUSED 18:07:41→18:09:13 (~1.5 хв) + implement r5 18:09:13→18:16:07 (7 хв) + review r4 18:16:18→18:23:16 (7 хв)
- причина: `fix-scope.sh` вимагає переносити failing input дослівно і рахує будь-який інший напрям фіксу як `departs`. Тому система підштовхує брати `fix:` рецензента як є. Проте ні рецензент, ні main loop, ні fix-scope не звіряють цей текст із правилами, які implementer мусить виконувати.
- тип: adherence — `.claude/rules/async-signals.md:13` («Never use an `effect` to set another signal … an effect that writes signals is a `reviewer` finding»): правило є, але рецензент сам порушив його у своєму `fix:`
- урок: напрям фіксу, який забороняє правило проєкту, ловиться скриптом до запуску раунду. Main loop дописує під пункт `departs (agent: <rule> — <how>)`.
- зміна: script · `.claude/scripts/fix-scope.sh` — таблиця заборонених напрямів після блоку repros + лічильник у `finish()`
  ```bash
  # ── a fix direction a binding rule forbids (L-<nnn>): the implementer follows the item's `fix:` text, so a
  #    rule-breaking one costs the next review round — add `  - departs (agent: <rule> — <how>)` and re-run
  RULE_FIX=(
    $'\\beffect\\b.*\\bset\\(\trules/async-signals.md:13 — an effect never writes a signal (linkedSignal / computed)'
    $'\\bas (any|unknown as)\\b\trules/typescript.md — no unchecked cast'
    $'::ng-deep|\\bngModel\\b\trules/scss-bem.md · rules/forms-data.md'
  )
  if ! grep -qE '^[[:space:]]+- departs \(' <<<"$RAW"; then
    for rf in "${RULE_FIX[@]}"; do
      hit=$(grep -E '^- .*— fix:' <<<"$RAW" | sed 's/.*— fix://' | grep -iE -- "${rf%%$'\t'*}" | head -1)
      [ -z "$hit" ] || { REPRO_LINES+=("RULE-FIX"$'\t'"fix"$'\t'"${rf#*$'\t'}: ${hit:0:100}"); REPRO_PROBLEMS+=("RULE-FIX"); }
    done
  fi
  # finish(): RULE-FIX*) n_rule=$((n_rule+1)) ;;  ·  [ $n_rule -gt 0 ] && why+=" · $n_rule fix direction(s) a rule forbids"
  ```
- чому не скрипт: —
- спрацювало б: так. Регулярний вираз перевірено на `fix-list.md` цього тікета: він спрацьовує тільки на round 4 (рядок 5) і не чіпає round 5, де текст «прибрати constructor/effect/untracked». `NEEDS-DECISION` до запуску → пункт отримує linkedSignal, який review r3 запропонував потім. Тоді round 5 не потрібен.
- повторюється: вперше
- існуючий урок: немає

## Тертя 3 · system · `.claude/agents/impl-critic.md` · оптимістичний стан додали без скидання і без повторного кліку, а critic сказав «AC5 OK»
- що сталось: у fix round 3 own-пункт (клік по чекбоксу не видно під час PATCH) вирішили новим станом `optimisticSources`. Reviewer пропонував і варіант без стану (`afterNextRender` у чекбоксі). Стан не скидався після відповіді, а `toggleSource` рахував наступний набір не від того, що бачить користувач. Обидві діри знайшов review r2, і на них пішов round 4. Гостьовий шлях, третя діра того ж стану, вилізла пізніше (тертя 1).
- доказ: `state.md` (round 3) — «critic: AC5 OK — no real-browser 2 s PATCH repro, spec covers in-flight + refusal». `review.md` r2 — «optimisticSources ніколи не скидається…» і «друге перемикання під час PATCH … робить протилежне видимому». `.claude/agents/implementer.md:57-58` — «For an item that adds state (a flag, listener, effect, retry, cache): list where it is set and cleared on success, error, cancel, destroy and re-entry, and handle each.»
- ціна: ~11 хв · fix round 4: implement 17:56:06→18:03:20 (7 хв) + review r3 18:03:31→18:07:41 (4 хв)
- причина: чеклист життєвого циклу стану є лише в інструкції автора коду, тобто того, хто його і пропустив. Незалежний critic побачив own-пункт (за dev-implement § 2 він їде з AC5), але його `not-done` згадує стан тільки мимохідь («a state it must clear»), і critic перевірив лише те, що спек покриває.
- тип: adherence — `.claude/agents/implementer.md:57-58`
- урок: стан, який додав раунд (прапорець, оптимістична копія, слухач), critic перевіряє на скидання після успіху й помилки, на друге діяння, поки стан живий, і на інші маршрути компонента. Якщо скидання немає, це `not-done`.
- зміна: consolidate · `.claude/agents/implementer.md` § Fix round → `.claude/agents/impl-critic.md` § Check, item by item · −16 B (історія → `.claude/rationale/impl-critic.md` § L-<nnn>)
  ```diff
  --- .claude/agents/implementer.md
  -- For an item that adds state (a flag, listener, effect, retry, cache): list where it is set and cleared
  -  on success, error, cancel, destroy and re-entry, and handle each.
  --- .claude/agents/impl-critic.md
  -- `not-done` — the step is missing or half built (a branch the step names, a state it must clear, a file it
  -  must touch). Name what is missing and where it belongs.
  +- `not-done` — the step is missing or half built (a branch the step names, a file it must touch, a state the
  +  round adds — a flag, an optimistic copy, a listener — with no reset on success, on error, on a second action
  +  while it is set, or on another route of the component). Name what is missing and where it belongs.
  ```
- чому не скрипт: чи скидає новий стан кожен шлях, вирішує читання коду. Grep знайде `signal(` і `set(`, але не скаже, чи є гілка помилки або гостьовий маршрут.
- спрацювало б: так. Critic round 3 читав саме цей код. Пункти «reset on success, on error» і «second action while it is set» дослівно відповідають обом блокерам review r2. Один revise усередині implement замінив би round 4. «Another route» називає гостьовий шлях, де пізніше була регресія з тертя 1.
- повторюється: вперше
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/lib/ac-specs.ts` · red-proof двічі дав `UNPROVEN AC5` на own-пунктах, хоча тести були червоні
- що сталось: у fix rounds 4 і 6 були лише `own ·` пункти в sources spec. `red-proof.sh --regression 5` перевіряє файли AC5 зі spec map. Sources spec там немає, а sibling-правило L-042 бере тільки пункти `- AC<n> ·`. Тому скрипт відповів «spec files gained no test». Спек-автор показав червоний прогін через `fe-check test`, і main loop у review r3 і r5 двічі вирішив «прийнято».
- доказ: транскрипт `c5da70f2` — «🔴 AC5 its spec files gained no test since the base — no regression test was written» (6×). `state.md` — «unit-red: UNPROVEN AC5 — the sources spec is outside AC5's spec map so red-proof sees no new test; the spec-author ran it red via fe-check test». `ac-specs.ts:146` — `openRound.matchAll(/^- (AC\d+) · (.*)…/gm)`.
- ціна: ~4 хв · рішення main loop у review r3 і r5 (~2 хв кожне, усередині раундів тертя 2 і 1). Більша ціна в точності: перевірка, яку закривають зі слів агента, не зупинить справжній `UNPROVEN`.
- причина: L-042 підв'язав sibling spec до критерію тільки для пунктів з `AC<n>`. А регресія з review у компоненті, якого немає в жодному критерії, майже завжди оформлюється як `own`. dev-implement § 2 відправляє такі пункти з першим критерієм, але `ac <n>` про це не знає.
- тип: bug
- урок: sibling spec пункту `own ·` у відкритому fix-раунді належить кожному критерію плану. Так `ac <n>` і `red-proof --regression` бачать його тести.
- зміна: script · `.claude/scripts/lib/ac-specs.ts` § fix-round sibling specs
  ```diff
  -  for (const m of openRound.matchAll(/^- (AC\d+) · (.*)((?:\n[ \t]+.*)*)/gm)) {
  +  // an `own ·` item rides with a criterion of the round (dev-implement § 2): its sibling spec joins every
  +  // criterion of the plan, or red-proof --regression never sees its test (L-<nnn>)
  +  const acKeys = [...new Set(out.map(l => l.split('\t')[0]).filter(k => k !== 'own'))]
  +  for (const m0 of openRound.matchAll(/^- (AC\d+|own) · (.*)((?:\n[ \t]+.*)*)/gm))
  +  for (const key of m0[1] === 'own' ? acKeys : [m0[1]]) {
  +    const m = [m0[0], key, m0[2], m0[3]] as const
  ```
- чому не скрипт: —
- спрацювало б: так. Red-стадія round 4 запускала `ac 5`. Якби sources spec був у списку AC5, рядок `AC5 unit: FAIL` назвав би 3 нові червоні тести на дереві «база + тестові файли», і результат був би 🟢 замість UNPROVEN. Те саме для гостьового тесту round 6.
- повторюється: вперше
- існуючий урок: L-042 — не спрацював, бо його регулярний вираз `^- (AC\d+) · ` пропускає пункти `own ·`. Саме цей випадок (тести регресії поза spec map) він і мав закрити.

## Тертя 5 · system · `.claude/scripts/merge-to-dev.sh` · ручний файл розв'язку конфлікту не пройшов prettier, і merge-дерево перевіряли двічі
- що сталось: main loop написав `--resolve`-файл для target-area (обидва правила разом). `--verify` дав червоне дерево (rc=4) через формат. Перша спроба `eslint --fix` з `--prefix` не допомогла, друга з `cd` допомогла, і лише тоді з'явився гейт мержу.
- доказ: транскрипт `c5da70f2:1394`, `:1406` — rc=4 двічі (18:49:53, 18:50:25). Гейт мержу — «🔵 у моєму файлі розв'язку був лише формат (prettier), виправлено».
- ціна: ~3 хв · 18:49:53→18:52:33, два прогони `--verify`
- причина: скрипт приймає рукописний розв'язок як є. Prettier запускається тільки в `--format-dev`, коли формат уже зламав dev.
- тип: gap
- урок: розв'язок, схвалений людиною (`--resolve` / `--apply`), форматується prettier перед merge-комітом. Схвалена копія в `work/<KEY>/merge/` зберігається вже відформатованою.
- зміна: script · `.claude/scripts/merge-to-dev.sh` — після запису розв'язків у merge-worktree, перед комітом
  ```bash
  # a hand-written resolution is formatted like the code around it (L-<nnn>): prettier only, before the commit
  if [ "${#RESOLVED_RS[@]}" -gt 0 ]; then
    ( cd "$SCRATCH" && npx prettier --write -- "${RESOLVED_RS[@]}" ) >>"$LOG" 2>&1 \
      && for f in "${RESOLVED_RS[@]}"; do [ -z "$APPROVED_DIR" ] || cp "$SCRATCH/$f" "$APPROVED_DIR/$f.approved"; done
  fi
  ```
- чому не скрипт: —
- спрацювало б: так. Червоний verify був тільки через формат («лише формат (prettier)»), тож перший `--verify` був би зеленим.
- повторюється: ISTL-7691, ISTL-7708, ISTL-7710, ISTL-7711
- існуючий урок: немає (L-038 зберігає схвалений розв'язок, але не форматує його)

## Тертя 6 · system · `.claude/scripts/lib/ac-ledger.ts` · кожен fix-раунд заново проганяв усі 4 runtime-рядки, хоча дельта торкалася лише Sources
- що сталось: `sources.component.ts/.html` немає в жодній клітинці Files, тож кожен раунд ac-ledger запускав повну перевірку («drive 4 · carry 0»). Verify щоразу ганяв suite з 7 e2e-тестів на дельтах, яких жоден рядок не досягає. У r4 suite чекав heavy lock іншого тікета і раз флейкнув на UPDATE-04. У кінці implement main loop 4 рази отримав той самий `NEEDS-DECISION` про unmapped (E4, E23) і лише записував його в нотатку.
- доказ: `verify.md` r2–r5 — «opened by ac-ledger.sh: drive 4 · carry 0». `session-trace.md` E4 — «NEEDS-DECISION (2 unmapped file(s), 0 empty cell(s) — add globs to the spec map)». `review.md` r4 — «UI-AUTOMATCH-UPDATE-04 червоний у suite (прогін чекав heavy lock іншого тікета) … дельта ZIP-поля не чіпала → flake».
- ціна: ~6 хв · verify-хвіст review r3 (~3 хв понад reviewer) + r4 (~3 хв: lock і повтор UPDATE-04). Обидва раунди вже пораховані повністю в тертях 2 і 3, тому в `lost` не додано.
- причина: для ledger файл без глоба означає «мапа не знає, що він зачіпає», тому відкриваються всі рядки. Файл, на який спирається `own ·`-пункт fix-list, навмисно не має runtime-сценарію: його failing input заново трасує reviewer.
- тип: gap
- урок: змінений файл, на який спирається пункт `own ·` fix-list (разом із його шаблоном і стилями), не відкриває повний verify-раунд.
- зміна: script · `.claude/scripts/lib/ac-ledger.ts` § decide — фільтр `unmapped`
  ```ts
  // a file an `own ·` fix-list item is anchored on (and its template / styles) maps to no runtime scenario on
  // purpose — the reviewer re-traces the item's failing input; it re-opens nothing (L-<nnn>)
  const ownStems = new Set([...read('fix-list.md').matchAll(/^- own · [^`\n]*?`?(src\/[\w./-]+?)\.(?:ts|html|scss)(?::\d+)?/gm)].map(m => m[1].replace(/\.spec$/, '')))
  const ownAnchored = (f: string) => ownStems.has(f.replace(/\.(?:ts|html|scss)$/, '').replace(/\.spec$/, ''))
  -const unmapped = … lastTreeChanges.filter(f => !allGlobs.some(re => re.test(f)))
  +const unmapped = … lastTreeChanges.filter(f => !allGlobs.some(re => re.test(f)) && !ownAnchored(f))
  ```
- чому не скрипт: —
- спрацювало б: так. Дельти r3–r5 (fix rounds 4–6) — це `sources.component.ts` (+ spec), і на нього спираються own-пункти кожного з цих раундів. Ledger переніс би всі 4 рядки, suite не запускався б, і флейку r4 не було б. У r2 Sources був drift (пункт спирався на checkbox), тож там раунд лишився б повним. Це збігається з давнім правилом людини «re-verify only the failing row».
- повторюється: вперше в stats. Родина «зайвий full-раунд ledger» уже мала L-009 (ISTL-7793) і L-019 (ISTL-7706).
- існуючий урок: немає (L-009 і L-019 стосуються мержу і rebase, не fix-list)

## Що спрацювало
- Ліміт авто-раундів: `state-log.sh` повернув REFUSED на третьому авто-раунді поспіль (E11), і людина сама глянула на петлю. Без нього ланцюг fix → review крутився б мовчки.
- Delta-reviewer з `### Repro re-check`: кожен раунд спершу перевіряв failing inputs попереднього, тож усі три регресії власних фіксів (r2, r3, r4) зловили до push. Review r5 заново простежив входи раундів 3–5 і лише тоді дав PASS.
- `merge-to-dev.sh --verify`: зведене дерево перевірили до пушу в dev (tsc, lint, test:ci 2605/2605), а рішення щодо конфлікту зберігаються для повторного збирання (L-038).

## Без уроку
- Прохання людини зробити текст «більш людським» (E14, ~5 хв, під час review r4): pane cockpit показував причину `later` для AC3 з `ticket.md:240-250`, sha та «r1». Уже виправлено в 8fca694 двічі: рядок у `.claude/agents/planner.md:121-122` і переказ fateNote моделлю в cockpit. Зауваження: рядок planner.md додав ~120 B без видалення, всупереч правилу «no net growth» (2026-10-17). До того ж це два виправлення однієї причини, тож при нагоді одне варто прибрати. Зона planner.md повторюється (8×).
- `freshness.sh` `NEEDS-DECISION (dev-conflicts)` «resolve the 🔴 above before building on this tree» (E2, E3, E18): текст суперечить `dev-implement/SKILL.md:37` (конфлікти з dev вирішуються в merge-коміті). Коштувало секунди, шум.
- `spec-tamper.sh accept` без шляхів (E8): наступний виклик виправив, шум.
- Гейт мержу (E20, E21): рекомендацію «Стоп, не мержити» (PR без рев'ю) людина відхилила і змержила в dev. Петлі не було, очікування 48 с, без ціни.
