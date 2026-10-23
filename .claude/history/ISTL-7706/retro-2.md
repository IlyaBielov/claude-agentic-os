---
key: ISTL-7706
retro: 2
kind: session
round: live
date: 2026-10-20T12:15:00+03:00
sessions: 21
lost: 109
---
# ISTL-7706 · ретро сесії 2 — рев'ю Dmytro прийшло посеред раунду 4 і загубилось; раунд 2026-10-20 переробив count-ендпоінти, але push знову коштував зайвих кіл

## Як пройшло
- шлях: research → plan → specs → implement → verify ×3 → review → implement ×2 (fix 1–2) → review ×2 (10-08…10-13) · plan (AC7) → implement → review → implement (fix 3) → review → push (10-14) · review → implement (fix 4, ребейз) → review → push (10-19) · research (рев'ю Dmytro) → plan → implement → review → implement ×2 (дрібниці) → review ×2 → review (раунд доказів) → push (10-20)
- час: робота ~5:51 · чекання на людину ~1:27 (весь прогін за трейсом) · сьогодні 09:54 → 11:58 · втрачено на тертя ~109 хв (з них ~28 на два раунди дрібниць, які обрала людина, див. § Без уроку)
- точність: PR #923 з 10-14 по 10-19 ніс `/leads/count` і `/orders/count`, що розходяться зі списком (Mongo count проти OpenSearch-списку; DealPredictor і admin tag search на `/orders`). Знайшов це Dmytro, читаючи BE, а не система. Сьогоднішній red-proof не виконано, бо serve не перезібрав зміну. Крок Apply в UI-MYCRM-FILTER-01 на даних wholesaler не виконується.

## Тертя 1 · system · `.claude/agents/planner.md` · AC7 спланували на count-ендпоінти, які рахують не те, що показує список; розбіжність виміряли, але пояснили здогадкою
- що сталось: 10-14 проба показала `/leads/count` 648 проти `totalDocs` 693. План лишив `/leads` на limit-1, але на certify-гейті людина сказала «Давай все зробимо правильно», і main loop перевів `/leads` на count. Розбіжність він пояснив «stale index», не прочитавши, як BE рахує count і як будує список. Для `/my-leads` план узяв `/orders/count`, не звіривши фільтри count-запиту зі списком. Обидві розбіжності 2026-10-19 знайшов Dmytro, прочитавши BE-код. Сьогоднішній раунд відкотив `/leads` (Amendment 1) і звузив `/orders` (E120–E133)
- доказ: `state.md` — «note: plan gate: Паритет — probe 2026-10-14: /leads/count 648 vs totalDocs 693 (wholesaler) → /leads keeps limit-1» · `state.md` — «note: certify gate: Other — user: «Давай все зробимо правильно /leads/count» → /leads switches to count; search-service totalDocs 693 vs 644 returned docs (stale index), Mongo count 648» · `research.md:171` — «🔴 /leads/count = Mongo countDocuments, список = OpenSearch: розходиться на /saved-leads, текстовому пошуку, Refund Sold Out, сорті Lead price» · `session-trace.md` Агенти — 10-14 план писав один `planner` («Re-plan ISTL-7706 adding AC7»), критика не було
- ціна: ~40 хв · сьогоднішні plan + implement + review (10:00 → 10:59, 54 хв) пішли на 5 пунктів рев'ю, і дві розбіжності count забрали більшу частину: відкат leads-list і його спеку, нова проба для DealPredictor і `orders_list`+пошук. Плюс ~5 хв роботи 10-14 над `/leads` (спеки leads-list, implement), яку сьогодні відкотили. Точність: розбіжний лічильник 5 днів стояв у PR
- причина: виміряну розбіжність рахунку пояснили припущенням, а не читанням BE. Зміну скоупу вільним текстом на гейті main loop застосував сам, без planner і критика, тож ніхто не перевірив, на чому вона тримається
- тип: gap
- урок: немає — обидва потрібні уроки вже є і датовані після раунду 2: L-015 («a measured mismatch is diagnosed before it decides scope», 10-14 15:08, план того дня 13:03–13:22) і L-024 («A Decision … resting on BE behavior cites the BE guard file:line», 10-15). Сьогодні цей клас уже ловиться: `plan-critic.md:6` цитує `controllers/leads.js:2684` (count) проти `:1338` (список), `plan-critic.md:47` — `controllers/orders.js:901-916` проти `:1591`. Лишається лазівка: вільний текст на гейті змінює Decision без критика. Certify-гейта, де це сталося, більше нема, і правило на один випадок я не пропоную
- спрацювало б: ні → урок не пропоную
- повторюється: ISTL-7684, ISTL-7689, ISTL-7793, ISTL-7706 retro-1 (`.claude/agents/planner.md` — 7×, найдорожча область)
- існуючий урок: L-015, L-024 — датовані після раунду 10-14, тож спрацювати не могли; 2026-10-20 спрацювали (plan-critic.md:6, :47)

## Тертя 2 · system · `.claude/scripts/ship-preflight.sh` · Рев'ю Dmytro «поки не мержити» лежало на PR #923 від 17:19 10-19, а система далі «чекала на його рев'ю»
- що сталось: fix-раунд 4 почався о 17:16:45, рев'ю Dmytro прийшло о 14:19:21Z (17:19:21 за місцевим). Після нього `/dev-push` о 17:50 зробив force-push і перезалив FE-Impact, а `/dev-exit` о 18:00 записав «NEXT: /dev-merge ISTL-7706 after Dmytro's review». Сьогоднішній research спершу теж написав «чекає рев'ю Dmytro» (E120, `0f64493f:95`). Рев'ю знайшлося лише тоді, коли main loop вручну прочитав `gh pr view --json reviews` (`0f64493f:162`)
- доказ: `0f64493f:163` — «"r":[{"a":"Dmitrovich2022","s":"COMMENTED","t":"2026-10-19T14:19:21Z"}]» · `state.md` — «note: PR #923 open (45e09ba0e, fix round 4 force-pushed) … · NEXT: /dev-merge ISTL-7706 after Dmytro's review» · `ship-preflight.sh:107` — `gh pr list … --json number,state,baseRefName,isDraft,mergeable,url,assignees,title` (рев'ю не запитуються) · `git-context.sh:54` — `--json number,state,title,headRefName,baseRefName,url,updatedAt` · `0f64493f:37` — «history: 0 раунд(и) · повернень 0 (відкритих 0) · ретро 1» (A4 не впізнав відвантажений тікет, і `scan-jira --key` з L-021 не запустився)
- ціна: ~12 хв · push і FE-Impact раунду 4 (17:50:48 → 17:57:15, ~7 хв), які сьогодні зробили ще раз, плюс ручне читання PR і переписаний вердикт research (~5 хв). Точність: ціла ніч «чекання» на рев'ю, яке вже було, і FE-Impact у Jira з розбіжним `/leads/count`
- причина: жоден скрипт на шляху push → exit → research не читає людських рев'ю відкритого PR. `ship-preflight ## pr` бачить лише стан і конфлікти, `git-context.sh` — назву й дату. COMMENTED-рев'ю не змінює `reviewDecision`, тож statusline теж мовчить. L-021 читає рев'ю через `history.sh scan-jira`, але research запускає його лише для тікета, що повертається, а `history.sh show --brief` губить мітку `live-shipped`, щойно в тікета з'являється ретро
- тип: bug — `.claude/scripts/history.py:403-405` (brief друкує `live-shipped` лише коли нема ні раундів, ні повернень, ні ретро) + gap у `ship-preflight.sh` § pr
- урок: людське рев'ю чи коментар на відкритому PR, новіші за наш останній push, — це 🔴 рядок у кожному скрипті, що дивиться на PR (push, research), і NEEDS-DECISION перед push поверх нього
- зміна: script · `.claude/scripts/ship-preflight.sh` § pr_section + `.claude/scripts/git-context.sh` § Пул реквести + `.claude/scripts/history.py` § cmd_show --brief
  ```
  # ship-preflight.sh:107 — запитати й рев'ю
  --json number,state,baseRefName,isDraft,mergeable,url,assignees,title,reviews,comments
  # pr_section python: SINCE = ISO останнього `ship done:` у state.md (argv), ME = gh api user .login
  for p in opn:
      for r in (p.get("reviews") or []) + (p.get("comments") or []):
          a = r.get("author") or {}; at = r.get("submittedAt") or r.get("createdAt") or ""
          if a.get("login") in (ME, None) or at <= SINCE or a.get("is_bot"): continue
          body = " ".join((r.get("body") or "").split())[:140]
          print("LINE  🔴 %s · %s · %s — «%s»" % (a["login"], r.get("state", "COMMENT"), at, body))
          print("REASON PR #%s: %s %s since our last push — read it before pushing over it"
                % (p["number"], a["login"], r.get("state", "commented").lower()))
  # git-context.sh:54 — +latestReviews; у «Пул реквести» під PR: `  - 💬 <login> <state> <date> — «<body[:120]>»`
  # history.py cmd_show --brief: live і є ретро без раундів → "history: live-shipped · " + bits
  ```
- спрацювало б: так — о 17:50 10-19 `--pre-push` завершився б `NEEDS-DECISION (PR #923: Dmitrovich2022 commented since our last push …)` з цитатою «поки не мержити» ще до force-push і FE-Impact. Сьогодні рев'ю стояло б у `git.md`, і research не довелося б читати PR вручну
- повторюється: ISTL-7787 (`.claude/scripts/ship-preflight.sh` у stats; retro-2, L-021 — той самий клас: рев'ю на PR не дійшло до системи)
- існуючий урок: L-021 — не спрацював, бо `history.sh show --brief` для тікета з ретро, але без архіву, друкує «0 раунд(и)», і крок A4 (`skills/dev-research/SKILL.md:119`) прочитали як «не повертався»; до того ж L-021 живе лише в research, а не на push

## Тертя 3 · system · `.claude/hooks/dangerous-actions-blocker.sh` · Два схвалені git-переписування не мали дозволеного шляху: відкат файлу до origin/main агенти зробили в обхід хука, а force-push після ребейзу віддали людині
- що сталось: план просив `git -C <worktree> checkout origin/main -- <file>`, хук відмовив, і два імплементери записали файли через `git show origin/main:<f> > <f>`; на агенті AC7 спрацювало попередження безпеки. Окремо гілку ребейзнули зі схвалення людини (10-19 на гейті implement, 10-20 на гейті research), але `/dev-push` § 6 знає лише звичайний push. Main loop обидва рази сказав «force-push мені заборонено хуком» і дав команду для `!`, хоча хук `--force-with-lease` пропускає. Той самий клас уже був у цьому тікеті: E28 10-13 (відновлення RED-спеків) і E129 (verify в e2e-worktree)
- доказ: `plan.md:35` — «`git -C <worktree> checkout origin/main -- <обидва шляхи>`» · `state.md` — «drift: implementers reverted files via 'git show origin/main:<f> > <f>' after the hook refused 'git checkout origin/main --' (security warning on the AC7 agent …)» · `state.md` — «note: review gate: Обхід хука — Прийняти відкат (result = origin/main; retro case: a plan revert needs a sanctioned way)» · `0f64493f:1032` — «🟠 force-push мені заборонено хуком: його запустиш ти через !» · `dangerous-actions-blocker.sh:161` — «--force-with-lease stays allowed» · `skills/dev-push/SKILL.md:150-151` — «Never `--force` (the dangerous-actions-blocker enforces this too)»
- ціна: ~10 хв · повтори імплементерів і спірне питання «Обхід хука» на гейті рев'ю (~4 хв), два ручні `!`-push із поясненнями в селекторі (10-19 17:53–17:54, 10-20 11:46–11:47, ~3 хв кожен). Точність: `git show > f` перезаписує файл без перевірки незакоміченого, тобто саме того, від чого захищає хук, і гейт цей обхід прийняв
- причина: для двох дій, які план або гейт уже схвалили, немає скрипта. Хук правильно відмовляє в загальній формі, але не каже, чим її замінити, а скіл push не описує гілку після ребейзу. Агенти добудовують решту самі: або обходять хук, або перекладають дію на людину
- тип: gap
- урок: кожне git-переписування, яке план або гейт уже схвалили (файл назад до origin/main, push після схваленого ребейзу), робить скрипт, що перевіряє безпечність сам; агент ні обходить хук, ні віддає команду людині
- зміна: script · новий `.claude/scripts/file-revert.sh` + `.claude/scripts/ship-preflight.sh` § --pre-push + `.claude/skills/dev-push/SKILL.md` § 6 · −75 B
  ```
  # file-revert.sh <KEY> <path>… — плановий відкат у worktree тікета до origin/main
  #   шлях із незакоміченими змінами (git diff --quiet HEAD -- <p> ≠ 0) → REFUSED: <p> has uncommitted edits
  #   є на origin/main → git show origin/main:<p> > <p>; нема → git rm -q <p>
  #   останній рядок: READY: <n> file(s) = origin/main
  # ship-preflight.sh --pre-push — останній рядок називає саму команду:
  #   origin/<br> — предок HEAD           → READY: … · push: git -C <wt> push -u origin <br>
  #   не предок, і жодного коміту гілки в origin/dev → READY: … · push: git -C <wt> push --force-with-lease=<br>:<sha origin/<br>> -u origin <br>
  #   не предок, а коміт гілки вже в dev → REFUSED: rebased after dev — never force over a dev-merged branch
  ```
  ```diff
  - gate` again). Then plain
  -   `git -C <worktree> push -u origin <branch>` — the e2e branch only on Q3 `Пушити разом із FE`, else it
  -   leaves at `/dev-merge`'s «PR тестів» answer (`e2e.sh pr` pushes it). Never
  -   `--force` (the dangerous-actions-blocker enforces this too). The `-u` matters:
  + gate` again). Then the
  +   `push:` command that `READY:` line names — the e2e branch only on Q3 `Пушити разом із FE`, else it
  +   leaves at `/dev-merge`'s «PR тестів» answer (`e2e.sh pr` pushes it). The `-u` matters:
  ```
  Повідомлення відмови хука для `checkout <ref> -- <path>` може назвати `file-revert.sh`. Це зміна хука, тож вона можлива лише за словами самої людини
- спрацювало б: так — імплементери викликали б `file-revert.sh` (чисті шляхи, результат такий самий, як origin/main), а `--pre-push` видав би lease-команду, яку агент запускає сам після гейта push. Хук її пропускає (`dangerous-actions-blocker.sh:161-166`). Застереження: якщо класифікатор auto mode відмовить lease-push, команда однаково буде готова для `!`
- повторюється: вперше як тертя ретро (у цьому тікеті трапилось 4 рази: E28, E129, implement 10-20, два push)
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/lib/ac-status.ts` · Перед push 4 ★ «не доведені», хоча код не мінявся від їхнього e2e-прогону, і знадобився окремий раунд доказів
- що сталось: після двох раундів, що правили лише спеки, `ship-preflight ## ac` дав `UNPROVEN=4` (E140). Раунд «Довести» о 11:43–11:45 прогнав ті самі три тести і отримав 3/3 зелених, а AC5 лишився 🟤 env, як вирішили на гейті плану
- доказ: `0f64493f:1012` — «AC1 — ★ e2e «Re-entering /leads issues no provider request»: e2e-runs.tsv records no green run of UI-LEADFEED-PERF-01 on this code» · «AC7 — … no `PASS (e2e: <test id>)` — no e2e run is recorded for it» · `e2e-runs.tsv` — PERF-01 і FILTER-01 `passed` на `35925b05` о 10:54:59 з кодом e2e `86562e23`, а вже о 10:55:27 код e2e став `2c135aff`, бо verify змінив лише `my-leads-live-count.spec.ts` (mtime 10:54–11:00) · `e2e.sh:331` — `e2e_code_id` хешує ВЕСЬ e2e-worktree · `verify.md` round 10 — рядок AC7 «PASS: admin /my-leads …» без `(e2e: …)`, хоча `UI-MYCRM-FILTER-01` того ж раунду зелений
- ціна: ~8 хв · 11:35:49 NEEDS-DECISION → 11:46:11 гейт рев'ю, з них ~2 хв гейт коштував би й так
- причина: ідентичність коду e2e одна на весь репозиторій, тож правка спеку одного тесту робить недійсними прогони всіх інших. А ★ e2e доводиться лише рядком verify, де названо id, хоча той самий Target id зелений у `e2e-runs.tsv` на цьому коді
- тип: gap
- урок: доказ ★ e2e — це журнал `e2e.sh`, прив'язаний до власного spec-файлу тесту плюс спільного коду підтримки; правка чужого spec-файлу його не скасовує, і формулювання рядка verify не вирішує, якщо Target id зелений на цьому коді
- зміна: script · `.claude/scripts/e2e.sh` § e2e_code_id + `.claude/scripts/lib/e2e-results.py` + `.claude/scripts/lib/ac-status.ts` § --ship
  ```
  # e2e.sh: e2e_code_id <wt> [<spec file>] — ls-tree без Documentation/**, *.md і без УСІХ *.spec.ts,
  #   плюс blob-рядок самого <spec file>; e2e-results.py пише в колонку 6 id для spec-файлу кожного рядка
  # ac-status.ts e2eOk: порівнює l.e2e з e2eIdFor(l.file) (той самий хеш), а не з одним e2eNow
  # ac-status.ts strict: рядок не цитує id → cited = targetIds (Target-клітинка spec map), якщо рядок PASS
  ```
- спрацювало б: так — PERF-01 і FILTER-01 від 10:54:59 збігаються за своїми spec-файлами, бо змінився лише spec my-leads; AC7 бере `UI-MYCRM-FILTER-01` з Target і зелений рядок від 10:55:27; дрейф `35925b05 → 49cd2c7c` торкається лише спеків. Перший preflight дав би `UNPROVEN=1` (AC5), і гейт одразу пішов би на «Комітити з причиною», як і сталося о 11:46
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · system · `.claude/skills/dev-implement/SKILL.md` · Ланку Implement → Review хук відкинув на раунді 6, бо Skill викликали в одному повідомленні з Bash, що пише рядок `implement done (clean)`
- що сталось: на раунді 5 (`0f64493f:819–820`) і раунді 6 (`:920–921`) main loop видав Bash (state-log … `implement done (clean)`) і `Skill(dev-review)` паралельно. На раунді 5 Bash був коротким і встиг; на раунді 6 той самий Bash спершу ганяв `fe-check gate` і `spec-tamper --prove`, тож guard прочитав state.md до запису рядка і відмовив (E137). Main loop повторив ту саму паралельну пару (`:924`), а тоді спитав людину селектором (`:930`)
- доказ: `session-trace.md` E137 — «phase-launch-guard.sh: the last label of the latest selector answer ('Виправити → /dev-implement ISTL-7706') does not name /dev-review» · `0f64493f:922` — «implement done (clean): 2026-10-20T11:25:56+03:00» записано вже після відмови · `skills/dev-implement/SKILL.md:148` — «`Skill(dev-review, <KEY>)` in the same turn»
- ціна: ~6 хв · 11:25:56 відмова → 11:31:22 рев'ю запущено (повтор, селектор, клік людини)
- причина: скіл каже «у тому ж ході», але не каже «після того, як виклик кроку 2 повернувся», тож модель паралелить ці два виклики. Guard читає state.md у момент PreToolUse, тому результат залежить від того, хто перший
- тип: gap
- урок: виклик, що запускає наступну фазу, іде лише після того, як повернувся виклик, який записав її передумову в state.md, і ніколи не в тому самому повідомленні
- зміна: skill · `.claude/skills/dev-implement/SKILL.md` § 4 крок 4 · −1 B
  ```diff
  - 4. `Skill(dev-review, <KEY>)` in the same turn — no selector (`rules/phase-report.md` § 2).
  + 4. `Skill(dev-review, <KEY>)` after step 2's call returns, never in its message; no selector.
  ```
- чому не скрипт: хук бачить лише свій виклик, а не сусідній у тому ж повідомленні. Опитування state.md з guard (чекати ≤ 30 с на `implement done (clean)`) — механічна альтернатива, але це зміна хука (лише за словами людини), і невідомо, чи паралельний Bash іде, поки триває PreToolUse
- спрацювало б: так — послідовні виклики дають guard рядок `implement done (clean)` ще до Skill, як випадково й сталося на раунді 5
- повторюється: та сама область — ISTL-7691, ISTL-7787 (`.claude/skills/dev-implement/SKILL.md`, інші причини); сама гонка вперше
- існуючий урок: немає

## Тертя 6 · system · `.claude/scripts/e2e.sh` · Red-proof verify провалився: serve :4202 не перезібрав зламаний файл, і «зелений» прогін на зламаному дереві потрапив у журнал
- що сталось: verify зламав `getAllCached` (`if (true || !this.providersAll$)`) і прогнав PERF-01, тест лишився зеленим (`a:aa24540d:574`). Спроба дочекатися перезбірки через `sleep 25; curl main.js` заблокована (E130). Агент визнав, що serve не перезібрав, і red-proof не виконав. У `e2e-runs.tsv` лишились два рядки `UI-LEADFEED-PERF-01 passed` на дереві `7b5816d0`, тобто зі зламаним кодом
- доказ: `verify.md` round 10 — «red-proof: НЕ ВИКОНАНО — зламав `getAllCached` …, але dev-serve :4202 не перезібрав зміну (у логу нема rebuild; PERF-01 лишився зелений на зламаному дереві …)» · `e2e-runs.tsv` — «UI-LEADFEED-PERF-01 passed 7b5816d08c1e… 2026-10-20T10:56:32» і «…10:57:44»
- ціна: ~5 хв · спроби verify 10:52 → 10:58. Точність: цього раунду нема доказу, що ★ AC1 ловить поломку (діє red-proof раунду 6), а журнал містить «passed» на коді, якого браузер не бачив
- причина: `e2e.sh run` вважає, що serve віддає поточне дерево worktree, і не перевіряє, чи серв перезібрався після останньої зміни джерел. Стара збірка після правки — відома пастка (пам'ять `reference_serve_traps`: stale bundle після implement), але скрипт її не ловить
- тип: gap
- урок: прогін e2e на worktree-serve спершу доводить, що serve перезібрав код новіший за останню зміну джерел; без цього прогону нема і рядка в журналі
- зміна: script · `.claude/scripts/e2e.sh` § cmd_run
  ```
  # перед Playwright, коли run_tree — FE worktree тікета з serve:
  #   SRC = найновіший mtime у <wt>/src/**; LOGM = mtime .worktrees/.serves/<KEY>.log
  #   SRC > LOGM → чекати ≤ 60 с, поки LOGM > SRC (Angular пише «Application bundle generation complete» на кожну перезбірку)
  #   не дочекались → ERROR: serve :<port> has not rebuilt since <newest file> changed — /dev-serve <KEY> --restart
  ```
- спрацювало б: так — прогін на зламаному дереві або дочекався б перезбірки й став би червоним (red-proof виконано), або завершився б `ERROR:` з командою restart замість «passed» у журналі. Треба ще перевірити на живому serve, що лог справді росте на кожну перезбірку
- повторюється: вперше як тертя ретро (пастка є в пам'яті `reference_serve_traps`)
- існуючий урок: немає

## Що спрацювало
- Сьогоднішній plan-critic довів обидві розбіжності count посиланням на BE file:line (`plan-critic.md:6` — `controllers/leads.js:2684` проти `:1338`; `:47` — `controllers/orders.js:901-916`). Це L-024 у дії: гейт плану звузив AC7 на доказах, а не на здогадці. Цей крок критика не прибирати.
- ac-ledger переніс рядки після раундів, що правили лише спеки: раунди 11 і 12 — «drive 0 · carry 11» (`verify.md`). Два nit-раунди не ганяли браузер наново (L-019).
- Обхід хука не сховали: implement записав його в `note: implement — … drift:` (`state.md`), гейт рев'ю виніс його окремим питанням. Саме тому тертя 3 видно.

## Без уроку
- Два раунди дрібниць (5 і 6), ~28 хв (11:01:36 → 11:35:35 без 5,5 хв тертя 5), клас decision. Обидва селектори рекомендували «Прийняти → /dev-push» і позначали дрібниці як 🔵 «записано, не виправляю» (`0f64493f:733`, `:883`). Людина свідомо обрала якість спеків. Охорона NITS-ONLY у `fix-scope.sh:30` пропускає лише раунд, який людина назвала сама, і так і було. Раунд 6 з'явився тому, що рецензент раунду 5 знайшов 3 нові дрібниці в коді самого виправлення; це очікувана ціна вибору, а не дефект системи.
- UI-MYCRM-FILTER-01: крок Apply на даних wholesaler не виконується (`my-leads-live-count.spec.ts:69-72` — `if (counted === 0) { … toBeDisabled(); return; }`). Гейт рев'ю показав це 🟠 і назвав ручний доказ 56=56, 4=4 (`0f64493f:733`), тож система це не сховала. Принцип уже записано в L-018 («Mock before you skip»). Виправлення — завдання цього тікета: Apply під акаунтом, де є рядки, або `page.route` на `/orders/count` і `/orders/all`. Статична перевірка не відрізнить ранній `return` на даних від guard у слухачі запитів (`:33`).
- E121 (запис файлу з фіксованим ім'ям у `/tmp` від digest-editor — хук спрацював як належить), E128 (браузер не відкритий, наступний виклик виправив), E122/E126 (`dev-conflicts` від freshness — очікувано до `/dev-merge`) — шум.
