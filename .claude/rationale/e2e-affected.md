# e2e-affected.py — why

## L-097
ISTL-7710 r2 (2026-10-28): `changed_files` split git's output on whitespace, so «tests/ISTL/UI/LeadFeed page/sidebar-preload.spec.ts» became two names matching nothing. Both `own` re-runs after the e2e-author's edits answered «no own tests — nothing to run» → PASS, and ship-preflight later found PERF-11 unproven on the shipped tree. The e2e repo's folders carry spaces («LeadFeed page», «Coupon Club», «Home Page»): git paths are read with -z and split on NUL.
