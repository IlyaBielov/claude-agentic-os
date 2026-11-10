# dev-research — rationale

Not loaded by the skill or any agent: the measured story behind each `/dev-research` rule. The rule
itself lives in `skills/dev-research/SKILL.md` (or its sidecars `worktree.md` / `slack-sweep.md`);
this file carries only why it is there.

## Why passes and not a list (2026-08-31 — the wall-clock rewrite)
Measured from `state.md` (36 `run start` → `research done` pairs): a full parse cost 6–16 min (median
~8) and a *fully cached* `agents:0` resume still cost up to **9m28s**. The time was almost entirely
serialization, not work: the fetch sat inside the agent, the agent read 5–17 screenshots before
judging, it wrote **11–16 verdict blocks one per turn**, and only then did the main loop add three more
verdicts of its own. Each pass of the skill exists to remove one of those waits — Pass A hoists the
fetch out of the agent (which also killed the old double probe), Pass B runs the captioner and the
related-ticket judge next to the body judge, Pass C writes the main loop's verdicts while they run.

## Why verdicts are cached like facts (2026-08-31)
A verdict is an opinion ABOUT facts, so when `git.md` / the slack-sweep / the digest are unchanged bar
their timestamps, the opinion stands and is not regenerated. `research-report.sh --changed` (until 2026-11-04 `jira-ctx-changed.sh`) is that
comparison — it is what made a cached resume cost seconds instead of the three Opus generations
(~9 min, measured) it used to.

## Why the fast path checks `"layer": 4` (2026-08-08)
Without the layer check an old cache resumed with `agents:0` forever and never gained what the
pipeline since added (deep related tickets, per-section verdicts, the 2-query Slack sweep).

## Why the verdict form is a contract (2026-09-01, the user's requirement)
Measured 2026-09-01: the median verdict was 943 characters, 167 of them in the cache — the user did
not read them, and was right. Hence the `→ one sentence, ≤160 chars` first line that `research-write.sh`
enforces, and details only when they change a decision: three strong `→` lines beat seven paragraphs.

## Why there is no rendered page (removed 2026-09-03)
The old Artifact page cost 286 publishes over 31 tickets and was not read: the user reads the parse in
the terminal, so `research-report.sh`'s stdout became the review surface.

## Why `research.md` is written only through the scripts (verified 2026-10-02)
Five writers share the file in one run with no other lock. `research-write.sh` takes
an flock on `${XDG_RUNTIME_DIR:-/tmp}/istl-locks/research-<KEY>.lock`; verified with 9 concurrent
writes, 9 sections kept. A hand edit bypasses the lock and loses the co-writers' blocks.

## Why `git-context.sh` leaves the slug out until the title is known (2026-10-06)
A fixed placeholder slug once named two branches `feature/<KEY>-ticket`.

## Why the Jira scan after a ship is part of research (ISTL-7787)
QA reviews the merged PR before it writes anywhere else: a 🔴 review landed 7 min after the merge, and
the research 15 min later said «повернень немає».
