---
name: dev-db
description: How the Agentic OS may read the shared dev MongoDB for planning/verification and what may be written on dev — direct Mongo access is READ-ONLY by default, a QA case may save through the app as a test account (ledgered, cleaned up), destructive ops forbidden. Read by the planner, qa-cases and the verify agent, and by the main loop at Review's verify.
paths:
  # Loads when the main loop touches verify.md — Review's verify, the one place where the main loop picks the
  # accounts, seeds a fixture or reads the DB back. The planner and the verify agent read this file
  # themselves (agents/planner.md, agents/verify.md); every other phase's work/** touch never needs it.
  - ".claude/work/*/verify.md"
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

## Writes — three kinds, three rules (2026-11-10)
«Never write the dev DB» was written about direct Mongo writes and had grown to cover a test account pressing Save:
on ISTL-0796 six save cases passed on a mocked response and two were BLOCKED, so the BE — its validator, what
really lands in the document — was checked by nobody. The person: «давай робити запис у dev DB… заодно перевіримо
бекенд».

| Kind | Example | Rule |
|---|---|---|
| **through the app**, as an `ilya-*` test account, into that account's OWN documents | Save filter, editing its own program, a direct call to the same API with the account's token | allowed to the **verify** agent at Review, for the cases whose `Запис:` line says `створює` / `змінює` — ledgered and cleaned up (below) |
| **direct Mongo write** (a fixture) | `update-many` on the account's document | § Gated below: the main loop only, after the person's pick at the plan gate, old values in `work/<KEY>/db-seed.json` |
| **money · outbound · shared · someone else's** | buying a lead, a charge, Stripe, an SMS / email / CRM webhook, a global `settings` row, another user's document, deleting an account | never without its own gate; by default a `page.route` mock or `BLOCKED` |

How a write through the app is held (none of it rests on an agent's word):
1. **Declared before the code.** Every QA case has a `Запис:` line (`agents/qa-cases.md`): `нема` · `створює <що>
   → прибирання: <дія в застосунку>` · `змінює <що> → повернення: <дія>` · `гроші/назовні`. The plan gate shows
   in one line what will be written and how it goes away; approving the plan allows exactly that list. A case with no
   way back through the app is written with a mock.
2. **One writer.** Only verify, at Review (the code passed its gate). The implementer's own look at the screen always
   mocks the response — its code is not judged yet, and nothing is written twice.
3. **Marked.** What a case creates is named `qa-<KEY>-…`; the account is a non-admin `ilya-*` one — an admin's
   writes reach other people's data, so its cases are mocked.
4. **Ledgered.** `bash .claude/scripts/check/db-ledger.sh <KEY> add …` BEFORE the action (the case, the account, the
   request, what is written, the value before, the cleanup) → `work/<KEY>/db-writes.md`; it refuses a non-test
   account, an admin, a write with no cleanup, and paths that look like money, a purchase, a card, a message, a user
   or a shared setting (a wide list on purpose: a false refusal costs a mock, a miss buys a lead).
5. **Cleaned up the same way.** After the case verify removes or restores through the app, reads the DB back and
   only then `db-ledger.sh <KEY> close W<n> "<what the read-back showed>"`. Never a direct delete (denied anyway).
6. **Leftovers are seen.** `db-ledger.sh <KEY> status` with an open row: the review round is PARTIAL, `/dev-push`
   and `/dev-close` show `лишилось на dev: …` to the person.
7. **What the BE's answer means.** A real write checks three things for real: the FE's request body, the BE's own
   answer, the stored document. A 4xx / 5xx on a body the case expects to pass: the FE's body is wrong → `FAILED
   (код)`; the BE does not do what the ticket says → `BLOCKED (середовище: BE — …)`, a note for the person with the
   request and the answer, never a fix round.
8. **Still a mock when:** the BE change is not on dev yet · the state cannot be produced by actions · the case is
   `гроші/назовні` · another ticket has an open row with the same account (`db-ledger.sh <KEY> others`, passed to
   verify by `/dev-review` § 1) · the cases were written at Review and never passed the plan gate.
9. **Before the gate nothing lands.** The cases' author rehearses on the serve with every non-GET request aborted
   (`agents/qa-cases.md`); the implementer's look mocks the saving request.
10. **A leftover the person handled** is closed with their word at push (`close W<k> "людина: …"`).
The Mongo write tools stay on `ask`, the destructive ones on `deny`: the worst an agent can do is what the test
user can do in the browser.

## Gated — direct Mongo writes (blocked to `ask`; deliberate local test seeding only)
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
  it null?) so the QA cases' `Хто:` / `БД:` and the plan's contract table are grounded, not guessed.
- Pull **one real document** for the feature area to shape the contract table and the QA cases.
Cite what you found in the plan's **Risks** ("DB: `lead.ai_strategy` is null for ~40% of
seeded orders → the empty state is real"). See § Known dev data below (MyCRM AI linkage and the
other hand-seeded rows).

## How verify/testing uses the DB (Review's verify — via the verify agent)
- **Before:** the MAIN LOOP picks an existing `ilya-*` account, or seeds the fixture through a gated
  write the user authorized, and hands the verify agent the logins + expected values. The verify agent
  itself never writes to Mongo directly (`agents/verify.md`); wrong data → it stops and reports. A case's own
  save goes through the app (§ Writes).
- **After:** confirm the app's write actually landed — read back the document the flow should have
  created/updated (read-only) rather than trusting the UI toast alone.
- Log DB reads in `verify.md` alongside the Playwright/DevTools evidence.

## Test accounts (the `ilya-*` dev users — log in as these, never as a real customer)
All under `@ispeedtolead.com`, password-assigned; credentials live in `.claude/.env`
(`ISTL_<ROLE>_EMAIL` / `ISTL_<ROLE>_PASSWORD` per role + `ISTL_DEFAULT_ROLE`, formerly `.istl-creds`; hook-blocked by `secrets-read-blocker.sh` — never read by an agent;
the verify agent is handed them at runtime). Roles available:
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
  unprovable by hand; only a route mock produces page 2.
- `ilya-wholesaler@` has been found in **Game Mode ON** (set by someone else) → `/leads` redirects to
  `/game-mode`.
- **AutoMatch programs of `ilya-wholesaler@`** (ISTL-7793, 2026-10-08): #6 `6a70673c41cb740c7644ffbb` =
  the only ACTIVE one (AL + Autauga); #3 `6a350a0e86590b212c4e4b2e` = draft AZ/15 counties; #7
  `6ac78c8b75dbfa3c4ac382c4` = draft GA kept on purpose as a test fixture (owner DELETE → 403, only
  admin can remove). No active program without geo exists on dev → mock the list response with
  `page.route`, never a DB write.
