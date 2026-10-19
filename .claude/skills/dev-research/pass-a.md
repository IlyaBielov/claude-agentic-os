# Pass A — what each job of the one Bash call does (`/dev-research` step A3)

Loaded by the MAIN loop of `/dev-research` when it needs the detail behind an A3 line: what each script writes, why the jobs are ordered as they are, how `--refresh` / `--cached` change the call. The bullets below are step A3's notes verbatim; the scripts' own headers remain the owners of their usage.

   - `claude-reseed.sh` rebuilds `.claude/project.db` from `origin/main` (~6 s, a no-op when neither
     `origin/main` nor the parser moved) for scout and the planner. AFTER `git-context.sh` in the same job,
     with `--no-fetch`: git-context already fetched `main`, and two fetches racing on one repo can fail a
     ref update silently. No FE checkout yet → ignore its errors.
   - `git-context.sh` (~8 s) writes `git.md` — branches carrying the KEY (in `dev`? in `main`? own
     commits · last date), the KEY's commits, the PRs (loose matches quarantined under `▲`), and the
     **branch decision** `CONTINUE`/`RESURRECT`/`NEW`/`NEEDS-DECISION`/`ERROR` (`ERROR` = a contradictory
     `WORKTREE_*` env, a dev-tainted pick, or `offline` — origin unreachable, so no decision at all) + the
     exact `worktree-setup.sh` command. **Every run, unconditionally** — git moves without Jira's `updated`
     ever changing, so a `FRESH` probe vouches for nothing here. Read-only (never creates or moves a ref),
     reads no code — subjects and states, never a diff. Repo not discoverable → `SKIP:`, writes nothing;
     never block the parse on it.
     The branch rules (ONE BRANCH PER TICKET, released → NEW, dev-history, base = `origin/main`) live in
     `skills/dev-research/worktree.md` and the header of `scripts/lib/git-branch.sh`; research only records
     `classify_branches`' decision in `git.md` and asks at the gate (D7) on `NEEDS-DECISION`.
     ⚠ The jobs run in parallel, so none may depend on another's output: with no title yet `git-context.sh`
     leaves the slug out of `setup:` — `worktree-setup.sh` reads the title at D8.
   - `jira-fetch.sh --if-changed` is the **probe AND the fetch in one**: one ~200-byte GET compares
     Jira's `updated` against `.ticket-state.json`, then either prints `CACHED — unchanged since
     <iso>` (nothing refetched, nothing rewritten) or refetches and writes a `## 🆕 Delta` section.
     `jira-attachments.sh` then downloads only what is missing (existing files skipped, so a resume
     costs nothing there). **This is the `parse-mode:` you hand to the agent** —
     `CACHED` · `STALE …` → `DELTA` · `ABSENT …` → `FULL` · `UNKNOWN (probe failed …)` → `UNVERIFIED`.
   - **Flags.** `--refresh` → use a bare `jira-fetch.sh <KEY>` (unconditional full fetch;
     `parse-mode: FULL`) — for "I edited the ticket in Jira seconds ago and the probe may lag" or after
     a parser change; it is NOT needed for normal resumption — the probe already catches real changes.
     `--cached` (offline / VPN down) → drop the fetch/attachments job entirely (no network at all),
     keep the other two, and if `ticket.md` is missing fail loudly rather than pretending a missing
     cache is an empty ticket.
   - The last two greps size the fan-out: how many captions are still pending, and how many related
     keys there are.
