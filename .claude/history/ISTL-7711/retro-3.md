---
key: ISTL-7711
retro: 3
kind: session
round: live
date: 2026-10-26T12:05:00+02:00
sessions: 1
lost: 21
---
# ISTL-7711 · ретро сесії 3 — раунд AC3 (прибрати /bookmarks-leads) пройшов без петель за ~1 год, але щойно доданий L-068 змусив Check переформатувати 10 чужих файлів

## Як пройшло
- шлях: close r2 → plan (auto, S-lane) → implement (Check ×3) → review (auto PASS) → push → merge → close; без петель назад
- час: робота ~0:50 · чекання на людину ~0:11 · втрачено на тертя ~21 хв
- точність: `fe-check` записав PASS для AC3 зі застарілого warm-прогону ще до коду (ac-runs.md 11:02:27), тож red-proof дав хибний UNPROVEN. У state.md на 34 с з'явився хибний `spec-sync done`. Обидві помилки знайшли в тому ж раунді, у dev нічого хибного не пішло

## Тертя 1 · system · `.claude/scripts/fe-check.sh` · L-068 спрацював на гілці, чий новий тулчейн уже був у dev, і Check переформатував 10 файлів поза планом
- що сталось: план зачіпав 1 файл. Check двічі впав на `fix lint` (раунди 1–2 у check.md, 11:10 і 11:17) і лише втретє пройшов (11:23). Агент прогнав `prettier --write` і правив `no-useless-assignment` у 10 файлах, яких тікет не торкався. Серед них `lead-checkout.store.ts` переписано повністю, 340 рядків. Ці файли dev уже полагодив у merge-коміті 9b402006f, тому на push два з них дали конфлікт із dev (питання «Конфлікти» на гейті), а на мержі їх розв'язали через `--take-dev`. Ревʼю-панель розбирала drift (hex-літерал, pre-existing subscribe у переформатованих файлах). E81–E87
- доказ: `state.md` — «drift: whole-src lint (L-068 fired: eslint 10 vs origin/main) made Check fix 10 files outside the plan … lead-checkout.store.ts reformatted whole» · `state.md` — «merge gate: … automatch-status.ts, lead-checkout.store.ts: --take-dev» · `check.md` round 1–2 — «FAIL (fix lint)»
- ціна: ~16 хв. Check тривав 11:05→11:23 (≈18 хв) проти ≈6 хв чистого прогону (`fix gate` 234–357 с), тобто ≈12 хв втрат. Ще ≈2 хв на питання про конфлікти на push, ≈1,5 хв на два зайві файли при мержі й ≈1 хв на розбір drift після рев'ю. Точність: у гілці лишився коміт b31dd2f36 «style(lint) … across src» із переформатуванням, яке dev відкинув
- причина: `step_lint` вирішує, чи лінтити весь `src/`, порівнюючи тулчейн із `merge-base origin/main HEAD`. Bump eslint 10 / prettier 3.9 зроблено в цій гілці, тож відносно main тулчейн «рухався» в кожному раунді, поки гілка не потрапить у main. Проте dev уже весь перелінтований під цей тулчейн (round 6 + merge-коміт, L-064). Перевірив на worktree: відносно main-base `moved`, відносно `264681657`, останнього коміту гілки в dev на старті раунду, `same`. Порівняння з `origin/dev` напряму теж не допомагає, бо в dev інший тікет (ISTL-7705) змінив `eslint.config.js`. До того ж L-068 пішов у роботу неперевіреним: хук не дав агенту запустити ще не відстежений `lib/lint-tools.sh` (E74)
- тип: bug
- урок: тулчейн «рухався», лише якщо він змінився після останнього коміту гілки, який уже є в dev. Що вже в dev, те перелінтував мерж (L-064)
- зміна: script · `.claude/scripts/fe-check.sh` § step_lint — база для `lint_tool_moved` = `merge-base origin/dev HEAD` замість `origin/main`. Це виправлення L-068, а не новий урок. Історія → `.claude/rationale/fe-check.md` § L-068
  ```diff
  -  if lint_tool_moved "$WT" "$(git -C "$WT" merge-base origin/main HEAD)"; then   # eslint/prettier moved: every file is re-judged (L-068)
  +  if lint_tool_moved "$WT" "$(git -C "$WT" merge-base origin/dev HEAD)"; then   # moved since the branch last reached dev: every file is re-judged (L-068)
  ...
  -    echo "🔵 lint — eslint/prettier or their config moved since origin/main: the whole src/, ${#files[@]} file(s)"
  +    echo "🔵 lint — eslint/prettier or their config moved since the branch last reached dev: the whole src/, ${#files[@]} file(s)"
  ```
- спрацювало б: так. На старті раунду 3 `lint_tool_moved <wt> 264681657` дає `same` (перевірено), тож лінт іде лише по дельті (main.routes.*), зайвих правок і конфліктів немає. У першому раунді bump іще не в dev, тому ціль L-068 зберігається
- повторюється: той самий клас, що ISTL-7711 retro-2 Тертя 1 (L-068, зона `merge-to-dev.sh`: ISTL-7708, 7710, 7711, 7793). Для `fe-check.sh` — уперше
- існуючий урок: L-068. Застосований того ж дня (10:50), у цьому раунді спрацював уперше, але з хибною базою. Пропоную виправити його, а не додавати дубль

## Тертя 2 · system · `.claude/scripts/lib/fe-warm.py` · warm runner видав PASS зі старої версії спеку, і PASS AC3 записано до коду
- що сталось: warm runner стартував 11:00:24, повна збірка йшла 11:00:25→11:01:09. Spec-author переписав `main.routes.spec.ts` о 11:00:47, тобто посеред збірки. Reader прийняв цикл, бо той завершився після правки: «Tests 3 passed», хоча у файлі вже було 7 тестів, і `ac 3` записав `AC3 unit: PASS 11:02:27`. Агент помітив, перезапустив з `FE_CHECK_NO_CACHE=1` і знову отримав PASS з того ж застарілого стану. Лише `cold` дав справжній RED (11:03:49). Потім red-proof оголосив `UNPROVEN AC3`, і головному циклу довелося закривати це через `spec-tamper --prove`
- доказ: `ac-runs.md` — «AC3 unit: PASS 2026-10-26T11:02:27 · tree e3fbf023c» перед «AC3 unit: FAIL 11:03:49 · tree e3fbf023c» (той самий tree) · transcript spec-author — «🟢 test — Test Files 1 passed (1) · Tests 3 passed (3) · warm runner» · `state.md` — «unit-red: UNPROVEN AC3 (red-proof saw no failing ac run before the PASS)»
- ціна: ~4 хв (≈1,5 хв розслідування spec-author, cold-перезапуск ≈1 хв, ≈1 хв на рішення щодо UNPROVEN на рев'ю). Точність важливіша за хвилини: `fe-check` — єдиний, хто засвідчує AC, і він засвідчив вердикт для коду, якого вже не було. Red-proof зловив проблему лише тому, що це сталося до коду. Те саме на Green дало б хибний ✓
- причина: `fe-warm.py` вважає цикл свіжим за часом його КІНЦЯ (`ts > latest`), хоча заголовок `fe-check.sh` обіцяє «last cycle began AFTER the newest edit». Правку, що потрапила посеред збірки, watcher не побачив, нового циклу не було, і гілка REACT_MS («nothing the bundle watches changed») прийняла старий результат
- тип: bug
- урок: результат warm runner'а дійсний, лише якщо цикл ПОЧАВСЯ після найновішої правки. Якщо правка припала на збірку і нового циклу не було, runner вважається застарілим (rc 6, перезапуск)
- зміна: script · `.claude/scripts/lib/fe-warm.py` § wait loop (`ready`) — початок циклу береться з рядка `is_start` перед `idx` (той самий пошук, що в `build_errors`). Історія → `.claude/rationale/fe-check.md` § L-<nnn>
  ```diff
  -        ready = kind in ('merged', 'norerun') and ts > latest and now - ts >= SETTLE_MS
  +        began = cycle_start(lines, idx)   # its bundle read the files when it began, not when it ended
  +        ready = kind in ('merged', 'norerun') and began > latest and now - ts >= SETTLE_MS
  +        if not ready and kind in ('merged', 'norerun') and began <= latest < ts and now - latest >= REACT_MS:
  +            print('🟠 warm runner is stale: an edit landed mid-build and no cycle followed it')
  +            return 6
           if not ready and kind in ('merged', 'norerun') and ts <= latest and now - latest >= REACT_MS:
  ```
- спрацювало б: так. Правка 11:00:47 лежить між початком (11:00:25) і кінцем циклу, нового циклу не було, тому через 10 с rc 6. `fe-check.sh` на rc 6 уже перезапускає runner (рядок 343), і повний прогін бачить 7 тестів з red на «bookmarks-leads»: перший рядок ac-runs стає FAIL, і red-proof дає PROVED
- повторюється: уперше
- існуючий урок: немає (memory «Warm test runner» знає лише про НОВИЙ спек-файл)

## Тертя 3 · system · `.claude/scripts/spec-sync.sh` · `apply | tail -3 && state-log … "spec-sync done"` записав done після REFUSED
- що сталось: на закритті r2 інша сесія змінила `specs/README.md`, і `spec-sync apply` відмовив (`REFUSED … changed since the plan`). Ланцюжок з `| tail -3 &&` узяв exit code від `tail` і записав `spec-sync done: 10:51:05`. Агент одразу анулював цей рядок нотаткою, перепланував і повторив гейт «Спек»; правильний done з'явився о 10:51:33. E76
- доказ: transcript 994 — «spec-sync.sh ISTL-7711 apply 2>&1 | tail -3 && bash .claude/scripts/state-log.sh ISTL-7711 line "spec-sync done: …"» → «REFUSED: .claude/specs/README.md changed since the plan … spec-sync done: 2026-10-26T10:51:05» · `state.md` — «note: close: spec-sync done line above is void»
- ціна: ~1 хв (нотатка, повторний plan, повторне питання). Точність: хибний `spec-sync done` після останнього `plan done` змушує `/dev-close` (SKILL.md:36) пропустити дельту, і living spec тихо її втратив би
- причина: вердикт скрипта і запис про нього розділені між двома командами, а SKILL каже «Then `state-log.sh …`». Будь-який ланцюжок через пайп ховає REFUSED
- тип: adherence — `CLAUDE.md:124` «A script's last line is its verdict: … `REFUSED:` stop and ask»
- урок: рядок стану, що засвідчує дію скрипта, пише сам скрипт за своїм вердиктом, а не агент наступною командою
- зміна: script · `.claude/scripts/spec-sync.sh` § apply — після `APPLIED` скрипт сам викликає `state-log.sh <KEY> line "spec-sync done: <ISO>"`. Плюс consolidate `.claude/skills/dev-close/SKILL.md` § 4.2 · −106 B
  ```diff
  -   plan — plan again and re-ask; `hooks/path-guard.sh` refuses it outside this step. Then
  -   `state-log.sh <KEY> line "spec-sync done: $(date -Iseconds)"` — recorded before the teardown, so a failed
  -   removal still leaves the sync idempotent. `Не застосовувати` → nothing written, `… line "note: close: spec
  +   plan — plan again and re-ask; `hooks/path-guard.sh` refuses it outside this step. `APPLIED` writes the
  +   `spec-sync done:` line itself. `Не застосовувати` → nothing written, `… line "note: close: spec
  ```
- спрацювало б: так. Після REFUSED скрипт не пише done, а агентові нема чого дописувати, тож пайп нічого не сховає
- повторюється: уперше
- існуючий урок: немає

## Що спрацювало
- Auto-гейти Plan і Review: перший селектор, який людина побачила в раунді, був push-гейт (`plan gate: approved … auto — 0 disputes · lint clean · S-lane`, `review gate: … auto — PASS · 0 disputes`). Раунд пройшов за ~1 год без жодної петлі
- `spec-tamper --prove` дав незалежний доказ RED на origin/main («Route table has no bookmarks-leads entry»), тож хибний UNPROVEN закрили без питання до людини
- `spec-sync apply` відмовив, коли інша сесія змінила `specs/README.md`, і не перезаписав реєстр поверх чужих рядків. `merge-to-dev.sh --resolve / --take-dev` розібрав три конфлікти за ~3,5 хв

## Без уроку
- Guard відмовив `/dev-plan` після повторного гейту «Спек» (E78, ~0,5 хв). Повторне питання мало знову нести launch-опцію (`phase-report.md` § 3: «present the gate again»). Перевірку селектора під час побудови вже запропоновано в L-066 (proposed)
- `/dev-plan` до `/dev-close` (E72, ~1 хв). Система сама пояснила, що дельту r2 буде втрачено, і перенаправила на close, тож це спрацювало як задумано
- E80 (помилка json у python, виправлена наступним викликом) і E83 (verify: браузер не відкрито, наступний виклик його відкрив) — шум
