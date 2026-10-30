# verify-flow.js — why its rules exist

## L-110
ISTL-7911 r5 (2026-10-28): Certify ran the full own e2e suite (25 min), then `e2e.sh lint` failed in seconds
(unsafe `any`, repeated test ids); the author's lint fixes moved the test code, so the own suite ran a second time
(21 min). Lint and the author's lint repair now run first, the own suite once after them; lint repeats only when
the own run's repair moved test code again.
