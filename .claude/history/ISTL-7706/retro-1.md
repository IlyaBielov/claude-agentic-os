---
key: ISTL-7706
retro: 1
kind: session
round: live
date: 2026-10-14T14:53:39+03:00
sessions: 14
lost: 108
---
# ISTL-7706 · ретро сесії 1 — AC7 відклали на хибній підставі й повернули другим колом перед push; рев'ю зловило зламаний KPI дашборду

## Як пройшло
- шлях: research → workspace → plan → specs → (10-13, база поїхала на +74) research → specs ×2 → implement → verify ×3 → review → implement → verify → review → implement → verify → review (стоп) → (10-14, AC7) plan → specs → implement → verify → review → implement → verify → review → push → impact. Разом plan ×2 · specs ×3 · implement ×5 · verify ×7 · review ×5
- час: робота ~3:53 · чекання на людину ~0:42 · втрачено на тертя ~108 хв
- точність: AC7 мало піти в PR невиконаним, людина помітила це сама перед push. На `/leads` план уже обрізав AC7 через «розбіжність» лічильників, хоча хибним виявився `totalDocs` списку (застарілий індекс), а не count. Зміна спільного `OrdersService.getCount` зламала KPI адмін-дашборду, це зловило лише рев'ю раунду 4. AC8 у панелі й `ac-status` досі відкритий, хоча lint і сьют зелені

## Тертя 1 · system · `.claude/agents/planner.md` · План двічі радив урізати AC на непідтвердженій підставі: AC7 «на потім», `/leads` «лишається на limit-1»
- що сталось: 2026-10-08 planner сам знайшов, що `POST /leads/count` і `GET /orders/count` існують. Тобто «крок заблокований BE» з тікету не тримався. Попри це гейт рекомендував «Лишити на потім» (E13, `8e7dd46c:388`), і AC7 повернувся 10-14 окремим колом plan → specs → implement → verify → review, після ребейзу. 10-14 гілка Open question 2 заздалегідь вирішила: «нерівні → `/leads` лишає limit-1». Проба 648 ≠ 693 цю гілку спрацювала, і сценарії `/leads` прибрали. Людина двічі перепитала (E69 «Що значить /leads лишається на limit-1???», потім «Давай все зробимо правильно»). Тоді з'ясувалось, що застарілий індекс search-service — це `totalDocs` (644 реальних документи, а звіт каже 693), тож правильне число якраз count. Сценарії відновили, один spec-author убили посеред роботи
- доказ: `session-trace.md` E13 / `8e7dd46c:388` — «Але POST /leads/count і GET /orders/count уже є в ispeedtolead-be, а на FE є getCount… "Лишити на потім" — Рекомендую: зараз робимо кроки 1–2, а крок 3 пізніше» · `plan.md` § Open questions — «unequal → ship the switch on `/my-leads` only, `/leads` keeps the limit-1 probe this round» · `state.md` — «note: plan gate: Паритет — probe 2026-10-14: /leads/count 648 vs totalDocs 693 (wholesaler) → /leads keeps limit-1» · `plan.md` § Parity probe — «So the index is stale… The count (648) is the closer number»
- ціна: ~35 хв · другий цикл на 10-14 замість кроку в раунді 1: повторний план 17 хв із перечитуванням усього контексту, повний verify-раунд 6 на 19 хв після ребейзу, окреме рев'ю (власної роботи AC7 сюди не зараховано, лише накладні ~25 хв). Плюс відкат і відновлення сценаріїв `/leads` на certify, убитий spec-author і два уточнення людини (~10 хв). Втрата точності: без питання людини AC7 пішов би в PR невиконаним
- причина: рекомендацію Open question planner бере з попереднього рішення: user-context research-гейту «крок 3… заблокований BE». Що підставу спростовано, він записав як факт, але рекомендацію не перевернув. Гілка «якщо не рівні» так само вирішувала скоуп за самим фактом розбіжності і не питала, яка зі сторін неправильна. Обидва рази безпечним дефолтом вважалось урізання AC. Селектор назвав наслідок жаргоном («limit-1»), тож людина не побачила, що половина AC7 випадає
- урок: урізання AC ніколи не дефолт на непідтвердженій підставі: спростована підстава → рекомендувати AC у цьому раунді з ціною відкладання; розбіжність вимірювань → спершу діагностика, яка сторона хибна
- зміна: agent · `.claude/agents/planner.md` § Output template — абзац під `### Open questions`
  ```
  (a scope cut is never the default answer to a premise nobody proved. When the plan disproves the
  premise a deferral rested on — a «blocked by BE» endpoint that already exists, a «dead» component that
  renders — the question re-asks it with the ticket's AC IN this round recommended, and states what
  deferring costs: a second plan → verify → review cycle on the same branch before push. When a
  measurement decides scope — two numbers that should match and do not — the branch first names how to
  tell which side is wrong (page the list to its end, count in the source of truth) and recommends the
  cut only once the AC's own side is proven right. Say the consequence in the person's words: «AC7 on
  /leads is not done this round», not «/leads keeps limit-1». ISTL-7706: «Крок 3 — Лишити на потім» was
  recommended after POST /leads/count was found, and «unequal → /leads keeps limit-1» dropped /leads
  although the list's totalDocs was the stale number.)
  ```
- спрацювало б: так. 10-08 рекомендацією було б «Розблокувати зараз», бо питання саме так і було сформульоване: «На Research ми вважали…, але… вже є». AC7 тоді зробили б у раунді 1. 10-14 гілка «нерівні» спершу послала б проходити список до кінця, тобто на той крок, який і знайшов 644 vs 693
- повторюється: ISTL-7684, ISTL-7793 (той самий файл)
- існуючий урок: L-007 (Risks → Open questions з рекомендацією) — каже, ДЕ ставити вибір, але не ЩО рекомендувати, коли підставу спростовано; цей випадок він не покриває

## Тертя 2 · system · `.claude/agents/verify.md` · Verify ставив 🟤 «shared-data write» там, де мок доводив рядок, і людині довелося просити двічі
- що сталось: раунд 1 (10-13) пропустив три рядки: баланс після покупки, події через fallback на polling і один refetch на подію після трьох візитів. Причина в усіх «shared-data write: purchase / event trigger». На гейті людина обрала «Перевірю сам» (E35), потім передумала: «Спробуй це протестити сам» (E36). Раунд 2 провів події, впорснувши `42["issues/new",…]` у polling GET. Баланс знову 🟤, аж поки людина не обрала «Домокати /payment» (E37) і раунд 3 не зробив `page.route` на `POST /payment` + `/auth/token`
- доказ: `verify.md` раунд 1 — «🟤 … Balance refreshes after buying a lead — SKIPPED (shared-data write: purchase)» · «🟤 Fallback once · Blocked websocket still delivers events — SKIPPED (shared-data write: event trigger)» · раунд 2 — «PASS (mocked event, real polling connection)» · раунд 3 — «PASS (mocked payment): … POST /api/payment (exact path) fulfilled with a 200»
- ціна: ~20 хв · verify-раунди 2–3 (10:31:57 → 10:55:17, ~23 хв) мінус ~5 хв, яких мок коштував би в раунді 1, плюс чекання, поки людина писала інструкцію
- причина: у `agents/verify.md` є «DB strictly READ-ONLY» і «Silent no-op triage», але нема кроку «спершу замокати відповідь або подію». Тож заборону писати в БД агент читає як «рядок недосяжний». Сам прийом (мок FE замість запису на stl-dev) уже був у пам'яті людини, але не в інструкції агента
- урок: рядок, Then якого потребує запису чи події, яку агенту не можна спричинити, спершу пробують через мок мережі (`page.route` на відповідь після запису, впорснута подія на транспорті); 🟤 лише коли мок не дістає до Then
- зміна: agent · `.claude/agents/verify.md` § (правила перед Do) — новий пункт після «Silent no-op triage»
  ```
  - **Mock before you skip.** A row whose Then needs a write or an event you may not cause (a purchase,
    a socket event only a second account sends) is not 🟤 yet: arm `page.route` on the response that
    follows the write (`POST /payment` → 200, then the `/auth/token` it triggers rewritten) or inject the
    event on the transport (`42["<event>",[…]]` on a polling GET with the websocket blocked), and judge
    the FE's reaction as `PASS (mocked <what>)` — the mock is the input, the FE's behavior is what you
    prove. 🟤 only when no mock reaches the Then; name what is missing. ISTL-7706: three rows skipped as
    «shared-data write» in round 1 passed with exactly these mocks in rounds 2–3, after the person asked.
  ```
- спрацювало б: так. Обидва моки, якими пройшли раунди 2–3, саме ті, що описані в пункті. Раунд 1 закрив би всі три рядки, і раундів 2–3 не було б
- повторюється: ISTL-7793 (той самий файл)
- існуючий урок: немає

## Тертя 3 · system · `.claude/agents/planner.md` · Поведінку спільного методу змінили без переліку його викликів, і 🔴 KPI дашборду знайшло лише рев'ю раунду 4
- що сталось: крок 11 плану пустив `date_start` / `date_end` у `OrdersService.getCount` через `dateTimezone()` заради проби `/my-leads`. Адмін-дашборд викликає той самий метод із рядком цифр (`nyDayStart(30).toString()`), звідти `NaN` → CastError на BE → KPI «Orders last month» мовчки 0 для кожного адміна. Сценаріїв і специ на цей виклик не було. Перелік викликів у main loop (E65) теж повернувся порожнім, бо `claude-db.sh uses getCount` відповів «nothing references it»
- доказ: `plan.md` § Steps 11 — «`getAll` appends `page`/`limit`/sort on top of it, `getCount` uses it as-is… no behavior change for `getAll`» (про `getCount` і його чужих викликачів нічого) · `review.md` раунд 4 — «🔴 … the admin dashboard KPI «Orders last month» (`pages/admin/dashboard/dashboard-widgets.ts:430-438`) passes `date_start: nyDayStart(30).toString()` — a digit string → … `date_start=NaN`» · `session-trace.md` E65 — «'getCount' is not declared in origin/main and nothing references it»
- ціна: ~20 хв · раунд виправлень 3: рев'ю r4 готове 14:09:21 → implement → verify r7 → рев'ю r5 готове 14:29:15. Втрата точності: без рев'ю регресія дашборду пішла б у dev
- причина: у planner § Do 2 «Removal inventory» перелічує викликачів лише для видаленого чи послабленого. Для ЗМІНЕНОЇ поведінки існуючого експортованого методу такого кроку нема. Planner перелічив тих, хто викликає `setPendingCount`, а не тих, хто викликає `getCount`. Інструмент, яким main loop шукав викликачів, на методі класу дає хибне «ніхто»
- урок: коли план змінює, що існуючий спільний метод шле чи повертає, кожен його виклик на origin/main отримує рядок (той самий вхід проходить як був), або зміна вмикається лише для нового виклику
- зміна: agent · `.claude/agents/planner.md` § Do 2 — новий пункт після «Removal inventory»
  ```
     - **Changed shared method → every caller.** When the plan changes what an existing exported
       method sends or returns (a new param transform, a default, a dropped key), Grep every call site
       across `src/app` (`\.<method>\(`, then read the receiver — same-named methods on other services
       are not callers), not only the ones this ticket edits. Each caller either keeps its real argument
       passing unchanged (a `unit` row with that caller's input shape) or the change is opt-in for the new
       caller. `claude-db.sh uses` indexes exported symbols only; for a class method trust a Grep.
       ISTL-7706: `OrdersService.getCount` got the `dateTimezone` shift for the `/my-leads` probe; the
       admin dashboard KPI passes a digit-string `date_start` → `NaN` → KPI 0, caught only at review round 4.
  ```
- спрацювало б: так. Grep `\.getCount\(` по `src/app` показує `dashboard-widgets.ts:133/199/235/432` поруч із `my-leads`, і пункт вимагає або рядок з їхнім входом (рядок цифр), або opt-in. Саме цей opt-in (`{ shiftDates: true }`) і став фіксом раунду 3
- повторюється: ISTL-7684, ISTL-7793 (той самий файл)
- існуючий урок: L-004 — інвентаризує лише видалене чи послаблене (opt-out inputs, guards), а не змінену поведінку спільного методу, тож не спрацював

## Тертя 4 · system · `.claude/skills/dev-hud/hooks/criteria.ts` · Парсер AC показує як «розбіжності» те, що ще не могло бути зроблене, а AC8 не ставить ніколи
- що сталось: на certify 10-14 панель `/dev-hud` показала «⚠ розбіжностей 5». Два з п'яти справжні: наші `verify·manual` під-критерії без тесту. Решта «сценарій … без рядка в останньому раунді verify.md» стосується сценаріїв AC7, яким verify-раунд ще й не міг дати рядка. Людина прочитала все як дефекти (E68 «Треба поправити розбіжності», потім «Треба поправити AC бо в нас ⚠ розбіжностей 4»). Окремо AC8 «lint і тести зелені» (доля `every commit`) лишився відкритим після зеленого push. Людина спитала «Чому це не відмічено lint і тести зелені?»
- доказ: `session-trace.md` E68 — «⚠ розбіжностей 5… сценарій «Personal account fires one count request and no one-document list» (e2e) без рядка в останн…» · `state.md` — «note: retro: AC8 (every commit) never ticks — criteria.ts:528 sets every-fate to open; user: through retro» · `criteria.ts:528` — «fate === 'every' ? 'open'»
- ціна: ~8 хв · два уточнення людини й пояснення main loop на certify, питання про AC8 після impact. Втрата точності: панель і `ac-status` кажуть «AC8 відкритий» про виконаний критерій, а хибні «розбіжності» привчають ігнорувати справжні
- причина: `acLint` рахує `unjudged` щодо останнього verify-раунду і не дивиться, чи той раунд був ПІСЛЯ останнього плану. Для долі `every` гілка `base` не має жодного доказу, тож завжди `open`, хоча `ship done` можливий лише після lint-parity і зеленого повного сьюту
- урок: парсер AC судить критерій лише доказом, який на цьому кроці може існувати: `unjudged` тільки коли verify-раунд почався після останнього плану; `every commit` ставиться за `ship done`, після якого не починався implement
- зміна: script · `.claude/skills/dev-hud/hooks/criteria.ts` — `criteria()` рядок 528 + новий хелпер; `acLint` цикл `unjudged`
  ```ts
  // next to unitGreen:
  /** `every commit` (lint · tests green) holds once /dev-push shipped the current code — it pushes only
   *  after lint-parity and a green full suite; an implement round after the ship re-opens it. */
  export const shippedGreen = (stateMd: string) => {
    const lines = stateMd.split('\n')
    const lastOf = (re: RegExp) => lines.reduce((at, l, i) => (re.test(l) ? i : at), -1)
    const ship = lastOf(/^ship done\b/)
    return ship !== -1 && ship > lastOf(/^implement started\b/)
  }
  // criteria(), beside isUnitGreen:
  const isShippedGreen = shippedGreen(docs.state ?? '')
  // line 528:
  const base: AcState = fate === 'already' || (fate === 'every' && isShippedGreen) ? 'pass' : map.length === 0 || fate === 'every' ? 'open' : 'uncovered'
  // acLint, before the `unjudged` loop — a scenario the plan added after the newest verify round cannot
  // have a row yet; only a verify round begun after the latest plan leaves one unjudged:
  const stateLines = (docs.state ?? '').split('\n')
  const lastAt = (re: RegExp) => stateLines.reduce((a, l, i) => (re.test(l) ? i : a), -1)
  const isVerifyAfterPlan = docs.state === undefined || lastAt(/^verify (started|done)\b/) > lastAt(/^plan done\b/)
  for (const m of map) {
    if (m.route === 'unit' || exact.has(scenarioKey(m.name)) || !isVerifyAfterPlan) continue
  ```
- спрацювало б: так. 13:28 10-14: останній `plan done` 13:22 стоїть пізніше за останній `verify done` (10-13), тож панель показала б лише дві справжні знахідки `no-test`. Після `ship done` 14:36 без пізнішого `implement started` AC8 був би ✓
- повторюється: вперше
- існуючий урок: немає

## Тертя 5 · system · `.claude/scripts/lib/ac-ledger.ts` · Після ребейзу на origin/main леджер вимагав повний verify-раунд через файли, які змінив main, а не тікет
- що сталось: гілку перебазували на origin/main d53170f17, а зміни раунду 1 лишились незакоміченими. `ac-ledger.sh open` порівнює дерево раунду 5 із поточним через `diff-tree`, тому кожен файл, який main змінив за ці дні (CI, `package.json`), став «changed file in no scenario's Files» і повним раундом. Main loop виніс 6 рядків раунду 1 власним судженням через `--carry`, людина це прийняла на гейті
- доказ: `verify.md` раунд 6 — «opened by ac-ledger.sh: drive 9 · carry 6 · skipped 1» · `ac-ledger.ts:75` — «git('diff-tree', '-r', '--name-only', from, tree)» (без фільтра на власний диф тікету) · `ac-ledger.ts:142` — «changed file in no scenario's Files»
- ціна: ~5 хв · судження main loop і питання на гейті. Втрата точності: перенесення рядків руками обходить ту саму перевірку файлів, заради якої існує леджер
- причина: `changedSince` бере весь диф між деревами, а ребейз підсовує під суджене дерево нову базу. Файл, який змінив лише main, не є змінкою тікету
- урок: після ребейзу рядок перепроганяють лише через файли власного дифу тікету (merge-base → дерево), а не через усе, що приніс main
- зміна: script · `.claude/scripts/lib/ac-ledger.ts` § changedSince — перетнути з власним дифом тікету
  ```ts
  // a rebase moves origin/main under a judged round's tree: a file only main changed is not the ticket's
  // change and never re-drives a row — keep the files the ticket's own diff (merge-base → tree) touches
  let own: Set<string> | null | undefined
  const ownFiles = (): Set<string> | null => {
    if (own === undefined) {
      try { own = new Set(git('diff-tree', '-r', '--name-only', git('merge-base', 'origin/main', 'HEAD').trim(), tree).split('\n').filter(f => f !== '')) }
      catch { own = null }
    }
    return own
  }
  // in changedSince:
      const mine = ownFiles()
      diffCache.set(from, git('diff-tree', '-r', '--name-only', from, tree).split('\n')
        .filter(f => f !== '' && !/\.spec\.ts$|\.md$/.test(f) && (mine === null || mine.has(f))))
  ```
- спрацювало б: так. Файли CI і `package.json` з main не входять у `merge-base(origin/main) → tree` тікету, тож повного раунду не було б. Рядки раунду 1 перенеслися б за файлами, а не руками
- повторюється: ISTL-7793 (той самий файл)
- існуючий урок: L-009 — правив лише режим `unmapped` (range `origin/dev..HEAD` для повторно змерженої гілки). Рішення раунду (`changedSince` → `full`) лишилось diff-tree від дерева раунду, а ребейз на main він не покриває

## Тертя 6 · system · `.claude/scripts/claude-db.sh` · `uses` на методі класу відповідає «нічого не посилається», хоча викликів вісім
- що сталось: на вході в план раунду 2 (E65) main loop запитав `claude-db.sh uses getCount`, щоб перелічити викликачів для Index планувальника. Скрипт відповів, що `getCount` не оголошено в origin/main і на нього ніхто не посилається. На origin/main `.getCount(` викликається у `dashboard-widgets.ts` (×7), `settings-proxy-phones`, `affiliation.store`
- доказ: `session-trace.md` E65 — «# 'getCount' is not declared in origin/main and nothing references it — a typo, a third-party name, or new in this ticket» · `claude-db.sh:128` — той самий текст для будь-якого неіндексованого імені
- ціна: ~0 хв · точність: порожній перелік викликачів у Brief став однією з причин тертя 3
- причина: project.db індексує експортовані символи й ребра inject / import / template. Методи класів туди не потрапляють, а гілка «0 збігів» стверджує «ніхто», хоча мала б сказати «не знаю»
- урок: індекс, що не знає імені, не каже «ніхто не використовує»: для неіндексованого імені він показує текстові виклики на origin/main
- зміна: script · `.claude/scripts/claude-db.sh` § uses — fallback на `git grep` по origin/main замість хибного «нічого»
  ```bash
      if [ -z "$NM" ] && [ "$C" = 0 ]; then
        # not an indexed symbol — a class method never is: show its call sites on origin/main by text
        # instead of claiming nothing calls it (ISTL-7706: «getCount … nothing references it», 10 callers)
        FE=$(qs "SELECT value FROM meta WHERE key='fe_root'"); RX=$(IFS='|'; echo "${ALTS[*]}" | tr -d ' ')
        HITS=$([ -n "$FE" ] && git -C "$FE" grep -n -E "\.($RX)\(" origin/main -- 'src/**/*.ts' 2>/dev/null | grep -v '\.spec\.ts:' | head -60 || true)
        [ -n "$HITS" ] && { echo "# $L is not an indexed symbol (class methods are not) — call sites on origin/main by text; read each receiver:"; printf '%s\n' "$HITS"; exit 0; }
        echo "# $L is not declared in origin/main and nothing references it — a typo, a third-party name, or new in this ticket (grep the worktree)"; exit 0
      fi
  ```
- спрацювало б: так. Перевірено: `git -C <fe_root> grep -n -E '\.(getCount)\(' origin/main -- 'src/**/*.ts'` дає `dashboard-widgets.ts:432` (`ordersLastMonth`) серед інших. Лукап E65 і був тим переліком, який іде в Index планувальника
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- Панель рев'ю раунду 1 (8 агентів) знайшла крос-юзерний витік кешу провайдерів після SPA-logout. Verify цей шлях не проходив («Verify only covered a single user per full page load»). Фікс зробили в цьому ж тікеті, `LogoutService.clearSession()` → `clearCache()`
- Один reviewer на дельті AC7 (рев'ю раунду 4, ~5 хв) зловив 🔴 KPI дашборду до push, із точним failing input і способом фіксу, який раунд 3 і застосував
- `ac-ledger.sh` тримав повторні verify-раунди малими: раунд 3 «drive 2 · carry 9», раунд 5 і раунд 7 по ~5 хв. Implement-раунди на warm runner ішли 3–5 хв (13:37 → 13:42)

## Без уроку
- decision · ~10 хв — рев'ю раунду 2: людина обрала «Виправити» замість рекомендованого «Прийняти» і 4 нотатки (дві про коректність, JSDoc і порядок у спеку logout). Це її право за Loop budget, і рекомендація була правильна. Супутній дрібний збій: «Що фіксити» був multiSelect останнім питанням, і `phase-launch-guard.sh` прочитав відповідь як вільний текст (E47), повтор за 40 с
- tech · ~6 хв — 10-08 переповнений `/tmp` (E6–E9, вивід команд губився) і `kill` зависших docker compose на 3 хв (E10). Середовище, OS тут ні до чого
- tech · без оцінки — 10-08 чотири паралельні spec-author у холодних `tsc test` по 91–215 с і заблоковані `sleep 60` (E15–E19). Warm runner з 10-13 це вже закрив
- business · ~9 хв — 10-13 база поїхала на +74 коміти (очікування ISTL-7701), RED-специ filters-more та issues переписували на версії з main і certify пройшов удруге. Залежність від чужого тікета, рішення research-гейту
- system · ~2 хв — `dangerous-actions-blocker.sh` відмовив `git stash drop` власного бекап-стешу агента навіть після «Видалити» від людини (E88). Хук не читає останню репліку людини, як це робить для `--remote-dev`. Правити хук можна лише за прямими словами людини про хуки, тож тут лише фіксую
- system · ~2 хв — «ПРикріпи Дмитра для ревью»: у `.claude/team/team.json` нема GitHub-логінів, логін шукали через gh. Це дані ростера, а не правило: треба додати поле `github`, урок тут не потрібен
