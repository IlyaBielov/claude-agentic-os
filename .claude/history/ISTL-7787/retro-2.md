---
key: ISTL-7787
retro: 2
kind: session
round: r1
date: 2026-10-14T17:25:58+03:00
sessions: 3
lost: 69
---
# ISTL-7787 · ретро сесії 2 — відвантажили за 4,5 год, але ~25 хв пішло на пізно знайдений червоний набір, ~17 хв на старий e2e-набір, а повернення QA пролежало в PR непоміченим

## Як пройшло
- шлях: research → workspace → plan → specs → implement ×3 → verify ×3 → review ×3 → push ×2 → impact → merge → spec-sync. Того ж дня окрема сесія `1d8ddcf2`: research → workspace → локальна перевірка → закриття тікета.
- час: робота ~1:51 (сума `active` у `session-trace.md`) · чекання на людину ~0:30 · втрачено на тертя ~69 хв.
- точність: R1 (у полі не набрати рік, рік у крайньому бакеті скидає фільтр) пішов у dev. Ця втеча розібрана в `retro-1` (L-010, L-011). Для цього прогону важливіше інше. R1 лежав review-коментарем у PR #909 уже о 14:20, а research повторного запуску о 14:37 сказав «повернень немає». Користувач перевірив руками, написав «все добре» й закрив тікет. Повернення зареєстрували лише 14.10, а 13.10 Дмитро питав про нього вдруге (R2).

## Тертя 1 · system · `.claude/skills/dev-implement/SKILL.md` · повний unit-набір уперше запустився аж на `/dev-push` і впав на далекій спеці, тож довелось іти на ще одне коло implement → verify → review
- що сталось: implement r1 і r2 ганяли лише 4 спеки тікета. Повний набір уперше запустився на pre-flight Commit & PR (E24), там 1121/1122: `sidebar-menu.component.spec.ts` містить літерал `ts=20261006`, а крок плану 9 підняв `ICONS_TS`. Через одну літеру знадобилися fix-list round 2, implement r3, verify r3, review r3 і ship r2 (E25–E28).
- доказ: `r1/fix-list.md` — «🔴 blocking · full unit suite red at the Commit & PR pre-flight (1121/1122) · `…/sidebar-menu.component.spec.ts:120-122`» · `r1/state.md` — «note: ship gate: Виправити → /dev-implement — full suite red (sidebar-menu ICONS_TS literal), fix-list round 2» · субагенти implement r1/r2 (`a:a66f2c08`, `a:aac8684e`) викликали `fe-check.sh … test <4 specs>` і жодного разу `suite`. У `skills/dev-implement/SKILL.md` на `6341635` слова `suite` немає взагалі.
- ціна: ~25 хв. Від `ship started` 12:19:36 до другого `ship started` 12:48:04 минуло 28,5 хв, з них ~11 хв чекання на гейтах implement і verify. Якби набір ішов на гейті implement r1, це коштувало б ~3 хв: один `SendMessage` імплементеру.
- причина: гейт implement перевіряв лише спеки тікета. Спека далеко від диффу, яка читає змінену константу, вперше потрапляла під прогін на `/dev-push`, а звідти дорога назад лише через повне коло.
- урок: немає. Уже виправлено в `4b8a9f0` (2026-10-12): `skills/dev-implement/SKILL.md` § 2 запускає `fe-check.sh <KEY> fix tsc suite` на кожному гейті скоупу. У тексті є посилання прямо на цей тікет: «a spec far from the diff goes red here, not at `/dev-push` (ISTL-7787 found it there and paid a whole fix round)». Те саме є в `scripts/fe-check.sh:23`.
- зміна: —
- спрацювало б: так. Зміна вже діє, нового уроку не пропоную.
- повторюється: ISTL-7691 (той самий файл, інша причина: L-002)
- існуючий урок: немає. Правка з'явилась після раунду, тож не могла спрацювати.

## Тертя 2 · system · `.claude/skills/dev-research/SKILL.md` · research повторного запуску не читав review-коментарі змерженого PR і доповів «повернень немає», хоча QA за 17 хв до того залишив там 🔴
- що сталось: PR #909 змерджили в dev о 14:13. О 14:20:05 Dmytro Ovcharenko (`Dmitrovich2022`) лишив у PR review: «🔴 Рік не можна надрукувати в Min/Max … Що не так.» О 14:35 користувач у сесії `1d8ddcf2` запустив `/dev-research ISTL-7787` (E33). A4 правильно визначив тікет як повернений, але перевірив тільки Jira-коментарі (через судді) і Slack за `"ISTL-7787"` / `"year built"`. Slack знайшов лише боти, а DM Дмитра ключа не містить. GitHub-рев'ю змерженого PR не перевіряє жоден крок. Селектор показав «Тікет уже відвантажено, повернень немає». Далі пішли дві вказівки користувача: E34 «Давай на бекенді локально зробимо це все» і E36 «Я потестив все добре закривай задачу». Тікет закрили, worktree прибрали.
- доказ: `session-trace.md` E33–E36 · транскрипт `1d8ddcf2`, рядок 172 — «ISTL-7787 · Тікет уже відвантажено, повернень немає» · `gh api repos/iSpeedToLead/ispeedtolead-fe/pulls/909/reviews` — `Dmitrovich2022 COMMENTED 2026-10-09T11:20:05Z «Проблеми 🔴 Рік не можна надрукувати в Min/Max»`, при `mergedAt 2026-10-09T11:13:23Z` · `returns.md` R1 — «at: 2026-10-09T11:16:25Z … link: …/pull/909» · `skills/dev-research/SKILL.md` A4 — «B2's `"<KEY>"` search also keeps hits after the ship date …». Про PR там ані слова. `history.py` `cmd_scan_jira` читає лише Jira.
- ціна: ~17 хв. Сесія `1d8ddcf2` тривала 14:35:14 → 14:52:19: research, локальний патч BE, serve, ручна перевірка і teardown, і все це закінчилось хибним «все добре». Втрата точності більша за хвилини: повернення QA пролежало непоміченим 5 днів, фікс-раунд стартував 14.10, а 13.10 Дмитро питав удруге (R2: «а ти поправив це?»).
- причина: джерела повернень у системі — Jira (`scan-jira`, суддя) і Slack. Найближче місце, де QA пише про змерджений FE PR, це review самого PR, і його не читає ні A4, ні `/dev-retro --scan`, ні `--return`.
- урок: для відвантаженого тікета людські review і коментарі його PR після ship детерміновано перевіряються як кандидати в повернення, так само як Jira-коментарі.
- зміна: script · `.claude/scripts/history.py` § `cmd_scan_jira`. До перевірки Jira додається перевірка PR тікета. В A4 `skills/dev-research/SKILL.md` додається рядок, що викликає її в Pass B.
  ```
  # history.py — cmd_scan_jira: keep the PR next to the since-time
      prs = {}
      for key in shipped_work_keys():
          f = round_facts(WORK / key, key)
          ...
          keys[key] = parse_iso(first_ship) or since_floor
          prs[key] = f["pr"]
      ...
                  if t and t.astimezone(timezone.utc) >= since_floor:
                      keys[d.name] = t
                      prs[d.name] = str(h.get("pr") or "")

  # history.py — cmd_scan_jira, after the Bug-ticket search, before the SCAN: line
      # A review / comment on OUR PR after the ship — QA often reports there first (ISTL-7787: a 🔴
      # review 7 min after the merge; research 15 min later said «повернень немає»).
      repo = re.sub(r"^https?://github\.com/|\.git$", "",
                    read(Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "istl-cache" / "gh-repo").strip())
      me_gh = subprocess.run(["gh", "api", "user", "--jq", ".login"], capture_output=True, text=True).stdout.strip()
      for key, since in sorted(keys.items()):
          pr = prs.get(key)
          if not (repo and pr):
              continue
          for path, at in ((f"pulls/{pr}/reviews", "submitted_at"), (f"pulls/{pr}/comments", "created_at"),
                           (f"issues/{pr}/comments", "created_at")):
              r = subprocess.run(["gh", "api", f"repos/{repo}/{path}?per_page=100"], capture_output=True, text=True, timeout=60)
              if r.returncode != 0:
                  print(f"▲ {key} · PR #{pr} {path} не прочитано — {(r.stderr or '').strip()[:120]}")
                  continue
              for c in json.loads(r.stdout or "[]"):
                  who, when = c.get("user") or {}, parse_iso(c.get(at) or "")
                  body = re.sub(r"\s+", " ", c.get("body") or "").strip()
                  if not body or not when or when < since or who.get("type") == "Bot" or who.get("login") == me_gh:
                      continue
                  hits += 1
                  print(f"{'🔴' if SIGNALS.search(body) else '🟡'} {key} · pr-review #{pr} · {when.date()} · "
                        f"{who.get('login', '?')} — {body[:200]}")

  # history.sh header, line 25
  #   history.sh scan-jira [--days 45] [--key K] their Jira comments after our ship + Bug tickets naming them
  #                                         + human reviews / comments on our PR after the ship (gh api)

  # skills/dev-research/SKILL.md § A4, new bullet after «B2's "<KEY>" search …»
     - Pass B's message also runs `bash .claude/scripts/history.sh scan-jira --key <KEY>`: Jira comments
       after the ship, Bug tickets naming the KEY, and every human review / comment on the ticket's PR
       after the ship. Each 🔴 / 🟡 line is a return candidate for Pass D, exactly like a Slack hit —
       QA reviews the merged PR before it writes anywhere else (ISTL-7787: a 🔴 review 7 min after the
       merge, and the research 15 min later said «повернень немає»).
  ```
- спрацювало б: так. О 14:35 `scan-jira --key ISTL-7787` взяв би `since` = `merged: 2026-10-09T14:13:27+03:00` з `r1/round.md` і `pr: 909`. Review `Dmitrovich2022` від 11:20:05Z містить «не так» (`SIGNALS`), тож вийшов би рядок 🔴. Pass D зареєстрував би R1, і D8 першим варіантом запропонував би `Розібрати повернення → /dev-retro ISTL-7787` замість «повернень немає». `/dev-retro --scan` і `--return` викликають той самий `scan-jira` і теж його побачили б.
- повторюється: вперше
- існуючий урок: немає

## Тертя 3 · system · `.claude/skills/dev-e2e/SKILL.md` · verify r1 ганяв весь старий набір capability: 34 тести, 10,8 хв, 20 червоних не наших. Ще 7 хв пішло на доведення, що вони чужі
- що сталось: першим кроком verify r1 був `e2e.sh run search-filters --key ISTL-7787`. Прогін вийшов за 600 с таймаут і пішов у фон (E15, `slow` 10m). Результат: 14 passed, 20 failed. Червоні були тестами тікетів, які є в `dev`, але не в `main` (ISTL-7683/7689/7691/7699/7700/7767), плюс три давні тести, червоні й на чистому дереві. Головний цикл перевіряв це вручну: `git log --grep` по 9 ключах, повторний прогін 4 тестів, а потім ще й піднімав serve чужого тікета ISTL-7793 на `:4201` як базу з `main`. Verify-агента запустили лише о 11:38:54.
- доказ: `session-trace.md` E15 — «slow — 10m — `… e2e.sh run search-filters --key ISTL-7787`» · транскрипт `be460957`:633 — «search-filters 34 14 … FAIL (14 passed, 20 failed) @ISTL-7787 · red 2d» · :653 — «ISTL-7691: reds=1 · ours∩theirs=0 · only-ours=20» · :703 — «start its serve as a main baseline» · `skills/dev-e2e/SKILL.md` на `6341635` — «`bash .claude/scripts/e2e.sh run <capability> --key <KEY>` — the promoted suite plus this ticket's own pending tests … run it BEFORE driving anything by hand».
- ціна: ~17 хв. Від `verify started` 11:21:14 до запуску агента 11:38:54 минуло 17,7 хв: прогін 11:21 → 11:32 (10,8 хв) і розбір 11:32 → 11:38:54. За сьогоднішньою схемою агент стартує одразу, паралельно з `own`/`affected`.
- причина: тодішній крок 2 вимагав прогнати всю capability на дереві з `main`. У набір уже потрапили тести тікетів, які є лише в `dev`, тож на кожному дереві третина тестів була червоною, а розбиратися з ними випадало на кожен тікет.
- урок: немає. Виправлено двічі, обидва рази після цього прогону. `2025768` (2026-10-09 12:24, через годину) дає verify тільки `--own`, і в його повідомленні сказано: «a third of their tests red on every tree, went into proving reds were not the ticket own». `4b8a9f0` (2026-10-12) додає `run own | affected`, «Never the whole suite», `--known-red` і запуск паралельно з агентом.
- зміна: —
- спрацювало б: так. Зміна вже діє, нового уроку не пропоную.
- повторюється: ISTL-7684 (той самий файл, інша причина: L-014)
- існуючий урок: немає. Правка з'явилась після раунду.

## Тертя 4 · system · `.claude/hooks/path-guard.sh` · хук редагували наживо, апостроф у коментарі зламав його python, і чотири команди рев'ю впали на fail-closed
- що сталось: паралельна OS-сесія `3932f5f2` о 12:10:49 застосувала патч до живого `path-guard.sh`. Python-тіло хука записане як `python3 -c '…'`, тобто в одинарних лапках bash, а в новому коментарі з'явилось `ticket's`. Хук fail-closed і впав із `SyntaxError: unterminated triple-quoted string literal` на кожному виклику, де згадано `.claude/work/`. Рев'ю раунду 2 не змогло записати `review.md` і показати гейт (E21, `hook ×4`). Агент зупинився й попросив користувача. Користувач сам виконав `sed -i "149s/ticket's/ticket\\x27s/"` (E22) і `hooks-contract-test.sh` (E23).
- доказ: `session-trace.md` E21 — «path-guard.sh: PreToolUse:Bash hook error … File "<string>", line 108 | """True unless the ticket shipped …» · E22 — «sed -i "149s/ticket's/ticket\\\\x27s/" …/path-guard.sh» · транскрипт `3932f5f2`, 09:11:11Z — «Locate apostrophes that broke t…» · `hooks/path-guard.sh:41` і сьогодні — `printf '%s' "$INPUT" | python3 -c '`.
- ціна: ~6 хв. Від першого блоку 12:12:01 до перевірки хука 12:18:06 гейт рев'ю стояв, а людині довелося власноруч правити хук.
- причина: python усередині `-c '…'` закінчується на першому `'`, а хук fail-closed, тож одна літера в коментарі блокує всі команди, що згадують guarded-файли, і в усіх сесіях одразу. `dangerous-actions-blocker.sh` 2026-10-12 перевели на `read -r -d '' PY <<'PY'`, де апостроф безпечний. Інші хуки лишились у старій формі, а застереження про `'` записане лише в пам'яті (`reference_system_checks`), тобто поза системою.
- урок: python-тіло хука живе в heredoc `<<'PY'`, а не в `python3 -c '…'`, щоб звичайний апостроф не міг зламати хук і заблокувати всі сесії.
- зміна: hook · `.claude/hooks/path-guard.sh` § тіло judge (рядок 41 і закривна `'` перед `rc=$?`). Хук головний цикл не правитиме без власних слів користувача. Ту саму форму мають `secrets-read-blocker.sh`, `spec-nudge.sh` і `session-handoff-end.sh`, їх варто перевести тим самим заходом.
  ```diff
  -printf '%s' "$INPUT" | python3 -c '
  +# The judge lives in a quoted heredoc: an apostrophe in a comment or a string cannot end it
  +# (a `python3 -c '…'` body broke on «ticket's» on 2026-10-09 and, fail-closed, blocked every session).
  +read -r -d '' PY <<'PY'
   import sys, json, re, os, glob
   ...
   sys.exit(0)
  -'
  +PY
  +printf '%s' "$INPUT" | python3 -c "$PY"
   rc=$?
  ```
- спрацювало б: так. У heredoc `<<'PY'` рядок `ticket's` лишається звичайним текстом python-коментаря: хук не впав би, а E21–E23 не сталися б. Перевірка після правки: `hooks-contract-test.sh`, фікстури `pg_case`.
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · business · — · бек позначив `year` як `filter: false`, тож Year built на dev не видно, а для локальної перевірки бек треба щоразу патчити
- що сталось: на гейті плану користувач обрав «Чекати на бек» (E8, варіант 2/3), а не обхід прапорця на FE, і «Пізніше, у FE-Impact» для BE-ask (E9, варіант 3/3). План переписали: крок 6 і 2 сценарії. Verify ішов на локально пропатченому `ispeedtolead-be`. Після мержу секція на dev прихована, тож для власної перевірки в другій сесії бек довелося патчити знову (E34).
- доказ: `r1/state.md` — «note: plan gate: Бекенд — Чекати на бек (FE не читає year повз filter:false; BE-ask filter:true, re-gate)» · `session-trace.md` E34 — «Давай на бекенді локально зробимо це все» · транскрипт `1d8ddcf2`:172 — «🟠 секція Year built прихована, доки BE-1 не поставить filter: true для year».
- ціна: ~4 хв. Перескладання плану 10:58:03 → 11:00:59 і повторний патч BE 14:42:43 → 14:43:40. Точність: QA не може перевірити тікет на dev, поки немає BE-1.
- причина: залежність від бекенду. Селектор чесно показав ціну обох варіантів, тому це вибір людини, а не прогалина системи.
- урок: немає. Рішення поінформоване, на OS-рівні це не виправити.
- зміна: —
- спрацювало б: ні → урок не пропоную
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- Панель рев'ю раунду 1 знайшла справжній блокер ще до відвантаження: «Typed/blur path quietly adds the `<1900` bucket», з відтворюваним входом. Workflow повернув `"blocking":1, … "refutedCount":0`, і `r1/fix-list.md` round 1 перетворив це на три DOM-спеки.
- Повторні verify робились за ac-ledger, тобто лише на зачеплені рядки. Verify r3 після правки однієї літери в спеці зайняв 49 с: `verify done (PASS, 2/14 runtime)` о 12:39:58 при старті о 12:39:09. Прибирати це не варто.
- План заздалегідь назвав конфлікт мержу («у dev вже є ISTL-7691 у цих 5 файлах — мерж буде з конфліктами»), а `merge-to-dev.sh` з `--resolve` ×3 закрив його за ~6 хв: від `merge started` 14:07:41 до `merge done` 14:13:27.

## Без уроку
- E3, E5, REFUSED на `approve workspace`: `/dev-plan` § First action апрувить попередника, а workspace гейта не має. Наступний виклик пройшов, ціна 0. Уже виправлено в `4b8a9f0`: `state-log.sh:107-108` повертає `SKIP` на `--if-pending`.
- E6, E7, E12, E13, E17, E30: помилки, які виправив наступний виклик (неправильний шлях, regex для `rg`, двічі червоний `tsc` у циклі імплементера, exit 1 від `grep -c` і від розбору JSON). Людина не втручалась, звичайна текстура роботи.
- Фікс-раунд 1 з рев'ю (11:55 → 12:19, ~22 хв). Він виправив справжній блокер, тож це не тертя. Корінь, сценарій «трохи всередині межі» на шкалі зі snap, уже покриває L-011 (з 2026-10-14). Як фікс-лист звузив напрям і загубив вхід 1920, розібрано в `retro-1` § Без уроку.
- E9: BE-ask пішов у FE-Impact о 14:04, а не о 11:00. У межах цього прогону ціни не видно.
- E36, E37: звичайні вказівки людини. Хибне «все добре» в E36 є наслідком тертя 2, а не окремим тертям.
