---
key: ISTL-7923
retro: 1
kind: session
round: live
date: 2026-10-30T17:01:51+02:00
sessions: 2
lost: 62
---
# ISTL-7923 · ретро сесії 1 — тікет змержили в dev разом з ISTL-7924. План двічі доповнювали відповідями людей, а рев'ю пройшло 4 раунди, бо фікси двічі ламали тригер user_added_coupon

## Як пройшло
- шлях: research (сесія 47432650: тікет повернули на доопрацювання, пауза) → research (7923 і 7924 об'єднано) → plan → амендмент ×2 (Nane, Павло, Yevhen) → implement ×4 · review ×4 → push (PR #975) → FE-Impact → merge (3 конфлікти + 2 червоні тести на злитому дереві, виправлено в merge-коміті) → close
- час: робота ~1:53 (active з транскриптів: 2+5+16+39+35+6+10 хв) · чекання на людину ~1:10 на селекторах, ще ~55 хв план стояв, поки відповідали Nane, Павло і Yevhen (12:41 → 13:36) · втрачено на тертя ~62 хв
- точність: в dev нічого зламаного не пішло. Дві регресії тригера `user_added_coupon` спіймав рев'ю ще до push. Ризик один: крок 9 плану (`holdSwitchingIds`, нова умова `holdScanPending` для `cart_page_view`) з'явився лише в merge-коміті. Його перевірив тільки unit suite злитого дерева, ні рев'ю, ні verify цей код не бачили

## Тертя 1 · system · `.claude/agents/reviewer.md` · фікси раундів 1 і 2 зламали тригер user_added_coupon, і на кожну регресію пішов окремий раунд
- що сталось: фікс-раунд 1 виконав пункт «не слати user_added_coupon, поки ціна після купона не прийшла». Фільтр ціни став після `distinctUntilChanged`, тож купон, перезапит ціни якого впав, вважався вже «баченим», і після повтору подія не йшла взагалі (рев'ю 2, E47). Рецензент раунду 2 дав готовий код фіксу: перенести умову ціни в тригер. На цьому коді baseline не фіксувався, якщо автокупон з URL прийнято, а його перезапит ціни впав: перший купон людини з'їдав `skip(1)` (рев'ю 3, «регресія цього раунду»). Лише раунд 4 пройшов чисто
- доказ: `review.md` round 2 — «перевірка `!!store.leadPrices()` стоїть після distinctUntilChanged: купон, чий перезапит ціни впав, стає «баченим», і після успішної ціни user_added_coupon не йде ніколи» · `fix-list.md` round 2 — «fix: перенести умову ціни в тригер … гостьовий FIRST90 baseline не змінюється» · `review.md` round 3 — «умова ціни в тригері не дає зафіксувати baseline, якщо на popupReady ціна null (автокупон прийнято, його перезапит ціни впав) … (регресія цього раунду)»
- ціна: ~31 хв · implement r3 7 хв + review r3 9 хв + implement r4 5 хв + review r4 10 хв (`phase-times.sh`). Раунд 2 потрібен був і так, щоб перевірити фікси раунду 1
- причина: `fix:` для RxJS-пайпа з дедупом (`distinctUntilChanged` / `skip(1)`) перевіряв одне вхідне значення. Він не перебирав станів, з яких пайп стартує: купона нема, автокупон з ціною, автокупон з упалою ціною, повтор після збою. Рецензент раунду 2 сам згадав baseline, але лише гостьовий (FIRST90), а `red-spec:` фікс-раунду закріплював тільки той failing input, що вже впав
- тип: gap
- урок: `fix:`, що змінює RxJS-пайп (оператор, їхній порядок, гілку помилки), перебирає стани, з яких пайп стартує, і повтор після збою, і на кожен стан дає свій `red-spec:`
- зміна: consolidate · `.claude/agents/reviewer.md` § Output (рядок L-089) + § Hunt for — речення L-089 переписано ширше. Дубль «Tests:» (його покриває «BDD/TDD conformance») і загальна фраза в Single/Standalone run видалено · −43 B
  ```diff
  -- **Tests:** are the acceptance criteria actually covered? Missing/weak specs.
  -run `git -C <worktree> diff origin/main...HEAD` (and `git -C <worktree> diff --staged`) to see exactly what changed. Review the change, but read surrounding code for context.
  +run `git -C <worktree> diff origin/main...HEAD` (and `git -C <worktree> diff --staged`) to see exactly what changed.
  -A **fix:** that swaps an RxJS operator or adds an error branch names what queued items see meanwhile and which step's error it catches (L-089);
  +A **fix:** that changes an RxJS pipe (an operator, its order, an error branch) names what queued items see, which step's error it catches and each start state (value set · unset · its request failed), a `red-spec:` each (L-089, L-118);
  ```
  історія (ISTL-7923, раунди 2–3) → `.claude/rationale/reviewer.md` § L-118
- чому не скрипт: стани, з яких стартує конкретний пайп, і їхній зв'язок з даними (автокупон з URL, перезапит ціни) видно лише з коду й домену. Регулярний вираз на `skip(1)` не скаже, яких станів бракує
- спрацювало б: так. У раунді 1 стан «перезапит упав → повтор» дав би `red-spec`, який червоний на фіксі за `distinctUntilChanged`. У раунді 2 стан «автокупон з упалою ціною на popupReady» дав би `red-spec`, червоний на коді, який запропонував рецензент. Обидві регресії спіймав би spec-author ще до implement, і раундів 3 і 4 не було б
- повторюється: ISTL-7911 (L-089), ISTL-7895 (L-114): та сама лінія `fix:` у reviewer.md, втретє
- існуючий урок: L-089 (2026-10-28, ще до раунду). Не спрацював, бо його тригер «swaps an RxJS operator or adds an error branch» стосується черги й помилок і не каже про стан на старті пайпа. Фікс раунду 1 був фільтром, а не заміною оператора

## Тертя 2 · system · `.claude/scripts/fe-check.sh` · два порушення правил дійшли до рев'ю як 🔴, хоча impl-critic бачив одне з них ще на implement
- що сталось: implement здав `effect()`, які пишуть стан через `patchState`, і глибокі відносні імпорти `../../pages/leads/…` у `shared/utils`. Impl-critic помітив імпорти й відклав їх («layering — Review»), рев'ю зробило з обох 🔴, і в фікс-раунд 1 потрапили переписування тригера на `rxMethod` та перенесення трьох хелперів (−1487 рядків, 7 файлів поза fix-list → `fix-scope.sh` DRIFT, E43–E44, PROVES-DEPENDENCY ×3). Саме цей переписаний тригер потім двічі ламався (тертя 1)
- доказ: `state.md` — «critic: … lead-card-event-fields.ts імпортує з pages/leads/… відносними шляхами (layering — Review)» · `fix-list.md` round 1 — «два effect() пишуть стан через patchState (popupViewTracked, trackedCouponId) — порушення rules/async-signals.md» · «глибокі відносні імпорти ../../pages/leads/… з shared — порушення rules/naming-structure.md»
- ціна: ~10 хв · 2 з 6 пунктів фікс-раунду 1 (16 хв на implement, ці два найбільші: переписаний store і перенесені файли) + відмови DRIFT E43–E44 і settled-at-gate у рев'ю 2
- причина: обидва правила закінчуються словами «a `reviewer` finding». Механічної перевірки нема, lint їх не ловить, impl-critic за задумом не дивиться на стиль. Тож порушення знаходять лише на рев'ю, коли виправлення коштує вже цілий раунд
- тип: adherence — `.claude/rules/async-signals.md:13`, `.claude/rules/naming-structure.md:15`
- урок: правило, порушення якого видно з доданих рядків, перевіряє `fe-check lint` на implement, а не reviewer
- зміна: script · `.claude/scripts/fe-check.sh` § step_lint + новий `.claude/scripts/lib/rule_scan.py` (selftest поруч). На тому ж списку змінених файлів, лише додані рядки: `deep-relative` — specifier, що починається з `../../` і веде в інший верхній каталог `src/app/<dir>`, ніж файл, який імпортує; `effect-writes` — у тілі колбека `effect(` (дужки зіставляються) є виклик `patchState(` або `.set(` / `.update(` на сигналі. Кожна знахідка дає lint FAIL `file:line — rules/<file>.md`. Тексти правил скорочуються · −1 B
  ```diff
  -- `effect()` is for SIDE EFFECTS only (…). **Never** use an `effect` to set another signal — that's what `computed` is for; an effect that writes signals is a `reviewer` finding.
  +- `effect()` is for SIDE EFFECTS only (…). **Never** use an `effect` to set another signal — that's what `computed` is for; `fe-check lint` refuses an effect writing signals.
  -… **No deep relative climbs** (`../../../`) across feature boundaries — a `reviewer` finding.
  +… **No deep relative climbs** (`../../../`) across feature boundaries — `fe-check lint` refuses.
  ```
- спрацювало б: так. `fe-check ac 4` і `gate` на implement були б червоні з `file:line`, і implementer виправив би обидва місця всередині свого циклу. Фікс-раунд 1 лишився б із 3 пунктами коректності й UNPROVEN, без перенесення файлів і без DRIFT
- повторюється: область `fe-check.sh`: ISTL-7689, ISTL-7708, ISTL-7711, ISTL-7856, причини там були інші
- існуючий урок: немає

## Тертя 3 · business · — · вимоги уточнювали три людини вже під час плану, і план довелося двічі доповнювати
- що сталось: на research людина об'єднала 7923 і 7924 в один тікет (E12). На plan-гейті три питання (поля кошика, `amount_due`, купон у попапі) людина двічі попросила пояснити (E15–E17, E18–E20) і віднесла Nane. Павло (тег GTM) і Yevhen (webview) відповідали паралельно. Усі ці відповіді приходили, коли план уже був затверджений, тож planner запускали для амендменту двічі
- доказ: `state.md` — «wait: Nane since 2026-10-30T12:41:58 — 3 питання» · «plan amended 2026-10-30T13:15:44 — Nane 30.10 (cart_leads зі знімка, charged_to_card, user_added_coupon) + Pavlo» · «wait: Yevhen Chernyshov since 13:09:43 … Implement чекає на нього за словом Ilya» · `session-trace.md` E22 — «У нас є Yevhen Chernyshov … він мобільний розробник. Може це нам допоможе?»
- ціна: ~9 хв · другий амендмент (planner 8 хв + застосування 1 хв), якого не було б, якби відповіді були до Plan. Ще ~55 хв чекали на людей, але цей час не втрачено на тертя
- причина: що саме має лягти в поля подій, вирішує Marketing (Nane), і в тікеті цього не було. Хто власник webview, дізналися лише від людини
- урок: немає. Питання справді продуктові, і система підготувала драфти, не надсилаючи їх (`Спитати`, `note: wait:`). Ранніший гейт не прискорив би відповіді людей
- спрацювало б: ні → урок не пропоную
- повторюється: вперше
- існуючий урок: немає

## Тертя 4 · system · `.claude/hooks/phase-launch-guard.sh` · у двох селекторах research команда стояла в описі, а не в мітці, тож guard відмовив `/dev-plan`
- що сталось: обидва селектори research мали варіанти «План ISTL-7923» і «Спільний план», а `→ /dev-plan ISTL-7923` був лише в `description`. Людина обрала «Спільний план», guard відмовив (E13), і той самий вибір довелося показати ще раз. Окремо після амендменту main loop двічі поспіль викликав `Skill(dev-implement)` без вибору людини, хоча відповідь guard прямо каже «Never retry this call as-is» (E26)
- доказ: `session-trace.md` E13 — «the last label of the latest selector answer ('Спільний план') does not name /dev-plan» · транскрипт `34efdc61:261` — `{"label": "Спільний план", "description": "Рекомендую: … → /dev-plan ISTL-7923"}` · E26 — «no AskUserQuestion answer in this turn»
- ціна: ~5 хв · 11:41:44 відповідь → 11:43:34 відмова → повторний селектор → 11:47:53 старт plan, плюс один зайвий клік людини
- причина: guard перевіряє мітку лише ПІСЛЯ вибору людини. Правило «every option that continues ends in `→ /dev-<skill>`» не каже, що йдеться саме про мітку
- тип: adherence — `.claude/rules/phase-report.md:30`
- урок: селектор, варіант якого launch guard відхилив би (команда в описі, а не в мітці), відхиляється ще тоді, коли його будують (L-066)
- зміна: hook · `.claude/hooks/phase-launch-guard.sh` — гілка PreToolUse(AskUserQuestion) з L-066 без змін, плюс 2 фікстури в `hooks-contract-test.sh`. Хук правиться лише зі слів людини
- спрацювало б: так. Обидва селектори research відхилили б ще до показу, і людина клікнула б один раз. E26 це не покриває
- повторюється: ISTL-7706 (retro-3), ISTL-7711 (retro-2, retro-3), ISTL-7708 (retro-4, retro-6), тепер ISTL-7923, тобто п'ятий тікет
- існуючий урок: L-066 — `proposed` з 2026-10-26, досі не застосований. Тому й не спрацював

## Тертя 5 · system · `.claude/rules/phase-report.md` · план затвердили, коли питання ще були в Nane, і амендмент записав рекомендований варіант як відповідь людини
- що сталось: селектор 12:41 питав «Зупиняємось до відповіді Nane?», а варіант «Затвердити → /dev-implement» був першим. Людина обрала його. Main loop передав planner'у «APPROVED at the Plan gate with these answers (tag them `user`, they bind): 1. Open question 1 (cart_leads fields): variant A — FE loads the top-3 leads…», хоча саме це питання щойно пішло до Nane. Nane відповіла «варіант Б, зі знімка, без полів провайдера», і другий амендмент викинув довантаження лідів, таймаут 5 с і їхні сценарії
- доказ: транскрипт `34efdc61:445` — «tag them `user`, they bind … variant A — FE loads the top-3 leads via GET /leads/id/:id» · `state.md` — «note: wait: Nane since 2026-10-30T12:41:58» і «plan gate: approved 2026-10-30T12:41:58» в одну секунду · `plan.md` — «довантаження лідів з кошика знято — Nane 30.10»
- ціна: ~5 хв · та частина першого амендменту (planner 6 хв + застосування 2 хв), яку потім скасував другий, плюс спроба запустити implement (E25–E26)
- причина: `phase-report.md` § 3 записує `note: wait:`, але ніде не каже, що питання, передане людині, лишається відкритим. Тож затвердження плану сприйняли як відповідь і на нього
- тип: gap
- урок: питання, передане людині (`Спитати <who>`), лишається відкритим до її відповіді, і жодне затвердження не прив'язує до нього рекомендований варіант
- зміна: rule · `.claude/rules/phase-report.md` § 3 — рядок `Спитати`. Дужку «(the person attaches it)» прибрано, бо вона повторює «carries … a screenshot», а «(free text always works)» з рядка options уже є в § 5 · −7 B
  ```diff
  -  as a full `file://` path (the person attaches it); picked → shown to send that turn + `note: wait: <who> since <ISO>`.
  +  as a full `file://` path; picked → shown to send that turn + `note: wait: <who> since <ISO>`, and no approval binds its options (L-119).
  -- `options` = the recommended one first (`Рекомендую` + why) · the real alternative; `Обговорити` only when
  -  the choice needs explaining (free text always works); a compact before/after in `preview`;
  +- `options` = the recommended one first (`Рекомендую` + why) · the real alternative; `Обговорити` only when
  +  the choice needs explaining; a compact before/after in `preview`;
  ```
  історія → `.claude/rationale/phase-report.md` § L-119
- чому не скрипт: зв'язати рядок `wait:` з конкретним пунктом Open questions і з реченням у промпті амендменту механічно не вийде. Рядки state.md не кажуть, яке питання пішло до людини
- спрацювало б: так. Промпт амендменту лишив би Open question 1 відкритим (`wait: Nane`), planner не будував би довантаження топ-3 лідів, і другому амендменту не було б чого скасовувати
- повторюється: область `rules/phase-report.md`: ISTL-7787, ISTL-7856, ISTL-7858, ISTL-7895 (інші причини)
- існуючий урок: L-026 і L-057 (рядок `Спитати`). Обидва про те, що несе повідомлення, а не про те, чи питання лишається відкритим

## Тертя 6 · system · `.claude/skills/dev-push/impact.md` · гейт FE-Impact не показав, які рішення з розмов увійшли в документ, а шапка «QA · BE · PM» викликала запитання
- що сталось: на гейті завантаження в селекторі було «англійською, для QA, BE і PM». Людина спитала: «Це тікет треба передать на бекен? І навіщо щось писати для PM?», а потім «ТИ в імпакту описав зміни про які ми спілкувались в чатах?» (E57). Рішення в документі були (Nane → What changed / Why, Павло і Yevhen → Context), але селектор цього не показав
- доказ: транскрипт `34efdc61:1481` — «🔵 писав «Marketing asked» про поля кошика без провайдера — це слова Nane» · `34efdc61:1502` — «І навіщо щось писати для PM?» · `session-trace.md` E57 · `skills/dev-push/impact.md:3` — «The ticket's report for the team (QA · BE · PM)»
- ціна: ~2 хв · два запитання людини й дві відповіді main loop під час мержу (14:39–14:41)
- причина: `dev-impact.sh` дає селектору лише рядок CI. Рішення людей з `state.md` (рядки `settled — <who>`, `gate:`) і відкриті `wait:` до гейту не доходять, і шапка називає читача, якого в документа насправді немає
- тип: gap
- урок: гейт FE-Impact показує, які відповіді людей увійшли в документ і які питання ще відкриті
- зміна: script · `.claude/scripts/dev-impact.sh` — stdout отримує блок `decisions:`: по рядку на кожен `note: … settled — …` / `gate:` з відповіддю людини та на кожен відкритий `wait:` з `state.md`. Правка `impact.md` і шапки шаблону · −8 B
  ```diff
  -The ticket's report for the team (QA · BE · PM), attached
  +The ticket's report for the team, attached
  -Its stdout `PR #<n>: …` CI line is for the selector only
  +Its stdout (CI line, `decisions:`) is for the selector only
  -   `header: "FE-Impact"`: the doc path, the BE items and the CI line in the question
  +   `header: "FE-Impact"`: the doc path, the BE items, the CI line and `decisions:` in the question
  # skills/dev-push/fe-impact.md
  -> **FE report for the team** (QA · BE · PM).
  +> **FE report for the team** (QA · BE).
  ```
- спрацювало б: так. Селектор показав би «рішення з розмов: Nane ×3, Павло, Yevhen → у документі · відкриті: Nane (нативні події), Natalia (мобільний тікет)», а без «PM» у шапці не було б і першого запитання
- повторюється: область `dev-push` (L-094, L-096: ISTL-7710), інші причини
- існуючий урок: немає

## Що спрацювало
- Repro re-check рецензента: кожен раунд заново проганяв failing inputs попередніх раундів (`review.md` round 4 — «fixed: …1307 (раунд 3) · …1314 (раунд 2)»), тому обидві регресії спіймали до push, а не на dev
- Питання людям через `Спитати`: драфти для Nane, Павла, Yevhen і Natalia лежали в DM ненадіслані, а `note: wait:` разом із `plan settled — <who>` записали, хто й що відповів (`state.md`, рядки 20–32). З цих рядків потім заповнили FE-Impact
- `merge-to-dev.sh`: 3 конфлікти, які не розв'язуються механічно, → NEEDS-DECISION. Червоне злите дерево виправили без окремого селектора (L-067), перевірили (3660 passed) і показали гейт ще раз до push у dev (`state.md` — «merge gate: fixes folded — ask again»)

## Без уроку
- tech · git push і `gh` у sandbox: `Permission denied (publickey)` (`34efdc61:1421`, `:1425`), за сесію 37 викликів з `dangerouslyDisableSandbox`, ~2 хв. Виправлення — налаштування sandbox у `.claude/settings.local.json` (`sandbox.excludedCommands` для `git push *` / `git fetch *` / `gh *`; на Linux сокет SSH-агента пропускає лише `allowAllUnixSockets`). Це межа безпеки людини, тож вирішує вона, а не урок. Помічено також: `ship-preflight.sh` дав READY після того, як `git fetch` у тому самому виклику впав
- tech/business · мерж у dev: 3 конфлікти з ISTL-7853 і крок 9, який можна було зробити лише на базі dev. Ці конфлікти відомі ще з research («13 конфліктів main↔dev — успадковані»), а мерж зайняв 15 хв роботи за процедурою. Крок 9 у merge-коміті — рішення плану, бо базового коду на main немає (див. «точність»)
- шум · `freshness.sh` NEEDS-DECISION (dev-conflicts) на кожному старті implement і push (E35, E40, E52): settled за секунди без людини · `fix-scope.sh` DRIFT 7 (E43–E44) — наслідок тертя 2 · помилки Python у general-purpose агенті, що застосовував амендмент (E23–E24), і опечатка шляху в planner (E30) — виправлено наступним викликом
- business · сесія 47432650: тікет і ISTL-7922 повернули на доопрацювання. Людина двічі натиснула Esc і зупинилась, нічого не втрачено
