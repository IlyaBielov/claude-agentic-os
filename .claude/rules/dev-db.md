---
name: dev-db
description: How the Agentic OS may read the shared dev MongoDB for planning/verification — READ-ONLY by default, destructive ops forbidden. Read by the planner and verify agent, and during Research/Analyze.
paths:
  # Loads when the main loop touches a ticket's artifacts or the e2e / spec trees — the phases where it
  # seeds fixtures or reads the DB back. The planner and the verify agent read this file themselves
  # (agents/planner.md, agents/verify.md), so it need not be resident on every turn.
  - ".claude/work/**"
  - ".claude/e2e/**"
  - ".claude/specs/**"
---

# Dev DB awareness (CRITICAL — do not break the shared dev database)

The Agentic OS can consult the real dev database to plan and verify against **actual data shape**,
not just BE code and TypeScript types. This is authoritative for how any agent touches the DB. The
core rule: **the DB is a shared team resource — reading is cheap and encouraged; writing is dangerous
and gated; destroying is forbidden.**

## What / where
- **Database:** `stl-dev` (MongoDB, ~12 GB, ~163 collections), reached through the connected
  **`mongodb` MCP server** — no connection string is handled by hand, the server is pre-wired.
  **Wiring caveat:** this server is defined at **user scope** (`~/.claude.json`), NOT in any project
  file (there is no `.mcp.json` since 2026-09-03) — so on a fresh machine/profile the whole DB-awareness layer (planner/verify mcp tools)
  silently vanishes until it's re-added there. If DB tools are missing, that's the first thing to check.
- **It is the SHARED dev environment**, not a local throwaway. A bad write or drop breaks dev for the
  whole team (and every worktree's serve). Treat it like production-for-blast-radius, dev-for-data.
- **Sanity check before any query:** `list-databases` must show `stl-dev` (and only dev-shaped names).
  If you ever see a production-looking database name, **STOP** and ask — never assume the connection.

## Allowed — read-only (use freely for planning & verify)
`list-databases` · `list-collections` · `collection-schema` · `collection-indexes` ·
`collection-storage-size` · `db-stats` · `count` · `find` · `aggregate` · `aggregate-db` · `explain` ·
`export` (to a local file only).

Read discipline (the auto-classifier also enforces the PII half):
- **Scope every query to the task.** Filter narrowly; never pull broad slices of the collection.
- **Never harvest other people's PII.** Query only the records the task is about (e.g. *your own*
  `ilya-*` test accounts, or the specific lead/order under the ticket). A query whose filter would
  return arbitrary users' emails/phones will be denied — and rightly so.
- **Project only the fields you need**, and never `email`/`phone`/`password`/`stripe_*`/`zapier_api_key`/
  `last_ip`/`ip_list` unless the task is specifically about that field. Prefer `count`/
  `collection-schema`/`aggregate` summaries over dumping whole documents.
- Always pass a `limit`; never run an unbounded `find`.
- Run `collection-schema` before querying an unfamiliar collection (`list-collections` is the inventory).

## Forbidden — destructive (blocked in `settings.local.json` → `permissions.deny`)
`drop-database` · `drop-collection` · `drop-index` · `delete-many` · `rename-collection`.
These are hard-denied. If one seems necessary, that is a signal to **STOP and ask the user** — the rule
is right. Never work around the deny (no shelling out to `mongosh`, no alternate client).

## Gated — writes (blocked to `ask`; deliberate local test seeding only)
`insert-many` · `update-many` · `create-collection` · `create-index` prompt for confirmation. Only use
them to **seed/adjust a test fixture you own** (your `ilya-*` account, a throwaway lead/order for a
ticket), with an explicit note of what you'll write and how it's reversible. Never bulk-mutate shared
collections; never touch another user's documents. Prefer additive, clearly-tagged test data.

## The company e2e suite's fixtures — the one sanctioned automated write path (user, 2026-10-12)
The e2e repo's tests (`rules/e2e-repo.md`) run against the local backend and therefore write to
`stl-dev`: a fixture registers a fresh `autotest+…` user and seeds a lead, and deletes both after the
test. That is allowed — QA's own runs on dev already do it (≈1,100 `autotest+` users there) — under
`rules/e2e-repo.md` § Data: a test writes only records it created itself, hands each one to the cleanup
store at once, and never changes the shared seed accounts. It is not a licence for an agent: the agents'
own access stays read-only as above, and a write outside the suite's fixtures is still gated.

## How planning uses the DB (Plan phase — via the planner)
BE code tells you the *intended* shape; the DB tells you the *real* one. When a ticket's behavior
depends on data, verify assumptions against `stl-dev` before writing the contract:
- Confirm a field **exists**, its real **type/nullability**, and its actual **enum/values** (schemas
  drift from the TS types).
- Check **cardinality / presence** (does every `lead` really have the ref the FE assumes? how often is
  it null?) so edge-case scenarios in `scenarios.md` are grounded, not guessed.
- Pull **one real document** for the feature area to shape fixtures and the BDD Given/When/Then.
Cite what you found in the plan's **Risks** ("DB: `lead.ai_strategy` is null for ~40% of
seeded orders → empty-state scenario is real"). See § Known dev data below (MyCRM AI linkage and the
other hand-seeded rows).

## How verify/testing uses the DB (step 6 — via the verify agent)
- **Before:** the MAIN LOOP picks an existing `ilya-*` account, or seeds the fixture through a gated
  write the user authorized, and hands the verify agent the logins + expected values. The verify agent
  itself never writes (`agents/verify.md`); wrong data → it stops and reports.
- **After:** confirm the app's write actually landed — read back the document the flow should have
  created/updated (read-only) rather than trusting the UI toast alone.
- Log DB reads in `verify.md` alongside the Playwright/DevTools evidence.

## Test accounts (the `ilya-*` dev users — log in as these, never as a real customer)
All under `@ispeedtolead.com`, password-assigned; credentials live in `.claude/.istl-creds`
(hook-blocked by `secrets-read-blocker.sh` — never read by an agent; the verify agent is handed them at runtime). Roles available:
- `ilya-admin@ispeedtolead.com` — **admin**
- `ilya-wholesaler@ispeedtolead.com` — **wholesaler** (primary, "BIELOV Dev", most-recently active)
- `ilya-company-owner@ispeedtolead.com` — wholesaler / company **owner**
- `ilya-company-user@ispeedtolead.com` — company **member** (DEV Account)
- `ilya-buyer@ispeedtolead.com` — **buyer**
- `ilya-wholesaler2 … 14@ispeedtolead.com` — extra wholesaler/agent variants for multi-account / role
  cases (some `role: agent`).

Pick the account whose **role** matches the feature under test; default to `ilya-wholesaler@` for
standard wholesaler-side UI.

## Known dev data (as of 2026-10-08)
What is actually in `stl-dev` beyond the accounts above — read before planning or verifying against it:
- The user's own `ilyabielov@gmail.com` is NOT in `stl-dev.users`; only the `ilya-*` accounts are.
- **NEXT60 settings rows were hand-inserted 2026-08-24** (user-directed exception; the BE seed never ran
  on dev): 11 `next_purchase_coupon_60_*` rows, all values Strings — `enabled="true"`, `prefix="NEXT60"`,
  `discount="60"`, `ttl_hours="100"`, `usage_limit="5"`, `lead_min_price="29"`, `trigger_codes=""` (empty =
  ANY NEXT70 promotes), `start_ts="1787570460716"`. Webhook rows `public:false`; their slugs were renamed
  by the BE to `coupon_issuance_webhook_*` (2026-08-26) but the dev rows still carry the old names. Don't
  re-seed; if the section looks empty, check whether someone deleted them. ⚠ Dev NEXT70 values drifted
  from the tickets (`lead_min_price="76"`, `ttl_hours="55"`, `usage_limit="3"`) — verify against DB
  values, not the ticket.
- **Two test provider rows** (ISTL-7546): `6a97ec9399da6718ac52ec61` → `ilya-wholesaler@`,
  `6a97ecbe99da6718ac52ed2b` → `ilya-wholesaler2@`. They make those accounts see the LeadFeed partnership
  banner. Removal = the app's remove flow (`removed: true`).
- **MyCRM AI cards** (`order.lead.call_strategy` / `.summary`) are FORWARD-populated: the LEAD doc holds
  ObjectId refs to `lead_call_strategies` / `lead_summaries`; the `lead` field on those docs is not used.
  Some seeded orders (`Lead_Me N.` #100678) point at a lead id absent from `leads` → nothing renders;
  check the lead exists first.
- **Game-mode attempts never exceed ~10 per lead** while `ATTEMPTS_PAGE_SIZE = 100` → paging is
  unprovable by hand; only the route mock in `.claude/e2e/game-mode-results/` produces page 2.
- `ilya-wholesaler@` has been found in **Game Mode ON** (set by someone else) → `/leads` redirects to
  `/game-mode`.
- **AutoMatch programs of `ilya-wholesaler@`** (ISTL-7793, 2026-10-08): #6 `6a70673c41cb740c7644ffbb` =
  the only ACTIVE one (AL + Autauga); #3 `6a350a0e86590b212c4e4b2e` = draft AZ/15 counties; #7
  `6ac78c8b75dbfa3c4ac382c4` = draft GA kept on purpose as the e2e fixture (owner DELETE → 403, only
  admin can remove). No active program without geo exists on dev → mock the list response with
  `page.route`, never a DB write.
