
## L-026
ISTL-7787 (2026-10-16): the plan gate's «Спитати Natalia» became a reminder line with no message; the question went out 70 min later, after the user asked for it at the push gate, and was rewritten twice. Natalia answered 6 min after it was sent, but the session had closed — the ship slipped from Friday to Monday. Removed in exchange: the state-log single-writer sentence (enforced by hooks/path-guard.sh) and the non-blocking-findings sentence (enforced by fix-scope.sh).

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
