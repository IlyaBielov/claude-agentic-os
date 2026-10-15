---
key: ISTL-7691
retro: 1
kind: session
round: live
date: 2026-10-12T17:44:09+03:00
sessions: 3
lost: 13
---
# ISTL-7691 · ретро сесії 1 — фікс двох повернень пройшов за один прохід, але контракт і спеки звірялися не з тією базою

## Як пройшло
- шлях: до флоу вручну злили main у гілку → research → workspace → plan (гейт показали двічі, бо змінився редірект) → certify 🟤 (користувач) → implement ×1 → verify ×1 → review ×1 → push → impact → merge (3 конфлікти, `--take-dev`) → retro. Повернень назад не було.
- час: робота ~0:45 (33 хв у флоу за `phase-times.sh` + ~12 хв на ручний мерж main) · чекання на людину ~0:07 на селекторах · втрачено на тертя ~13 хв
- точність: два додаткові capability (`auth-infrastructure`, `search-filters`) отримали MODIFIED лише на гейті рев'ю, хоча мали з'явитися на плані. 8 спек-файлів попередніх раундів і мержу main прийняли одним кліком (`Прийняти всі`), і ніхто в цьому раунді не дивився їхні діфи. Попереду ризик на `/dev-spec-sync`: § 3 цього скіла бере одну capability, а `scenarios.md` тепер має три блоки.

## Тертя 1 · system · `.claude/scripts/scenarios-lint.sh` · зміну спільного guard-а й util-а не оголосили в їхніх capability, а lint двічі сказав CLEAN
- що сталось: планер оголосив лише `lead-hub-filters`, хоча змінював `search-filters.utils.ts` (`pageOwnedUrlParams`). Після відповіді на гейті «Як на prod — /leads» основний цикл сам переписав план: додав `credentialRedirect` у спільний `credentialGuard`. `scenarios-lint` після цього сказав `CLEAN`. Єдиний блокер рев'ю був про незадекларований MODIFIED в `auth-infrastructure`. Коли блоки дописали, lint видав 2 хибні PHANTOM, бо читає лише перший рядок `Capability:`.
- доказ: `session-trace.md` `23fc082c:598` — «requirements=2 scenarios=9 findings=0 | CLEAN» · `review.md` — «🔴 Undeclared change to living spec `auth-infrastructure` … scenarios.md declared nothing for that capability» · `23fc082c:830` — «PHANTOM MODIFIED: 'Each entity declares the query keys it owns' does not exist in the living spec (…/lead-hub-filters/spec.md)» · `state.md` — «note: review gate: Контракт — Затвердити правку (auth-infrastructure + search-filters MODIFIED in scenarios.md)»
- ціна: ~4 хв. Між поверненням рев'ювера і `review done` 17:26:47 основний цикл перебудовував `scenarios.md` і розбирався з хибними PHANTOM, плюс одне зайве спірне питання на гейті рев'ю. Втрата точності: зміну контракту двох capability затвердили на рев'ю, а не на плані.
- причина: `agents/planner.md` § 4 вчить визначати одну capability за папкою фічі. Спільний файл (`core/guards`, util модуля) належить живій спеці іншої capability, але жодна перевірка цього не бачить. Правку плану на гейті основний цикл робить сам, без планера, тож ніхто не перевіряє, чиї вимоги вона ламає. `scenarios-lint.sh` знає лише першу capability.
- урок: кожен `*.spec.ts` зі spec map, який згадує `_Provenance:_` живої спеки іншої capability, має отримати блок цієї capability або явне «Also touches: … — чому вимоги не змінюються»; lint перевіряє кожен блок проти ЙОГО спеки.
- зміна: script · `.claude/scripts/scenarios-lint.sh` § 1 / § 3 / новий § 6 — розбір кожного `**Capability:` блоку окремо + перевірка UNDECLARED? через provenance
  ```diff
  @@ § 1 — after the CAP line
  +CAPS=(); while IFS= read -r c; do CAPS+=("$c"); done < <(grep -oP '^\*\*Capability:\s*\K[a-z0-9-]+' "$F")
  @@ § 3 — inside `case "$text" in`, as its FIRST arm
  +    "**Capability: "*)   # a multi-capability delta: each block is checked against ITS living spec
  +      flush_req; CUR_REQ=""; SECTION=""
  +      c=$(grep -oP '^\*\*Capability:\s*\K[a-z0-9-]+' <<<"$text")
  +      [ -n "$SPEC_OVERRIDE" ] || SPEC="$WS/.claude/specs/$c/spec.md" ;;
  @@ § 3 — the loop's input
  -done < <(grep -n "^#\{2,4\} " "$F")
  +done < <(grep -nE '^#{2,4} |^\*\*Capability: ' "$F")
  @@ new § 6, before the report
  +# ── 6. a spec another capability's living spec cites, with no block for that capability ──
  +# A shared guard / util is owned by the capability whose spec proves it; the planner maps ONE capability
  +# by feature folder and a gate answer can widen the change without the planner (ISTL-7691: credentialGuard).
  +declare -A DECL; for c in "${CAPS[@]}"; do DECL[$c]=1; done
  +while IFS= read -r b; do
  +  for s in $(grep -l "_Provenance:_.*\`$b\`" "$WS"/.claude/specs/*/spec.md 2>/dev/null); do
  +    c=$(basename "$(dirname "$s")")
  +    [ -n "${DECL[$c]:-}" ] || grep -qE "^Also touches: .*\b$c\b" "$F" || {
  +      fail 1 "UNDECLARED? \`$b\` is cited by the living spec of '$c' — add a '**Capability: $c**' block with the MODIFIED requirement, or a line 'Also touches: $c — <why no requirement of it changes>'"; DECL[$c]=1; }
  +  done
  +done < <(awk '/^## Spec [Mm]ap/{m=1;next} m&&/^##? /{m=0} m&&/^\|/' "$F" | grep -oE '[A-Za-z0-9._-]+\.spec\.ts' | sort -u)
  ```
- спрацювало б: так. Перевірено на копії `scenarios.md` у тому вигляді, який мав план (лише блок `lead-hub-filters`). § 6 видає UNDECLARED? для `credential.guard.spec.ts` → `auth-infrastructure` і для `search-filters.component.spec.ts` → `search-filters`, тобто рівно для того, що знайшов рев'ювер. Ще він видає `search-filters.utils.spec.ts` → `automatch-list-filters`, а це місце для рядка `Also touches:`. На фінальному файлі з трьома блоками хибних PHANTOM немає. Знахідка з'явилася б на запуску `23fc082c:598`, тобто ще на гейті плану.
- повторюється: вперше (`history.sh stats`: ретро сесій 0)
- існуючий урок: немає (`lessons.md` ще не існує)

## Тертя 2 · system · `.claude/skills/dev-implement/SKILL.md` · без кроку Specs `spec-tamper` звірявся з origin/main і показав специ попередніх раундів як підроблені
- що сталось: у раунді фіксу на гілці, яка вже в dev і щойно отримала мерж main, крок Specs пропустили. `spec-tamper.sh check` не мав замороженої бази, тому взяв merge-base з origin/main. Він показав 5 `TAMPERED?`, 2 `CHANGED` і 1 `PROVES-NOTHING` у файлах раундів #886–#908 і мержу main, хоча цей раунд лише додав тести. `prove-new` прогнав 10 спек замість 2 нових. Основний цикл окремо відокремлював «свої» зміни (`git diff HEAD`). Гейт отримав спірне питання про 8 файлів, і користувач прийняв їх наосліп.
- доказ: `session-trace.md` `23fc082c:661` — «🔴 TAMPERED? `…filters-more.component.spec.ts` vs origin/main — assertion rewritten» · `23fc082c:678` — «PROVES-NOTHING: 1 of 10 pass on origin/main's tree — …filters.component.spec.ts» · `23fc082c:690` — «spec-tamper порівнює з origin/main, тому бачить зміни раундів #886–#908 і мержу main» · `state.md` — «note: implement gate: Спеки — Прийняти всі (8 spec files from earlier rounds accepted)»
- ціна: ~4 хв (17:10:57 → 17:14:53: зайвий `prove-new` на 10 спек ~1.5 хв, ізоляція діфу, підготовка спірного питання) плюс втрата точності. Опис опції «вони вже пройшли рев'ю в раунді r1» правдивий лише частково: правки спек під час ручного мержу main (`lead-hub.component.spec.ts` взято з dev, перейменування `filterChoiceApplied`) у флоу не рев'ювив ніхто.
- причина: базу `spec-tamper` заморожує лише `/dev-specs` (`snapshot`). Коли certify пропущено, `check` бере origin/main, а це правильно лише для гілки, якої ще немає в dev. Так само `ac-ledger.sh unmapped` дав 6 «чужих» файлів. Це той самий механізм, але там вистачило одного 🔵 рядка, тож окремого уроку не пропоную.
- урок: коли кроку Specs не було, базу спек заморожують на старті раунду, перед імплементером, а не беруть origin/main.
- зміна: skill · `.claude/skills/dev-implement/SKILL.md` § 1 — Implementer, новий абзац перед **Fix round**
  ```
  **No RED baseline → freeze one before spawning.** `certify skipped` (any reason) and no
  `work/<KEY>/specs.red/.meta` → `bash .claude/scripts/spec-tamper.sh <KEY> snapshot` BEFORE the
  implementer starts (`ERROR: no changed *.spec.ts` = nothing to freeze yet, go on). On a branch that
  already shipped a round or merged main it freezes those specs as they stand, so `check` at the gate
  shows THIS round's spec changes only — not every spec the branch ever changed vs origin/main
  (ISTL-7691: 5 TAMPERED? + 1 PROVES-NOTHING from rounds already in dev, accepted blind).
  ```
- спрацювало б: так. О 17:04 у дереві вже було 8 змінених спек проти merge-base; `snapshot` заморозив би їх у такому стані. На гейті `check` показав би лише 2 `NEW` (`main.routes.spec.ts`, `credential.guard.spec.ts`) і додані тести в 3 файлах. `prove-new` прогнав би 2 файли, а спірного питання «Прийняти всі» не було б.
- повторюється: вперше
- існуючий урок: немає

## Тертя 3 · system · `.claude/rules/verify-design.md` · свідоме «без e2e» виглядало як дірка в покритті, словник виправили посеред раунду з паралельної сесії
- що сталось: користувач сказав «без тестів e2e», і планер поставив головні рядки на `★ verify·manual`. `ac-status` на гейті плану видав 5 зауважень. Паралельна сесія `17f3f080` на прохання користувача («Перевір роботу з AC ще раз…») додала у `verify-design.md` форму `verify·e2e (test deferred — user, <gate>)`. О 17:06, вже після затвердження плану й під час implement, вона ж переписала spec map цього тікета. Основний цикл о 17:10 переписав рядки ще раз, додав у `state.md` нотатку-виправлення й нотатку-уточнення, а о 17:25 отримав конфлікт запису `scenarios.md`.
- доказ: `23fc082c:544` — «🔵 ac-status: 5 зауважень — головні тести ручні, бо e2e не пишемо» · `state.md` — «note: correction of the note above — the reroute was applied only now (17:06), after plan gate approved 17:03:55 and implement started» · `state.md` — «the 17:06 spec-map reroute was made from another session (17f3f080) while this ticket's implement ran in session 23fc082c» · `session-trace.md` E19 — «File has been modified since read»
- ціна: ~3 хв (повторне переписування через `sed` на `23fc082c:660`, три нотатки в `state.md`, повторне читання `scenarios.md` після E19) плюс шум на гейті плану. Точність не постраждала: імплементер міг прочитати старі слова маршруту, але це стосувалося лише рядків verify.
- причина: у словнику маршрутів не було форми для e2e, яку людина відклала. Ця прогалина вже закрита: `rules/verify-design.md` («The person put e2e off»), `agents/planner.md:236-240`, `scripts/lib/ac-status.ts` (`deferred`). Решта ціни — правка затвердженого контракту з іншої сесії, яку зробили на прохання самого користувача.
- урок: немає. Виправлення вже є в робочому дереві Agentic OS (ще не закомічене), і воно запрацює лише після коміту. Окреме правило проти правок з паралельної сесії не пропоную: це одноразовий випадок за прямим проханням користувача, а hook тут потребує його власних слів.
- повторюється: вперше
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/merge-to-dev.sh` · про конфлікти з dev скрипт не сказав головного, сторону довелося доводити вручну
- що сталось: `merge-to-dev.sh` повернув 3 CONTENT-конфлікти (`search-filters-schema.constant.ts`, `search-filters.store.spec.ts`, `filters-more.component.spec.ts`). Щоб рекомендувати `--take-dev`, основний цикл витратив 5 викликів: розібрав маркери, порівняв назви тестів, перевірив, що розв'язок збігається з dev байт у байт. Ключовий факт можна отримати однією командою: жоден власний коміт гілки, якого немає в dev, цих файлів не торкається. Їхня «feature-сторона» прийшла з мержу main.
- доказ: `23fc082c:980` — «🔴 CONTENT (same lines changed both sides — your decision): • …filters-more.component.spec.ts • …search-filters-schema.constant.ts • …search-filters.store.spec.ts» · `23fc082c:1016` — «Розв'язана версія кожного з трьох файлів = файл з dev байт у байт: внесок гілки в них уже є в dev з PR #908»
- ціна: ~2 хв (виклики `23fc082c:990`–`1012` між `rc=3` і селектором)
- причина: скрипт ділить конфлікти лише за типом. Факт, від якого залежить вибір сторони, не друкується, хоча пам'ять `reference_merge_to_dev.md` описує саме цю ручну процедуру («a file the ticket never touched → `--take-dev`»).
- урок: для кожного CONTENT-конфлікту скрипт друкує, чи торкаються файлу власні коміти гілки (first-parent, без мержів), яких немає в dev. Якщо ні, файл позначається як кандидат на `--take-dev`, але вибір лишається за людиною.
- зміна: script · `.claude/scripts/merge-to-dev.sh` § `report_categories` — рядок CONTENT
  ```diff
  -  [ "${#CONTENT[@]}"  -gt 0 ] && { echo "  🔴 CONTENT (same lines changed both sides — your decision):" >&2; printf '       • %s\n' "${CONTENT[@]}" >&2; }
  +  if [ "${#CONTENT[@]}" -gt 0 ]; then
  +    echo "  🔴 CONTENT (same lines changed both sides — your decision):" >&2
  +    for f in "${CONTENT[@]}"; do
  +      # the branch's OWN commits dev lacks (first-parent, merges excluded): none → its side came in via a merge (main)
  +      own=$(git -C "$REPO" log --first-parent --no-merges --format=%h "origin/$DEV..origin/$FEATURE" -- "$f" | wc -l)
  +      if [ "$own" -eq 0 ]; then printf '       • %s  ↳ no own commit of the branch touches it — --take-dev candidate\n' "$f" >&2
  +      else printf '       • %s  ↳ %s own commit(s) touch it\n' "$f" "$own" >&2; fi
  +    done
  +  fi
  ```
- спрацювало б: так. Перевірено на реальних sha (`e1003bb3b..0b3573f43`): у всіх трьох конфліктних файлів 0 власних комітів, а у `search-filters.utils.ts` (справжній фікс) 1. Рекомендацію можна було дати з першого виводу, без п'яти викликів. Одне застереження: зміни, які ручний розв'язок мержу main вніс у сам merge-коміт, ця перевірка не бачить, тому це підказка, а не автоматичний вибір.
- повторюється: вперше в ретро. Ту саму процедуру вже описано вручну в пам'яті `reference_merge_to_dev.md`.
- існуючий урок: немає

## Що спрацювало
- tsc і повний suite знайшли обидва семантичні конфлікти ручного мержу main (`appliedFromDraft` прибрано в main, `filterChoiceApplied` перейменовано) ще до флоу: `23fc082c:147` «TS2353 … 'appliedFromDraft' does not exist», `23fc082c:171` «1 failed … lead-hub.component.spec.ts».
- Хоч кроку Specs не було, нові спеки довели RED. Імплементер відкотив фікс і прогнав 5 спек-файлів (`a:a0adb17e:59`: «Tests 9 failed … expected '/404' to be '/leads'»), а потім `prove-new` підтвердив «red on an assertion without the feature» для обох нових файлів.
- Рев'ю отримало лише дельту раунду: `review.md` — «scope: uncommitted diff vs HEAD (9 files, 227 lines)». Один рев'ювер за 3 хв, і його єдиний блокер виявився справжнім. Delta-conformance спрацював як запобіжник для тертя 1.

## Без уроку
- Ручний мерж main до флоу (tech, ~12 хв активної роботи): 4 контентні й 2 семантичні конфлікти. Це сама робота, а не тертя. E1 (`fe-check.sh test` з каталогами замість спек-файлів) і E3 (lint FAIL на prettier-зауваженнях двох файлів самого main) закрив уже наступний виклик.
- `digest-editor` запустили раніше, ніж збережено дайджест (`23fc082c:311` → `324`, «My ordering mistake»). Порядок D1 → D2 у `skills/dev-research/SKILL.md` прописано явно, агента повернули через SendMessage, втрата менше хвилини.
- Редірект «Як на prod — /leads» замість рекомендованого /404 (decision, ~2 хв на повторний показ гейту плану). Селектор показав наслідок («потребувало б окремого guard-а»), до циклу повернення це не призвело. Ширшу ціну цієї правки (спільний guard без оголошеної capability) враховано в терті 1.
- Шум без участі людини: планер двічі прочитав неіснуючий шлях (E10), імплементер очікувано отримав RED-прогін (E14), `tail` рев'ювера завершився з exit 1 через відсутній `fix-list.md` (E18).
- Повернення R1/R2 досі `open`: на гейті research вибрали «Далі → /dev-workspace», а не «Розібрати повернення». Ретро повернень окреме, ця сесія його не замінює.
