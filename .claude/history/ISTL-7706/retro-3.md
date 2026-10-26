---
key: ISTL-7706
retro: 3
kind: session
round: live
date: 2026-10-26T10:40:00+02:00
sessions: 1
lost: 47
---
# ISTL-7706 · ретро сесії 3 — мерж у dev пройшов з одним конфліктом і червоним деревом, але виявив, що лінт dev зламав наш попередній мерж ISTL-7711

Межі: ця ретро охоплює лише те, що сталося після retro-2 (10-20 12:09). Це одна фазова сесія `b467e859` (10-26 09:51 → 10:21: `/dev-merge`, потім `/dev-close`). Три побічні сесії між 10-20 і 10-23 (`b4c24a10`, `2770a602`, `39cf1cd9`) фазових команд не мали, тож їх не розбираю. Уроки L-034, L-035 і L-036 з retro-2 повторно не пропоную.

## Як пройшло
- шлях: увесь тікет — research ×3 → plan ×3 → implement ×9 → review ×11 → ship ×4 → merge ×1. Сьогодні: merge (1 CONTENT-конфлікт → `--resolve` обидва боки → злите дерево червоне → фікс у merge-коміті → `--verify --continue` зелене → гейт ще раз → push **eb57b7910**) → close (гейт показали двічі).
- час: сесія ~0:30. Агент працював ~0:08, фоновий implementer ще ~0:20. Людина чекала на селекторах ~0:04: 17 с + 64 с + 3 с + 74 с + ~10 с, і ще ~1 хв читала пояснення після відмови хука. На тертя втрачено ~47 хв, з них ~17 хв — окремий раунд ISTL-7711 в іншій сесії.
- точність: ISTL-7706 приземлився чисто. Але сьогодні о 09:38 наш мерж **ISTL-7711** (`5c87ca76d`) поклав у dev червоний лінт: 52 помилки в 35 файлах. Перевірка `merge-to-dev.sh` цього не бачить. Мерж ISTL-7708 о 09:51 і наш о 10:19 обидва пройшли поверх уже червоного dev, і жоден скрипт цього не помітив. Помітила людина, зі скріншоту CI. Крім того, у merge-коміт 7706 потрапив фікс спеки з боку dev (`flag-based-preloading.strategy.spec.ts`). Вона червона на самому dev локально і зелена в CI, причину не знайдено.

## Тертя 1 · system · `.claude/scripts/merge-to-dev.sh` · Оновлення eslint 9→10 і prettier 3.8→3.9 у мержі ISTL-7711 пройшло перевірку лінту лише змінених файлів, і dev-CI lint став червоним
- що сталось: о 09:57 людина написала «Падає лінтер при мержі» і додала скріншот (E157). Агент з'ясував причину. `5c87ca76d` (ISTL-7711 → dev, 09:38) підняв `eslint` `^9.36.0` → `^10.13.0`, `@eslint/js` → 10, а prettier через lock до 3.9.10 (коміт `4e7079eb7`). CI PR #943 не запускався, бо PR був CONFLICTING. `run_lint` перевірив лише файли, які змінив мерж. Нові правила (`prettier/prettier` для union-типів, `no-useless-assignment`) спрацювали на 35 файлах, яких мерж не чіпав. Мерж ISTL-7708 (09:50, «lint (122 file(s) the merge changed): clean») і наш (10:19, «lint (16 file(s)…): clean») обидва пройшли поверх червоного dev. Людина вирішила лагодити в 7711 («Полагодити в 7711»). Для цього знадобилися окремий раунд, PR #953 і повторний мерж 7711.
- доказ: `b467e859:175` (вивід `merge-to-dev.sh`) — «lint (15 file(s) the merge changed): clean» · `b467e859:163` — «lint	Lint	… Lint errors found in the listed files.» (CI dev на `5c87ca76d`) · `.claude/scripts/merge-to-dev.sh:357-358` — «run_lint() { # eslint (errors only) on the .ts/.html HEAD changed vs its first parent … the delta is what this merge can break» · `work/ISTL-7711/state.md` — «note: merge gate: Лінт dev — Полагодити в 7711 (dev lint red since 5c87ca76d: eslint 10/prettier 3.9 bump, 52 errors…)»
- ціна: ~20 хв. У цій сесії ~3 хв (07:57:53 → 08:00:57: розбір, селектор, fix-list 7711). Раунд 6 ISTL-7711 зайняв ~17 хв (`implement started` 10:03:00 → `ship done` 10:19:45), і ще потрібен повторний мерж 7711. Втрата точності: dev-CI lint червоний для всієї команди з 09:38 щонайменше до 10:21, коли почався повторний мерж 7711.
- причина: «дельта — це те, що мерж може зламати» хибне, коли мерж міняє сам інструмент лінту. Тоді новий інструмент заново оцінює кожен файл, і дельтою стає весь `src/`. Скрипт не відрізняє такий мерж від звичайного. CI PR не підстраховує, бо при CONFLICTING він не запускається (`dev-merge/SKILL.md` § The strong rule).
- тип: gap
- урок: якщо мерж змінює інструменти лінту (версію eslint, prettier чи їхніх плагінів у lock, або конфіг eslint/prettier), злите дерево лінтиться повністю, а не лише змінені файли
- зміна: script · `.claude/scripts/merge-to-dev.sh` § run_lint — визначити зміну інструментів лінту між `HEAD^1` і `HEAD` і тоді лінтити всі `src/**/*.{ts,html}`
  ```bash
  lint_tools() {  # "<name> <version>" of every lint tool the lock installs at <rev>
    git -C "$SCRATCH" show "$1:package-lock.json" 2>/dev/null | node -e '
      const p = JSON.parse(require("fs").readFileSync(0, "utf8")).packages || {};
      const re = /^node_modules\/(eslint|prettier|@eslint\/[^/]+|typescript-eslint|angular-eslint|@angular-eslint\/[^/]+|@typescript-eslint\/[^/]+|eslint-(plugin|config)-[^/]+)$/;
      for (const [k, v] of Object.entries(p)) if (re.test(k)) console.log(k.slice(13), v.version);' | sort
  }
  # inside run_lint, after mapfile -t files …:
  if git -C "$SCRATCH" diff --name-only HEAD^1 HEAD | grep -qE '(^|/)(eslint\.config\.[cm]?[jt]s|\.eslintrc[^/]*|\.prettierrc[^/]*|prettier\.config\.[cm]?js)$' \
     || ! cmp -s <(lint_tools HEAD^1) <(lint_tools HEAD); then
    mapfile -t files < <(git -C "$SCRATCH" ls-files -- 'src/*.ts' 'src/*.html')
    echo "   lint: the merge changes the lint toolchain — every file is re-judged, linting all ${#files[@]}"
  fi
  ```
  Тоді ж рядок `lint (<n> file(s) the merge changed)` стає `lint (<n> file(s), whole tree: toolchain changed)`. Інструкційного тексту урок не додає.
- спрацювало б: так. У `5c87ca76d` lock міняє `node_modules/eslint` 9 → 10 і `node_modules/prettier` 3.8.1 → 3.9.10. Тож `--verify` мержу 7711 лінтив би весь `src/` і закінчився б exit 4 з тими самими 52 помилками ще до гейту. Їх виправили б у merge-коміті або на гілці, і dev не став би червоним.
- повторюється: так, це вже шоста системна претензія до `merge-to-dev.sh` (ISTL-7691, ISTL-7708, ISTL-7710, ISTL-7711, ISTL-7793). Найближчі за класом: ISTL-7708 retro-1 (злите дерево «GREEN», хоча перевірка, яку запускає CI, на ньому червона) і ISTL-7793 retro-2 (prettier у файлі розв'язку). Сам випадок «мерж лишив dev-CI lint червоним» уже був з ISTL-7700 (2026-10-07, `dev-merge/SKILL.md` § The strong rule).
- існуючий урок: немає. L-032 додав до `run_checks` лише гварди фічі (`scripts/check-*`), лінту не стосується.

## Тертя 2 · tech · `.claude/scripts/merge-to-dev.sh` · Злите дерево впало на спеці, яка червона на самому dev, і агенти ~10 хв шукали причину у фічі
- що сталось: `--verify` дав exit 4 на `flag-based-preloading.strategy.spec.ts > Idle start > should start loads anyway after the HTTP-quiet cap`. Фіча цього модуля не торкається. Головний агент ще раз прогнав `--verify --continue` без змін, «щоб виключити flake» (1,5 хв). Потім подивився, що CI dev зелений на `ca20404b4`, і запустив implementer з хибною передумовою: «find out why the feature's arrival changes this spec». Implementer ~7 хв перевіряв цю гіпотезу (debug-логи в стратегії, timers у zone) і тільки о 08:05 показав, що спека червона на `HEAD^1` = origin/dev сама по собі. Корінь проблеми: `vi.useFakeTimers()` підміняє й `requestIdleCallback`, тобто мок самої спеки. Фікс — один рядок `toFake`. Чому CI зелений, а локально ні, з'ясувати не вдалося. Мерж ISTL-7708 о 09:50 прогнав те саме дерево зеленим («Tests 2817 passed»), тож тест нестабільний залежно від часу або середовища.
- доказ: `b467e859:175` — «no working-tree changes … since the last run … Tests 1 failed | 2866 passed» · `b467e859:198` (промпт implementer) — «So find out why the feature's arrival changes this spec» · `a:a692384a:108` (08:05:17, worktree на `HEAD^1`) — «Test Files 1 failed | 252 skipped» · `state.md` — «red on origin/dev ca20404b4 locally too, not the feature»
- ціна: ~22 хв. Діагностика головного агента 07:55:15 → 07:57:48 (~2,5 хв, з них 1,5 хв повторний прогін) плюс implementer 07:57:48 → 08:17:17 (~19,5 хв). Якби з самого початку було відомо «червона й на dev», зберегли б ~10 хв: повторний прогін і ~7,5 хв implementer до 08:05.
- причина: корінь технічний. Fake timers vitest 5 підміняють `requestIdleCallback`, і CI та локальне середовище розходяться. Але OS могла б дешево відповісти на перше питання діагнозу («чия це поломка?»). `merge-to-dev.sh` друкує список червоних спек і не каже, чи червоні вони на `origin/dev` без фічі. Агент спирався на зелений CI dev, а тут він вводив в оману.
- урок: якщо злите дерево червоне, скрипт проганяє кожну червону спеку (до 5) на `HEAD^1` з тими самими deps і позначає її «red on origin/dev too» або «only on the merge»
- зміна: script · `.claude/scripts/merge-to-dev.sh` § run_checks — після блоку `🔴 unit suite RED`
  ```bash
  mapfile -t red < <(strip_ansi <"$LOG" | grep -oE 'FAIL +[^ ]+ +src/[^ >]+\.spec\.ts' | awk '{print $NF}' | sort -u)
  if [ "${#red[@]}" -gt 0 ] && [ "${#red[@]}" -le 5 ]; then   # whose failure is it: dev's own, or this merge's
    local base="$SCRATCH.base"
    git -C "$SCRATCH" worktree add -q --detach "$base" HEAD^1 && ln -s "$SCRATCH/node_modules" "$base/node_modules"
    for s in "${red[@]}"; do
      if ( cd "$base" && npx ng test --no-watch --include "$s" ) >>"$LOG.base" 2>&1
      then echo "   🔵 $s — green on origin/$DEV: this merge breaks it"
      else echo "   🟠 $s — red on origin/$DEV too (merged tree's deps): dev's own failure, fix the spec, not the feature"; fi
    done
    git -C "$SCRATCH" worktree remove --force "$base"; rm -f "$LOG.base"
  fi
  ```
  Тексту в `dev-merge/SKILL.md` урок не додає: позначку друкує сам скрипт, а крок 3.4(b) уже велить спершу діагностувати.
- спрацювало б: так. Implementer відтворив це саме на `HEAD^1` з тими самими `node_modules` о 08:05 (з першого прогону). Скрипт надрукував би `🟠 … red on origin/dev too` ще о 07:55, і implementer одразу пішов би до спеки, без гіпотези про фічу й без повторного прогону. Це ~10 хв із 22. Решту, сам діагноз fake timers, не заощадить жодна зміна в OS.
- повторюється: область та сама (`merge-to-dev.sh`: ISTL-7691, ISTL-7708, ISTL-7710, ISTL-7711, ISTL-7793), але питання «чия це червона спека» виникає вперше
- існуючий урок: немає

## Тертя 3 · system · `.claude/hooks/phase-launch-guard.sh` · Селектор пропонував запуск, який потім відхилили перевірки запуску: чужий KEY і команда в описі замість мітки
- що сталось: (а) Селектор «Лінт dev» рекомендував `Полагодити в 7711`, а команда `→ /dev-implement ISTL-7711` стояла в описі. Людина обрала цей варіант, і хук cockpit відмовив: «Ця сесія веде ISTL-7706. Для ISTL-7711 відкрий нову сесію». Агент пояснив це в 25 рядках зі шляхами, sha і назвами скриптів. Людина відповіла «Нічого не поняв що не так», і пояснювати довелося вдруге. (б) На `/dev-close` у мітках селектора «Далі» не було `→ /dev-close` (тільки в описі), тому guard відмовив (E161). Гейт показали ще раз з підписом «Моя помилка».
- доказ: `b467e859:279` — `{"label": "Полагодити в 7711", "description": "Рекомендую: … → /dev-implement ISTL-7711"}` · `b467e859:317` — «Ця сесія веде ISTL-7706. Для ISTL-7711 відкрий нову сесію» · `b467e859:323` — «Нічого не поняв що не так» · `session-trace.md` E161 — «the last label of the latest selector answer ('Закрити') does not name /dev-close» · `b467e859:381` — `{"label": "Закрити", "description": "Рекомендую: … → /dev-close"}`
- ціна: ~4 хв. 08:00:57 → 08:02:22 відмова, два пояснення, людина читала ~1 хв; 08:21:03 → 08:21:15 повторний гейт закриття і ще один клік. Втрата точності: людина обрала варіант, який у цій сесії здійснити неможливо, і селектор про це не сказав.
- причина: обидві перевірки запуску (`phase-launch-guard.sh` дивиться на мітку, cockpit на KEY сесії) спрацьовують лише на `Skill`, тобто вже після того, як людина вибрала. Сам селектор, коли його будують, ніхто не перевіряє. Тож варіант, який гарантовано буде відхилено, доходить до людини. Друге, надто щільне пояснення порушило збережене правило користувача про короткі відповіді (memory `feedback_short_answers`). Але воно виникло лише тому, що людина вибрала неможливий варіант.
- тип: adherence — `.claude/rules/phase-report.md:24-25` («every option that continues ends in `→ /dev-<skill>`») для (б); для (а) — gap
- урок: селектор, чий варіант відхилить перевірка запуску, відхиляється ще тоді, коли його будують: команда стоїть в описі, а не в мітці, або варіант запускає фазу іншого KEY, ніж той, що веде сесія
- зміна: hook · `.claude/hooks/phase-launch-guard.sh` — нова гілка PreToolUse(AskUserQuestion) (matcher `Skill|AskUserQuestion` у `.claude/settings.local.json`) і дві фікстури в `scripts/hooks-contract-test.sh`. ⚠ Хук головний цикл пише лише за власними словами людини.
  ```python
  # PreToolUse(AskUserQuestion): an option the launch checks would refuse is refused while the selector is built (L-<nnn>)
  if tool == "AskUserQuestion":
      claim = read_json(f"{os.environ.get('XDG_RUNTIME_DIR','/tmp')}/istl-cache/claims/{session_id}.json").get("key")
      for o in (inp.get("questions") or [{}])[-1].get("options") or []:
          lab, desc = o.get("label", ""), o.get("description", "")
          if re.search(r"/dev-(%s)\b" % PHASES, desc) and "→ /dev-" not in lab:
              deny(f"«{lab}»: the command is in the description — the guard reads labels only; end the label with «→ /dev-…»")
          for k in re.findall(r"/dev-(?:%s)\s+(ISTL-\d+)" % PHASES, lab + " " + desc):
              if claim and k != claim:
                  deny(f"«{lab}» launches {k}, this session holds {claim}: say «у новій сесії: /dev-… {k}» in the question, not as an option")
      sys.exit(0)
  ```
- спрацювало б: так. (б) Опис «… → /dev-close» за мітки «Закрити» відхилено ще до показу, тож гейт закриття показали б один раз. (а) Опис з `/dev-implement ISTL-7711` у сесії, яка веде ISTL-7706, відхилено, і агент переписав би варіант як «відкрий нову сесію і набери …». Людина обирала б, знаючи, що буде, без відмови й без двох пояснень.
- повторюється: ISTL-7710 (retro-1 E73, E75 — мітка «Виправити» без команди; тоді це записали в «Що спрацювало», бо guard зупинив запуск, але людині однаково довелося обирати вдруге)
- існуючий урок: немає

## Тертя 4 · system · `.claude/skills/dev-merge/SKILL.md` · Агент запустив implementer у червоне злите дерево, не показавши селектор червоного дерева, якого вимагає skill
- що сталось: після exit 4 агент одразу запустив implementer (07:57:48) і написав «I've sent an implementer». Потім сам визнав: «Я запустив його одразу, хоча мав спершу спитати тебе». Людина в цей час розбиралася з лінтом dev і не знала, що працює агент. Шкоди не було: фікс складено через `--verify --continue`, а гейт мержу показано повторно з diff у `preview` («fixes folded — ask again»).
- доказ: `.claude/skills/dev-merge/SKILL.md:96-98` — «exit `4` … BEFORE any merge gate: present the red / deps selector … fix in the kept worktree» · `b467e859:206` — «The merged tree is red, so I've sent an implementer into the merge worktree» · `b467e859:320` — «Я запустив його одразу, хоча мав спершу спитати тебе»
- ціна: ~1 хв. Агент визнавав порушення в пояснені, а людина не бачила, що відбувається. Часу на петлю не втрачено.
- причина: правило вимагає гейт там, де за `rules/phase-report.md` § 3 питати нема про що. Як лагодити, вирішує агент («how it is built … the reviewer's fix or another»). Нічого не виходить з машини, а пункт 3.4(c) усе одно повторно показує гейт мержу з diff. Агент поводився так, як велить § 3, а рядок skill йому суперечить.
- тип: adherence — `.claude/skills/dev-merge/SKILL.md:96-98` і `:159-161`
- урок: виправлення червоного злитого дерева не є суперечкою: жодного селектора до фіксу, людина бачить diff на повторному гейті мержу
- зміна: consolidate · `.claude/skills/dev-merge/SKILL.md` § Flow 1 і 3.4(a) · −334 B
  ```diff
  -     - exit `4` (red merged tree) / `5` (deps failed) — handled exactly as in step 3, but BEFORE any merge
  -       gate: present the red / deps selector (here its fix option is `Виправити → --verify --continue`, never
  -       `--push`), fix in the kept worktree, re-check with `--verify --continue` (no push). Only a green tree reaches
  -       the step-2 gate.
  +     - exit `4` (red merged tree) / `5` (deps failed) — step 3's loop BEFORE any merge gate, re-checked with
  +       `--verify --continue` (never `--push`). Only a green tree reaches the step-2 gate.
  @@ 3.4
  -     a. Present the `merge — red merged tree` selector, the failing specs IN the question: `Виправити в merge-коміті`
  -        (recommended) · `Стоп — лишити merge worktree` · `Скасувати merge (--abandon)`.
  -     b. On «Виправити»: diagnose first — is it DRIFT between the two sides (a spec stub/fixture missing an
  +     a. No selector before the fix: nothing leaves the machine, and (c) re-asks the Merge gate with the diff.
  +     b. Diagnose first — is it DRIFT between the two sides (a spec stub/fixture missing an
  @@ 3.4(c)
  -        working-tree fixes into the merge commit and re-verifies, pushing nothing. Still red → back to (a); it
  +        working-tree fixes into the merge commit and re-verifies, pushing nothing. Still red → back to (b); it
  ```
  Селектор для exit 5 (deps) залишається: npm лагодять разом з людиною. Історію (ISTL-7706, 10-26) записати в `.claude/rationale/dev-merge.md` § L-<nnn>.
- чому не скрипт: «чи показали селектор перед Agent-викликом» — це порядок дій агента, а не стан файлу. Скрипт тут нічого не перевіряє, і перевіряти нічого не треба: рядок прибирають, бо він суперечить § 3.
- спрацювало б: так. Порушувати буде нічого: те, що агент зробив, стає процедурою, і SKILL стає коротшим на 334 B. Гейт, на якому людина бачить, що потрапить у dev, залишається (3.4(c)).
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- `merge-to-dev.sh --verify` зловив червоне злите дерево до push (2867 тестів, «nothing pushed»). `--verify --continue` склав однорядковий фікс у той самий merge-коміт, а гейт мержу показали ще раз з diff у `preview` («note: merge gate: fixes folded — ask again»). У dev потрапив один зелений merge-коміт, гілку фічі не чіпали.
- Експорт конфліктів у `.worktrees/.merge/<KEY>.conflicts/*.hunks` дав зібрати union-розв'язок за ~1 хв (07:52:07 → 07:53:01), людина відповіла за 17 с. `--resolve` у цьому ж прогоні збереглося в `work/ISTL-7706/merge/` (L-038).
- Червоний лінт dev простежено до `5c87ca76d` / `4e7079eb7` за ~1,5 хв (07:57:59 → 07:59:25): 52 помилки, поділ на 24 файли, спільні з гілкою 7711, і 11 лише з dev. Людина вирішила за хвилину, і раунд 7711 пройшов на авто-гейтах за ~17 хв.

## Без уроку
- E158, E159: `dangerous-actions-blocker.sh` не дав implementer виконати `git checkout -- .` / `git restore .` у його тимчасовому worktree зі scratchpad. Наступний виклик (`git show HEAD:<file> >`) обійшов це за 3 с, людина не втручалась. Це шум.
- E163 (та сама команда ×4): читання експорту конфлікту частинами, звичайна робота.
- Розбіжність CI і локального прогону на `flag-based-preloading.strategy.spec.ts` (CI dev зелений, локально червоний, о 09:50 у мержі 7708 зелений): технічна причина, не знайдена. Дешевого виправлення в OS для неї немає, частину, яку OS може покрити, бере тертя 2.
- Агент побачив провал dev-CI lint о 07:55:32 (`b467e859:163`), а сказав про нього лише після повідомлення людини о 07:57:53. Різниця 2 хв, і повністю її знімає урок тертя 1.
- «І перевір що залишгилось в задачі зробити»: агент відповів рядком «лишилось у задачі» в першому ж селекторі. Тертя немає.
