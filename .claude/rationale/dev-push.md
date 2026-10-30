
## L-027
ISTL-7787 (2026-10-19): step 6 pushed the e2e-tests branch «for backup» together with the FE; no gate question named it, and at the merge gate the user said not to push it. The user kept e2e local on ISTL-7708 and ISTL-7710 too. The user's note at the retro gate: the push gate must ask explicitly whether e2e goes too — hence Q3.

## Merge pre-check — why
pr-ci does not run while GitHub shows the PR CONFLICTING, so without the dry-run a conflict with dev stays invisible until merge day.

## L-108 — dev conflicts are a note at push, not a dispute
ISTL-7858 r1 and r2: the push gate asked «where do we resolve the dev conflicts?», but git flow allows exactly one
answer (the merge commit at /dev-merge, never dev into the feature) — and /dev-merge asked the per-file sides again.
A question with no real alternative is not the person's (phase-report § 3). The forecast is now a `Зверни увагу` line.
Retro: history/ISTL-7858/retro-3.md.
