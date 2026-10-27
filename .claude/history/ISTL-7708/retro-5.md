---
key: ISTL-7708
retro: 5
kind: session
round: live
date: 2026-10-27T10:13:23+02:00
sessions: 2
lost: 94
---
# ISTL-7708 · ретро сесії 5 — крок 5 і поправка AC12/AC13: лінт OS чотири рази розійшовся з тим, що робить репо, автофікс Check-стадії зламав istl-search, а AC13 тиждень стояв на хибному «autotest+admin@ — wholesaler»

Ретро охоплює раунд 5: сесію `401a3c71` від 15:21 26.10 (E172–E220) і сесію `0a71d9b8` 27.10 (E221–E241). Раунд 4 розібрано в `retro-4.md`.

## Як пройшло
- шлях: research → plan (поправка 27.10 за словами людини «доробимо AC13 і AC12», L-050) → implement ×3 (крок 5 · фікс-раунд 2 · AC12) → review ×4 (FAIL 24/30 · PASS · повтор після husky-переформатування · раунд 27.10), verify-раунди 1–8 → push (26.10 свідомо притримано до відповіді Дмитра, 27.10 PR #958) → merge (14 конфліктів у merge-коміті)
- час: робота ~4:30 (run 9 ~2:55, run 10 ~1:35, `phase-times.sh`) · чекання на людину ~1:05 (з них 44 хв — селектор push 26.10, відповідь «Не пушити») · втрачено на тертя ~94 хв
- точність: AC13 прийняли ручним проходом на хибному припущенні про акаунт (виправлено 27.10 тестом `UI-LEADFEED-PAGE-05`); автофікс Check-стадії вніс регресію в `istl-search` (знайшли панель рев'ю, verify і людина, у dev не потрапила)

## Тертя 1 · system · `.claude/scripts/fe-check.sh` · лінт OS чотири рази розійшовся з лінтом репо: maintenance.html, husky-переформатування після рев'ю, prettier на 4 файлах origin/main, мовчазний exit 249 у мержі
- що сталось: (а) 26.10 Check зупинився на parse error eslint у `maintenance/maintenance.html` (поза `src/`, CI його не лінтить) і на 1084 рядках prettier-шуму; fe-check обмежили `src/**`, а переформатування maintenance.html відкотили як «шум». (б) При коміті husky (`.lintstagedrc.json` `"*.{html,scss}": ["prettier --write"]`) переформатував той самий maintenance.html — довелося ще одне рев'ю (E213–E216). (в) 27.10 (E226) після зміни `eslint.config.js` fe-check перейшов у whole-tree режим (L-068/L-074) і запустив `prettier --check` на весь `src/`: 4 файли з origin/main, що вимкнули prettier через `eslint-disable prettier/prettier`, завалили гейт. Сам prettier цей коментар ігнорує, CI окремого prettier не запускає, а lint-staged проганяє `.ts` лише через `eslint --fix`. (г) 27.10 `merge-to-dev.sh` run_lint на тих самих 3899 файлах через `npx eslint` завершився з rc 249 і порожнім логом, а скрипт показав це як червоний лінт (E236, транскрипт 07:51–07:57)
- доказ: `state.md` — «implement stopped — check: lint parse error on maintenance/maintenance.html (outside CI lint scope src/**) + prettier noise 1084 lines» · `state.md` — «ship gate: Рев'ю — Спершу рев'ю (maintenance.html reflowed by husky prettier after the review)» · `session-trace.md` E226 — «[warn] Code style issues found in 4 files … RESULT: FAIL (lint) in 105 s» · транскрипт `0a71d9b8:998` — «3899 | rc=249», `:1028` — `./node_modules/.bin/eslint` «rc=0»
- ціна: ~25 хв · (а) зупинка й гейт ~5, (б) повтор рев'ю 18:19→18:28 ~8, (в) 06:51→06:57 ~6, (г) 07:51→07:57 ~6
- причина: fe-check і merge-to-dev самі збирають команду лінту, замість того щоб повторити два гейти репо: CI (`npm run lint`, лише `src/`) і commit-хук (`.lintstagedrc.json`: `.ts` через eslint, `html/scss` через prettier у будь-якій теці). Звідси три різні помилки: prettier перевіряє `.ts`, хоча хук цього не робить; prettier не бачить `html` поза `src/`, хоча хук його переформатує; whole-tree гілку (L-064/L-068) ні разу не запускали на справжньому дереві, і npx падав мовчки
- тип: bug
- урок: файли для `prettier --check` fe-check бере з prettier-глобів `.lintstagedrc.json` серед змінених файлів (у будь-якій теці); eslint лишається на області CI; whole-tree режим розширює лише eslint
- зміна: script · `.claude/scripts/fe-check.sh` § step_lint — `pretty` = змінені файли з prettier-глобів lint-staged, без фільтра `src/` (сьогоднішній патч «prettier on changed files» лишається; фікс `merge-to-dev.sh` на `./node_modules/.bin/eslint` уже внесено)
  ```bash
  # prettier --check judges exactly what the commit hook rewrites: changed files matching .lintstagedrc's prettier
  # globs, any directory; .ts is eslint's (prettier/prettier honors a file's eslint-disable), whole-tree mode widens eslint only (L-…)
  lintstaged_prettier() {   # stdin: changed paths → the ones lint-staged runs prettier on
    node -e 'const fs=require("fs"),p=require("path"),wt=process.argv[1];
      const cfg=JSON.parse(fs.readFileSync(p.join(wt,".lintstagedrc.json"),"utf8"));
      const globs=Object.entries(cfg).filter(([,c])=>[].concat(c).some(x=>/\bprettier\b/.test(x))).map(([g])=>g);
      const mm=require(require.resolve("micromatch",{paths:[wt]}));
      for (const f of fs.readFileSync(0,"utf8").split("\n").filter(Boolean)) if (mm.isMatch(f,globs,{matchBase:true})) console.log(f)' "$WT"
  }
  # in step_lint, replacing `pretty=("${files[@]}")`:
  mapfile -t pretty < <({ git -C "$WT" diff --name-only origin/main...HEAD; git -C "$WT" diff --name-only HEAD
                          git -C "$WT" ls-files --others --exclude-standard; } | sort -u \
                        | while IFS= read -r f; do [ -f "$WT/$f" ] && echo "$f"; done | lintstaged_prettier)
  ```
- спрацювало б: так. (б) maintenance.html переформатувався б ще на Check, до рев'ю, тож повтору рев'ю не було б. (в) `.ts` не потрапили б під `prettier --check`. (а) уже закрито обмеженням eslint до `src/`, (г) — сьогоднішнім патчем
- повторюється: `.claude/scripts/fe-check.sh` — ISTL-7689, ISTL-7711, ISTL-7856; whole-tree лінт — ISTL-7711 retro-3 (L-074); `.claude/scripts/merge-to-dev.sh` — ISTL-7706, ISTL-7710, ISTL-7711, ISTL-7793
- існуючий урок: L-068 / L-074 — визначили, коли лінтити все дерево, але не що саме; prettier-частину успадкували з eslint-списку

## Тертя 2 · system · `.claude/scripts/ship-preflight.sh` · Check-стадія «полагодила» lib-css-знахідку на рядках кроку 3, які вже були в dev, і зламала суфікс istl-search
- що сталось: скан lib-css (L-060) вказав на `istl-search` :40/:48. Ці рядки з кроку 3 вже були в dev, і їх ніхто не змінював. За інструкцією Check-стадії («fix a … `lib-css` hit yourself») агент додав `display: inline-block; padding: 0 12px` до `> app-icon` у `istl-search.component.scss`. Правило перебило `.--hidden`, і прихована лупа з'явилась на `/leads` і `/auto-match`. Регресію знайшли два рецензенти панелі, refuter, рядок verify (FAILED) і людина (E193 «Цей баг треба пофіксить»). Далі фікс-раунд 2 і рев'ю 2. Ця сама знахідка ще двічі ставала диспутом на ship (26.10 і 27.10, E232)
- доказ: `state.md` — «drift: istl-search.component.scss suffix app-icon got padding 0 12px + inline-block (Check stage, lib-css scan; pre-existing on main, earlier agent left it to the person)» · `state.md` — «ship settled — scan lib-css istl-search :40/:48: lines from step 3 (file = HEAD = dev) … the Check-stage attempt to add it caused the round-1 bug» · `fix-list.md:9` — «(додане автофіксом Check-стадії) перебиває `.--hidden`» · `ship-preflight.sh:263` — `MB=$(g merge-base origin/main HEAD …)`, з ним `lib-css-lost.mjs` (`:388`)
- ціна: ~25 хв · фікс-раунд implement 10 хв + рев'ю 12 хв + два диспути на ship ~3 хв; плюс увага людини, яка відтворювала баг на :4203
- причина: скан порівнює з `merge-base origin/main`, тому в багатораундовому тікеті щоразу бачить рядки, які вже злиті в dev і перевірені у своєму раунді. Check-стадія мусить «виправити» кожне таке влучання, без браузера й без контексту `.--hidden`. Це та сама база, яку L-074 уже виправив для лінту
- тип: gap
- урок: скан lib-css порівнює з останнім комітом гілки, що вже в dev (`merge-base origin/dev HEAD`), коли той новіший за базу з main. Рядки, які раунд не може змінити, не стають знахідкою
- зміна: script · `.claude/scripts/ship-preflight.sh` § scan — база для `lib-css-lost.mjs`
  ```bash
  # lib-css judges only what this round can still change: lines a merged round shipped to dev were judged in that round (L-…, as L-074 for lint)
  LMB=$(g merge-base origin/dev HEAD 2>/dev/null) && g merge-base --is-ancestor "$MB" "$LMB" 2>/dev/null || LMB=$MB
  # …and pass "$LMB" instead of "$MB" on the lib-css-lost.mjs line (:388)
  ```
- спрацювало б: так. `istl-search.component.html` у раунді 5 не змінювався (file = HEAD = dev), тож від нової бази в нього немає diff: знахідки немає, Check нічого не правив би, регресії й обох ship-диспутів не було б
- повторюється: `.claude/scripts/lib/lib-css-lost.mjs` — ISTL-7708 retro-4 (L-079: тиша на компенсованих місцях; ця знахідка не була компенсованою, тому L-079 її не прибрав, E232 після коміту L-079)
- існуючий урок: L-079 — урок про інше: що вважати компенсованим, а не з чим порівнювати

## Тертя 3 · system · `.claude/agents/e2e-author.md` · роль тестового акаунта вивели з назви фікстури, а не з БД: AC13 прийняли вручну, PAGE-05 відклали, а 4 маршрути з правами знайшли лише прогоном
- що сталось: 26.10 автор зупинив `UI-LEADFEED-PAGE-05` з записом «autotest+admin@ is a wholesaler role (admin routes 404)». Підстава — назва `UserDataProvider.provideAdminWholesalerUser()` і поле DTO `role: WHOLESALER`. План 26.10 через це поставив Open question, і людина на гейті прийняла ручний прохід як доказ AC13. 27.10 main loop прочитав `stl-dev users`: там `role admin`. Після цього поправка і два автори. Перший автор ішов за підказкою (тертя 5), другий після 7-хвилинного прогону виявив, що 4 маршрути (`/ios-modals`, `/ios-modal`, `/referrals`, `/admin/closer-program`) дають /404, бо в акаунта немає `popups_list` / `referrals_list` / `closer_program_managing`
- доказ: `verify.md:97` — «authoring stopped: UI-LEADFEED-PAGE-05 — the suite's admin account autotest+admin@ has the wholesaler role and gets 404 on admin routes» · `state.md` — «AC13 settled — stl-dev users: autotest+admin@ має role admin + повні credentials … «wholesaler role» у verify.md:58/97 — з DTO UserDataProvider (role: WHOLESALER), не з БД» · `state.md` — «PAGE-05: autotest+admin@ lacks popups_list / referrals_list / closer_program_managing (stl-dev read 2026-10-27)» · `agents/e2e-author.md:6` — `tools: Read, Write, Edit, Grep, Glob, Bash` (БД недоступна)
- ціна: ~20 хв · AC13-частина поправки й читання БД ~6 хв, зайвий цикл «червоний прогін → звіт → рішення → прогін» 07:21→07:43 ~8 хв, питання на гейті плану 26.10 ~3 хв, ще ~3 хв на хибний ризик `credentialGuard` у плані. Ціна точності: AC13 тиждень тримався на ручному проході, прийнятому з хибною причиною
- причина: агент, який бачить червоне від акаунта, не має доступу до єдиного джерела правди (read-only `mongodb find` є в planner і verify, але не в e2e-author), тож пояснює червоне з коду. Назва фікстури звучала правдоподібно
- тип: gap
- урок: червоне через акаунт автор пояснює `role` і `credentials` з `stl-dev users`, а маршрут без потрібного права виключає з назвою цього права. Роль ніколи не виводиться з назви фікстури
- зміна: agent · `.claude/agents/e2e-author.md` § frontmatter `tools` + § Write (новий пункт), натомість скорочено опис і пояснення в § Record · −45 B нетто
  ```diff
  -description: Writes the durable browser tests of ONE verify round in the company e2e repo (iSpeedToLead/e2e-tests), by that repo's rules, from the Playwright steps the verify drivers proved by hand — and updates an existing test the drivers diagnosed STALE. Spawned only by workflows/verify-flow.js after the round's drive and triage. Runs only the tests it wrote; never judges the app, never runs the red-proof (a verify agent does — writer ≠ certifier).
  +description: Writes the durable browser tests of ONE verify round in the company e2e repo from the Playwright steps the verify drivers proved by hand, and updates a test they diagnosed STALE. Spawned only by workflows/verify-flow.js; runs only its own tests, never judges the app (writer ≠ certifier).
  -tools: Read, Write, Edit, Grep, Glob, Bash
  +tools: Read, Write, Edit, Grep, Glob, Bash, mcp__mongodb__find
  @@ § Write, after «Do NOT author»
  +- **Account reds** (a route lands on /404 or a forbidden page): read the account's `role` and `credentials` in
  +  `stl-dev` `users` (read-only `find`) and exclude the route naming the missing credential; never infer a role from a fixture name.
  @@ § Record
  -  — the only form `ac-status.sh --ship` accepts for an e2e ★, and only with `e2e.sh`'s own ledger
  -  (`work/<KEY>/e2e-runs.tsv`) green on this code.
  ```
- чому не скрипт: у `stl-dev` можна зайти лише через MCP. Креди в shell заблоковані хуком, а зіставити «права акаунта ↔ guard маршруту» без БД нема з чим
- спрацювало б: так. 26.10 автор прочитав би `role: admin` і назвав би потрібні права, тож запису «wholesaler» і питання на гейті не було б. 27.10 4 маршрути виключили б після першого червоного прогону, без окремого кола «звіт → рішення → прогін»
- повторюється: вперше (`.claude/agents/verify.md` — 5× у статистиці, але про інше)
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/perf/perf.sh` · `perf.sh compare` перезаписує `compare.md` і двічі стер ручний розділ AC11, рядок AC11 двічі FAILED
- що сталось: доказ AC11 — ручний розділ «## AC11 — три чанки і перше завантаження (крок 5)» у `perf/compare.md` (план 26.10 вирішив вважати AC11 виконаним за зведеною таблицею). 26.10 перезамір «after» на закоміченому дереві стер розділ, і verify-раунд 4 закрився FAIL. 27.10 командою ★-рядка AC11 був сам `perf.sh compare`: він перегенерував файл, стер розділ і завалив власний рядок (r7). Обидва рази розділ відновлювали з `verify.md:262`
- доказ: `state.md` — «review settled — AC11 compare re-measured after on committed d7cef7c09 …, AC11 section restored» · `state.md` — «AC11 row r7 FAILED because its own command (perf.sh compare) regenerated compare.md and erased the hand-written AC11 section» · `perf.sh:52` — `node "$SDIR/compare.mjs" "$OUT" > "$OUT/compare.md"`
- ціна: ~10 хв · 26.10 FAIL раунду 4 і відновлення ~7, 27.10 07:18→07:20 ~3
- причина: `compare.md` належить скрипту і щоразу пишеться з нуля, а план поклав туди ручний доказ критерію. Межі «чий це розділ» скрипт не знає
- тип: gap
- урок: `perf.sh compare` переписує лише ті `## `-розділи, які сам друкує; будь-який інший розділ старого `compare.md` (ручне зведення критерію) переноситься в новий файл
- зміна: script · `.claude/scripts/perf/perf.sh` § compare
  ```bash
  new=$(node "$SDIR/compare.mjs" "$OUT") || { echo "FAILED: compare.mjs"; exit 1; }
  # compare owns only the `## ` sections it prints; any other one (a criterion's hand summary) is carried over (L-…)
  kept=""; [[ -f "$OUT/compare.md" ]] && kept=$(awk -v own="$(grep '^## ' <<<"$new" | sed 's/ · .*//')" '
    BEGIN { n = split(own, o, "\n"); for (i = 1; i <= n; i++) mine[o[i]] = 1 }
    /^# / { keep = 0; next } /^## / { h = $0; sub(/ · .*/, "", h); keep = !(h in mine) } keep' "$OUT/compare.md")
  { printf '%s\n' "$new"; [[ -n "$kept" ]] && printf '\n%s\n' "$kept"; } > "$OUT/compare.md"
  cat "$OUT/compare.md"; echo "READY: $OUT/compare.md"; exit 0
  ```
- спрацювало б: так. Розділ «## AC11 …» не збігається з жодним заголовком `compare.mjs` («Бандл», «Ліниві чанки…», «Відстежувані модулі…»), тож пережив би обидві перегенерації, і обидва FAILED не з'явилися б
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · decision · — · підказка main loop «wait for app-header-profile» з'їла весь бюджет першого автора PAGE-05
- що сталось: main loop передав verify-flow.js підказку «wait for app-header-profile after login before the first admin goto», не перевіривши локатор. Перший e2e-author (07:04→07:13) витратив на неї всі 3 цикли «правка → прогін»: `app-header-profile` → `attached` → `.header-profile__wrapper` → `.header__profile`, а потім зупинився. Другий автор замінив очікування на `waitForURL` + перший `app-icon svg use`
- доказ: транскрипт `0a71d9b8:460` — «wait for app-header-profile after login before the first admin goto» · `verify.md:403` — «waitForProfile не знаходить header-профіль у DOM збірки :4203 (3 локатори)» · транскрипт `0a71d9b8:619` — «прибрати моє хибне очікування шапки після логіну»
- ціна: ~9 хв · робота першого автора 07:04→07:13; повторний запуск автора
- причина: у вільному тексті аргументів воркфлоу з'явився неперевірений крок реалізації. `e2e-author.md` § Write («authoring is assembly» з кроків, доведених драйвером) автор виконав сумлінно, тільки взяв за доведений крок те, що ним не було
- урок: немає — разове рішення main loop, а не правило OS. Шаблон аргументів verify-flow лише переказує дані (акаунти, БД)
- повторюється: вперше
- існуючий урок: немає

## Тертя 6 · system · `.claude/scripts/scenarios-lint.sh` · ★ e2e і його `own`-рядок мали в мапі спеків однакову назву на одному маршруті: `--drive` відмовив, `ac-status --ship` прочитав 🟤 замість ★ PASS
- що сталось: поправка лишила в мапі два e2e-рядки «Font Awesome classes are replaced … · Admin routes render no Font Awesome glyph and every icon from the sprite» (★ — обхід маршрутів, `own` — `spriteRequests.length === 1`). `ac-ledger --drive` відмовив («ambiguous between e2e and e2e rows», E229). Main loop пропатчив `lib/ac-ledger.ts`, але `ac-status --ship` однаково прочитав 🟤 сусіда поверх ★ PASS («UNPROVEN=1»). Обійшли так: прибрали `own`-рядок з мапи і провели окремий доказовий раунд 8
- доказ: `session-trace.md` E229 — «REFUSED: --drive: «e2e: Admin routes render…» is ambiguous between e2e and e2e rows» · транскрипт `0a71d9b8:691` — «🔴 unproven-headline: AC13 — ★ e2e «Admin routes…»: verify says skipped | UNPROVEN=1» · `state.md` — «review done (PASS, 33/33 runtime · 🟤 sprite own row dropped from map)»
- ціна: ~5 хв · патч `ac-ledger.ts` і два повтори `--drive`, раунд 8 07:44→07:45, правка мапи. Сам баг у `ac-status` лишився
- причина: спільну назву рядків підтримує лише `lib/verify-round.ts` (`k=<n>`, `route:`), і тільки для різних маршрутів. `rowsOf` в ac-ledger і `ac-status --ship` шукають рядок за назвою, а два рядки з однією назвою на одному маршруті не розрізняє жоден із читачів
- тип: gap
- урок: два runtime-рядки мапи з однією назвою на одному маршруті — це знахідка scenarios-lint на гейті плану: `own`-перевірку вписують в Assert ★-рядка або дають їй окремий Scenario. Тоді сьогоднішній виняток в `ac-ledger.ts` стає зайвим
- зміна: script · `.claude/scripts/scenarios-lint.sh` § 5c (новий) + consolidate `.claude/scripts/lib/ac-ledger.ts` § rowsOf — видалити 2 рядки, додані 27.10 · −197 B
  ```bash
  # ── 5c. one title per runtime route: two non-unit map rows of one name on one route are one row to ac-ledger --drive
  # and ac-status --ship, which then read the 🟤 sibling over the ★ PASS (L-…)
  DUPT=$(awk -v f="$F" '
    /^## Spec [Mm]ap/ { inmap=1; next }
    inmap && /^##? / { inmap=0 }
    !inmap || !/^\|/ || /^\|[[:space:]]*Requirement/ || /^\|[-:| ]+$/ { next }
    { split($0, c, "|"); name=c[2]; route=c[4]; gsub(/^[ \t]+|[ \t]+$/, "", name)
      if (route ~ /unit/ && route !~ /verify/) next
      r = route ~ /e2e/ ? "e2e" : route ~ /check/ ? "check" : route ~ /manual/ ? "manual" : route
      k = name SUBSEP r
      if (k in seen) printf "%s:%d  spec-map rows %d and %d share the title \"%s\" on one route — fold the own check into the ★ row or give it its own Scenario\n", f, NR, seen[k], NR, name
      else seen[k] = NR }
  ' "$F" 2>/dev/null)
  if [ -n "$DUPT" ]; then printf '%s\n' "$DUPT"; N=$((N+$(printf '%s\n' "$DUPT" | wc -l))); fi
  ```
  ```diff
  --- .claude/scripts/lib/ac-ledger.ts (rowsOf)
  -    // a ★ row and its `own` sibling on the same route are one scenario: the line names both
  -    if (hit.length > 1 && hit.every(m => m.name === hit[0]?.name && m.route === hit[0]?.route)) { hit.forEach(m => out.add(m)); continue }
  ```
- спрацювало б: так. `scenarios-lint` поправки (06:38, «CLEAN») показав би пару ще на гейті плану, і ні відмови `--drive`, ні хибного UNPROVEN, ні раунду 8 не було б
- повторюється: `.claude/scripts/scenarios-lint.sh` — ISTL-7691, ISTL-7706, ISTL-7711, ISTL-7858; `.claude/scripts/lib/ac-status.ts` — ISTL-7706
- існуючий урок: немає

## Що спрацювало
- Перевірка злитого дерева в `merge-to-dev.sh` (`check-icons.mjs` на merged tree) знайшла 2 символи спрайта без споживачів, що лишились після видалень у dev (`svg-info-lead-item-icons`, `svg-premium`). Їх прибрали в merge-коміті ще до пушу в dev (транскрипт `0a71d9b8:1048` «check-icons: FAIL» → `:1054` «check-icons: OK»)
- Регресію в `istl-search` незалежно зловили два рецензенти панелі, refuter і рядок verify (`review.md:9-10`, `verify.md:76`), і людина побачила той самий баг, що вже стояв у фікс-листі. Окремий рецензент дельти AC12 знайшов 3 помилки в тексті контракту (поріг ≥733 замість 730, ★-фікстура, не чиста для prettier, regex README без бектиків) ще до того, як за ними записали вердикти (`state.md` «reviewer's 3 blockers are contract text, not code»)
- Поправка за L-050: зміну скоупу людини («доробимо AC13 і AC12») влили в ще не запушений раунд одним запуском planner (9 хв, `scenarios-lint CLEAN`), без нового раунду й без другого PR

## Без уроку
- svgo заблокував класифікатор дозволів (`npx -y svgo@3`, E181–E182), ~4 хв: це правило harness, не OS. Людина закешувала пакет однією командою
- WARP не в команді `ispeedtolead` і прострочені збережені логіни admin / company-owner (E174–E192), ~7 хв затримки старту verify: середовище, дія людини. Про WARP сказали ще на старті плану
- 14 конфліктів з dev у merge-коміті: так вимагає CLAUDE.md правило 3 для гілки, що жила тиждень, поки dev ішов далі. Агент розв'язав їх за ~2 хв, людина погодила на гейті мержу
- Помилки контракту AC12 у планера (див. «Що спрацювало»), ~5 хв: planner за задумом працює без Bash, а рецензент дельти зловив їх до вердикту
- Очікування на Дмитра (AC2 норма, порядок з ISTL-7715) і притриманий push 26.10: бізнес і вибір людини, не втрачений час
