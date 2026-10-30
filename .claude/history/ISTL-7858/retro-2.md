---
key: ISTL-7858
retro: 2
returns: R1, R2
round: r1
date: 2026-10-28
verdict: ours
---
# ISTL-7858 · ретро 2 — тултіп «?» біля Priority лишився, хоча BA просила прибрати його повністю

## Що повернули
- R1 · jira · Karmanov Artem · 2026-10-28T13:38Z — крок 03 Price & Budget майстра AutoMatch, будь-який користувач (з кастомною ціною і без), наведення на «?» біля Priority. Очікувано: іконки «?» і підказки немає (коментар Natalia 23.10 «- Remove tooltip entirely», скрін 34260 — тултіп перекреслено цілком). Фактично: іконка є, підказка з'являється, з неї прибрано лише останнє речення «Raise your lead price to increase priority and get more leads.». AC 1–4 на dev проходять.
- R2 · jira · Natalia Dirieieva · 2026-10-28T13:50Z — дубль R1: «треба прибрати тултіп, як ми домовлялися».

## Чиє це
Наше. Коміт **a2bbf1074** (`[ISTL-7858] feat(auto-match): …`) змінив лише рядок `tooltipText` у `auto-match-subscription-priority.component.ts:23`; на `origin/dev` HEAD `auto-match-subscription-priority.component.html` досі рендерить `<app-icon name="circle-question-mark" … [tooltip]="tooltipText" />`, а спек `…priority.component.spec.ts:81` закріплює «two-sentence tooltip». Відтворюється на HEAD. Вимога не змінювалась після ship: коментар 37340 створено 2026-10-23T08:17:43Z (11:17 за Києвом), тобто ДО затвердження плану (11:40), implement, push (12:33), завантаження FE-Impact (12:34) і мержу (12:42).

## Втеча 1 · plan · відповідь BA «прибираємо зовсім» прочитали як «прибрати речення для всіх», а її письмовий коментар у тікеті до мержу ніхто не прочитав
- де мали зловити: план — на гейті, коли записували відповідь BA, і щонайпізніше на старті `/dev-implement` або `/dev-push`: Natalia сама сказала, що «допише коментом у таску», і коментар зі скріном лежав у Jira за 23 хв до затвердження плану. Перевірка: чи змінився тікет (нові коментарі чи вкладення) після research.
- доказ: transcript `10cc1d75:655` — питання, надіслане Natalia: «Повний текст: «Your priority level depends on … Raise your lead price to increase priority and get more leads.» Питання про останнє речення — для користувача з кастомною ціною, де поле заблоковане.» · `10cc1d75:663` — відповідь: «а, зрозуміла, прибираємо зовсім, я допишу коментом в таску» · `r1/round.md` — `plan gate: Підказка — Natalia Dirieieva (Slack 11:15): «прибираємо зовсім» → речення «Raise your lead price…» прибрати з тултіпа для всіх; допише коментом у тікет` · `r1/state.md` — «note: wait: BA closed 2026-10-23T11:16:50+03:00 — відповідь отримано» · `r1/ticket.md` — `generated: 2026-10-23T07:38:30+00:00` і «All comments fetched — 0/0» (жодного перечитування до кінця раунду) · `r1/ISTL-7858-FE-IMPACT.md:19` — «The priority tooltip lost its last sentence … — agreed with the BA»
- чому пропустили: у першому повідомленні було два варіанти: прибрати речення лише для заблокованої ціни або лишити підказку однаковою для всіх. Відповідь «прибираємо зовсім» не збігалась із жодним із них. Main loop сам вигадав третій варіант («речення — для всіх») і записав його як відповідь, ні в кого не перепитавши. Однозначне джерело — коментар «- Remove tooltip entirely» зі скріном, де тултіп перекреслено, — з'явилось у Jira о 11:17. Але після research тікет не перечитує жоден крок: `jira-fetch.sh --probe` викликає тільки `/dev-research`, `freshness.sh` перевіряє гілку, dev і reference-дерева, але не тікет, а `ship-preflight.sh § pr` (L-034) дивиться тільки на коментарі до PR. `wait: BA` закрили, щойно прийшла відповідь у Slack, а обіцяний коментар так і не дочекались. Далі хибне прочитання ще закріпили: unit-сценарій (`r1/scenarios.md:39`), verify-рядок («тултіп без «Raise your lead price…»» — PASS) і FE-Impact у Jira («agreed with the BA»).
- тип: gap
- урок: Перед кодом і перед push тікет перевіряють на зміни після research: новий коментар, вкладення, правка опису чи поля → NEEDS-DECISION, поки дельту не прочитано.
- scope: *
- зміна: script · `.claude/scripts/freshness.sh` § рядок `тікет` (перед reference-деревами) + вердикт `ticket-changed`; `.claude/skills/dev-implement/SKILL.md` § 1.2 і `.claude/skills/dev-push/SKILL.md` § (a) — будь-яка інша причина NEEDS-DECISION → STOP · −41 B інструкцій
  ```bash
  # freshness.sh — після рядків branch/dev-conflicts, перед reference-деревами. Шапка: NEEDS-DECISION (stale-branch|dev-conflicts|ticket-changed, …)
  # ── тікет: Jira змінився після research (L-<nnn>) — статус, виконавець, PR і наш FE-Impact не рахуються ─────────
  TS="$ROOT/.claude/work/$KEY/.ticket-state.json"
  if [ -f "$TS" ]; then
    P="$(bash "$SDIR/jira/jira-fetch.sh" "$KEY" --probe 2>/dev/null | tail -1)"
    case "$P" in
      FRESH*) echo "🟢 тікет — без змін від research" ;;
      STALE*)
        T="$(mktemp -d)"
        if JIRA_OUTDIR="$T" bash "$SDIR/jira/jira-fetch.sh" "$KEY" >/dev/null 2>&1 && [ -f "$T/.ticket-state.json" ]; then
          D="$(python3 -I - "$TS" "$T/.ticket-state.json" "$KEY" <<'PY'
  import json, sys
  old, new, key = json.load(open(sys.argv[1])), json.load(open(sys.argv[2])), sys.argv[3]
  oc = old.get("comment_fp", {})
  for i, fp in new.get("comment_fp", {}).items():
      if oc.get(i) != fp:
          print(f"коментар {i} · {new.get('comments', {}).get(i, '?')} · {'новий' if i not in oc else 'змінено'}")
  for i, n in new.get("attachments", {}).items():
      if i not in old.get("attachments", {}) and not n.startswith(f"{key}-FE-IMPACT"):
          print(f"вкладення {i} · {n}")
  if old.get("description") != new.get("description"):
      print("опис змінено")
  for f, h in new.get("custom", {}).items():
      if f != "Status category" and old.get("custom", {}).get(f) != h:
          print(f"поле {f} змінено")
  PY
  )"
          if [ -n "$D" ]; then
            echo "🔴 тікет — змінився після research (/dev-research $KEY прочитає дельту):"; sed 's/^/   /' <<<"$D"
            DECIDE+=("ticket-changed")
          else echo "🟢 тікет — змінились лише статус / виконавець / PR"; fi
        else echo "🟠 тікет — STALE, дельту не прочитано: /dev-research $KEY"; fi
        rm -rf "$T" ;;
      *) echo "🟠 тікет — ${P:-probe не відповів}" ;;
    esac
  fi
  ```
  ```diff
  # .claude/skills/dev-implement/SKILL.md § 1 — 2 (−36 B)
  -   - `bash .claude/scripts/freshness.sh <KEY> --fetch` — `NEEDS-DECISION (stale-branch)` → STOP and ask
  -     before any code is written; `dev-conflicts` is settled in the merge commit at `/dev-merge` — carry it as
  -     a `🔵` into the step-4 note and go on;
  +   - `bash .claude/scripts/freshness.sh <KEY> --fetch` — `dev-conflicts` is settled in the merge commit at
  +     `/dev-merge` (a `🔵` in the step-4 note); any other `NEEDS-DECISION` → STOP and ask before any code is written;
  # .claude/skills/dev-push/SKILL.md § (a) Freshness (−5 B)
  -     commit at `/dev-merge`, never by merging dev in) · `NEEDS-DECISION (stale-branch)` → STOP and ask.
  +     commit at `/dev-merge`, never by merging dev in) · any other `NEEDS-DECISION` → STOP and ask.
  ```
- спрацювало б: так. О 11:40 `/dev-implement` запускає `freshness.sh --fetch`. Коментар 37340 і вкладення 34260 на той момент уже були в Jira (08:17Z), тож перевірка дала б «🔴 тікет — коментар 37340 · Natalia Dirieieva · новий; вкладення 34260 · image-20261023-081651.png» і STOP до першого рядка коду. Ще раз це спрацювало б на `/dev-push` (12:29), до push і до FE-Impact з «agreed with the BA». Наш FE-Impact (34262) фільтр пропускає, тож після upload перевірка не дає хибної тривоги.
- існуючий урок: L-034 (коментар або рев'ю новіші за наш push → NEEDS-DECISION) стосується лише PR на GitHub, не коментарів у Jira-тікеті, тож тут не міг спрацювати. L-021 (`scan-jira`) працює тільки після ship, для тікета, що повернувся.

## Регресійний сценарій для фіксу
- Given `AutoMatchSubscriptionPriorityComponent` на кроці 03 Price & Budget (програма з кастомною ціною і без неї) / When компонент відрендерився / Then є блок рівня пріоритету, а іконки `circle-question-mark` і елемента з `[tooltip]` немає. Спек `…priority.component.spec.ts:81` («two-sentence tooltip») змінити на цю перевірку — unit · own (коментар 37340 «Remove tooltip entirely», не AC)

## Без уроку
- Хибне прочитання відповіді в Slack (ще одне прочитання тієї самої втечі). Правило в прозі на кшталт «відповідь, що не збігається з жодним запропонованим варіантом, перепитати» спрацювало б лише тоді, коли агент сам помітив би двозначність. А тут він був певен і навіть «підсилив» відповідь до «для всіх». Скрипт вище робить обов'язковим письмове джерело, яке BA сама пообіцяла, і не додає жодного рядка інструкцій. Сесійне ретро 1 (Тертя 3) теж прочитало «прибираємо зовсім» як відповідь про речення, тож без письмового джерела хибне прочитання пережило б і ретро.
- «agreed with the BA» у FE-Impact. Це не окремий дефект, а наслідок втечі 1: `skills/dev-push/impact.md:22` уже забороняє вигадані рішення («never «PM decision»»). Агент описав те, у що вірив. Коли тікет перевіряють на зміни, такий рядок не з'являється.
