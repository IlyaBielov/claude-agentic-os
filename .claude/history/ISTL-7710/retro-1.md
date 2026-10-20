---
key: ISTL-7710
retro: 1
kind: session
round: live
date: 2026-10-20T13:26:12+03:00
sessions: 4
lost: 118
---
# ISTL-7710 · ретро сесії 1 — три поведінки, яких план не передбачив, знайшов браузер; далі @defer, що не міг спрацювати, і контракт, який розійшовся з кодом

## Як пройшло
- шлях: research → plan → certify → implement ×6 · verify ×4 (10-14, старий потік) · review ×4 · push ×2 (CodeRabbit-раунд 10-19, main злито в гілку) → merge (тримали на ніч до апруву Дмитра, 10-20)
- час: робота ~5:06 · чекання на людину ~2:00 · втрачено на тертя ~118 хв (`phase-times.sh`)
- точність: у PR нічого хибного не пішло — guest-burst, тему Syncfusion і порожню дошку Kanban зловив verify до пушу. Лишилось одне: `scenarios.md:54-56` досі каже «beginning after first render» / «starts after the first lead card is visible», а код стартує після HTTP-quiet, і PERF-07 тепер перевіряє саме це (раунд 5, «Поправити тест»). Без правки `/dev-spec-sync` перенесе в живу специфікацію контракт, якого вже не перевіряє жоден тест.

## Тертя 1 · system · `.claude/agents/plan-critic.md` · план не передбачив, що робить код, який тепер вантажиться раніше
- що сталось: verify r1 (E19–E21, 16:06–16:51) знайшов 3 blocking. Гість на `/auth/login` префетчить ~170 чанків. Preload my-leads виконує module-scope `<link>` Syncfusion: +467 KB CSS на `/leads` і на логіні. Фон стартує через ~1,5 с після навігації, а перша картка з'являється на ~9,4 с. Далі пішли розмова на гейті (E22–E24), fix-list round 1, implement 17:01–17:12 і verify r2 17:14–17:40.
- доказ: `plan.md:56` — «expect: … first-party JS after `load`: wholesaler +0.5–1 MB, admin more (3 admin chunks), guest 0» (жоден крок і жоден сценарій не гейтять гостя) · `fix-list.md` round 1 — «[blocking] Guests preload everything — `flag-based-preloading.strategy.ts`: no gate on a signed-in user» · «`order-kanban.component.ts:48-54` appends `<link href=cdn.syncfusion.com/…/tailwind3.css>` at MODULE scope» · «[blocking] Background burst starts before the feed renders»
- ціна: ~45 хв · зайвий раунд implement (10 хв) + verify r2 (26 хв) + ~10 хв розмови на гейті verify r1 (E22–E24, 16:31–16:43)
- причина: план 10-14 писали scout + planner, незалежного критика тоді не було: plan-panel з `plan-critic` з'явився 2026-10-15 (`f9887ae`). Measurement `expect:` передбачив «guest 0», але це передбачення ніхто не звірив із кроками. Нинішній критик своїм «every viewer and path» покрив би гостя. Проте він ніде не питає, що виконує код, який зміна вантажить раніше: module-scope side effects чанка і що сторінка ще тягне, коли настає idle. Саме так прослизнули дві інші поведінки.
- тип: gap
- урок: зміна, що вантажить або запускає код раніше чи деінде (preload, idle-робота, eager import), отримує питання критика про module-scope side effects цього коду і про те, що сторінка ще завантажує в цей момент
- зміна: agent · `.claude/agents/plan-critic.md` § Mode `questions` — новий пункт після «what goes away»; вступний абзац (історія «where most escapes are born») переїжджає в `.claude/rationale/plan-critic.md` під `## L-<nnn>` · −58 B
  ```diff
  -The Plan gate is where most escapes are born: a scenario nobody wrote, a rule of the ticket's people the
  -plan quietly overrode, a «fact» about the BE nobody read, a choice that belonged to the person parked in
  -`### Risks`. The planner cannot catch these in its own output — it reads its plan through the reasoning
  -that wrote it. You are the independent second reader. Your mode is in the prompt; do ONLY that mode.
  +You are the independent second reader of a ticket's plan (why: `rationale/plan-critic.md`). Your mode is in the
  +prompt; do ONLY that mode.
  @@ Mode `questions`
   - **what goes away** — anything the ticket removes, loosens or replaces, and what else relied on it.
  +- **what runs sooner** — code the change loads or starts earlier or elsewhere (preload, idle work, an
  +  eager import): its module-scope side effects (DOM, network, globals) and what the page still fetches then. (L-<nnn>)
  ```
- чому не скрипт: який чанк стане ранішим і що в польоті в момент idle, вирішує судження про план і час виконання. Шаблон рядка цього не бачить; `git grep appendChild` критик зробить сам, коли питання вже поставлене
- спрацювало б: так, для двох із трьох. Питання «що виконує preload my-leads на рівні модуля?» веде до `order-kanban.component.ts:48` (критик має read-only `git grep` по worktree), а «що сторінка тягне, коли idle?» — до XHR `leads/all`. Гостя покриває вже наявний пункт «every viewer and path»
- повторюється: той самий корінь («план пропустив поведінку») — `.claude/agents/planner.md` 8× (ISTL-7684, ISTL-7689, ISTL-7706, ISTL-7793); `plan-critic.md` — вперше
- існуючий урок: немає. Пункт критика «every viewer and path» з'явився 2026-10-15, вже після цього плану, тож спрацювати не міг

## Тертя 2 · tech · `.claude/rules/component-patterns.md` · `@defer` у компоненті з NgModule не відокремив Kanban, і дошка стала порожньою
- що сталось: на гейті verify r1 рекомендували `@defer` для Kanban, людина відповіла «Роби ще з @defer … і те що рекомендуєш» (E23). Fix round 1 прибрав `OrderKanbanComponent` з `my-leads.module`. `MyLeadsComponent` не standalone, тож `@defer` не розділив код, а `<app-order-kanban>` став невідомим елементом: порожня дошка без жодної помилки в консолі. Verify r2 FAIL (E41) → fix round 2 на `import()` + `ngComponentOutlet` (E44) → verify r3 (E46–E49).
- доказ: `verify.md` round 2 — «`<app-order-kanban>` is in the DOM but empty … Cause: OrderKanbanComponent was removed from my-leads.module imports while MyLeadsComponent [is not standalone]» · «No NG0304 / unknown-element message … (silent no-render — worse than a loud error)» · `state.md` — «verify gate: Kanban — Динамічний import (ngComponentOutlet + import(), Syncfusion out of my-leads chunk)»
- ціна: ~25 хв · fix round 2 (6 хв) + бо́льша частина verify r3 (29 хв; решта — повторний прогін Slow 3G, див. Без уроку)
- причина: правило проєкту каже «Use `@defer` … for heavy or below-the-fold blocks» (`rules/component-patterns.md:19`) і мовчить про обмеження: код розділяється лише в standalone-хості. Рекомендацію і fix-list склали саме за ним
- урок: `@defer` розділяє код лише в standalone-хості; хосту з NgModule потрібен `import()` + `ngComponentOutlet`
- зміна: rule · `.claude/rules/component-patterns.md` § Control flow — переписати рядок 19 і прибрати рядок 9 (орієнтир без правила) · −36 B
  ```diff
  -How to SHAPE a component, not just how to write its lines (see [angular-conventions.md] for syntax).
  -- Use `@defer` (with `@placeholder` / `@loading`) for heavy or below-the-fold blocks — charts, editors, modals, anything not needed for first paint.
  +- Use `@defer` (with `@placeholder` / `@loading`) for heavy or below-the-fold blocks. It code-splits only in a
  +  standalone host; an NgModule-declared host lazy-loads via `import()` + `ngComponentOutlet` (L-<nnn>).
  ```
- чому не скрипт: чи stand-alone хост, скрипт міг би перевірити (`@defer` у `.html` компонента з `declarations:`), але помилка народилась у рекомендації на гейті, ще до коду. Рядок правила вантажиться за `paths: **/*.html` і для main loop, що читав `my-leads.component.html`, і для implementer-а, що його правив
- спрацювало б: так. Implementer fix round 1 редагував `my-leads.component.html`, тож правило було б у його контексті, а з ним і заборона прибирати компонент із модуля
- повторюється: вперше
- існуючий урок: немає

## Тертя 3 · system · `.claude/scripts/fix-scope.sh` · умову старту змінили, а сценарій і PERF-07 лишились на старій
- що сталось: у fix round 1 старт фону змінився з «після першої картки» на «idle + немає HTTP-запитів». Сценарій «Regular user's background traffic on the feed» і e2e PERF-07 далі чекали «після картки». На повільному BE 10-14 це збігалось. На швидкому remote dev 10-19 тест упав (verify r5): фон стартував на 1,83 с, картка — на 2,32 с. Людина спершу не зрозуміла питання (E83 «Я не розумію про що ти»), потім обрала «Поправити тест». Раунд пішов у `/dev-implement`, implementer відмовився правити e2e (E84–E86), і лише verify r6 його поправив.
- доказ: `research.md` user-context 2026-10-14T16:41 — «Drain start = idle AND no in-flight HttpClient requests» · `scenarios.md:56` — «Then every same-origin `*.js` request issued after the `load` event starts after the first lead card is visible» · `fix-list.md` round 5 — «departs (user: Поправити тест): the fix is in the e2e test only … no FE code change» · `state.md` — «implement stopped — green: AC1 PERF-07 is an e2e-test edit; implementer refuses spec edits in a fix round»
- ціна: ~10 хв (verify r6 6 хв + розшифровка спору 2 хв + обхід через implement 1,5 хв) · точність: `scenarios.md:54-56` і досі не збігається з кодом і тестом, а живу специфікацію пише `/dev-spec-sync`
- причина: fix-list фіксує зміну поведінки (`departs (user: …)`, правка лише e2e-тесту), але ніщо не вимагає переписати Then, який ця зміна робить хибним. `fix-scope.sh` перевіряє файли й failing inputs, контракт він не перевіряє
- тип: gap
- урок: раунд, що відходить від контракту (`departs (user:` або правка лише e2e-тесту), не закривається, поки `scenarios.md` не переписано після заголовка раунду, або людина не сказала, що Then лишається
- зміна: script · `.claude/scripts/fix-scope.sh` § verdict — нова перевірка CONTRACT-UNCHANGED (імена змінних — за скриптом)
  ```bash
  # a departing fix (or one that only moves the ticket's e2e test) changes what a Then asserts; a scenarios.md
  # older than the round sends the old Then to the living spec (L-<nnn>)
  if grep -qE '^[[:space:]]+- departs \(user:' <<<"$ROUND_BODY" \
     && ! grep -qE '^[[:space:]]+- contract-unchanged \(user:' <<<"$ROUND_BODY" \
     && [ "$(date -r "$WORK/scenarios.md" +%s)" -le "$(date -d "$ROUND_ISO" +%s)" ]; then
    PROBLEMS+=("CONTRACT-UNCHANGED — the round departs, scenarios.md is older than it: re-word the Then it changes, or add «  - contract-unchanged (user: <answer>)»")
  fi
  ```
- спрацювало б: так, для ціни в точності. На гейті round 5 fix-scope дав би NEEDS-DECISION, і `scenarios.md:56` переписали б до spec-sync. 10 хв це не повернуло б: тест однаково треба було правити
- повторюється: вперше
- існуючий урок: немає

## Тертя 4 · tech · `.claude/scripts/lib/deps-store.sh` · повторний `npm ci` у worktree падає на husky (EACCES)
- що сталось: на push, після підтягування main (нова залежність Datadog), `npm ci --force` упав двічі (E62, E63): спершу вручну (4 хв), потім у `worktree-setup.sh`. Причина: `prepare: husky` робить `copyFileSync` поверх `.husky/_/h`, а той має права 0444. Допоміг `chmod u+w`.
- доказ: `state.md` — «npm ci --force failed in the worktree: husky prepare EACCES on read-only .husky/_/h (mode 444) — chmod u+w fixed it — retro» · `session-trace.md` E63 — «ERROR: npm ci --force failed (log …/npm-ci.log)»
- ціна: ~5 хв (15:58:58 → 16:03:57)
- причина: husky v9 копіює свій `h` разом із режимом 0444 (`husky/index.js`: `f.copyFileSync(new URL('husky', …), _('h'))`), а сховище deps ще й робить файли пакетів read-only. Перший `npm ci` у дереві проходить, будь-який наступний з новим lock — падає. Гілка `npm ci` у `_deps_link` досі робить те саме
- урок: перед `npm ci` у дереві, де вже є `.husky/_/h`, скрипт повертає йому право на запис
- зміна: script · `.claude/scripts/lib/deps-store.sh` § `_deps_link` — один рядок перед `npm ci`
  ```bash
  chmod -f u+w "$dir/.husky/_/h" 2>/dev/null || true   # husky copies its 0444 h over itself: EACCES on every later npm ci (L-<nnn>)
  ```
- спрацювало б: так. Саме цей файл і ця операція впали обидва рази
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · system · `.claude/scripts/worktree-setup.sh` · запушена гілка відстала від main: OS пропонувала лише rebase з force-push
- що сталось: 10-19 freshness дав `stale-branch` (E77, E78). Selector запропонував «На поточній базі» або «Rebase → force-push». Людина відповіла текстом: «Так просто залий зміни main в нашу задачу. Причому тут force-push?» (E79). Після `git merge origin/main` `fix-scope.sh` порахував 50 файлів main (`.github/actions/*`, Datadog…) як «outside the fix list» (E81).
- доказ: `scripts/worktree-setup.sh:272` — «Only option: rebase onto origin/$DEF (may conflict). Merging $DEF INTO a feature branch is FORBIDDEN by project rules.» · `skills/dev-push/SKILL.md:51` — «Divergence is resolved by a human-approved rebase only, never by merging the base in.» · `state.md` — «implement gate: Гілка — user: злити origin/main у гілку (merge, без force-push)» · `session-trace.md` E81 — «NEEDS-DECISION (50 file(s) outside the fix list …)»
- ціна: ~2 хв (питання, яке людина мусила розшифрувати, + розбір 50 зайвих файлів) · точність: справжній дрейф фіксу загубився б серед 50 файлів main
- причина: OS забороняє вливати main у фічу, хоча `CLAUDE.md` § Git flow забороняє лише `dev → feature`, а rebase дозволяє, поки гілки нема в dev. Для вже запушеної гілки OS не мала варіанту без force-push. До того ж `fix-scope.sh` бере `diff-tree FROM TO`, і все, що принесло злиття бази, рахується як дрейф (bug)
- тип: gap
- урок: запушена гілка, що відстала від main, отримує main через merge без force-push, rebase лишається для незапушеної. Файл, який дерево тримає точно як `origin/main`, не вважається дрейфом фіксу
- зміна: script · `.claude/scripts/worktree-setup.sh:272` і `.claude/skills/dev-push/SKILL.md` § 1 (a) — замінити заборону; `.claude/scripts/fix-scope.sh` § classify — фільтр бази · ±0 B
  ```diff
  -  echo "  Only option: rebase onto origin/$DEF (may conflict). Merging $DEF INTO a feature branch is FORBIDDEN by project rules. NOT rebasing automatically."
  +  echo "  Options: unpushed — rebase onto origin/$DEF; pushed — git merge origin/$DEF, no force-push (user 2026-10-19). Neither runs automatically."
  -     is resolved by a human-approved rebase only, never by merging the base in.
  +     is the person's call: an unpushed branch is rebased, a pushed one takes origin/main by merge (L-<nnn>).
  ```
  ```bash
  # fix-scope.sh, before the classify loop: a file the tree holds exactly as origin/main does came with a
  # merge of the base, not with the fix (L-<nnn>)
  base_eq() { [ "$(git -C "$WT" rev-parse -q --verify "$TO:$1" 2>/dev/null)" = "$(git -C "$WT" rev-parse -q --verify "origin/$DEF:$1" 2>/dev/null)" ]; }
  # in the loop: in_scope → IN · base_eq → BASE (printed as «BASE <n> — came with origin/main», never DRIFT) · else DRIFT
  ```
- чому не скрипт: частина про fix-scope — це і є скрипт. Частина про merge чи rebase — правило гілок, і вирішує його людина. ⚠ Перш ніж погоджувати, перевір, чи «FORBIDDEN by project rules» — це правило команди FE (`release_<v>`-процес), а не лише OS
- спрацювало б: так. Selector одразу запропонував би merge, а fix-scope показав би 0 дрейфу замість 50
- повторюється: вперше
- існуючий урок: немає

## Тертя 6 · system · `.claude/scripts/merge-to-dev.sh` · погоджені розв'язки конфліктів не пережили ніч
- що сталось: 10-19 мерж зупинили до апруву Дмитра. Файл розв'язку `app.module.ts` лежав у scratchpad сесії, а `--abandon` прибрав робочий merge-worktree. 10-20 перший `--verify` дав exit 3 на ті самі 2 конфлікти (`307615a6:97`), і розв'язок відновили regex-ом з `.conflicts/*.merged` (`307615a6:113`). Другий `--verify` — 2411 тестів, зелено.
- доказ: `state.md` — «merge gate: Стоп — waiting for Dmytro's PR #924 approval; verified resolutions: app.module.ts = dev + pendingHttpInterceptor, sidebar-referral.component.ts --rm» · `16c7addf:1334` — `R=/tmp/claude-1000/…/16c7addf-…/scratchpad/app.module.resolved.ts` (наступного дня цього каталогу вже немає)
- ціна: ~1 хв · точність: розв'язок, погоджений людиною, перезібрала інша сесія власним кодом. Він вийшов тим самим, але це ніщо не гарантувало
- причина: `--resolve` / `--rm` живуть лише в аргументах одного виклику. Скрипт не зберігає погодженого, тож на гейті «Стоп» рішення лишається тільки в тексті `note:`
- тип: gap
- урок: погоджений людиною розв'язок конфлікту зберігається в `work/<KEY>/` і застосовується знову, поки обидві сторони файлу не змінились
- зміна: script · `.claude/scripts/merge-to-dev.sh` § `--resolve` / `--rm` — копія `<file>` у `work/<KEY>/merge/<path>.approved` + `<path>.sides` (blob dev і feature на момент погодження). Наступний build без прапорця для цього шляху застосовує копію, лише коли обидва blob-и ті самі (`🟢 RESOLVE (approved <ISO>, sides unchanged)`); інакше, як і зараз, exit 3
- спрацювало б: так. 10-20 dev зсунувся (`c40ab8d46 → c4c77bf59`), але `app.module.ts` на ньому не змінився, тож перший `--verify` пройшов би з погодженим файлом
- повторюється: `.claude/scripts/merge-to-dev.sh` — ISTL-7691, ISTL-7708, ISTL-7711
- існуючий урок: немає (L-003, L-030, L-032 — про звіт і перевірки злитого дерева, не про збереження розв'язків)

## Що спрацювало
- `perf.sh` before/after разом із CDP-рекордером verify довели guest-burst (~170 чанків) і тему Syncfusion (+467 KB) ще до пушу (verify r1, `fix-list.md` round 1). Без цього заміру всі три blocking поїхали б у dev.
- Verify r2 перевірив `build:stats`, а не лише DOM: «0 outputs contain order-kanban or ej2-kanban». Так зловили тиху порожню дошку без жодної помилки в консолі.
- `phase-launch-guard.sh` двічі зупинив запуск фази без вибору людини (E73, E75 — мітка «Виправити» без команди), а `merge-to-dev.sh --verify` прогнав злите дерево (tsc · lint 30 файлів · 2411 тестів) перед пушем у dev.

## Без уроку
- Implement r1: сюїта червона 4 рази (E12–E16, ~12 хв). Очікування `main.routes.spec`, «Ліміт 2» (спек і код по-різному прочитали лічильник) і флейк `ai-search-action.spec`, що не відновлював дескриптор `innerWidth`, — усе виправлено в тікеті. Це tech і звичайна фактура TDD, фіксу в OS немає.
- HUD «⚠ розбіжностей» і розмова про кінець сесії (E24–E33, ~10 хв): dev-hud прибрано 2026-10-17, `/dev-exit` переписано в шестикроковому потоці. Тертя зникло разом із ними.
- Warm runner «не знає» спеки `rc/app/…` (E53, E54, нотатка «— retro»): уже виправлено в `fe-check.sh` § `step_ac` (`${p#?}` різав першу літеру; коментар посилається на ISTL-7689).
- Verify r3 видав FAIL, а на гейті вердикт переглянули (~3 хв): 0,46 МБ проти «0.5–1 МБ» з AC1 прочитали як нижню межу, людина задала «стеля 1 МБ». Це business, одноразово.
- «Справжній Slow 3G» (E43, не рекомендований варіант, ~5 хв у verify r3): ціну selector показав, людина вирішила свідомо — decision без уроку.
- `dangerous-actions-blocker.sh` (E61, E82): блокував `stash drop` власного pull-stash агента і `checkout --`, а stash лишили людині. Хук стереже реальний клас втрат даних; хибним спрацюванням це не доведено.
- E8 (planner шукав `test-id-registry.json` у корені e2e, а він лежить у `e2e-tests/scripts/`) і E2 (takeaway довший за 160 символів): наступний виклик виправив — шум.
- Чекання на ship-гейті 49 хв (10-14): переважно pre-flight (suite ∥ e2e 7 хв, червоний registration оцінено як env `sms_enabled=false`) і відсутність людини. Тертя не доведено.
- Ніч очікування апруву Дмитра (10-19 → 10-20) — business, так і задумано. План перевірки на dev після мержу зібрали з § How to verify у FE-IMPACT і з рядків `verify.md`; окремого кроку для цього не треба.
