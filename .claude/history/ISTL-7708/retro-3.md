---
key: ISTL-7708
retro: 3
kind: session
round: live
date: 2026-10-26T10:05:00+02:00
sessions: 2
lost: 38
---
# ISTL-7708 · ретро сесії 3 — крок 3 (mat-icon → app-icon): два фікс-раунди за візуальні регресії, потім 6 днів очікування апруву й чистий мерж

Ретро охоплює раунд 3 (сесія `f127678e` від 15:08 2026-10-20, E89–E121) і сьогоднішній мерж (`effdaea2`, E122–E123).
Раунди 1–2 розібрано в `retro-1.md` і `retro-2.md`.

## Як пройшло
- шлях: research → plan → implement → review (FAIL, 7) → implement ×2 → review ×3 (FAIL 7 → FAIL 3 → PASS, обидва фікс-раунди на auto-fix) → push → FE-Impact → 6 днів очікування апруву → merge (5 конфліктів, зелено з першого разу)
- час: робота ~2:05 · чекання на людину ~0:24 · втрачено на тертя ~38 хв
- точність: verify провів рядок «Admin edit screens and settings labels keep their icons» як PASS з `chip-remove x-circle 24px` (Material дає 18px). Блокери знайшла панель рев'ю з коду, а не браузер

## Тертя 1 · system · `.claude/agents/planner.md` · заміна `<mat-icon>` на `<app-icon>` загубила CSS, яке Material вішає на `.mat-icon`, і це коштувало два фікс-раунди
- що сталось: панель у першому раунді рев'ю дала 7 блокерів AC6 (E97→E103). Шість із них візуальні: 70px→24px, іконки в `<mat-label>` переносяться на окремий рядок, 70px-іконки в info/bayers/coupon-club не центруються, хрестик чипа 24px замість 18, у matPrefix/matSuffix зник padding 12px. Рецепт фіксу першого раунду, який написало рев'ю, сам дав два нові блокери: глобальне правило в `src/styles.scss` подвоїло відступи в billing і istl-search, а прибраний «мертвий» `width: 70px` зсунув іконку до лівого краю. Через це знадобився другий раунд (E109→E111→E112)
- доказ: `plan.md` § Risks — «Хост `app-icon` — `display: inline` (custom element) зі `svg { display: block }` усередині; `mat-icon` був `inline-block` — … можливий зсув базової лінії на 1–2px → рядки verify·manual» · `review.md` round 1 — «app-icon у matPrefix/matSuffix втрачає штатний padding 12px, який Material вішає лише на `> .mat-icon`» · `verify.md` round 1 — «chip-remove `x-circle` 24px … PASS» · `fix-list.md` round 2 — «глобальне правило … подвоює відступи в billing-transactions»
- ціна: ~31 хв — фікс-раунд 1 (11 хв) + рев'ю 2 (7 хв) + фікс-раунд 2 (5 хв) + рев'ю 3 (8 хв), за `phase-times.sh` run 5 · точність: три рядки verify «keep their box» мали PASS на тому самому дереві, бо в рядку не було очікуваного числа
- причина: `Removal inventory` вимагає перелічити все, що давала замінена бібліотека. Planner перелічив імпорти, шрифт і `display`, але не правила Material з батьківськими селекторами: `.mat-mdc-form-field-icon-prefix > .mat-icon { padding: 0 12px }` і `.mat-mdc-chip-remove .mat-icon { 18px }` у `_form-field-chunk.mjs` / `chips.mjs`, а також `.mat-mdc-form-field label .mat-icon { 1em }`. Ризик відклали на verify, а verify не мав чисел «як було». Знайти ці правила можна механічно: вони лежать у `node_modules/@angular/material/fesm2022/*.mjs` (перевірено на worktree)
- тип: adherence — `.claude/agents/planner.md:44` («Removal inventory. Deleting, replacing or loosening a library … list EVERY behavior it provided»)
- урок: коли шаблон замінює бібліотечний елемент власним компонентом, кожне правило бібліотеки, прив'язане до класу старого елемента через контекст (атрибут-директива або предок), стає знахідкою скану до verify
- зміна: script · новий `.claude/scripts/lib/lib-css-lost.mjs` + `.claude/scripts/ship-preflight.sh` § scan (kind `lib-css`) + `.claude/workflows/implement-flow.js` § Check, CHECK_PROMPT пункт 1 · історія → `.claude/rationale/ship-preflight.md` § L-<nnn> · −19 B
  ```
  lib-css-lost.mjs <worktree> <merge-base>:
    для кожного src/**/*.html диффу, де видалено `<mat-icon`, розібрати НОВИЙ шаблон через
    @angular/compiler parseTemplate (з node_modules worktree); для кожного <app-icon> зібрати його атрибути
    й предків і зіставити з таблицею контекстів:
      matPrefix|matIconPrefix|matSuffix|matIconSuffix (сам)  → .mat-mdc-form-field-icon-prefix > .mat-icon
      matChipRemove|matChipEdit|matChipTrailingIcon (сам/батько) → .mat-mdc-chip-remove .mat-icon
      предок <mat-label>                                     → .mat-mdc-form-field label .mat-icon
    текст правила щоразу брати grep-ом з node_modules/@angular/material/fesm2022/*.mjs (правила нема → рядок мовчить);
    друкувати: lib-css<TAB><file:line><TAB><app-icon …> lost «<selector> { <decls> }»
  ship-preflight.sh scan: виклик після scan_added; рядок `clean — … · fa-icon · lib-css · key-comment · localhost`
  ```
  ```diff
  # implement-flow.js CHECK_PROMPT, пункт 1
  -fix a `focus`, `key-comment` or `fa-icon` hit yourself;
  +fix a `focus`, `key-comment`, `fa-icon` or `lib-css` hit yourself;
  # agents/planner.md:261 (компенсація, −31 B)
  -  `### Decisions` line; the local BE is never run by the OS (user rule 2026-10-19: memory).
  +  `### Decisions` line; the local BE is never run by the OS.
  ```
- спрацювало б: так, частково — Check прибрав би до рев'ю 3 із 7 блокерів першого раунду (padding prefix/suffix на 6 місцях, хрестик чипа, іконки в `<mat-label>`), а з ними й обхід через глобальне правило `styles.scss`, який відкатували в трьох файлах. Це ~8 хв роботи фіксу. Обидва раунди однаково відбулися б через 70px, центрування й a11y deal-deadline. Сценарій для «70px» (видалене локальне `font-size: 70px` без `[size]`) скан не ловить
- повторюється: ISTL-7684, ISTL-7689, ISTL-7706, ISTL-7793 (та сама область `planner.md`, 8×)
- існуючий урок: L-004 (`planner.md` § Do 2 Removal inventory) — є і датований раніше за раунд. Не спрацював, бо перелік поведінки планер склав з того, що бачив у коді тікета, а не з CSS бібліотеки. Звідси скрипт, а не ще один абзац

## Тертя 2 · system · `.claude/skills/dev-review/SKILL.md` · fix-list написано руками з переказаними failing input, і `fix-scope.sh` двічі відмовив
- що сталось: main loop записав раунд 1 у `fix-list.md` heredoc-ом зі скороченими шляхами й переказаним текстом. `fix-scope.sh` відповів «6 failing input(s) dropped — each is a dispute at the review gate» (E103). Друга спроба підставила рядки з `--emit-repros`, але одне відхилення записала як `(agent: …)`, і прийшло «1 failing input(s) dropped» (E104). Лише третя пройшла
- доказ: `session-trace.md` E103 — «NEEDS-DECISION (6 failing input(s) dropped — each is a dispute at the review gate» · `f127678e:2936` — `failing-input \`property-sent-inquiry-modal.component.html:85\`: відправити запит → стан успіху показує галочку 24px…` (оригінал у review.md інший)
- ціна: ~4 хв (16:52:10 → 16:57:46, дві відмови й ручний python-перепис)
- причина: правило «paste from `--emit-repros`» живе посеред 300-символьного рядка skill, а вердикт скрипта називає переказ «диспутом на гейті рев'ю». Агент пішов у бік відхилення, а не вставки
- тип: adherence — `.claude/skills/dev-review/SKILL.md:221` («under each item its failing input pasted from `fix-scope.sh <KEY> --emit-repros`»)
- урок: коли failing input є в раунді за `file:line`, але переказаний, скрипт називає це переписом і дає точну команду вставки, а не диспут; відхилення від імені агента скрипт так і називає
- зміна: script · `.claude/scripts/fix-scope.sh` § REPRO-DROPPED + вердикт
  ```diff
  -    else: print(f'REPRO-DROPPED\t{a}\t{i["inp"][:140]}')
  +    elif any(r for r in reps.get(a,[])) or any(k.endswith(a.split('/')[-1]) for k in reps):
  +        print(f'REPRO-REWRITTEN\t{a}\tpaste it: fix-scope.sh {key} --emit-repros')
  +    else: print(f'REPRO-DROPPED\t{a}\t{i["inp"][:140]}')
  # waiver з `(agent:` замість `(user:` → `WAIVER-NOT-USER\t<a>\ta waiver is the person's answer — keep the item`
  # вердикт: REPRO-REWRITTEN / WAIVER-NOT-USER → `NEEDS-DECISION (n failing input(s) rewritten — paste fix-scope.sh <KEY> --emit-repros)`, без «dispute at the review gate»
  ```
- спрацювало б: так — перша відмова одразу назвала б команду, яку агент виконав лише з другої спроби, а друга не сталася б. Економія ~3 хв
- повторюється: вперше (область `fix-scope.sh` 4× у stats, але з інших причин)
- існуючий урок: немає

## Тертя 3 · system · `.claude/skills/dev-push/SKILL.md` · гейт коміту після авто-рев'ю показав «142 файли», людина попросила «що змінили і як потестити руками, з лінками»
- що сталось: рев'ю пройшло авто-гейтом (`review gate: approved … · auto — PASS · 0 disputes`), тож питання коміту було єдиним поглядом людини на раунд. У ньому були лише лічильники файлів. Людина відповіла нотаткою без вибору (E118), і гейт показали знову
- доказ: `session-trace.md` E118 — «нотатка: Але перед комітом напиши що ми змінили і як в ручну це потестить. Дай лінки на сторінки» · `f127678e:3485` — «Комітимо крок 3 одним комітом? 142 файли: 130 змінено, 3 видалено, 12 нових…» · `state.md` — `note: ship gate: Other — перед комітом: що змінили і як протестувати руками, з лінками на сторінки`
- ціна: ~2 хв (17:33:06 → 17:34:39) і зайвий хід людини. На ISTL-7710 людина так само просила план ручної перевірки, і `dev-test-plan.md` писали руками
- причина: `dev-push` § 4 каже, що після авто-рев'ю «this call is the person's only look at the round», але в preview кладе лише повідомлення коміту. `dev-test-plan.md` є в `KEEP` (`history.py:26`), проте його ніхто не генерує. Маршрути, ролі й що перевірено вже лежать у рядках `verify.md`
- тип: gap
- урок: гейт, який людина бачить єдиним за раунд, показує, що змінилось для користувача, і сторінки для ручної перевірки посиланнями. Їх генерує скрипт з рядків verify, а не агент з пам'яті
- зміна: script + skill · `.claude/scripts/ac-status.sh` (новий `--howto`: з останнього раунду `verify.md` по рядку — назва, роль, маршрути як `http://localhost:<port>/<route>`; пише `work/<KEY>/dev-test-plan.md`) + `.claude/skills/dev-push/SKILL.md` § 4 Q1 · −56 B
  ```diff
  -  Q1 `Коміт` — `Так, комітити` · `Змінити повідомлення` · `Змінити групування`, the message(s) in `preview`
  +  Q1 `Коміт` — `Так, комітити` · `Змінити повідомлення` · `Змінити групування`, the message(s) in `preview`
  +  and, after an auto review, `ac-status.sh <KEY> --howto` as its last block
  -     after Review; on 2026-10-05 renamed specs and a reworded comment reached PR #884 that way.
  +     after Review.
  -## Conventions (user-locked format, 2026-07-07; body simplified 2026-09-03 — follow exactly, don't invent)
  +## Conventions (user-locked format — follow exactly, don't invent)
  ```
- спрацювало б: так — людина отримала б саме те, що попросила (що змінено по рядках, сторінки з лінками), у першому ж показі гейту
- повторюється: ISTL-7710 (ручний `dev-test-plan.md`, `history/ISTL-7710/r1/state.md:123`)
- існуючий урок: немає

## Тертя 4 · system · `.claude/scripts/history.py` · артефакти раунду 2 знову переносили руками на старті плану, path-guard відмовив
- що сталось: кеш лишився після мержу раунду 2 («тікет іде далі»), і main loop перед планом раунду 3 зробив `mv` усіх артефактів у scratchpad. Hook заблокував перенесення `ac-runs.md` / `check.md` / `e2e-runs.tsv` (E91). Другий виклик переніс решту, а ledger-и раундів 1–2 лишились у `work/ISTL-7708/` на весь раунд 3
- доказ: `session-trace.md` E91 — «path-guard: refused — a Bash write to a proof ledger (mv ac-runs.md check.md coderabbit.* e2e-runs.tsv …» · `retro-2.md` Тертя 6 — «кеш, лишений після мержу («тікет іде далі»), зберіг артефакти раунду 1, і їх бачив раунд 2» · `state.md` — `note: retro gate: retro-2 · ours · уроки L-040 L-041 L-042 (… history archive --rotate — named, not offered)`
- ціна: ~1 хв · точність: `ac-runs.md` раунду 3 містить вердикти раундів 1–2 (AC5, own). Цього разу без шкоди, бо критерії інші
- причина: урок `--rotate` з retro-2 так і не потрапив на гейт, тож механізму немає, і агент знову обходить його руками
- тип: gap
- урок: коли кеш лишається після мержу, доказ відвантаженого раунду ротує скрипт (архів уже є), а не `mv` агента
- зміна: script · `.claude/scripts/history.py` § cmd_archive (`--rotate`: після копії в `r<N>/` переносить усі файли раунду, ledger-и теж, у `r<N>/.work/` і лишає `state.md`, `ticket.md`, `research.md`, `git.md`, `attachments/`) + `.claude/skills/dev-close/SKILL.md` § teardown — рядок «cache kept» називає `history.sh archive <KEY> --rotate` замість теперішнього опису (заміна, не додавання)
- спрацювало б: так — раунд 3 почався б з чистого `work/` без ручного `mv` і без відмови hook
- повторюється: ISTL-7708 retro-2 Тертя 6
- існуючий урок: немає (запропонований у retro-2, на гейт не винесений; цей раунд — новий доказ)

## Тертя 5 · business · — · PR #941 чекав апруву рев'юера 6 днів у стані CONFLICTING
- що сталось: PR відкрито 2026-10-20 17:35, уже тоді CONFLICTING (check-icons.mjs, provider, upsale-edit, user-selections-select). За 6 днів очікування апруву Dmytro додався п'ятий конфлікт (`icons.svg`), а ISTL-7701 видалив на dev `user-selections-select.component.html`
- доказ: `state.md` — `note: Далі gate: Поки що зупинитися — чекаємо апрув Dmytro на PR #941` · `note: round 3 (step 3) pushed — PR #941 open → dev, CONFLICTING (check-icons.mjs, icons.svg, provider, upsale-edit → merge commit)`
- ціна: ~0 хв роботи агента. Календарно 6 днів, і мерж розв'язував 5 конфліктів замість 4 (гейт мержу 6 хв)
- причина: чекали людину, рев'юера PR
- урок: немає — швидше людина не відповість ні від якої зміни OS. Самі конфлікти `merge-to-dev.sh` розв'язав без втрат
- повторюється: вперше
- існуючий урок: немає

## Що спрацювало
- Мерж через `merge-to-dev.sh` з розв'язанням на рівні символів (`--resolve` / `--rm`): 5 конфліктів, 6 відповідей за 6 хв (`state.md` 09:44:59 → 09:51:31), merged tree зелений з першого разу (tsc, lint 122 файли, 2817 тестів, check-icons). Розв'язок `check-icons.mjs` («лишити обидва») план передбачив дослівно (`plan.md` § Risks, пункт 2)
- Панель рев'ю з refuter знайшла в коді шість візуальних регресій, які verify провів як PASS (`review.md` round 1 § Blocking — «Material вішає лише на `> .mat-icon`»). Без неї вони пішли б у PR
- Авто-гейти: два фікс-раунди пройшли без питань людині (`review gate: auto-fix … — 7 items`, `… — 3 items`), а research не перепитав трьох рішень, бо взяв їх із попередніх відповідей (`note: research gate: settled — …` ×3)

## Без уроку
- E106 / E107 / E117 / E65 / E73 `NEEDS-DECISION (dev-conflicts)`: прогноз конфліктів спрацював так, як велить skill (`dev-implement/SKILL.md:37`, `dev-push/SKILL.md:55`). Перезапуски тих самих команд — шум
- E96 / E108 порожня клітинка Files у рядку `app-icon` (restated row): скрипт попередив, втрат часу немає
- E92 (JSON-розбір виводу plan-panel з індексом −1), E100 (шлях скриншоту з `/` замість `-` у scratchpad, ×3), E102 (`null.click` ×2): помилки, які наступний виклик виправив сам
- verify раунду 1 — 32 хв і 287 викликів на 19 рядків: пропорційно рефактору на 132 файли й ~15 маршрутів, не тертя
