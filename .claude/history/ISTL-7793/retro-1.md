---
key: ISTL-7793
retro: 1
kind: session
round: live
date: 2026-10-14T09:56:42+03:00
sessions: 3
lost: 24
---
# ISTL-7793 · ретро сесії 1 — раунд 2 пройшов за один прохід, крім Verify: план замокав 400, якого локальний BE не мав лише тому, що його не підтягнули

## Як пройшло
- шлях: research → workspace → plan → specs → implement → verify ×2 (моки, потім справжній BE) → review → push → impact → merge (CONTENT-конфлікт з ISTL-7799, union) → retro; петель implement / review не було, раундів виправлень 0
- час: робота ~0:50 · чекання на людину ~0:11 · втрачено на тертя ~24 хв (без нічної перерви: 10-13 12:22 сесія впала на тижневому ліміті одразу після запуску verify-раунду 2)
- точність: verify раунд 1 стояв на `page.route`-моках GET і PATCH, а припущення моку «-02 routes the GET to show ZIP mode (BE never stores it)» хибне. Раунд 2 показав, що справжній BE зберігає `active_zips` + `zips` і відмовляє лише програмі тільки з ZIP. e2e -02/-03 досі мокають 400 (пропозицію прибрати моки не застосовано), а самі тести в e2e-tests не закомічені — за рішенням людини.

## Тертя 1 · system · `.claude/agents/planner.md` · BE-зміна вже в `dev`, локальний BE на 6 комітів позаду — план замокав 400 і записав «user's call» у Risks, тож Verify пройшли двічі
- що сталось: research зафіксував, що BE PR #913 змержено в dev. Planner через grep не знайшов `target_area_required` у `ispeedtolead-be/` (checkout на 6 комітів позаду), тому спроєктував verify і всі 3 e2e на `page.route` 400. Рішення «підтягнути BE» потрапило в `### Risks`, а Risks на гейті не питають. Людина вперше побачила це питання на verify-гейті, після 39 хв роботи verify-агента на моках, і обрала справжній BE (E15). Тоді `be-sync.sh` за 4 с перемотав BE на 6 комітів, і 3 рядки довелося проганяти вдруге (E16–E20).
- доказ: `plan.md` — «The local BE has no `target_area_required` (grep over `ispeedtolead-be/` finds nothing; the checkout is 6 commits behind) … so verify does not depend on `/dev-be-serve --sync`.» · `plan.md` § Risks — «a hand check against the real 400 needs `/dev-be-serve --sync` (user's call)» · `session-trace.md` E15 — «Докази: «Ще зі справжнім BE» — варіант 2/3 (не рекомендований)» · транскрипт `3c40acdb:685` — «🟢 legacy BE: 'dev' fast-forwarded → origin/dev (6 commits)»
- ціна: ~13 хв · другий verify-раунд: 10-13 12:22 відкриття раунду (~1 хв) + 10-14 06:21→06:29 повторний прохід агента і main loop (~9 хв) + другий verify-гейт (~3 хв). Ціну точності видно вище: моки в e2e і хибне припущення про ZIP-режим. Час на побудову моків у раунді 1 не рахую, бо його не виділити з 39 хв агента.
- причина: `dev-be-serve` правильно лишає pull за людиною («Never add `--sync` on your own … pulling is the user's call»), але жоден гейт цього питання не ставить. Planner поклав рішення людини в Risks, тобто в єдиний блок плану, який гейт не показує як питання.
- урок: рішення, яке належить людині, ніколи не пишеться в Risks. Зокрема BE-зміна, що вже в `dev`, але відсутня в локальному checkout, стає Open question «підтягнути BE чи мокати», і рекомендується sync.
- зміна: agent · `.claude/agents/planner.md` § Risks (template) — абзац під `- <risk> → <mitigation>`
  ```
  (a mitigation that is a choice for the person — «user's call», «needs /dev-be-serve --sync», «ask PM /
  BE» — is NOT a risk: the Plan gate never asks Risks. Write it under ### Open questions, recommended answer
  first. One case binds every BE-backed ticket: the ticket's BE change is merged on `dev` but the local
  checkout lacks it (grep finds nothing, `be-status.sh` shows the repo behind origin/dev) →
  `- [ ] Підтягнути локальний BE (/dev-be-serve --sync — лише fast-forward dev) чи мокати <the response>
  через page.route?` — recommend the sync and plan verify + e2e against the real response; a mock proves the
  FE against our guess of the BE, and the verify gate will ask for the real one.)
  ```
- спрацювало б: так — Open question гейт питає обов'язково (`rules/phase-report.md` § 4). Людина обрала б sync, як обрала на verify-гейті, тож раунд 1 Verify одразу пройшов би на справжньому 400 (be-sync займає 4 с), без другого раунду і без мокнутого 400 у -02/-03.
- повторюється: вперше
- існуючий урок: немає

## Тертя 2 · tech · — · після ночі backend і serve лежали, AWS SSO протух — людина сама запускала `aws sso login`
- що сталось: сесія 10-13 обірвалася на тижневому ліміті. 10-14 `be-serve.sh` знайшов legacy BE без відповіді, а monorepo не піднявся через протухлу SSO-сесію ECR. Людина виконала `aws sso login --profile developer` (E16), потім підняли serve.
- доказ: `session-trace.md` E16 — «manual — aws sso login --profile developer» · транскрипт `351e0cb8:82` — «🟠 ECR login: AWS SSO session for profile 'developer' is expired»
- ціна: ~4 хв · 06:17:14 → 06:21:15: читання стану, be-serve, SSO-логін людини (~1,5 хв), serve
- причина: облікові дані AWS живуть годинами, а тікет розтягнувся на два дні. Скрипт назвав причину точно, і людина виправила її однією командою.
- урок: немає — SSO-логін дозволено робити лише людині, а `be-serve.sh` уже називає причину. Дешевшої перевірки немає.
- спрацювало б: ні → урок не пропоную
- повторюється: вперше
- існуючий урок: немає

## Тертя 3 · system · `.claude/scripts/scenarios-lint.sh` · назви сценаріїв із « — » зламали розбір рядків verify.md: 9 хибних розбіжностей, людина вставила попередження з HUD сама
- що сталось: planner назвав браузерні сценарії «Browser — …», бо так названо 4 сценарії в living spec `automatch-setup-wizard`. Рядок verify має формат `<name> — <verdict>`, а `criteria.ts` (ac-status і dev-hud) ріже назву на першому « — ». Через це ac-status показав 5 orphan/loose і 4 unjudged. Людина помітила це в HUD і вставила в чат (E14). Main loop перейменував сценарії на «Browser: …» в `scenarios.md` і `verify.md` вже після затвердженого плану. `scenarios-lint.sh` на Plan пройшов чисто.
- доказ: `session-trace.md` E14 — «⚠ розбіжностей 9: … рядок verify «Active program never autosaves an empty target area · Browser» не називає жодного сцена…» · `state.md` — «note: verify: scenario titles «Browser — …» renamed «Browser: …» in scenarios.md + verify.md — the row parser splits at the first « — »» · `.claude/skills/dev-hud/hooks/criteria.ts:344` — `(.+?)(?:\s+—\s+(.*))?$`
- ціна: ~3 хв · аналіз (11:48:27→11:48:54), перейменування в двох файлах і нотатка (12:14:50→12:17:25), плюс увага людини. Ціна точності: поки назви не перейменували, ac-status показував 9 хибних розбіжностей. Гейт із такими даними ввів би людину в оману.
- причина: формат рядка verify і формат назви сценарію суперечать один одному, і жодна перевірка на Plan цього не ловить. Та сама назва з « — » уже була в r1 (`r1/scenarios.md:73,75`) і в ISTL-7799, тож це повториться на кожному тікеті цієї capability.
- урок: назва сценарію не містить « — », бо це роздільник «назва — вердикт» у verify.md. Lint на Plan ловить це до того, як назва стане рядком.
- зміна: script · `.claude/scripts/scenarios-lint.sh` § 4 — новий блок 4b одразу після перевірки Given/When/Then
  ```bash
  # ── 4b. a scenario name holds no " — ": verify.md rows are `<name> — <verdict>` and ac-status / dev-hud
  # (criteria.ts) split at the FIRST " — " → the row names nothing, the scenario reads unjudged (ISTL-7793)
  DASH=$(awk -v f="$F" '/^#### Scenario: .* — /{ printf "%s:%d  scenario \"%s\" holds \" — \" — verify rows split at the first \" — \"; write \"Browser: …\" instead\n", f, NR, substr($0,16) }' "$F" 2>/dev/null)
  if [ -n "$DASH" ]; then printf '%s\n' "$DASH"; N=$((N+$(printf '%s\n' "$DASH" | wc -l))); fi
  ```
- спрацювало б: так — перевірено на `r1/scenarios.md`: блок ловить рядки 73 і 75 («Browser — last county unchecked…»). Lint на Plan ISTL-7793 упав би, planner назвав би сценарії «Browser: …», і E14 не сталося б. MODIFIED-блок, що копіює стару назву з living spec, теж упаде. Це правильно: перейменування сценарію spec-sync не ламає.
- повторюється: ISTL-7691 (той самий файл, інша перевірка — L-001)
- існуючий урок: немає (L-001 правив `scenarios-lint.sh`, але про capability-блоки, не про назви)

## Тертя 4 · system · `.claude/agents/verify.md` · verify-агент віддав e2e-спек, що не компілюється — main loop повертав його на виправлення
- що сталось: три нові тести пройшли `e2e.sh run` зеленими, бо транспіляція Playwright ігнорує типи. Але `e2e.sh lint` упав на 5 помилках TS, серед них неіснуючий імпорт `PlaywrightApiClient` з `@/api-client` і `window` без типів. Main loop відправив спек назад через SendMessage, і агент виправив його.
- доказ: транскрипт `3c40acdb:637` — «auto-match-target-area.spec.ts(7,10): error TS2305: Module '"@/api-client"' has no exported member 'PlaywrightApiClient'» · `agents/verify.md` § authoring — «(`e2e.sh lint` is the caller's, after you return; ad hoc, run it once at the end)»
- ціна: ~2 хв · 12:15:00 → 12:17:19 (2 хв 19 с), один зайвий обмін з агентом перед гейтом
- причина: агент закінчує на зеленому `run`, який типів не перевіряє, а lint за інструкцією запускає вже caller. Через це помилку компіляції знаходять після hand-back.
- урок: хто написав тест, той прогоняє lint перед hand-back, бо зелений запуск Playwright ще не означає, що тест компілюється.
- зміна: agent · `.claude/agents/verify.md` § e2e authoring «Then run just it» — замінити дужку про lint
  ```
  then `bash .claude/scripts/e2e.sh lint <KEY>` once, after your last authored test is green — Playwright
  transpiles without type-checking, so a green run is not a compiling test (ISTL-7793: an invented import
  passed `run` and failed lint). The caller still re-runs lint before the gate.
  ```
- спрацювало б: так — помилки TS2305 і `window` агент побачив би у своєму ж контексті й виправив до hand-back, тож другого обміну не було б.
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · system · `.claude/scripts/lib/ac-ledger.ts` · `ac-ledger unmapped` у раунді 2 вимагав прив'язати до spec map 10 файлів раунду 1, які вже в dev
- що сталось: наприкінці Implement `ac-ledger.sh unmapped` двічі повернув `NEEDS-DECISION (10 unmapped file(s))` (E11, E12). Це були файли PR #906 (auto-match-list/**, checkbox, automatch-geo, automatch-status), уже злиті в dev і перевірені в r1. Main loop python-правкою дописав їх у Files одного сценарію затвердженого `scenarios.md`.
- доказ: `session-trace.md` E12 — «NEEDS-DECISION (10 unmapped file(s), 0 empty cell(s) — add globs to the spec map)» · `state.md` — «note: Files: round-1 files (auto-match-list/**, wizard component, checkbox, automatch-geo, automatch-status) → round-1 regression guards row» · `ac-ledger.ts` § unmapped — `git('log', '--first-parent', '--no-merges', '--name-only', '--format=', \`${base}..HEAD\`)` при `base = merge-base origin/main HEAD`
- ціна: ~2 хв · 14:41:24 → 14:42:35 плюс ручна правка контракту після plan-гейту, без гейту
- причина: «власні зміни тікета» рахуються від merge-base з `origin/main`. У гілці, яку мержать повторно (один тікет — одна гілка, `CLAUDE.md` § Git flow), туди потрапляють коміти попередніх раундів, хоча вони вже в dev. Spec map раунду 2 їх не описує, і не має описувати.
- урок: для гілки, яку мержать повторно, unmapped рахує лише коміти, яких ще немає в `origin/dev`. Попередні раунди вже покрила їхня власна spec map.
- зміна: script · `.claude/scripts/lib/ac-ledger.ts` § unmapped — діапазон власних комітів
  ```diff
  -    own = new Set(git('log', '--first-parent', '--no-merges', '--name-only', '--format=', `${base}..HEAD`).split('\n').filter(Boolean))
  +    // a re-merged branch (fix round): commits already in origin/dev were mapped and verified by their own
  +    // round — only what is not in dev yet must be in THIS spec map (ISTL-7793 r2: 10 round-1 files)
  +    let range = `${base}..HEAD`
  +    try { git('rev-parse', '-q', '--verify', 'origin/dev'); range = 'origin/dev..HEAD' } catch { /* no dev ref: whole branch */ }
  +    own = new Set(git('log', '--first-parent', '--no-merges', '--name-only', '--format=', range).split('\n').filter(Boolean))
  ```
- спрацювало б: так — коміти 6f49bd362 і f247812a2 доступні з origin/dev (PR #906 merged). `own` містив би лише незакомічені файли раунду 2, а їх spec map покривала, тож було б `READY`. Для гілки, якої ще немає в dev, `origin/dev..HEAD` дорівнює власним комітам, бо dev містить main, і поведінка не змінюється.
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- `merge-to-dev.sh`: позначка «↳ 1 own commit(s) touch it» (L-003) і перевірка злитого дерева (2129 тестів) дали розв'язати CONTENT-конфлікт з ISTL-7799 як union за ~5 хв з одним гейтом, без жодного ризику для dev (`state.md` — «merge gate: conflicts — --resolve store.spec.ts = union»).
- Dispute на verify-гейті прямо питав, чи досить мокнутого 400 («Досить перевірки з мокнутим 400, чи прогнати ще й зі справжнім BE?»). Так людина зловила слабкі докази, а раунд на справжньому BE знайшов хибне припущення моку про ZIP-режим. Цей dispute не можна прибирати і тоді, коли план уже питатиме про sync.
- `ac-ledger.sh` у раунді 2 перевіряв 3 рядки, а 2 переніс (файли не змінились). Його `NEEDS-DECISION` у E17 («round 2 has no verdict yet — resume that round») не дав відкрити раунд 3 поверх незакритого раунду після обриву сесії.

## Без уроку
- E3 `jira-verdict.sh`: «takeaway is 166 chars — max 160» виправили наступним викликом, це шум.
- E4 AC 3 «Вважати викресленим» (не рекомендований варіант) — рішення людини, петлі не було.
- E7 planner шукав `test-id-registry.json` у корені e2e-tests, потім знайшов `scripts/test-id-registry.json:30,37` (є в плані), це шум.
- E18 `secrets-read-blocker.sh` заблокував grep по `.env*`: правильне спрацювання, наступний виклик обійшовся без нього.
- E19 v2-токен відхилив `:3000`. Агент перейшов на v1-логін і записав це у `verify.md`, це шум.
- E22 / review-panel: власний `ls review.md` і `KeyError: 'markdown'` при розборі виходу панелі виправили наступним викликом.
- E20 «e2e тести локально, не заливати» — рішення людини, без ціни в часі. Ціна точності в тому, що QA не отримає тестів у e2e-tests. Фіксую, не оскаржую.
- E25 «А що від бекенда щє потрібно?»: гейт уже казав «нових запитів до BE нема», людина питала ширше (техборг BE, мобільний клієнт), ~1 хв.
- `merge-to-dev.sh ISTL-7793` дав NEEDS-DECISION через порожню Jira-гілку, хоча гілку обрали на research. Наступний виклик передав її явно, ~5 с.
- Обрив сесії на тижневому ліміті (10-13 12:22) спричинило середовище, а не OS. Нічну перерву не рахую.
