# dev-hud — the ticket's HUD

A Claude Code mod (a function-hooks plugin) for the Agentic OS: one pane with the ticket's phase and gate,
its acceptance criteria, the test runs and subagents at work, the events it told you, and the live diff of
the ticket's worktree. Named `/dev-diff` until 2026-10-08, when it outgrew the diff. The built-in `/diff`
follows the session's cwd, and the workspace root is not a git repo, so it shows nothing here; this pane
follows the ticket worktree the session works on.

## How it loads

It lives in `.claude/skills/dev-hud/`. Claude Code adopts a plugin folder from the
project's `.claude/skills/` by itself (origin `dev-hud@skills-dir`) in an interactive
session of a **trusted** workspace; `claude -p` never loads it. Saving a file here
hot-reloads it in every running session of this workspace.

Turn it off for yourself with `"enabledPlugins": { "dev-hud@skills-dir": false }`
in `~/.claude/settings.json`.

## What it shows

The pane speaks Ukrainian, as every report of the Agentic OS does (`hooks/words.ts`: counts with their
noun forms, the runs' stage words); names stay as they are — files, commands, branches, tsc / lint / e2e.

- Opens when a session works on a ticket: any `/dev-<command> KEY` from `/dev-research` to `/dev-spec-sync`
  (typed or launched from a gate; a Jira link counts as the KEY), an Edit/Write in a git repo (an edit in `work/<KEY>/`
  follows that ticket; a git-ignored file follows nothing), or
  `/dev-hud [KEY|path|main|head|off]`. A new session, a question about a ticket and `/dev-exit` open nothing.
- Once the session works on a ticket, an edit in the Agentic OS repo (a pending e2e spec, a rule) leaves the
  board on that ticket; `/dev-hud <path>` shows the repo instead. A pane that drifted onto the OS repo
  anyway (a module before this rule) goes back to the session's ticket on the next reload or bare `/dev-hud`
  — the ticket comes from the transcript's last `/dev-<phase> KEY` or edit in its worktree / `work/<KEY>/`.
- The tab is named by the KEY, or by the repo outside a ticket (the workspace root is the Agentic OS
  repo, so its edits show here too).
- Before the ticket has a worktree (Research, Plan) the pane is the card alone — phase, title, Jira,
  the gate line; the diff joins on the next refresh after `/dev-workspace` makes the worktree.
- Card: KEY · phase k/11 (amber with 🔒 while a gate waits) · title · branch with `N unpushed` / `main +N`.
- Links: serve (dot from the status line's probes) · PR · Jira.
- «Підсумок», one named row each: `Етап` — the gate, its dot coloured by the worst part: open questions (Plan) · fix round (Implement) · verdict in Ukrainian, criteria, e2e (Verify) · blocking / non-blocking (Review); `Зауваження` — the findings the gate is about; `Код` — files, +/−, what changed, the tests' share; `План` — files outside it, by name; `RED-спеки` — each one moved since the freeze, by name; `Злиття` — conflicts with `origin/dev`.
- Scope check: `▲` not in the plan · `✗` / `~` RED spec touched since the freeze · `≠` conflicts with `origin/dev`
  (Review onwards; a merge-tree probe in a throwaway index, nothing in the worktree changes).
- `●N` review / fix-round findings per file; in the file view `:line` opens WebStorm there.
- Activity, under the links — so a long wait never looks like a hang. The test runs («Тестування») start folded to
  one line — the loudest running run (count, clock, lock wait, hang warning), else the loudest result; `+N` takes the
  worst colour of the rest — and `t` opens them. «Агенти» fold the same way (`w`): folded, the silent one or the
  longest-running with its clock and current tool. Every section's body sits two cells under its head:
  - a run per `fe-check.sh` (its steps: `✓ tsc  ⠹ lint  · test`), `ng test` (building → running → summary)
    and `e2e.sh run` (`14/63`, a pass/fail bar, the last test), started by this session or any of its agents,
    in the foreground or the background; a spinner, a clock, and a bar: counted for e2e, estimated from the
    last run of the same kind otherwise (`~70% of last 1:12`), a sweeping block with no history;
  - `waiting for the e2e lock · ISTL-9 14/40 runs` while another run holds it;
  - `no output for 3m` (amber), `— may be hung` (red), `slower than usual` when a run outlasts twice its last;
  - a run ends with its call, or (backgrounded) with its verdict line, its log's summary or footer, the task
    notification, or its subagent's end; a `--diff` e2e run waits for its NEW/KNOWN verdict, never its exit
    code; one that lost its call is dropped as `stopped` (foreground past 11 min, background silent 20 min);
    a refused call is `not run`; a runner merely named (quoted, in a heredoc, in prose) starts nothing;
  - every subagent: type, task, clock, in the background or not; `зараз` the tool and what it is about (the Bash call's
    own description, else the command without `VAR=…`/`cd …` and with paths cut to names; the file; the pattern) or `думає 12 с`; `перед тим` the last 3 calls, one a line, tool names in a column; `усього` the
    calls by tool (`Read 5 · Bash 3 · ще 2` — `ще` for calls counted before the tally existed); `змінив` the files it edited. A finished one stays 10 min, dim, with its time;
  - the newest result per kind of run (`✓ unit · full suite  1248 passed  0:14 · 3m ago`), bold for a few
    seconds when it lands, plus a toast for runs over 20 s; the card's border pulses while anything runs,
    the serve dot spins while it starts.
- Acceptance criteria, under the activity — the ticket's goal as a checklist, split by where each item comes from,
  so a guard of ours never ticks a criterion of the ticket:
  - **З тікета**: the ticket's `### Acceptance criteria` (else the list under an `Acceptance criteria` line in the
    description, else the plan's `AC1 «…»` / `AC1 (…) →`). `[✓]` every scenario that proves it passed · `[✗]` one
    failed, with `↳ scenario: why` from verify.md · `[~]` partly · `[?]` no scenario covers it and the plan did not
    put it off (a gap to raise at the Plan gate) · `[ ]` not judged yet · `[–]` skipped. A criterion the plan leaves
    (`- AC7 → later: …`, `post-release`, `not FE` in plan.md § Scope) sits at the end as `[»]` with `крок 4` /
    `після релізу`; `every commit` shows `кожен коміт`. `✎ наше: …` under a criterion is a scenario that proves our
    reading of it (`AC3*` in the spec map) — a threshold or a page list the ticket does not state.
  - **Додали самі** (`own — why`): scenarios the ticket does not ask for — risk guards, regressions, self-checks.
  - **Твої рішення** (`user — where`): what the person decided at a gate or in answer to an open question.
  The head counts this round's ticket criteria, then `відкладено N · наші N · твої N`. The state joins
  scenarios.md § Spec map with verify.md (every round, later rows win; a row's `R<n>` id joins rounds only while
  its names agree; an `[extra]` row ticks nothing). `[✓]` comes only from a row under the scenario's own title,
  green specs, or the plan's `already true`: a `unit` scenario ticks once an implement round finished after the
  specs were written (`state.md`) and un-ticks while the next one runs. A PASS verify gave only by the row's words,
  by the criterion's number, or by the round's verdict alone is `[≈]` — not counted as done, its line says which
  (`рядок verify названо не дослівно` · `лише загальний вердикт PASS` · `рядок verify лише за номером AC`), and it
  turns `[✓]` the moment the row is renamed; `ac-ledger.sh` re-drives such a scenario rather than carry it. `⚠ розбіжностей N` above the list is `acLint`: a criterion without a fate, a map row naming a
  criterion the ticket lacks, one this round owes with no scenario, a verify row not named after its scenario,
  a runtime scenario with no row in the last round. The work dir's files are re-read every 2 s while the pane is
  open, so a write no tool call of this session made (a background agent, another session) still shows.
  The card's title and these texts show in Ukrainian (`hooks/translate.ts`): `sonnet` translates each English
  text once, told what it is about — the ticket, and for a scenario its requirement and Given/When/Then — so a
  coined name («rail», «flip») becomes what is observed, not a calque; the prompt fixes the orthography, the
  dev words and the phase names, and the form per kind (a headline, a full criterion, a short tag, a note).
  `$.store` keeps each answer across sessions under `uk2:` — bump `VERSION` with the prompt to retranslate.
  The English shows until it lands or while the model fails (a retry after 10 min); an opened row shows the
  English under the Ukrainian; `e` switches the whole block to the original and back.
  A spec map written before the tags puts a row with no AC under «Додали самі». Click a row for its full text,
  the plan's words and its scenarios; click a section head to fold it. A section head, one column for all three:
  name, how many, an 8-cell bar, `✓ усі` or `✓ n  ✗ n  ~ n  · n ще не перевірено`, `· n відкладено`, and what
  the section is; a blank line above it only when the section above is open. Parsers: `hooks/criteria.ts`.
- «Історія» (`hooks/history.ts`), under the criteria — the ticket's ledger in `.claude/history/` (`/dev-retro`):
  the rounds we shipped (PR, merge, implement / verify / review counts), the returns QA and teammates reported
  (`🟠` open with the hint `/dev-retro KEY` · `🟢` analysed by a retro · `🟤` not ours / duplicate), each retro's
  escapes (`plan — what slipped`), and the lessons for the ticket's capabilities. Folded to one line
  (`1 раунд · повернень 1 (відкритих 1) · уроків 2`, amber while a return is open), `h` opens it; hidden when
  there is nothing. It asks `scripts/history.sh show KEY --json` only when the history dir, `lessons.md` or
  `scenarios.md` moved. A new open return on the pane's ticket is a `🟠` notification «Тікет повернули» with its
  text; the first look at a ticket only remembers the count.
- Notifications (`hooks/notify.ts`) — each reads as a message, not a log line: a title saying what happened in
  plain words (`Тести e2e впали`, `Чекаю на твоє рішення`, `Агент implementer мовчить 7 хв`), then up to three
  short lines — the numbers, the failing tests by name, where (`coupon-club-landing · 1:19`), the gate's question.
  By how much they need the person:
  - `🔒` Claude waits on you: a question (every gate's selector, AskUserQuestion of the main loop) or a permission
    prompt — a toast, the line under the prompt counting the wait (`🔒 ISTL-7 чекає на тебе 12 хвилин · План`), a
    reminder every 15 min, cleared by the answer;
  - `🔴` a run failed (with the failing tests' names) or hangs (a run's log silent past its kind's limit ×3, a
    subagent out of any tool for 6 min) — once per run / per silence;
  - `🟠` Claude finished its turn and idles; `🟢` a run over 20 s passed.
  Away from the terminal (no prompt, command or answer for a minute) `🔒` and `🔴` also go to the desktop
  (`notify-send`) with a sound (`paplay`). `/dev-hud notify all | important | off` (kept across sessions): `all` adds
  the desktop for a passed run over 2 min, `off` leaves the feed alone. Everything lands in the pane's «Події» feed
  (last 5, with the time), so a missed toast is still there. It starts folded to one line — the latest event —
  and `v` opens it.
- Keys: `b` vs HEAD / vs main · `r` refresh · `a` all diffs · `f` flagged only · `g` lockfiles · `c` fold criteria · `e` criteria in the original · `t` open the test runs · `w` open the subagents · `v` open the «Події» feed · `h` open «Історія» · `n` `p` `l` in a file · `o` WebStorm.

It reads what the OS already writes — `work/<KEY>/` (ticket, state, plan, fix-list, scenarios,
specs.red, spec-tamper, verify, review), `history.sh show KEY --json`, `.worktrees/.ports`, the status line's caches in
`$XDG_RUNTIME_DIR/istl-cache/`, and for the activity rows fe-check's `istl-check/<KEY>/<step>.log`, a
suite's redirected log, `.claude/e2e/.artifacts/runs/<KEY>/run.log` (written by `e2e.sh run` per slot: `# e2e` header,
Playwright's list output, `# exit` footer) and a background call's task output — and writes nothing but
its own state (`$.store` keeps each kind of run's last duration for the estimate). Parsers: `hooks/activity.ts`.

## Changing it

Every save reloads it in every running session, half-done edits included. So: copy the
folder to a scratch dir, change and check it there, then move the changed files back,
`hooks/register.tsx` last.

```bash
claude plugin test <folder>       # the specs in tests/
claude plugin validate <folder>   # manifest, hooks, state contract
<a worktree>/node_modules/.bin/tsc -p <folder> --noEmit
```

`hooks/criteria.ts` is also a library: `scripts/lib/ac-status.ts` (the gates' per-AC table) and
`scripts/lib/ac-ledger.ts` (the verify round's checklist) import it with Node's type stripping, so the pane
and the gates tick the same way. Keep it erasable TypeScript with no runtime imports (`import type` only —
no enums, namespaces or parameter properties), and run both scripts on a live ticket after changing it.

A new field must tolerate the state an older version left behind (`snap.x ?? null`):
a reload keeps the session's `$.state`. `hooks/ticket.ts` ports `scripts/lib/state-machine.awk`
and parses the artifacts' current formats — change them together.
