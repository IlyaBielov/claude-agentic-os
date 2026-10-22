---
key: ISTL-7787
retro: 4
kind: session
round: live
date: 2026-10-22T09:34:09+03:00
sessions: 4
lost: 80
---
# ISTL-7787 · ретро сесії 4 — фікс R3 відвантажили за один день, але один дефект (Reset лишає `0`) пройшов чотири фікс-раунди: тричі його лікували «за часом», а e2e на нього написали так, що він обходить сам дефект

## Як пройшло
- шлях: research → plan → implement ×5 → review ×5 → push → merge. Фікс-раунди 2–5 усі по AC3 і всі про те саме поле: Reset або зовнішнє очищення лишає показаний `0`. Гейтів людини між ними не було: тричі `review gate: auto-fix`, один `typed /dev-implement`.
- час: робота ~3:14 · чекання на людину ~0:03 на гейтах (мерж свідомо відклали на ранок, це не враховано) · втрачено на тертя ~80 хв (з 87 хв implement r2–r5 і review r2–r5).
- точність: у e2e-PR тестів (https://github.com/iSpeedToLead/e2e-tests/pull/142, OPEN) Reset натискається з утриманням 250 мс. Коментар у коді пояснює це прибраним уже 200-мс «вікном луни». Тож шлях короткого кліку, на якому тричі падав фікс, жоден e2e не ловить. Цей шлях тримає лише unit-спек `filters-more` і ручна перевірка.
- обмеження: транскриптів за 14:53–17:30 немає. Усі сесії перезапустились о 17:30 (14:30Z), тому research, plan, implement r1–r2 і review r1 відновлено лише зі `state.md`, `fix-list.md`, `plan.md` і `plan-critic.md`.

## Тертя 1 · system · `.claude/scripts/fix-scope.sh` · три фікс-раунди поспіль розрізняли «луну власного коміту» і Reset за часом або порядком задач. У Chrome це не тримається, а jsdom цього не бачить
- що сталось: план лишив 200-мс `ECHO_WINDOW_MS` і змінив лише те, хто його оновлює. Review r1 знайшов, що Reset одразу з поля лишає `0`, і запропонував замінити вікно прапорцем, який знімається через `setTimeout(0)`. Verify r2 у Chrome показав, що короткий клік (≤30 мс) так само лишає `0`. Review r2 запропонував `afterNextRender` / `MessageChannel`, а review r3 знову побачив `0` у Chrome (0/5). Лише fix-list round 4 відійшов від рецензента: батько явно викликає `clearShownBounds()`. Кожен із цих раундів закривався зеленим jsdom-спеком. Крім того, тричі спрацьовувало «Спек застарів»: спеки попереднього раунду кодували попередню евристику.
- доказ: `plan.md:16` — «200-мс `ECHO_WINDOW_MS` як число (`filters-range.component.ts:250-251`) — змінюється лише те, ХТО його оновлює (крок 3)» · `fix-list.md` round 2 — «fix: stop telling the store echo from a reset by wall-clock time — e.g. an `awaitingEcho` flag set on commit and cleared on the next macrotask (`setTimeout(0)`)» · `fix-list.md` round 3 — «знімати `awaitingEcho` не таймером, а після власної луни коміту в тому ж таску (напр. `afterNextRender` …)» · `fix-list.md` round 4 — «departs (agent: два фікси за часом/порядком задач не втрималися в Chrome; явний скид від Reset не залежить від планувальника)» · `state.md` — «unit-red: UNPROVEN AC3 — the new filters-more Reset test is green on the base tree 48ffba1a too (jsdom does not reproduce Chrome's input-before-posted-task order)»
- ціна: ~50 хв. Основа: implement r2 8 + review r2 10 + implement r3 10 + review r3 3 + implement r4 25 + review r4 5 = 61 хв, мінус ~10 хв тертя 2 у тих самих раундах. Крім хвилин, це три переписування спеків (spec-tamper: `TAMPERED?` двічі, `PROVES-DEPENDENCY`).
- причина: `fix:` рецензента переходить у fix-list дослівно, і `fix-scope.sh` штовхає саме до цього: будь-який інший напрям вимагає `departs`. Таблиця `RULE_FIX` (L-044) перевіряє напрям фіксу лише на три заборонені патерни, і серед них немає розрізнення двох записувачів за часом. Технічний чинник: jsdom виконує задачі не в тому порядку, що Chrome (input раніше за posted task), тому RED-спек такого фіксу зелений і на зламаному дереві. Plan-critic помітив хибну передумову про «> 200 мс» (`plan-critic.md:16`), але запропонував латку в тій самій рамці: «unit з `vi.spyOn(Date,'now')`».
- тип: gap
- урок: якщо напрям фіксу розрізняє двох записувачів за часом або порядком задач, скрипт зупиняє його ще до раунду. Ініціатор має сигналізувати явно.
- зміна: script · `.claude/scripts/fix-scope.sh` § RULE_FIX — новий рядок таблиці. Історію покласти в `.claude/rationale/fix-scope.md` § L-046.
  ```bash
    $'setTimeout|MessageChannel|queueMicrotask|afterNextRender|Date\\.now|macro ?task|micro ?task|_WINDOW_MS|(same|next|later) (tick|task)|таск\trationale/fix-scope.md L-046 — telling two writers apart by time or task order fails where the browser runs input before posted tasks (jsdom does not): the initiator signals explicitly (a method the parent calls)'
  ```
- спрацювало б: так. Патерн перевірено на всіх 43 рядках `— fix:` у `work/*/fix-list.md` і `history/*/r*/fix-list.md`. Він ловить round 2 (`macrotask`, `setTimeout`, `later task`) і round 3 (`afterNextRender`, `таск`, `setTimeout`). Round 4 має `departs`, тож таблицю він пропускає. Єдиний чужий збіг: ISTL-7793 `afterNextRender`, теж фікс за планувальником. Уже на round 2 main loop записав би `departs (agent: … — явний clearShownBounds() з resetAll)`, тобто напрям, який спрацював у round 4. Це економить раунди 3–4, ~35 хв. Сам round 2 (вікно з плану) це не рятує.
- повторюється: `.claude/scripts/fix-scope.sh` — ISTL-7710, ISTL-7793
- існуючий урок: L-044 — та сама таблиця, але без цього рядка. До того ж її застосовано 2026-10-21 о 19:24, уже після останнього раунду (18:37), тож спрацювати вона не могла.

## Тертя 2 · system · `.claude/workflows/implement-flow.js` · implementer має проганяти `repro:` у власній сесії `-s=<KEY>-fix`, але вона стартує без логіну. У r3 repro не прогнали взагалі, і критик це пропустив
- що сталось: у r3 implementer відкрив :4208 гостем, repro не прогнав і чесно це написав. Impl-critic поставив `OK`, і MessageChannel-фікс пішов на review r3, де впав у Chrome. У r4 і r5 перша спроба знову без логіну, і критик відправив implementer на revise. У r5 implementer спершу шукав логін у станах :4201/:4202, тобто в чужому origin.
- доказ: `3ea2196a…/workflows/wf_28d17556-b2a.json` (implement r3) `fixed` — «Browser repro NOT run to the end: the page at :4208 opened, but the console showed errors and the logged-in All filters flow was not driven» · там само `critic.notes` — «The fix item's proof is its red-spec, and that is green, so this does not block» · `wf_b0fb5961-1f5.json` (r4) — «run in the already-logged-in session -s=ISTL-7787 because the fresh -fix session was not logged in» · `wf_4a11c62f-e1c.json` (r5) — «the saved playwright states (4201/4202 wholesaler, company-owner) are expired and the app boots as a guest on /auth/signup» · `state.md` — «critic: AC3 browser repro (click delay 0) not driven by the implementer — verify must»
- ціна: ~10 хв. Основа: review r3 (3 хв) разом із перезапуском implement, плюс два revise-проходи критика в r4/r5 (`AC3: critic found 1 gap(s) — one revise` у логах обох workflow), ~3 хв кожен.
- причина: `implementer.md:52` і `implement-flow.js:251` кажуть брати свою сесію `-s=<KEY>-fix`, але не кажуть, де взяти логін. Збережений стан verify лежить у `.claude/browser/.state/localhost-4208/` (від 16:28), а рецепт `state-load` є лише у `verify.md:119-130`. Правило «fixed only when that input / repro is clean» (`implement-flow.js:251`) перевіряє лише критик, тобто людиноподібний читач, і в r3 він його зважив проти зеленого спеку.
- тип: gap
- урок: якщо фікс-пункт має `repro:`, флоу дає implementer готовий логін для порту serve. Відповідь без виводу `playwright-cli` — це прогалина, а не PASS.
- зміна: script · `.claude/workflows/implement-flow.js` § Green (prompt FIX round + guard перед critique) · consolidate `.claude/agents/implementer.md:51-55`. Історію покласти в `.claude/rationale/impl-critic.md` § L-047. Баланс: −494 B у агенті, +~330 B у рядку промпту, разом ~−160 B.
  ```diff
  --- .claude/agents/implementer.md
  -- A `repro:` line is a verify command sequence with `expect:`: the item is fixed only when the repro is
  -  clean over EVERY route or state it names. Run it through your own session `playwright-cli -s=<KEY>-fix`
  -  (never the verify agent's `-s=<KEY>`; the dev server rebuilds in seconds — `goto` again before reading
  -  the console), close that session at the end, paste the final output in `fixed`. A fix that moves the
  -  defect to the next route is not fixed; never narrow the route list.
  --- .claude/workflows/implement-flow.js  (:250-251)
  -      'An item with a `failing-input` or `repro:` line is fixed only when that input / repro is clean (repro: run it through ' +
  -      `\`playwright-cli -s=${KEY}-fix\`${A.serve ? ` against ${A.serve}` : ''} and paste the output). For an item that adds state (a flag, listener, ` +
  +      'An item with a `failing-input` or `repro:` line is fixed only when that input / repro is clean on every route it names (repro: run it through ' +
  +      `\`playwright-cli -s=${KEY}-fix\`${A.serve ? ` against ${A.serve}, logged in first: \`goto ${A.serve}/auth/login\` → \`state-load\` the newest ` +
  +      `${A.ws}/.claude/browser/.state/localhost-${new URL(A.serve).port}/*.json → \`goto\` the route, never \`open\`` : ''}; paste the output, ` +
  +      'close the session; no login → say so). For an item that adds state (a flag, listener, ' +
  +  // after `let r = judge(await run())` … PASS, before critique — a repro the answer never drove is a gap, not a critic's judgment
  +  const reproN = isFix ? items.filter(s => /\n\s*- repro:/.test(s)).length : 0
  +  const undriven = reproN > 0 && !/playwright-cli/.test(JSON.stringify(r.evidence || []))
  +  // then: if (undriven) the first revise prompt gets `- AC${ac.n} · 🔴 unproven — ${reproN} repro item(s), no playwright-cli output in evidence`
  ```
- спрацювало б: так. У r3 implementer отримав би шлях `localhost-4208/*.json` (файл був) і прогнав би repro з `delay 0`. MessageChannel-фікс упав би ще в implement, а не на review r3. Revise-проходи r4/r5 через логін зникли б. Без логіну guard дав би revise замість критикового «does not block».
- повторюється: тема логін-стану — ISTL-7708 retro-2 Тертя 5 (`e2e.sh`, мертвий логін :4203; урок не затверджено) · `.claude/workflows/implement-flow.js` — ISTL-7708, ISTL-7793
- існуючий урок: немає

## Тертя 3 · system · `.claude/scripts/e2e.sh` · e2e на «Reset одразу після обрізаної межі» тримає кнопку 250 мс, щоб перечекати вікно луни. Тест обходить саме той шлях, на якому падав фікс, і так пішов у PR тестів
- що сталось: у round 1 verify-агент написав page-object метод `resetAllWithHumanClick()` (`click({ delay: 250 })`) з коментарем про 200-мс вікно луни. У round 2 verify сам зафіксував, що клік ≥50 мс дає `''`, а ≤30 мс лишає `0`, тобто тест свідомо стоїть на «здоровому» боці дефекту. Вікно прибрали в r4, а утримання і коментар лишились. У r5 verify під час red-proof закоментував `clearShownBounds()`, і FILTER-07 цього не помітив. Рецензент r5 позначив це як 🟡, а гейт пройшов авто-PASS.
- доказ: `e2e-tests/.worktrees/ISTL-7787/pages/shared-sections/leads-list/filters-more.dialog.ts:39-43` — «the mouse button is held 250 ms, so the click lands after the range field's 200 ms echo window that follows a blur (no `waitForTimeout`)» · `verify.md` round 2 — «Клік із утриманням ≥50 мс → Min `''` … Клік без утримання / ≤30 мс … → Min лишається `0`» · `verify.md` round 5 — «закоментований `clearShownBounds()` у Reset — FILTER-07 НЕ зловив» · `review.md` round 5 — «e2e: Reset без Tab … не ловить жоден e2e-тест — FILTER-09 іде Tab-first з утриманням 250 мс»
- ціна: ~0 хв, але є втрата точності. Тест, що мав бути довгим доказом виправлення R3, у e2e-репо пройшов би й тоді, коли дефект повернеться. Коментар описує механізм, якого в коді вже немає. PR #142 ще OPEN, тож його можна виправити в межах цього тікета: `click()` без утримання і без коментаря про вікно. Verify r5 уже прогнав `delay 0` ×3 → `''`.
- причина: правило є, але не спрацювало. `rules/tdd-bdd.md:140` («No greenwashed bugs») і конвенція e2e-репо `playwright-conventions.md:92` («No `page.waitForTimeout()`») забороняють чекати час замість стану. Утримання кліку — той самий `waitForTimeout` в іншому вигляді, і автор сам написав «(no `waitForTimeout`)», тобто бачив межу. `e2e.sh lint`, який `/dev-review` запускає після leg 2, перевіряє tsc, eslint і test ids, але не перевіряє утримань.
- тип: adherence — `.claude/rules/tdd-bdd.md:140`
- урок: доданий у тікеті e2e-рядок, що перечікує час застосунку (`waitForTimeout`, клік з утриманням ≥100 мс), робить lint червоним. Пройти можна, лише назвавши причину в коментарі на тому ж рядку.
- зміна: script · `.claude/scripts/e2e.sh` § cmd_lint, після PASS tsc+eslint. Історію покласти в `.claude/rationale/e2e.md` § L-048.
  ```bash
    # a held click or a fixed wait waits out the app's own timing — the test then passes around a defect (L-048)
    local held
    held=$(git -C "$wt" diff origin/main -U0 -- '*.ts' | grep -E '^\+' | grep -E 'waitForTimeout\(|delay:[[:space:]]*[1-9][0-9]{2,}' | grep -v 'e2e-hold:' || true)
    [[ -z "$held" ]] || { printf '%s\n' "$held" | head -5; say "${c_red}FAIL${c_rst}  timing hold in the ticket's tests — await the state, or end the line with \`// e2e-hold: <why>\`"; return 1; }
  ```
- спрацювало б: так. Рядок `await this.resetAllButton.click({ delay: 250 });` доданий щодо origin/main, тож lint став би червоним уже в round 1, а `/dev-review` повертає FAIL lint агенту. Агент або переписав би тест на `click()`, який тоді чесно падав би (а це і є правильний сигнал review r1), або мусив би написати причину, яку видно рецензенту.
- повторюється: `.claude/scripts/e2e.sh` — ISTL-7684, ISTL-7706, ISTL-7708 (інші причини); ця причина вперше
- існуючий урок: немає

## Тертя 4 · system · `.claude/agents/impl-critic.md` · явний скид з Reset закрив сам Reset, але `0` лишався після Clear all, x чіпа і збереженого фільтра, бо модалка лише CSS-прихована. Це ще один раунд
- що сталось: fix-list round 4 приписав `clearShownBounds()` лише з `resetAll()`. Review r4 знайшов, що показана межа переживає будь-яке очищення поза модалкою, і це дало round 5 (відкриття модалки скидає показану межу).
- доказ: `fix-list.md` round 5 — «після прибирання евристики показана межа (`0`) гасне лише від Reset / focus / стирання: Clear all, x чіпа, збережений фільтр, AI search, зміна URL … лишають застарілий `0`» · `wf_b0fb5961-1f5.json` (r4) `fixed` — «No timers or listeners remain, so there is nothing to clean up on destroy»
- ціна: ~20 хв. Основа: implement r5 9 хв плюс зайвий review r5 (17 хв) понад review r4 (5 хв), який інакше був би фінальним.
- причина: стан, що його додав раунд (`boundShown`), перевірили на destroy, але не на інших шляхах, які змінюють значення. Чекліст lifecycle тоді жив лише в `implementer.md`, тобто в автора, який цей пропуск і зробив.
- тип: gap
- урок: немає — L-045 вже переносить перевірку «a reset … on another route of the component» до незалежного критика
- зміна: —
- спрацювало б: ні → урок не пропоную (вже діє L-045)
- повторюється: ISTL-7793 (L-045, той самий клас)
- існуючий урок: L-045 — застосовано 2026-10-21 о 19:23, після implement r4 (18:22), тож спрацювати він не міг. Це не провал уроку.

## Що спрацювало
- Verify у справжньому Chrome з `click({delay: 0})` і `delay ≥50` двічі зловив те, чого jsdom-спеки не бачать (`verify.md` round 2: «Фікс перекрив 200 мс-вікно лише частково: поріг тепер ~30-50 мс»). Без цього MessageChannel-фікс пішов би в dev.
- Plan-critic ще до коду знайшов хибну передумову «Reset приходить через > 200 мс після blur» і шлях `ручка на краю → 025` (`plan-critic.md:16-21`). Обидва питання дійшли до людини на гейті плану, тому раунди йшли лише по одному дефекту, а не по трьох.
- `merge-to-dev.sh` перевірив об'єднаний конфлікт на злитому дереві (`tsc` + lint + 2636 тестів) і вранці не прогоняв усе знову: «merged tree already verified green at this exact commit (4ecd78592c18) — not re-running», бо dev не зрушив (`8a03dd0` той самий). Пуш «без повторного тесту» був безпечним за побудовою.

## Без уроку
- E25/E26/E33/E34 `NEEDS-DECISION (dev-conflicts)` на implement і push — не тертя: `dev-implement/SKILL.md:37` і `dev-push/SKILL.md:55` трактують це як нотатку і дискусію, а конфлікт розв'язав `/dev-merge`.
- Об'єднання конфлікту дало 2 prettier-помилки. `eslint --fix` + `--continue` прибрали їх наступним викликом (~1 хв), людину не залучали.
- `spec-tamper.sh accept` без шляхів → `ERROR`, наступний виклик із шляхами пройшов. Це шум.
- `red-proof.sh --regression` 3 хв (E22) — законна робота, саме вона дала чесне `UNPROVEN AC3`.
- E28/E29: два статусні питання користувача («А що з цим робити?», «Що відбувається?») під час фонового review r5, ~1 хв. Борд показував AC3 «відкрито», поки чекали e2e. Скріншота немає, тому причину на борді не доведено.
- Implement r1: spec-author не переписав MODIFIED-рядки, авто-повтор «Спек застарів» закрив це за ~3 хв (до вікна транскриптів).
- Побічні сесії `26eac1ca` / `2b8551ce` стосуються інших тікетів і cockpit, до ISTL-7787 не належать.
- Рівень плану: вікно `ECHO_WINDOW_MS`, лишене поза скоупом, — корінь тертя 1. Окремого уроку плану не пропоную: критик уже спрацював (`plan-critic.md:16`), а рядок `RULE_FIX` ловить той самий патерн там, де за нього платили.
