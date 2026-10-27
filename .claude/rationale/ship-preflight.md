
## L-028
ISTL-7787 (2026-10-16/19): the scan flagged a ticket-key comment from round 1 that was already in dev; removing it touched a line next to a block dev added on 13.10, so follow-up PR #936 became CONFLICTING and its CI was skipped. Shipped lines are now exempt from the key-comment hit.

## L-034
ISTL-7706 (2026-10-19/20): Dmytro's COMMENTED review «поки не мержити» landed on PR #923 at 17:19; a COMMENTED review moves no reviewDecision, and no script asked gh for reviews. At 17:50 round 4 was force-pushed and its FE-Impact re-uploaded over it, `/dev-exit` wrote «after Dmytro's review», and the next research found it only by reading the PR by hand. `## pr` and `--pre-push` now raise every human review or comment newer than the last `ship done:`; `git-context.sh` lists reviews in git.md; `history.sh show --brief` keeps `live-shipped` once a retro exists.

## L-035
ISTL-7706: the plan's `checkout origin/main -- <file>` was refused by the dangerous-actions-blocker, and two implementers wrote `git show origin/main:<f> > <f>` instead — the same unchecked discard, past the hook. After an approved rebase, `/dev-push` knew only the plain push and the main loop handed the force-push to the person twice, though the hook allows `--force-with-lease`. `file-revert.sh` is the sanctioned revert (refuses over uncommitted edits); `--pre-push`'s READY names the exact push, lease included, and refuses a rebase after dev.

## L-055
ISTL-7858 (2026-10-23): Plan step 2 put the lock in the input as `<i class="fas fa-lock">`, copied from a neighbouring component. The self-hosted Font Awesome subset (`fa-solid-900.woff2`) has no `\f023`, so the icon was in the DOM at 14x14 and drew nothing; e2e READ-01 and the DOM check passed it, only verify's pixel look caught it — FAILED on both AC1 rows → a fix round (implement r2 + review r2, ~14 min). The person then said Font Awesome is not to be used in new code at all (it leaves the app in the icons ticket); no rule or scan held that. The `fa-icon` scan kind makes a new FA class in added `src/` lines a hit naming the `<app-icon>` to use, and Implement's Check fixes it itself before verify.

## L-060
ISTL-7708 (2026-10-20): крок 3 замінив `<mat-icon>` на `<app-icon>`, і разом з елементом зникло CSS, яке Material вішає на `.mat-icon` через контекст: `padding: 0 12px` у matPrefix/matSuffix, 18px хрестика чипа, `1em` іконок у `<mat-label>`. Planner у `Removal inventory` перелічив імпорти, шрифт і `display`, але не правила бібліотеки з батьківськими селекторами; ризик відклали на verify, а verify без чисел «як було» провів ці рядки як PASS. Перше рев'ю дало 7 блокерів, рецепт фіксу через глобальне правило в `styles.scss` породив ще два — два фікс-раунди, ~31 хв. Тепер скан kind `lib-css` (`lib/lib-css-lost.mjs`) розбирає новий шаблон, знаходить `<app-icon>` у такому контексті й друкує втрачене правило, взяте з `@angular/material` worktree; Check виправляє його до verify.

## L-079
ISTL-7708 (2026-10-26): скан L-060 на кожній Check-стадії й на push повторював 13 знахідок, які вже були компенсовані (`[size]`, власні правила padding), і кожного разу їх заново зважували й писали `settled`. Реальних він не бачив: `matButtonIcon` прибрав Material-відступ 8px біля «Invite team member» і Resurrect (кнопкового контексту в таблиці не було), а клас closer-program дав padding без `display`, і на inline-хості це не діяло. Обидві знайшов reviewer, фікс-раунд 2, ~15 хв. Тепер скан бере кожен змінений шаблон із доданим `<app-icon>` (а не лише з видаленим `<mat-icon>`), знає слот `matButtonIcon` кнопок `mat-*-button`, а компенсоване мовчить: розмір → `size`/`[size]`, відступи → правило в .scss компонента на класі іконки або на `<контекст> app-icon` з padding/margin і не-inline `display` (або горизонтальний margin); кількість таких — `lib-css-settled <n>` у stderr.

## L-084
ISTL-7708 (2026-10-26/27): the lib-css scan (L-060) pointed at `istl-search` :40/:48 — lines of step 3, already in dev
and untouched this round. Following Check's «fix a lib-css hit yourself», the agent added `display: inline-block;
padding: 0 12px` to `> app-icon`; the rule beat `.--hidden` and the hidden magnifier showed on `/leads` and
`/auto-match`. Two panel reviewers, the refuter, a verify row and the person found it → fix round 2 and review 2,
and the same hit was a ship dispute twice more (~25 min). The cause: the scan's base was `merge-base origin/main`,
so a multi-round ticket re-sees lines a merged round already shipped and judged — the same base L-074 fixed for lint.
The lib-css base is now `merge-base origin/dev HEAD` when it descends from the main one, else the main one.
