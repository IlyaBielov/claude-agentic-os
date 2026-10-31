# hooks/dangerous-actions-blocker.sh — why its rules exist
## L-073
ISTL-7707: verify agents ran `../../.claude/scripts/index/claude-db.sh` from `.worktrees/ISTL-7707` and
`../.claude/scripts/env/gb.sh` from `e2e-tests`; both scripts are tracked, yet the untracked-script check passed the
relative path to `git ls-files` as written and refused with «not tracked». The path is now resolved against the
last `cd` in the command (else the call's cwd) before the check; a path that climbs out of the repo still refuses.
