# verify-flow.js — why its rules exist

## L-110
ISTL-7911 r5 (2026-10-28): Certify ran the full own e2e suite (25 min), then `e2e.sh lint` failed in seconds
(unsafe `any`, repeated test ids); the author's lint fixes moved the test code, so the own suite ran a second time
(21 min). Lint and the author's lint repair now run first, the own suite once after them; lint repeats only when
the own run's repair moved test code again.

## L-116 — an own test red while its rows PASS by hand is STALE (ISTL-7895 retro-1)
Round 11 review: triage rightly said FILTER-01 was outdated («e2e-author має оновити до 22»), but FILTER-01 was the
ticket's own test, and for own tests the contract only had `redRows`: the rows were driven by hand (PASS), `stale: []`,
and the test stayed red. The reviewer gave 🔴 → fix round 12, whose Red stage took the e2e item for a unit regression
and stopped; after a restart the test went red on «Needs review» (BE now really filters, the test has no data of its
own) and the person said «Ігноруй це». ~10 min plus ★ AC22 shipped with a red e2e. Now, after the e2e-red driver, every
own test whose red rows (triage `redRows`) all PASS by hand joins `stale` (unless triage already named it), so the
e2e-author updates it in the same round and the own re-run certifies it. Retro: history/ISTL-7895/retro-1.md.
