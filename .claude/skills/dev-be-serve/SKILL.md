---
name: dev-be-serve
description: Start the SHARED local backend — legacy BE :3000 v1 + only the NestJS monorepo services a ticket needs (:3001 v2, against stl-dev) — for a worktree the PERSON served --local. Agents never run it on their own (user rule 2026-10-19 — the BE runs on remote dev, its code is only read locally, to save memory). Thin wrapper over scripts/env/be-serve.sh — idempotent, HTTP-health-probed, flock-guarded, safe to re-run. Invoke only when the person asks for the local backend.
disable-model-invocation: true
argument-hint: "[--for <KEY>] [--svc a,b] [--be] [--mono] [--all-svc] [--swagger] [--sync]"
---

# /dev-be-serve — bring up the shared local backend

Runs in MAIN context. **Only on the person's word (user rule 2026-10-19):** worktrees serve the remote dev
API; BE code is READ in the local checkouts (grep, the WebStorm MCP), never run, to save memory. A BE change
not on dev yet is mocked with `page.route`. When the person asks for a local backend anyway (`/dev-serve
<KEY> --local`), this starts it: legacy BE on `:3000` (v1 `/api`)
+ the NestJS monorepo on `:3001` (v2 `/api/v2`), both against the shared **stl-dev** Mongo — **shared
singletons, not per-worktree**.

**Only what the ticket needs.** The monorepo never starts whole (20+ containers): the selection is the
infra from its `dev/services.config.json` (rabbitmq, redis — swagger excluded) + the core every login needs
(`api-gateway auth-service user-service setting-service`) + `search-service` with the legacy BE (v1 lead
search calls `:3002`) + what `--for` / `--svc` add. It is recorded in `.worktrees/.be/mono-services`, and the
status tally judges that selection, not every container on disk. A running selection is extended, never
shrunk. A service set `false` in the person's `services.config.json` is reported `🟤`, never enabled by us.

## Flags
- **`--for <KEY>`** — the usual call: adds the v2 services the ticket's diff and `plan.md` call
  (`/api/v2/<prefix>`, `baseUrlV2 + '/<prefix>'`, mapped through the gateway's prefixes). A guess to start
  from — a page that 502s on a v2 call names the missing one; add it with `--svc`.
- **`--svc a,b`** — add services by name, short name or gateway prefix (`lead`, `orders`, `auto-connect`);
  implies `--mono`.
- **(none)** — legacy BE + the monorepo's core selection (idempotent: a service already up is left running).
- **`--be`** — only the legacy BE (`:3000`). **`--mono`** — only the monorepo (`:3001`).
- **`--all-svc`** — every enabled service (the old `npm start` stack) — only when the person asks.
- **`--swagger`** — bring up the swagger-ui docs container (`:8080`, `http://localhost:8080/swagger`).
  **Opt-in and additive** (2026-08-27): the docs UI isn't driven during FE work, so it was removed from
  the monorepo's `dev/services.config.json` → `infra` list and the default run no longer starts it. Pass
  this flag ONLY when the user asks for the API docs — never as a fix for something else, and never on
  your own initiative. `--swagger` alone starts just the docs container, leaving the backend as it is.
- **`--sync`** — fast-forward the BE + monorepo repos first (`be-sync.sh`, inside the start lock) so
  local doesn't serve a version behind remote dev. FF-only and **`dev` only**: a checkout on another
  branch or a diverged one is `NEEDS-DECISION` and left untouched — relay it, never switch or reset it
  yourself. nodemon reloads the BE on its own; when `package-lock.json` moved in the pulled range the
  report says `npm ci` is needed — relay that too. Never add `--sync` on your own: the script only
  prints a `🟠 … behind origin/dev — /dev-be-serve --sync` hint; pulling is the user's call.

## Steps
1. **Start in the BACKGROUND** — `bash .claude/scripts/env/be-serve.sh --for <KEY> [flags]` with
   `run_in_background: true`. The monorepo's first docker build can take minutes; never block on it.
   The script is idempotent and detaches each service with `setsid` (own session, logfile under `.worktrees/.be/`, lock fd closed), so ending the background task does not take the backend down.
2. **Report** each service per `CLAUDE.md § Output style` (ports in `code`, `🟢` up · `🟠` still
   booting · `🟤` skipped/couldn't start). If a service reports `🟤 …env missing` or
   `🟤 docker not reachable`, relay that verbatim — it's a real prerequisite the user must fix (the
   `.env` files are hook-blocked for the agent (`secrets-read-blocker.sh`); only the user can create them).
   Also relay, without acting on them, the 🟠 lines it prints next to a running stack:
   - `… behind origin/dev — /dev-be-serve --sync` (local refs, no fetch) — the user decides on the pull;
   - `monorepo containers — k/n running; not serving: <name> — Exited (1) … · <last log line>` — report
     only, never `docker compose up` it: a container that crashed on its own config (its env file is
     user-owned) crashes again;
   - `nodemon is alive … but :3000 is unbound — the app crashed` — no second nodemon is started;
   - `listening … but /api/settings/version isn't answering — Mongo not connected?`.
3. **Readiness** — after kicking it off, you may poll `bash .claude/scripts/env/be-status.sh` to confirm
   `:3000`/`:3001` came up before telling the user a worktree is ready to serve. The status line's
   `local BE` row also flips 🟤→🟢 on the next render.
4. **Refresh the BE API index** — once `:3001` is answering, run `bash .claude/scripts/index/claude-be-index.sh`
   (it enumerates services from the monorepo checkout and probes the live gateway — no swagger needed)
   to pull each live service's OpenAPI into `project.db` (`be_endpoints`/`be_schemas` + the FE↔BE
   `contract` view), so structural BE questions and drift checks use the backend you just started. Skips
   itself cleanly if the BE isn't up yet; report its one-line summary (services · endpoints) and every
   `⚠ <svc>: OpenAPI did not answer` line — that service's earlier rows are kept and marked stale
   (`be-stats` shows them), so a missing contract match on it is not proof of drift. Query with
   `claude-db.sh {be-stats|be-endpoints|be-schema|contract}`.

## Reliability
- **A down swagger is NOT a problem to solve.** `:8080` off is its resting state — `be-status.sh`
  says `off (opt-in)` and the status row hides it entirely. Do not start it to "complete" the stack,
  and never report it as a failure.
- Never double-start: the script no-ops a port that's already listening, and refuses to start a
  second nodemon beside one that survived an app crash.
- Readiness is a probe on a route that proves the app (`be-lib.sh` § HTTP readiness): v1
  `/api/settings/version` (needs Mongo), v2 and search-service `/health/ready` — not the API base,
  whose catch-all 404 answers even with no DB behind it.
- If the monorepo doesn't reach `:3001` in a reasonable time, report the log tail
  (`.worktrees/.be/mono.log`) and move on — don't loop.
- Prerequisites are the user's: BE `.env` (MONGO_URI→stl-dev + secrets) and the monorepo's
  per-service `apps/*/.env` + `dev/services.config.json`. The skill never reads or writes them.
