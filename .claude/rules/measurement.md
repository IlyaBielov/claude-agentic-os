---
paths: ["**/index.html", "**/angular.json", "**/app.module.ts", "**/app.config.ts", "**/main.ts", "**/*.routes.ts", "**/*-routing.module.ts"]
---

# Measurement — when a ticket needs before/after numbers (CRITICAL for perf work)

Some tickets are only "done" when a number moved: less JS on first load, a lower TBT, a third-party
script gone from a route. Words cannot prove that; a before/after measurement on the same setup can.
The tool is `bash .claude/scripts/perf/perf.sh <KEY> before|after|compare|status` (header = contract).
This rule decides **when** it is used. Read by the planner only when the ticket touches what the list
below names (startup, bundle, routes — `agents/planner.md` § Project rules), and by `/dev-plan`.

The decision is the agent's to PROPOSE and the human's to APPROVE: the planner writes it into the plan,
the Plan gate shows it, and the human approves or drops it together with the plan. Nobody measures
"just in case" — a full run costs ~6 min of machine time and a prod build.

## `measure: needed` — any ONE of these
- **The ticket asks for it:** performance, optimization, bundle / chunk / size, load time, LCP / TBT /
  CLS / Lighthouse, "lighter", lazy-load, preload, budgets, third-party / tracking scripts, SDK
  loading — or an AC that states a number or a "less / faster / removed from first load".
- **The diff will touch the first-load path**, even when the ticket does not say "performance":
  `index.html` (scripts, preconnects, inline bootstraps) · `angular.json` build options or budgets ·
  eager imports in `app.module.ts` / `app.config.ts` / `main.ts` · route `loadChildren` /
  `loadComponent` / preloading · adding, removing or swapping a dependency in `package.json` · global
  styles · when and how an analytics / ads / chat / maps SDK is loaded.
- **A refactor claims "no behavior change" on a heavy path** (a shell component, a module split) —
  the measurement is then the regression guard: `after` must not be worse than `before`.

## `measure: not needed` — say so in one line
Copy, styling of one component, logic inside one feature, a BE-contract change, a bug fix away from
the first-load path. Don't pad: `measure: not needed — logic in one lazy component`.

## What to measure (pick the modules, don't run all three by reflex)
- `bundle` — imports, dependencies, build config, lazy/eager boundaries. No serve needed.
- `vitals` — main-thread work or script loading on a route (LCP · TBT · long tasks, mobile ×4 CPU).
- `net` — which third-party hosts load, when, and how much.
- **Routes:** the routes the change affects + ONE unaffected control route (it proves the setup
  did not drift). Roles: `guest` for public pages, the roster role (`wholesaler`, …) whose login
  exists in `.claude/browser/.state/`. 2–4 routes; every route costs ~1 min of vitals.

## How it shows up in the plan (fixed block — `/dev-implement` and `/dev-review` read it)
```
### Measurement
measure: needed — <the one-line reason> | not needed — <reason>
modules: bundle, vitals, net
routes: guest /, wholesaler /leads, guest /auth/login (control)
expect: <what should move and roughly how much — e.g. 3p JS on guest / −400 KB; initial ≤ before>
```
A `needed` measurement adds a `verify` scenario whose proof is `work/<KEY>/perf/compare.md`
("Then the first load of `/` carries ≥300 KB less third-party JS than before"). The `expect:` line is
a prediction, not an AC — the AC is what the ticket says.

## Timing (owned by the phases, listed here so the plan can rely on it)
- `before` — `/dev-implement` step 1, BEFORE the workflow starts, on the untouched tree.
  If `perf.sh <KEY> status` shows a `before` taken on a different HEAD than the branch base, re-take it.
- `after` + `compare` — `/dev-review` step 1, before the round's suite and the verify agent start: either one next to it is noise.
  `compare.md` goes into `verify.md` and the review gate question.
- `/dev-push`'s FE-Impact carries the compare table to Jira (facts, not the dev-serve absolute numbers).
- Noise: same-tree reruns move TBT/LCP ±10–15 % and network KB a few %. A smaller delta is not a
  result, and a worse number inside the noise is not a regression — say "в межах шуму".

⛔ Never hand-build a measurement harness under `work/<KEY>/` again (ISTL-7696 and ISTL-7698 each
did: different methods, incomparable numbers, a copied login). Missing a metric → extend
`scripts/perf/`, so the next ticket gets it too.
