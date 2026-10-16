# Why `agents/planner.md` says what it says

Not loaded by any agent or rule: the incident behind each planner imperative, so the agent's own file
carries the rule only. A lesson's id is its row in `.claude/history/lessons.md`; the rule's imperative
lives in `agents/planner.md` and its independent check in `agents/plan-critic.md` § Lesson checks.

## Removal inventory (pre-dates the lessons log)
ISTL-7683: a removed `appliedFromDraft` check also muted realtime refetches — nobody listed that path,
and it cost two fix rounds.

## L-004 — an opt-out input also protected the host's own navigations
ISTL-7691 (retro-2, 2026-10-12): dropping `[skipUrlSync]` on `/lead-hub` let the panel's first
navigation cancel the host constructor's `navigate(['/404'])` (`lead-hub.component.ts:189`). The Removal
inventory rule existed and did not fire: «flag» was read as a feature flag.

## L-005 — URL read ⇄ write
ISTL-7691: `?provider=` hydrated as `providers`, stayed as page-owned, and the first × did not clear it.

## L-006 — sweep the trigger, not the mechanism
ISTL-7691 r2 fixed `?provider=` on `/lead-hub` through the alias mechanism; the same provider-page link
into `/my-leads` (orders, no alias) still kept `provider` in the URL and in `/orders` after × (R3).

## L-007 — a choice for the person is never a Risk
ISTL-7793 (retro-1, 2026-10-14): «BE merged on dev but missing locally — user's call» sat in Risks, so
the gate never asked sync-or-mock; verify then asked for the real response.

## L-013 — the gate's script checks are also planner instructions
ISTL-7684 (retro-1, 2026-10-14): invented `AC<n+1>` rows and an undeclared spec another capability cites
failed `ac-status.sh` / `scenarios-lint.sh` at the gate, one re-plan each.

## L-015 — a scope cut is never the default answer to an unproven premise
ISTL-7706 (retro-1, 2026-10-14): «Крок 3 — Лишити на потім» was recommended after POST /leads/count was
found, and «unequal → /leads keeps limit-1» dropped /leads although the list's totalDocs was the stale
number.

## L-016 — a changed shared method → every caller
ISTL-7706: `OrdersService.getCount` got the `dateTimezone` shift for the `/my-leads` probe; the admin
dashboard KPI passes a digit-string `date_start` → `NaN` → KPI 0, caught only at review round 4.

## L-023 — a departure from the ticket people's rule is their question
ISTL-7689 (retro-1, 2026-10-15): the single author-label rule (BE handoff 14.10, QA 13.10) was a Decision
recommended against at Plan; the BA chose it later — a fix round, a second push and a second FE-IMPACT.

## L-024 — a BE premise cites the BE guard
ISTL-7689: «the BE 403 on a support post does not depend on the ticket type» decided the reply-box pick
at the gate; `issueMessages.js:212-221` accepts the owner and the company's members — review round 1
caught it, one fix round.

## WebStorm index (2026-08-31)
The two BE repos are permanently indexed by the running IDE; `project.db`'s BE layer comes from the
running backend's OpenAPI and no-ops while it is down (its resting state). `.worktrees/**` is excluded
from the index (`.idea/ispeedtolead.iml`): indexing 4 Angular worktrees exhausts inotify and breaks the
running `ng serve`s.

## `### e2e to check` is what runs
No computed `affected` run at Verify / Commit & PR (user, 2026-10-15): the planned list is approved at
the gate and is the whole regression set, so a spec that only shares a page stays off.
