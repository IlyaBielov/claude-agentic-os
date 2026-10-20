---
key: ISTL-7708
retro: 2
kind: session
round: live
date: 2026-10-20T15:05:00+03:00
sessions: 1
lost: 34
---
# ISTL-7708 · ретро сесії 2 — крок 2 пройшов за одну сесію, але другий раунд на тому ж work dir зачепився за припущення «один раунд від origin/main»

## Як пройшло
- шлях: research → (відмова plan) → spec-sync r1 → plan (панель + другий прохід planner) → implement ×2 (Red зупинився, повтор) → review (FAIL 12/22) → implement (фікс) → review (PASS 13/13) → push → merge (merged tree червоний → фікс, dev посунувся → мерж зібрано заново)
- час: робота ~2:00 · чекання на людину ~1:40 (з них 49 хв на гейті мержу і 17 хв на селекторі ретро) · втрачено на тертя ~34 хв
- точність: рев'ю-гейт раунду 1 вирішував на 12/22 runtime-рядках (6 ⏳ через мертвий логін, `verify.md` — «PARTIAL (16/22 tested — browser rows blocked by expired saved logins)»). Регресійний тест leads-filters скрипт так і не довів червоним на старому коді, лише слово spec-author у `specs.red.md`. Game Mode і апсел чекауту 🟤 у браузері не бачили

## Тертя 1 · system · `.claude/scripts/perf/bundle.mjs` · perf.sh не давав чисел по модулях, тож AC11 упав на рев'ю і замір `before` зняли вдруге посеред гейту
- що сталось: план (крок 14) розширив `bundle.mjs` таблицею чанків за `Names` з build.log. Але Angular дає `Names` лише іменованим лінивим чанкам: svg-icons жив в окремому безіменному чанку 191 КБ, а «виграш у main.routes» вийшов −1,3 КБ. Verify поставив AC11 FAILED. Main loop дописав `PERF_TRACK` (байти модуля в чанку зі stats.json) і `PERF_WT`, а `before` переміряв на detached-checkout коміту раунду 1 (транскрипт f127678e:905–991, 11:16–11:23)
- доказ: `fix-list.md` round 2 — «AC11 · 🔴 FAILED … compare.md has no lines for comping / leads-filters / subscription2 and the −172 KB lazy drop is tied to no chunk» · `plan.md:70` — «leads-filters — «чанка нема»» проти `perf/compare.md:27` — «leads-filters/ | chunk-Cc84Ye3l2.js 13.6 KB | chunk-DjitrB9F2.js 13.6 KB»
- ціна: ~8 хв (розширення за Names 10:44–10:46, переміри й PERF_TRACK 11:16:29–11:23:34) · точність: дві хибні передумови плану (leads-filters «без чанка», «майже весь виграш у main.routes») дожили до рев'ю, бо до заміру перевірити їх не було чим
- причина: `rules/measurement.md` каже розширювати `scripts/perf/`, і план це зробив. Але по ключу `Names`, який не прив'язує модуль до чанка. Правильний ключ (вхідні файли зі stats.json) з'явився лише після FAILED
- тип: gap
- урок: немає — механізм уже додано в цьому раунді (`perf.sh` `PERF_TRACK=<re>` / `PERF_WT=<dir>`, `bundle.mjs`, `compare.mjs`; незакомічено в OS-репо). Лишилось закомітити. Окремий рядок у `measurement.md` — лише якщо наступний тікет з AC «по чанках» знову спланує за `Names`
- повторюється: вперше
- існуючий урок: немає

## Тертя 2 · system · `.claude/workflows/plan-panel.js` · мерджер віддав людині 6 хибних передумов, revise їх не виправив, і main loop запускав planner удруге
- що сталось: критик знайшов 6 хибних передумов з доказами з git (MainComponent лінивий; premium-welcome уже видалив ISTL-7711 на dev; `bedrooms`/`bathrooms` уже є в спрайті з іншим малюнком; `CONFIG_ICON_KEY` лише kebab-case; розмір спрайта взято з dev, а не з гілки; гість завжди бачить стару картку). Усі 6 прийшли з `owner: person`, тож revise-прохід виправив лише 3 planner-gap. Main loop сам відправив planner на другий прохід з 9 пунктами (f127678e:433, 10:28:07 → 10:38:08)
- доказ: вивід панелі — «Merged 33 gaps into 14.» · disputes: «AC5 false-premise person 5 ['AC5', 'AC4', 'plan']», «AC11 false-premise person 3», «fixedByRevise 3» · `plan-panel.js:287` — `for (const g of gaps) if (g.kind === 'false-premise') g.owner = 'planner'` · `plan-panel.js:331` — `owner: copies.some(c => c.owner === 'person') ? 'person' : uniq[keep].owner`
- ціна: ~7 хв з 10 хв другого проходу. Lint-знахідки (9) за `dev-plan/SKILL.md` § lint однаково повертаються planner, але це механічна правка на ~3 хв · точність: якби main loop не перехопив, гейт питав би людину «код каже інакше — що робимо?» про 6 фактів
- причина: правило «хибна передумова — це факт, його виправляє revise» застосовується ДО мерджера. Мерджер зводить її з копіями інших видів (hidden-decision тощо, `owner: person`), і правило «person, якщо хоч одна копія person» його перекриває. Вид лишається `false-premise` від `keep`, а власник стає людиною
- тип: bug
- урок: після мерджера хибна передумова знову належить planner. Вибір, який лишається після виправлення факту, revise повертає як Open question
- зміна: script · `.claude/workflows/plan-panel.js` § Critique — після блоку мерджера (`uniq = out` … `log('⚠ the merger died …')`), перед triage; історія → `.claude/rationale/plan-panel.md` § L-<nnn>
  ```js
  // the merger's «person when any copy is» must not undo the rule above: a refuted premise is a fact the revise corrects (L-<nnn>)
  for (const g of uniq) if (g.kind === 'false-premise') g.owner = 'planner'
  ```
- спрацювало б: так. Усі 6 мали `kind: false-premise` після мерджа, тож потрапили б у `plannerGaps` → revise, який і так запускається. Другий прохід лишився б тільки для 9 lint-знахідок
- повторюється: вперше для цього файла; суміжна зона `.claude/agents/planner.md` — 8× (ISTL-7684, ISTL-7689, ISTL-7706, ISTL-7793)
- існуючий урок: немає (L-037 — питання критика «що запускається раніше», інша частина того ж файла)

## Тертя 3 · system · `.claude/workflows/implement-flow.js` · Red-стадія не назвала spec-author файл AC5, якого бракувало, і він написав лише `own`-спек
- що сталось: `ac-specs.ts` надрукував `AC5 !lead-detail.component.spec.ts`, але skill передає воркфлоу лише рядки `own` (verbatim) і прапор `red: true` для AC5. У промпті явно названо один файл, `notice.component.spec.ts`, тож spec-author вирішив, що lead-detail «outside this task». Зупинка Red → гейт «Повторити» → новий запуск воркфлоу
- доказ: структурований вивід spec-author — «fe-check ac 5 not run: it stops on «spec missing» for lead-detail.component.spec.ts, an AC5 spec outside this task» · аргументи запуску (f127678e:654) — `"own": ["own\t!src/app/shared/components/notices/notice/notice.component.spec.ts…"]`, `{"n": 5, … "red": true, "fix": []}`; у промпті Red слова `lead-detail` немає · `state.md` — «note: implement stopped — red: spec-author wrote notice.component.spec.ts only; lead-detail.component.spec.ts (5 AC5 scenarios) missing»
- ціна: ~4 хв (зупинка 10:48:47, людина на гейті 10:48:52–10:50:52, повторний запуск і перечитування контексту)
- причина: асиметрія контракту `dev-implement/SKILL.md` § 2. Для `own` рядки ac-specs ідуть у промпт, а для критерію лише булевий `red`. Агент визначає свій обсяг за явним переліком
- тип: gap
- урок: Red-стадія отримує поіменно кожен unit-рядок без тесту (`!`/`?` з ac-specs) кожного критерію, не лише рядки `own`
- зміна: script · `.claude/workflows/implement-flow.js` § Red + `.claude/skills/dev-implement/SKILL.md` § 2 (аргумент `own` замінено на `missing`) · −40 B у skill
  ```diff
  # skills/dev-implement/SKILL.md § 2
  -  retry: <a retry round>, own: [<each `own\t!…` / `own\t?…` ac-specs line — unit rows under no criterion, no test yet>],
  +  retry: <a retry round>, missing: [<every `!` / `?` ac-specs line, `own` included>],
  # workflows/implement-flow.js
  -const ownRed = Array.isArray(A.own) ? A.own : []
  +const missingOf = p => (A.missing || A.own || []).filter(l => l.startsWith(p))
  +const ownRed = missingOf('own\t')
  @@ Red prompt, after «…no change to an existing test. »
  +      (scenAcs.some(a => missingOf(`AC${a.n}\t`).length) ? `Every line below is yours — write each file / block:\n` +
  +        `${scenAcs.flatMap(a => missingOf(`AC${a.n}\t`)).join('\n')}\n` : '') +
  ```
- спрацювало б: так. Рядок `AC5\t!…/lead-detail/lead-detail.component.spec.ts\tnot in the worktree` потрапив би в промпт як «yours», і обидва файли були б написані за один Red. Повтор і гейт не знадобилися б
- повторюється: вперше для цього механізму; суміжна `.claude/skills/dev-implement/SKILL.md` — 3× (ISTL-7691, ISTL-7706, ISTL-7787)
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/lib/ac-specs.ts` · регресійні тести фікс-раунду лягли в спеки поза spec map AC5, тож red-proof дав UNPROVEN, а сценарії дописували на гейті
- що сталось: фікс-пункт `#undefined` стосувався `leads-filters.component.html:748` і `comping-service.component.html:3`. Spec-author слушно поклав тести в спеки цих компонентів, але промпт Red велить «Add them to the spec files the spec map gives the item's criterion». У spec map AC5 є лише notice і lead-detail, тому `fe-check ac 5` їх не запускав, а `red-proof.sh --regression` сказав «its spec files gained no test since the base». На гейті рев'ю окремий диспут «Дописати 2 сценарії». Повторний red-proof уже не знайшов base, бо фікс-раунд закрито і мітка стала `r2+`
- доказ: `specs.red.md` round 3 — «Neither file is in the AC5 spec map, so `fe-check ac 5` does not run them … they were run red via `fe-check test`» · транскрипт f127678e:1056 — «🔴 AC5 its spec files gained no test since the base — no regression test was written | UNPROVEN: AC5» · `state.md` — «note: review gate: unit-red — Дописати 2 сценарії … red-proof --regression has no base for r2+»
- ціна: ~4 хв (диспут на гейті 11:47:56–11:53:40 разом із запуском, правка scenarios.md і повторні прогони) · точність: червоний прогін leads-filters на старому коді не записано скриптом; доказ — лише розповідь агента
- причина: контракт 559503f (з'явився за день до раунду) прив'язує доказ регресії до spec map критерію. Баг же живе в компоненті, якого в мапі немає. Промпт вимагає неможливого розміщення, а сумлінне правильне розміщення скрипт не бачить
- тип: gap
- урок: у відкритому фікс-раунді спек-файли критерію — це spec map ∪ спеки-сусіди файлів, які називають його пункти
- зміна: script · `.claude/scripts/lib/ac-specs.ts` — після рядків spec map; історія → `.claude/rationale/ac-specs.md` § L-<nnn>
  ```ts
  // an open fix round's item is tested where its bug lives: the sibling spec of every file it names belongs to its criterion (L-<nnn>)
  const fix = read('fix-list.md'); const open = fix.split(/^## round /m).pop() ?? ''; const said = new Set<string>()
  if (fix && !/^closed:/m.test(open)) for (const m of open.matchAll(/^- (AC\d+) · (.*)$/gm)) {
    for (const f of m[2].matchAll(/`(?:[\w./-]*\/)?([\w.-]+)\.(html|scss|ts)(?::\d+)?`/g)) {
      const base = f[1].endsWith('.spec') ? `${f[1]}.ts` : `${f[1]}.spec.ts`   // x.component.html → x.component.spec.ts
      const hit = byBase.get(base); const line = hit?.length === 1 ? `${m[1]}\t${hit[0]}` : `${m[1]}\t!${base}\tfix-round regression test — not written yet`
      if (!said.has(line) && !printed.has(line)) { said.add(line); console.log(line) }   // printed: a Set of the spec-map lines this file printed above
    }
  }
  ```
- спрацювало б: так. Обидва файли названо в бектиках у рядку пункту AC5 (`leads-filters.component.html:748`, `comping-service.component.html:3`). `ac 5` запустив би їхні спеки на «base + тести», red-proof записав би червоний прогін і довів би AC5 без диспуту на гейті. `comping-service.component.spec.ts` (новий) прийшов би в Red як `!` — це заразом підстава для тертя 3
- повторюється: вперше (механізм регресійних тестів з 559503f, перший фікс-раунд на ньому)
- існуючий урок: немає

## Тертя 5 · system · `.claude/scripts/e2e.sh` · збережений логін :4203 мертвий (11 днів, 401 на refresh), тож перший прохід verify дав PARTIAL на 6 рядках
- що сталось: verify раунду 1 завантажив `.claude/browser/.state/localhost-4203/*.json` від 2026-10-09: токен є, але `POST /api/auth/token` → 401, і будь-який маршрут веде на `/auth/signup`. 6 рядків лишились ⏳, гейт рев'ю вирішував на 12/22. Main loop попросив людину залогінитись. Лише verify фікс-раунду сам переніс живий стан з :4207 (збережений того ж ранку)
- доказ: `verify.md:33` — «Збережені логіни … localhost-4203/{wholesaler,admin,company-owner}.json мертві (від 2026-10-09): `state-load` → токен є, але `POST /api/auth/token` → 401» · `verify.md:80` — «збережений стан :4207 перенесено на :4203 (заміна origin), `POST /api/auth/token` → 200» · `e2e.sh doctor --key` о 11:03:29 — «ready to run»
- ціна: ~3 хв агента на спроби логіну і зайвий крок людини · точність: гейт раунду 1 на 12/22. Без фікс-раунду, який стався з інших причин, знадобився б окремий повтор verify (~5 хв)
- причина: живість логіна перевіряють три місця, і кожне по-своєму. `perf.sh` переносить стан лише коли файлу немає, `cdt-prep.sh` дивиться тільки `exp`, у verify — лише рецепт у промпті. TTL токена 720 год, тож перевірка `exp` цей відкликаний на сервері токен не зловила б. Його показує лише landing: маршрут не на `/auth/*`. `e2e.sh doctor --key`, який `/dev-review` § 1 запускає перед verify, логінів не перевіряє взагалі
- тип: gap
- урок: перед verify скрипт перевіряє, що збережений логін порту відкриває застосунок (landing не на `/auth/*`), і замінює мертвий найсвіжішим живим з іншого порту
- зміна: script · `.claude/scripts/e2e.sh` § cmd_doctor (гілка з KEY, після рядка `serve`) — рядок `login` на кожну роль порту; історія → `.claude/rationale/e2e.md` § L-<nnn>. ▲ `e2e.sh` зараз змінений паралельною сесією — правити поверх її версії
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
- спрацювало б: так. Doctor запускався о 11:03:29, до verify (11:06:15). Landing зі станом :4203 потрапив би на `/auth/signup`, а стан :4207 від 10:37 був живий (verify раунду 2: «→ 200»). Його перенесли б, і verify раунду 1 пройшов би всі 22 рядки
- повторюється: ISTL-7706 (304a7ff: `perf.sh` порівнював `/leads` зі сторінкою signup через мертвий логін); зона `.claude/agents/verify.md` — 3× (ISTL-7706, ISTL-7711, ISTL-7793)
- існуючий урок: немає (304a7ff закрив це лише для `perf.sh` і `cdt-prep.sh`)

## Тертя 6 · system · `.claude/scripts/history.py` · кеш, лишений після мержу («тікет іде далі»), зберіг артефакти раунду 1, і їх бачив раунд 2
- що сталось: spec-sync на гілці «Застосувати, лишити» не архівує і не прибирає нічого: `verify.md`, `review.md`, `fix-list.md`, `specs.red/`, `spec-tamper.md`, `review-bundle/`, `perf/` раунду 1 лишились у `work/ISTL-7708/`. Main loop сам запустив `history.sh archive` на старті plan. На план-гейті `ac-status` дав `FINDINGS=31`: 11 «unjudged» і галочки «✓ AC1 вже так» з рядків verify раунду 1. Перед Implement main loop вручну переніс 9 файлів у scratchpad (f127678e:555), бо старий `specs.red/.meta` зробив би `frozen: true`
- доказ: транскрипт f127678e:414 — «🟠 unjudged: сценарій «No module import of SvgIconsModule remains» (check) без рядка в останньому раунді verify.md … FINDINGS=31» · f127678e:555 — `mv specs.red specs.red.md spec-tamper.md verify.md review.md review-bundle fix-list.md e2e-known-red.txt session-trace.md $D/` · `dev-spec-sync/SKILL.md:118` — «going on → `… line "note: spec-sync: cache kept — ticket goes on"`» (без архіву)
- ціна: ~2 хв (ручний архів і перенесення, розбір шуму на план-гейті) · точність: план-гейт показав AC1/AC3 «вже так» за доказами іншого раунду. Без ручного перенесення Red побудувався б на замороженому наборі раунду 1
- причина: розрив циклу «тікет іде далі після мержу». Кожен скрипт читає фіксовані шляхи `work/<KEY>/verify.md` тощо, а жоден крок не відділяє доказ відвантаженого раунду від наступного
- тип: gap
- урок: коли кеш лишається після мержу, доказ відвантаженого раунду архівується і йде з `work/<KEY>/` до того, як почнеться наступний раунд
- зміна: script · `.claude/scripts/history.py` § cmd_archive (`--rotate`) + `.claude/skills/dev-spec-sync/SKILL.md` § 5 (рядок про збережений кеш) · −43 B у skill
  ```python
  # round-scoped evidence a kept cache must not show the next round (ac-status, spec-tamper, red-proof read these paths) (L-<nnn>)
  ROUND_SCOPED = ["verify.md", "review.md", "fix-list.md", "specs.red.md", "specs.red", "spec-tamper.md", "review-bundle",
                  "check.md", "ac-runs.md", "implement-base", "e2e-known-red.txt", "perf", "session-trace.md", "design-feedback.md"]
  # in cmd_archive: rotate = flag(args, "--rotate") next to --any; after tmp.rename(target), before the ARCHIVED line:
      if rotate:
          park = wd / f".{target.name}"; park.mkdir(exist_ok=True)
          moved = [p for p in ROUND_SCOPED if (wd / p).exists()]
          for p in moved: shutil.move(str(wd / p), str(park / p))
          print(f"ROTATED: {len(moved)} → work/{key}/{park.name}/")
  ```
  ```diff
  # skills/dev-spec-sync/SKILL.md § 5
  -     повернення — це delta refetch на тому ж порту`, CLAUDE.md § Four load-bearing rules 2) → steps 6–7, SKIP
  +     повернення — це delta refetch на тому ж порту`) → steps 6–7, SKIP
  -   Record the kept cache: going on → `… line "note: spec-sync: cache kept — ticket goes on"` (a later
  -   `/dev-spec-sync <KEY>` leaves it alone); not going on → `… line "note: spec-sync: cleanup kept by user"` (the next
  +   Record the kept cache: going on → `history.sh archive <KEY> --rotate`, then `… line "note: spec-sync: cache kept —
  +   ticket goes on"`; not going on → `… line "note: spec-sync: cleanup kept by user"` (the next
  ```
- спрацювало б: так. Spec-sync о 09:56:56 пішов саме цією гілкою («Застосувати, лишити»). Plan о 09:58 стартував би з чистим `work/` без 31 знахідки і без ручного перенесення
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- `merge-to-dev.sh --verify` не пустив у dev червоне дерево. Він зловив дрейф dev (`getLeadSourceLabels` у компоненті, якого не знав фейк нового тесту): «🔴 unit suite RED on the merged tree» (f127678e:1637). Потім відмовився пушити збірку на старому dev: «NEEDS-DECISION: origin/dev advanced since this merge was built (0d29c80bdd1a → 252ffa4c7ba7)». Після перезбирання: «Tests 2437 passed · scripts/check-icons.mjs: clean». L-032 з ретро 1 спрацював на першому ж мержі
- План-критик знайшов 6 хибних передумов з доказами з git ще до коду (`984b3c1bf [ISTL-7711] … delete unreachable components`; `<symbol id="bedrooms" … viewBox="0 0 17.5 13.75">` у живому filters-more). Без цього гілка не скомпілювалася б (premium-welcome) або тихо змінила б іконки More Filters
- Запасна перевірка `/dev-plan` «Unsynced shipped round» відмовилась писати новий `scenarios.md` поверх неперенесеної дельти раунду 1 (f127678e:215) і повела в spec-sync

## Без уроку
- `/dev-research` D9 запропонував `Далі → /dev-plan` замість `Спершу спек → /dev-spec-sync`, хоча правило є (`dev-research/SKILL.md:279–281`). ~30 с: механічну відмову зробив `/dev-plan`, запасна перевірка спрацювала. Окреме правило не потрібне
- `review-bundle.sh … origin/main` дав 196 файлів разом з раундом 1, що вже в dev. Main loop перезібрав від `HEAD` (30 файлів), ~1 хв. Той самий клас, що L-009 (діапазон гілки, вже змерженої в dev) в `ac-ledger.ts`. Якщо повториться, `review-bundle.sh` бере за базу останній коміт гілки, що вже в `origin/dev`
- spec-sync r1: 3 e2e id лишились у Spec map, хоча людина тримає тести локально. Скрипт сам попередив, правка на ~1 хв. Відповідь «лишити локально» звучала в тікеті 4 рази (review r1, push r1, spec-sync, push r2). Це стале рішення людини, гейт спитав чесно
- Spec-author вписав у `notice.component.spec.ts` `querySelector('app-svg-icons')).toBeNull()`, а саме ця строка зламала ★-grep AC5. Main loop помітив це вже на `implement done` («drift: … AC5 grep ★ prints 1 not 0»), рев'ю зробило з цього блокер. Фікс поїхав у фікс-раунд, який однаково був (#undefined, AC11), ~2 хв зверху. Той самий клас, що тертя 3 ретро 1: `check`-рядки ★ ганяє лише verify після implement. Окремий скрипт тут зекономив би лише знахідку рев'ю, а не раунд
- 49 хв на гейті мержу (13:36:42 → 14:25:28), за цей час dev посунувся (ISTL-7834), і мерж перезібрали (~2 хв). Це час людини, OS повела себе правильно
- E62 (planner шукав `e2e-tests/test-id-registry.json`) і ENOENT `check-icons.mjs` з кореня воркспейсу (f127678e:1703): наступний виклик виправив, людина не втручалась. Це шум
