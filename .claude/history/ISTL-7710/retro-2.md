---
key: ISTL-7710
retro: 2
kind: session
round: live
date: 2026-10-28T13:49:06+02:00
sessions: 1
lost: 65
---
# ISTL-7710 · ретро сесії 2 — QA повернула 6 пунктів, наш дефект один (touchstart). Фікс пройшов за один прохід, але два скрипти тихо дали хибне «зелено»

## Як пройшло
- шлях: research → plan (S-lane) → implement → review → push → merge → close. Петель назад немає: один раунд на кожну фазу.
- час: робота ~1:00 (`phase-times.sh`) · чекання на людину ~0:16 · втрачено на тертя ~65 хв. З них ~48 хв — це весь раунд, якого не було б, якби r1 не пропустив touchstart.
- точність: у PR нічого хибного не пішло. Дві хибні «зелені» відповіді зловили пізніше в тому ж раунді. Перша: warm runner дав PASS на новий RED-спек; spec-author не повірив і перезапустив з `FE_CHECK_NO_CACHE=1`. Друга: перезапуск власних e2e після правок автора виявився порожнім; `ship-preflight` не пропустив PERF-11 без свіжого прогону. Брехня з r1 у FE-IMPACT (підтвердження drag у Kanban) дійшла до QA і стала її фейлом R6.

## Тертя 1 · system · `.claude/agents/planner.md` · план r1 мовчки викинув touchstart, названий в описі тікета, і QA повернула тікет
- що сталось: QA (R1) знайшла, що дотик до пункту меню не запускає preload. Через це існує весь цей раунд (E1–E18). У r1 жоден сценарій і жоден рядок verify не стосувалися дотику: план описав директиву лише з `pointerenter` і `focus`.
- доказ: `ticket.md:71` — «on pointerenter / touchstart (passive) / focus call preloadRoute» · `r1/plan.md:27` — «host: { '(pointerenter)': 'onIntent()', '(focus)': 'onIntent()' }» (слова touchstart у `r1/plan.md` немає взагалі, ні в Decisions, ні в Risks) · `returns.md` R1 — «touchstart на лінках меню не запускає preload (директива слухає лише pointerenter/focus)»
- ціна: ~48 хв · active-час раунду за фазами з `session-trace.md` (research 3 + plan 10 + implement 10 + review 17 + push 4 + merge 4), без часу QA і без 16 хв чекання
- причина: план r1 писали 10-14, а незалежний критик з'явився 10-15. Нікому було спитати про кожну конкретну річ, яку тікет каже про поведінку системи. Через це планер звузив перелік подій, і ніхто цього не побачив.
- тип: gap
- урок: немає — сьогоднішній `plan-critic` у режимі `questions` уже питає про «every concrete rule someone on the ticket wrote about … what the system does» (`agents/plan-critic.md:31`). Подію з технічного кроку опису він сформулював би як питання. Плану r1 цей захист не міг допомогти, бо з'явився пізніше. Це не провал уроку, тож нового не пропоную.
- спрацювало б: ні → урок не пропоную
- повторюється: `.claude/agents/planner.md` — ISTL-7689, ISTL-7706, ISTL-7708, ISTL-7793
- існуючий урок: немає

## Тертя 2 · system · `.claude/skills/dev-push/impact.md` · FE-IMPACT r1 пообіцяв QA підтвердження drag у Kanban, якого ніколи не було
- що сталось: крок 6 «How to verify» у r1 велів QA «drag to another column (cancel)». Отже, мав би бути діалог із кнопкою скасування. Drag у дошці завжди змінював статус одразу, тож QA записала фейл R6. Цього раунду research розібрався з ним за джерелами, FE-IMPACT виправили, а для Anna довелося пояснювати окремо (E3, E13).
- доказ: `r1/ISTL-7710-FE-IMPACT.md:64` — «Open a card, archive (cancel), drag to another column (cancel) — all behave as before» · `r1/verify.md` — рядки Kanban перевіряли лише чанк і тему (`:63-68`), drag не водив жоден рядок · `state.md` — «Kanban drag без підтвердження — поведінка до тікета» · `ISTL-7710-FE-IMPACT.md:7` — «How-to-verify step 6 corrected: drag on the board behaves as before, without a new confirmation»
- ціна: ~4 хв · пункт R6 у research, переписаний крок 6 і пункт у відповіді Anna. Головна ціна — точність: хибне твердження дійшло до QA через Jira, і QA витратила час на фейл
- причина: автор FE-IMPACT описав очікуваний результат для поведінки, яку тікет не змінював. Він домислив його з пам'яті про кнопки поруч («archive (cancel)»), а не взяв зі спостереження. Правило «facts only» є, але не каже, звідки береться факт у «How to verify», тож не спрацювало саме там, де QA читає найуважніше.
- тип: adherence — `.claude/skills/dev-push/impact.md:24` («facts only — never a reworded AC, never «PM decision»»)
- урок: очікуваний результат у «How to verify» — лише той, що бачив рядок verify або що дає diff. Поведінку, яку тікет не чіпав, пишемо «as before» без деталей.
- зміна: consolidate · `.claude/skills/dev-push/impact.md` § 2 — рядок «facts only» загострюється там, де він уже стоїть. Історія і пояснення з шапки та кроку 1 переїжджають у `.claude/rationale/impact.md` під `## L-<nnn>` · −217 B / +141 B = −76 B
  ```diff
  -# FE-Impact — `/dev-push` step 8 (formerly its own step)
  +# FE-Impact — `/dev-push` step 8
  @@
  -The ticket's report for the team (QA · BE · PM), attached to Jira right after the PR opens — BE needs
  -its asks as soon as the PR exists, not after a merge that may wait a day. A LIVING document: a later
  +The ticket's report for the team (QA · BE · PM), attached to Jira right after the PR opens. A LIVING document: a later
  @@
  -   doc. An edited doc is kept (`SKIPPED (edited; --force to regenerate)`) and this run's render lands in
  +   doc. An edited doc is kept and this run's render lands in
  @@
  -     backend (`mcp__webstorm__search_symbol` / `analyze_calls`, `projectPath:
  -     /home/ilya/WebstormProjects/ispeedtolead`; WebStorm closed → grep `istl-monorepo/`);
  -   - facts only — never a reworded AC, never «PM decision».
  +     backend (`mcp__webstorm__search_symbol` / `analyze_calls`; WebStorm closed → grep `istl-monorepo/`);
  +   - facts only: each expected result in `## How to verify` is one a verify row saw or the diff makes; untouched behavior is «as before», no detail (L-<nnn>); never a reworded AC, never «PM decision».
  ```
  У rationale переїжджає речення «BE needs its asks as soon as the PR exists, not after a merge that may wait a day» і історія R6. `projectPath` уже стоїть у `CLAUDE.md` § What binds. Літерал `SKIPPED (…)` друкує сам `dev-impact.sh`.
- чому не скрипт: скрипт не відрізнить «спостережено» від «домислено» у прозі кроку. Зіставити крок 6 з рядками verify може лише той, хто читає обидва.
- спрацювало б: так — автор r1 мав би або знайти рядок verify про drag (його не було), або написати «as before» без «(cancel)». Тоді обіцянки підтвердження, через яку QA записала R6, не було б.
- повторюється: вперше
- існуючий урок: немає

## Тертя 3 · system · `.claude/scripts/lib/fe-warm.py` · warm runner показав PASS на новий RED-спек: правку посеред першої повної збірки watcher не побачив
- що сталось: spec-author дописав 3 RED-тести о 12:44:14. Перша `fe-check test` о 12:46:08 повернула «5 passed (5)», а у файлі вже було 8 тестів. Цей PASS ліг в `ac-runs.md` і в кеш fe-check на тому ж дереві `45b72729`. Тому наступні `test` і навіть `cold test` віддавали «cached». Правду дав лише `FE_CHECK_NO_CACHE=1`: 3 assertion failures. Після цього red-proof назвав AC3 `UNPROVEN`, і питання довелося розбирати в рев'ю.
- доказ: spec-author `a9804f99` 10:46:08 — «🟢 test — Test Files 1 passed (1) · Tests 5 passed (5) · warm runner» · `warm.prev.log` — «12:43:52 ❯ Building...», «12:45:13 fe-warm: merged 152 file(s) (full)», потім праймований цикл «Incremental build results received.Added: 0, Modified: 0, Removed: 0. No test specifications to rerun.» · mtime спеку 12:44:14.6 (усередині першої збірки 12:43:52–12:44:53) · `ac-runs.md` — «AC3 unit: PASS 12:46:17 · tree 45b72729…», потім «AC3 unit: FAIL 12:47:58 · tree 45b72729…» · `fe-warm.py:281` — `ready = kind in ('merged', 'norerun') and began > latest`
- ціна: ~3 хв · spec-author 10:46:08→10:47:58 і один пункт `Settled` у рев'ю. Точність: якби агент повірив цифрі, у ledger лишився б PASS до RED, а AC3 — без доведення RED
- причина: watcher Angular починає стежити лише після першої повної збірки. Тому правка, зроблена під час неї, для нього не існує. Перевірка L-075 тут не допомогла: праймований цикл почався після правки, тож вона сприйняла «нічого перезапускати» як «правку вже враховано». Стара відповідь зі стану видавалася за свіжу. Другий шар: кеш fe-check зберіг цей PASS під деревом, тому `cold` теж відповів із кешу.
- тип: bug
- урок: результат warm runner'а — не вердикт, якщо будь-який файл змінився під час його першої повної збірки. Тоді runner перезапускається (rc 6).
- зміна: script · `.claude/scripts/lib/fe-warm.py` § `cmd_test` (після циклу очікування) + нова `edited_between`; кейс у `lib/fe-warm-selftest.py`
  ```python
  def edited_between(wt, a, b):
      """True when a file under WATCH_ROOTS was last written in [a, b) ms — the watcher was not running yet."""
      for root in WATCH_ROOTS:
          for d, _dirs, fnames in os.walk(os.path.join(wt, root)):
              for fn in fnames:
                  try:
                      m = os.stat(os.path.join(d, fn)).st_mtime_ns // 1_000_000
                  except OSError:
                      continue
                  if a <= m < b:
                      return True
      return False

  # in cmd_test, right after the wait loop breaks (before `state = load_json(state_path, …)`):
      # an edit made while the first full build ran is invisible to the watcher, and a later cycle that rebuilt
      # nothing («Modified: 0») does not cure it: the merged state still holds the old file (L-<nnn>)
      start0 = next((t for t, x in lines if x.startswith('fe-warm: starting')), 0)
      full_at = load_json(state_path, {}).get('full_at', 0)
      if start0 and full_at > start0 and edited_between(wt, start0, full_at):
          print('🟠 warm runner is stale: a file changed during its first full build, before the watcher ran')
          return 6
  ```
  Праймований `touch` у `fe-warm.sh` стоїть ПІСЛЯ рядка merge, тобто його mtime > `full_at`. Тому сам прайм цю перевірку не вмикає. `fe-check.sh:363` уже обробляє rc 6: перезапуск і повторне читання.
- спрацювало б: так — mtime 12:44:14 потрапляє у вікно [12:43:52, 12:45:13). Перший же `test` дав би rc 6 і перезапуск, а другий runner (12:46:38) показав справжні 3 red. Хибного PASS у ledger і в кеші не було б.
- повторюється: `.claude/scripts/fe-check.sh` — ISTL-7689, ISTL-7708, ISTL-7711, ISTL-7856 (warm runner — ISTL-7711, L-075)
- існуючий урок: L-075 — він ловить правку, яка прийшла посеред циклу, після якого нового циклу не було. Тут наступний цикл був, але нічого не перебудував. Перевірка `began > latest` такий цикл пропускає.

## Тертя 4 · system · `.claude/scripts/e2e-affected.py` · власний перезапуск e2e після правок автора не знайшов жодного тесту: шлях із пробілом
- що сталось: e2e-author двічі правив `sidebar-preload.spec.ts` і його Page Object (lint, `navigator`). Workflow двічі запускав `own`, щоб усі тести з цього коду пройшли ще раз. Обидва рази відповідь була «no own tests for ISTL-7710 — nothing to run» → `SUITE: PASS`. Після останньої правки PERF-11 так і не прогнали на дереві, що йде в PR. Verify записав «PASS (e2e: UI-LEADFEED-PERF-11)», а `ship-preflight` знайшов, що цей ★ не доведено (E12).
- доказ: `suite:own` `ad914150` 11:09:00 — «no own tests for ISTL-7710 — nothing to run / PASS own (no ticket tests)» · `e2e-runs.tsv` — після правки (code `f65897`) PERF-08 прогнано один на дереві `573fc902` о 13:08:53, а PERF-11 — лише на зламаному дереві red-proof `7333b17` · `session-trace.md` E12 — «🔴 unproven-headline: AC3 — ★ e2e «Hover loads the chunk before the click, once»: e2e-runs.tsv records no green run of UI-LEADFEED-PERF-11 on this code» · `e2e-affected.py:60-61` — `git(tree, "diff", "--name-only", base).split()` / `… "ls-files", "--others", "--exclude-standard").split()`
- ціна: ~2 хв · preflight, ручний `e2e.sh run` (13:13:10→13:14:14) і два порожні агенти `suite:own`. Точність: вердикт verify спирався на прогін коду, якого вже не існувало. Зловив лише бекстоп на push.
- причина: `changed_files` ділить вивід git за пробілами, а теки e2e-репо мають пробіли («LeadFeed page», «Coupon Club», «Home Page»). `tests/ISTL/UI/LeadFeed page/sidebar-preload.spec.ts` розпадається на два шматки, і жоден не збігається зі спеком. Тому `own`, `ticket` (його own-частина) і визначення змінених Page Object сліпі до кожного файлу в такій теці.
- тип: bug
- урок: вивід git зі шляхами читаємо через `-z` / `\0`, ніколи не через `.split()`. Шлях у e2e-репо може містити пробіл.
- зміна: script · `.claude/scripts/e2e-affected.py` § `changed_files`
  ```diff
  -    names = set(git(tree, "diff", "--name-only", base).split())
  -    names |= set(git(tree, "ls-files", "--others", "--exclude-standard").split())
  +    names = set(git(tree, "diff", "--name-only", "-z", base).split("\0"))   # «LeadFeed page/…»: paths carry spaces (L-<nnn>)
  +    names |= set(git(tree, "ls-files", "-z", "--others", "--exclude-standard").split("\0"))
  +    names.discard("")
  ```
  плюс кейс у `lib/limits-selftest.sh` (там уже є `e2e-affected.py planned`): спек під `tests/A B/x.spec.ts` → `own` його повертає.
- спрацювало б: так — з `-z` у цьому worktree виходить рівно 5 шляхів, і серед них `tests/ISTL/UI/LeadFeed page/sidebar-preload.spec.ts` (перевірено на поточному дереві). Тоді `own` прогнав би всі три тести після правки, і preflight був би зелений без ручного прогону.
- повторюється: вперше для цього файлу (суміжна зона `.claude/scripts/e2e.sh` — 8×: ISTL-7708, ISTL-7787, ISTL-7858, ISTL-7911)
- існуючий урок: немає

## Тертя 5 · system · `.claude/agents/planner.md` · план спирався на «існуючий» PERF-11 і «запушену» e2e-гілку, хоча r1 свої e2e-коміти видалив
- що сталось: план зробив ★ для AC3 «існуючим» `UI-LEADFEED-PERF-11` у `route-preloading.spec.ts`. Ще він планував лише розширити PERF-08 і додати PERF-14. У worktree їх не виявилося: driver вів hover руками, а e2e-author написав усі три тести з нуля в новому файлі (10:59–11:09, два червоні прогони до зеленого).
- доказ: `plan.md:30` — «(worktree після `/dev-close` знесено; гілка запушена)» · `scenarios.md:34` — «`UI-LEADFEED-PERF-11` (існуючий, e2e-гілка тікета…)» · `r1/state.md:125` — «spec-sync gate: e2e — Видалити коміти (user: 39a815c, dfaffaa dropped, e2e worktree torn down with --force)» · `verify.md` — «Тесту PERF-11 у гілці e2e ще немає — пройдено руками»
- ціна: ~5 хв · два зайві тести автора і ручний hover-рядок. Точність не постраждала.
- причина: в S-lane критика немає, тож premises-перевірки теж (`skills/dev-plan/SKILL.md:88`). Планер узяв стан e2e з артефактів r1 (verify, scenarios), а пізніше рішення людини в `r1/state.md` пропустив.
- тип: gap
- урок: немає — запасний варіант у плані (`plan.md:43`: «якщо `e2e.sh setup` не знайде гілку — драйвер … веде PERF-14 руками, e2e-author пише тест») обмежив ціну до ~5 хв. Premises-прохід для S-lane коштував би дорожче, ніж економить у такому випадку.
- спрацювало б: ні → урок не пропоную
- повторюється: `.claude/agents/planner.md` — ISTL-7689, ISTL-7706, ISTL-7708, ISTL-7793
- існуючий урок: немає

## Тертя 6 · system · `.claude/skills/dev-push/impact.md` · відповідь QA про повернення жодна фаза не готує як Jira-коментар; користувач уже вдруге за день просить «як у ISTL-7706»
- що сталось: після FE-IMPACT main loop показав текст для Anna з опцією «Надішлю сам». Користувач відповів вільним текстом: «Додай коментар відповідь Анні як ми зробили в цій задачі ISTL-7706» (E13). Main loop читав коментарі 7706 через `jira-get.sh`, зібрав ADF зі згадкою і показав ще один селектор.
- доказ: `session-trace.md` E13 — «нотатка: Додай коментра відповідь Анні як ми зробили в цій задачі https://ispeedtolead.atlassian.net/browse/ISTL-7706» · `921d02fb:706` — опція «Надішлю сам» · `921d02fb:732` — коментар Ilya Bielov у ISTL-7706 2026-10-28T10:51 («дякую за перевірку! *Фейл: …*») · `state.md` — «note: ship gate: Коментар — Опублікувати (Jira comment 37462, відповідь Anna)»
- ціна: ~3 хв · вільна відповідь, пошук формату і зайвий селектор (11:28:31→11:30:23), без 11 хв чекання на селекторі «Надішлю сам»
- причина: research заводить повернення від QA у `returns.md`, але жоден крок не каже, як на них відповісти. Main loop за § 3 (`Спитати <who>`) робив повідомлення, яке людина надсилає сама. Користувач же відповідає QA в тікеті, де QA і писала, в одному сталому форматі.
- тип: gap
- урок: повернення від людини, закриті цим раундом, отримують на Push одну відповідь у Jira-коментарі (згадка репортера, «Фейл» / «Не фейл» на кожне) за окремим гейтом
- зміна: skill · `.claude/skills/dev-push/impact.md` — новий крок 4 після гейту завантаження. Для балансу «why»-речення про pr-ci з `.claude/skills/dev-push/SKILL.md` § 7 переїжджає в `.claude/rationale/dev-push.md`, а опис dry-run скорочується · +190 B / −194 B = −4 B
  ```diff
  # .claude/skills/dev-push/impact.md — after step 3
  +4. **QA reply.** QA returns (`history.sh show <KEY>`) → a Jira comment, own gate, ADF mention of the QA: «Фейл: <case>» — the change + PR; «Не фейл: <case>» — why (L-<nnn>).
  # .claude/skills/dev-push/SKILL.md § 7 Merge pre-check
  -   **Merge pre-check (read-only).** Right after, `bash .claude/scripts/merge-to-dev.sh <KEY>` (no flags =
  -   dry-run: real git merge against `origin/dev` in a throwaway worktree, nothing pushed). pr-ci does not run
  -   while GitHub shows the PR CONFLICTING, so without this a conflict with dev stays invisible until merge
  -   day. Its result is one line in the closing `Далі` question: `🟢 мерж у dev чистий` ·
  +   **Merge pre-check (read-only).** Right after, `bash .claude/scripts/merge-to-dev.sh <KEY>` (no flags =
  +   dry-run, nothing pushed). Its result is one line in the closing `Далі` question: `🟢 мерж у dev чистий` ·
  ```
- чому не скрипт: зміст кожного блоку — судження (що змінили, чому це не наш дефект). Скрипт дав би лише каркас, а розмітка ADF зі згадкою вже стоїть у виклику MCP. Відправку в Jira скрипт однаково не робить: це Atlassian MCP за гейтом (`CLAUDE.md` § What binds).
- спрацювало б: так — main loop одразу запропонував би коментар у форматі 7706, без опції «Надішлю сам», без вільної відповіді й без пошуку формату
- повторюється: ISTL-7706 (той самий формат, 2026-10-28 10:51)
- існуючий урок: немає

## Що спрацювало
- `ship-preflight.sh` `## ac` (`ac-status.sh --ship`) прив'язує ★ до коду e2e-тесту, а не до рядка verify. Він не пустив PERF-11 у push без прогону на шиповому дереві (E12), хоча verify і `own` казали PASS. Це бекстоп для тертя 4, тож його не можна послаблювати.
- spec-author не повірив цифрі «5 passed» на файлі з 8 тестами (`grep -c "Scenario:"`). Він обійшов кеш і записав справжній RED. Red-proof зі свого боку чесно сказав `UNPROVEN`, а не PROVED.
- Research закрив 4 з 6 пунктів QA за джерелами, без питань до людини: `gh pr view 924 commits` для CRM Integration і Datadog, поведінку до тікета для Kanban, header, що не рендериться. До плану дійшов один реальний дефект: lane S, 2 файли.

## Без уроку
- E2 (`jira-verdict.sh` відмовив: takeaway 166 > 160 символів), E5 (JSON-розбір виводу панелі), E10 (grep reviewer'а, exit 2) — помилки, які виправив наступний виклик без людини. Це шум.
- E8/E9 — `floor-guard.sh` показав `catchError → of(null)` у коді r1. Сам guard з'явився 10-23, після r1, тож людина бачила це вперше, і питання законне (~1 хв, «Залишити»).
- E15 — `phase-launch-guard.sh` правильно не пустив `/dev-merge` після вихідного гейту «Опублікувати»: § 1 вимагає окремого селектора `Далі`. Хук спрацював як треба, і поряд був лише один зайвий виклик.
- E17 — «PR тестів: Поки що не відкривати»: вибір людини, раунд він не коштував.
- Для main loop (не урок): у `returns.md` R4, R5, R6 досі `open`, хоча research їх закрив («не регрес», «поведінка до тікета», «не рендериться»), а R1 виправлено в PR #962. Їх варто позначити через `history.sh mark` до `/dev-close`, інакше stats рахуватимуть їх відкритими. Return-ретро (`/dev-retro ISTL-7710 --return`) не запускали, тому втечі R1/R6 лишаються лише тут, як тертя 1 і 2, а не як `## Втеча`.
