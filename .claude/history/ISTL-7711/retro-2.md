---
key: ISTL-7711
retro: 2
kind: session
round: live
date: 2026-10-26T10:44:59+02:00
sessions: 5
lost: 64
---
# ISTL-7711 · ретро сесії 2 — тулчейн-раунд дійшов до dev, але залишив там червоний лінт, а ★ AC5 чекав документа, який пишуть лише після рев'ю

## Як пройшло
- шлях: research → plan → implement (перший раунд, 3 зупинки: класифікатор і npm, suite не компілюється, AC2 «нічого не збудовано») → review r1 FAIL (AC9) → implement/review ×3 (атрибуція бандла → арифметика атрибуції → дублі idb) → review PASS → implement r5 (міграції 22.2, змін нуль) → push у двох сесіях (★ AC5 «Докази» двічі) → merge PR #943 → [dev-лінт червоний, помітила людина в сесії ISTL-7706] → implement r6 `from merge` (23 файли) → review → push PR #953 → merge #953 з 11 dev-only файлами в merge-коміті. Разом implement ×6 · review ×6 · push ×3 · merge ×2. Фазових сесій 5, ще 3 побічні.
- час: активна робота ~2:28 (транскрипти) · чекання на людину ~1:41 (`phase-times.sh`) · втрачено на тертя ~64 хв. Ще ~17 хв (раунд 6 і push #953) уже пораховано в `ISTL-7706/retro-3.md`, Тертя 1, тут їх не дублюю.
- точність: dev-лінт стояв червоним 51 хв (5c87ca76d о 07:38Z → 9b402006f о 08:29Z), і на нього лягли мержі ISTL-7708 та ISTL-7706. Помітила це людина, а не OS. Рядок «Lint on eslint 10 reports nothing new» отримав PASS шість раундів поспіль, хоча лінт бачив лише змінені файли. ★ AC5 був 🟤 п'ять раундів і отримав доказ тільки на мержі (verify r6).

## Тертя 1 · system · `.claude/scripts/merge-to-dev.sh` · eslint 10 і prettier 3.9 дійшли до dev із 52 помилками, бо і worktree, і злите дерево лінтили лише дельту
- що сталось: раунд підняв eslint 9→10, а через lock ще й prettier 3.8.1→3.9.10. `fe-check lint` у worktree перевіряє лише змінені файли (`changed_files dev`), тому check.md r3/r8 записав `lint: PASS`. Verify поставив PASS рядку AC10* за check.md, а `npm run lint` з Target не запускав. CI PR #943 не стартував, бо PR був CONFLICTING (`Lint SKIPPED`). `merge-to-dev.sh` на першому мержі написав «lint (3 file(s) the merge changed): clean». На dev-CI вийшло 52 помилки в 35 файлах: 23 спільні з гілкою і 11 тільки з dev. Далі був раунд 6 `from merge`, PR #953 і повторний мерж. На ньому скрипт знову написав «lint (23 file(s) …): clean · GREEN», а 11 dev-only файлів агент правив руками в merge-worktree, бо CI PR #953 показав 18 помилок (E62–E73).
- доказ: `scenarios.md:176` — «`npm run lint` vs `work/ISTL-7711/audit/lint-before.txt`» · `verify.md:37` — «`lint` PASS у check.md r3 на цьому дереві. Нотатка: audit/lint-before.txt не знято» · `36aefc0c:446` — «lint (3 file(s) the merge changed): c[lean]» · `2167e22e:510` — «lint (23 file(s) the merge changed): clean … 🟢 merged tree GREEN» · `2167e22e:610` — «✖ 1214 problems (18 errors, 1196 warnings)» · `.claude/scripts/fe-check.sh:172-174` — `step_lint` бере `changed_files dev`
- ціна: ~8 хв нових — повторний мерж #953, 10:21→10:29 (знайти 11 файлів через CI, агент, fold). Повна ціна для цього тікета ~25 хв: ще раунд 6 (10:03→10:18) і push #953 (~2 хв), але ці ~17 хв уже в ISTL-7706 retro-3. Точність: 51 хв червоного dev і хибний PASS рядка AC10*.
- причина: обидві перевірки виходять з того, що файл, якого ніхто не торкався, зберігає свій вердикт. Коли рухається сам інструмент лінту, це хибно: eslint 10 і prettier 3.9 заново оцінюють кожен файл. Критик плану це передбачив (Тертя 3), але до людини питання не дійшло.
- тип: gap
- урок: коли версії eslint / prettier / їхніх плагінів у lock або їхній конфіг відрізняються від бази, `fe-check lint` у worktree лінтить увесь `src/`. Це те саме правило, яке L-064 дав мержу, з однієї спільної функції
- зміна: script · `.claude/scripts/lib/lint-tools.sh` (новий) + `.claude/scripts/fe-check.sh` § step_lint + `.claude/scripts/merge-to-dev.sh` § run_lint (переїзд `lint_tools` у lib, умова — один виклик). Історія → `.claude/rationale/fe-check.md` § L-<nnn>
  ```bash
  # ── .claude/scripts/lib/lint-tools.sh (new) ──
  # lint-tools.sh — sourced by fe-check.sh (step_lint) and merge-to-dev.sh (run_lint). A file nobody changed keeps
  # its lint verdict — unless the lint toolchain moved; then every file is re-judged and src/ is the delta (L-064, L-<nnn>).
  lint_tools() {   # <repo> [<rev>] → "<name> <version>" of every lint tool the lock installs (no <rev>: the working tree)
    { if [ -n "${2:-}" ]; then git -C "$1" show "$2:package-lock.json"; else cat "$1/package-lock.json"; fi; } 2>/dev/null | node -e '
      let p = {}; try { p = JSON.parse(require("fs").readFileSync(0, "utf8")).packages || {}; } catch {}
      const re = /^node_modules\/(eslint|prettier|@eslint\/[^/]+|typescript-eslint|angular-eslint|@angular-eslint\/[^/]+|@typescript-eslint\/[^/]+|eslint-(plugin|config)-[^/]+)$/;
      for (const [k, v] of Object.entries(p)) if (re.test(k)) console.log(k.slice(13), v.version);' | sort
  }
  lint_tool_moved() {   # <repo> <from> [<to>] → exit 0 when the lint tools or their config differ (no <to>: the working tree)
    git -C "$1" diff --name-only "$2" ${3:+"$3"} | grep -qE '(^|/)(eslint\.config\.[cm]?[jt]s|\.eslintrc[^/]*|\.prettierrc[^/]*|prettier\.config\.[cm]?js)$' \
      || ! cmp -s <(lint_tools "$1" "$2") <(lint_tools "$1" "${3:-}")
  }

  # ── merge-to-dev.sh: `. "$SDIR/lib/lint-tools.sh"` next to the other libs; delete its own lint_tools() (lines 357–362);
  #    in run_lint the two-line condition becomes:
    if lint_tool_moved "$SCRATCH" HEAD^1 HEAD; then

  # ── fe-check.sh: `. "$HERE/lib/lint-tools.sh"` next to lib/heavy.sh; in step_lint, right after `mapfile -t files < <(changed_files dev)`
  #    and BEFORE the «no changed files» return (a toolchain bump may touch only package.json / the lock):
    if lint_tool_moved "$WT" "$(git -C "$WT" merge-base origin/main HEAD)"; then   # eslint/prettier moved: every file is re-judged (L-<nnn>)
      mapfile -t files < <(git -C "$WT" ls-files --cached --others --exclude-standard -- 'src/*.ts' 'src/*.html' | sort -u \
        | while IFS= read -r f; do [ -f "$WT/$f" ] && echo "$f"; done)
      echo "🔵 lint — eslint/prettier or their config moved since origin/main: the whole src/, ${#files[@]} file(s)"
    fi
  ```
- спрацювало б: так, щодо втрати точності і 23 файлів гілки. Check у implement r1 (10-20 ~11:26, tree f1ffbefa1, у lock уже eslint 10.13.0 і prettier 3.9.10) пролінтив би весь `src/` і дав би 🔴 на цих 23 файлах. After-red Check виправляє лінт (L-043), і рядок AC10* отримав би справжній PASS. Хвилини мержу цього тікета вже закриває L-064: він пролінтив би все злите дерево і зловив би 11 dev-only файлів до першого пушу. Детектор я прогнав на реальних ревізіях: «moved» для worktree 7711 і мержу 5c87ca76d; «not moved» для worktree 7708 і 7856 та для мержів 7706, 7708 і #953, тобто хибних спрацювань там немає.
- повторюється: ISTL-7708, ISTL-7710, ISTL-7793, ISTL-7711 r1, ISTL-7706 r3 (той самий випадок, з боку 7706)
- існуючий урок: L-064 — застосований 2026-10-26, після цього раунду, тож спрацювати не міг. Він закриває мерж, але не worktree

## Тертя 2 · system · `.claude/scripts/scenarios-lint.sh` · When головного тесту AC5 був «FE-IMPACT пишеться», тож до push його ніхто не міг довести, а ship-preflight без нього push не пускав
- що сталось: ★ AC5 «Before and after each step recorded» мав When «FE-IMPACT пишеться». FE-IMPACT пише `/dev-push` на кроці 8, тобто вже після ship-preflight. Verify п'ять раундів ставив 🟤 «FE-IMPACT пишеться на /dev-push», а review r4 PASS цього не блокує. Ship-preflight двічі відмовив: «ac: 1 headline(s) unproven on the shipped tree» (E39 10-20, E49 10-21). Сам гейт писав, що «Довести» нічого не дасть («але без FE-IMPACT він знову буде 🟤»). Людина все одно обрала «Довести» і зупинилась, а наступного дня — «Комітити з причиною». На мержі 10-26 людина перервала інструмент і спитала: «Чому ми це не робимо…?», «Не перевір так щоб була галочка. В чому проблема?» (E53–E56). Потім був окремий verify-агент (5 хв), повторне завантаження FE-IMPACT (id 34297) і PASS у r6.
- доказ: `scenarios.md:15` — «Given `audit/before.json` і `audit/after-step{4,5,6,7}.json` · When FE-IMPACT пишеться · Then таблиця … є в ньому» · `verify.md:9` — «🟤 … SKIPPED: FE-IMPACT пишеться на /dev-push; сирі дані є» · `b757096c:1892` — «Довести — Спершу рев'ю ще раз для цього рядка (але без FE-IMPACT він знову буде 🟤)» · `session-trace.md` E56 — «Не перевір так щоб була галочка. В чому проблема?»
- ціна: ~20 хв. Частка двох push-гейтів ≈ 8 хв (10-20 11:30→11:46, три питання; 10-21 E49 → 10:56). Мерж 10-26 07:22→~07:35 ≈ 12 хв (переривання, verify-агент 5 хв, повторний FE-IMPACT і його гейт). Точність: ★ AC5 шість днів стояв без доказу на дереві.
- причина: план поставив ★ на артефакт, який з'являється лише після push, а ship-preflight вимагає доведений ★ ще до push. Рядок мапи (`scenarios.md:155`) при цьому мав робочий Target — `audit/*.json` + live `npm audit --json`. Сценарій і рядок мапи суперечили одне одному, і verify пішов за сценарієм.
- тип: gap
- урок: ★, чий When — FE-IMPACT або інший крок `/dev-push`, стає знахідкою scenarios-lint на гейті плану: ★ доводиться артефактом на дереві, а запис у FE-IMPACT іде під-рядком
- зміна: script · `.claude/scripts/scenarios-lint.sh` § 5d (новий, після 5c). Історія → `.claude/rationale/scenarios-lint.md` § L-<nnn>
  ```bash
  # ── 5d. a ★ is proven on the tree before the push: a headline whose When is FE-IMPACT (written by /dev-push after
  # Review) stays 🟤 at verify, and ship-preflight refuses the push it waits for (L-<nnn>)
  HPUSH=$(awk -v f="$F" '
    /^#### Scenario: / { s=substr($0, 16); next }
    s != "" && /^- Given/ { if ($0 ~ /· When[^·]*(FE-IMPACT|\/dev-push)/) late[s]=1; s=""; next }
    /^## Spec [Mm]ap/ { m=1; next }
    m && /^##? / { m=0 }
    m && /^\|/ { split($0, c, "|"); n=c[2]; sub(/^.* · /, "", n); gsub(/^[ \t]+|[ \t]+$/, "", n)
      if (c[4] ~ /^[ \t]*★/ && (n in late)) printf "%s:%d  ★ \"%s\" — its When is FE-IMPACT, which /dev-push writes after Review: make the ★ the artifact on the tree, the FE-IMPACT record a sub-row\n", f, NR, n }' "$F")
  if [ -n "$HPUSH" ]; then printf '%s\n' "$HPUSH"; N=$((N+$(printf '%s\n' "$HPUSH" | wc -l))); fi
  ```
- спрацювало б: так. На всіх `work/*/scenarios.md` і `history/*/r*/scenarios.md` перевірка дає рівно одну знахідку: `work/ISTL-7711/scenarios.md:155 ★ "Before and after each step recorded"`. Ширший варіант («FE-IMPACT будь-де в рядку») дав ще 2 хибні знахідки (★ AC2 grep і ★ AC9 attribution), тому перевіряється лише When. Планер переписав би ★ на «audit/*.json, останній = live». Дані на review r1 уже були («before 22H/5C/93 → … step7 8/1/70»), тож verify r1 дав би PASS, ship-preflight `ac` пройшов би чисто, і не було б ні двох «Докази», ні питань на мержі.
- повторюється: ISTL-7691, ISTL-7793, ISTL-7858 (зона `scenarios-lint.sh`, інші перевірки)
- існуючий урок: немає

## Тертя 3 · system · `.claude/workflows/plan-panel.js` · критик дав 13 питань для людини, гейт спитав 3, а решту 10 звів до «див. plan-critic.md». Серед них були саме ті, що потім коштували лінт і бандл
- що сталось: у plan-critic.md розділ «🔴 Person-owned blocking — gate disputes» має 13 пунктів. `plan-panel.js` віддає гейту `disputes.slice(0, 3)` у порядку критика, а решта йде в `disputesNamed`. Гейт спитав 6 Open questions і ці 3 (AC2, AC10 «один PR», AC5 overrides), а в запуску написав «🟠 критик назвав ще 10 спірних місць, див. plan-critic.md». Не спитали, зокрема: AC10 — eslint 10 «може почервонити `npm run lint` на файлах, яких ніхто не міняв» (з рекомендацією deferred); AC10 — тікет каже про eslint 10 «окремий тікет або deferred»; AC9 двічі — initial-бандл росте від semver, і правило Dmytro «unchanged or smaller» суперечить Then «Chunks byte-stable». AC9 вибухнув на review r1 двома FAILED, і людина вирішувала «прийняти ріст з атрибуцією» вже на рев'ю, а це ще один раунд. На Research людина взяла eslint 10 у раунд проти рекомендації («Беремо обидва», E2), коли питання казало лише «можуть зачепити конфіги й усі тести». Наслідок «помилки у файлах, яких ми не чіпали, підуть у цей PR» першим назвав критик, і саме цього питання гейт не поставив.
- доказ: `plan-critic.md:32` — «AC10 · hidden-decision · person — … можуть почервонити `npm run lint` на файлах, яких ніхто не міняв … Приклад: 40 нових `no-useless-assignment`» · `plan-critic.md:24` — «AC9 · contradicts-ticket · person — … Правило Dmytro вимагає «unchanged or smaller»» · `b757096c:486` — «🟠 критик назвав ще 10 спірних місць, див. plan-critic.md» · `state.md:44` — «review gate: Бандл — прийняти ріст за умови атрибуції; сценарії AC9 переписано» · `.claude/workflows/plan-panel.js:620` — `const named = disputes.slice(3)`
- ціна: ~15 хв — review r1 FAIL → гейт 11:47→11:53 → implement r2 11:54→11:58 → review r2 →12:02. Лінт віднесено до Тертя 1, вдруге не рахую.
- причина: ліміт «≤ 3 суперечки, решта названі» (`rules/phase-report.md:110`, `skills/dev-plan/SKILL.md:198`) розрахований на 1–5 пунктів. На тікеті з п'ятьма кроками 10 питань стали одним рядком із посиланням на файл на 55 КБ. До того ж «найризиковіші» — це просто порядок, у якому їх видав критик, а не оцінка ризику.
- тип: gap
- урок: кожен person-owned блокуючий пункт критика, що пережив triage, питають на гейті плану, як Open questions: по 4 за виклик. Рядок «див. plan-critic.md» нічого не питає
- зміна: script · `.claude/workflows/plan-panel.js` § Synthesize + consolidate `.claude/skills/dev-plan/SKILL.md` і `.claude/rules/phase-report.md` § 3 · −55 B. Історія → `.claude/rationale/plan-panel.md` § L-<nnn>
  ```diff
  # .claude/workflows/plan-panel.js
  -// The gate asks at most 3 disputes (rules/phase-report.md § 4); the rest are named, never dropped.
  +// Every person-owned blocking gap is asked, 4 per call (dev-plan § gate): «see plan-critic.md» asked none of them (L-<nnn>).
   // a dispute's text is its question; a planner gap (the revise died) may have only a summary
   const disputes = crit.personGaps.concat(revised ? [] : crit.plannerGaps)
     .map(g => ({ ...g, question: g.question || `${g.summary} — що робимо?` }))
  -const named = disputes.slice(3)
  -if (named.length) log(`${named.length} more blocking gap(s) beyond the 3 the gate asks — named in the launch question.`)
  @@ return
  -  disputes: disputes.slice(0, 3),
  -  disputesNamed: named,
  +  disputes,
  @@ lane S return (line 565)
  -    plan: plan1, revised: false, lane: 'S', disputes: [], disputesNamed: [], fixedByRevise: [],
  +    plan: plan1, revised: false, lane: 'S', disputes: [], fixedByRevise: [],

  # .claude/skills/dev-plan/SKILL.md
  -**The panel's result** (`plan` · `disputes` ≤ 3 · `disputesNamed` · `fixedByRevise` · …
  +**The panel's result** (`plan` · `disputes` · `fixedByRevise` · …
  -  and the gap's `evidence` in the `preview`; `disputesNamed` are named in the launch question.
  +  and the gap's `evidence` in the `preview`.
  -route, a `★` choice. Open questions are all asked (they block implementation); the rest ≤ 3, riskiest first, the
  +route, a `★` choice. Open questions and the panel's disputes are all asked; the rest ≤ 3, riskiest first, the

  # .claude/rules/phase-report.md § 3
  -- ≤ 3 disputes (more → the 3 riskiest asked, the rest named); every `plan.md ### Open questions` item that
  +- ≤ 3 disputes (more → the 3 riskiest asked, the rest named); every `plan.md ### Open questions` item and plan-panel dispute that
  ```
- спрацювало б: так. З AC9 людина відповіла б на «чи може бандл рости» ще до коду: Then AC9 від початку був би атрибуцією, r1 не впав би на «Δ 0», і раунду 2 не було б. З лінтом питання з прикладом «40 no-useless-assignment» і рекомендацією deferred прийшло б задовго до мержу, і будь-яка з відповідей (a) чи (b) прибирає червоний dev. Ціна для інших тікетів: +1 виклик на кожні 4 пункти понад 3. На 7711 це ще 3 виклики (~3 хв). Тікет із ≤ 3 пунктами нічого не помітить.
- повторюється: вперше для `plan-panel.js`. Суміжна зона `agents/plan-critic.md` — ISTL-7710, ISTL-7856
- існуючий урок: немає

## Тертя 4 · tech · — · перший implement зупинявся двічі на зовнішньому: `ng update` відхилив класифікатор, `npm audit fix` впав в arborist, а suite не компілювався після Angular 22.2 + vitest 5
- що сталось: run1 (10:37→10:46) зупинився, бо `npx ng update … --allow-dirty` відхилив класифікатор auto mode, а `npm audit fix` впав. Людина запустила `ng update` сама (E11, E12, 11:00). Run2 (10:51→11:12) зупинився, бо тестова збірка не компілювалась: мертвий `LeadsFiltersModule` (такий і на origin/main), NG8001/NG8002/NG8004. Спек-автор переписав спек за 1 хв, і run3 стартував о 11:21.
- доказ: `fix-list.md:2` — «відхилив auto-mode класифікатор; Angular 22.2 + zone.js 0.16 не зроблено» · `fix-list.md:3` — «Cannot read properties of null (reading 'edgesOut')» · `fix-list.md:5` — «LeadsFiltersModule ніде не імпортується (мертвий і на origin/main)»
- ціна: ~15 хв — стоп і перезапуск run1 (~5 хв), стоп run2 → переписаний спек → run3 (~9 хв), ручний `ng update` людини (~1 хв)
- причина: зовнішня: класифікатор Claude Code, баг npm arborist і суворіший компілятор 22.2 на мертвому модулі
- урок: немає. Класифікатор — не правило OS: дозвіл на `npx ng update` у `settings.local.json` вирішує людина. Arborist — баг npm, а мертвий модуль спек-автор прибрав за хвилину. Зупинка з перезапуском відпрацювали як задумано
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · system · `.claude/rules/phase-report.md` · питання гейту про idb і доставку пушів людина не зрозуміла: двічі «Що це таке?»
- що сталось: гейт review r3 (10:27) спитав «idb у чанку … 4 копії (idb@8 і 3× idb@7.1.1 під @firebase/*) … dedupe через overrides» і «рядок «Foreground and background delivery» досі чекає відправки на токен d34LtexScVAW… раунд лишається PARTIAL». Відповіді: «Я взагалі не розумію що це таке», «Що це таке?» (E25, E26). Перепитали простіше о 10:31, і людина відповіла за хвилину. На push (E40) вона ще раз спитала «Що це таке? "overrides": { "idb": "8.0.0" }».
- доказ: `b757096c:1527` — «="Я взагалі не розумію щоце таке"» · `b757096c:1543` — «idb — маленька бібліотека для браузерної бази IndexedDB … Користувач цього не бачить» (перепит, який спрацював) · `session-trace.md` E40 — «Обговорити … нотатка: Що це таке? "overrides"»
- ціна: ~6 хв — 3 хв на перше читання, 1 хв на перепит і ~2 хв частки push-гейту
- причина: правило є і завантажене завжди, але агент написав питання мовою знахідки рецензента (пакети, версії, PARTIAL, токен) і не пояснив, що це означає для користувача. Перепит показав, що можна інакше.
- тип: adherence — `.claude/rules/phase-report.md:113` («no internal tokens (… `★`, an e2e id, a package named without what it does)»)
- урок: немає. «Пакет без пояснення» рядковою перевіркою не зловиш. Перевірка токенів (`PARTIAL`, `★`, бектики) у тексті питання зловила б лише FCM-питання (~1 хв), а idb ні. Якщо приймуть хук L-066 на AskUserQuestion, така перевірка може працювати на ньому, але цієї втрати вона не прибирає
- повторюється: ISTL-7689, ISTL-7787, ISTL-7856, ISTL-7858
- існуючий урок: немає (L-025, L-026 — про інші пункти phase-report)

## Що спрацювало
- `plan-critic` на гейті плану точно назвав обидві майбутні проблеми: лінт на незмінених файлах після eslint 10 («40 нових `no-useless-assignment`») і ріст initial-бандла від semver (`plan-critic.md:32`, `:36`). Втрата сталась на гейті, а не в критику, тож послаблювати критика не треба.
- `ship-preflight.sh` § ac двічі не пустив push із недоведеним ★ AC5 (E39, E49). Тому ★ отримав справжній доказ на live-аудиті (verify r6, «high 5 / critical 1 / total 68 дорівнює live»), а не відмовку в причині коміту.
- Злите дерево, яке `merge-to-dev.sh` зберігає, разом із `--verify --continue` дали внести 11 dev-only файлів прямо в merge-коміт #953, без коміту на гілці (`state.md:115`). Раунд 6 на теплому раннері зайняв 6 хв на 23 файли.

## Без уроку
- AC2 «nothing was built» (`implement-flow.js`): третя зупинка першого раунду, ~2 хв (11:21:19 → 11:23:04). Виправлено того ж дня в f17150a (коментар у `implement-flow.js` прямо згадує ISTL-7711 AC2).
- E63/E64: хук сесії ISTL-7706 відхилив `/dev-implement ISTL-7711`, людина написала «Нічого не поняв що не так», ~2 хв. Це покриває L-066 (запропонований, ISTL-7706 retro-3).
- Тип раунду `from merge` не названо у `skills/dev-implement/SKILL.md` § Round type. За текстом невідомий тип стає «first round: the plan is the scope», але агент знайшов це grep-ом і правильно провів раунд як фікс (08:03), втрати 0. Коли цей абзац правитимуть наступного разу, варто дописати `from merge` поруч із `from review` / `from push`.
- E66: `spec-tamper --prove` дав ERROR. Два CHANGED-спеки — лише переформатування prettier (тести й expects ті самі), а збірка на базі origin/main падає на `info.component.ts` (NG8004 `sanitizeHtml`). Це 8 с, без людини, вердикт не був потрібен — шум.
- E8 (`perf` net: протух стан логіну), E70 (форма рядка `report-back skipped`): наступний виклик виправив — шум.
- Доставка FCM (business): на плані людина взялася надіслати тестове повідомлення, а на review r3 віддала це QA на testing-1. Рядок ⏳ два раунди тримав verify у PARTIAL. Виправлення в OS немає.
