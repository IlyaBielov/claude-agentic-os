# freshness.sh — why its rules exist

## L-098
ISTL-7708 (2026-10-28, retro-6 friction 1; also ISTL-7710 retro-1 friction 5): the person asked to merge origin/main into a branch already in dev. The cost was guessed («5 files, 1 conflict»); the real merge was 173 commits, 20 conflicts and 26 sprite symbols that main had added to retired sprites, plus a spec stub our own dev merge cef3e326c had already fixed. A second question and a red suite (~12 min). For a shipped branch behind main, freshness.sh now prints the merge-tree conflict count of merging main in and the files our merges into dev changed by hand (the sample to resolve from).

## L-105 — the `тікет` row
ISTL-7858 r1: the BA answered a Slack question with «прибираємо зовсім», which matched neither offered option; the main
loop recorded its own third reading («the sentence, for everyone») and closed the wait. Her promised Jira comment
«Remove tooltip entirely» with a crossed-out screenshot landed 23 min before the plan was approved — and no step
after research ever re-read the ticket (`jira-fetch.sh --probe` ran only in `/dev-research`; L-034 watches PR
comments only). QA returned the ticket on 2026-10-28. Freshness now probes Jira and fetches the delta into a temp
dir; a new comment / attachment (our FE-IMPACT excluded) / description / field edit → `ticket-changed`, stopping
`/dev-implement` before code and `/dev-push` before anything leaves the machine. Retro: history/ISTL-7858/retro-2.md.
