---
key: ISTL-7708
retro: 4
kind: session
round: live
date: 2026-10-26T14:56:48+02:00
sessions: 2
lost: 93
---
# ISTL-7708 · ретро сесії 4 — крок 4 (FontAwesome → app-icon): три раунди рев'ю через inline-хост іконки, verify простояв пів години, e2e-тести видалила інша сесія

Ретро охоплює раунд 4: сесію `effdaea2` від 10:07 (E130–E161) і мерж у `401a3c71` (E162–E167). Раунд 3 розібрано в `retro-3.md`.
Сесії `f95e2a3b` (аудит OS, видалення e2e) і `b3db9fa2` (переробка verify) тікет не вели, але одна з них його зачепила (Тертя 4).

## Як пройшло
- шлях: research (без гейту) → plan (4 питання) → implement → review (FAIL, 6 блокерів) → implement → review (FAIL, 2) → implement → review (PASS) → push (PR #956) → FE-Impact → merge (13 конфліктів, 2 правки в merge-коміті) → close. Разом implement ×3, review ×3
- час: робота ~3:25 · чекання на людину ~0:15 · втрачено на тертя ~93 хв
- точність: verify у раунді 2 поставив PASS кнопці «Invite team member», хоча між іконкою і текстом було 0px (`verify.md` round 2, рядок 61). Помилку знайшов reviewer (`review.md` round 2). У раунді 1 verify дав 21 PASS, а панель знайшла 5 блокерів із переносом іконки на окремий рядок. Ні один із них verify не проходив

## Тертя 1 · decision · `.claude/agents/planner.md` · план лишив хост `app-icon` inline і компенсував його на кожному місці окремо, і п'ять місць пропустили
- що сталось: рішення плану — не міняти `icon.component.scss`, а ставити `inline-flex` (`.icon-label`) на батька кожної іконки. Панель першого раунду знайшла 5 блокерів AC13 одного механізму: inline-хост із блочним `svg` ламає рядок у батьку, який не є flex (Invite, Resurrect, бейджі property-item-dates, «?» у Role, «?» у subscription2-param). Шостий блокер — сама `.icon-label` (inline-flex), яка зламала «…» у buyer-import. Фікс-раунд 1 потім іще зупинився на хибному spec бейджа Posted (`state.md` — «implement stopped — green: property-item-dates spec demands an icon in the Posted badge that never had one»)
- доказ: `plan.md:86` — «Розмір і рядок із текстом — per-site (`[size]` + `inline-flex` на батьку в BEM-SCSS), `icon.component.scss` не чіпаємо — chose локальні правила over глобальний `app-icon{display:inline-block}`: глобальна зміна хоста торкнула б 400+ місць без перевірки» · `review.md` round 1 — «blocking 5 (confirmed by refuter, 0 refuted)» · `fix-list.md` round 1 — «the inline app-icon host with a block svg breaks the line»
- ціна: ~33 хв — фікс-раунд 1 (12:25→12:44, 19 хв) і рев'ю 2 (12:44→12:58, 14 хв), за `state.md`
- причина: про цю пастку вже писав `retro-3` (Тертя 1: базова лінія, центрування, перенос у `<mat-label>`), але урок там став сканером CSS Material (L-060), а не знанням про сам хост. Планувальник кроку 4 зважив глобальну зміну проти «400+ місць без перевірки» і вибрав компенсацію на кожному місці. Компенсація на кожному місці ламається на кожному пропущеному місці, і ні скрипт, ні критик не можуть їх перелічити
- урок: якщо спільний компонент змушує кожного споживача компенсувати свій default (inline-хост із блочним дитям), план міняє хост один раз і доводить це оглядом у браузері по родинах розкладок, а не правилами на кожному місці
- зміна: brief · `.claude/history/lessons.md` (scope `icon-system`, до planner через `plan.md § Brief`) — «`app-icon`: хост inline, `svg{display:block}`. Іконка поруч із текстом у батьку, що не є flex, падає на окремий рядок, а padding/margin на хості лягає на порожні фрагменти. Крок 3 і крок 4 компенсували це на кожному місці, і це коштувало 3 фікс-раунди. Крок 5 (admin) спершу вирішує долю хоста (`inline-flex; vertical-align: middle`) з рядком verify на кожну родину розкладки: кнопка, мітка поля, бейдж, заголовок таблиці»
- чому не скрипт: чи є батько flex, вирішує каскад CSS, а парсер шаблону бачить лише розмітку. Браузер бачить розклад лише на маршрутах, які відвідує аудит, а Company → Users, бейджі admin і модалку імпорту аудит не відкриває
- спрацювало б: так, імовірно — крок 5 (admin) ставить `app-icon` на сотні нових місць, і саме там рішення про хост ще не прийняте. Для кроку 4 brief дав би планувальнику те, чого йому бракувало проти «400+ місць»: ціну, яку компенсація по місцях уже двічі коштувала
- повторюється: ISTL-7708 retro-3 (Тертя 1, той самий хост, інші симптоми) · область `planner.md` 9× (ISTL-7689, ISTL-7706, ISTL-7708, ISTL-7793)
- існуючий урок: L-004 (Removal inventory, `planner.md:44`) — спрацював: план перелічив, що давав `<i>` (`plan.md:45-49`), а «рядок із текстом» назвав. Підвело рішення, як компенсувати, а не перелік

## Тертя 2 · system · `.claude/agents/verify.md` · verify першого раунду «завис» після звіту, і main loop пів години чекав агента, який уже закінчив
- що сталось: прогін аудиту на 40 маршрутів через `playwright-cli run-code` перевищив 120 с за замовчуванням і сам пішов у фон (`a:ab38f51f:117` — «Command did not complete within its 120s timeout and was moved to the background (ID: b6lmkrsnj)»). Агент спробував чекати через `sleep` (E137, заблоковано) і `Monitor` (E138, інструмента нема), запустив прогін ще раз і задачу в фоні не зупинив. Leg 1 віддав звіт через `SubagentHandback`, а звіт leg 2 той самий виклик відхилив («your report was already delivered»). Harness після цього тричі повідомив «is waiting on its own background work … the result below may be interim». Main loop прочитав це як «агент ще пише e2e-тест» і з 11:57 до 12:23 нічого не робив, поки людина не спитала «Чому так довго що сталось?». Агент лишався «живим» до TaskStop ~12:55 (E145–E146)
- доказ: `effdaea2:1261` — «<summary>Agent "Verify ISTL-7708 round 1 leg 1" is waiting on its own background work</summary>» · `effdaea2:1266` — «Агент перевірки ще пише e2e-тест кроку 4 для маршрутів wholesaler» · `a:ab38f51f:485` — «Nothing was sent: your report was already delivered (SubagentHandback delivers one report)» · `a:ab38f51f:499` — «фонових задач не лишилось» (не так: `b6lmkrsnj` працював)
- ціна: ~28 хв — 26 хв простою main loop (11:57:24→12:23:20) і ~2 хв на питання людини «Що столь з агентами» (E145–E146)
- причина: дві речі разом. (1) Bash без явного `timeout` переводить довгий виклик у фон, і агент про це вже не пам'ятає, коли каже «фонових задач нема». (2) Протокол двох legs через `SendMessage` дає агенту другий звіт, який `SubagentHandback` уже не приймає. Причину (2) прибирає незакомічена переробка (`workflows/verify-flow.js`, `agents/verify.md`, `skills/dev-review/SKILL.md` у робочому дереві: свіжий драйвер на кожну групу, без leg 2). Причина (1) лишається: правило «Leave no background task behind» (`agents/verify.md:102`) — проза, а фон тут виник не з волі агента
- тип: adherence — `.claude/agents/verify.md:102` («**Leave no background task behind.**»)
- урок: браузерний виклик, який може перевищити 120 с, не може тихо піти у фон: без явного `timeout` хук його відхиляє
- зміна: hook · `.claude/hooks/dangerous-actions-blocker.sh` § Bash + 1 фікстура в `hooks-contract-test.sh` (хук правиться лише зі слів людини). Прозу `verify.md:102` хук робить зайвою, тому вона видаляється · −40 B
  ```
  # PreToolUse(Bash): a browser loop with no timeout drifts into the background (120 s default)
  # and keeps the agent «running» after its report.
  if re.search(r"playwright-cli\b[^|;&]*\brun-code\b|\b(for|while)\b[^;]*;\s*do\b[^;]*playwright-cli", CMD) \
     and int(d.get("tool_input", {}).get("timeout") or 0) < 300000:
      block("a playwright-cli run-code / loop with no timeout ≥ 300000 — over 120 s it moves to the background "
            "and the agent never ends; re-issue with timeout: 600000")
  ```
  ```diff
  # agents/verify.md:102
  -  `blocked: serve — <the line>`. Never start `ng serve` / `npm start` yourself. **Leave no background task behind.**
  +  `blocked: serve — <the line>`. Never start `ng serve` / `npm start` yourself.
  ```
- спрацювало б: так — виклик `a:ab38f51f:116` хук відхилив би, агент повторив би його з `timeout: 600000` на передньому плані (прогін на 40 маршрутів — це ~3 хв), фонового `b6lmkrsnj` не було б, і harness не тримав би агента. Другу половину (leg 2, який не може віддати звіт) прибирає переробка verify, яку треба закомітити
- повторюється: область `verify.md` 4× (ISTL-7706, ISTL-7707, ISTL-7711, ISTL-7793)
- існуючий урок: `rationale/verify.md` § Leave no background task behind — проза, датована раніше за раунд. Не спрацювала, бо фон з'явився через таймаут, а не через `run_in_background`

## Тертя 3 · system · `.claude/scripts/lib/lib-css-lost.mjs` · скан L-060 вічно показує вже компенсовані знахідки і не бачить контекст кнопки, тому знадобився фікс-раунд 2
- що сталось: `lib-css-lost.mjs` повторював ті самі 13 знахідок на кожній Check-стадії й на push (E129, E154 «NEEDS-DECISION (scan: 13 lib-css)»), хоча всі 13 компенсовані (`[size]=16/18`, локальні правила padding). Кожного разу агент заново їх зважував і писав `settled`. Реальні проблеми скан пропустив. Фікс-раунд 1 за рецептом рев'ю додав `matButtonIcon`, і Material-відступ 8px (`.mat-mdc-outlined-button > .mat-icon { margin-right: 8px }`) зник, бо таблиця контекстів не знає кнопок. Check-стадія того ж раунду «компенсувала» padding prefix-іконок closer-program класом із `padding`, але без `display`, і на inline-хості це не діяло. Обидві помилки знайшов reviewer у раунді 2
- доказ: `state.md` — «scan left: lib-css 13 — scanner reads templates only; Check judged all compensated» · `state.md` — «ship settled — scan 13 lib-css: all judged compensated at Review» · `fix-list.md` round 2 — «0px between the matButtonIcon icon and «Invite team member»… Material's 8px icon spacing targets `.mat-icon` only» · `review.md` round 2 — «the inline app-icon host makes it fall on empty line fragments … fix: `display: block;`» · `lib-css-lost.mjs:28` — береться лише файл, де видалено `<mat-icon`
- ціна: ~15 хв — фікс-раунд 2 (12:58→13:07, 8 хв), рев'ю 3 без частини e2e (~6 хв) і повторне зважування на push (~1 хв)
- причина: скрипт знає, що втрачено, але не знає, що вже повернули. Тому компенсоване й некомпенсоване виглядають однаково, і людина та агент учаться його ігнорувати. До того ж скрипт сканує лише файли з видаленим `<mat-icon>`, хоча кожен `<app-icon>` у контексті Material губить те саме, хоч би що він замінив (`<i class="fa">` на кроці 4)
- тип: bug
- урок: скан втраченого CSS бібліотеки мовчить на місці, яке явно компенсоване (розмір → `[size]`; padding/margin → власний клас із цією властивістю ТА не-inline `display`). Він бачить кожен `<app-icon>` у зміненому шаблоні й знає контекст кнопки
- зміна: script · `.claude/scripts/lib/lib-css-lost.mjs`
  ```
  1. files: кожен змінений src/**/*.html, де є `<app-icon` у доданих рядках (а не лише видалений `<mat-icon`).
  2. контекст кнопки: батько <button|a> з атрибутом mat-button|mat-stroked-button|mat-flat-button|mat-raised-button
     (або matButtonIcon на самому app-icon) → `.mat-mdc-button > .mat-icon` / `.mat-mdc-outlined-button > .mat-icon` /
     `.mat-mdc-unelevated-button > .mat-icon` / `.mat-mdc-raised-button > .mat-icon` (правило, як і решта, grep-ом з fesm2022).
  3. settled (рядок не друкується, лише лічильник `lib-css-settled <n>` у stderr):
     - правило задає лише width/height/font-size, а app-icon має `size` або `[size]`;
     - правило задає padding/margin, а один із класів app-icon у сусідньому <component>.scss має правило з тією
       самою властивістю І `display: block|inline-block|flex|inline-flex` (inline-хост padding не тримає).
  ```
- спрацювало б: так — на дереві фікс-раунду 1 скан показав би Invite/Resurrect (контекст кнопки) і два класи closer-program (padding без `display`). Check-стадія виправила б їх у тому самому раунді, і раунду 2 не було б. 13 компенсованих знахідок замовкли б, і push не зупинявся б (E154)
- повторюється: вперше (сам скрипт — L-060 з retro-3 цього тікета)
- існуючий урок: L-060 — застосований цього ранку, до раунду. Спрацював частково: Check фікс-раунду 1 виправив 3 справжні padding prefix/suffix (`state.md` — «check stage: 3 lib-css prefix/suffix padding classes»). Не врахував компенсацію і кнопки

## Тертя 4 · system · `.claude/scripts/e2e.sh` · інша сесія видалила e2e-worktree тікета посеред рев'ю, тести писали заново
- що сталось: о 12:26 сесія аудиту OS (`f95e2a3b`) за вибором людини «Усе, і на GitHub» запустила `e2e.sh teardown <KEY> --force` для шести тікетів. Серед них був ISTL-7708, у якого саме йшов фікс-раунд 1, а в e2e-worktree лежали 7 незакомічених файлів і новий ★ UI-LEADFEED-PAGE-03. Селектор показав ISTL-7708 нейтральною 🔵 «(7 незакомічених файлів)» і не сказав, що тікет зараз у роботі в іншій сесії. Нотатка тієї сесії до того ж записала «ISTL-7708 untouched». Verify раунду 3 виявив втрату (E149). Людина вибрала «Напиши нові тести» (E150). Тести написали заново, лінт впав (`document` без DOM lib), red-proof повторили на новій версії
- доказ: `f95e2a3b:868` — «🔵 6 e2e-worktree з гілками: ISTL-7708 (7 незакомічених файлів)…» · `f95e2a3b:885` — `bash .claude/scripts/e2e.sh teardown $k --force` → «READY: removed …/e2e-tests/.worktrees/ISTL-7708» · `state.md` — «note: e2e worktree e2e-tests/.worktrees/ISTL-7708 + its branch removed at ~12:26 by another session» · `state.md` (12:25:18) — «implement started» без `done` на момент видалення
- ціна: ~14 хв — пошук причини (13:12→13:14), новий тест і лінт (13:16→13:20), повторний red-proof (13:24→13:26) · точність: перший red-proof ★ став недійсним, бо тест переписали
- причина: `cmd_teardown` (`e2e.sh`) з `--force` перевіряє лише git (незакомічене / незапушене) і не знає, що в тікета відкрита фаза. Селектор у чужій сесії будували з виводу git, тому «зараз у роботі» він показати не міг
- тип: gap
- урок: прибирання кешу тікета (e2e-worktree) відмовляє навіть із `--force`, поки в `work/<KEY>/state.md` останній рядок фази — `started` без `done`. Обійти можна лише окремим явним прапорцем
- зміна: script · `.claude/scripts/e2e.sh` § `cmd_teardown`
  ```bash
  # a ticket mid-phase in some session: its e2e worktree is live work, --force does not reach it
  live="$(grep -E '^[a-z-]+ (started|done)' "$ROOT/.claude/work/$key/state.md" 2>/dev/null | tail -1)"
  if [[ "$live" == *" started: "* && "$force" != "live" ]]; then
    say "REFUSED: $key is mid-phase (${live%%: *} ${live##*: }) — another session may be writing in $wt; --force-live drops it anyway"; return 3
  fi
  ```
  (розбір аргументів: `--force-live` → `force=live`, що мається на увазі і як `--force`)
- спрацювало б: так — о 12:26 останній рядок фази ISTL-7708 був `implement started: 2026-10-26T12:25:18`, тож teardown відмовив би. Сесія аудиту показала б людині відмову з «mid-phase», і тести з ★ лишилися б
- повторюється: область `e2e.sh` 6× (ISTL-7707, ISTL-7708, ISTL-7787, ISTL-7858)
- існуючий урок: немає

## Тертя 5 · system · `.claude/scripts/history.py` · `archive --rotate` (L-063) переніс кеш fetch, і research розбирав тікет повністю замість дельти
- що сталось: `history.sh archive --rotate` на закритті раунду 3 переніс `.ticket-state.json` і `.ctx-hashes` у `r3/.work/`. Наступний `jira-fetch.sh` не знайшов базу дельти, відповів ABSENT, і `jira-ticket` пішов у FULL-розбір (2 хв замість ~30 с). Вердикти research перерахувались, хоча їхні факти не змінилися
- доказ: `effdaea2:541` — «parse-mode: FULL (the fetch cache was rotated into history/ISTL-7708/r3/.work by `history.sh archive --rotate`, so the fetch reported ABSENT» · `history.py:168` — `STAY = {"state.md", "ticket.md", "research.md", "git.md", "attachments"}` · `ls history/ISTL-7708/r3/.work/` — `.ticket-state.json`, `.ctx-hashes`
- ціна: ~2 хв (FULL-розбір замість дельти, `a:a7b3bbb3` 2 хв проти 27 с у `a:ae2ee679`)
- причина: список STAY склали з видимих артефактів раунду. Приховані кеші fetch (`jira-fetch.sh:15` — «fetch fingerprint — the baseline for the next run's delta», `jira-ctx-changed.sh:41`) належать тікету, а не раунду, і в список не потрапили
- тип: bug
- урок: rotate лишає в `work/<KEY>/` усе, що є базою наступного раунду: стан і кеші fetch тікета, а не лише видимі артефакти
- зміна: script · `.claude/scripts/history.py` § rotate
  ```diff
  -STAY = {"state.md", "ticket.md", "research.md", "git.md", "attachments"}
  +STAY = {"state.md", "ticket.md", "research.md", "git.md", "attachments", ".ticket-state.json", ".ctx-hashes"}
  ```
- спрацювало б: так — з цим рядком fetch знайшов би базу і віддав дельту, як у раундах 2–3
- повторюється: ISTL-7708 retro-3 (Тертя 4 — той самий rotate, звідки L-063)
- існуючий урок: L-063 — застосований цього ранку, до раунду. Не спрацював повністю: перенесення через скрипт працює, але список STAY неповний

## Тертя 6 · system · `.claude/hooks/phase-launch-guard.sh` · селектор «Далі» після мержу мав мітку «Закрити» без команди, guard відмовив запуск `/dev-close`
- що сталось: після мержу main loop показав `Далі` з варіантом `Закрити`, а `→ /dev-close` написав лише в описі. Людина вибрала, guard відмовив («the last label … ('Закрити') does not name /dev-close»), і селектор довелося показати ще раз (E165→E166)
- доказ: `session-trace.md` E165 — «phase-launch-guard.sh: the last label of the latest selector answer ('Закрити') does not name /dev-close» · `skills/dev-merge/SKILL.md:218` — «The `Далі` selector: `Закрити → /dev-close`»
- ціна: ~1 хв (14:48:09→14:48:23 і ще один клік людини)
- причина: skill називає мітку правильно, а агент переніс команду в опис. Guard ловить це лише після вибору людини, а не коли селектор будують
- тип: adherence — `.claude/skills/dev-merge/SKILL.md:218`
- урок: селектор, чий варіант launch guard відхилив би, відхиляється вже тоді, коли його будують (L-066)
- зміна: hook · `.claude/hooks/phase-launch-guard.sh` — гілка PreToolUse(AskUserQuestion) з L-066 без змін. Хук правиться лише зі слів людини
- спрацювало б: так — `AskUserQuestion` з `Закрити` без `→ /dev-close` у мітці відхилили б до показу, і людина клікнула б один раз
- повторюється: ISTL-7706 (retro-3, звідки L-066), ISTL-7711 (retro-2 E63/E64, retro-3 E78)
- існуючий урок: L-066 — `proposed` з ISTL-7706 retro-3, досі не застосований (хук чекає слів людини). Це третій тікет, де він спрацював би

## Що спрацювало
- `merge-to-dev.sh` розв'язав 13 конфліктів за ~10 хв (14:38→14:47). Хибну пару перейменування (`base-price.module.module.ts`) скрипт сам позначив «no own commit of the branch touches it — --take-dev candidate». Перевірка merged tree до пушу знайшла дві речі, які зламали б CI dev: перенос рядків prettier у ручній резолюції і заглушку `leads-filters` spec без нового `getLeadSourceLabels` з dev (`401a3c71:251`, `:287` — «lint (117 file(s) the merge changed): clean»)
- Панель рев'ю з refuter знайшла з коду 5 блокерів, яких verify не бачив, і жодного з них refuter не спростував (`review.md` round 1 — «blocking 5 (confirmed by refuter, 0 refuted)»). Фікс-раунд 2 пішов через auto-gate без питання людині (`review gate: auto-fix … — 2 items`)
- Research не перепитав жодного рішення. Чотири питання закрито відповідями з попередніх гейтів (`note: research settled — …` ×4), і research пройшов без гейту за 3 хв

## Без уроку
- Мерж: `eslint --fix` упав на `prettier-plugin-organize-imports`, бо запускався з cwd робочого простору (`401a3c71:257`). Сам скрипт підказує форму `(cd $SCRATCH && npx eslint --fix <file>)` (`merge-to-dev.sh:375`), а ручна правка зайняла 4 с, тож це <1 хв. Хибна пара перейменування — ~1 хв, бо скрипт її вже позначив. Заглушка `getLeadSourceLabels` — це звичайна робота мержу, і її знайшла перевірка
- Попередження Dmytro про багато конфліктів: 13 конфліктів дав паралельний рефактор на dev (company-users → standalone + CompanyStore, base-price під `pages/admin`, `NgOptimizedImage`, +25 символів спрайта). Це business, мерж узяв ~10 хв, і зміни OS тут не допоможуть
- E131: `/dev-research` запущено одразу після `/dev-close` без селектора, і guard правильно відмовив. Селектор однаково був потрібен, втрат немає
- E139 (`::ng-deep` у рецепті фіксу, L-044 відмовив, переписано за 7 с), E144 (3 файли Check-стадії поза fix-list, вирішено за хвилину), E134 (JSON-розбір): відповідь скрипта виправлена наступним викликом
- E151 «Це не бага?»: на скриншоті людини була цитата, яку verify вставив у DOM своєї вкладки для перевірки маски. На перезавантаженні вона зникає, ~1 хв
