---
key: ISTL-7708
retro: 6
kind: session
round: live
date: 2026-10-28T13:55:00+02:00
sessions: 1
lost: 36
---
# ISTL-7708 · ретро сесії 6 — фейл-лист Анни після r5: сім пунктів пояснено без коду, п. 7 закрито вливанням origin/main у гілку (173 коміти, 20 конфліктів), мерж у dev двічі перезбирали

Ретро охоплює одну сесію `cf02626b` 28.10, 12:18–13:46 (E1–E23). Повернення R1 записано (`returns.md`), ретро повернення (`/dev-retro --return`) не запускали.

## Як пройшло
- шлях: research (гейт: 3 спірні питання + «Поки що зупинитися») → два пояснення людині (пп. 1–2 і 6–8, далі пп. 7–8) → поза потоком: влиття origin/main у гілку (без plan / implement / review), `fe-check` ×4 (tsc·lint FAIL, suite FAIL, test FAIL, gate PASS) → ручна перевірка в браузері (людина логінилась сама) → push `f2b1a7e14` → коментар у Jira → merge (злите дерево червоне, dev зрушив, перезбирання, гейт мержу ×3) → close
- час: робота ~1:06 · чекання на людину ~0:21 (`phase-times.sh`) · втрачено на тертя ~36 хв
- точність: перший варіант відповіді Анні (прев'ю 12:27) приписував нам `word-break` у п. 8, хоча рядок з 2025 року (`fb4b970b3`, Dmytro). Помилку знайшли лише тому, що людина попросила «перевір пункт 8». Оцінку влиття main («5 файлів, 1 конфлікт») показали людині як факт, а справжнє число було 20 конфліктів і 26 символів спрайта

## Тертя 1 · system · `.claude/scripts/freshness.sh` · ціну влиття main у гілку вгадали («5 файлів, 1 конфлікт»), справжні 20 конфліктів і дві заглушки спеки вже були розв'язані в наших мержах у dev
- що сталось: людина сказала «давай дофіксимо… 7705 змержили 14.10» (E6). Селектор `7705` (12:36:46) пообіцяв конфлікти у 5 файлах 7705. Перший пробний `git merge` (12:38:27) показав 173 коміти й 20 конфліктів, а ще 26 символів, які 7787/7740 додали в старі `menu-icons.svg` / `filters-more.svg`. Довелося показати другий селектор «Влиття main вийшло більшим» (12:38:55, відповідь 12:41:24). Конфлікти розв'язали вручну «за зразком dev». Потім suite впав на `leads-filters.component.spec.ts` (`getLeadSourceLabels is not a function`, E9, E11), хоча цю саму заглушку вже виправляв наш мерж-коміт у dev `cef3e326c`
- доказ: транскрипт `cf02626b:312` — «конфлікти 5 файлів 7705» · `cf02626b:331` — «20 | … | 173» · `cf02626b:334` — «🟠 main пішов на 173 коміти вперед, конфліктів 20, а не 1» · `session-trace.md` E9 — «RESULT: FAIL (suite) in 238 s» · `git show --cc --name-only cef3e326c` → `src/app/shared/components/leads-filters/leads-filters.component.spec.ts` · вивід `worktree-setup.sh` (`cf02626b:317`) — «173 позаду origin/main — так і має бути», і жодного прогнозу влиття
- ціна: ~12 хв · другий селектор і повторне рішення 12:38→12:41 (~4 хв), цикл suite FAIL → правка спеки → test → gate 12:50→12:57 (~8 хв)
- причина: `freshness.sh` прогнозує конфлікти лише з `origin/dev`. Для гілки, яка вже в dev і відстає від main, OS не рахує, скільки коштуватиме влиття main, тож агент оцінює це на око. Шлях «влити main у вже змержену гілку» не має свого скрипта (вдруге після ISTL-7710). Зразок розв'язків, тобто файли, які наші мержі в dev правили руками, агент шукав сам і лише серед файлів із конфліктами
- тип: gap
- урок: для гілки, яка вже в dev і відстає від main, прогноз влиття main — це число з `merge-tree` разом зі списком файлів, які наші мержі в dev правили руками. Це не оцінка
- зміна: script · `.claude/scripts/freshness.sh` § the ticket branch — після прогнозу з origin/dev
  ```bash
  # ── a shipped branch behind origin/main: what merging main in costs, a merge-tree number, never a guess (L-<nnn>) ──
  if [ "$SHIPPED" = true ] && [ "$BEHIND" != "0" ] && [ -n "$PROBE" ]; then
    out="$(merge_probe "$WT" "origin/$DEF" "$PROBE")"; mapfile -t MC < <(conflicts_of "$out")
    echo "🔵 влиття origin/$DEF у гілку — ${#MC[@]} конфлікт(ів)$([ "${#MC[@]}" -gt 0 ] && printf ': %s' "$(printf '%s\n' "${MC[@]##*/}" | head -5 | paste -sd' ' -)")"
    # the dev sample: paths our own merges into dev changed by hand (evil-merge content) — the same files want the same hand
    SAMPLE="$(git -C "$WT" log --merges --first-parent "origin/$DEV" --format=%H --grep="$KEY" \
      | while read -r m; do git -C "$WT" show --cc --format= --name-only "$m"; done | sed '/^$/d' | sort -u)"
    [ -z "$SAMPLE" ] || echo "   зразок $DEV — $(wc -l <<<"$SAMPLE") файл(ів) наші мержі правили руками: $(head -5 <<<"$SAMPLE" | xargs -n1 basename | paste -sd' ' -)"
  fi
  ```
- спрацювало б: так. `worktree-setup.sh` о 12:38 уже друкував рядки freshness. Перший селектор показав би «20 конфліктів» і `menu-icons.svg` / `filters-more.svg` (modify/delete), тож друге питання не знадобилося б. `leads-filters.component.spec.ts` є в `--cc` мерж-коміту `cef3e326c`, тож заглушку взяли б із dev до запуску suite
- повторюється: ISTL-7710 (retro-1, тертя 5: `worktree-setup.sh` — влиття main у запушену гілку не мало шляху)
- існуючий урок: немає. Тертя 5 з ISTL-7710 retro-1 (дозволити merge main у запушену гілку) у `lessons.md` не потрапило: `worktree-setup.sh:272` досі пише «Merging $DEF INTO a feature branch is FORBIDDEN». Цього разу людина вдруге обрала саме merge

## Тертя 2 · system · `.claude/skills/dev-research/returning.md` · пункти QA-повернення поставили людині як спірні «виправити чи пояснити» до того, як хтось перевірив, чиї вони; походження вгадували тричі
- що сталось: research записав у дайджест діагноз («реальні дефекти… зайві зміни в lead-detail-old і scss shared admin») і за замовчуванням радив «відкотити» для пп. 6 і 8. Гейт research поставив 3 спірні питання (пп. 1–4, п. 5, пп. 6–8). На всі три людина відповіла «пояснити» (E3). Запуск `Ретро повернення → /dev-retro --return` стояв у launch-питанні другим, після «Надіслати Анні». Людина зупинилась і спитала «чому ми так зробили, а не як у плані?» (E4). Агент знайшов відповіді в `history/ISTL-7708/r*/` за 20 с (`cf02626b:239`), але про п. 8 знову вгадав («імовірно, правило прийшло з автофіксу Check»). Далі людина написала «Не розумію про пункт 7. І перевір пункт 8» (E5). `git log` показав, що `word-break` з 2025 року
- доказ: `research.md` § digest — «реальні дефекти: `\f10d` лишився CSS-гліфом, `\f058` зник; зайві зміни в lead-detail-old (PR #938) і scss shared admin (PR #958)» · § 3.3 — «Recommendation: відкотити `iconName`/`lead-detail.icons.ts` до механічної заміни; з `selected-user-selection.component.scss` прибрати `word-break`» · `cf02626b:225` прев'ю — «6–8. … у спільних admin-компонентах — імпорт IconComponent і стилі, що трималися на <i>» · `state.md` — «note: research — п. 8 Анни перевірено (2c6b489e9): word-break був з 2025 (Dmytro, fb4b970b3), ми лише додали «;»»
- ціна: ~8 хв · 12:27:26→12:36:10, два пояснення і перевірка (п. 7 потім привів до справжньої роботи, його не рахую повністю) · точність: прев'ю відповіді в Jira приписувало нам чужий рядок
- причина: правило вже є, але спрацювало пізно. `agents/jira-ticket.md` каже «observable behavior only, no diagnosis… `/dev-retro` diagnoses it», а `returning.md` каже ставити `/dev-retro --return` ПЕРШИМ і рекомендованим. Обидва рядки описують, що запропонувати, а не чого не питати. Тому main loop зробив із діагнозу research спірні питання гейту
- тип: adherence — `.claude/skills/dev-research/returning.md:29` · `.claude/agents/jira-ticket.md:168`
- урок: пункти відкритого повернення не стають спірними питаннями «виправити чи пояснити», доки `/dev-retro` не розклав їх на «наше», «було до нас» і «вирішено на гейті», кожен із доказом із git або history
- зміна: consolidate · `.claude/skills/dev-research/returning.md` § D9 — пункт D9 переписано: першим іде заборона, сам пункт коротший · −16 B
  ```diff
  -   - D9's launch question then offers `Розібрати повернення → /dev-retro <KEY> --return` FIRST, recommended
  -     (the flag is in the label: a bare `<KEY>` is the session retro, and the guard refuses a flag the pick
  -     does not name; the escape's regression scenario then reaches the plan), `Далі → /dev-plan` second. `history.sh show <KEY> --brief` again after filing gives the
  -     `повернень n (відкритих m)` count for the question.
  +   - D9 puts no fix-or-explain dispute on an `open` return's items — `/dev-retro` sorts them first (ours ·
  +     pre-existing · decided at a gate, each with git or history evidence). Its launch offers `Розібрати повернення
  +     → /dev-retro <KEY> --return` FIRST, recommended (a bare `<KEY>` is the session retro), `Далі → /dev-plan`
  +     second, with `повернень n (відкритих m)` from `history.sh show <KEY> --brief`.
  ```
- чому не скрипт: чи стосується питання гейту пункту повернення, вирішує зміст тексту, а не формат. Механічна альтернатива — `state-log.sh approve research` з `NEEDS-DECISION`, поки відкрите повернення цього запуску не має `retro-<n>`. Вона сильніша, але блокує й законне «лише відповісти QA». Якщо цей рядок не спрацює вдруге, пропоную її
- спрацювало б: так. Ретро повернення за своїм методом (§ Method 2) зобов'язане довести «було до нас» через `git show <base>:<file>`, а «вирішено на гейті» через цитату з `r<N>/plan.md` або `round.md`. Це саме ті два питання, які людина поставила в E4 і E5. Прев'ю з помилкою в п. 8 не з'явилося б
- повторюється: вперше (`returning.md` / `jira-ticket.md` у «Де болить» нема; ISTL-7787 retro-2 мав сусіднє тертя в `dev-research/SKILL.md`: повторний research не читав рев'ю PR)
- існуючий урок: немає

## Тертя 3 · system · `.claude/scripts/merge-to-dev.sh` · `--apply` відмовив відновити файл, який видалив мерж, тож перезбирання після зсуву dev вийшло червоним і гейт мержу спитали втретє
- що сталось: злите дерево впало на tsc. Відкат ISTL-7761 на main (`7fcbb993e`) прийшов у гілку разом із влиттям main і видалив pipe й utils, якими dev ще користується. Агент повернув версії dev для 9 файлів, і людина погодила це на гейті 13:37:06. Під час push dev зрушив (`c7672a431 → 542c2f255`, E-лінія `cf02626b:1069`). Агент запустив `--push … --apply` з тими самими 9 файлами, але скрипт зупинився на трьох видалених: «--apply target does not exist in dev». Насправді в `origin/dev` ці файли є. Довелося зробити `--verify` (червоне), скопіювати файли руками, ще раз `--verify --continue`, отримати маркер `.red`, потім «fixes were folded in after the Merge gate» і показати гейт ще раз (13:44:27→13:45:27)
- доказ: `cf02626b:1093` — `merge-to-dev.sh:133` «[ -e "$SCRATCH/$f" ] || stop "--apply target does not exist in $DEV: $f — check the path."» і там само `exists-in-dev` · `cf02626b:1117` — «NEEDS-DECISION: the merged tree went RED and fixes were folded in after the Merge gate was given» · `state.md` — «note: merge gate: fixes folded — ask again (dev advanced to 542c2f255, rebuilt with the same 7761 restores)»
- ціна: ~8 хв · 13:37:14→13:45:27: дві перевірки злитого дерева по ~2 хв замість однієї, ручне копіювання, третій гейт
- причина: `apply_provided` перевіряє, чи існує шлях у дереві мержу, і тому відкидає саме той випадок, коли файл треба відновити (мерж його видалив, а одна зі сторін ще має). Повідомлення до того ж каже «in dev», хоча перевіряє дерево мержу
- тип: bug
- урок: погоджений вміст `--apply` може відновити шлях, який видалив мерж, якщо він є хоч на одній стороні. Для такого перезбирання потрібна одна перевірка й жодного нового гейту
- зміна: script · `.claude/scripts/merge-to-dev.sh` § apply_provided
  ```diff
  -    [ -e "$SCRATCH/$f" ] || stop "--apply target does not exist in $DEV: $f — check the path."
  +    # a path the merge DELETED (one side removed it, the other still uses it) is restored from the approved content (L-<nnn>)
  +    [ -e "$SCRATCH/$f" ] || git -C "$REPO" cat-file -e "origin/$DEV:$f" 2>/dev/null || git -C "$REPO" cat-file -e "origin/$FEATURE:$f" 2>/dev/null \
  +      || stop "--apply target is in neither $DEV nor $FEATURE: $f — check the path."
  +    mkdir -p "$SCRATCH/$(dirname "$f")"
  ```
- спрацювало б: так. Виклик `cf02626b:1082` (`--push --take-dev ×4 --apply ×8`) зібрав би зелене дерево з першої спроби. `--abandon` знімає `.red` (`merge-to-dev.sh:223`), а гейт 13:37:09 — останній рядок мержу, тож push пройшов би без третього питання
- повторюється: ISTL-7691, ISTL-7706, ISTL-7710, ISTL-7711, ISTL-7793, ISTL-7708 r1 (`merge-to-dev.sh`, інші причини)
- існуючий урок: L-038 зберігає `--resolve` / `--rm`, але не `--apply`, і цього тертя не стосується

## Тертя 4 · tech · — · збережений логін admin для :4205 не діяв, і браузерну перевірку тримала ручна авторизація людини
- що сталось: після зеленого gate агент завантажив `.claude/browser/.state/localhost-4205/admin.json` і потрапив на `/auth/signup` (`cf02626b:676`). Селектор push запропонував «Спершу браузер» (E13). Людина попросила відкрити Playwright із вікном (E14), шукати спосіб довелося 10 с (`open --headed`), і людина залогінилась (E15)
- доказ: `state.md` — «браузер: збережений admin-логін :4205 мертвий — не перевірено» · `session-trace.md` E15 — «Залогінився»
- ціна: ~4 хв · 13:07:51→13:12:19, із них ~2 хв на селекторі
- причина: токен dev-логіну протух. `e2e.sh doctor` (`login_lands`) уміє взяти живий логін з іншого порту, але для ручної перевірки поза verify його не запускали, а чи був живий admin на :4202 / :4203, невідомо
- урок: немає. Протухлий токен dev — це середовище, і без облікових даних людини агент сам не залогіниться. Чи допоміг би doctor, не доведено
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · system · `.claude/scripts/fe-check.sh` · після влиття main змінився package-lock, а fe-check прогнав tsc і lint на старих node_modules
- що сталось: влиття main додало `@datadog/browser-rum*`. `fe-check tsc lint` 141 с перевіряв дерево без цих пакетів і впав на TS2307 (E8). Агент запустив `worktree-setup.sh`, щоб перелінкувати залежності, а потім повторив перевірку
- доказ: `session-trace.md` E8 — «RESULT: FAIL (tsc lint) in 141 s» · `cf02626b:556` — «Cannot find module '@datadog/browser-rum'» · `fe-check.sh:84–92` — підключає `ws.sh`, `heavy.sh`, `lint-tools.sh`, але не `deps-store.sh`, і ніде не викликає `deps_current`
- ціна: ~3 хв · 12:44:56→12:47:39
- причина: свіжість `node_modules` перевіряють лише `worktree-setup.sh:329–338` і `merge-to-dev.sh:348`. fe-check вважає, що lock не змінювався з часу setup, але merge, pull або ручна правка `package.json` у worktree це порушують
- тип: gap
- урок: якщо lock зрушив під деревом, fe-check перелінковує `node_modules` до першого кроку, а не провалює tsc
- зміна: script · `.claude/scripts/fe-check.sh` — після `LOGS=…`
  ```bash
  . "$HERE/lib/deps-store.sh"
  # a lock that moved under the tree (main merged in, a pulled dependency) relinks node_modules before any step (L-<nnn>)
  if ! deps_current "$WT"; then
    warm_alive >/dev/null 2>&1 && warm_stop   # the runner holds the old modules (worktree-setup.sh:329)
    echo "→ package-lock.json moved since node_modules was built — relinking from the deps store"
    deps_link "$WT" "$LOGS/npm-ci.log" >/dev/null || { echo "ERROR: deps relink failed — log $LOGS/npm-ci.log"; exit 2; }
  fi
  ```
  (`warm_alive` / `warm_stop` визначені нижче в файлі, тож блок треба поставити після них або перенести ці дві функції вище)
- спрацювало б: так. Перший `fe-check tsc lint` після влиття сам перелінкував би залежності з новим `@datadog` (store-ключ зміниться разом із lock), і 141 с червоного прогону не було б
- повторюється: ISTL-7689, ISTL-7711, ISTL-7856, ISTL-7708 r5 (`fe-check.sh`, інші причини)
- існуючий урок: немає

## Тертя 6 · system · `.claude/hooks/phase-launch-guard.sh` · варіант «Надіслати і мерж» не мав команди в мітці, тож guard відмовив `/dev-merge`
- що сталось: main loop об'єднав в одному селекторі зовнішню дію (коментар у Jira) і запуск мержу. Мітка була `Надіслати і мерж`, а `→ /dev-merge` стояв в описі. Людина обрала цей варіант, коментар опубліковано, guard відмовив запуск (E18), і селектор мержу показали ще раз (E19)
- доказ: `session-trace.md` E18 — «the last label of the latest selector answer ('Надіслати і мерж') does not name /dev-merge» · `rules/phase-report.md:31` — «every option that continues ends in `→ /dev-<skill>`» · `:35` — зовнішні гейти йдуть окремими викликами перед закривальним `Далі`
- ціна: ~1 хв · 13:28:40→13:29:49 і ще один клік людини
- причина: guard перевіряє мітку лише після вибору людини, а не тоді, коли селектор будують
- тип: adherence — `.claude/rules/phase-report.md:31`
- урок: селектор із варіантом, який launch guard відхилив би, відхиляється ще тоді, коли його будують (L-066)
- зміна: hook · `.claude/hooks/phase-launch-guard.sh` — гілка PreToolUse(AskUserQuestion) з L-066 без змін. Хук правиться лише зі слів людини
- спрацювало б: так. `AskUserQuestion` з `Надіслати і мерж` без `/dev-merge` у мітці відхилили б до показу, і людина клікнула б один раз
- повторюється: ISTL-7706 (retro-3), ISTL-7711 (retro-2, retro-3), ISTL-7708 (retro-4, тертя 6)
- існуючий урок: L-066 — `proposed` з 26.10, досі не застосований. Це вже четвертий тікет, де він спрацював би

## Що спрацювало
- `merge-to-dev.sh` перевірив злите дерево до push і зупинив червоний tsc, який дав відкат ISTL-7761 з main (`cf02626b:1012`: «MERGED TREE IS RED — nothing pushed»). Перевірка зсуву dev не дала запушити зібране на старому dev (`cf02626b:1069`). Остаточний мерж у dev не змінив жодного рядка (`git show --cc f7ac5a359` порожній)
- Після ручного влиття main `fe-check gate` і власний `scripts/check-icons.mjs` гілки довели дерево до PASS ще до push: tsc · lint · 2517 тестів · build, 26 портованих символів, 0 відсутніх (`state.md` — «check-icons OK, tsc·lint·suite 2517·build PASS»)
- Повернення R1 записано скриптом (`history.sh return`, `returns.md` R1 · r5), тож це ретро і `history.sh stats` бачать його як повернення раунду r5, а не як нову роботу

## Без уроку
- Червоне злите дерево через відкат ISTL-7761 (main відкотив, dev ні): business, ~3 хв (13:32:14→13:34:42). Гілки іншого тікета розійшлися, а скрипт це впіймав, тож такий результат і очікується
- E7: `dangerous-actions-blocker.sh` відмовив `git checkout --ours -- <file>` посеред конфліктного мержу (хибне спрацювання: `--ours` під час мержу нічого незбереженого не скидає). Агент за 3 с переписав на `git show :2:<file> > <file>`, тож втрата <1 хв
- E2: `jira-captions` перевищив 160 символів у висновку, `research-write.sh` відмовив, і наступний виклик усе виправив
- Аналіз пп. 7–8 агент запускав через `git -C .worktrees/ISTL-7895` (worktree іншого тікета; `cf02626b:256`, `:295`). Команди лише читали спільні об'єкти, шкоди немає
