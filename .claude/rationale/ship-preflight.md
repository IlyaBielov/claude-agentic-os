
## L-028
ISTL-7787 (2026-10-16/19): the scan flagged a ticket-key comment from round 1 that was already in dev; removing it touched a line next to a block dev added on 13.10, so follow-up PR #936 became CONFLICTING and its CI was skipped. Shipped lines are now exempt from the key-comment hit.

## L-034
ISTL-7706 (2026-10-19/20): Dmytro's COMMENTED review «поки не мержити» landed on PR #923 at 17:19; a COMMENTED review moves no reviewDecision, and no script asked gh for reviews. At 17:50 round 4 was force-pushed and its FE-Impact re-uploaded over it, `/dev-exit` wrote «after Dmytro's review», and the next research found it only by reading the PR by hand. `## pr` and `--pre-push` now raise every human review or comment newer than the last `ship done:`; `git-context.sh` lists reviews in git.md; `history.sh show --brief` keeps `live-shipped` once a retro exists.

## L-035
ISTL-7706: the plan's `checkout origin/main -- <file>` was refused by the dangerous-actions-blocker, and two implementers wrote `git show origin/main:<f> > <f>` instead — the same unchecked discard, past the hook. After an approved rebase, `/dev-push` knew only the plain push and the main loop handed the force-push to the person twice, though the hook allows `--force-with-lease`. `file-revert.sh` is the sanctioned revert (refuses over uncommitted edits); `--pre-push`'s READY names the exact push, lease included, and refuses a rebase after dev.
