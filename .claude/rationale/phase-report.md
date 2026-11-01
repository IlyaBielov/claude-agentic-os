
## L-026
ISTL-7787 (2026-10-16): the plan gate's «Спитати Natalia» became a reminder line with no message; the question went out 70 min later, after the user asked for it at the push gate, and was rewritten twice. Natalia answered 6 min after it was sent, but the session had closed — the ship slipped from Friday to Monday. Removed in exchange: the state-log single-writer sentence (enforced by hooks/path-guard.sh) and the non-blocking-findings sentence (enforced then by fix-scope.sh, now by fix-list.sh).

## § 3 — ask only what no source answers (2026-10-20, user: «гейти тільки коли справді незрозуміло»)
ISTL-7711 (2026-10-20, one day): 22 selector calls, ~45 questions. About 10 were the person's (scope, a product
answer from PM, a push sent by hand, a login). The rest: three Research-gate answers asked again at the Plan gate
(bookmarks, subs-cards, one PR), the FCM answer asked again at Review with a different result, package and test
mechanics (vitest peer, prettier-eslint, overrides, spec-tamper verdicts — accepted every time), two disputes the
person could not parse («idb — що це?», «FCM — що це?»), and five FAIL rounds that each took a second call only to
pick the one option left (`Виправити`). § 3 now looks a question up before asking it, names the four kinds that
are the person's, lets the agent decide the rest under `Вирішено сам`, and keeps disputes and the launch in one call.

## L-050 — an amendment goes through the planner (ISTL-7856 retro-1)
At 14:08 the person asked for the lead search to apply on blur / Escape / apply instead of in real time. The main
loop wrote the `### Amendments` line, the scenario and the fix item itself, and decided on its own that «the ×
clears the text without searching (the next blur applies it)», signed `(user)` (fix-list.md round 7). The person
never said it and reversed it at 14:47 («Хрестик не стирає пошук а повинен»). The × amendment was again written by
the main loop, with no scenario for entering through `/leads?search=…` then ×, so round 8 fixed only the Enter path;
the person found `search=` left in the URL twice (14:52, 15:04) and round 9 followed. No `planner` ran in rounds
5–9 (session-trace). ~25 min plus two hand tests. § 4 handed the amendment to the main loop, so neither the
planner's Do 2 (L-005, URL read ⇄ write), nor «a product decision is an Open question», nor the plan-critic
checks applied. Now one planner spawn returns the amendment line, its scenarios and Open questions. Not a script:
a script can only see that the planner ran; which product questions an amendment opens and which entries reach it
(URL, Enter, a saved filter) is a reading of the code and the ticket.

## L-057 — a question about the screen carries a screenshot the person can open (ISTL-7858 retro-1)
The person handed the priority-tooltip question to the BA as typed text (no `Спитати` option ever showed). The
message had no screenshot and did not say where the sentence was; Natalia answered «можна скрін? щось не бачу це
речення ніде». The main loop took a screenshot into the scratchpad — the person could not open that path — then
copied it to `~/Downloads`; the Slack tool cannot attach files, so the person dragged it in by hand. ~5 min, and
the answer came ~4 min later than it would have. § 3 now covers a typed «спитай X» too, and a question about
something on screen carries a screenshot kept with the ticket in `.claude/work/<KEY>/screens/<what>.png` (the
person's amendment at the gate: «давай їх збирати в work папці»), linked by its full `file://` path. Not a
script: whether a question is about the screen is in its content, not in a line grep can find.
Moved here in exchange (−143 B of the rule file): «Auto gates» came from the person on 2026-10-20 («гейти тільки
коли справді незрозуміло»); the launch question's ≤ 90-character lines exist because longer `AskUserQuestion`
calls failed to parse; a REFUSED from `state-log.sh` or the guard meant an older install without `auto`.

## L-119 — a question handed to a person stays open; no approval binds it (ISTL-7923 retro-1)
The 12:41 Plan selector asked «Зупиняємось до відповіді Nane?» with «Затвердити → /dev-implement» first; the person
picked it. The main loop then told the amendment planner «APPROVED at the Plan gate with these answers (tag them
`user`, they bind): 1. Open question 1 (cart_leads fields): variant A — FE loads the top-3 leads…» — the very
question just sent to Nane (`note: wait: Nane` and `plan gate: approved` in the same second). Nane answered «варіант
Б, зі знімка», and the second amendment threw out the lead fetch, its 5 s timeout and their scenarios. ~5 min.
§ 3 recorded `note: wait:` but never said the handed-over question stays open, so the approval read as its answer
too. Not a script: no line of `state.md` says which Open question went to whom. Paid for by «(the person attaches
it)» (the line already says the message carries the screenshot) and «(free text always works)» (§ 5 owns it).
Retro: history/ISTL-7923/retro-1.md.
