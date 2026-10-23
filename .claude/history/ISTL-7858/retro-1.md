---
key: ISTL-7858
retro: 1
kind: session
round: live
date: 2026-10-23T12:51:24+03:00
sessions: 1
lost: 37
---
# ISTL-7858 · ретро сесії 1 — одна сесія за 2 год; зайвий фікс-раунд дав замок Font Awesome, якого шрифт не малює

## Як пройшло
- шлях: research → plan (питання до BA, гейт двічі) → implement ×2 (раунд 1 зупинився на AC1 і пройшов з повтору; раунд 2 — фікс замка) · review ×2 (FAIL 3/5 → PASS 5/5) → push → merge (гейт мержу двічі, 3 конфлікти з ISTL-7824) → close
- час: робота ~1:17 · чекання на людину ~0:47 (`phase-times.sh`: plan gate 35 хв, з них ~9 хв відповідь BA, ~22 хв людина не відповідала на повторний селектор) · втрачено на тертя ~37 хв
- точність: замок `fa-lock` був порожній у браузері, але e2e READ-01 і DOM-перевірка його пропустили, і спіймав його лише verify по пікселях. `red-proof` дав UNPROVEN на 4/4 критерії, а в `state.md` записали хибну причину («перший прогін уже після коду»). Справжня причина — скорочені Target у мапі спеків. Рядки AC1 у браузері обидва раунди перевіряли на моці, бо збережений логін адміна був мертвий.

## Тертя 1 · system · `.claude/scripts/ship-preflight.sh` · план узяв `fas fa-lock`; self-hosted subset Font Awesome не має цього гліфа, і verify провалив AC1
- що сталось: Plan крок 2 поставив замок шрифтовою іконкою Font Awesome, бо вона вже була в сусідньому компоненті. Subset-шрифт `fa-solid-900.woff2` не містить `\f023`, тож замок у полі порожній. Verify раунду 1 дав FAILED на обидва рядки AC1 → auto-fix → implement r2 → review r2. Коли розбирали фікс, людина сказала, що Font Awesome у новому коді не потрібен узагалі (E22).
- доказ: `plan.md:27` — «`<i class="fas fa-lock ams-input__lock" aria-hidden="true">` (FA вже в проєкті: `priority.component.html:15`)» · `verify.md` round 1 — «іконка замка (`i.fas.fa-lock.ams-input__lock`, 14x14 у DOM) візуально НЕ малюється: self-hosted subset … не має гліфа `\f023`» · `session-trace.md` E22 — «Не потрібно використовувати Font Awesome бо ми його видалимо в задачі про іконки.» · `research.md` user-context — запис «Font Awesome не використовувати…» датований 12:15:45, тобто вже після фейлу
- ціна: ~14 хв. Implement r2 тривав 7 хв, review r2 ще 7 хв (`phase-times.sh`). Пошук причини (subset без гліфа) у verify раунду 1 сюди не входить.
- причина: заборону Font Awesome не тримає жодне правило чи перевірка. Людина назвала її лише в цьому тікеті, і вона лягла в `research.md` user-context цього KEY. Планувальник узяв прецедент із коду, а прецедент мовчить про те, що шрифт урізаний. Скан доданих рядків (`ship-preflight.sh --scan-only`, Implement Check) шукає debug / focus / key-comment, а нову FA-іконку не бачить.
- тип: gap
- урок: нова іконка Font Awesome у доданих рядках `src/` — це хіт скану. Check сам замінює її на `<app-icon>` того самого гліфа ще до verify.
- зміна: script · `.claude/scripts/ship-preflight.sh` § scan_added (новий kind `fa-icon`, перед `key-comment`; той самий рядок у шапці § scan і в `clean — no …`) + `.claude/workflows/implement-flow.js` § CHECK_PROMPT пункт 1 (−2 B). Історія → `.claude/rationale/ship-preflight.md` § L-<nnn>
  ```python
  FA = re.compile(r"\bfa[srlbd]?\s+fa-([a-z0-9-]+)|\bfa-(?:solid|regular|light|brands)\s+fa-([a-z0-9-]+)")
  # … in the loop, before the key-comment branch:
      elif not spec and f.startswith("src/") and f.endswith((".html", ".ts")) and FA.search(t):
          kind = "fa-icon"   # Font Awesome leaves the app; its subset font draws a missing glyph as nothing (L-<nnn>)
          m = FA.search(t); s = '%s → <app-icon name="%s">' % (s, m.group(1) or m.group(2))
  ```
  ```diff
  -    `1. \`bash ${A.ws}/.claude/scripts/ship-preflight.sh ${KEY} --scan-only\`: remove a \`focus\` (fit / .only) or ` +
  -    '`key-comment` hit yourself; list a `debug`, `localhost`, `secret` or `stub` hit in `scanAsk` and leave it.\n' +
  +    `1. \`bash ${A.ws}/.claude/scripts/ship-preflight.sh ${KEY} --scan-only\`: fix a \`focus\`, \`key-comment\` or ` +
  +    '`fa-icon` hit yourself; list a `debug`, `localhost`, `secret` or `stub` hit in `scanAsk` and leave it.\n' +
  ```
- спрацювало б: так. Check раунду 1 (~11:53) запускав `--scan-only` на дереві з `fas fa-lock` у `auto-match-subscription-input.component.html:21`, і хіт сам назвав би заміну `<app-icon name="lock">`. Verify раунду 1 побачив би замок, і фікс-раунду не було б. На push скан теж дав би NEEDS-DECISION, а не тиху передачу.
- повторюється: зона `ship-preflight.sh` — ISTL-7706, ISTL-7787 (інші причини) · сама тема вперше
- існуючий урок: немає

## Тертя 2 · system · `.claude/scripts/e2e.sh` · збережений логін адміна `:4208` мертвий (від 15.10, 401), тож кастомну ціну verify ставив мокою в обох раундах
- що сталось: verify раунду 1 не зміг виставити `custom_price` реальним адмін-PATCH. AC1 і частину AC3/AC4 він довів на `route.fetch` з підміною полів. Раунд 2 і скріни на push (trace 1512–1525) знову будували ту саму моку. А e2e-набір тим часом логінився сам і робив справжній адмін-PATCH.
- доказ: `verify.md` round 1 — «адмін-токен (`admin.json`) дає 401 від BE, тож кастомну ціну виставлено мокою (route.fetch + підміна полів у GET/PATCH)» · `verify.md` round 2 — «адмін-логін saved-state досі мертвий» · `.claude/browser/.state/localhost-4208/admin.json` від 2026-10-15, тоді як на `:4209` і `:4203` лежать свіжіші стани від 21.10 і 20.10
- ціна: ~6 хв (оцінка). Три окремі побудови моки: verify r1, verify r2 і скріни на push. Точність теж постраждала: обидва рядки AC1 у браузері перевірено на підміненому GET, а не на даних, які виставив адмін.
- причина: живість збереженого логіна до verify ніхто не перевіряє. `e2e.sh doctor --key` (його `/dev-review` запускає перед verify, `skills/dev-review/SKILL.md:64`) логіни не дивиться. Verify дізнається про 401 уже посеред роботи і, як велить «Mock before you skip» (L-018), обходить моком.
- тип: gap
- урок: перед verify скрипт перевіряє, що кожен збережений логін порту відкриває застосунок. Мертвий він замінює найсвіжішим живим з іншого порту, а якщо живого немає, показує ✗ ще до verify.
- зміна: script · `.claude/scripts/e2e.sh` § cmd_doctor (гілка з KEY, після рядка `serve`). Це той самий код, що в `.claude/history/ISTL-7708/retro-2.md` § Тертя 5 (`login_lands` + перенесення стану з іншого порту), без змін; історія → `.claude/rationale/e2e.md` § L-<nnn>
  ```bash
  login_lands() {   # $1 state file · $2 port → 0 when /leads opens off /auth/* with it (a revoked token passes any exp check)
    ( cd "$E2E_REPO" && STATE="$1" PORT="$2" timeout 60 node -e '
      const { chromium } = require("@playwright/test"); const fs = require("fs");
      (async () => { const s = JSON.parse(fs.readFileSync(process.env.STATE, "utf8")); const o = `http://localhost:${process.env.PORT}`;
        for (const x of s.origins || []) x.origin = o;
        const b = await chromium.launch(); const p = await (await b.newContext({ storageState: s })).newPage();
        await p.goto(o + "/leads", { waitUntil: "load" }).catch(() => {}); await p.waitForTimeout(3000);
        const ok = !new URL(p.url()).pathname.startsWith("/auth"); await b.close(); process.exit(ok ? 0 : 1); })()' ) >/dev/null 2>&1
  }
  # in cmd_doctor, KEY given and the serve listening:
      local st="$ROOT/.claude/browser/.state" f g role src
      for f in "$st/localhost-$port"/*.json; do
        [[ -f "$f" ]] || continue; role="$(basename "$f" .json)"
        if login_lands "$f" "$port"; then say "  ${c_grn}✓${c_rst} login       $role"; continue; fi
        src=""; for g in $(ls -t "$st"/localhost-*/"$role".json); do [[ "$g" != "$f" ]] && login_lands "$g" "$port" && { src="$g"; break; }; done
        if [[ -n "$src" ]]; then cp "$f" "$f.dead"; python3 -I -c 'import json,sys; s=json.load(open(sys.argv[1]))
  for o in s.get("origins",[]): o["origin"]=sys.argv[3]
  json.dump(s,open(sys.argv[2],"w"))' "$src" "$f" "http://localhost:$port"; say "  ${c_yel}↻${c_rst} login       $role — dead here, ported from ${src%/*}"
        else say "  ${c_red}✗${c_rst} login       $role — dead on every port: the person logs in once (playwright-cli state-save)"; ok=1; fi
      done
  ```
- спрацювало б: так. Doctor іде перед verify. Якщо стан `:4209` (21.10) живий, його перенесли б на `:4208`, і адмін-PATCH був би справжній в обох раундах і на скрінах. Якщо мертві всі, рядок ✗ попросив би людину залогінитись один раз до verify, а не після трьох мок.
- повторюється: ISTL-7708 (retro-2 Тертя 5, мертвий логін `:4203`), ISTL-7787 (retro-4, тема логін-стану)
- існуючий урок: немає. Його запропонували в ISTL-7708 retro-2 Тертя 5, але до `lessons.md` він не потрапив (ні applied, ні rejected). Тепер є нове свідчення, тож пропоную знову.

## Тертя 3 · system · `.claude/rules/phase-report.md` · питання до BA про текст, видимий лише при наведенні, пішло без скріна: BA попросила скрін, а лінк на скрін не відкрився
- що сталось: людина віддала питання про тултіп пріоритету BA (E4). У повідомленні Наталлі не було ні скріна, ні вказівки, де саме це речення. Вона відповіла «можна скрін? щось не бачу це речення ніде» (E7). Main loop зняв скрін у scratchpad, але шлях у scratchpad людина відкрити не змогла (E8). Тоді скрін скопіювали в `~/Downloads`, а Slack-інструмент файл не прикріплює (E9), тож скрін людина перетягнула руками.
- доказ: `session-trace.md` E7 — «привіт, а можна скрін? щось не бачу це речення ніде» · E8 — «Я не відкрити скрін. Дай мені правіимльну лінку» · E9 — «Відправ скрін і речення» · trace 660 — «Slack-інструмент, яким я користуюся, не вміє прикріплювати файли»
- ціна: ~5 хв. Між питанням Наталлі о 11:11 і її відповіддю о 11:15 були зйомка, два лінки і ручне перетягування. Без скріна в першому повідомленні вистачило б однієї відповіді.
- причина: § 3 описує повідомлення людині (текст для читача, приклад, лінк на тікет), але про те, що на екрані, нічого не каже. Не каже ні про скрін, ні про те, як дати файл, який людина відкриє. Ще й правило прив'язане до опції `Спитати <who>`, а тут питання до BA прийшло вільним текстом.
- тип: gap
- урок: повідомлення людині про щось на екрані несе скрін у `~/Downloads/<KEY>-<what>.png` з лінком `file://`. Те саме для «спитай X», набраного текстом.
- зміна: consolidate + rule · `.claude/rules/phase-report.md` § 3 — рядок `Спитати <who>` (+122 B), натомість три історії-дужки з цього ж файлу йдуть у `.claude/rationale/phase-report.md` § L-<nnn> (−143 B) · −21 B
  ```diff
  -- an option handing the question to a person (`Спитати <who>`) carries the message in `preview` — the
  -  reader's words, one example, the ticket link; picked → shown to send that turn + `note: wait: <who> since <ISO>`.
  +- a question handed to a person (`Спитати <who>`, a typed «спитай X») carries the message in `preview` — the
  +  reader's words, one example, the ticket link, a screenshot of what is on screen as `file://$HOME/Downloads/<KEY>-<what>.png`
  +  (Slack cannot attach it); picked → shown to send that turn + `note: wait: <who> since <ISO>`.
  -**Auto gates** (2026-10-20, user: «гейти тільки коли справді незрозуміло»). A Plan or Review gate with no
  +**Auto gates**. A Plan or Review gate with no
  -- **Launch question:** plain text, ≤ 900 characters, lines ≤ 90 (longer calls fail to parse):
  +- **Launch question:** plain text, ≤ 900 characters, lines ≤ 90:
  -A REFUSED from `state-log.sh` or the guard (an older install) → the normal selector, nothing lost. A
  +A REFUSED from `state-log.sh` or the guard → the normal selector, nothing lost. A
  ```
- чому не скрипт: «на екрані» чи ні, вирішує зміст питання, а не рядок, який можна знайти grep-ом. Скрипт не знає, коли питання стосується UI.
- спрацювало б: так. Перше повідомлення Наталлі (11:07) уже мало б скрін тултіпа і лінк, який відкривається. Її уточнення о 11:11 не знадобилось би, і «прибираємо зовсім» прийшло б на ~4 хв раніше.
- повторюється: зона `phase-report.md` — ISTL-7689, ISTL-7787, ISTL-7856
- існуючий урок: L-026 (повідомлення в `preview`) — не спрацював, бо скрін і файл у ньому не згадано, а сама опція `Спитати` в селекторі не з'явилась (людина набрала прохання текстом)

## Тертя 4 · system · `.claude/workflows/implement-flow.js` · implement раунду 1 зупинився на AC1: власний сценарій AC1 чекав на код AC2, а один спек ловив «min. $» по всьому кроку
- що сталось: Green іде в порядку критеріїв, тож AC1 ішов першим. Два прогони AC1 впали. Один спек шукав `/min\. \$/` по всьому кроку і ловив заголовок бюджету, який план не чіпає. Ще три тести чекали пріоритет Low, а його дає код AC2. Main loop записав fix-list round 1 і перезапустив workflow: AC2 перед AC1, спек віддав spec-author.
- доказ: `fix-list.md` round 1 — «шукає /min\. \$/ на всьому кроці й ловить заголовок «Monthly budget (min. $…)»» · «отримують «Priority level: none» замість «low»: чекають на код AC2» · `scenarios.md:88` — «Після збереження бюджету ціна й пріоритет лишаються кастомними | AC1 · own» · `ac-runs.md` — AC1 FAIL 11:48:31, 11:49:41, потім AC2 PASS 11:50:08, AC1 PASS 11:50:38
- ціна: ~4 хв: дві зайві спроби AC1 (11:46:40 → 11:49:41) і зупинка з перезапуском
- причина: дві незалежні речі. Перша — absence-перевірка в спеку, що читає текст усього хоста. Друга — сценарій AC1 · own, у якого Then залежить від коду іншого критерію, тоді як Green іде строго по номерах.
- тип: gap
- урок: немає. Жодна окрема зміна зупинку не прибрала б. Якби AC1 переставили в кінець черги, він однаково впав би на спеку з `min. $`. Якби спек звузили, лишились би три тести, що чекають AC2. Дві зміни разом коштують більше за ~4 хв. Повтор, який workflow уже вміє (`retry` + `red` для spec-author), закрив раунд за 6 хв.
- спрацювало б: ні → урок не пропоную
- повторюється: зона `implement-flow.js` — ISTL-7708, ISTL-7787, ISTL-7793, ISTL-7856
- існуючий урок: L-049 (спільний spec-файл) тут спрацював правильно: власний сценарій AC1 справді був червоний

## Тертя 5 · system · `.claude/scripts/e2e.sh` · правки verify в e2e-воркрі перевірялись лише на /dev-push: map-freshness хук відхилив коміт, а посилений FLOW-02 зробив недоведеними хедлайни AC2/AC4
- що сталось: (а) verify змінив `utils/…/subscriptions/requests.ts` і `responses.ts`, а звіряв лише `ui-auto-match.md`. Pre-commit хук e2e-репо вимагав `subscriptions-premiums.md` і відхилив коміт на push. Main loop через SendMessage повертав verify-агента, щоб той звірив мапу. (б) у раунді 2 verify посилив FLOW-02 і перезапустив тільки його, бо `verify.md` каже «re-run only the red ids … a green test is never run twice». Але `e2e_code_id` хешує весь spec-файл, тож READ-02 (AC2) і UPDATE-06 (AC4) у тому ж файлі втратили доказ, і `ship-preflight` дав NEEDS-DECISION (E27). Main loop перезапустив весь файл, 1.6 хв.
- доказ: trace 1637 — «e2e commit was rejected by the e2e repo's pre-commit map-freshness hook: `Documentation/subsystems/subscriptions-premiums.md` must be reconciled» · `session-trace.md` E27 — «NEEDS-DECISION (ac: 2 headline(s) unproven on the shipped tree)» · trace 1503 — «4 passed (1.6m) | PASS files | SHIP-READY» · `.claude/agents/verify.md:186` — «after an edit re-run only the red ids … a green test is never run twice» · `e2e.sh:349-354` — код ідентифікує spec-файл цілком
- ціна: ~5 хв. Повернення verify до мапи і повторний коміт займають ~2 хв, перезапуск файлу 1.6 хв, діагностика ~1 хв.
- причина: два контракти не збігаються. `cmd_lint` запускає map-freshness лише на закомічений діапазон (`rev-list origin/main..HEAD` ≠ 0), а verify нічого не комітить, тож перевірка мовчить до `/dev-push`. Доказ e2e — це файл цілком, а повторний прогін ведеться по одному тесту.
- тип: bug
- урок: e2e-перевірки, які впадуть на push, `e2e.sh` запускає вже на незакоміченому дереві verify. Тести того самого файлу зі застарілим доказом їдуть разом із перезапуском.
- зміна: script · `.claude/scripts/e2e.sh` § cmd_lint (перед гілкою `rev-list`) і § cmd_run (після перевірки `files` на порожнечу); історія → `.claude/rationale/e2e.md` § L-<nnn>
  ```bash
  # cmd_lint — uncommitted work (verify's edits, committed only at /dev-push): their pre-commit map check on a
  # throwaway index of the whole working tree, so the hook's refusal shows before verify returns (L-<nnn>)
  if [[ -n "$(git -C "$wt" status --porcelain)" ]]; then
    local idx; idx="$(mktemp)"; cp "$(git -C "$wt" rev-parse --path-format=absolute --git-path index)" "$idx"
    ( cd "$wt" && GIT_INDEX_FILE="$idx" git add -A && GIT_INDEX_FILE="$idx" python3 "$wt/scripts/$MAP_CHECK" --staged ) 2>&1 | tail -20 \
      || { rm -f "$idx"; say "${c_red}FAIL${c_rst}  $MAP_CHECK --staged — their pre-commit hook refuses this commit"; return 1; }
    rm -f "$idx"
  fi
  ```
  ```bash
  # cmd_run — a spec file is one proof unit (e2e_code_id hashes the whole file): with --grep, ids of a run file whose
  # last ledger row is on another code id ride along, else editing one test voids its siblings' proof (L-<nnn>)
  local led="$ROOT/.claude/work/$key/e2e-runs.tsv" sf cid stale
  if [[ -n "$grep_re" && -f "$led" ]]; then
    for sf in "${files[@]}"; do
      cid="$(e2e_code_id "$wt" "${sf#tests/}" | cut -f1)"
      stale="$(awk -F'\t' -v s="${sf#tests/}" -v c="$cid" '$5 == s { last[$1] = $6 } END { for (i in last) if (last[i] != c) print i }' "$led" | paste -sd'|')"
      [[ -n "$stale" ]] && { grep_re="$grep_re|$stale"; say "  ${c_yel}↻${c_rst} + $stale — ${sf##*/} changed since their last run"; }
    done
  fi
  ```
- спрацювало б: так. (а) `e2e.sh lint` після verify (раунд 1 запускав його після виправлення `responses.ts`) показав би, що бракує `subscriptions-premiums.md`, ще до повернення verify. (б) повторний прогін FLOW-02 у раунді 2 узяв би з собою READ-02 і UPDATE-06, і E27 не було б.
- повторюється: зона `e2e.sh` — ISTL-7708 (інша причина) · L-036 (той самий доказ e2e) уже вирішив, що правка іншого spec-файлу доказ не скасовує. Але спільний файл він не покрив
- існуючий урок: L-036 — не спрацював, бо доказ і далі прив'язаний до файлу, а `verify.md` перезапускає тести по одному

## Тертя 6 · system · `.claude/scripts/scenarios-lint.sh` · скорочені Target у мапі спеків («…price-budget.component.spec.ts») → Red-етап записав «spec missing», і red-proof дав UNPROVEN на 4/4
- що сталось: Target unit-рядків називав `…price-budget.component.spec.ts` і голий `price-budget.component.spec.ts`. Справжній файл — `auto-match-subscription-price-budget.component.spec.ts`. `scenarios-lint` показав CLEAN, бо в клітинці є `.spec.ts`. Кожен `fe-check ac <n>` Red-етапу (11:46:37–40) записав FAIL з `spec missing`, а `red-proof.sh` такі рядки за червоний прогін не рахує. Spec-author розгорнув клітинки вже після цих прогонів (`scenarios.md` змінено о 11:46:59). Main loop записав у `state.md` іншу причину, а review погодив UNPROVEN, спираючись на `--prove` по origin/main.
- доказ: `ac-runs.md` — «AC2 unit: FAIL 2026-10-23T11:46:38 … · spec missing: price-budget.component.spec.ts» (так само AC1, AC3, AC4) · `specs.red.md` round 1 — «spec-map Target cells «…price-budget.component.spec.ts» / bare «price-budget.component.spec.ts» expanded to the full path» · `state.md` — «unit-red: UNPROVEN AC1,AC2,AC3,AC4 (red-proof: AC2–4 перший прогін уже після коду AC1/AC2…)» · trace 885 — «AC2 passed (11:50:08) with no failing run before it»
- ціна: ~3 хв. Пішли один `spec-tamper check --prove` (trace 867–871) і погодження на review. Точність теж постраждала: у state.md лишилась хибна причина, а доказ «червоний до коду» для всіх критеріїв замінено слабшим.
- причина: перевірка 5b дивиться, чи є в Target `*.spec.ts`. Чи цей файл знайде `lib/ac-specs.ts` (точний basename або шлях), вона не перевіряє. Скорочення з `…` чи урізаний basename проходять лінт і вперше ламаються вже в Red-етапі, де їх ніхто не бачить.
- тип: gap
- урок: unit-Target, який не знаходить жодного файлу, хоча є рівно один довший spec із таким закінченням, — знахідка лінту на гейті плану
- зміна: script · `.claude/scripts/scenarios-lint.sh` — новий блок 5b' одразу після 5b; історія → `.claude/rationale/scenarios-lint.md` § L-<nnn>
  ```bash
  # ── 5b'. a unit Target resolves the way lib/ac-specs.ts resolves it: an abbreviated cell («…x.spec.ts», the bare tail of a
  # longer basename) finds no file, every Red-stage `ac <n>` reads «spec missing», and red-proof proves nothing (L-<nnn>)
  WT="$WS/.worktrees/$(basename "$(dirname "$F")")"
  if [ -d "$WT" ]; then
    while IFS=$'\t' read -r ln tok; do
      base=${tok##*/}; base=${base#…}
      [[ "$tok" != *…* ]] && [ -n "$(git -C "$WT" ls-files -- "$base" "*/$base")" ] && continue
      long=$(git -C "$WT" ls-files -- "*-$base" "*.$base" | head -2)
      [ -n "$long" ] && fail "$ln" "unit Target «$tok» resolves to no spec file — name it in full: $(paste -sd' ' <<<"$long")"
    done < <(awk '/^## Spec [Mm]ap/{m=1;next} m&&/^##? /{m=0} m&&/^\|/{split($0,c,"|"); if (c[4]~/unit/ && c[4]!~/verify/ && match(c[5], /[^ `(]*\.spec\.ts/)) print NR "\t" substr(c[5], RSTART, RLENGTH)}' "$F")
  fi
  ```
- спрацювало б: так. На гейті плану лінт показав би знахідку замість CLEAN, і планувальник виправив би клітинки. Red-етап записав би справжні FAIL для AC2–AC4, і `red-proof` дав би PROVED без `--prove`.
- повторюється: вперше (зона `scenarios-lint.sh` у stats не з'являлась)
- існуючий урок: L-041 (Red-етап отримує рядки `!`). Він передав spec-author'у «not in the worktree» як відсутній спек, але цей рядок не відрізняє «ще не написано» від «неправильно названо».

## Що спрацювало
- Verify спіймав порожній замок по пікселях, хоча e2e READ-01 був зелений, а `.ams-input__lock` був у DOM. `verify.md` round 1: «e2e: UI-AUTOMATCH-READ-01 зелений (замок перевіряється за `.ams-input__lock`, не за гліфом…) — рядок лишається FAILED». Без цього замок пішов би в dev порожнім.
- Auto-гейти тримали цикл без людини: review FAIL → `auto-fix` → implement r2 → review PASS `auto`. Implement і review мають 0 с очікування (`session-trace.md` § Фази), і людина побачила раунд лише на push.
- Конфлікти з ISTL-7824 видно від гейту плану (🟠 у launch-питанні), а `freshness.sh` повторив їх на implement. Мерж розв'язав 3 файли за ~1 хв роботи implementer у мерж-коміті й не чіпав гілку.

## Без уроку
- Claude Code розлогінився посеред verify (trace 1077, «authentication_failed»). Людина зробила `/login`, і SendMessage продовжив того ж агента без втрати 35 хв роботи. Це середовище, а не OS.
- E14 (`mcp__mongodb__list-collections` немає в tools verify), E15 (зламаний шлях до scratchpad ×2), E17 (хук заблокував `.env.local`, і це правильно), E18 (`spec-tamper accept` без шляху), E29/E30 у мержі — кожну помилку виправив наступний виклик, людина не втручалась.
- `e2e.sh lint` упав, бо `responses.ts` розширив тип `final_lead_price`. Lint спіймав це до коміту, тобто зробив свою роботу.
- Гейт плану чекав 35 хв, з них ~22 хв людина не відповідала на повторний селектор. Це не тертя.
- 3 конфлікти з ISTL-7824 — паралельний тікет, що змінив ті самі файли на dev. Їх видно з плану, і розв'язав їх штатний шлях.
