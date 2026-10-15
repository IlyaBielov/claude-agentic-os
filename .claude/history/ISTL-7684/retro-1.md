---
key: ISTL-7684
retro: 1
kind: session
round: live
date: 2026-10-14T10:57:45+03:00
sessions: 1
lost: 20
---
# ISTL-7684 · ретро сесії 1 — один прохід без повернень, але нічне вікно публікації в США з'їло ~11 хв, а гейт verify не побачив змінений Page Object

## Як пройшло
- шлях: research → workspace → plan → specs → implement → verify → review → push → impact → merge → retro. Кожна фаза пройшла один раз, раундів виправлень 0. Гейт плану показали один раз: 11 знахідок lint і ac-status виправили до нього. Specs: один `SendMessage` автору спеки category через NG0201. Verify: два заходи агента. Merge: `--resolve`, потім фікс червоного змерженого дерева в merge-коміті.
- час: робота ~0:56 за `phase-times.sh`, з них ~8 хв прогону e2e `ticket` перед гейтом коміту · чекання на людину ~0:13 на 15 селекторах за трасою · втрачено на тертя ~20 хв
- точність: тест UI-LEADFEED-FILTER-03 відкладено, він лишився боргом. UI-LEADFEED-FLOW-03/04/05 записано в `e2e-known-red.txt`. Через це правка `LeadsFeedPage` не перевірена на їхніх 7 тестах, а саме вони користуються цим Page Object. Гейт verify сказав «змінених тестів немає», хоча існуючий `pages/lead-feed/leads-feed.page.ts` змінили. Вперше його користувачів прогнали на `/dev-push`, уже після рев'ю. Траса сесії показала 1 подію з приблизно 7, тож це ретро зібране з транскрипту вручну.

## Тертя 1 · tech · `.claude/scripts/e2e.sh` · у вікно 02–11 UTC жоден штат США не публікує ліди: FILTER-03 не зміг стати зеленим, а 7 тестів checkout на push упали на підготовці даних
- що сталось: на Verify агент написав UI-LEADFEED-FILTER-03. Його `seedPublishedLead` отримав 400. Агент читав BE, робив пробу `PATCH` і двічі запускав тест. Тест відклали на гейті. На `/dev-push` прогін `ticket` (14 тестів, 8,4 хв) містив `checkout-payment-error.spec.ts`. Цей спек сідить лід тим самим хелпером, і всі 7 його тестів упали з тією ж причиною, кожен за ~57 с. Тоді `e2e-known-red.txt` і друге спірне питання. Подія E9, фаза push.
- доказ: `verify.md` — «authoring stopped: UI-LEADFEED-FILTER-03 - not proven green: seeding via seedPublishedLead fails 400 "Publish window is closed in the lead state" (local admin carries lead_hub_manager, run at 10:09 Kyiv = night in Wyoming)» · `707528ac:707` — «e2e rc=1 … 7 failed · 7 passed (8.4m)» · `ship-e2e.log` — «✘ 3 … checkout-payment-error.spec.ts … (53.7s)» … «✘ 9 … (57.3s)» · `e2e-known-red.txt` — «UI-LEADFEED-FLOW-03 — env: lead seeding 400 Publish window is closed…»
- ціна: ~11 хв. Verify 07:09:09→07:12:57 UTC: розбір BE, проба, повторний запуск, ~3 хв. Push: 7 × ~57 с = ~6,7 хв прогону, плюс ~1 хв діагностики 07:32:45→07:33:51. Точність: 1 відкладений тест і 3 id у known-red на файлі, який ця задача зачепила.
- причина: BE ISTL-7658 (`controllers/leads.js:4330`) не дає адміну з `lead_hub_manager` верифікувати лід поза 07–19 за часом його штату (`utils/stateTimeUtils.js:57-71`). Адмін, яким сідить набір на stl-dev, має цю роль. Кожен запуск у київський ранок попадає в 02–11 UTC, коли закриті всі континентальні штати. Це детерміновано, але `e2e.sh` про це не знає: він запускає приречені спеки, і причину кожен раз відкривають наново.
- урок: відомий часовий гейт бекенду перевіряє сам скрипт до прогону, а не прогін. Спеки, що сідять опублікований лід, коли жоден штат не відкритий, пропускаються поіменно, з часом, коли вікно відкриється.
- зміна: script · `.claude/scripts/e2e.sh` § `cmd_run` — новий блок між фільтром UI і перевіркою `nothing to run`
  ```bash
  # Publish-window gate (BE ISTL-7658, controllers/leads.js:4330): an admin carrying `lead_hub_manager` —
  # the suite's seeding admin on stl-dev — cannot verify a lead outside 07–19 in the lead's state
  # (`lead_publish_start_hour` / `_end_hour` defaults, utils/stateTimeUtils.js:57-71). When no continental
  # state is open, every spec that seeds a published lead fails its setup with 400 «Publish window is closed
  # in the lead state» (ISTL-7684: 7 checkout tests × ~57 s at /dev-push, the cause rediscovered at verify).
  # Computed scopes skip those files by name; an explicit file run only warns. E2E_IGNORE_PUBLISH_WINDOW=1 runs them.
  if [[ "$scope" != "files" && ${#files[@]} -gt 0 && "${E2E_IGNORE_PUBLISH_WINDOW:-0}" != "1" ]]; then
    local open=0 z h
    for z in America/New_York America/Chicago America/Denver America/Los_Angeles; do
      h=$((10#$(TZ=$z date +%H))); (( h >= 7 && h < 19 )) && open=1
    done
    if (( open == 0 )); then
      local keep=() closed=()
      for f in "${files[@]}"; do
        if grep -q 'seedPublishedLead' "$wt/$f" 2>/dev/null; then closed+=("$f"); else keep+=("$f"); fi
      done
      if [[ ${#closed[@]} -gt 0 ]]; then
        warn "▲ ENV-SKIP — no US state's publish window is open (opens 07:00 New York = $(TZ=Europe/Kyiv date -d "$(TZ=America/New_York date -d 'today 07:00' -Iseconds)" +%H:%M) Kyiv); these seed a published lead:"
        printf '  · %s\n' "${closed[@]}" >&2
        files=("${keep[@]}")
      fi
    fi
  fi
  ```
- спрацювало б: так. О 07:24 UTC у Нью-Йорку було 03:24, у Денвері 01:24, тож `checkout-payment-error.spec.ts` (`seedPublishedLead` у `:225`) випав би з прогону `ticket` до старту: −6,7 хв і −1 хв діагностики. На Verify причина була б у виводі прогону `own`, і агент не шукав би її в BE. Решту ~3 хв і відкладений тест це не повертає.
- повторюється: вперше
- існуючий урок: немає. `rules/e2e-repo.md` § Data знає лише про відсутній `autotest+admin_lead_hub_manager@`.

## Тертя 2 · system · `.claude/agents/planner.md` · контракт планера не пройшов перевірок гейту: 11 знахідок, правка пішла через текст, бо в планера немає Edit і Bash
- що сталось: планер пронумерував AC4/AC5 для пунктів 5 і 6 коментаря BE. Через це ac-status видав 8 `unknown-ac` і 2 `bad-headline`. Спільний `filters-more.component.spec.ts` не оголосили в 3 capability, які його цитують, тож `scenarios-lint.sh` видав 3 `UNDECLARED?`. Основний цикл попросив планера «Edit it directly … re-run both checks». Планер відповів текстом замін, і основний цикл застосував їх через python. Ще 1 `no-test` виправив вручну.
- доказ: `707528ac:239` — «🟠 unknown-ac: сценарій «Create form lists sources without the removed endpoint» посилається на AC4, якого в тікеті нема … FINDINGS=10» та «UNDECLARED? `filters-more.component.spec.ts` is cited by the living spec of 'automatch-list-filters'» · `707528ac:255` — «Could not edit or re-run the checks myself (planner has no Edit/Bash tool) — apply the three replacements below» · `707528ac:269` — «🟠 no-test: під-AC «A saved category names its slug» без тесту (verify·manual)»
- ціна: ~2 хв · 06:37:38 → 06:39:39 UTC: повторний захід планера, застосування замін, ще один прохід обох перевірок
- причина: `planner.md` дозволяє нумерувати критерії самому лише тоді, коли в тікеті їх немає: «A ticket without numbered criteria: the same line, numbered by you». Що робити зі скоупом поза AC тікета, там не сказано. Правило UNDECLARED живе тільки в lint (L-001), у `planner.md` немає жодного слова про `Also touches`. Планер не може запустити жодну з перевірок, тож дізнається про них лише з другого заходу. До того ж `skills/dev-plan/SKILL.md` велить «send the planner back to fix `scenarios.md`», а редагувати він не вміє.
- урок: кожне правило, яке гейт плану перевіряє скриптом, стоїть і в інструкції планера. Скоуп поза пронумерованими AC йде під наявний критерій. Спек, який цитує жива спека іншої capability, отримує її блок або `Also touches`.
- зміна: agent · `.claude/agents/planner.md` § Spec map — після абзацу «The AC cell says where the scenario comes from …»
  ```
  A ticket that numbers its criteria keeps its numbers: never add `AC<n+1>` for scope the ticket does not
  list (a BE comment item, a research-gate decision) — such a row hangs under the criterion it serves as
  `AC<n> · own — <why>` or `AC<n> · user — <where decided>`, never with the `★` (`ac-status.sh` flags
  `unknown-ac` / `bad-headline`). A spec-map spec file that another capability's living spec cites
  (`Grep` its file name in `.claude/specs/*/spec.md`) gets that capability's block, or a line
  `Also touches: <capability> — <why none of its requirements changes>` in yours (`scenarios-lint.sh`
  § 6 flags `UNDECLARED?`). The gate runs both checks on your output; you cannot, so apply them here.
  ```
- спрацювало б: так. Обидва рядки прямо описують 10 з 11 знахідок цього запуску. Планер має `Grep`, тож перелік цитувань він знайшов би сам, як і знайшов на другому заході: «lead-hub / automatch / issues have NO Source section». Без другого заходу.
- повторюється: `.claude/agents/planner.md` — ISTL-7793, інша причина. Той самий клас UNDECLARED уже був у ISTL-7691, тоді в `.claude/scripts/scenarios-lint.sh`.
- існуючий урок: L-001. Він спрацював як задумано: lint зловив це на Plan, а не на рев'ю. Але він живе лише в скрипті, а планер про правило не знає, тож щоразу платимо другим заходом.

## Тертя 3 · system · `.claude/skills/dev-e2e/SKILL.md` · другий захід змінив існуючий `LeadsFeedPage`, а його користувачів на Verify не прогнали, і гейт сказав «змінених тестів немає»
- що сталось: прогони `own` ∥ `affected` стартують поруч із першим заходом, ще до авторства, тож обидва дали «nothing to run». Другий захід додав `openAllFilters` / `applySourceFilter` в існуючий `pages/lead-feed/leads-feed.page.ts`. Після цього крок skill «After leg 2 returns» запускає лише `lint`, `status` і `ac-status`. 9 тестів-користувачів цього Page Object (`checkout-payment-error`, `lead-feed-smoke`) вперше пішли на `/dev-push`. Там 7 упали, і їх розбирали вже на гейті коміту.
- доказ: `707528ac:563` — «`LeadsFeedPage` gained `openAllFilters` and `applySourceFilter` … **e2e suite:** own none (rc=0), affected 0 tests (rc=0), no changed or STALE existing tests» · `707528ac:587` — «🟢 цей раунд — 10 з 10 сценаріїв вручну; affected 0 тестів, змінених тестів немає» · `e2e.sh affected ISTL-7684` — «SPEC tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts ← imports pages/lead-feed/leads-feed.page.ts, changed in this ticket's e2e branch»
- ціна: ~1 хв · друге спірне питання про той самий env на гейті коміту. Основна ціна в точності: гейт verify затвердили на неправдивому «змінених тестів немає», а перевірка REGRESSION проти STALE для правки POM з Verify, де її судить людина, переїхала на push, після рев'ю.
- причина: `rules/phase-report.md` § 4 вимагає, щоб гейт verify питав про «each EXISTING e2e test or Page Object the round changed». Але єдині прогони раунду йдуть до авторства, а після другого заходу skill нічого не перезапускає. Агент рахує доданий метод як «не зміну» і так і пише, а основний цикл переносить його слова в гейт.
- урок: коли авторство змінило існуючий файл e2e-репо, `own` проганяють ще раз до гейту. Тоді прогін включає користувачів зміненого файлу, і гейт називає цей файл разом із підсумком по його користувачах.
- зміна: skill · `.claude/skills/dev-e2e/SKILL.md` § 4 — новий пункт одразу після «**After leg 2 returns**, in ONE parallel call …»
  ```
  - **An edited existing file re-runs its users.** When leg 2 changed a tracked file of the e2e repo
    (`git -C e2e-tests/.worktrees/<KEY> diff --name-only origin/main -- pages utils` is non-empty — a Page
    Object, a helper), run `bash .claude/scripts/e2e.sh run own --key <KEY> "${KR[@]}"` once more before the
    gate: `own` now includes every spec importing the edited file (`e2e.sh affected <KEY>` says why). Its
    reds are diagnosed in the leg-2 terms (REGRESSION · STALE · env) and asked at this gate; the launch
    question names the edited files and their users' tally (`змінено leads-feed.page.ts — 9 тестів: 2
    зелені, 7 env`), never «змінених тестів немає». Nothing edited → the run prints `CACHED`/nothing to run.
  ```
- спрацювало б: так. `git diff --name-only origin/main -- pages utils` у e2e worktree показав би `pages/lead-feed/leads-feed.page.ts`. Повторний `own` включив би `checkout-payment-error`: з уроком тертя 1 як `ENV-SKIP`, без нього як 7 червоних. В обох випадках це було б на гейті verify, поруч із рішенням про FILTER-03, і одним питанням, а не двома.
- повторюється: вперше
- існуючий урок: немає

## Тертя 4 · system · `.claude/agents/planner.md` · grep у рядку `check` ловив рядки, які сам план залишає: 3 хибні збіги на гейті Implement
- що сталось: рядок «Removed endpoint has no caller left» перевіряв `grep -rn "settings/sources\|getSources(\|LeadSources\.sources"` і очікував 0 збігів. План зберігає приватний `getSources()` у `category.component.ts` (змінюється лише тіло) і `LeadSources.sourcesNew`, бо він поза скоупом. Ці рядки дали 3 збіги. Основний цикл звузив шаблон спірним питанням на гейті й правкою контракту.
- доказ: `plan.md` — «`category.component.ts` — `getSources()` body → `this.sources = …`» і «Out of scope: `LeadSources.sourcesNew` …» · `707528ac:491` — «- grep -rn "settings/sources\|getSources(\|LeadSources\.sources" / + grep -rnE "settings/sources|settingsService\.getSources\(|LeadSources\.sources\b" … Зараз: 3 хибні збіги» · `state.md` — «note: implement gate: Check — check-row grep narrowed (settingsService.getSources\(, LeadSources.sources\b); 0 hits»
- ціна: ~1 хв · розбір збігів і ще одне спірне питання з трьох на гейті (07:00:11→07:01:12 на всі три). Без цього був би ризик хибного FAIL на Verify.
- причина: планер пише шаблон `check` з голови і не проганяє його своїм `Grep` проти дерева. Інакше видно, які збіги видалять кроки плану, а які лишаться.
- урок: рядок `check`, який чекає 0 збігів, перевіряють на плані. Кожен поточний збіг має бути рядком, який видаляє якийсь крок. Збіг, що лишається, означає, що шаблон заширокий.
- зміна: agent · `.claude/agents/planner.md` § Spec map — після абзацу про **check** («a deterministic command and its expected output …»)
  ```
  A `check` that expects zero hits (a removed call, a deleted constant): `Grep` its exact pattern in the
  worktree now — every hit must be a line one of your `### Steps` deletes. A hit the plan keeps (a private
  method of the same name, a sibling such as `sourcesNew`, a comment) means the pattern is too wide: narrow
  it (`settingsService\.getSources\(`, `\b`) before the gate, or the implement gate finds false hits.
  ```
- спрацювало б: так. Обидва збережені рядки планер сам назвав у `plan.md` (крок 3 і Out of scope), тож `Grep` на `origin/main` показав би їх ще до гейту.
- повторюється: `.claude/agents/planner.md` — ISTL-7793, інша причина
- існуючий урок: немає

## Тертя 5 · system · `.claude/scripts/e2e-affected.py` · шлях зі пробілом (`LeadFeed page/`) розпадається на два: новий спек ішов у «not run locally» як не-UI
- що сталось: у `own` і `ticket` новий `tests/ISTL/UI/LeadFeed page/lead-feed-source-filter.spec.ts` з'явився як `page/lead-feed-source-filter.spec.ts`. Цей фрагмент не містить `/UI/`, тож `e2e.sh` відніс його до не-UI спеків, які «не запускаються локально». Справжній шлях потрапив у прогін лише з другої причини: спек імпортує змінений `lead-sources.helper.ts`.
- доказ: `ship-e2e.log` — «▲ not run locally — non-UI specs write shared stl-dev state; their stage CI runs them: · page/lead-feed-source-filter.spec.ts» · `e2e.sh affected ISTL-7684` — «SPEC page/lead-feed-source-filter.spec.ts ← added/changed in this ticket's e2e branch» · `e2e-affected.py:56-57` — «git(tree, "diff", "--name-only", base).split()»
- ціна: 0 хв цього разу. Ризик точності: новий або змінений спек у будь-якій теці з пробілом (`LeadFeed page/` містить усі тести LeadFeed) без другої причини мовчки випадає з `own`. Тоді Verify і push вважають його непрогнаним, але виглядає це як «не-UI».
- причина: `changed_files` ділить вивід git за будь-яким пробілом, а не за рядком.
- урок: шляхи з git читаються з `-z` і діляться за NUL, ніколи не за пробілом.
- зміна: script · `.claude/scripts/e2e-affected.py` § `changed_files`
  ```diff
  -    names = set(git(tree, "diff", "--name-only", base).split())
  -    names |= set(git(tree, "ls-files", "--others", "--exclude-standard").split())
  +    names = {n for n in git(tree, "diff", "--name-only", "-z", base).split("\0") if n}
  +    names |= {n for n in git(tree, "ls-files", "-z", "--others", "--exclude-standard").split("\0") if n}
  ```
- спрацювало б: так. `own` і `ticket` отримали б один правильний шлях `tests/ISTL/UI/LeadFeed page/lead-feed-source-filter.spec.ts` з причиною «added/changed», і хибний рядок «not run locally» зник би.
- повторюється: вперше
- існуючий урок: немає

## Тертя 6 · system · `.claude/scripts/session-trace.py` · траса побачила 1 подію з ~7 і 0 вказівок користувача, хоча він писав посеред фази
- що сталось: `session-trace.md` показує «вказівок користувача 0» і «Разом: fail 1». Повідомлення «Відкривати ПР для тестів в цій задачі також не потрібно» прийшло в черзі посеред ходу, і траса його пропустила. Пропущені також `FINDINGS=10` (Plan), `🟠 NEEDS-DECISION` з `rc=3` і `rc=4` від `merge-to-dev.sh`, `e2e rc=1 … 7 failed` фонового прогону на push, `Doc freshness check failed` з `rc=1` від хука e2e-репо та обидва повторні заходи агентів через `SendMessage`.
- доказ: `session-trace.md` — «вказівок користувача 0 · селекторів 15 · збоїв 1» · транскрипт `707528ac:519` — `"attachment":{"type":"queued_command","prompt":"Відкривати ПР для тестів в цій задачі також не потрібно",…"origin":{"kind":"human"}}` · `707528ac:855` — «🟠 NEEDS-DECISION: 1 non-mechanical conflict(s) … rc=3» · `session-trace.py:17` — `^\s*(REFUSED|NEEDS-DECISION|…)` не пропускає крапку-емодзі попереду
- ціна: 0 хв у самій задачі. Точність ретро: вхід агента ретро не містив 6 з 7 тертів, і основному циклу довелося перелічувати їх з пам'яті. `history.sh stats` недорахує ці тертя для всіх наступних тікетів.
- причина: цикл пропускає все, що не `user` чи `assistant`, тому повідомлення людини з черги (`type: attachment`, `queued_command`) не рахується. `VERDICT` прив'язаний до початку рядка, а скрипти ставлять крапку перед `NEEDS-DECISION`. `FINDINGS=n`, `rc=n` і «n failed» він не знає зовсім.
- урок: траса рахує кожен рядок людини, хоч би як він прийшов, і кожен вердикт скрипта в тій формі, у якій скрипти його друкують.
- зміна: script · `.claude/scripts/session-trace.py` — `VERDICT` (рядок 17) і цикл розбору, одразу після блоку `compact_boundary`
  ```diff
  -VERDICT = re.compile(r"^\s*(REFUSED|NEEDS-DECISION|ERROR|FAILED|TIMEOUT|STALE)\b[:( ]|RESULT: (FAIL|TIMEOUT)")
  +VERDICT = re.compile(r"^\s*(?:[🔴🟠]\s*)?(REFUSED|NEEDS-DECISION|ERROR|FAILED|TIMEOUT|STALE)\b[:( ]|RESULT: (FAIL|TIMEOUT)"
  +                     r"|^\s*FINDINGS=[1-9]|^\s*\d+ failed\s*$|^\s*(?:[\w-]+ )?rc=[1-9]\d*\s*$")
  @@ in scan_result — the refused/fail split
  -            kind = "refused" if hits[-1].lstrip().startswith(("REFUSED", "NEEDS-DECISION")) else "fail"
  +            kind = "refused" if re.sub(r"^[^\w]+", "", hits[-1]).startswith(("REFUSED", "NEEDS-DECISION")) else "fail"
  @@ after the compact_boundary block
  +                if d.get("type") == "attachment" and mine:
  +                    a = d.get("attachment") or {}
  +                    if a.get("type") == "queued_command" and (a.get("origin") or {}).get("kind") == "human":
  +                        steer += 1   # typed while a turn ran (ISTL-7684: «Відкривати ПР для тестів … не потрібно»)
  +                        self.ev(t, f"{sid}:{ln}", phase, "steer", (a.get("prompt") or "").strip())
  +                    continue
  @@ in the assistant tool_use loop, next to the Agent/Task/Workflow count
  +                            if b.get("name") == "SendMessage":
  +                                self.ev(t, f"{sid}:{ln}", phase, "loop", f"агента повернуто: {one(inp.get('summary') or '', 90)}")
  ```
- спрацювало б: так. Повторний `session-trace.sh ISTL-7684` дав би `steer` на `:519`, `fail` на `:239` (`FINDINGS=10`), `:707` (`e2e rc=1`), `:740` (`e2e rc=1`), `refused` на `:855` і `loop` на `:243` і `:379`. Це ті самі тертя, які довелося збирати вручну.
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- L-001 (`scenarios-lint.sh` § 6, UNDECLARED через provenance) зловив спільний `filters-more.component.spec.ts` ще до гейту плану. У ISTL-7691 той самий клас знайшли лише на рев'ю: `707528ac:239`.
- `merge-to-dev.sh --verify` прогнав змерджене дерево до push і зловив 3 червоні тести Location block (`withSquareParam` з dev без `getLeadSourceLabels`). L-003 одразу підказав сторону: «↳ 1 own commit(s) touch it», `707528ac:855`, `:893`.
- Спільний червоний прогін на Specs побачив помилку налаштування NG0201 у `category.component.spec.ts` і повернув файл його автору. Гейт отримав «жодної помилки налаштування» і не прийняв спеку, яка нічого не доводить: `707528ac:376`, `:401`.

## Без уроку
- tech · `window-width.store.spec.ts` упав у холодному `suite` («Cannot assign to read only property 'innerWidth'»), бо залежить від порядку файлів, а на повторі був зелений. ~2 хв (06:57:10→06:58:48). Це наявний тест кодової бази, і чинити його поза скоупом задачі. Авто-повтор у `fe-check.sh` ховав би справжні червоні тести.
- tech · дрейф при мержі: dev у тому ж спеку додав новий фейк `withSquareParam`, а наш компонент тепер читає `getLeadSourceLabels`. ~3 хв (07:43:57→07:46:33): ще один прогін змердженого дерева і спірне питання. Дрейф видно лише після розв'язання конфлікту. Пробний мерж на `/dev-push` його не бачить, бо дерево конфліктне. Дешевшої перевірки, ніж `--verify`, немає.
- шум · хук свіжості документації в e2e-репо відхилив перший коміт: `ci-and-gates.md` не оновили під нові домени в `test-id-registry.json`. Хук мав рацію, виправлення зайняло 14 с (07:35:50→07:36:04).
- шум · NG0201 на Specs: один `SendMessage`, ~1 хв, людина не брала участі. Так і задумано в `skills/dev-specs/SKILL.md`: «Combined red run … their FIRST run».
- Вказівка «PR для тестів не потрібно» прийшла заздалегідь і була виконана на `/dev-merge` («not opened»). Тертям це не було. Одне таке повідомлення ще не доводить, що варто змінити типову відповідь гейту «PR тестів».
