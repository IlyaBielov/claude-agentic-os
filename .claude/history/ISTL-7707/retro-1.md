---
key: ISTL-7707
retro: 1
kind: session
round: live
date: 2026-10-26T11:52:34+02:00
sessions: 33
lost: 181
---
# ISTL-7707 · ретро сесії 1 — 18 днів, 18 фікс-раундів, 15 рев'ю: дві третини часу пішли на те, що регресії ловилися по одній

## Як пройшло
- шлях: research ×3 → plan ×2 (кроки 1–3, потім 4–5) → specs ×2 → implement ×19 · verify ×22 · review ×15 → push ×4 (10-08 лише коміт, 10-13 стоп на ребейзі, 10-14 PR #925, 10-19 повторний вхід) → ребейз ×2 → merge (33 конфлікти) → close. Тікет пройшов старим 10-кроковим флоу (`/dev-e2e`, `/dev-specs`, гейт після кожного implement і verify). Більшість механізмів, через які він буксував, переписано 2026-10-16…10-22 — нижче названо, що вже виправлено.
- час: робота ~13:01 · чекання на людину ~1:34 (`phase-times.sh`) · втрачено на тертя ~181 хв (+ ~50 хв на нітпіки, які людина обрала сама, див. «Без уроку»)
- точність: до пушу нічого не проскочило, але регресії ловилися по одній на раунд: 7 раундів на NG02955/NG02956, 4 раунди на висоту `fill`-обгорток. Ручний прохід verify пропустив NG02955 на `/closer-program` для користувача без програми; це знайшов e2e-тест на новому зареєстрованому юзері (fix-list round 18). Рев'ю r15 дало блокер на недосяжній сторінці (section-131), людина його відкинула.

## Тертя 1 · system · `.claude/agents/verify.md` · NG02955 ганялися по маршруту за раунд: 6 циклів implement → verify за один день
- що сталось: fix-list rounds 3, 4, 5, 6, 8, 9 (10-12 12:50→14:35) — кожен verify знаходив ОДИН маршрут, де LCP-картинка після міграції на `ngSrc` лишилася без `priority`: `/lead-hub` (порожній стан) → `/deal-speed/property/1501` → preconnect (NG02956) + перша картка `/deal-speed/properties` → друга картка першого ряду → `/deal-speed/property-old/1501` фото 0 → фото 1, яке після фіксу стало LCP. Події E80, E93–E117.
- доказ: `fix-list.md` round 6 — «the LCP is a NON-first card image of the first grid row … `[priority]="i === 0"` (round 5) covers only one» · round 9 — «now for the SECOND image (images[1] …) it is larger than the main photo … so it became the LCP» · `state.md` — «verify done (FAIL, 4/4 runtime)» ×4 поспіль за 10-12 13:14–13:36
- ціна: ~70 хв · вікно 12:50→13:54 і 14:16→14:35 (≈83 хв) мінус один нормальний раунд fix + verify (~13 хв)
- причина: verify не мав кроку «знайди патерн і прожени всі маршрути з ним», а implementer закривав пункт, не прогнавши repro на тому ж маршруті. Тому LCP, що зсувався на сусідню картинку (rounds 6 і 9), спливав аж у наступному verify.
- тип: gap
- урок: немає — вже виправлено після цих раундів: route sweep у `agents/verify.md:37-42` («Sweep before you write it … every failing site in the one `repro:`», 9155960, 2026-10-16) і правило implement-flow «пункт із `repro:` закрито, лише коли repro чистий на кожному маршруті» (`workflows/implement-flow.js:252`, L-047, 2026-10-22). Разом вони згорнули б rounds 3–5/8 в один, а 6/9 закрилися б усередині implement.
- спрацювало б: ні → урок не пропоную (наявні зміни вже покривають обидва механізми)
- повторюється: ISTL-7706, ISTL-7711, ISTL-7793 (`agents/verify.md` у stats)
- існуючий урок: L-047 (2026-10-22) і sweep 9155960 (2026-10-16) — обидва з'явилися ПІСЛЯ раундів 10-12, тому спрацювати не могли

## Тертя 2 · system · `.claude/rules/angular-conventions.md` · `fill` зламав висоту обгорток: 4 раунди на верстку, яку правило ngSrc не згадує
- що сталось: міграція `<img>` → `ngSrc fill` виносить картинку з потоку. Обгортки без власної висоти схлопнулися або стрибали: fix-list round 7 (блок фото без висоти), round 10 (крок 17px між фото та сусідами), round 11 (anchor 80px проти img 160px на ≤991px, ×2 сторінки, плюс скелетон), round 12 (скелетон 300px проти 243px на 1440 і 0 проти 220px на 390). Ловили рев'ю r3/r4/r6 і verify r14, по одному місцю за раз.
- доказ: `fix-list.md` round 7 — «the main photo was migrated to `fill` inside `.property-view__image--block`, which has no height of its own» · round 11 — «the img overflows the 80px anchor and covers the next stacked cell» · round 12 — «skeleton block 300px vs loaded … 242.6» · `state.md` — «implement gate: … Верстка — Лишити (fill wrappers, offers 100x100, first-publish 100/70)»
- ціна: ~55 хв · r7 14:02→14:16 (14 хв), r10 14:39→14:44 (5), r11 09:46→10:06 (20, разом із двома `@Input`), r12 10:09→10:26 (17)
- причина: єдине правило про картинки, `rules/angular-conventions.md:21`, каже «always `ngSrc` … Add `priority` for LCP images» і нічого не каже про `fill`. Implementer мігрував ≈133 теги механічно, а наслідки для верстки спливали тільки в браузері.
- тип: gap
- урок: `fill`-картинка не має власного розміру: обгортка отримує `position: relative` і висоту старого img на кожному брейкпоінті, скелетон отримує ту саму висоту
- зміна: rule · `.claude/rules/angular-conventions.md` § список NEVER — переписати рядок `ngSrc`, а рядок NG8113 і речення про `data-testid` стиснути, бо вони відсилають до перевірки рев'юера, якої в `agents/reviewer.md` вже немає (grep NG8113 / data-testid presence — 0) · −203 B (653 → 450)
  ```diff
  -- **NEVER** leave an unused import in a standalone component's `imports: [...]` array — the compiler throws **NG8113** (`X is not used within the template`). Remove it from `imports` as soon as you remove its use from the template. The build must have **no NG8113 warnings in touched files**; the `reviewer` agent (run via `/dev-review`) checks NG8113 in the diff (pre-existing warnings in untouched files are NOT blocking, but new/touched ones are).
  -- **NEVER** use a raw `<img src>` — always `ngSrc` (NgOptimizedImage). Add `priority` for LCP images. It does not support inline base64.
  +- **NEVER** leave an unused import in a standalone component's `imports: [...]` — **NG8113** (`X is not used within the template`); no NG8113 in touched files (untouched legacy ones do not block).
  +- **NEVER** a raw `<img src>` — `ngSrc` (no inline base64); `priority` on each route's LCP image. `fill` takes the img out of flow: its wrapper gets `position: relative` and the old img's height at every breakpoint, its skeleton the same (L-<nnn>).
   …
  -… kebab format: `data-testid="feature-action"`. Presence is checked by the `reviewer` agent (`/dev-review`).
  +… kebab format: `data-testid="feature-action"`.
  ```
  Історія (ISTL-7707, rounds 7/10/11/12) іде в `.claude/rationale/angular-conventions.md` § `## L-<nnn>`.
- чому не скрипт: висоту обгортки визначає каскад SCSS на кожному брейкпоінті під час рендеру. Статичний grep не скаже, чи предок `fill`-картинки має розмір, а рантайм-перевірку рев'юер і verify й так робили, просто вже після коду.
- спрацювало б: так — кожен із 4 раундів лагодив саме висоту `fill`-обгортки або її скелетона. Рядок стоїть поруч із правилом `ngSrc`, яке implementer виконав на ≈133 тегах, тож він читав саме це місце.
- повторюється: вперше
- існуючий урок: немає

## Тертя 3 · decision · — · «Мігрувати все» на гейті плану: мертві шаблони, які видаляв ISTL-7711, повернулися конфліктами і хибним блокером
- що сталось: на гейті плану 10-12 людина обрала «Мігрувати все» (2/3, не рекомендований), хоча варіант за замовчуванням виключав 77 тегів. Наслідки: 24 з 33 конфліктів мержу — файли, які dev видалив (ISTL-7711/7761); рев'ю r15 (10-19) дало блокер на `section-131` сторінки `/event-balance-packages`, недосяжної в UI, і людина його відкинула. Події E52, E248, E253.
- доказ: `session-trace.md` E52 — «Скоуп: «Мігрувати все» — варіант 2/3 (не рекомендований)» · селектор (`de7ffb3f:255`) — «мертві секції й premium-welcome (51) видаляє ISTL-7711 … Якщо мігрувати все, AC8 дасть рівно 0, але це конфлікт або марна робота» · `state.md` — «Блокер — Відкинути (section-131.component.html:66, сторінка /event-balance-packages недосяжна; user)» · «24 --rm (dev-deleted)»
- ціна: ~25 хв · панель рев'ю r15 16 хв, щоб дійти до блокера на мертвій сторінці, + розбір 24 видалених файлів на мержі (~7 хв активної роботи). Міграцію ~51 мертвого тегу в implement r2 не рахую: окремо її не виміряти.
- причина: свідомий вибір людини. Селектор показав саме цей наслідок («конфлікт або марна робота») і рекомендував інше, тож ОС тут не помилилася.
- урок: немає — гейт зробив свою роботу; рішення людини, наслідок було названо
- повторюється: вперше
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/e2e.sh` · verify-агент «працював годину»: 25 хв стояв у черзі за чужим `--all`-раном на спільному e2e-замку
- що сталось: 10-08 перший verify тривав 58 хв. Вердикт агент записав за ~35 хв, а потім контрольний `e2e.sh run static-assets` став у чергу за `e2e-run.lock`, який тримав `e2e.sh run --all --key ISTL-7691` з паралельної сесії (`flock` до 900 с). Людина двічі питала, що зламалось (E20, E21), агента зупинила вручну (E22) і запропонувала винести e2e з `.claude` (E23).
- доказ: `session-trace.md` E21 — «Чому агент працює годину вже?» · `60feffab:550` — «Вердикт він записав у `verify.md` ще ~25 хв тому, а потім завис у черзі … Замок тримав `e2e.sh run --all --key ISTL-7691 --diff` з паралельної сесії»
- ціна: ~25 хв · час між записом вердикту і зупинкою агента, плюс 2 відволікання людини
- причина: тоді був один глобальний замок e2e на всі сесії, агент не бачив, хто тримає замок, а `--all` міг запустити будь-хто
- тип: gap
- урок: немає — вже виправлено: e2e переїхав у репо компанії з worktree на тікет, замок тепер на serve-порт із рядком `WAITING: <holder>` (`scripts/e2e.sh:473-475`), а verify-агент «never the whole suite … `WAITING` means queued» (`agents/verify.md:72-75`)
- спрацювало б: ні → урок не пропоную (наявна зміна вже прибирає причину)
- повторюється: ISTL-7708, ISTL-7787, ISTL-7858 (`scripts/e2e.sh` у stats — інші причини)
- існуючий урок: немає (виправлено структурно, без номера уроку)

## Тертя 5 · system · `.claude/scripts/fix-scope.sh` · хибний DRIFT: фікс у `scripts/assets-unused.sh` вважався «поза фікс-листом»
- що сталось: fix-list round 16 називав рівно один файл, `scripts/assets-unused.sh:11`, а `fix-scope.sh` видав `IN-SCOPE 0 · DRIFT 1 — scripts/assets-unused.sh` → NEEDS-DECISION, тобто суперечку на гейті implement. Головний цикл записав це як урок для ретро. Подія E212.
- доказ: `session-trace.md` E212 (`f7365eb0:134`) — «IN-SCOPE 0 | DRIFT 1 | - scripts/assets-unused.sh | NEEDS-DECISION (1 file(s) outside the fix list …)» · `state.md` — «fix-scope.sh false DRIFT — scripts/assets-unused.sh is the file fix-list round 16 cites (as `scripts/assets-unused.sh:11`); lesson for /dev-retro»
- ціна: ~3 хв · одна зайва суперечка на гейті і перевірка вручну. Ціна мала, але це вже п'ятий раз, коли гейт отримує хибну тривогу від цього файлу.
- причина: цитовані файли збирає `CITED` лише з префіксом `src/`, а запасний варіант за іменем (`NAMES`) — лише з розширеннями `EXT`. `sh` / `py` / `cjs` / `yml` немає ні в bash-`EXT` (рядок 215), ні в python-`EXT` (рядок 68). Тому фікс у скрипті репо (`scripts/*.sh`, `.husky/*`, конфіг `*.yml`) завжди потрапляє в DRIFT. Досі так на HEAD.
- тип: bug
- урок: фікс-раунд, що цитує файл поза `src/` (скрипт, конфіг), рахує його в скоупі, як і будь-який цитований шлях
- зміна: script · `.claude/scripts/fix-scope.sh` § EXT (рядки 68 і 215) + replay-перевірка
  ```diff
  -EXT=r'(?:spec\.ts|ts|html|scss|json|svg|mjs|js|md)'
  +EXT=r'(?:spec\.ts|ts|html|scss|json|svg|mjs|cjs|js|md|sh|py|ya?ml)'
  @@
  -EXT='(spec\.ts|ts|html|scss|json|svg|png|webp|jpg|jpeg|mjs|js)'
  +EXT='(spec\.ts|ts|html|scss|json|svg|png|webp|jpg|jpeg|mjs|cjs|js|sh|py|ya?ml)'
  ```
  Проба: `fix-scope.sh ISTL-7707 --work <archived r1> --from <tree перед r16> --to <tree після r16>` → `IN-SCOPE 1 · DRIFT 0`.
- спрацювало б: так — `assets-unused.sh` потрапляє в `NAMES`, і змінений файл зіставляється за basename, як уже зіставляються `*.scss:86-95`
- повторюється: ISTL-7710, ISTL-7787, ISTL-7793, ISTL-7856 (`fix-scope.sh` · 4× · ~78 хв у stats)
- існуючий урок: немає — L-044/L-046/L-054/L-062 правили інші гілки скрипта, а цей шлях не чіпали

## Тертя 6 · system · `.claude/hooks/dangerous-actions-blocker.sh` · хук блокує відстежуваний скрипт, якщо його викликано відносним шляхом
- що сталось: verify-агенти запускали `../../.claude/scripts/claude-db.sh` з `.worktrees/ISTL-7707` (E73) і `../.claude/scripts/gb.sh` з `e2e-tests` (E185). Обидва скрипти в репо ОС, але хук відмовив з «is not tracked by the Agentic OS repo». Під час цього ретро відтворилося на HEAD: команда з текстом `bash ../../.claude/scripts/claude-db.sh` отримала ту саму відмову.
- доказ: `session-trace.md` E73 — «../../.claude/scripts/claude-db.sh is not tracked by the Agentic OS repo — an untracked script never runs unprompted» · E185 — «../.claude/scripts/gb.sh is not tracked by the Agentic OS repo»
- ціна: ~3 хв · два обхідні виклики агентів; хибне повідомлення «не відстежується» могло збити агента з пантелику
- причина: `dangerous-actions-blocker.sh:336-340` передає `rel = p` у `git ls-files --error-unmatch` як є. Відносний шлях не зводиться ні до цілі попереднього `cd`, ні до ROOT, тому `../../.claude/…` ніколи не знаходиться.
- тип: bug
- урок: хук розв'язує відносний шлях до скрипта відносно цілі останнього `cd` у команді (інакше відносно ROOT) і лише потім перевіряє, чи файл відстежується
- зміна: hook · `.claude/hooks/dangerous-actions-blocker.sh` § untracked-script check + фікстура в `scripts/hooks-contract-test.sh` (`cd <ROOT>/.worktrees/X && bash ../../.claude/scripts/claude-db.sh uses Foo` → allow). Хук змінюється лише зі слів самої людини.
  ```python
                  p = t[j].replace('"', "").replace("'", "")
                  for v in names:
                      p = p.replace("${" + v + "}", VARS[v]).replace("$" + v, VARS[v])
  +               if not p.startswith("/"):
  +                   cds = re.findall(r"(?:^|[;&|]\s*)cd\s+([^\s;&|]+)", DEQ[:DEQ.find(seg)])
  +                   p = os.path.normpath(os.path.join(cds[-1] if cds else ROOT, p))
  ```
- спрацювало б: так — `.worktrees/ISTL-7707/../../.claude/scripts/claude-db.sh` після normpath стає `<ROOT>/.claude/scripts/claude-db.sh`, а цей файл відстежується
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- e2e-тест на новому зареєстрованому юзері знайшов те, що ручний прохід пропустив: `verify.md` r20 — «`/closer-program` @1440 raises NG02955 … The by-hand pass missed it because ilya-wholesaler gets the member view». Інша аудиторія в e2e-тесті — справжній доказ, а не дубль ручного проходу.
- На мержі агент перевірив злите дерево на посилання на картинки, які тікет видаляє (`3fac79ca:120-137`: «dev refs to assets the feature deletes» → 0 висячих, крім уже наявного `map-marker.png`). Потім `merge-to-dev.sh --verify` прогнав злите дерево: tsc і lint на 205 файлах + 2895 тестів зелені. Для тікета, що видаляє 40+ МБ ассетів, це єдине місце, де ловиться посилання з dev на видалений файл. Варто зберегти, а за потреби зробити скриптом.
- Категоризація `merge-to-dev.sh` розклала 33 конфлікти на 24 `--rm` / 3 `--take-dev` / 6 `--resolve`, тож людині вистачило одного селектора «Прийняти всі». Хибний prettier на вручну розв'язаному імпорті зловив `--verify` до пушу.

## Без уроку
- Нітпіки й старі баги, які людина свідомо обрала виправити (fix-list rounds 2, 13, 15, 16, 17; ~50 хв; кожен — повний цикл implement → suite → verify → review, а рев'ю правки знаходило наступний 🟡 у тому ж `assets-unused.sh`): `decision`. Система рекомендувала «Прийняти», тож це вибір людини. Для раундів без вибору людини вже є перевірка NITS-ONLY у `fix-scope.sh` (2026-10-16, саме з цих раундів).
- WebP для всіх растрових картинок, доданий на кроці push (fix round 14, verify r17 41 хв): продуктове рішення людини («давай все переведемо бо це логічно») — це робота, а не тертя.
- Два ребейзи (10-14) і довгий PR (10-14 → 10-26): правило git-flow спрацювало як треба (`critical-diverged` → NEEDS-DECISION). Ціну визначили тривалість тікета й обсяг скоупу, а не ОС. 3 хибні перейменування від `-X find-renames=25%` пішли в `--take-dev` за хвилини, а поріг навмисний — для перейменувань `*-old` на боці dev.
- `npm ci --force` → husky EACCES на read-only `.husky/_/h` (E232), флейк `window-width.store.spec` під паралельним навантаженням (E218, E234): `tech`, хвилини.
- `spec-tamper.sh prove-new` → «build fails on a file that is not a candidate (driver-js.model.ts)» (E65, E87): зламане референсне збирання принесло вливання ISTL-7700 у гілку на прохання людини. Рідкісний випадок, і вердикт не постраждав.
- Тертя старого флоу, які вже прибрано: гейт після кожного implement і verify (2 очікування на кожен із 18 фікс-раундів; зараз implement без гейта, а Plan і Review мають автогейти), `phase-launch-guard` на набраній команді (E67, E85; зараз набрана команда і є схваленням), `sleep` і `Monitor` у субагентах (E9, E18, E184, E222–E223; зараз `agents/verify.md:75`).
- Гілка `--remote-dev` у `dangerous-actions-blocker.sh:307-310` (E167, хибна відмова на «підключимся до remote dev»): з 2026-10-19 remote — це типовий бекенд, нове написання прапорця `--remote` хук не перевіряє, тож гілка мертва. Кандидат на `consolidate`, коли людина правитиме хук; окремої ціни зараз немає.
