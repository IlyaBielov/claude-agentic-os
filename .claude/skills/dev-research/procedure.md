# /dev-research — the procedure behind SKILL.md

Moved here verbatim from `SKILL.md` (os-rebuild 3.5): `SKILL.md` is the launcher (state check, the one Bash call
of Pass A, the fan-out, the gate); this file is the contract each pass follows — read the section a step names.

Follow `.claude/rules/flow-phase-report.md` (resident rule) — report contract, STOP rule.
This step also owns **ticket-key normalization** for the whole flow (A1, `jira-key.sh`); every later
step inherits the KEY from `work/<KEY>/`.

Ticket context, once per ticket. **Four agents in parallel** read and return short reports: the
200–950-line `ticket.md` and every screenshot never enter the main context.

| Who | Reads | Writes |
|---|---|---|
| **you** (main loop) | `git.md` · the slack-sweep · the ≤25-line digest | section `user-context` · verdict `overall` · the terminal report · the gate |
| **`jira-slack`** (sonnet, every run) | Slack · the deploy feed · the prod-error digests | section `slack-sweep` |
| **`jira-ticket`** (sonnet) | the ticket BODY | section `analysis` · verdicts `summary`/`description`/`custom-fields`/`comments`/`dev-panel`/`changelog` · the digest |
| **`jira-captions`** (sonnet, only if a caption is pending) | the attachment images | `INDEX.md` captions · verdict `attachments` |
| **`jira-related`** (sonnet, every run; stops at once with no neighbourhood or nothing new) | the `head`/`body`/`related` slices | verdicts `related` · `related:<KEY>` |

Everything above lands in ONE file, `work/<KEY>/research.md`, each writer in its own `## section:`,
written ONLY through `research-write.sh` (it checks a verdict's `→` line) — its flock on
`${XDG_RUNTIME_DIR:-/tmp}/istl-locks/research-<KEY>.lock` is the only lock five writers have. No
territory overlaps, so they run at the same time. Runs in the MAIN context so it can
spawn them and hold the gate. Output per
`CLAUDE.md § Output style`. Why each rule exists: `.claude/rationale/dev-research.md` (not loaded).

## The cache contract

- State lives ONLY in `.claude/work/<KEY>/` — `ticket.md` (machine, `jira-fetch.sh`) · `git.md` (A3,
  refreshed EVERY run) · `attachments/` + `INDEX.md` captions · `.ticket-state.json` (fetch fingerprint) ·
  `.ctx-hashes` (`research-report.sh`: checked at C2, stamped by a clean report) · `state.md` (phase log) · and **`research.md` — everything
  the phase judged, in fixed-order sections:** `digest` (`jira-ticket`'s ≤25-line digest, saved by
  the agent itself — printed first by `research-report.sh`) · `user-context` (your accumulated steers + later gate
  decisions, append-only) · `analysis` (`jira-ticket`'s judgment) · `slack-sweep` (B2, `jira-slack`, every run) ·
  then the per-section 💭 verdicts (the report prints their `→` one-liners, the detail stays on disk).
  ⛔ Never Write/Edit `research.md` by hand — `research-write.sh <KEY> <section> [--append|--get|--has]`
  is its only writer and the sanctioned reader. There is NO rendered page and NO Artifact (removed
  2026-09-03): the terminal report IS the review surface. Script logs of pass A go to
  `${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>/`, never into the work dir.
- **A parsed ticket persists across sessions; there is no global "current ticket" pointer, by design:**
  different KEY → different directory → its own full first parse; a new ticket cannot disturb another's cache.
- Resume is decided by the **script**, never by a model guessing: `jira-fetch.sh <KEY>` (A3)
  sets the parse mode (unchanged → nothing refetched or rewritten, the earlier judgment stands; changed →
  the `## 🆕 Delta` section is what gets judged, appended to `analysis`); Pass A's `parse-mode` decides which agents run (CACHED = the fast path),
  `research-report.sh --changed` (C2) whether `overall` is rewritten. First parse = full pipeline · untouched =
  one probe · moved on = fetch + judge the delta only.

## Arguments

`$ARGUMENTS` is: **a Jira link or a bare key**, then optional **free-text context**.

- **Target (first token)** → the KEY (A1, `jira-key.sh`, never hand-parsed).
- **Context (everything after it).** Free text to fold in: an angle to weigh ("дивись тільки
  мобільну"), a fact the ticket omits ("це фікс поверх 7120"), extra read-only work ("перевір, чи є AC для
  ролей"). Quoted or unquoted, one line or several.

## Steps

**First action** (`rules/flow-phase-report.md § 2`, `rules/flow-state-machine.md § Lines`): `state-log.sh <KEY> begin research`
— the first line of A3's Bash call; nothing precedes this step, so
there is no previous gate to clear.

The phase runs in **three passes**: **A** everything deterministic (ONE Bash call, 0 tokens) · **B**
the agents (ONE workflow, `research-panel.js`) · **C** digest → report → gate. Each pass removes one measured wait (2026-08-31: the time was
serialization, not work — `.claude/rationale/dev-research.md`). ⛔ Do not "simplify" it back into a
sequence — the parallelism IS the design.

### Pass A — deterministic, ONE Bash call, 0 tokens (~25 s)

A1. **Resolve the target** → `KEY`:
   `KEY=$(bash .claude/scripts/jira/jira-key.sh "<first token>")` — any Jira link form (`/browse/`, a board
   URL with `?selectedIssue=`, `/issues/`), a lower-cased key or a key inside a sentence; it REFUSES a link
   from a different Jira host (exit 2) — surface that, don't work around it. Missing first token → fall back
   to the current git branch, then ask. Echo the resolution for a link (`ISTL-7393 ← <link>`) so a mis-paste is visible.
A2. **Persist the context, if any** (BEFORE the spawn — the agents read it). APPEND it to the
   `user-context` section (the script creates the work dir and `research.md` if absent — a first visit too):
   ```bash
   printf '%s\n' "### <ISO> — user context" "<the text verbatim>" \
     | bash .claude/scripts/jira/research-write.sh <KEY> user-context --append
   ```
   Append, never overwrite: notes accumulate, so a steer given sessions ago still applies on resume.
A3. **The one Bash call** — the fetch is **hoisted out of the agents** (three agents cannot each own one fetch):
   ```bash
   bash .claude/scripts/jira/research-collect.sh <KEY>
   ```
   One script, ~5–25 s, 0 tokens (until 2026-11-04 a 30-line block copied from here). It writes `begin research`,
   then runs `jira-fetch.sh` (probe + fetch + attachment download) ∥ `git-context.sh` ∥ `claude-reseed.sh` ∥
   `history.sh scan-jira` (only for a ticket shipped before), and prints the job tails and the lines Pass B needs:
   `parse-mode:` (`CACHED` — unchanged and judged, the fast path · `REJUDGE` — unchanged, judgment missing · `DELTA` ·
   `FULL` · `UNVERIFIED`) · `history: none | …`. Last line `READY:` go on · `ERROR:` stop and report (no
   Jira creds in `.claude/.env` → ask the person to add them). What each job does and why they run in parallel: the script's header.
   - `git-context.sh` writes `git.md` **every run** (git moves without Jira's `updated` changing) — branches, commits,
     PRs and the **branch decision** `CONTINUE`/`RESURRECT`/`NEW`/`NEEDS-DECISION`/`ERROR` + the exact
     `worktree-setup.sh` command; the branch rules live in `skills/dev-research/worktree.md`, research only records
     the decision and asks at C7.
A4. **A returning ticket.** Pass A's `history: none` → nothing to do. Anything else (`history: live-shipped` included)
   means we shipped this ticket before and it is back. Then — procedure: `skills/dev-research/returning.md` —
   the workflow's `returning` arg tells `jira-ticket` and `jira-slack` the ship date; Pass A's `scan-jira` lines are its return candidates; in Pass C every report becomes a
   `history.sh return <KEY> …` record (dups marked, new scope that is not a defect is NOT a return); C9 then
   offers `Розібрати повернення → /dev-retro <KEY> --return` FIRST, recommended, `Далі → /dev-plan` second.

### Pass B — the agents, ONE workflow

```
Workflow({ scriptPath: '<ws>/.claude/workflows/research-panel.js', args: {
  key, work: <abs .claude/work/<KEY>>, parseMode: <Pass A's parse-mode>,
  contextNew: <A2 appended a context note this run>,
  returning: <A4: 'shipped <date> (PR #<n>)', else ''> } })
```
It runs in the background; wait for its notification. What it decides in code (the fast path = `parseMode` CACHED
and no new context — computed there, not passed):
- **`jira-slack`** — every run, the fast path included (people write in Slack while Jira stays unchanged). It
  searches Slack (the KEY · the feature by name · the deploy feed · the prod-error digests, ≤2 threads) and writes
  the `slack-sweep` section itself. (Until 2026-11-04 the main loop swept Slack itself, on the belief that the
  claude.ai connector does not reach subagents; a probe that day showed it does.)
- **`jira-ticket`** — unless the fast path: judges the body, writes `analysis` and its six verdicts, returns the
  ≤25-line digest. Never `related` — that is `jira-related`'s, whatever the count.
- **`jira-captions`** — every run: its first call checks for pending captions and the `attachments` verdict and
  stops at once when nothing is new; otherwise views the images, writes the captions and the verdict.
- **`jira-related`** — every run (until 2026-11-05 only from 3 related keys, `jira-ticket` writing the 1–2 cases):
  the `related` verdict and one `related:<KEY>` paragraph each; stops at once with no neighbourhood, or on CACHED
  with the verdict already on disk.
- An agent that returns nothing → a `problems` line; no retry (C4's `▲ verdict:` already sends you back for a
  missing section).

**The worktree goes up while the agents read** — every run (2026-11-05: it waited for them, 30–90 s on a first
research). In the SAME message as the Workflow call: `worktree-setup.sh` (the `setup:` line of `git.md`,
`timeout: 600000`), then — on its `READY:` — `worktree-serve.sh`. When the branch needs the person, the setup itself
ends `NEEDS-DECISION (…)` and changes nothing; the C7 gate asks, and C8 runs the setup again with the answer.

It returns `digest` (null on the fast path — then read the cached one: `research-write.sh <KEY> digest --get`),
`slack` / `captions` / `related` (each agent's ≤5-line report), `agents` (the count for the `done` line) and
`problems`. `slack: недоступний` → say so in the final message. A `🔴 no digest` problem → STOP, report it, offer
a re-run; never write the digest yourself.

### Pass C — digest → report → gate

C1. **The digest is already saved** — `jira-ticket` writes the `digest` section itself (2026-11-04: the workflow's
   notification HTML-escapes `<`, so a digest re-piped from it was corrupted). Never write it yourself; on the
   fast path the cached section IS the digest.
C2. **The `overall` verdict — the ONE verdict that is YOURS.** Run `research-report.sh <KEY> --changed` first and obey its
   `overall:` line (git.md, the slack-sweep and the digest unchanged bar their stamps → SKIP, write nothing).
   ```bash
   printf '%s\n' "…" | bash .claude/scripts/jira/research-write.sh <KEY> overall
   ```
   The LAST 💭 line of the report, the thing the user acts on: a synthesis, not a recap — what this ticket really
   is now, what is genuinely open (ranked), the concrete next step. Run `research-report.sh <KEY>` once BEFORE
   writing it: its `🔗 Джерела не сходяться` block (a mockup flag, a Slack voice the digest lacks, a related ticket
   that blocks) is computed, not remembered — every line of it is named in `overall` (who · when · what), never
   settled. It is also the only reading of `git.md` and the
   slack-sweep the person gets (no agent writes a verdict on them), so it says what they MEAN when it matters:
   whether we continue the branch and why, what the commits already did, a live PR or a status that contradicts the
   ticket (on `NEEDS-DECISION` — the trade-off between the candidate branches); decisions from Slack that never
   reached the ticket, who waits on whom. The only place allowed to contradict a stale digest outright (git says
   released, Slack says the blocker moved).
   - ⛔ **Two people, two answers — never settled here** (2026-11-01, ISTL-7895: the agent «settled» a PM-vs-QA
     contradiction itself and two days went to the wrong feature). When two people (ticket, comments, Slack) say
     different things about what the user gets, `overall` names both — who · when · what — and settles nothing,
     even when one source calls its side «the decision» or is newer; the planner puts it under
     `### Open questions` and the plan gate (always shown) asks the person.
   - **Форма — ОБОВ'ЯЗКОВА (2026-09-01, вимога користувача).** Перший рядок: `→ одне речення, ≤160 символів`
     — це все, що людина побачить у звіті; далі порожній рядок і, за потреби, 0–8 рядків деталей, тільки
     якщо вони змінюють рішення. `research-write.sh` **REFUSE-ить** вердикт без `→` або з довшим першим
     рядком — це контракт, не стиль. Стиль `→`-рядка (висновок, не переказ; якорі; без markdown-заголовків)
     — як у `agents/jira-ticket.md` § Форма.
   - ⛔ Never write another writer's section (the table above) — you have not read the ticket body or the
     images. When the agents return, check that `summary` exists, plus `attachments` and `related` whenever
     their agent ran; a missing verdict is C4's `▲ verdict:` → send that agent back, never fill it in yourself.
C3. **Print the report (the review surface).** Run
   `bash .claude/scripts/jira/research-report.sh <KEY>` — deterministic, 0 tokens, no network. Its
   stdout is ONE fixed block: the digest · the `git:` line from `git.md`'s frontmatter (never re-derived,
   never a second git query of your own — it is what the user approves with the parse) · the 💭 `→` lines of
   `attachments` · `related` · `overall` (the rest stay on disk) · the captions from `INDEX.md`. **Paste that stdout into your message VERBATIM** under a
   one-line header `━━ <KEY> · <title> — parse <CACHED|DELTA|FULL|UNVERIFIED>` with the KEY as a full Jira
   link (`https://ispeedtolead.atlassian.net/browse/<KEY>`); if `jira-captions` ran, add `captions: <n>
   added`. Do NOT read `ticket.md`, `research.md` or `INDEX.md` back to "check" the report — the script is
   the verified reader.
C4. **Obey the report's stderr.** `▲ digest:` lines = the digest still violates the canon, or a re-judged digest
   dropped a numbered criterion / its `Рішення:` without naming who removed it (the new digest may not be worse than
   the one it replaced — `.digest.prev`) → pass those exact lines to a fresh `jira-ticket` (Agent tool: «fix the
   digest only: <the lines>»), re-run the script, and show only a warning-free report. `▲ verdict:` lines = a writer ran but its block is missing → spawn THAT agent
   once more (Agent tool, the same KEY; or write your own `overall`), never fill in another writer's section
   yourself.
C5. **The fact hashes stamp themselves** — a report with no `▲` line writes `.ctx-hashes` (every verdict is on
   disk by then); a report with `▲` lines stamps nothing until C4's fix and the re-run come back clean.
C6. **Log it — BEFORE the selector** (`rules/flow-state-machine.md`: the `done` line precedes the gate): append
   `research done: <ISO> · agents:<n>[ · captions:<n>]`
   via `bash .claude/scripts/ticket/state-log.sh <KEY> line "research done: …"` — n = the workflow's `agents` (3 on the
   fast path: jira-slack · jira-captions · jira-related; 4 with jira-ticket).
   No gate this run (C7's condition is false) → `research done (no gate): <ISO> · agents:<n>[ · captions:<n>]`
   instead: the round is `ungated`, no 🔒, `/dev-plan`'s `approve research --if-pending` records nothing.
C7. **GATE (conditional).** If the digest says `gate: NEEDED` (🔴 signals or open uncertainties),
   **or `git.md` says `decision: NEEDS-DECISION`**, present every question in ONE `AskUserQuestion` call
   (≤4 questions, each with its own facts — `rules/flow-phase-report.md` § 1), WITHOUT the `Далі` question (C8 still
   has to run with the answers). The fast path reuses the cached digest, so its `gate: NEEDED` is the one already
   answered: with `research gate: approved` in `state.md` and no `git.md` decision pending, every question is
   settled (`note: research settled — <the gate's answers>`), no gate, `research done (no gate)`.
   A digest question: the digest's recommended default · the alternatives it
   names · `Ігнорувати сигнал`. The answers are the decisions → record EVERY one twice, before C8: a
   `state-log.sh <KEY> line "note: research gate: <subject> — <answer>"` each, AND one block appended to
   `research.md` `user-context` (`printf '%s\n' "### <ISO> — research gate" "<subject>: <answer>" … |
   research-write.sh <KEY> user-context --append`) — the planner, qa-cases and the critic read `user-context`;
   a decision that lives only in `state.md` reached the plan by luck (ISTL-7796: the research-gate block was
   there, nothing said it must be). Then `bash .claude/scripts/ticket/state-log.sh <KEY> approve research`;
   `Esc` → nothing recorded, STOP. Then C8 with the answers, then C9 as its own call. No gate → straight to C8.
   - The git question (cases verbatim: `skills/dev-research/worktree.md` § The branch question):
     one option per unreleased branch (≤ 3 most recent) + `Нова гілка від origin/main`; the answer becomes
     `WORKTREE_BRANCH=<exact-name>` / `WORKTREE_NEW_BRANCH=1` for C8. ⛔ Never auto-pick, never invent a
     second branch to dodge it; a `dev-history` branch is NEVER an option. `decision: ERROR` is never a
     branch decision: `offline` → `🟠 гілка: рішення немає (offline)` in the report, the Jira part still
     completes; any other ERROR → STOP and report it, `Далі` offers only `Поки що зупинитися`.
     `CONTINUE` / `RESURRECT` / `NEW` is NOT a gate on its own — reported, overridable at the plan gate.
C8. **Worktree + serve + freshness** — the setup and serve already ran in Pass B; here they run again only when
   Pass B's setup said `NEEDS-DECISION` / `ERROR` (now with the gate's answer): `skills/dev-research/worktree.md`.
   `bash .claude/scripts/ticket/worktree-setup.sh <KEY> <slug>` (the `setup:` line of `git.md` + the gate's
   `WORKTREE_*`; `timeout: 600000`, plain call) then `bash .claude/scripts/ticket/worktree-serve.sh <KEY>`, then
   `bash .claude/scripts/ticket/freshness.sh <KEY>` (advisory here). `NEEDS-DECISION` / `REFUSED` / `ERROR:` from
   setup or serve → STOP and ask — never work around them. Offline (origin unreachable) → skip it and say so;
   `/dev-implement` runs it again.
C9. **Report (in the `Далі` launch question, `AskUserQuestion`) + STOP** — `Готово`, `Зверни увагу` (the
   main-checkout line of the setup and `freshness.sh`'s 🟠 / 🔴 rows among them; `rules/flow-phase-report.md § 1`), then the options
   `Далі → /dev-plan` · `Поки що зупинитися` (an `open` return puts `Розібрати повернення →
   /dev-retro <KEY> --return` first, A4; a live work dir where the last `merge done` of `state.md` has neither a
   `note: close: cache kept` nor a `plan done` after it REPLACES `Далі → /dev-plan` with `Спершу закрити раунд → /dev-close <KEY>`
   — never both: dev-plan refuses that pick); launch on the pick, else STOP. Name the branch and the serve
   URL (`http://localhost:<port>`). **A UI ticket** (an AC about a screen, a mockup, a Figma / pen link, a
   screenshot) → before this report `Skill(dev-design, <KEY>)` (gather: mockups, the screen map, «before» shots —
   the serve is already up); its lines go into `Готово`, its conflicts into `Зверни увагу`. **If the ticket matches `rules/flow-measurement.md`'s «needed» list by its own words**
   (performance, bundle, load, scripts, budgets, a number in an AC), add one `Зверни увагу` line: `▲ заміри
   до/після, схоже, потрібні — запропоную модулі й маршрути на Plan` — a heads-up; the decision is the Plan
   gate's. Full URLs (Jira, PR, serve) per the reports rule.

## Notes
- ⛔ This skill is **read-only against Jira**. Attaching the FE-impact doc is `/dev-push`'s; pulling
  design context is `/dev-design`.
- **`jira-slice.sh <KEY> --list`** prints the ticket's actual section headings — when a slice comes back
  empty, instead of guessing at the heading.
