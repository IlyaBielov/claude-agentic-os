---
name: dev-research
description: Step 1 of 12 — parse ONE Jira ticket into the per-ticket cache and judge it. Runs the fetch/attachment/git scripts itself in one parallel Bash call, then fans out three agents at once (jira-ticket judges the body · jira-captions reads the mockups · jira-related judges the neighbourhood) while the main loop sweeps Slack and writes its own verdicts. Takes a Jira URL or a bare key, plus optional free-text context that steers the judgment and persists for later sessions. Resuming an untouched ticket costs one freshness probe and no agents. Invoke explicitly as /dev-research <link|KEY> [context]; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<jira-link | KEY> [free-text context…] [--refresh | --cached]"
---

# /dev-research — step 1 of 12

Follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.
This step also owns **ticket-key normalization** for the whole flow: a Jira link or a bare key becomes
the KEY here (`bash .claude/scripts/jira/jira-key.sh "$0"`), and every later step inherits it from
`work/<KEY>/`.

Ticket context, once per ticket. You invoke it; **three agents in parallel** do the reading and
return short reports. The 200–950-line `ticket.md` stays in `jira-ticket`'s context and every
screenshot in `jira-captions`' — the main context never sees either.

| Who | Reads | Writes |
|---|---|---|
| **you** (main loop) | `git.md` · the slack-sweep · the ≤25-line digest | sections `digest`/`user-context`/`slack-sweep` · verdicts `git`/`slack`/`overall` · the terminal report · the gate |
| **`jira-ticket`** (sonnet) | the ticket BODY | section `analysis` · verdicts `summary`/`description`/`custom-fields`/`comments`/`dev-panel`/`changelog` · the digest |
| **`jira-captions`** (sonnet, only if a caption is pending) | the attachment images | `INDEX.md` captions · verdict `attachments` |
| **`jira-related`** (sonnet, only if ≥3 related keys) | the `head`/`body`/`related` slices | verdicts `related` · `related:<KEY>` |

Everything above lands in ONE file, `work/<KEY>/research.md`, each writer in its own
`## section:` — written ONLY through `research-write.sh` (facts) / `jira-verdict.sh` (verdicts), whose
flock is what lets five writers share it. Nobody's territory overlaps, which is what lets them run at the same time. Runs in the MAIN context
so it can spawn them, sweep Slack (the MCP does not reach subagents) and hold the gate. Output per
`CLAUDE.md § Output style`.

## The cache contract (the point of this skill)

**A parsed ticket persists across sessions; a new ticket is unaffected by an old one.**

- State lives ONLY in `.claude/work/<KEY>/` — `ticket.md` (machine, `jira-fetch.sh`) · `git.md` (the
  branch decision + commits + PRs — pass A3, written by a script, refreshed EVERY run) ·
  `attachments/` + `INDEX.md` captions · `.ticket-state.json` (fetch fingerprint) · `.ctx-hashes`
  (what the git/slack/digest facts hashed to last run, so an unchanged fact does not buy a rewritten
  verdict — `jira-ctx-changed.sh`) · `state.md` (phase log) · and **`research.md` — everything the
  phase judged, in fixed-order sections:** `digest` (`jira-ticket`'s ≤25-line digest, saved verbatim by
  you — the block `research-report.sh` prints first) · `user-context` (your accumulated steers + later
  gate decisions, append-only) · `analysis` (`jira-ticket`'s judgment) · `slack-sweep` (the distilled
  Slack sweep — pass B2, written by YOU, refreshed on a 24h clock) · then the per-section 💭 verdicts
  (their `→` one-liners are printed by the report, the detail stays on disk; see the table above for
  who owns which). ⛔ Never Write/Edit `research.md` by hand — `research-write.sh <KEY> <section>
  [--append|--get|--age|--has]` is its only writer and the sanctioned reader. There is NO rendered
  page and NO Artifact (removed 2026-09-03): the terminal report IS the review surface. Script logs
  of pass A go to `${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>/`, never into the work dir.
- **There is no global "current ticket" pointer, by design.** Starting `/dev-research ISTL-9999`
  in a fresh session cannot disturb ISTL-7393's cache: different KEY → different directory → its own
  full first parse.
- Resume is decided by the **script**, not by a model guessing: `jira-fetch.sh <KEY> --if-changed`
  compares Jira's `updated` (one ~200-byte GET, ~0.5s) against the fingerprint. Unchanged → nothing
  is refetched or rewritten and the earlier judgment stands. Changed → a full fetch whose `## 🆕 Delta`
  section is what gets judged, appended to the `analysis` section.
- So the cost curve is: first parse = full pipeline · same session or a week later, ticket untouched
  = one probe · ticket moved on = fetch + judge the delta only.
- **The same principle governs the verdicts** (2026-08-31): a verdict is an opinion ABOUT facts, so
  when `git.md` / the slack-sweep / the digest are unchanged bar their timestamps, the opinion stands and
  is not regenerated. `jira-ctx-changed.sh` is that comparison — it is what makes a cached resume
  cost seconds instead of the three Opus generations (~9 min, measured) it used to.

## Arguments

`$ARGUMENTS` is: **a Jira link or a bare key**, then optional **free-text context**, then optional flags.

- **Target (first token).** A Jira link or a bare key — normalized to the KEY in A1 (`jira-key.sh`,
  never hand-parsed).
- **Context (everything that isn't a flag).** Free text the user wants folded in: an angle to weigh
  ("дивись тільки мобільну"), a fact the ticket omits ("це фікс поверх 7120"), extra read-only work
  ("перевір, чи є AC для ролей"). Quoted or unquoted, one line or several.
- **Flags.** `--refresh` (force a full re-parse) · `--cached` (no network at all).

## Steps

**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`) — nothing precedes this step, so there is no previous gate to clear:
1. `bash .claude/scripts/state-log.sh <KEY> start` — always;
2. `bash .claude/scripts/state-log.sh <KEY> begin research`.

Both are the first two lines of A3's Bash call.

The phase runs in **four passes**: **A** everything deterministic (ONE Bash call, 0 tokens) · **B**
the fan-out (ONE message: three agents ∥ the Slack sweep) · **C** the main loop's OWN work *while
they run* · **D** digest → report → gate.

**Why passes and not a list (2026-08-31 — the wall-clock rewrite).** Measured from `state.md`
(36 `run start` → `research done` pairs): a full parse cost 6–16 min (median ~8) and a *fully
cached* `agents:0` resume still cost up to **9m28s**. The time was almost entirely serialization,
not work: the fetch sat inside the agent, the agent read 5–17 screenshots before judging, it wrote
**11–16 verdict blocks one per turn**, and only then did the main loop add three more verdicts of
its own. Each pass below exists to remove one of those waits. ⛔ Do not "simplify" it back into a
sequence — the parallelism IS the design.

### Pass A — deterministic, ONE Bash call, 0 tokens (~25 s)

A1. **Resolve the target** → `KEY`. Never hand-parse a URL:
   `KEY=$(bash .claude/scripts/jira/jira-key.sh "<first token>")`. It accepts `/browse/ISTL-7393`, a
   board URL with `?selectedIssue=`, `/issues/ISTL-7393`, a lower-cased key, or a key embedded in a
   sentence; it REFUSES a link from a different Jira host (exit 2) — surface that, don't work
   around it. Missing first token → fall back to the current git branch, then ask. Echo the
   resolution when the input was a link (`ISTL-7393 ← <link>`) so a mis-paste is visible at once.
A2. **Persist the context, if any** (BEFORE the spawn — the agents read it). APPEND it to the
   `user-context` section (the script creates `research.md` if absent):
   ```bash
   printf '%s\n' "### <ISO> — user context" "<the text verbatim>" \
     | bash .claude/scripts/jira/research-write.sh <KEY> user-context --append
   ```
   Append, never overwrite: notes accumulate, so a
   steer given three sessions ago still applies on the next resume.
A3. **The one Bash call.** Three independent jobs, backgrounded, then `wait` — the fetch is
   **hoisted out of the agent** on purpose (three agents cannot each own one fetch, and this also
   killed the old double probe):
   ```bash
   W=.claude/work/<KEY>; mkdir -p "$W"
   L="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>"; mkdir -p "$L"   # job logs: read once below, never kept
   bash .claude/scripts/state-log.sh <KEY> start
   bash .claude/scripts/state-log.sh <KEY> begin research   # the board shows Research in flight
   ( bash .claude/scripts/git-context.sh <KEY>                 >"$L/git.log"    2>&1
     bash .claude/scripts/claude-reseed.sh --no-fetch          >"$L/reseed.log" 2>&1 ) &
   ( bash .claude/scripts/jira/jira-fetch.sh <KEY> --if-changed \
       && bash .claude/scripts/jira/jira-attachments.sh <KEY> ) >"$L/jira.log"  2>&1 &
   wait
   tail -n 40 "$L/jira.log"; echo ---; tail -n 12 "$L/git.log"; echo ---; tail -n 3 "$L/reseed.log"
   # ⚠ `grep -c` PRINTS 0 and EXITS 1 on no-match, so a `|| echo 0` fallback would print "0\n0"
   #    and the count you read would be garbage. Capture, then default the empty case.
   CAP=$(grep -c '_(not yet viewed)_' "$W/attachments/INDEX.md" 2>/dev/null); echo "captions pending: ${CAP:-0}"
   #    The pattern matches only the FETCHED neighbourhood's scan lines (`- **sub-task** `KEY` — …`),
   #    never the bare `- `KEY`` lines of "Informal ticket mentions" — those have no rendered section,
   #    so a `related:<KEY>` verdict for one would land in «Висновки без секції».
   REL=$(bash .claude/scripts/jira/jira-slice.sh <KEY> related 2>/dev/null \
         | grep -cE '^- (✓ )?\*\*[^*]+\*\* `[A-Z]+-[0-9]+`'); echo "related keys: ${REL:-0}"
   bash .claude/scripts/history.sh show <KEY> --brief    # shipped before? → a returning ticket (A4)
   ```
   - `run start:` carries **no phase token** — the statusline greps them.
   - `claude-reseed.sh` rebuilds `.claude/project.db` from `origin/main` (~6 s, a no-op when neither
     `origin/main` nor the parser moved) so scout and the planner query a fresh index instead of
     grepping. It runs AFTER `git-context.sh` in the same job with `--no-fetch`: git-context already
     fetched `main`, and two fetches racing on one repo can fail a ref update silently. Errors because
     no FE checkout exists yet → ignore silently.
   - `git-context.sh` (~8 s) writes `git.md` — branches carrying the KEY (in `dev`? in `main`? own
     commits · last date), the KEY's commits, the PRs (loose matches quarantined under `▲`), and the
     **branch decision** `CONTINUE`/`RESURRECT`/`NEW`/`NEEDS-DECISION`/`ERROR` (`ERROR` = a contradictory
     `WORKTREE_*` env, a dev-tainted pick, or `offline` — origin unreachable, so no decision at all) + the exact `worktree-setup.sh` command. **Every run, unconditionally** — git moves without Jira's `updated` ever changing, so
     a `FRESH` probe vouches for nothing here. Read-only (fetch + inspect; never creates or moves a
     ref) and it reads no code — subjects and states, never a diff. Repo not discoverable → it
     prints `SKIP:` and writes nothing; never block the parse on it.
     Research does not own the branch rules (ONE BRANCH PER TICKET, released → NEW, dev-history,
     base = `origin/main`): they live in `skills/dev-workspace/SKILL.md` and the header of
     `scripts/lib/git-branch.sh`. What research does is record the decision `classify_branches` made
     in `git.md` and, on `NEEDS-DECISION`, ask the branch question at the gate (D7). Both scripts call
     the same `classify_branches`, so the report and the worktree agree by construction
     (`WORKTREE_DRY_RUN=1 worktree-setup.sh <KEY> <slug>` prints the same decision); an existing
     `.worktrees/<KEY>` is reported as `CONTINUE` on its branch.
     ⚠ The jobs above run in parallel, so none may depend on another's output. `git-context.sh` reads
     `ticket.md` (the branch topic) only after its fetch, and with no title yet it leaves the slug
     out of `setup:` — `worktree-setup.sh` reads the title at Workspace. A fixed placeholder slug once
     named two branches `feature/<KEY>-ticket` (2026-10-06).
   - `jira-fetch.sh --if-changed` is the **probe AND the fetch in one**: one ~200-byte GET compares
     Jira's `updated` against `.ticket-state.json`, then either prints `CACHED — unchanged since
     <iso>` (nothing refetched, nothing rewritten) or refetches and writes a `## 🆕 Delta` section.
     `jira-attachments.sh` then downloads only what is missing (existing files skipped, so a resume
     costs nothing there). **This is the `parse-mode:` you hand to the agent** —
     `CACHED` · `STALE …` → `DELTA` · `ABSENT …` → `FULL` · `UNKNOWN (probe failed …)` → `UNVERIFIED`.
   - **Flags.** `--refresh` → use a bare `jira-fetch.sh <KEY>` (unconditional full fetch;
     `parse-mode: FULL`) — for "I edited the ticket seconds ago" or after a parser change; it is NOT
     needed for normal resumption. `--cached` → drop the fetch/attachments job entirely (no network
     at all), keep the other two, and if `ticket.md` is missing fail loudly rather than pretending a
     missing cache is an empty ticket.
   - The last two greps size the fan-out: how many captions are still pending, and how many related
     keys there are.
A4. **A returning ticket.** `history: none` → nothing to do. Anything else means we shipped this ticket
   before (`.claude/history/<KEY>/`, or a live `work/<KEY>/` with `ship done:`) and it is back — QA
   reopened it, someone reported a bug, or new scope arrived. Then:
   - B1 tells `jira-ticket` `returning: yes — shipped <date> (PR #<n>)`, so 3.1's critical signals are
     weighed against the ship date: a `reopened / QA failed / QA found` comment AFTER it is a return.
   - B2's `"<KEY>"` search also keeps hits after the ship date that describe wrong behavior (a DM from QA,
     a chat message) — people report bugs in Slack long before Jira hears about them.
   - Pass B's message also runs `bash .claude/scripts/history.sh scan-jira --key <KEY>`: Jira comments
     after the ship, Bug tickets naming the KEY, and every human review / comment on the ticket's PR
     after the ship. Each 🔴 / 🟡 line is a return candidate for Pass D, exactly like a Slack hit —
     QA reviews the merged PR before it writes anywhere else (ISTL-7787: a 🔴 review 7 min after the
     merge, and the research 15 min later said «повернень немає»).
   - In Pass D, every such report the digest or the sweep found becomes a return record,
     `bash .claude/scripts/history.sh return <KEY> --source jira|slack|dm --by "<who>" --at <ISO>
     --link <url> --text "<what is wrong, one line>"` (deduplicated by link, so a resume re-files nothing).
     New scope that is not a defect («додайте ще й …») is NOT a return — leave it to the plan.
   - D8's launch question then offers `Розібрати повернення → /dev-retro <KEY> --return` FIRST, recommended
     (the flag is in the label: a bare `<KEY>` is the session retro, and the guard refuses a flag the pick
     does not name; the escape's regression scenario then reaches the plan), `Далі → /dev-workspace` second. `history.sh show <KEY> --brief` again after filing gives the
     `повернень n (відкритих m)` count for the question.

### Pass B — the fan-out, ONE message

**B0. Fast path — no judge, no captioner (deterministic).** SKIP the `jira-ticket` and
`jira-captions` spawns entirely if ALL of these hold:
   - Pass A's fetch printed `CACHED`;
   - NO context note was added this run (A2 did nothing);
   - `research.md` has both a `digest` and an `analysis` section;
   - the pending-caption count from A3 is `0` (an absent `INDEX.md` counts as clean);
   - **the cache is CURRENT and complete** (added 2026-08-08 — without this an old cache resumed
     with `agents:0` forever and never gained what the layer since added):
     ```bash
     grep -q '"layer": 4' .claude/work/<KEY>/.ticket-state.json \
       && bash .claude/scripts/jira/research-write.sh <KEY> digest   --has \
       && bash .claude/scripts/jira/research-write.sh <KEY> analysis --has \
       && bash .claude/scripts/jira/research-write.sh <KEY> overall  --has
     ```
     `layer` is stamped by `jira-fetch.sh` (2 = deep related tickets · per-section verdicts ·
     2-query Slack sweep) and bumps whenever the PARSE gains something a resume must notice; the
     `overall` block proves the CURRENT pipeline ran to the end, not just the fetch. Either check
     failing → run the normal fan-out (`--refresh` is not needed; the probe already spared the
     refetch).
   On the fast path: read the cached digest (`research-write.sh <KEY> digest --get`, ≤25 lines), still do the Slack sweep per B2
   when it is stale, still do Pass C — and let Pass C's `jira-ctx-changed.sh` decide whether even the
   verdicts need touching. A truly unchanged resume is then **seconds**, not the 9 minutes it used
   to be. Any other probe output, a missing artifact, a pending caption or a new note → the fan-out.

**B1–B4 go in ONE message** (independent calls — that is the whole point). Spawn:

B1. **`jira-ticket`** (the body judge — always, unless B0 fired). Pass: the KEY · the literal
   `parse-mode: <CACHED|DELTA|FULL|UNVERIFIED>` from Pass A · and either `context: NEW note appended
   this run` (when A2 wrote one — that flag is what makes a `CACHED` resume judge the new angle
   instead of returning untouched cached judgment) or `context: none new`. It judges the ticket body,
   writes the `analysis` section and its six verdict sections, and returns the ≤25-line digest. ⛔ It no
   longer fetches, reads images, or writes `attachments`/`related`.
B2. **The Slack sweep — YOURS, never an agent's** (the Slack MCP is a claude.ai connector that does
   not propagate into subagents, so no agent can physically do it). Fire both searches in this same
   message. **When:** the fan-out is running, or B0 fired but the `slack-sweep` section is missing or
   older than 24 h (`research-write.sh <KEY> slack-sweep --age` exits 1 or prints ≥1440 → stale). `--cached` →
   skip. Slack tools unavailable (headless run) → skip silently and say `slack: недоступний` in the
   final message; never block the parse on it.
   Ticket talk is smeared across DMs and private channels (рішення Sergey у DM, QA-коменти від
   Danylo, деплої через Stanislav, грумінг у #istl-grooming) — Jira never sees it.
   - **Two searches, fired together** (`slack_search_public_and_private`, `limit: 20`,
     `include_context: false`, `sort: "timestamp"`) — the KEY alone misses the real conversation,
     because people discuss a feature by NAME long before anyone pastes the key:
     1. `query: "<KEY>"` — exact mentions. Hits are **confirmed** for this ticket.
     2. `query: <2–4 distinctive words from the ticket title>` — e.g. `ISTL-7388 "Closer program
        toast"` → `closer program toast`. Drop generic words (fix, bug, add, page, button, UI,
        update) and Jira-isms; if fewer than two distinctive words remain, SKIP this search
        (`filter`/`mobile` alone returns the whole workspace). Hits are **unconfirmed** — same
        feature area, possibly a different ticket.
   - **Two bot feeds, fired in the same message** (2026-10-05, the user's pick). Both are bot-only
     channels, so the two searches above never see them (`include_bots` defaults to false):
     3. **Deploys** — `slack_search_public_and_private`, `keywords: ["<KEY>"]`,
        `filters: "in:<#C09EW8CP8RM>"` (#alerts-product-dev), `include_bots: true`, `limit: 10`,
        `sort: "timestamp"`. Each GitHub Actions post names `DEV|PRODUCTION · <service>`, the version
        (`dev-v1745`, `v18.18.2`), the merge author and its `Tasks in this deploy`. It answers «is this
        ticket already on dev / in prod, and from whose branch» — a second dev's branch deploying the
        same KEY is a signal. When the ticket names a BE dependency key (a `blocks` / `is blocked by` /
        sub-task with a BE summary in the `related` slice), run ONE more search 3 for that key: «BE
        merged» in Jira ≠ deployed to dev.
     4. **Prod errors** — `slack_read_channel`, `channel_id: C0C5QSLHZB8` (#production-errors),
        `limit: 2`: the Datadog daily `Prod HTTP errors` + `Prod backend errors` digests. Keep only the
        rows whose endpoint path the ticket touches — named in `ticket.md`, or called by the FE service
        of the ticket's area (`claude-db.sh endpoints` / `uses`). No match → no lines; never copy the
        whole digest.
        **Drill-down — the claude.ai Datadog connector, only on a match** (main loop only, like
        Slack; ≤1 call per matched endpoint, ≤2 per run). `aggregate_spans` over `now-1d` with
        `query: env:production @http.url_details.path:"<path>" @http.status_code:<code>` and
        computes `COUNT *` · `CARDINALITY @http.client_ip` · `P50 @duration`. That tells «one client
        hammering» from «everyone hits it» and a timeout (a flat p50) from a crash. The line then
        ends `— <n> запитів від <k> клієнтів, p50 <s> с`. ⛔ Never write IPs, user agents, emails or
        any other client identity into `research.md`: cardinality only. Connector unavailable → the
        digest row alone.
   - **Dedupe** by permalink/timestamp; a message found by both is a search-1 hit.
   - **Mark, don't merge:** every search-2-only line starts with `~ ` — the reader must be able to
     tell «про цей тікет» from «схоже, про цю фічу». Drop a search-2 hit that is clearly about
     something else rather than padding the file with noise.
   - **Thread expansion — at most 2, only for decision-bearing hits.** A line that reads as a
     decision, an objection or an open question and HAS replies is worth one `slack_read_thread`:
     the answer usually IS the decision, and search only ever returns the parent. Never expand more
     than 2 and never expand a bot post — that is the speed budget. A thread's outcome collapses
     into its ONE line («…у треді Sergey підтвердив: беремо варіант B»).
   - Do NOT paginate, do NOT run further variant queries. Two searches + the two feeds (+ ≤1 BE-key
     deploy search) + ≤2 threads is the ceiling.
   - **Distill → the `slack-sweep` section** (replace; fixed format — `jira-ctx-changed.sh` hashes it,
     the `slack` verdict reads it), piped into `bash .claude/scripts/jira/research-write.sh <KEY> slack-sweep`:
     ```
     searched: <ISO>
     queries: "<KEY>" · "<keyword query>"   # друга — тільки якщо її запускали
     results: <n raw hits> (<n> за ключем, <n> за назвою)
     threads: <n розкритих тредів>
     ### Згадки (нові → старі)
     - <YYYY-MM-DD> · <#канал | DM: <хто з ким>> · **<автор>**: <суть одним рядком — рішення/факт/питання; коротка цитата мовою оригіналу>
     - ~ <YYYY-MM-DD> · <#канал> · **<автор>**: <те саме, але знайдено за назвою фічі — ключа в повідомленні немає>
     ### Деплої (#alerts-product-dev)          # блок — лише коли є хіти
     - <YYYY-MM-DD> · DEV|PRODUCTION · <service> `<version>` · <автор мержу> — <рядок із Tasks in this deploy>
     ### Прод-помилки (#production-errors, звіт <YYYY-MM-DD>)   # блок — лише коли ендпоінт збігся
     - `<код>` ×<n>/24 год · <service> `<METHOD path>` — <чим це стосується тікета>
     ```
     ≤15 lines, newest first; collapse same-thread chatter into one line; a bare link-drop still
     earns one line («шле лінк на Jira-комент») — it shows WHO was pinging. **DROP bot messages**
     (the Jira app's DM notifications, GitHub PR bots) — they mirror what `jira-fetch.sh` already wrote
     and carry zero off-Jira signal. The two feeds (searches 3–4) are the only bot posts kept, each
     in its own block — the deploy feed and Datadog are facts Jira does not have. 0 human hits → still write the file (`results: 0`, body
     «Згадок у Slack немає.») so the 24 h clock has something to read. Author names exactly as Slack
     shows them (`.claude/team/team.json` is the identity map when a role matters). Never paste
     tokens, creds or unrelated PII.
   - The human sees Slack through your `slack` verdict's `→` line in the report (the file itself stays
     on disk); the agent folds material Slack facts into its judgment per its own instructions (it reads the file at judgment time,
     well after your write lands).
B3. **`jira-captions`** — spawn when A3's pending-caption count is **≥1**, OR when the ticket has
   attachments but `research.md` has **no `attachments` block**:
   ```bash
   [ -s .claude/work/<KEY>/attachments/INDEX.md ] \
     && ! bash .claude/scripts/jira/research-write.sh <KEY> attachments --has && echo "spawn (orphan verdict)"
   ```
   It reads every not-yet-viewed image and writes the `caption:` lines + the `attachments` verdict.
   This is the single most expensive stretch of a parse (5–17 images) and it needs nothing from the
   ticket body, which is exactly why it is concurrent. No attachments at all → no spawn, no cost.
   The second condition exists because captions and their verdict have **different lifetimes**: a
   cache captioned by an earlier run (or by the pre-2026-08-31 pipeline) has 0 pending captions, so
   the count alone would leave the mockups captioned but never read, forever. In that
   case the agent writes the verdict from INDEX.md's existing captions and re-views nothing.
B4. **`jira-related`** — spawn **only when A3's related count is ≥3**. It reads the `head`/`body`/
   `related` slices (`jira-slice.sh`, ~220 lines instead of 950) and writes the `related` verdict
   plus one `related:<KEY>` paragraph each. Below 3 related keys the spawn overhead is not worth it —
   then `jira-ticket` keeps those sections (tell it so explicitly in B1:
   `related: yours (n<3, no jira-related spawned)`).

### Pass C — your OWN work, WHILE the agents run

Subagents run in the background, so **you must not idle here.** As soon as B's message returns
(the Slack searches answer in seconds; the agents take minutes), write the `slack-sweep` section and then:

C1. **Ask what actually needs rewriting:** `bash .claude/scripts/jira/jira-ctx-changed.sh <KEY>`.
   It hashes `git.md` · the `slack-sweep` · the `digest` (ignoring their volatile `generated:`/`searched:`
   stamps) against the last run's and prints a `→ write: …` line. **In Pass C obey only its `git:`
   and `slack:` lines** — the digest is still last run's here, so its `overall:` verdict belongs to
   Pass D. A verdict is an opinion ABOUT facts: if the facts are unchanged, the opinion stands and
   costs nothing. This is what turned the 9-minute cached resume into seconds.
C2. **Write the `git` and `slack` verdicts it named** — both in ONE message (two `Bash` calls; the
   script's flock serializes them safely). They depend only on files YOU just produced, so writing
   them now is free wall-clock:
   ```bash
   printf '%s\n' "…" | bash .claude/scripts/jira/jira-verdict.sh <KEY> git
   printf '%s\n' "…" | bash .claude/scripts/jira/jira-verdict.sh <KEY> slack
   ```
   `git.md` and the slack-sweep record what git and Slack SAY; a verdict says what you make of it, and its
   `→` line is what the report prints — the only reading of those facts the human gets without opening
   the `analysis` section. The agents are banned from these two (they have neither git nor Slack), so if you
   skip them the report carries facts with no reading of them.
   - **`git`** — what the branch story MEANS for the work now: чи продовжуємо гілку і чому, що вже
     реалізовано за суб'єктами комітів, що суперечить статусу тікета, який PR ще живий. On
     `NEEDS-DECISION` name the trade-off between the candidate branches — this verdict is what the
     user reads at the gate.
   - **`slack`** — what the off-Jira chatter settles or unsettles: рішення, які не доїхали в тікет;
     хто чекає на кого; чи `~`-хіти (пошук за назвою) справді про цей тікет. `results: 0` → write
     one honest line («поза Jira тікет не обговорювали») rather than skipping the block.
   - **Форма — ОБОВ'ЯЗКОВА (2026-09-01, вимога користувача).** Перший рядок вердикту:
     `→ одне речення, ≤160 символів` — і це **все, що людина побачить у звіті**. Далі порожній
     рядок і, за потреби, деталі — вони живуть під катом «розгорнуті висновки» і читаються тільки
     тоді, коли `→`-рядок змусив туди зазирнути. `jira-verdict.sh` **REFUSE-ить** вердикт без `→` або
     з довшим першим рядком — це не стиль, це контракт.
     - **`→`-рядок — це висновок, а не переказ.** Не «5 сабтасків, усі Done» (тікет це вже
       каже), а «усі сабтаски Done → тікет про реліз уже зробленого; частина може бути в main».
       Не «є два PR», а «PR #804 змержено, але баг лишився — скоуп фікса вужчий за репорт».
     - **Деталі — 0–8 рядків, і тільки якщо вони змінюють рішення.** Немає таких — не пиши нічого
       після `→`. Три сильні `→`-рядки кращі за сім абзаців. Виміряно 2026-09-01: медіанний вердикт
       був 943 символи, 167 штук у кеші — користувач їх не читав, і мав рацію.
     - **Конкретні якорі — в `→`-рядку, якщо влазять** (`283fe627e`, `game-mode.store.ts:294`,
       прапорець, дата, ім'я). Вердикт без жодного якоря — це враження, а не вердикт.
     Українською, простими реченнями. **жирний** дозволений, markdown-заголовки — ні.
   - ⛔ Never write another writer's section: `summary`/`description`/`custom-fields`/`comments`/
     `dev-panel`/`changelog` are `jira-ticket`'s, `attachments` is `jira-captions`', `related` +
     `related:<KEY>` are `jira-related`'s — you have not read the ticket body or the images, and that
     is exactly the context this layer keeps out of your window. What IS worth checking when the
     agents return: that `summary` exists (mandatory on the judge's side), plus `attachments` and
     `related` whenever their agent ran. A missing verdict (`▲ verdict:` from `research-report.sh`) is a reason to send that agent back,
     never to fill it in yourself.

### Pass D — digest → report → gate

D1. **Save the digest:** pipe `jira-ticket`'s return VERBATIM into
   `bash .claude/scripts/jira/research-write.sh <KEY> digest` (a quoted heredoc; replaces the section
   each run). Don't paraphrase it and don't re-open `ticket.md` to "check" it — that defeats the
   context saving. On the B0 fast path the cached section already IS the digest.
D2. **Quality pass ∥ the `overall` verdict.** When THIS run produced a NEW digest, spawn
   `digest-editor` (model-invocable) with the KEY, forwarding any `▲ digest:` lint warnings a
   previous `research-report.sh` run printed. It canon-checks and polishes the `digest` section + the INDEX captions IN PLACE
   (style/structure only — facts immutable) and returns a ≤5-line change report. **Do not wait
   idle:** the `overall` verdict depends on the digest's FACTS, not on its polish, so write it while
   the editor runs — re-run `jira-ctx-changed.sh <KEY>` first and obey its `overall:` line (on the
   B0 fast path with nothing moved it says SKIP, and then you write nothing at all).
   ```bash
   printf '%s\n' "…" | bash .claude/scripts/jira/jira-verdict.sh <KEY> overall
   ```
   - **`overall` — the ONE cross-block conclusion, and it is YOURS.** Printed as the LAST 💭 line of
     the report: the last thing read and the thing the user acts on. It is a
     synthesis, not a recap — what this ticket really is now, what is genuinely open (ranked), and
     the concrete next step. It is the only place allowed to contradict a stale digest outright,
     because you hold the fresher facts (git says released, Slack says the blocker moved). Same
     style rules as C2.
   - A `digest-editor` `flags:` line about a FACTUAL problem → resolve it (usually back to
     `jira-ticket`) BEFORE showing the user anything.
D3. **Print the report (the review surface).** Run
   `bash .claude/scripts/jira/research-report.sh <KEY>` — deterministic, 0 tokens, no network. Its
   stdout is ONE fixed block: the digest verbatim (the editor may have changed it) · a `git:` line
   straight from `git.md`'s frontmatter (never re-derived, never a second git query of your own — it
   is the one fact the digest cannot carry, and it is what the user approves when they approve the
   parse) · the 💭 `→` one-liners of every verdict (git · slack · attachments · related · overall) ·
   the attachment captions from `INDEX.md`. **Paste that stdout into your message VERBATIM** under a
   one-line header `━━ <KEY> · <title> — parse <CACHED|DELTA|FULL|UNVERIFIED>` with the KEY as a full
   Jira link (`https://ispeedtolead.atlassian.net/browse/<KEY>`). If `jira-captions` ran, add
   `captions: <n> added` to the header — the judge no longer counts them. Do NOT read `ticket.md`,
   `research.md` or `INDEX.md` back to "check" the report — the
   script is the verified reader and re-reading spends the tokens this layer saves.
D4. **Obey the report's stderr.** `▲ digest:` lines = the digest still violates the canon → pass those
   exact lines to `digest-editor` (a follow-up message to the D2 agent works), re-run the script, and
   show the user only a warning-free report. `▲ verdict:` lines = a writer ran but its block is
   missing → send THAT agent back (or write your own `git`/`slack`/`overall`), never fill in another
   writer's section yourself. **No Artifact, no HTML, no publish step** (removed 2026-09-03: the user
   reads the parse in the terminal; the old page cost 286 publishes over 31 tickets and was not read).
D5. **Stamp the fact hashes — LAST, and only after every verdict is written:**
   `bash .claude/scripts/jira/jira-ctx-changed.sh <KEY> --stamp`. ⛔ Never stamp before the writes:
   a stamp with a verdict left unwritten suppresses that verdict forever.
D6. **Log it — BEFORE the selector** (`rules/state-machine.md`: the `done` line precedes the gate, so the
   status line shows the 🔒 while the user decides): append `research done: <ISO> · agents:<n>[ · captions:<n>]`
   via `bash .claude/scripts/state-log.sh <KEY> line "research done: …"` — n = spawns this run (0 on the
   fast path with nothing to polish; up to 4 = jira-ticket + jira-captions + jira-related + digest-editor).
   No gate this run (D7's condition is false: no `gate: NEEDED`, no `NEEDS-DECISION`) → write
   `research done (no gate): <ISO> · agents:<n>[ · captions:<n>]` instead: the round is `ungated`, no 🔒,
   and `/dev-workspace`'s `approve research --if-pending` records nothing.
   `state-log.sh` is the file's only writer (shared grammar — the status line and `phase-times.sh` parse it).
D7. **GATE (conditional).** If the digest says `gate: NEEDED` (🔴 signals or open uncertainties),
   **or `git.md` says `decision: NEEDS-DECISION`**, present every question in ONE `AskUserQuestion` call
   (≤4 questions, each carrying its own facts — `rules/phase-report.md` § 1). A digest question: the
   digest's recommended default · the alternatives it names · `Ігнорувати сигнал`. Then the `Далі`
   question (D8). On the answer record
   `research gate: approved <ISO>` (`bash .claude/scripts/state-log.sh <KEY> approve research`), then `Далі`.
   Otherwise no gate (D6 wrote the `(no gate)` form) — go on to D8.
   - The git question: one option per unreleased branch, the ≤ 3 most recent (description: in `dev`? ·
     commits · last commit; more → named in the question, picked via `Other`) + `Нова гілка від
     origin/main`; it asks which ONE the ticket continues; the answer becomes
     `WORKTREE_BRANCH=<exact-name>` for the workspace phase, and `Нова гілка від origin/main` becomes
     `WORKTREE_NEW_BRANCH=1` (a fresh `feature/<KEY>-<slug>[-N]` from `origin/main`, never dev).
     A partly-released branch (`in_main: partial`) is the same question with one branch. ⛔ Never auto-pick,
     never invent a second branch to dodge it.
   - `dev-history` (a branch carries commits from `dev`'s own line — dev was merged into it): that branch
     is NEVER an option — offer only the clean branches (if any) and `Нова гілка від origin/main`; say
     in the question that the work is ported by hand onto the fresh branch.
   - `decision: ERROR` is never turned into a branch decision. `offline` (origin unreachable — normal
     under `--cached` / VPN down) → `🟠 гілка: рішення немає (offline)` in the report; the Jira part of
     research still completes, and `/dev-workspace` re-derives the decision once origin is reachable
     (its own `worktree-setup.sh` stops with the same ERROR until then). Any other ERROR (contradictory
     `WORKTREE_*`, a pick of a dev-tainted branch) → STOP and report it; `Далі` offers only `Поки що зупинитися`.
   - A `CONTINUE` / `RESURRECT` / `NEW` decision is NOT a gate on its own — it is reported, the user
     can override it at the plan gate, and `worktree-setup.sh` re-derives it anyway.
D8. **Report (in the `Далі` launch question) + STOP** — **Зроблено**, **Лишилось**, then the options
   `Далі → /dev-workspace` · `Поки що зупинитися` (an `open` return puts `Розібрати повернення →
   /dev-retro <KEY> --return` first, A4); launch on the pick, else STOP. Name the branch the workspace
   will work on (`git.md`'s `branch:`), so the user sees WHERE the code will land. If the digest reported node-scoped figma
   links, mention `/dev-figma` as the step before planning. **If the ticket matches
   `rules/measurement.md`'s «needed» list by its own words** (performance, bundle, load, scripts,
   budgets, a number in an AC), add one **Лишилось** line: `▲ заміри до/після, схоже, потрібні —
   запропоную модулі й маршрути на Plan` — an early heads-up; the decision itself is the Plan gate's.
   Use full URLs (Jira, PR, serve) per the reports rule.

## Notes
- `--refresh` is for "I edited the ticket in Jira seconds ago and the probe may lag", or after a
  parser change. It is NOT needed for normal resumption — the probe already catches real changes.
- `--cached` is for working offline / with the VPN down: it reads the cache and never touches
  the network. It fails loudly rather than pretending a missing cache is an empty ticket.
- If a script prints `NEEDS-DECISION` / `REFUSED`, or the completeness block has an unchecked item,
  surface it — those exist to stop you, and the rule is right.
- ⛔ This skill is **read-only against Jira**. Attaching the FE-impact doc is `/dev-impact`; pulling
  design context is `/dev-figma`. Both stay separate on purpose.
- **The fan-out is conditional, not decorative.** No pending captions → no `jira-captions`; <3 related
  keys → no `jira-related` (and then tell `jira-ticket` those sections are its). A simple ticket
  (no images, 0–2 related) still runs as ONE agent, exactly as before — the tiering is what keeps a
  trivial ticket cheap while an epic gets three readers.
- **`research.md` has FIVE writers in one run and no other lock.** Always go through
  `research-write.sh` (facts) / `jira-verdict.sh` (verdicts) — they take an flock on
  `${XDG_RUNTIME_DIR:-/tmp}/istl-locks/research-<KEY>.lock`, which is the only reason
  batched/concurrent writes don't silently drop each other's blocks (verified 2026-10-02: 9 concurrent
  writes, 9 sections kept). A hand-edit of that file bypasses the lock and loses the co-writers' work.
- **Never `--stamp` before the verdicts are written.** `jira-ctx-changed.sh --stamp` records "these
  facts have been judged"; stamping early would suppress the unwritten verdict on every later run.
- **`jira-slice.sh <KEY> --list`** prints the ticket's actual section headings — reach for it when a
  slice comes back empty instead of guessing at the heading text.
