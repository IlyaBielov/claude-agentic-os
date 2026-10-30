---
key: ISTL-7858
retro: 3
kind: session
round: live
date: 2026-10-28T17:10:00+02:00
sessions: 1
lost: 8
---
# ISTL-7858 · ретро сесії 3 — раунд 2 (прибрати тултіп Priority) пройшов за одну сесію без жодного loop-back; хвилини втрачено на таймаутах набору тестів під навантаженням і на застарілому блоці спека

## Як пройшло
- шлях: research → retro (повернення, L-105) → plan (auto-гейт) → implement ×2 (одна автоповторна спроба в межах фази) → review (auto PASS) → push → merge → close. Раунди review, verify і specs не повторювались.
- час: робота ~0:58 · чекання на людину ~0:09 (push ~4 хв, merge ~4 хв, retro ~1 хв) · втрачено на тертя ~8 хв
- точність: без втрат точності. Регресійний спек довів red на origin/main (`red-proof` PROVED), обидва рядки verify PASS. Єдина зміна спека після заморожування (видалення застарілого блоку) пройшла через `spec-tamper accept`.

## Тертя 1 · tech · `.claude/scripts/merge-to-dev.sh` · повний набір unit-тестів двічі впав на таймаутах 5000 ms під навантаженням від сусідніх сесій, повтор без змін зелений
- що сталось: перший прогін Check gate дав FAIL (suite) у 13 спеках, не пов'язаних із тікетом; round 2 на тому самому дереві пройшов. Перевірка змерженого дерева на `/dev-merge` (E13, 3 хв) дала 15 червоних файлів і 24 тести: 20 × `Test timed out in 5000ms`, 2 × `Hook timed out in 10000ms`, 1 AssertionError. Після цього main loop сам діагностував причину (`uptime`, `ps`) і вручну запустив `--verify --continue`: 297/297 зелені.
- доказ: `session-trace.md` E13 — «merge · slow — 3m» · `state.md` — «suite: first gate run 5000 ms timeouts in 13 unrelated specs (CPU load), re-run 204/204 green» · `check.md` — «round 1 … FAIL (suite)» / «round 2 … PASS» · транскрипт `cb2fd9d0:975` — `ng test --no-watch --include=…` чужої сесії (247 % CPU), warm-runner ISTL-7918, esbuild ISTL-7911 · селектор мержу — «перший прогін впав на таймаутах (навантаження 44 від сусідніх сесій), повтор зелений без жодних змін»
- ціна: ~5 хв. Check: 16:30:56 → 16:32:57, ~2 хв без участі людини. Merge: з 14:52:51Z до 14:55:12Z, ~2,5 хв на діагностику й повний повтор, перш ніж людина побачила селектор.
- причина: на 16 ядрах load average сягав 44: працювали warm-runner'и, serve і агенти паралельних сесій. Heavy-лок серіалізує лише cold suite, build, e2e і proof, тож від цього навантаження не захищає: suite у Check ішов під локом і все одно впав. До того ж `npm run test:ci` у `merge-to-dev.sh:423-427` лок не бере взагалі, хоча `rules/os-internals.md` § res-guard обіцяє «ONE heavy job at a time machine-wide (the cold suite …)». `red_on_base` (L-065) спрацьовує лише при ≤ 5 червоних файлах. Тут їх було 15, тому він мовчав, а його питання («чий це збій») сюди й не пасує.
- урок: якщо повний набір тестів червоний і в лозі є таймаути, червоні файли один раз проганяють окремо. Усі зелені → рядок 🟠 «flaky під навантаженням» на гейті замість червоного дерева. Сам набір іде під heavy-локом.
- зміна: script · `.claude/scripts/merge-to-dev.sh` § run_checks (блок unit suite) + підключення `lib/heavy.sh` у шапці; історія → `.claude/rationale/merge-to-dev.md` § L-<nnn>
  ```diff
  +. "$(dirname "${BASH_SOURCE[0]}")/lib/heavy.sh"
  ...
  +  heavy_enter "merge-to-dev ${KEY:-$FEATURE} suite" 1200 || { echo "🔴 heavy lock busy ($(cat "$(lock_path heavy).holder" 2>/dev/null)) — re-run --verify --continue"; return 1; }
     if grep -q '"test:ci"' "$SCRATCH/package.json" 2>/dev/null; then
  -    ( cd "$SCRATCH" && npm run test:ci ) >>"$LOG" 2>&1; rc=$?
  +    ( cd "$SCRATCH" && npm run test:ci ) >>"$LOG" 2>&1 6>&-; rc=$?
     else
  -    ( cd "$SCRATCH" && npx ng test --no-watch ) >>"$LOG" 2>&1; rc=$?
  +    ( cd "$SCRATCH" && npx ng test --no-watch ) >>"$LOG" 2>&1 6>&-; rc=$?
     fi
  +  # red with timeouts in the log: the red files once more, alone; all green → flaky under load, shown at the gate (L-<nnn>)
  +  if [ "$rc" -ne 0 ] && strip_ansi <"$LOG" | grep -q 'timed out in'; then
  +    local reds=(); mapfile -t reds < <(strip_ansi <"$LOG" | grep -oE 'FAIL +([^ ]+ +)?src/[^ >]+\.spec\.ts' | awk '{print $NF}' | sort -u)
  +    if [ "${#reds[@]}" -gt 0 ] && ( cd "$SCRATCH" && npx ng test --no-watch $(printf -- '--include %s ' "${reds[@]}") ) >"$LOG.rerun" 2>&1 6>&-; then
  +      echo "   🟠 flaky under load ($(cut -d' ' -f1 /proc/loadavg)): ${#reds[@]} spec file(s) red in the full run, green alone — $LOG"; rc=0
  +    fi
  +  fi
  +  heavy_leave
     strip_ansi <"$LOG" | grep -E "Test Files|^\s*Tests " | tail -2 | sed 's/^/   /'
  ```
- спрацювало б: так, частково. На merge окремий повтор 15 файлів (~1 хв) замінив би діагностику й повний повтор (~2,5 хв), а селектор відразу показав би рядок 🟠. Check (~2 хв, без людини) ця зміна не покриває: якщо тертя повториться там, той самий блок піде в `fe-check.sh` § step_suite.
- повторюється: зона `merge-to-dev.sh`: ISTL-7708, ISTL-7710, ISTL-7711, ISTL-7793 (інші причини). Флейк під паралельним навантаженням уже траплявся в ISTL-7707 retro-1 (`window-width.store.spec`, тоді `tech` без уроку).
- існуючий урок: L-065 обмежений ≤ 5 червоними файлами (тут 15) і відповідає на інше питання: чий збій, а не навантаження

## Тертя 2 · system · `.claude/workflows/implement-flow.js` · план велів ЗАМІНИТИ блок спека :79-90, spec-author лише дописав новий, і перший прогін implement зупинився на Green, бо спек не компілювався
- що сталось: Red-етап дописав блок «Блок пріоритету без іконки «?» і тултіпа» і не прибрав старий блок `:79-90`, який читає `tooltipText`. Implementer видалив `tooltipText` (крок 3 плану), і файл спека перестав компілюватись: `TS2339 … :85,88`. Implementer правильно зупинився, бо спеки міняти йому не можна. Main loop записав пункт `from check` у fix-list і перезапустив workflow з `retry: true`.
- доказ: `specs.red.md` round 1 — «The old tooltipText test (:79-90) is left untouched per the round's instructions; it goes stale once the implementer removes tooltipText» · Red-промпт (`implement-flow.js:165`) — «no feature code, no change to an existing test» · `plan.md:20` — «1. Переписати застарілий блок спека — `…:79-90`» · journal `wf_7728d7c2` green:AC2 — «The spec-author must delete lines 79-90 … I may not edit specs» · `state.md` — «note: implement stopped — green: AC2 — старий блок спека :79-90 (tooltipText) не прибрано»
- ціна: ~2 хв. Перший Green упав о 16:25:06. Повтор (Red 42 с, Green 13 с, critic 22 с) почав Check лише о 16:27:03, а мав би близько 16:25:30. Сюди входить і хід main loop між запусками. Точність: повтор перезаморозив спек (`TAMPERED 7→6`), тож на review знадобився `spec-tamper accept`.
- причина: Red-промпт забороняє чіпати наявний тест, хоча план прямо велить замінити блок, тож spec-author виконав промпт, а не план, і сам про це написав. Автоматичний in-flow перепис застарілого спека є у двох місцях. L-052 працює лише на Check (`:400-418`), до якого прогін не дійшов. L-092 спрацьовує лише у fix-раунді: `const stale = isFix && …` (`:306`). Для першого раунду, де Green зупинився на наявному спек-файлі критерію, гілки немає.
- тип: gap
- урок: якщо на Green перестав компілюватись наявний (`?`) спек-файл власного критерію, це застарілий спек: spec-author переписує його в межах того самого прогону, і Green іде ще раз. Fix-раунди так само покриває L-092.
- зміна: script · `.claude/workflows/implement-flow.js` § Green, гілка stale (розширює L-092 на перший раунд); історія → `.claude/rationale/implement-flow.md` § L-<nnn>
  ```diff
  -  // a fix-round stop on an existing spec whose source sibling a fix item anchors is outdated, not a finding (L-092)
  +  // a stop on an existing spec is outdated, not a finding: a fix item anchors its source sibling (L-092), or, in a
  +  // first round, the criterion's own `?` spec file (it existed before) stopped compiling (L-<nnn>)
     const base = p => p.slice(p.lastIndexOf('/') + 1).replace(/\.spec\.ts$/, '.ts')
  -  const stale = isFix && r && r.verdict !== 'PASS'
  -    ? [...new Set((String(r.stopReason || '').match(/[\w./-]+\.spec\.ts/g) || []))].filter(sp => items.some(f => f.includes(base(sp)))) : []
  +  const said = r ? `${r.stopReason || ''} ${r.lastResult || ''}` : ''
  +  const stale = !r || r.verdict === 'PASS' ? []
  +    : isFix ? [...new Set((String(r.stopReason || '').match(/[\w./-]+\.spec\.ts/g) || []))].filter(sp => items.some(f => f.includes(base(sp))))
  +    : /\bTS\d{4}\b/.test(said) ? missingOf(`AC${ac.n}\t?`).map(l => l.split('\t')[1].slice(1))
  +        .filter(p => (said.match(/[\w-]+(?:\.[\w-]+)*\.spec\.ts/g) || []).some(n => p.endsWith(n))) : []
  ```
- спрацювало б: так. Стоп містив `TS2339` (`lastResult`) і `priority.component.spec.ts:79-90` (`stopReason`), а `missing` цього прогону мав рядок `AC2\t?src/…/auto-match-subscription-priority.component.spec.ts`. Гілка запустила б `outdated:spec-author` (~40 с) і повторний Green у тому самому workflow, без зупинки, fix-list і другого Red. Обмеження `?` і `TS\d{4}` не дають переписати свіжий спек, який implementer вважає хибним: таке, як і раніше, іде в STOPPED.
- повторюється: зона `implement-flow.js`: ISTL-7793, ISTL-7856, ISTL-7858 (r1, Тертя 4), ISTL-7911
- існуючий урок: L-092 обмежений fix-раундом (`isFix &&`), L-052 обмежений Check; перший раунд зі стопом на Green не покрив жоден

## Тертя 3 · system · `.claude/skills/dev-push/SKILL.md` · гейт push запитав, де розв'язувати конфлікт із dev, хоча правило git flow допускає лише один варіант; на merge те саме спитали вдруге, по файлах
- що сталось: `freshness.sh` дав `NEEDS-DECISION (dev-conflicts)` (E10), і skill звелів винести це як диспут на гейт push. У питанні «Конфлікти» було два варіанти: `У мерж-коміті` і `Обговорити`, тобто справжньої альтернативи не було. Цю ж відповідь людина дала і в r1. На `/dev-merge` ту саму розв'язку (прибрати іконку разом з `IconComponent`) запитали ще двома питаннями `html` / `ts`.
- доказ: транскрипт `cb2fd9d0:804` — Q «Конфлікти … Розв'язуємо його в мерж-коміті на /dev-merge (прибрати іконку з обох боків разом з IconComponent)?» opts `['У мерж-коміті', 'Обговорити']` · `r1/round.md` — «ship gate: Конфлікти — У мерж-коміті (/dev-merge)» · `dev-push/SKILL.md:55` — «`NEEDS-DECISION (dev-conflicts)` → a dispute at the ship gate naming the files»
- ціна: ~1 хв. Це одне з трьох питань селектора push (очікування 14:41:16 → 14:44:25Z) плюс 51 с на повторному питанні про конфлікти на merge.
- причина: `dev-push/SKILL.md:55` перетворює відомий прогноз на диспут. `CLAUDE.md:80` («conflicts with `dev` are resolved in the merge commit by `merge-to-dev.sh`») уже вирішив, як розв'язувати, а `phase-report.md:114` каже, що питання без справжньої альтернативи не належить людині. Справжній вибір («яку сторону брати») і так з'являється на `/dev-merge` з hunks у preview.
- тип: adherence — `.claude/rules/phase-report.md:114` («A question that cannot be put that way is not the person's — decide it»), заглушене `dev-push/SKILL.md:55`
- урок: прогноз конфліктів із dev на push — рядок «Зверни увагу» з файлами, а не диспут; сторону для кожного файлу людина обирає один раз, на `/dev-merge`
- зміна: consolidate · `.claude/skills/dev-push/SKILL.md` § 1 (a) · −17 B; історія → `.claude/rationale/dev-push.md` § L-<nnn>
  ```diff
  -     `NEEDS-DECISION (dev-conflicts)` → a dispute at the ship gate naming the files (resolved in the merge
  -     commit at `/dev-merge`, never by merging dev in) · any other `NEEDS-DECISION` → STOP and ask.
  +     `NEEDS-DECISION (dev-conflicts)` → a `Зверни увагу` line naming the files (`/dev-merge` resolves them;
  +     never merge dev in) · any other `NEEDS-DECISION` → STOP and ask.
  ```
- чому не скрипт: скрипт уже каже правду (`NEEDS-DECISION`, бо `/dev-implement` на ньому зупиняється). Хибна лише інструкція skill'а, яка робить із цього диспут на гейті push.
- спрацювало б: так. Питання «Конфлікти» на push не з'явилося б, а файли лишились би в рядку «Зверни увагу». Те саме питання r1 теж зникло б.
- повторюється: ISTL-7858 r1 (той самий гейт). ISTL-7787 retro-4 і ISTL-7708 retro-3 визнали `dev-conflicts` «не тертям», але там ішлося про `/dev-implement` і про сам прогноз, а не про диспут на push.
- існуючий урок: немає

## Що спрацювало
- Диспут plan-panel («відновити e2e-тести r1») закрито без людини з джерел: memory `feedback_testing_defaults` і відповідь r1 на гейті push «e2e — Не пушити» (`state.md` — «note: plan settled — …»). Plan пройшов auto-гейтом за 6 с: `phase-report.md` § 3 спрацював як задумано.
- Регресію довів скрипт, а не слово агента. `red-proof` дав «AC2 red first … PROVED» на origin/main, `spec-tamper check --prove` — «red on an assertion without the feature». Тобто спек справді ловить повернення R1.
- Свіжа L-105 (`freshness.sh`, рядок `тікет`) відпрацювала на implement і push («🟢 тікет — без змін від research»), не зупинивши потік. `merge-to-dev.sh` експортував hunks конфлікту, і питання на merge мали preview з обома сторонами.

## Без уроку
- Review з одним reviewer замість панелі (бандл `FILES=14` рахував уже змерджений код r1; дельта r2 — 4 файли) і CodeRabbit, запущений пізніше (14:36:55Z замість 14:35:36Z). Відступ від `dev-review/SKILL.md` § 2a був слушним. Затримка: CodeRabbit завершився о 14:40:24Z, а verify — о 14:39:53Z, тобто ~30 с. Урок, який рахував би дельту від `merge-base` з origin/dev, коштував би більше, ніж зекономив би.
- E3 (Edit `os-internals.md` не знайшов рядок, наступний виклик знайшов), E5 (парсер виводу plan-panel без `cd`, повтор пройшов), E8 (`spec-tamper accept` без шляху, наступний виклик із шляхом прийнято) — шум: виправлено першим же наступним викликом, без людини.
- E11 — людина вибрала «Не надсилати» на питанні «Відповідь QA» (не рекомендований варіант). Loop-back не було, втрат теж.
- Verify: під час розвідки, до мока, автозбереження застосунку надіслало один реальний PATCH на власну програму `ilya-wholesaler` на dev. Драйвер сам записав це в `verify.md` § Console / network і далі мокав PATCH. Хвилин це не коштувало, і ця ціна не з ретро сесії. Якщо повториться, потрібен рядок «мокати PATCH до першого Continue» у `agents/verify.md` § Mock before you skip.
