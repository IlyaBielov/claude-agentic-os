
## L-029
ISTL-7711 (2026-10-19): removing the signup orphan left two private inject() fields unread; tsc and lint were green, the reviewer caught it and a fix round cost ~17 min. The app pass now runs with --noUnusedLocals; TS6133/6138 in the files the diff changed print as 🟠 and never fail the verdict (the whole app is not clean under that flag).

## L-043 — after-red (ISTL-7793 retro-2)
Fix round 5: the suite went red on a sources spec (check.md round 8, FAIL (suite)); the Check agent did not
report `stillRed` and stop, it rewrote `shownSources` itself and the next gate was green (round 9). The change
skipped the impl-critic and introduced a guest-path regression that review r4 caught — one more fix round
(~16 min). The gate now refuses a non-test file changed after a red suite of the same implement round, so the
flow takes its Stopped path and an implementer makes the change under the critic.
