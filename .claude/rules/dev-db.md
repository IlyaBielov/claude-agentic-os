---
name: dev-db
description: How the Agentic OS may read the shared dev MongoDB for planning/verification — READ-ONLY by default, destructive ops forbidden. Read by the planner and verify agent, and during Research/Analyze.
paths:
  - "**/*"   # process/knowledge rule — not file-scoped; read by planner + verify, applied whenever the DB is consulted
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

## Forbidden — destructive (blocked in `settings.local.json` → `permissions.deny`)
`drop-database` · `drop-collection` · `drop-index` · `delete-many` · `rename-collection`.
These are hard-denied. If one seems necessary, that is a signal to **STOP and ask the user** — the rule
is right. Never work around the deny (no shelling out to `mongosh`, no alternate client).

## Gated — writes (blocked to `ask`; deliberate local test seeding only)
`insert-many` · `update-many` · `create-collection` · `create-index` prompt for confirmation. Only use
them to **seed/adjust a test fixture you own** (your `ilya-*` account, a throwaway lead/order for a
ticket), with an explicit note of what you'll write and how it's reversible. Never bulk-mutate shared
collections; never touch another user's documents. Prefer additive, clearly-tagged test data.

## How planning uses the DB (Plan phase — via the planner)
BE code tells you the *intended* shape; the DB tells you the *real* one. When a ticket's behavior
depends on data, verify assumptions against `stl-dev` before writing the contract:
- Confirm a field **exists**, its real **type/nullability**, and its actual **enum/values** (schemas
  drift from the TS types).
- Check **cardinality / presence** (does every `lead` really have the ref the FE assumes? how often is
  it null?) so edge-case scenarios in `scenarios.md` are grounded, not guessed.
- Pull **one real document** for the feature area to shape fixtures and the BDD Given/When/Then.
Cite what you found in the plan's **Risks** ("DB: `lead.ai_strategy` is null for ~40% of
seeded orders → empty-state scenario is real"). See also the memory *Dev data facts* (MyCRM AI linkage).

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

## Key collections (orientation — not exhaustive)
`users`, `company_users` (accounts) · `leads`, `lead_summaries`, `lead_ai_deal_commands`,
`lead_call_strategies`, `lead_conversations` (lead + AI) · `orders`, `leads_outlet_orders`,
`order_notes`, `order_call_progress` (orders) · `subscriptions`, `premiums`, `proplans`, `vips`,
`transactions`, `balance_packages` (billing) · `companies`, `providers`, `properties`. Use
`collection-schema` before querying an unfamiliar one.
