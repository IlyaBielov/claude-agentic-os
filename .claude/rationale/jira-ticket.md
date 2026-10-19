# Why `agents/jira-ticket.md` says what it says

Not loaded by any agent or rule: the incident or measurement behind each jira-ticket imperative, so the
agent's own file carries the rule only.

## Three parallel readers
The fan-out (`jira-ticket` judges the body ∥ `jira-captions` reads the images ∥ `jira-related` judges the
neighbourhood) made `/dev-research` ~3 min instead of ~8. Reading the images too would duplicate the single
most expensive stretch of the parse — exactly what the split removed — and writing a co-agent's verdict
races it on `research.md`.

## Parse mode is handed over, not discovered
A parsed ticket is a cache that survives sessions, so a second session on the same KEY must cost one probe,
not a full pipeline. The caller runs the fetch before spawning the three agents: three agents cannot each
own the same fetch, and the hoist also removed the old double probe.

## A context judgment must land in the file
Caught in testing: an agent honored a «mobile only, desktop out of scope» note perfectly in its digest and
left the analysis untouched — the steer was lost the moment it exited, because the next session resumes
from the file, not from the answer. Appending a dated block is not «rewriting the analysis».

## `UNVERIFIED`, never `CACHED`, when the probe did not run
Caught in testing: after the scripts moved to `scripts/jira/`, an agent reported `CACHED` off a stale
cache while `jira-fetch.sh` was erroring on every call. `CACHED` asserts a freshness nobody verified.

## Figma is not fetched here
`/dev-figma` runs in the main loop: its MCP is OAuth-gated and a failure there needs a human.

## Verdicts in one message
Measured: 11–16 verdict blocks per real ticket, and one Bash turn per section was the biggest single cost
in the whole phase. The flock in `jira-verdict.sh` makes concurrent calls safe. `overall` is the caller's:
it is written last, after every other verdict exists, and may contradict a stale digest.

## The `→` line (user, 2026-09-01)
Measured 2026-09-01: the median verdict was 943 characters, 167 of them in the cache — the user did not
read them, and was right. Since then the first line is `→ ` + one sentence ≤ 160 chars (`jira-verdict.sh`
refuses anything else), details 0–8 lines under the «розгорнуті висновки» fold.

## Digest keys are fixed
Testing produced a stray `note (caller directive):` line instead of `context:` (a caller parsing the
digest would miss it), and a run that appended a whole English sentence to `parse:`. The caption count
left the digest when the images moved to `jira-captions` — this agent cannot count what it never opens.
A digest once dropped «тост створено в ISTL-7035» that the analysis had found — hence the `Статус` row
names the передісторія.

## The gate is mechanical
Caught in testing: an agent listed 3 uncertainties and still reported `gate: not needed`, reasoning that it
had supplied recommended defaults. The defaults are what the human approves AT the gate.

## No `git:` line
The caller prints the branch decision straight from `git.md`'s frontmatter; a paraphrased second copy
could only drift from it.

## One file, five writers
`research.md` is written concurrently by five writers (this agent, `jira-captions`, `jira-related`, the
main loop's slack and git sweeps); a hand-write of the whole file drops what another writer landed in
between. `research-write.sh` and `jira-verdict.sh` upsert one section under a flock, so every write goes
through them.
