---
paths: ["**/index.html", "**/angular.json", "**/app.module.ts", "**/app.config.ts", "**/main.ts", "**/*.routes.ts", "**/*-routing.module.ts", "**/plan.md", "**/verify.md", ".claude/scripts/perf/**"]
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
- Noise: same-tree reruns move TBT/LCP ±10–15 % and network KB a few %. `compare.md` judges every number
  (`perf/verdict.mjs`): bundle exact; lab NEUTRAL inside ±10 % or the runs' own spread — NEUTRAL is «в межах
  шуму», never a win, and WORSE is a fact the gate weighs, not an automatic FAIL. Its `**Вердикт:**` line leads.
  After touching `compare.mjs` / `verdict.mjs`: `bash .claude/scripts/tests/perf-compare-selftest.sh`.
- Between tickets: `perf/baseline.sh` keeps origin/main's bundle (`.claude/perf-baseline.json`, the Check
  stage's build config); `/dev-review` checks every ticket against it — no `measure: needed` required.
- A role route that lands on `/auth/*` measured the login page: `perf.sh` fails the run (`✗ login rejected`)
  and `compare.md` marks the row `🔴 недійсне` — re-save the login, re-run; such a row is never reported
  (ISTL-7706 r4: the saved admin and wholesaler logins had died — a Log Out ends one — and «3p JS −76 %»
  compared `/leads` before with the signup page after).

## Diagnosis — WHY a number is bad (the `chrome-devtools` MCP)
Shelves: `perf.sh` = the numbers (the only proof) · `playwright-cli` = driving and proving behavior ·
`chrome-devtools` MCP = explanations only (local scope, `chrome-devtools-mcp@1.11.0`, headless, isolated,
usage statistics and CrUX off, network headers redacted). Its own Chrome shares nothing with playwright-cli.
**When:** a perf ticket whose cause is unknown, before planning (the plan should fix the cause, not a guess) ·
a `compare.md` row that got worse · a leak · a Lighthouse a11y row at verify. Never «just in case».
1. `bash .claude/scripts/perf/cdt-prep.sh <KEY> <role|guest>` → `READY:` (it refuses a busy machine, a dead
   serve, an expired token, and prints the emulate arguments + the output dir).
2. `new_page {url: <origin>/favicon.ico, isolatedContext: "<KEY>"}` → role: `evaluate_script {sourcePath: <js>,
   format: "script"}` → `emulate` with the printed arguments (the conditions `vitals` measured) →
   `navigate_page {url: <route>}` → `evaluate_script` `location.pathname` must be where `vitals` landed (its
   `finalPath`; `/` → `/homepage` is normal) — `/auth/*` for a role means the login is dead: STOP, re-save it
   with playwright-cli; never diagnose the page you were bounced to. A call that times out on an «Open dialog»
   → `handle_dialog`.
3. **Why slow:** `performance_start_trace {reload: true, autoStop: false, ignoreCache: true}` → `evaluate_script`
   `() => new Promise(r => setTimeout(r, 13000))` (vitals' settle; `autoStop` ends before a late LCP and
   reports none) → `performance_stop_trace {filePath: <abs>}` — its `URL:` line must be that page — then
   `performance_analyze_insight` on the insights it lists.
   **Valid on `ng serve`:** what runs on the main thread and whose it is (LCP element and the phase that
   dominates, long tasks and their scripts, `ForcedReflow`, `CLSCulprits`, `ThirdParties` by main-thread time).
   **Not valid** (an unoptimized Vite build): bytes, `LegacyJavaScript`, `DuplicatedJavaScript`, `Cache`,
   `DocumentLatency`, `ModernHTTP`, `RenderBlocking`, `NetworkDependencyTree` — those need `perf.sh` `bundle`
   (a production build). Milliseconds under a trace run high (guest `/`: LCP 10.4 s traced, 3.9–4.7 s in
   vitals): quote causes, never CDT numbers.
4. **Leak:** `take_heapsnapshot` → the action ×5 (input tools; `handle_dialog` for a dialog) → snapshot →
   `compare_heapsnapshots` → `get_heapsnapshot_retaining_paths` of what grew → `close_heapsnapshot`.
5. **Lighthouse** (`lighthouse_audit {mode: "snapshot"}`): accessibility · SEO only, after the landing check.
   A failing audit counts only when its nodes are in what the diff changed; the rest is «було до тікета», a
   note. `agentic-browsing` is ignored.
6. **Output:** `work/<KEY>/perf/diag/diag.md` — route, conditions, ≤ 3 causes, each with its evidence (insight,
   script, node). Delete the `.heapsnapshot` files (~120 MB each) once it is written; `close_page` your page.
   CDT numbers never go into `verify.md`, `compare.md`, FE-Impact, Jira or a PR.

⛔ Never hand-build a measurement harness under `work/<KEY>/` again (ISTL-7696 and ISTL-7698 each
did: different methods, incomparable numbers, a copied login). Missing a metric → extend
`scripts/perf/`, so the next ticket gets it too.
