---
key: ISTL-7711
retro: 1
kind: session
round: live
date: 2026-10-19T16:35:41+03:00
sessions: 4
lost: 36
---
# ISTL-7711 · ретро сесії 1 — 146 видалених файлів дійшли до dev, але rebase перед push зробив PR конфліктним, і на мержі довелося збирати дерево двічі

## Як пройшло
- шлях: research → workspace → plan → certify → implement → verify ×2 (гейт попросив прямі докази) → review → implement (фікс r1, 2 🟡) → verify → review → [ручний тест 10-16: verify r3, коміт без push] → push (10-19, rebase на origin/main) → merge ×2 (`--take-feature` дав червоне дерево → `--take-dev`). Фазових сесій 4; ще 8 побічних сесій у трейсі — це робота над самою OS, а не над тікетом.
- час: робота ~1:28 · чекання на людину ~0:41 · втрачено на тертя ~36 хв
- точність: PR #937 простояв CONFLICTING з 11:52 до 16:28, тож CI на ньому не запускався і Дмитро рев'юїв без CI. Змерджене дерево один раз вийшло червоним, але скрипт зловив це до push. Делта MODIFIED ледь не стерла 4 живі сценарії search-filters (зловив рев'юер). AC9/AC10 спершу оцінили за непрямими доказами.

## Тертя 1 · tech · `.claude/scripts/fe-check.sh` · невживані private-інжекції пережили видалення і коштували окремий раунд фіксу
- що сталось: на implement-гейті користувач вирішив прибрати «сироту» в `signup.component.ts`: `@HostListener`, `exitIntentShown` і `EXIT_INTENT_SESSION_KEY`. Інжекції `dialogService` і `sessionStorageService`, які використовував тільки той закоментований обробник, лишились. Рев'юер записав їх як 🟡 «Out of the agreed scope», гейт рекомендував прийняти, а користувач обрав `Виправити`. Вийшов повний цикл implement → verify → review заради −17 рядків (E21, E22, E24, E25–E29).
- доказ: `review.md` — «🟡 `signup.component.ts:74–75` — `dialogService` and `sessionStorageService` are injected but unused (dead before this round; their only use was the commented handler). Out of the agreed scope.» · `state.md` — «note: review gate: Фікс — Невживані інжекції signup + Дубль-it у спеку → fix-list round 1 (2 items)»
- ціна: ~17 хв — від відповіді на гейт E21 (13:34:28) до кінця review r2 (13:52:11): селектор «Фікс» 3,5 хв, повторний показ після хука 1 хв, implement 5 хв, verify 4 хв, review 1 хв, гейти 2 хв
- причина: `tsconfig.json` фронтенду не вмикає `noUnusedLocals`, тому ні tsc, ні eslint не позначають `private readonly x = inject(…)`, яке ніхто не читає. Коли видаляють члена класу, його залежності механічно не підмітаються. Рішення користувача було правильним для тікета про мертвий код. Втрата в тому, що це не помітили в раунді 1.
- урок: прохід tsc у `fe-check.sh` збирає TS6133/TS6138 (оголошено, але не читається) у файлах, які диф змінив, і показує їх рядками 🟠, без 🔴 і без додаткового прогону
- зміна: script · `.claude/scripts/fe-check.sh` § step_tsc — `--noUnusedLocals` на проході `tsconfig.app.json`; 6133/6138 відфільтровано з вердикту, у змінених (M) файлах вони стають 🟠
  ```bash
  # step_tsc, the tsconfig.app.json pass: one run, unused-member diagnostics split off the verdict
  run tsc "$BIN/tsc" -p "$cfg" --noEmit $([ "$cfg" = tsconfig.app.json ] && echo --noUnusedLocals) || { ok=$?; [ $ok -eq 124 ] && break; }
  # after the loop:
  mapfile -t MOD < <(git -C "$WT" diff --name-only --diff-filter=M origin/main -- '*.ts')
  grep -E 'error TS61(33|38)' "$LOGS/tsc.log" | grep -F -f <(printf '%s\n' "${MOD[@]}") | head -8 \
    | sed 's/^/🟠 unused — /'                                   # advisory: never a FAIL
  real=$(grep 'error TS' "$LOGS/tsc.log" | grep -vcE 'error TS61(33|38)')
  [ "$ok" -ne 124 ] && { [ "$real" -eq 0 ] && ok=0 || ok=1; }   # the verdict counts only the real errors
  ```
- спрацювало б: так. Перевірка implement r1 (дерево d559053de) показала б `signup.component.ts:74–75 … declared but its value is never read` поруч зі суперечкою «Сирота», яку гейт уже ставив, і обидві інжекції пішли б у той самий раунд
- повторюється: вперше
- існуючий урок: немає

## Тертя 2 · system · `.claude/agents/verify.md` · AC9 і AC10 оцінили за непрямими доказами, користувач попросив прогнати
- що сталось: verify r1 поставив PASS для AC9 («чанк firebase/messaging названий із розміром») і AC10 (`npm ci` · `npm run build:prod`), не запускаючи ці команди. Гейт виніс обидва рядки як «Рішення 1/2 з 3» з рекомендацією «Прийняти». Користувач обидва рази обрав «Зняти зараз» / «Прогнати зараз», і довелося запускати verify вдруге, а потім відповідати ще на окреме питання про husky (E18, E19).
- доказ: `session-trace.md` E19 — «Тулчейн: «Прогнати зараз» — варіант 2/3 (не рекомендований)» · гейт — «AC10 суджено непрямо: npm ci і build:prod не перезапускали. Достатньо?» · `scenarios.md:94` — «★ check | `npm ci` · `npm run build:prod` · `fe-check.sh ISTL-7711 lint suite` | all exit 0»
- ціна: ~7 хв — другий verify від відповіді (10:19:53Z) до `verify done` (10:26:44Z); плюс один гейт про husky
- причина: рядок `★ check` прямо називав свою команду, а агент замінив її міркуванням («Раунд 1 не чіпає package.json»). На той момент правила, яке забороняє так робити, не було.
- тип: gap
- урок: немає. Правило вже є: `agents/verify.md:30` — «A `check` row (`★ check` included) is no judgment: run its Target command…». Його додано в 145fd05 (2026-10-15 14:44), уже після цього verify (13:04–13:27). Лишилась дрібниця: Assert для AC9 вимагав назвати lazy-чанк, а `perf.sh` такого не записує («no raw stats.json»). Це разовий промах плану, дешевої механічної перевірки на нього нема.
- спрацювало б: ні → урок не пропоную (виправлення вже діє)
- повторюється: ISTL-7706, ISTL-7793 (та сама зона `agents/verify.md`)
- існуючий урок: немає (правило 145fd05 з'явилося пізніше за раунд і не могло спрацювати)

## Тертя 3 · system · `.claude/scripts/freshness.sh` · rebase рекомендували як «без конфліктів», а він створив конфлікт з dev
- що сталось: гілка відстала від origin/main на 6 комітів (E60, E61). Селектор рекомендував «Rebase і перевірка — Без конфліктів», альтернатива була «Push як є — CI перевірить мерж у dev». Rebase підтягнув з main рядок ISTL-7835 у `subscription2-edit-summary.component.html`, який у dev уже переписав ISTL-7702 (той прибрав hammerjs і swipe). У результаті PR #937 одразу став CONFLICTING, CI на ньому не стартував, а `/dev-merge` отримав конфлікт, у якому людині треба було вибирати сторону, і цей вибір пішов не туди (тертя 4).
- доказ: `session-trace.md` E61 → селектор `3b2c405e:141` — «🟢 спільних файлів 0 … Робимо rebase на origin/main?» / «Rebase і перевірка — Рекомендую. Без конфліктів» · `state.md` — «PR CONFLICTING with dev on subscription2-edit-summary.component.html (main ISTL-7835 vs dev, not ours) so CI has not run» · перевірка: `git merge-tree --write-tree e3ac69286 60a87a6a0` (гілка до rebase) → exit 0, без конфліктів; той самий dev з 643332b76 (після rebase) → конфлікт у цьому файлі
- ціна: ~5 хв (селектор rebase і `fe-check gate` на новій базі 08:48:17→08:51:35, перший селектор конфлікту на мержі 16:20:51→16:22:12) · точність: PR без CI 4,5 год, рев'ю без CI · далі ланцюжком тертя 4 (~6 хв)
- причина: `freshness.sh` прогнозує конфлікти з dev тільки для поточного дерева. Для дерева, яке вийде після rebase, такого прогнозу нема. Тому «без конфліктів» у селекторі означало «без конфліктів з main». Про конфлікт з dev, який з'явиться після rebase, селектор не знав.
- тип: gap
- урок: коли гілка відстала, перед rebase прогнати той самий пробний мерж у dev для дерева, яке вийде після rebase. Якщо конфліктів стає більше, дати окремий рядок 🟠 і токен у NEEDS-DECISION
- зміна: script · `.claude/scripts/freshness.sh` § conflict forecast — другий проб для `stale-branch`
  ```bash
  # rebase forecast: origin/main + this branch (what the rebase would produce), merged into origin/dev
  if [ "$BEHIND" != "0" ] && [ "$SHIPPED" != true ] && [ -n "$DEV_SHA" ] && [ "$code" = "0" -o "$code" = "1" ]; then
    if rb="$(git -C "$WT" merge-tree --write-tree --no-messages "origin/$DEF" HEAD 2>/dev/null | head -1)" \
       && [ -n "$rb" ] && git -C "$WT" merge-tree --write-tree "origin/$DEF" HEAD >/dev/null 2>&1; then
      c="$(git -C "$WT" commit-tree "$rb" -p "origin/$DEF" -m rebase-probe)"
      mapfile -t RB < <(git -C "$WT" merge-tree --write-tree --name-only --no-messages "origin/$DEV" "$c" | tail -n +2 | sed '/^[[:space:]]*$/d')
      if [ "${#RB[@]}" -gt "${#CONFLICTS[@]}" ]; then
        echo "🟠 після rebase — конфлікти з origin/$DEV: ${#RB[@]} (зараз ${#CONFLICTS[@]}): $(printf '%s\n' "${RB[@]##*/}" | head -3 | paste -sd' ' -) — push як є лишає PR без конфлікту"
        DECIDE+=("rebase-adds-dev-conflicts")
      fi
    fi
  fi
  ```
- спрацювало б: так. 10-19 о 11:47 проб показав би «після rebase — конфлікти з origin/dev: 1 (зараз 0): subscription2-edit-summary.component.html», і рекомендацію «Без конфліктів» уже не можна було б написати. «Push як є» дав би PR без конфлікту, на ньому пройшов би CI, мерж був би чистим і тертя 4 не сталося б
- повторюється: вперше
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/merge-to-dev.sh` · селектор конфлікту не сказав, що версія feature не скомпілюється
- що сталось: скрипт правильно позначив файл як кандидат на `--take-dev`, і селектор рекомендував «Версія dev». Опис варіанта feature звучав так: «поверне в dev card і (swipe) з main». Те, що dev уже видалив `onSwipe()` з `.ts` цього компонента, у селекторі не прозвучало. Користувач обрав feature, змерджене дерево вийшло червоним, мерж скасували і зібрали заново з `--take-dev` (E65).
- доказ: `session-trace.md` E65 — «Мерж: «Версія feature» — варіант 2/3 (не рекомендований)» · селектор `fb493d0f:112` — «--take-feature — поверне в dev card і (swipe) з main» · `fb493d0f:139` — «🟠 у dev з компонента видалено onSwipe() · 🟠 версія feature викликає (swipe)="onSwipe($event)" — методу немає»
- ціна: ~6 хв — 13:22:12→13:27:38: червоний verify 81 с, другий селектор 2 хв, перезбирання 96 с
- причина: позначка L-003 тільки каже, чиї коміти зачепили файл. Наслідок для збірки вона не перевіряє: шаблон з feature викликає метод, якого немає в `.ts` з dev. Цей наслідок виявився лише після 80-секундного verify і тільки після того, як людина вже вибрала.
- тип: gap
- урок: для CONTENT-конфлікту в шаблоні `*.component.html` зіставити виклики `name(` у feature-стороні з `.component.ts` того ж компонента в dev і назвати відсутні до гейту
- зміна: script · `.claude/scripts/merge-to-dev.sh` § report_categories — рядок-наслідок під кожним `.component.html` у CONTENT
  ```bash
      # a template conflict: a method the feature side calls that dev's own .ts no longer has → --take-feature won't build
      if [[ "$f" == *.component.html ]]; then
        mb=$(git -C "$REPO" merge-base "origin/$DEV" "origin/$FEATURE")
        miss=$(git -C "$REPO" diff "$mb" "origin/$FEATURE" -- "$f" | grep '^+' | grep -oP '\b[a-zA-Z_]\w*(?=\()' | sort -u \
          | while read -r m; do git -C "$REPO" show "origin/$DEV:${f%.html}.ts" 2>/dev/null | grep -qw "$m" || echo "$m()"; done | paste -sd' ' -)
        [ -n "$miss" ] && printf '         ↳ 🔴 --take-feature breaks the build: %s not in dev'"'"'s %s\n' "$miss" "${f##*/}" | sed 's/\.html/.ts/' >&2
      fi
  ```
- спрацювало б: так. Перший селектор мержу отримав би рядок «🔴 --take-feature breaks the build: onSwipe() not in dev's subscription2-edit-summary.component.ts», варіант feature перестав би бути правдоподібним, і червоної збірки не було б
- повторюється: ISTL-7691 (L-003, той самий крок `merge-to-dev.sh`, інший його аспект)
- існуючий урок: L-003 спрацював (кандидат `--take-dev` позначено, рекомендація правильна), але він показує лише, чий рядок, а не що станеться зі збіркою. Пропоную розширити L-003, а не додавати дубль

## Тертя 5 · system · `.claude/scripts/scenarios-lint.sh` · делта MODIFIED мовчки викидала 4 живі сценарії
- що сталось: планер записав `## MODIFIED Requirements` «Elements pinned to the bars ride with them» тільки з новим сценарієм. `/dev-spec-sync` замінює блок за назвою цілком, тож 4 сценарії ISTL-7767 зникли б із живої специфікації. `scenarios-lint.sh` перед plan-гейтом цього не помітив. Зловив рев'юер, і головний цикл виправив артефакт на гейті.
- доказ: `review.md` round 1 — «🔴 `work/ISTL-7711/scenarios.md:55–61` — the MODIFIED requirement … carried only the new scenario; `/dev-spec-sync` replaces a requirement block by name, so the 4 living scenarios … » · `state.md` — «review round 1 blocking (scenarios.md MODIFIED block dropped 4 living scenarios) resolved in the artifact at the gate»
- ціна: ~1 хв (виправлення 10:32:14→10:32:49) · точність: якби рев'юер пропустив, спек-синк стер би 4 вимоги
- причина: lint звіряє MODIFIED з живою специфікацією лише за назвою вимоги (перевірка «phantom»). Повноту блоку сценаріїв він не дивиться. Шаблон планера на той момент цього не вимагав. Прозове правило «restate every scenario» додано в c36dded 2026-10-19, тобто вже після раунду.
- тип: gap
- урок: у кожному MODIFIED-блоці мають бути всі `#### Scenario:` живої вимоги дослівно, або сценарій має бути названий у `_Was:`. Лінт перевіряє це і валить план. Прозу в шаблоні планера, яку замінює ця перевірка, прибрати
- зміна: script + consolidate · `.claude/scripts/scenarios-lint.sh` § flush_req · `.claude/agents/planner.md` § шаблон MODIFIED · −201 B
  ```bash
  # flush_req(), after the no-scenario check: MODIFIED replaces the living block by name
  if [ "$SECTION" = "MODIFIED" ] && [ -f "$SPEC" ]; then
    d=$(awk -v s="$CUR_LN" 'NR>s && /^#{2,3} /{exit} NR>=s' "$F")
    while IFS= read -r t; do
      grep -qxF "#### Scenario: $t" <<<"$d" || grep '^_Was:' <<<"$d" | grep -qF "$t" || \
        fail "$CUR_LN" "MODIFIED '$CUR_REQ' drops the living scenario '$t' — spec-sync replaces the whole block: restate it verbatim, or name it in _Was:_ when that behavior is gone"
    done < <(awk -v w="### Requirement: $CUR_REQ" '$0==w{f=1;next} f&&/^#{2,3} /{exit} f&&sub(/^#### Scenario: /,"")' "$SPEC")
  fi
  ```
  ```diff
  --- .claude/agents/planner.md
  -_(MODIFIED replaces the whole block: restate every scenario of the living spec's requirement that still
  -holds, verbatim, plus the changed / new ones — a scenario left out is deleted from the spec.)_
  ```
- спрацювало б: так. `scenarios-lint.sh ISTL-7711` запускали перед plan-гейтом, і він би впав на 4 сценаріях з `specs/search-filters/spec.md:1683–1695`, тож планер виправив би блок ще до рев'ю
- повторюється: ISTL-7691, ISTL-7793 (зона `scenarios-lint.sh`) · зона `agents/planner.md` 7×
- існуючий урок: немає. L-001 стосується блоків capability, а не повноти MODIFIED. Прозове правило в planner.md з'явилося пізніше за раунд

## Що спрацювало
- `merge-to-dev.sh --verify` збирає і тестує змерджене дерево до push. Червоне дерево після `--take-feature` у dev не потрапило: `fb493d0f:124` — «🔴 unit suite RED on the merged tree», селектор — «Змерджене дерево червоне, нічого не запушено».
- L-003 спрацював: скрипт позначив файл як «no own commit of the branch touches it — --take-dev candidate», і рекомендація селектора («Версія dev») була правильною. Не прибирати.
- Одиночний рев'юер на диф із 146 видалень пройшовся grep-ом по 68 базових іменах, 53 селекторах і 75 символах і зловив MODIFIED-делту в контракті (`review.md` round 1), хоча код цієї помилки не містив.

## Без уроку
- E2, E4, E6, E9, E10: шум. Помилку виправив наступний же виклик, людина не втручалась.
- E11: `spec-tamper.sh accept` не вмів записати видалений спек. Уже виправлено: `spec-tamper.md` тепер показує «🟢 benign … removed with its code».
- E13, E58: `phase-launch-guard.sh` відмовив запускати фазу без кліку, і це його робота (E58 — push назовні). Агент один раз повторив відхилений виклик (`3b2c405e:67`, `:77`), це секунди. E24: окремий multiSelect «Фікс» без варіанта запуску дав один зайвий клік, ~1 хв.
- E47–E49: дошка `/my-leads` порожня під час завантаження. Так само на origin/main, це не 7711, а належить ISTL-7710. ~8 хв ручної перевірки, OS тут нічого не виправить.
- Маршрути `/subscription2` і `/premium2` у `scenarios.md` планер вивів з назв папок. Verify-агент сам знайшов `/autobuy-coupon-club` і `/premium/:id`, втрат 0 хв.
- Між рев'ю і push минуло 4 дні (ручний тест, коміт без push) за рішенням користувача. Через цю паузу main пішов уперед, а далі див. тертя 3.
- Очікування людини на селекторах (32 хв на запуску push, 15 хв на FE-Impact) — це паузи, а не тертя.
- Побічні сесії 10-16 і 10-19 (E34–E44, `a95ef35d`, `0ae25f80`) — розробка самої OS, не цей тікет.
