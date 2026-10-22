# fix-scope.sh — why its checks exist

## L-044 — a fix direction a rule forbids (ISTL-7793 retro-2)
Review r2 proposed «effect on !isLoading → untracked set(null)»; the main loop copied that `fix:` verbatim into
fix-list round 4 and the implementer built exactly that — a breach of rules/async-signals.md:13 that review r3
opened as a blocker, costing round 5 (~15 min). fix-scope.sh pushes toward copying the reviewer's text (any
other direction is a `departs`), so the check against the binding rules now sits in the same script.

## L-046 — a fix direction that tells two writers apart by time (ISTL-7787 retro-4)
The plan kept a 200 ms `ECHO_WINDOW_MS` telling the store echo of the field's own commit from a Reset. Three
fix rounds in a row swapped the window for another timer — `setTimeout(0)`, then `afterNextRender` /
`MessageChannel` — each green in jsdom and red in Chrome, where a short click (≤ 30 ms) runs before the posted
task. Round 4 departed: the parent calls `clearShownBounds()` explicitly. ~50 min, three spec rewrites. The
reviewer's `fix:` reaches the fix-list verbatim, so the RULE_FIX row stops such a direction at the review gate
and the dispute names the explicit signal. Checked against the 43 `— fix:` lines on record: it catches
rounds 2 and 3; the one foreign hit (ISTL-7793 `afterNextRender`) is a scheduler fix too.
