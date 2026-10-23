---
key: ISTL-7708
retro: 1
kind: session
round: live
date: 2026-10-19T18:50:50+03:00
sessions: 5
lost: 40
---
# ISTL-7708 · ретро сесії 1 — крок 1 із 6 пройшов за день; мерж через 5 днів зустрів 30 нових іконок dev, а merged-tree перевірку вони пройшли «зеленими»

## Як пройшло
- шлях: research → plan → specs → implement ×4 → verify ×4 (+ окремий red-proof) → review ×3 → push → impact (не завантажено) → merge (10 конфліктів, у merge-коміт додано 27 символів dev, 1 раунд prettier)
- час: робота ~1:50 · чекання на людину ~0:37 · втрачено на тертя ~40 хв
- точність: `merge-to-dev.sh --verify` написав `🟢 merged tree GREEN` (0a74bab6:447, 15:24:09), а `check-icons.mjs` на тому самому дереві падав: 2 символи без споживача і spec-фікстура `icon: 'icon'` (0a74bab6:494, 15:24:55). Це спіймала ручна перевірка ще до гейту. Спрайт 196 КБ > AC2 180 КБ — прийнято на гейті свідомо (`state.md`)

## Тертя 1 · system · `.claude/scripts/merge-to-dev.sh` · merged tree «GREEN», хоча власна перевірка тікета на ньому червона; семантичних конфліктів скрипт не бачить
- що сталось: `--verify` показав 10 текстових конфліктів і ні слова про 2 нові спрайти dev (`call-summary-icons.svg`, `provider-level-icons.svg`) і 23 нові `file=`, які змержились чисто. Main loop шукав їх власними `git diff`/`grep` (0a74bab6:303–326). Після резолюції скрипт сказав GREEN (tsc + lint + 2309 тестів), а запущений руками `node scripts/check-icons.mjs` дав FAIL. Перший запуск ще й упав з ENOENT, бо cwd був не той (0a74bab6:457)
- доказ: `session-trace.md` E46 — «/dev-merge ISTL-7708» · транскрипт 0a74bab6:447 — «🟢 merged tree GREEN — not pushed (--verify)» · 0a74bab6:494 — «(b) symbols nobody uses: 2 … check-icons: FAIL» · `plan.md` § Risks — «A leftover static `file="x"` on `<app-icon>` does NOT fail the build … the AC1 grep is the only guard»
- ціна: ~3 хв (ручний аналіз 15:19:20–15:20:05 і ручний check-icons 15:24:13–15:25:19) · точність: без ручної перевірки в dev пішло б «верифіковане» дерево, яке не проходить AC4. А наївна резолюція (`--take-feature icons.svg` + `--rm` двох видалених спрайтів) лишила б year-built і providers-* без символів, тобто з порожніми іконками
- причина: `run_checks` знає тільки tsc, eslint і `test:ci`. Інваріант, який тікет охороняє скриптом поза збіркою і тестами (план сам каже, що статичний `file=` збірку не валить), на точці інтеграції не запускається ніким
- тип: gap
- урок: на merged tree запускати власні guard-скрипти фічі (`scripts/check-*`, які гілка додала або змінила); їхній exit ≠ 0 означає червоне дерево
- зміна: script · `.claude/scripts/merge-to-dev.sh` § run_checks — після `unit suite: green` запускати guard-скрипти фічі; у `echo` на початку `run_checks` дописати `+ the feature's scripts/check-*`
  ```bash
    # the feature's own guards outside build and tests (scripts/check-* it added or changed): a leftover the
    # build tolerates (a removed input still written as a static attribute, an orphaned symbol) shows only here
    local mb g grc
    mb="$(git -C "$REPO" merge-base "origin/$DEV" "origin/$FEATURE" 2>/dev/null)"
    while read -r g; do
      [ -n "$g" ] && [ -f "$SCRATCH/$g" ] || continue
      case "$g" in *.sh) ( cd "$SCRATCH" && bash "$g" ) ;; *) ( cd "$SCRATCH" && node "$g" ) ;; esac >"$LOG.guard" 2>&1; grc=$?
      cat "$LOG.guard" >>"$LOG"
      if [ "$grc" -ne 0 ]; then
        echo "🔴 $g FAILED on the merged tree (exit $grc) — the feature's own guard:"
        strip_ansi <"$LOG.guard" | tail -15 | sed 's/^/   /'; rm -f "$LOG.guard"; return 1
      fi
      echo "   $g: clean"; rm -f "$LOG.guard"
    done < <(git -C "$REPO" diff --name-only --diff-filter=AM "$mb" "origin/$FEATURE" -- 'scripts/check-*.mjs' 'scripts/check-*.js' 'scripts/check-*.sh')
  ```
- спрацювало б: так. На цій гілці вибірка дає рівно `scripts/check-icons.mjs` (перевірено: `git diff --name-only --diff-filter=AM d53170f1 4f071c72 -- 'scripts/check-*'`). О 15:24:09 скрипт вийшов би з exit 4 і причиною (a) `icon` / (b) 2 символи замість GREEN. На наївній резолюції він упав би на (a) year-built / providers-* і (c) 4 id з різним малюнком. Сліпа зона лишається: check-icons не перевіряє сам `file=` і символ в іншому спрайті без дубля. Це FE-код, туди дорога через кроки 2–6 цього ж тікета
- повторюється: ISTL-7691, ISTL-7711
- існуючий урок: L-030 і L-003 стосуються лише CONTENT-конфліктів (`*.component.html` і own-commit). Тут файли змержились чисто, тому вони й не мали спрацювати. Це не провал уроку, а інша форма тієї самої діри

## Тертя 2 · decision · — · виправлення двох неблокуючих зауважень додало два раунди implement → verify → review
- що сталось: рев'ю дало 0 блокуючих і 2 дрібних, рекомендоване було «Прийняти → /dev-push». Обрано «Виправити» (E22). Фікс check-icons додав евристику-виняток, рев'ю раунду 2 знайшло в ній 🔴, тож знадобився раунд 3 і verify раунд 4
- доказ: `session-trace.md` E22 — «Рев'ю: «Виправити → /dev-implement» — варіант 2/4 (не рекомендований)» · `review.md` round 2 — «🔴 `scripts/check-icons.mjs:58-63` — the new component exemption … skips a real sprite consumer»
- ціна: ~20 хв (13:11:48 → 13:32:04: два implement, два verify і review раунду 2)
- причина: свідомий вибір людини. Селектор чесно позначив обидва зауваження як неблокуючі й рекомендував прийняти (правило loop budget виконано). Сам фікс посилив guard: перевірку `icon:` у TS-конфігах. Але через неї на мержі спрацював хибнопозитив на spec-фікстурі dev. Рев'юер раунду 2 це передбачив у «Noted»
- урок: немає — система показала правильну рекомендацію; дорожчий раунд обрали усвідомлено і за реальну користь
- повторюється: вперше
- існуючий урок: немає

## Тертя 3 · system · `.claude/rules/verify-design.md` · негативні сценарії нового скрипта були `check`-рядками для verify, тому дві вади check-icons побачив лише verify
- що сталось: verify раунд 1 дав FAIL 16/18 на двох рядках AC4: невідоме ім'я друкувалося без `:line`, self-closing `<symbol …/>` не парсився. Далі fix round 1 і verify раунд 2 (E15, E16). Implementer у своєму циклі `fe-check ac <n>` ці рядки не бачив: вони не `unit`
- доказ: `scenarios.md:103` — «Icon inventory check script · An unknown name fails the check | AC4* … | check | `node scripts/check-icons.mjs` with a temporary `name="no-such-icon"`» · `verify.md` round 1 — «Verdict: FAIL (18/18 tested — 2 FAILED: unknown-name file:line missing; literal self-closing orphan symbol not detected)»
- ціна: ~8 хв (fix 12:36:25–12:39:26, перевірка двох рядків у verify раунду 2 — 12:42–12:45, гейт ~2 хв). Розширення PAGE-01 і red-proof у тому ж раунді — окрема робота verify, не рахую
- причина: `★ check` за `verify-design.md` — це «детермінована команда», але виконує її verify після implement, а не implementer до свого `done`
- тип: gap
- урок: немає — якби implementer сам ганяв `check`-рядки, він спіймав би лише `:line`. Self-closing символ — це вибір verify-агента для Given («a temporary orphan `<symbol>`»), тож раунд однаково відбувся б
- спрацювало б: ні → урок не пропоную
- повторюється: ISTL-7691 (той самий файл, інша форма)
- існуючий урок: L-011 (Technique per shape) — обирає техніку, але хто виконує `check`, не каже

## Тертя 4 · system · `.claude/agents/spec-author.md` · RED-спек «file прибрано» через host-шаблон `[file]`, а після видалення входу такий спек не компілюється AOT і валить весь сьют
- що сталось: implementer тричі отримав FAIL сьюту (E9, E10, E11) і зупинився: «Implementer зупинився на хибному RED-спеку». Довелося ставити гейт «Спек» і переписувати через `componentRef.setInput` + NG0303, а потім робити re-snapshot spec-tamper
- доказ: `session-trace.md` E10 — «[implementer] … RESULT: FAIL (test) in 60 s» · `state.md` — «note: implement gate: Спек — Переписати через setInput (file-binding scenario: AOT test build makes the [file] host uncompilable; assert NG0303 on componentRef.setInput)»
- ціна: ~6 хв (з 11:39:31 до hand-back о 11:43:53, далі гейт і переписування spec-author ~1 хв)
- причина: `spec-author.md` § Do 3 вимагає, щоб спек компілювався і був червоним уже зараз. На `origin/main` він компілювався, бо `file` тоді ще був входом. Що він перестане компілюватися саме тоді, коли зміна пройде, інструкція не передбачає
- тип: gap
- урок: сценарій «вхід/вихід прибрано» перевіряють через `componentRef.setInput` → NG0303, а не через host-шаблон із прив'язкою до нього
- зміна: agent · `.claude/agents/spec-author.md` § Do 3 — один рядок правила, натомість прибрати історію ISTL-7787 і дві ремарки-історії (усе це переходить у `.claude/rationale/spec-author.md` § L-<nnn>) · −18 B (+201 / −219)
  ```diff
  -   text after the last key as well as the emitted value. ISTL-7787: `type()` set `1960` in one event,
  -   so the per-keystroke clamp that turned the first `1` into `1900` (then `19009` → `2010`) stayed green.
  +   text after the last key as well as the emitted value.
  @@ Do 3
  -   type-checks every spec and what it imports, and a separate tsc cost 28 s per run; the first run with
  +   type-checks every spec and what it imports; the first run with
  @@
  -   `until`/`sleep`/`pgrep` wait loop — that is how phases hung; `RESULT: TIMEOUT` twice → STOP and
  +   `until`/`sleep`/`pgrep` wait loop; `RESULT: TIMEOUT` twice → STOP and
  @@
      the implementer replaces it. A spec that still does not compile is a `setupErrors` entry.
  +   An input/output the plan removes: assert `componentRef.setInput('<name>', …)` throws NG0303 — a host
  +   template binding to it stops compiling after the removal and breaks every spec (L-<nnn>).
  ```
- чому не скрипт: чи скомпілюється спек після зміни, залежить від того, який вхід план прибирає. `spec-tamper.sh` бачить лише текст спека, а лінт на `[x]=` у host-шаблонах ловив би і кожну законну прив'язку
- спрацювало б: так. Spec-author читає Do 3 саме тоді, коли пише спек; сценарій тут буквально «заборона file», тобто прибраний вхід. Спек одразу вийшов би у формі setInput, і implementer би не зупинявся
- повторюється: вперше
- існуючий урок: немає (L-010 — інша пастка того ж файла, про введення з клавіатури)

## Тертя 5 · system · `.claude/skills/dev-push/SKILL.md` · диспут «комітимо check-icons.mjs після рев'ю?» сприйняли як питання про e2e, і людині довелося повторити «e2e не заливаємо»
- що сталось: на review-гейті людина вже сказала, що e2e не заливаємо (E21, нотатку записано). На push-гейті питання з header «Рев'ю» про файл, якого рев'юер не бачив у фінальному вигляді (ліміт 2 раунди), прочитали як питання про тести. Відповідь: «Ти ж пам'ятаєш що e2e тести ми не заливаємо» (E34). Вибір показали ще раз, уже з поясненням, що check-icons.mjs — це node-скрипт у FE-репо
- доказ: `session-trace.md` E34 — «Рев'ю: вільний текст «Ти ж пам'ятаєш що e2e тести ми не заливаємо»» · `state.md` — «note: ship gate: Other — e2e тести не заливаємо (reminder on the check-icons.mjs question; re-presented)»
- ціна: ~3 хв (очікування 10:39:07 → 10:40:30 і повторний показ до 10:42:33) · без втрат точності
- причина: файл названо шляхом без слова про те, що він робить, одразу після розмови про e2e. Сам диспут був правильний
- тип: gap
- урок: немає — разове формулювання. Правило на кшталт «у диспуті казати, що це за файл» роздуло б `phase-report.md` (ширший висновок: чим той файл є) заради 3 хвилин
- спрацювало б: ні → урок не пропоную
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- Нотатка `/dev-push` у `state.md` (10-14) — «5 conflicts with dev (…) carry dev's new symbols into icons.svg, re-run check-icons». Через 5 днів мерж почався саме з цього плану: перший селектор з'явився о 15:20:05, через 75 с після `/dev-merge`.
- На план-гейті `check-icons.mjs` написали вже в кроці 1, а не відклали на крок 6 (`plan.md` Open question 1 — «[x] … write it now, committed»). На merged tree саме він побачив 2 символи-сироти і spec-фікстуру dev (0a74bab6:494). Без нього вийшло б «зелено».
- `merge-to-dev.sh --verify` перед гейтом, експорт конфліктів і фікси, складені в той самий merge-коміт: гейт показав верифіковане дерево (2309 тестів), а dev отримав один коміт. «PR #922 MERGED 2026-10-19T15:33:44Z» (0a74bab6:612).

## Без уроку
- tech · `window-width.store.spec.ts` двічі падав у холодному сьюті й проходив окремо (E17, E26: «Cannot configure the test module when the test module has already been instantiated»), ~4 хв на перезапуски. Спек — з `main` (ISTL-7693, `8a71b4459`), лагодити треба у FE-репо, а не в OS. Якщо це повториться на інших тікетах, fe-check може сам перезапускати впалі файли окремо.
- Раунд prettier у merge-коміті (0a74bab6:539–552, ~2 хв): python-правка main loop залишила багаторядкові `<app-icon>`, наступний виклик виправив `eslint --fix`, людина не втручалась — шум.
- Питання про залишки по тікетах ISTL-7706/7707/7710/7711 (E41–E45, ~4 хв на окремі grep по 5 work-dir, E43 з помилкою): власне питання людини, команди «що лишилось по тікетах» в OS немає. Трапилось уперше, тому без уроку; за проханням людини записано в пам'ять.
- E19 додатковий red-proof для PERF-01 (~4 хв) — людина хотіла більше доказів, свідомий вибір. E37 (FE-Impact не завантажено) і E33 (рев'юер Dmytro) — рішення людини без втрат.
- E16, E18: `/dev-e2e` набрано, поки агент ще працював; main loop відповів станом, ~1 хв — шум.
- «Noted» рев'ю раунду 2 («a future spec fixture `icon: 'test-icon'` would fail the check») справдився на мержі (~1 хв). Noted за задумом на гейт не виносять — без уроку.
- E40, E48 «loop» — це повторюваний префікс команд (state-log, scratchpad), а не цикли.
