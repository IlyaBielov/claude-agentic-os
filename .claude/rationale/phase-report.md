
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
