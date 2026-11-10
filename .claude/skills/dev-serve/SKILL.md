---
name: dev-serve
description: 'Start / restart the dev server for a ticket worktree (or all worktrees) on its stable per-ticket port. Serves against the REMOTE dev API by default (nothing to start locally); --local (the local backend) only on the person's word — agents read BE code, never run it. Thin wrapper over scripts/ticket/worktree-serve.sh (+ worktree-stop.sh for --restart) — idempotent, a listening port just reports its URL. Use PROACTIVELY whenever a ticket''s app must actually be running: runtime verification, reproducing a bug, checking a change in the browser. :4200 is reserved for the user.'
argument-hint: "[TICKET-KEY] [--all] [--restart] [--local|--remote]"
---

# /dev-serve — start / restart a worktree's dev server

Runs in MAIN context. Brings up the Angular dev server for a ticket's worktree on its STABLE
per-ticket port (≥4201 — `:4200` is reserved for the user's own serve of the main checkout).
Wraps `scripts/ticket/worktree-serve.sh` (which owns port assignment + the `.ports` lock), plus
`scripts/ticket/worktree-stop.sh` for `--restart`.

## Flags
- **(none)** — start ONE worktree; if it's already listening, just report the URL (idempotent, no restart).
- **`--all`** — start EVERY existing worktree (each `.worktrees/<KEY>/` dir), each in the background.
- **`--restart`** — stop first, then start fresh (use after a wedged build or a stale watcher).
  Composes with `--all` (restart every worktree).
- **Backend (user rule 2026-10-19).** **Default = the REMOTE dev API** (`npm run start-local-dev` →
  `environment.local-dev.ts`): nothing is started on this machine. It sits behind Cloudflare Access — the
  script prints `🟠 … VPN off?` when every call would hit the Access login; surface that line and STOP-and-ask
  («увімкни VPN»), never switch to local because of it.
- **`--local`** — serve against the LOCAL backend (`npm start` → v1 `:3000` / v2 `:3001`). ⛔ **Only when
  the PERSON asks for it** — an agent never picks it: BE code is read in the local checkouts, never run (to
  save memory), and a BE change not on dev yet is mocked with `page.route`. Then the person's `/dev-be-serve
  --for <KEY>` starts only the services that ticket needs. **`--remote`** switches back. The choice is sticky per ticket
  (`.worktrees/.serves/<KEY>.backend`): a later serve or `--restart` without a flag keeps it; verify
  follows it.

## Steps
1. **Resolve target(s).**
   - `--all` → every `KEY` with a `.worktrees/<KEY>/` dir (skip dot-entries), newest-touched first.
   - else `$0` if given; else the `[A-Z]+-[0-9]+` in the current branch; else the newest
     `.claude/work/*/state.md`. If still none → ask.
2. **Precondition (don't set up here):** if `worktree-serve.sh` reports the worktree or its
   `node_modules` is missing, tell the user to run `/dev-research <KEY>` first (its worktree step) (worktree-setup owns
   creation) — do not create the worktree from this skill. On `--all`, skip such a key with a note
   and continue the rest.
3. **`--restart` only:** first `bash .claude/scripts/ticket/worktree-stop.sh <KEY> --keep-warm` (fast,
   foreground) to kill the listener + watcher — `--keep-warm` leaves the ticket's warm unit-test runner
   alone (a restart mid-implement must not cost the implementer a cold start) — then proceed to start.
4. **Start** — `bash .claude/scripts/ticket/worktree-serve.sh <KEY> [--local|--remote]` as a plain FOREGROUND
   call (`timeout: 150000`). The script detaches `ng serve` itself (setsid, log in
   `.worktrees/.serves/<KEY>.log`) and returns once the port binds — ⛔ never `run_in_background`: a
   background task owning the serve is what hung agents and got serves killed at the task time limit.
   Last line: `READY:` · `STARTING:` (still compiling — poll the port, don't re-run) · `FAILED:` (log
   tail above it) · `NEEDS-DECISION (res-cap)` (a NEW serve would pass the caps — ≤ 3 serves, ≥ 6 GB
   free — the rows above name what could be stopped, idle first: ask with ONE selector, each option a
   `worktree-stop.sh <KEY>` / `fe-check.sh <KEY> cold`, plus `Поки що зупинитися`; never stop anything
   unasked — it may be another session's). **Pass `--local` / `--remote` through** when given. (Without
   `--restart`, an already-listening port makes the script just re-report the URL — and a `🟠 it serves the
   <x> backend` line when the asked backend differs: switching needs `--restart`.)
5. **Report:** for each target, on `STARTING:` probe `/dev/tcp/127.0.0.1/<port>` until it listens, then give the clickable
   `http://localhost:<port>`. Per `CLAUDE.md § Output style`: keys **bold**, the serve URL clickable,
   `🟢` started / already-up · `🟤` failed-to-come-up. The serve link (the cockpit card, the status line's ticket row) turns green within ~15 s.

## Reliability
- Never take `:4200`; never hand-edit `.ports` (the script + `flock` own it).
- If a build doesn't come up in a reasonable time, report the tail of `.worktrees/.serves/<KEY>.log` and move on (on
  `--all`, one failure must not block the others) — don't loop.
