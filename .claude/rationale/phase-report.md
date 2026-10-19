
## L-026
ISTL-7787 (2026-10-16): the plan gate's «Спитати Natalia» became a reminder line with no message; the question went out 70 min later, after the user asked for it at the push gate, and was rewritten twice. Natalia answered 6 min after it was sent, but the session had closed — the ship slipped from Friday to Monday. Removed in exchange: the state-log single-writer sentence (enforced by hooks/path-guard.sh) and the non-blocking-findings sentence (enforced by fix-scope.sh).
