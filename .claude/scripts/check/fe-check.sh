#!/usr/bin/env bash
# fe-check.sh — tsc · lint · unit specs for ONE ticket worktree, bounded so the call always RETURNS.
#
# WHY: agents ran these checks by hand and hung. `tsc` ×2 + `flock … ng test` easily passes the Bash
# tool's 120 s default, the harness moves the call to the background, and the agent then polls it with
# `until ! pgrep -f "ng test"; do sleep 5; done` — a pattern that matches the poller's OWN command line,
# so it spins until the 10-min ceiling (seen: ISTL-7698 600 s + 590 s, ISTL-7683, ISTL-7746) and leaves
# "1 shell still running" behind. Here every step runs in the foreground under `timeout` (which kills the
# whole process group — vitest workers included), inside one deadline below the tool's 600 s ceiling,
# and the script prints a verdict instead of leaving something to poll.
#
# Usage:  fe-check.sh <KEY> [--tree AC<n>|verify] [tsc] [lint] [fix] [test [<spec.ts>…]] [ac <n>] [suite] [build] [gate] [warm] [cold]
#         (no step = tsc lint test)
#   --tree <name>  (first, right after <KEY>) — an EPOCH tree of the ticket (lib/epoch.sh, os-rebuild 4.1–4.3,
#               EPOCHS=1): .worktrees/<KEY>/.epoch/<name> instead of the worktree. Its own warm runner
#               (.serves/<KEY>.epoch-<name>.warm.pid — counted under res-guard's warm cap), logs
#               (istl-check/<KEY>/epoch-<name>), cache, and ledger work/<KEY>/.epoch/<name>.ac-runs.md: a tree's
#               verdict is the search's, never the round's — ac-runs.md stays the worktree's. Only tsc · test ·
#               ac · warm · cold (the round's gate runs once, on the worktree).
#   tsc         tsc --noEmit on tsconfig.app.json and tsconfig.spec.json (whichever exist)
#   lint        eslint + prettier --check on the ticket's changed *.ts/*.html/*.scss (vs origin/main AND
#               vs origin/dev when that ref exists — CI lints the PR against dev; working tree and untracked
#               included) — never on an empty list (that sweeps the repo); then lib/rule_scan.py on the ADDED lines
#               of those .ts files (deep-relative · effect-writes → `file:line — rules/<file>.md`, a FAIL; L-120)
#   fix         eslint --fix + prettier --write on the same list, then lint
#   test        ng test --no-watch. Given spec files → exactly those (`--include`, the spec-author's slice).
#               None given → the FULL suite, with the affected specs (changed spec files + the sibling spec
#               of each changed .ts / .html file) reported first, and nothing at all when no .ts/.html
#               changed. Measured 2026-10-12: the ~42 s bundle build is the cost of every ng test call and
#               the --include filter saves ~4 s of it (affected 12 s vs suite 16 s), so an affected-only
#               run bought nothing but a blind spot (ISTL-7787: a far spec red, found only at /dev-push).
#               Serialized on the ticket's <KEY>-ng-test lock, the same one parallel spec-authors use.
#   ac <n>      ONE acceptance criterion's unit specs — the implementer's loop unit (the criterion is the unit of
#               work, `rules/flow-tdd-bdd.md` § The criterion is the unit): lib/ac-specs.ts resolves the spec files of
#               every unit row under AC<n> in work/<KEY>/scenarios.md (the map's Target cell, loosely named,
#               onto the worktree), judges them on the warm runner (~5 s; cold: `--include` of exactly them),
#               and records the verdict in work/<KEY>/ac-runs.md — `AC<n> unit: PASS|FAIL <ISO> · tree <sha> ·
#               <k> spec file(s) · <files>[ · <note>]`, append-only, the last line per criterion wins; the HUD
#               and ac-status.sh tick the criterion's unit rows from it. The warm reader judges the merged
#               state, so the same call also sees a spec of an already-green criterion go red: that criterion
#               gets a FAIL line too (`regressed after AC<n>`) and the call fails. A unit row whose spec is not
#               written yet is a FAIL (`spec missing`), never skipped. Only fe-check writes ac-runs.md.
#   suite       the FULL unit suite explicitly (~1 min) — what CI runs; a PASS stamps every criterion in
#               ac-runs.md (one line each, plus `own` for the unit rows under no criterion). /dev-implement's check runs it once per
#               round, inside `gate`; a `test` run on the same tree already answers it.
#               Always a cold `ng test --no-watch`: the CI-equivalent proof, never the warm runner's state.
#               Under the machine-wide heavy lock (res-guard.sh: one cold suite · ng build · e2e run at a time).
#               The specs listed in .claude/flaky-specs.txt (one path per line, `#` comments) are left out
#               (`--exclude`) and counted: `🟤 flaky skipped: n`. Only the person, or a retro after the same
#               flake twice (the moratorium, agents/retro.md), adds a line there.
#   build       `ng build` in the configuration dev-CI builds (angular.json: `dev`, else `development`, else the
#               default), output to the worktree's gitignored dist/. Under the machine-wide heavy lock.
#   gate        the end-of-round check, ONE call: tsc ∥ lint ∥ suite (three processes at once, reported in that
#               order when all three are back) → build, each answered from the cache when it passed on this
#               tree; build is skipped after any failure. `fix`, when asked for, runs alone before the three.
#               /dev-implement's check runs it ONCE per round, at its end (user, 2026-10-16: Implement and Review
#               ran it too, /dev-push a third time — «запускатися повинно один раз»). It appends the round to
#               work/<KEY>/check.md — `## round N · <ISO> · tree <sha> · PASS|FAIL (<steps>)|TIMEOUT (<step>)`, one
#               `- <step>: …` line each, `- fix rewrote: <files>` — and /dev-push only compares that tree with
#               the one it ships (ship-preflight.sh `## check`), never runs a step. A TIMEOUT here: call `gate`
#               again — the passed steps are cached, the next call starts where this one stopped. A round whose
#               every step was `(cached)` on the tree check.md's last PASS round already names adds nothing
#               and is not written.
#   warm        start the ticket's WARM runner: ONE detached `ng test --watch` per worktree (lib/fe-warm.sh,
#               reader lib/fe-warm.py) that rebuilds in 2–3 s and reruns only the specs an edit reaches.
#               Idempotent, returns at once; the first results land ~50 s later and a self-priming touch
#               pays the ~35 s FULL first rebuild right away (every first rebuild after a start is full),
#               so the first real edit already gets the 3 s path. Measured 2026-10-13 (1 156 tests): ~5 s
#               from edit to verdict vs ~55 s per cold `ng test`. ~5 GB RSS per worktree. A NEW runner starts only
#               under res-guard's caps (≤ 2 runners, ≥ 6 GB RAM available — lib/heavy.sh); over them `test` / `ac`
#               take the cold path and say why. A runner nobody asked for 30 min stops itself (lib/fe-warm.sh).
#   cold        stop the warm runner and forget its state.
#   While a warm runner is alive (or FE_CHECK_COLD != 1 and `test` can start one — the first call then
#   costs what a cold run costs and every later call ~5 s), `test` is answered from it: the reader waits
#   until the watcher's last cycle began AFTER the newest edit under src/ and is quiet, then judges the
#   merged state — the requested files (`--only`), or every spec the watcher knows with the affected
#   ones required (`--expect`). A spec file created after the start is unknown to the watcher (the
#   Angular builder fixes its entry points at start): `test` restarts it then and waits for the full run.
#   A rebuild that fails is `🔴 test — build failed` with the ✘ [ERROR] lines, same as cold. Stopped by
#   `cold`, worktree-stop.sh (so `/dev-exit`'s stop; `/dev-serve --restart` passes --keep-warm) and the teardown.
#
# Result cache: a step that PASSED on the same code is not run again. The key is the worktree's tree id
# (lib/ws.sh tree_id: tracked edits + untracked files) + the step (+ its explicit spec list); `lint` and
# `fix` also key on origin/main + origin/dev because their file list comes from those refs — tsc and the
# specs read only the tree, so a `git fetch` that moves origin/dev (the /dev-push pre-flight does) no
# longer re-runs the suite (2026-10-12: every push paid the suite again for that). A passing `suite` (or a
# `test` that ran as the suite) also answers `test` on that tree; `fix` and `lint` answer each other. Only
# PASS is cached; FE_CHECK_NO_CACHE=1 bypasses it.
# Env: FE_CHECK_BUDGET (default 540 s) — the whole call's deadline; each step gets what is left. Waiting for
#        the heavy lock (suite, build) is not work and is not in it: the wait prints `WAITING: heavy lock —
#        <holder>` every 30 s and the budget is moved by the time waited. Past ISTL_HEAVY_WAIT (1200 s) of
#        waiting the call ends `NEEDS-DECISION (lock: <holder>)` after res-guard.sh status (what could stop).
#      FE_CHECK_COLD=1 — `test` ignores the warm runner and never starts one (a plain `ng test --no-watch`).
# Logs: ${XDG_RUNTIME_DIR:-/tmp}/istl-check/<KEY>/<step>.log (full output; the report shows the tail);
#       the warm runner's: warm.log (ms-stamped watcher output), warm-state.json (merged results),
#       its pid in .worktrees/.serves/<KEY>.warm.pid (session leader, cwd = the worktree).
# Last line: RESULT: PASS · RESULT: FAIL (<steps>) · RESULT: TIMEOUT (<step>) · NEEDS-DECISION (lock: <holder>) · ERROR: <why>
# Exit: 0 pass · 1 fail · 124 timeout · 2 usage / no worktree · 3 heavy lock not had within ISTL_HEAVY_WAIT.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$HERE/../lib/ws.sh"
. "$HERE/../lib/heavy.sh"
. "$HERE/../lib/lint-tools.sh"

KEY=${1:-}
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "ERROR: usage: fe-check.sh <KEY> [tsc] [lint] [fix] [test [<spec.ts>…]] [ac <n>] [suite] [build] [gate] [warm] [cold]"; exit 2; }
shift
TREE_NAME=""
if [ "${1:-}" = --tree ]; then
  TREE_NAME=${2:-}; [[ "$TREE_NAME" =~ ^(AC[1-9][0-9]*|verify)$ ]] || { echo "ERROR: --tree needs AC<n> or verify"; exit 2; }
  shift 2
fi
WT="$(ws_root)/.worktrees/$KEY${TREE_NAME:+/.epoch/$TREE_NAME}"
[ -f "$WT/angular.json" ] || { echo "ERROR: no worktree with angular.json at $WT"; exit 2; }
WARM_NAME="$KEY${TREE_NAME:+.epoch-$TREE_NAME}"   # .serves/<WARM_NAME>.warm.pid (lib/heavy.sh warm_pid_of)

STEPS=() SPECS=() s="" AC_N="" GATE=0
while [ $# -gt 0 ]; do
  case "$1" in
    tsc|lint|fix|test|suite|build|warm|cold) STEPS+=("$1") ;;
    gate) STEPS+=(tsc lint suite build); GATE=1 ;;
    ac) [[ "${2:-}" =~ ^[1-9][0-9]*$ ]] || { echo "ERROR: ac needs a criterion number: fe-check.sh <KEY> ac <n>"; exit 2; }
        [ -z "$AC_N" ] || { echo "ERROR: one ac <n> per call"; exit 2; }
        STEPS+=(ac); AC_N=$2; shift ;;
    *.spec.ts) s="${1#"$WT"/}"; SPECS+=("${s#./}") ;;
    *) echo "ERROR: unknown argument: $1"; exit 2 ;;
  esac
  shift
done
[ ${#STEPS[@]} -gt 0 ] || STEPS=(tsc lint test)
[ ${#SPECS[@]} -eq 0 ] || [[ " ${STEPS[*]} " == *" test "* ]] || STEPS+=(test)
[ ${#SPECS[@]} -eq 0 ] || [ -z "$AC_N" ] || { echo "ERROR: ac <n> picks its own spec files — no file list with it"; exit 2; }
WORK="$(ws_root)/.claude/work/$KEY"
RUNS="$WORK/ac-runs.md"
if [ -n "$TREE_NAME" ]; then
  for s in "${STEPS[@]}"; do case "$s" in tsc|test|ac|warm|cold) ;; *) echo "ERROR: --tree $TREE_NAME runs only tsc · test · ac · warm · cold — the round's $s runs on the worktree"; exit 2 ;; esac; done
  mkdir -p "$WORK/.epoch"; RUNS="$WORK/.epoch/$TREE_NAME.ac-runs.md"
fi

# epochs (lib/epoch.sh, EPOCHS=1): on = EPOCHS=1 or an epochs.md started in this implement round; live = not squashed
# yet. While live, `ac <n>` judges the ★ unit rows only (lib/ac-specs.ts AC_SPECS_HEADLINE_ONLY): the other unit
# rows get their specs after Green (os-rebuild 4.8) and are judged once the epochs are squashed
epochs_on() {
  [ "${EPOCHS:-0}" = 1 ] && return 0
  local es is; es=$(grep -oP '^started: \K\S+' "$WORK/epochs.md" 2>/dev/null | tail -1); is=$(grep '^implement started:' "$WORK/state.md" 2>/dev/null | tail -1 | awk '{print $3}')
  [ -n "$es" ] && { [ -z "$is" ] || [[ ! "$es" < "$is" ]]; }
}
epochs_live() { [ -f "$WORK/epochs.md" ] && epochs_on && ! awk '/^started: /{s=0} /^squash: /{s=1} END{exit !s}' "$WORK/epochs.md"; }
! epochs_live || export AC_SPECS_HEADLINE_ONLY=1

LOGS="${XDG_RUNTIME_DIR:-/tmp}/istl-check/$KEY${TREE_NAME:+/epoch-$TREE_NAME}"; mkdir -p "$LOGS"
DEADLINE=$(( SECONDS + ${FE_CHECK_BUDGET:-540} ))
BIN="$WT/node_modules/.bin"
# No prompt may ever wait on stdin: CI=1 + analytics off + </dev/null on every step.
export CI=1 NG_CLI_ANALYTICS=false FORCE_COLOR=0 NO_COLOR=1

FAILED=() TIMED_OUT="" CHECK_LOG=() FIX_FILES=""

left() { echo $(( DEADLINE - SECONDS )); }

# heavy_wait <step> — the machine-wide heavy lock for suite / build. The wait is outside the budget: the
# deadline moves by HEAVY_WAITED (also left in .heavy-waited for a parent when this runs in the parallel
# group). Not had within ISTL_HEAVY_WAIT → .lock-blocked names the holder and the call ends NEEDS-DECISION.
heavy_wait() {
  local rc
  heavy_enter "fe-check $KEY $1" "${ISTL_HEAVY_WAIT:-1200}"; rc=$?
  DEADLINE=$(( DEADLINE + HEAVY_WAITED ))
  [ "$HEAVY_WAITED" -eq 0 ] || echo "$HEAVY_WAITED" >>"$LOGS/.heavy-waited"
  [ $rc -eq 0 ] && return 0
  cat "$(lock_path heavy).holder" 2>/dev/null >"$LOGS/.lock-blocked" || true
  [ -s "$LOGS/.lock-blocked" ] || echo 'holder unknown' >"$LOGS/.lock-blocked"
  TIMED_OUT=$1; echo "🔴 $1 — no heavy lock within ${ISTL_HEAVY_WAIT:-1200}s ($(cat "$LOGS/.lock-blocked"))"
  return 124
}

# run <step> <cmd…> — bounded, foreground, output to the step's log; 0 ok · 1 fail · 124 timeout
run() {
  local step=$1 log="$LOGS/$1.log" t rc; shift
  t=$(left)
  if [ "$t" -le 5 ]; then TIMED_OUT=$step; echo "🔴 $step — no time left in the ${FE_CHECK_BUDGET:-540}s budget"; return 124; fi
  # 6>&- 7>&-: the heavy lock (lib/heavy.sh) and the parallel group's message fd stay in this shell, never in what the step spawns
  ( cd "$WT" && timeout -k 10 "$t" "$@" 6>&- 7>&- ) </dev/null >>"$log" 2>&1; rc=$?
  if [ $rc -eq 124 ] || [ $rc -eq 137 ]; then TIMED_OUT=$step; return 124; fi
  return $rc
}

# changed_files [dev] — the ticket's files; `dev` adds what the branch differs by from origin/dev, which also
# holds main-only commits dev's merge-base lacks: fine to CHECK (CI lints the PR against dev), never to
# rewrite (`fix`) or to pick specs from — those stay on the ticket's own diff.
changed_files() {
  { git -C "$WT" diff --name-only origin/main...HEAD 2>/dev/null
    [ "${1:-}" = dev ] && git -C "$WT" rev-parse -q --verify origin/dev >/dev/null && git -C "$WT" diff --name-only origin/dev...HEAD 2>/dev/null
    git -C "$WT" diff --name-only HEAD 2>/dev/null
    git -C "$WT" ls-files --others --exclude-standard; } \
    | grep -E '^src/.*\.(ts|html|scss)$' | sort -u | while IFS= read -r f; do [ -f "$WT/$f" ] && echo "$f"; done
}   # src/ only: CI's `ng lint` reads angular.json lintFilePatterns (src/**); a standalone page outside it
    # (maintenance/maintenance.html) is no Angular template — eslint cannot parse it, prettier reflows it whole

# lintstaged_prettier — stdin: changed paths → the ones .lintstagedrc.json runs prettier on (its globs, any
# directory: a basename glob matches anywhere, as lint-staged's matchBase). micromatch from the worktree's
# node_modules (lint-staged's own matcher); no lintstagedrc → nothing, prettier is then eslint's alone.
lintstaged_prettier() {
  [ -f "$WT/.lintstagedrc.json" ] || { cat >/dev/null; return 0; }
  node -e 'const fs=require("fs"),p=require("path"),wt=process.argv[1];
    const cfg=JSON.parse(fs.readFileSync(p.join(wt,".lintstagedrc.json"),"utf8"));
    const globs=Object.entries(cfg).filter(([,c])=>[].concat(c).some(x=>/\bprettier\b/.test(String(x)))).map(([g])=>g);
    if (!globs.length) process.exit(0);
    const mm=require(require.resolve("micromatch",{paths:[wt]}));
    for (const f of fs.readFileSync(0,"utf8").split("\n").filter(Boolean)) if (mm.isMatch(f,globs,{matchBase:true})) console.log(f)' "$WT"
}

tail_log() { grep -vE '^\s*$' "$LOGS/$1.log" | tail -n "${2:-15}" | sed 's/^/    /'; }

step_tsc() {
  local cfg ok=0 n=0 unused="" own=()
  : >"$LOGS/tsc.log"
  for cfg in tsconfig.app.json tsconfig.spec.json; do
    [ -f "$WT/$cfg" ] || continue
    n=$((n + 1)); echo "== $cfg" >>"$LOGS/tsc.log"
    # the app pass also reports unused members (TS6133/6138) — advisory, split off the verdict below
    run tsc "$BIN/tsc" -p "$cfg" --noEmit $([ "$cfg" = tsconfig.app.json ] && echo --noUnusedLocals) \
      || { ok=$?; [ $ok -eq 124 ] && break; }
  done
  [ $n -gt 0 ] || { echo "🟤 tsc — no tsconfig.app.json / tsconfig.spec.json"; return 0; }
  if [ $ok -ne 124 ]; then
    grep 'error TS' "$LOGS/tsc.log" | grep -qvE 'error TS61(33|38)' && ok=1 || ok=0
    mapfile -t own < <(changed_files | grep '\.ts$')
    [ ${#own[@]} -eq 0 ] || unused=$(grep -E 'error TS61(33|38)' "$LOGS/tsc.log" | grep -F -f <(printf '%s\n' "${own[@]}") | head -8)
    [ -z "$unused" ] || { echo "🟠 tsc — unused in changed files (advisory):"; sed 's/^/    /' <<<"$unused"; }
  fi
  case $ok in
    0)   echo "🟢 tsc — clean ($n config)";;
    124) echo "🔴 tsc — TIMEOUT"; tail_log tsc 8;;
    *)   echo "🔴 tsc — $(grep 'error TS' "$LOGS/tsc.log" | grep -cvE 'error TS61(33|38)') error(s)"
         grep 'error TS' "$LOGS/tsc.log" | grep -vE 'error TS61(33|38)' | head -15 | sed 's/^/    /';;
  esac
  return $ok
}

step_lint() { # $1 = fix|check
  local files=() pretty=() lintable=() own=() ownlint=() rc=0
  mapfile -t files < <(changed_files dev)
  # prettier --check judges exactly what the commit hook rewrites: the ticket's changed files matching
  # .lintstagedrc's prettier globs, any directory; .ts is eslint's (prettier/prettier honors a file's
  # eslint-disable), and whole-tree mode below widens eslint only (L-083)
  mapfile -t pretty < <({ git -C "$WT" diff --name-only origin/main...HEAD; git -C "$WT" diff --name-only HEAD
                          git -C "$WT" ls-files --others --exclude-standard; } 2>/dev/null | sort -u \
                        | while IFS= read -r f; do [ -f "$WT/$f" ] && echo "$f"; done | lintstaged_prettier)
  if lint_tool_moved "$WT" "$(git -C "$WT" merge-base origin/dev HEAD)"; then   # moved since the branch last reached dev: every file is re-judged (L-068, L-074)
    mapfile -t files < <(git -C "$WT" ls-files --cached --others --exclude-standard -- 'src/*.ts' 'src/*.html' | sort -u \
      | while IFS= read -r f; do [ -f "$WT/$f" ] && echo "$f"; done)
    echo "🔵 lint — eslint/prettier or their config moved since the branch last reached dev: the whole src/, ${#files[@]} file(s)"
  fi
  if [ ${#files[@]} -eq 0 ] && [ ${#pretty[@]} -eq 0 ]; then echo "🟤 lint — no changed .ts/.html/.scss files"; return 0; fi
  for f in "${files[@]}"; do [[ "$f" == *.scss ]] || lintable+=("$f"); done
  : >"$LOGS/lint.log"
  if [ "$1" = fix ]; then
    mapfile -t own < <(changed_files)
    for f in "${own[@]}"; do [[ "$f" == *.scss ]] || ownlint+=("$f"); done
    [ ${#ownlint[@]} -eq 0 ] || run lint "$BIN/eslint" --fix "${ownlint[@]}"
    [ -n "$TIMED_OUT" ] || [ ${#pretty[@]} -eq 0 ] || run lint "$BIN/prettier" --write "${pretty[@]}"
    [ -z "$TIMED_OUT" ] || { echo "🔴 lint — TIMEOUT during --fix"; return 124; }
    : >"$LOGS/lint.log"
  fi
  if [ ${#lintable[@]} -gt 0 ]; then run lint "$BIN/eslint" "${lintable[@]}" || rc=$?; fi
  if [ $rc -ne 124 ] && [ ${#pretty[@]} -gt 0 ]; then run lint "$BIN/prettier" --check "${pretty[@]}" || { local p=$?; [ $rc -eq 0 ] && rc=$p; }; fi
  # the project rules a reviewer used to catch, on the ADDED lines only (lib/rule_scan.py, L-120)
  local rules="" rrc=0
  if [ $rc -ne 124 ] && [ ${#lintable[@]} -gt 0 ]; then
    rules="$(python3 -I "$HERE/../lib/rule_scan.py" "$WT" "$(git -C "$WT" merge-base origin/main HEAD 2>/dev/null || echo origin/main)" "${lintable[@]}" 2>&1)" || rrc=$?
  fi
  if [ $rc -eq 0 ] && [ $rrc -ne 0 ]; then
    echo "🔴 lint — eslint + prettier clean, project rules refuse $(grep -c . <<<"$rules") added line(s):"
    head -15 <<<"$rules" | sed 's/^/    /'; return 1
  fi
  case $rc in
    0)   echo "🟢 lint — eslint + prettier + project rules clean on ${#files[@]} file(s)$([ "$1" = fix ] && echo ', after --fix')";;
    124) echo "🔴 lint — TIMEOUT"; tail_log lint 8;;
    *)   echo "🔴 lint — residue on ${#files[@]} file(s)"; tail_log lint 20
         [ $rrc -eq 0 ] || { echo "    project rules:"; head -15 <<<"$rules" | sed 's/^/    /'; };;
  esac
  return $rc
}

affected_specs() {
  local f s
  changed_files | grep -E '\.(ts|html)$' | while IFS= read -r f; do
    case "$f" in
      *.spec.ts) echo "$f" ;;
      *.d.ts) ;;
      *) s="${f%.*}.spec.ts"; [ -f "$WT/$s" ] && echo "$s" ;;
    esac
  done | sort -u
}

# ng_test <step> <label> [--include=…] — the ticket's ng-test lock, bounded, summarized
ng_test() {
  local step=$1 label=$2 lock rc t summary; shift 2
  lock="$(lock_path "$WARM_NAME-ng-test")"
  t=$(left)
  : >"$LOGS/$step.log"
  # flock -w keeps the wait for a parallel run inside the same deadline
  # a lock-wait timeout is silent exit 1 by default — -E 75 makes it distinguishable from a red run
  # the full suite is a heavy job: one at a time on the machine (lib/heavy.sh), niced
  local nice=()
  if [ "$step" = suite ]; then
    heavy_wait "$step" || return 124
    nice=("${HEAVY_NICE[@]}"); t=$(left)
  fi
  warm_pause
  run "$step" flock -w "$t" -E 75 "$lock" ${nice[@]+"${nice[@]}"} "$BIN/ng" test --no-watch "$@"; rc=$?
  warm_resume
  [ "$step" != suite ] || heavy_leave
  if [ $rc -eq 75 ]; then rc=124; TIMED_OUT=$step; echo "flock: no lock within ${t}s ($lock)" >>"$LOGS/$step.log"; fi
  summary="$(grep -E '^\s*(Test Files|Tests)\s' "$LOGS/$step.log" | sed -E 's/\s+/ /g; s/^ //' | sed ':a;N;$!ba;s/\n/ · /g')"
  case $rc in
    0)   echo "🟢 $step — ${summary:-passed} ($label)";;
    124) echo "🔴 $step — TIMEOUT (lock wait or run over budget)"; tail_log "$step" 10;;
    *)   echo "🔴 $step — ${summary:-failed} ($label)"
         { grep -E '^\s*FAIL |AssertionError|^\s*Error:' "$LOGS/$step.log" | head -20; } | sed 's/^/    /'
         [ -n "$summary" ] || tail_log "$step" 20;;
  esac
  return $rc
}

# ── warm runner (see the header) ───────────────────────────────────────────
WARM_PIDF="$(ws_root)/.worktrees/.serves/$WARM_NAME.warm.pid"
WARM_LOCK="$(lock_path "warm-$WARM_NAME")"   # one runner per worktree: parallel spec-authors must not race two starts
warm_alive() { warm_pid_of "$WARM_NAME"; }
warm_start() { # [--prime] → 0 alive · 1 did not start
  local i
  ( exec 9>"$WARM_LOCK"; flock -w 30 9 || exit 1
    warm_alive >/dev/null && exit 0
    rm -f "$WARM_PIDF"; mkdir -p "$(dirname "$WARM_PIDF")" "$LOGS"
    [ ! -f "$LOGS/warm.log" ] || mv -f "$LOGS/warm.log" "$LOGS/warm.prev.log"
    rm -f "$LOGS/warm-state.json"
    # setsid: its own session, so no Bash task owns it and `kill -- -<pid>` takes the whole group;
    # fd 9 closed in the child — an inherited lock fd would hold the lock for the runner's lifetime
    setsid bash "$HERE/../lib/fe-warm.sh" "$WT" "$LOGS" "$WARM_PIDF" "$@" </dev/null >/dev/null 2>&1 9>&- 6>&- &
    for i in 1 2 3 4 5 6; do sleep 0.5; warm_alive >/dev/null && exit 0; done
    exit 1 )
}
# warm_may_start — a NEW runner only under res-guard's caps; over them the caller takes the cold path (said once)
WARM_REFUSED=""
warm_may_start() {
  [ -z "$WARM_REFUSED" ] || return 1
  local out
  out="$(res_check warm "$WARM_NAME" 2>&1)" && return 0
  WARM_REFUSED="$(printf '%s\n' "$out" | tail -1)"
  echo "🟠 warm runner not started — ${WARM_REFUSED#NEEDS-DECISION (res-cap): }; this call runs cold"
  return 1
}
warm_restart() { # <pid seen before> — stop + start under the lock; skip the stop when another caller already replaced that runner
  ( exec 9>"$WARM_LOCK"; flock -w 30 9 || exit 1
    [ "$(warm_alive 2>/dev/null || echo none)" != "$1" ] || warm_stop
    exit 0 ) && warm_start
}
warm_stop() {
  local pid i
  pid="$(warm_alive)" || { rm -f "$WARM_PIDF"; return 0; }
  kill -- "-$pid" 2>/dev/null
  for i in 1 2 3 4 5 6 7 8 9 10; do kill -0 "$pid" 2>/dev/null || break; sleep 0.5; done
  kill -0 "$pid" 2>/dev/null && kill -9 -- "-$pid" 2>/dev/null
  rm -f "$WARM_PIDF" "$LOGS/warm-state.json"
  [ ! -f "$LOGS/warm.log" ] || mv -f "$LOGS/warm.log" "$LOGS/warm.prev.log"   # a dead runner's cycles must not answer anyone
}
. "$HERE/../lib/deps-store.sh"
# a lock that moved under the tree (main merged in, a pulled dependency) relinks node_modules before any step (L-101)
if ! deps_current "$WT"; then
  warm_alive >/dev/null 2>&1 && warm_stop   # the runner holds the old modules (worktree-setup.sh)
  echo "→ package-lock.json moved since node_modules was built — relinking from the deps store"
  deps_link "$WT" "$LOGS/npm-ci.log" >/dev/null || { echo "ERROR: deps relink failed — log $LOGS/npm-ci.log"; exit 2; }
fi
# A cold ng test next to a live warm runner starves both (seen 2026-10-13: a cold suite beside two runners
# turned a typing spec red on a 49 s timeout, load 9+ on 16 cores). So every cold ng test here freezes
# THIS ticket's runner (SIGSTOP on its group: inotify queues the edits, it catches up on SIGCONT) and
# resumes it after; the runner also runs under nice 10 (lib/fe-warm.sh). Idempotent, and resume is also
# the first thing a warm `test` does — a runner left frozen by a killed fe-check never blocks a reader.
# Every ticket's runner is frozen, not only this one's: the CPU is shared. Another session's reader
# resumes its own runner the moment it needs it (warm_test starts with warm_resume, and lib/fe-warm.py's
# wait loop sends its runner SIGCONT on every poll), so the freeze
# costs it at most that call's CPU share, never a wrong verdict. Only the runners frozen here are resumed.
PAUSED=()
warm_pause() {
  local f k p
  for f in "$(ws_root)"/.worktrees/.serves/*.warm.pid; do
    [ -f "$f" ] || continue
    k="${f##*/}"; k="${k%.warm.pid}"
    p="$(warm_pid_of "$k")" || continue
    [ "$(awk '{print $3}' "/proc/$p/stat" 2>/dev/null)" != T ] || continue   # frozen by someone else: theirs to resume
    kill -STOP -- "-$p" 2>/dev/null && PAUSED+=("$p")
  done
  return 0
}
warm_resume() {
  local p mine="$(warm_alive 2>/dev/null)"
  [ -z "$mine" ] || kill -CONT -- "-$mine" 2>/dev/null   # this ticket's runner, whoever froze it
  for p in ${PAUSED[@]+"${PAUSED[@]}"}; do kill -CONT -- "-$p" 2>/dev/null; done
  PAUSED=()
  return 0
}
trap warm_resume EXIT
warm_status() { python3 -I "$HERE/../lib/fe-warm.py" status "$LOGS" 2>/dev/null; }
step_warm() {
  local pid
  if pid="$(warm_alive)"; then touch "$LOGS/warm.used"; echo "🟢 warm — runner alive (pid $pid) · $(warm_status)"; return 0; fi
  warm_may_start || return 0   # not an error: test / ac run cold until a runner fits
  if warm_start --prime; then
    echo "🔵 warm — runner started (pid $(warm_alive)); first results in ~50 s, then a ~35 s priming rebuild · log $LOGS/warm.log"; return 0
  fi
  echo "🔴 warm — runner did not start (log $LOGS/warm.log)"; tail_log warm 8 2>/dev/null; return 1
}
step_cold() {
  if warm_alive >/dev/null; then warm_stop; echo "🟢 cold — warm runner stopped"; else echo "🟤 cold — no warm runner"; fi
  return 0
}

# warm_test — `test` answered by the warm runner: wait for it to catch up with the tree, judge its state
warm_test() {
  local rc t args=() summary pid_seen
  : >"$LOGS/test.log"
  if [ ${#SPECS[@]} -gt 0 ]; then args=(--only "${TEST_SPECS[@]}")
  else
    [ ${#TEST_SPECS[@]} -gt 0 ] || { echo "🟤 test — no changed .ts/.html, nothing a spec can see"; return 0; }
    args=(--expect "${TEST_SPECS[@]}")
  fi
  t=$(left); [ "$t" -gt 5 ] || { TIMED_OUT=test; echo "🔴 test — no time left in the ${FE_CHECK_BUDGET:-540}s budget"; return 124; }
  touch "$LOGS/warm.used"   # the runner's idle clock (lib/fe-warm.sh stops it after 30 min without a request)
  warm_resume
  pid_seen="$(warm_alive 2>/dev/null || echo none)"
  # the reader bounds itself by $t; timeout is the belt for a reader that cannot (its exit 124 is a timeout either way)
  timeout -k 5 $((t + 15)) python3 -I "$HERE/../lib/fe-warm.py" test "$LOGS" "$WT" "$t" --pidfile "$WARM_PIDF" "${args[@]}" >>"$LOGS/test.log" 2>&1; rc=$?
  if [ $rc -eq 5 ] || [ $rc -eq 6 ]; then   # a spec file the watcher never saw, one it bundles that is gone, or an edit that landed mid-build → restart, wait for the full run (~50 s)
    echo "    $(grep -m1 -E 'does not know|is stale' "$LOGS/test.log" | sed 's/^🟠 //') — restarting the warm runner"
    if warm_restart "$pid_seen"; then
      t=$(left)
      timeout -k 5 $((t + 15)) python3 -I "$HERE/../lib/fe-warm.py" test "$LOGS" "$WT" "$t" --pidfile "$WARM_PIDF" "${args[@]}" >>"$LOGS/test.log" 2>&1; rc=$?
    else rc=7; echo "🔴 warm runner did not restart (log $LOGS/warm.log)" >>"$LOGS/test.log"; fi
  fi
  summary="$(grep -E '^\s*(Test Files|Tests)\s' "$LOGS/test.log" | sed -E 's/\s+/ /g; s/^ //' | sed ':a;N;$!ba;s/\n/ · /g')"
  case $rc in
    0)   echo "🟢 test — ${summary:-passed} · warm runner"
         [ ${#SPECS[@]} -eq 0 ] || grep '^ PASS' "$LOGS/test.log" | sed 's/^/   /';;
    124) TIMED_OUT=test; echo "🔴 test — TIMEOUT waiting for the warm runner"; tail_log test 6;;
    3)   echo "🔴 test — the warm runner could not build the tree, or is gone; no spec ran"; tail_log test 20;;
    5|6) echo "🔴 test — spec file(s) unknown to the warm runner even after a restart (outside its include globs?)"; tail_log test 6;;
    7)   echo "🔴 test — the warm runner did not restart"; tail_log test 6;;
    *)   echo "🔴 test — ${summary:-failed} · warm runner"
         grep -E '^ FAIL|^   ×|^       ' "$LOGS/test.log" | head -24 | sed 's/^/   /';;
  esac
  return $rc
}

step_test() {
  local s inc=() rc
  if [ "${FE_CHECK_COLD:-0}" != 1 ] && { warm_alive >/dev/null || { warm_may_start && warm_start; }; }; then warm_test; return $?; fi
  if [ ${#SPECS[@]} -gt 0 ]; then   # explicit files: the caller's slice, exactly those
    for s in "${TEST_SPECS[@]}"; do inc+=("--include=$s"); done
    ng_test test "${#TEST_SPECS[@]} spec file(s)" "${inc[@]}"; return $?
  fi
  [ ${#TEST_SPECS[@]} -gt 0 ] || { echo "🟤 test — no changed .ts/.html, nothing a spec can see"; return 0; }
  # no explicit list → the full suite (see the header): same build, every spec, the affected ones first
  flaky_args; ng_test suite "full suite · affected: ${#TEST_SPECS[@]} spec file(s)" ${FLAKY_EX[@]+"${FLAKY_EX[@]}"}; rc=$?
  if [ $rc -ne 0 ] && [ $rc -ne 124 ]; then
    local hit=()
    if grep -q 'bundle generation failed' "$LOGS/suite.log" 2>/dev/null; then
      echo "    build failed — the [ERROR] lines above name the file; no spec ran"
    else
      for s in "${TEST_SPECS[@]}"; do grep -qE "^\s*(FAIL|×).* $s" "$LOGS/suite.log" 2>/dev/null && hit+=("$s"); done
      [ ${#hit[@]} -eq 0 ] && echo "    (none of the affected specs is red — the failure is elsewhere in the suite)" \
        || printf '    affected and red: %s\n' "${hit[@]}"
    fi
  fi
  TEST_RAN_AS_SUITE=1
  return $rc
}

# flaky_args — FLAKY_EX=(--exclude=<path>…) from .claude/flaky-specs.txt (header: suite), counted on stdout
flaky_args() {
  local f n=() FL; FL="$(ws_root)/.claude/flaky-specs.txt"; FLAKY_EX=()
  [ -f "$FL" ] || return 0
  while IFS= read -r f; do
    f="${f%%#*}"; f="${f#"${f%%[![:space:]]*}"}"; f="${f%"${f##*[![:space:]]}"}"
    [ -n "$f" ] || continue; FLAKY_EX+=("--exclude=$f"); n+=("$f")
  done <"$FL"
  [ ${#n[@]} -eq 0 ] || echo "🟤 flaky skipped: ${#n[@]} ($(printf '%s\n' "${n[@]}" | paste -sd' '))"
}
step_suite() { flaky_args; ng_test suite "full suite" ${FLAKY_EX[@]+"${FLAKY_EX[@]}"}; }
TEST_RAN_AS_SUITE=0

# ── ac <n>: one criterion's unit specs, recorded in work/<KEY>/ac-runs.md (see the header) ─────────
# ac_path <field> — a resolved spec path from an ac-specs line's 2nd field: a leading `?` (the file of a
# scenario no test names) is a marker, not part of the path; a plain path is returned as is
ac_path() { case "$1" in \?*) printf '%s' "${1:1}" ;; *) printf '%s' "$1" ;; esac; }
AC_LINES=()   # lib/ac-specs.ts output: `AC<n>\t<path>` · `AC<n>\t!<name>\t<why>` · `own\t<path>`
ac_resolve() { # → 0 with AC_LINES filled; 1 (REFUSED/ERROR printed) when the ticket has no spec map or node is missing
  [ -f "$WORK/scenarios.md" ] || { echo "🔴 ac — no $WORK/scenarios.md (the spec map names the criterion's specs)"; return 1; }
  command -v node >/dev/null || { echo "🔴 ac — node not on PATH"; return 1; }
  mapfile -t AC_LINES < <(NODE_NO_WARNINGS=1 node "$HERE/../lib/ac-specs.ts" "$WORK" "$WT" 2>>"$LOGS/ac.log")
  [ ${#AC_LINES[@]} -gt 0 ] && [[ "${AC_LINES[0]}" != REFUSED:* ]] || { echo "🔴 ac — ${AC_LINES[0]:-lib/ac-specs.ts printed nothing (log $LOGS/ac.log)}"; return 1; }
  return 0
}
ac_last() { grep "^$1 unit: " "$RUNS" 2>/dev/null | tail -1 | awk '{print $3, $7}'; }   # → `PASS <tree>` of the key's last line
ac_record() { # <key> <PASS|FAIL> <note> <file>… — append one line; a repeat of the last line (same verdict, same tree) is not written
  local key=$1 verdict=$2 note=$3; shift 3
  local files; files="$(IFS=,; echo "$*" | sed 's/,/, /g')"
  [ "$(ac_last "$key")" != "$verdict $TREE" ] || return 0
  [ -f "$RUNS" ] || printf '%s\n' "# ac-runs — written by fe-check.sh ac <n> / suite, never by hand (the last line per criterion wins)" >"$RUNS"
  printf '%s unit: %s %s · tree %s · %d spec file(s) · %s%s\n' "$key" "$verdict" "$(date -Iseconds)" "${TREE:--}" "$#" "$files" "${note:+ · $note}" >>"$RUNS"
}
# ac_stamp_all <PASS> <note> — a green full suite proves every criterion's resolved specs at once
ac_stamp_all() {
  local line key p keys=() k files
  [ -f "$WORK/scenarios.md" ] || return 0
  ac_resolve >/dev/null 2>&1 || return 0
  for line in "${AC_LINES[@]}"; do IFS=$'\t' read -r key p _ <<<"$line"; [[ " ${keys[*]} " == *" $key "* ]] || keys+=("$key"); done
  local held=0 gap
  for k in "${keys[@]}"; do
    files=(); gap=""
    for line in "${AC_LINES[@]}"; do IFS=$'\t' read -r key p why <<<"$line"; [ "$key" = "$k" ] || continue; case "$p" in !*) gap="${gap:-spec missing: ${p#!} — $why}" ;; \?*) files+=("${p#?}"); gap="${gap:-scenario without a test: $why}" ;; *) files+=("$p") ;; esac; done
    # a green suite proves the files, not a row whose spec is missing or a scenario no test names: not green
    if [ -n "$gap" ]; then ac_record "$k" FAIL "$gap" ${files[@]+"${files[@]}"}; held=$((held + 1)); else ac_record "$k" "$1" "$2" "${files[@]}"; fi
  done
  echo "    ac-runs.md — $(( ${#keys[@]} - held )) criterion/criteria stamped $1 by the suite$([ "$held" -eq 0 ] || echo "; $held held back: a spec missing or a scenario without a test")"
}
step_ac() { # [cached] — cached: a green suite / ac on this tree already answered it; record, run nothing
  local line key p why mine=() missing=() unspecced=() others=() other_keys=() rc=0 red=() k kfiles kred out cold=0 unnamed=0
  ac_resolve || return 1
  for line in "${AC_LINES[@]}"; do
    IFS=$'\t' read -r key p why <<<"$line"
    if [ "$key" = "AC$AC_N" ]; then
      case "$p" in
        !*) missing+=("${p#!} — $why") ;;
        \?*) unspecced+=("$why — ${p#?}"); [[ " ${mine[*]} " == *" ${p#?} "* ]] || mine+=("${p#?}") ;;
        *)  [[ " ${mine[*]} " == *" $p "* ]] || mine+=("$p") ;;
      esac
    elif [[ "$p" != !* ]]; then
      # only a `?` marker is stripped (an unspecced row's file): `${p#?}` cut the first letter of every
      # plain path — `src/…` became `rc/…`, the warm runner "did not know" it and every `ac <n>` failed
      # (ISTL-7689, all 3 implement rounds)
      p="$(ac_path "$p")"; [[ " ${others[*]} " == *" $p "* ]] || others+=("$p"); [[ " ${other_keys[*]} " == *" $key "* ]] || other_keys+=("$key")
    fi
  done
  if [ ${#mine[@]} -eq 0 ] && [ ${#missing[@]} -eq 0 ]; then echo "🟤 ac $AC_N — no unit scenario under AC$AC_N in the spec map (verify proves it)"; return 0; fi
  if [ ${#missing[@]} -gt 0 ]; then
    echo "🔴 ac $AC_N — spec missing: a unit row under AC$AC_N has no spec file in the worktree"
    printf '    %s\n' "${missing[@]}"
    ac_record "AC$AC_N" FAIL "spec missing: ${missing[0]%% — *}" "${mine[@]}"
    return 1
  fi
  if [ ${#unspecced[@]} -gt 0 ]; then
    echo "🔴 ac $AC_N — scenario without a test: ${#unspecced[@]} unit row(s) under AC$AC_N are not in specs.red.md and no describe/it names them"
    printf '    %s\n' "${unspecced[@]}"
    echo "    a scenario with no test needs its RED spec first (Implement's Red stage) — describe('Scenario: <title>') makes it findable"
    ac_record "AC$AC_N" FAIL "scenario without a test: ${unspecced[0]%% — *}" "${mine[@]}"
    return 1
  fi
  if [ "${1:-}" = cached ]; then
    ac_record "AC$AC_N" PASS "cached: green on this tree" "${mine[@]}"
    echo "🟢 ac $AC_N — cached: ${#mine[@]} spec file(s) passed on this tree (${TREE:0:9}) · AC$AC_N ✓ recorded in ac-runs.md"
    return 0
  fi
  # one judgement over this criterion's files AND every other criterion's existing ones: the warm reader only
  # reads the merged state, so a regression elsewhere costs nothing extra (cold: this criterion's files alone)
  : >"$LOGS/ac.log"
  if [ "${FE_CHECK_COLD:-0}" != 1 ] && { warm_alive >/dev/null || { warm_may_start && warm_start; }; }; then
    SPECS=("${mine[@]}" "${others[@]}"); TEST_SPECS=("${SPECS[@]}")
    out="$(warm_test)"; rc=$?
    cp -f "$LOGS/test.log" "$LOGS/ac.log" 2>/dev/null
    case $rc in 0|1) rc=0 ;; *) echo "$out" | sed "s/^\(.\) test —/\1 ac $AC_N —/"; return $rc ;; esac   # the runner itself failed: no verdict, nothing recorded
    for p in "${mine[@]}"; do grep -q "^ FAIL  $p" "$LOGS/ac.log" && red+=("$p"); done
    # a red spec of a criterion never ticked yet (or under none) is not this call's verdict: named, not counted
    local elsewhere=(); mapfile -t elsewhere < <(grep '^ FAIL  ' "$LOGS/ac.log" | awk '{print $2}' | grep -vxF -f <(printf '%s\n' "${mine[@]}") || true)
    for k in "${other_keys[@]}"; do
      [[ "$(ac_last "$k")" == PASS* ]] || continue   # only a criterion already green can regress
      kfiles=(); kred=()
      for line in "${AC_LINES[@]}"; do IFS=$'\t' read -r key p _ <<<"$line"; [ "$key" = "$k" ] && [[ "$p" != !* ]] && kfiles+=("$(ac_path "$p")"); done
      for p in "${kfiles[@]}"; do grep -q "^ FAIL  $p" "$LOGS/ac.log" && kred+=("$p"); done
      [ ${#kred[@]} -eq 0 ] || { ac_record "$k" FAIL "regressed after AC$AC_N: ${kred[*]}" "${kfiles[@]}"; echo "🔴 $k regressed — ${kred[*]}"; rc=1
        mapfile -t elsewhere < <(printf '%s\n' "${elsewhere[@]}" | grep -vxF -f <(printf '%s\n' "${kred[@]}") || true); }
    done
    [ ${#elsewhere[@]} -eq 0 ] || [ -z "${elsewhere[0]}" ] || echo "🔵 red elsewhere, not this criterion's and not a regression: ${elsewhere[*]}"
  else
    local inc=(); cold=1; for p in "${mine[@]}"; do inc+=("--include=$p"); done
    ng_test ac "AC$AC_N: ${#mine[@]} spec file(s)" "${inc[@]}" >/dev/null; rc=$?
    [ $rc -ne 124 ] || { echo "🔴 ac $AC_N — TIMEOUT"; tail_log ac 8; return 124; }
    # a compile error is no red spec: nothing ran (red-proof.sh must not count it as the RED proof)
    if [ $rc -ne 0 ] && grep -qE '✘ \[ERROR\]|bundle generation failed' "$LOGS/ac.log" 2>/dev/null; then
      echo "🔴 ac $AC_N — could not build the tree, no spec ran"; tail_log ac 12
      ac_record "AC$AC_N" FAIL "could not build — compile error, no spec ran" "${mine[@]}"
      return 1
    fi
    # no `Tests` summary = no test ran (a runner error): no verdict, nothing recorded — never a RED proof
    if [ $rc -ne 0 ] && ! grep -qE '^\s*Tests\s' "$LOGS/ac.log" 2>/dev/null; then
      echo "🔴 ac $AC_N — the test run gave no result (a runner error), nothing recorded"; tail_log ac 12; return 2
    fi
    if [ $rc -ne 0 ]; then
      # cold vitest names its project first (` FAIL  |stl| src/…`): strip it before matching the file
      for p in "${mine[@]}"; do
        sed -nE 's/^ FAIL +(\|[^|]*\| +)?//p' "$LOGS/ac.log" | awk -v f="$p" 'index($0,f)==1 && (length($0)==length(f) || substr($0,length(f)+1,1)==" "){x=1} END{exit !x}' && red+=("$p")
      done
      [ ${#red[@]} -gt 0 ] || { red=("${mine[@]}"); unnamed=1; }   # the reporter named no file: every spec of the criterion stays red
    fi
  fi
  # a red file shared by several criteria is AC<n>'s only when one of ITS scenarios went red; a red test of another
  # criterion or outside every Scenario: block → «red elsewhere», the suite judges it (L-049). A plan older than
  # 2026-10-18 (ac-specs.ts `legacy`: specs predate the Scenario: naming) keeps the per-file verdict.
  local planat; planat="$(grep -oP '^plan done: \K\S+' "$WORK/state.md" 2>/dev/null | tail -1)"
  if [ ${#red[@]} -gt 0 ] && [ "$unnamed" = 0 ] && [ -n "$planat" ] && [[ ! "$planat" < 2026-10-18 ]]; then
    local keep=() ent
    for p in "${red[@]}"; do
      ent="$(python3 -I "$HERE/../lib/red-scenarios.py" extract "$LOGS/ac.log" "$p" 2>/dev/null)"
      [ -n "$(python3 -I "$HERE/../lib/red-scenarios.py" owns "$WORK/scenarios.md" "$AC_N" "$ent" 2>/dev/null)" ] && keep+=("$p")
    done
    [ ${#keep[@]} -eq ${#red[@]} ] || echo "🔵 red elsewhere in a shared spec, not AC$AC_N's scenarios: $(printf '%s\n' "${red[@]}" | grep -vxF -f <(printf '%s\n' "${keep[@]}") | tr '\n' ' ')"
    red=("${keep[@]}")
    [ ${#red[@]} -gt 0 ] || [ "$cold" = 0 ] || rc=0   # cold: ng test's exit was that neighbour's red, not this criterion's
  fi
  if [ ${#red[@]} -gt 0 ]; then
    echo "🔴 ac $AC_N — ${#red[@]}/${#mine[@]} spec file(s) red: ${red[*]}"
    # this criterion's failures only: the block of each red file, up to the next file's block
    for p in "${red[@]}"; do sed -E 's/^ FAIL +\|[^|]*\| +/ FAIL  /' "$LOGS/ac.log" | awk -v f=" FAIL  $p" 'index($0,f)==1{on=1; print; next} /^ (FAIL|PASS)  /{on=0} on' | head -16 | sed 's/^/   /'; done
    # which SCENARIOS went red (cold: ` FAIL  <file> > Scenario: <t> > <it>`; warm: `   × Scenario: <t> <it>`):
    # red-proof.sh holds each criterion to its own scenarios, not to a red neighbour in the same file
    local scen; scen="$(python3 -I "$HERE/../lib/red-scenarios.py" extract "$LOGS/ac.log" "${mine[@]}" 2>/dev/null)"
    # and which TESTS: red-proof.sh --regression holds a fix round's added tests to being red on the old code
    local tests; tests="$(python3 -I "$HERE/../lib/red-scenarios.py" extract-tests "$LOGS/ac.log" "${mine[@]}" 2>/dev/null)"
    ac_record "AC$AC_N" FAIL "${#red[@]} red: ${red[*]}${scen:+ · scenarios: $scen}${tests:+ · tests: $tests}" "${mine[@]}"
    return 1
  fi
  ac_record "AC$AC_N" PASS "" "${mine[@]}"
  echo "🟢 ac $AC_N — ${#mine[@]}/${#mine[@]} spec file(s) green · AC$AC_N ✓ recorded in ac-runs.md"
  printf '    %s\n' "${mine[@]}"
  return $rc   # 0, or 1 when a green criterion regressed
}

# ── build (the gate's last step, see the header) ──────────────────────────────────────────────────
# the configuration dev-CI builds (`npm run build:dev` → `ng build --configuration=dev`), read from the
# worktree's angular.json at runtime — the OS never hardcodes the FE repo (CLAUDE.md § Constraint)
build_config() {
  python3 -I - "$WT/angular.json" <<'PYB' 2>/dev/null
import json, sys
a = json.load(open(sys.argv[1]))
for name, proj in a.get('projects', {}).items():
    b = proj.get('architect', {}).get('build')
    if not b: continue
    confs = b.get('configurations', {})
    pick = next((c for c in ('dev', 'development') if c in confs), b.get('defaultConfiguration', ''))
    print(name, pick); break
PYB
}
step_build() {
  local proj conf t
  read -r proj conf < <(build_config) || true
  [ -n "${proj:-}" ] || { echo "🔴 build — no build target in angular.json"; return 1; }
  heavy_wait build || return 124
  : >"$LOGS/build.log"
  run build "${HEAVY_NICE[@]}" "$BIN/ng" build "$proj" ${conf:+--configuration="$conf"} --progress=false; local rc=$?
  heavy_leave
  case $rc in
    0)   echo "🟢 build — ng build $proj${conf:+ --configuration=$conf} ($(grep -m1 -oE 'Application bundle generation complete\. \[[0-9.]+ seconds\]' "$LOGS/build.log" | grep -oE '[0-9.]+ seconds' || echo done))"
         grep -E '^\s*▲ \[WARNING\].*(budget|exceeded)' "$LOGS/build.log" | head -3 | sed 's/^/    /' ;;
    124) echo "🔴 build — TIMEOUT"; tail_log build 8 ;;
    *)   echo "🔴 build — failed${conf:+ (--configuration=$conf)}"
         { grep -E '✘ \[ERROR\]|^Error:|error TS|NG[0-9]{4}' "$LOGS/build.log" | head -15; } | sed 's/^/    /'
         grep -qE '✘ \[ERROR\]|^Error:|error TS|NG[0-9]{4}' "$LOGS/build.log" || tail_log build 15 ;;
  esac
  return $rc
}

# ── result cache (see the header) ──────────────────────────────────────────
CACHE="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/fe-check/$KEY${TREE_NAME:+/epoch-$TREE_NAME}"
TREE=""
cache_key() { # <step> → the key of that step on the current tree (lint/fix: + the base refs their file list comes from)
  local extra="" bases=""
  [ "$1" = test ] && extra="${TEST_SPECS[*]}"
  case "$1" in lint|fix) bases="$BASES" ;; esac
  printf '%s\n' "$TREE" "$bases" "$1" "$extra" | sha1sum | cut -c1-40
}
cache_hit() { # <step> → 0 when that step (or one that implies it) passed on this tree; no step → never
  [ $# -gt 0 ] && [ "${FE_CHECK_NO_CACHE:-0}" != 1 ] && [ -n "$TREE" ] || return 1
  local s
  for s in "$@"; do [ -f "$CACHE/$(cache_key "$s")" ] && return 0; done
  return 1
}
cache_put() { [ -n "$TREE" ] || return 0; mkdir -p "$CACHE"; local s; for s in "$@"; do echo "$TREE" >"$CACHE/$(cache_key "$s")"; done; }

TEST_SPECS=("${SPECS[@]}")
[ ${#TEST_SPECS[@]} -gt 0 ] || [[ " ${STEPS[*]} " != *" test "* ]] || mapfile -t TEST_SPECS < <(affected_specs)
[ ${#TEST_SPECS[@]} -eq 0 ] || mapfile -t TEST_SPECS < <(printf '%s\n' "${TEST_SPECS[@]}" | sort -u)
BASES="$(git -C "$WT" rev-parse -q --verify origin/main 2>/dev/null) $(git -C "$WT" rev-parse -q --verify origin/dev 2>/dev/null)"
TREE="$(tree_id "$WT" 2>/dev/null)" || TREE=""
TREE0=$TREE

# gate only: the round /dev-push compares with the tree it ships (header: `gate`); no work dir → nothing
check_record() { # <verdict>
  [ "$GATE" = 1 ] && [ -d "$WORK" ] || return 0
  # every step answered from the cache, on the tree the last PASS round already names: nothing new to record
  if [ "$1" = PASS ] && [ ${#CHECK_LOG[@]} -gt 0 ] && ! printf '%s\n' "${CHECK_LOG[@]}" | grep -qv ': PASS (cached)$' \
     && grep '^## round ' "$WORK/check.md" 2>/dev/null | tail -1 | grep -qE " · tree ${TREE:-none} · PASS$"; then
    echo "🔵 check.md — every step cached on round $(grep -c '^## round ' "$WORK/check.md")'s tree, no new round"; return 0
  fi
  local n; n=$(grep -c '^## round ' "$WORK/check.md" 2>/dev/null); n=$(( ${n:-0} + 1 ))
  { [ -s "$WORK/check.md" ] || printf '# %s · check rounds (fe-check.sh gate — the only writer)\n' "$KEY"
    printf '\n## round %d · %s · tree %s · %s\n' "$n" "$(date -Iseconds)" "${TREE:--}" "$1"
    printf '%s\n' "${CHECK_LOG[@]}"
    [ -z "$FIX_FILES" ] || printf -- '- fix rewrote: %s\n' "$FIX_FILES"
  } >>"$WORK/check.md"
}

echo "fe-check $KEY · $([ "$GATE" = 1 ] && echo "gate: ")${STEPS[*]} · budget ${FE_CHECK_BUDGET:-540}s · tree ${TREE:0:9} · logs $LOGS"
# after-red (L-043): after a suite FAIL in this implement round the Check agent may fix a type, a lint rule or a
# build error, never behavior — a non-test file changed since that tree turns the gate red, so the flow stops.
# Off under epochs (os-rebuild 4.5): EPOCHS=1, or this implement round's epochs.md (lib/epoch.sh) — each patch was
# already checked alone on the base (epoch.sh verify), which is the guard's role there.
if [ "$GATE" = 1 ] && [ -s "$WORK/check.md" ] && [ -n "$TREE" ] && ! epochs_on; then
  since=$(grep '^implement started:' "$WORK/state.md" 2>/dev/null | tail -1 | awk '{print $3}')
  # a later PASS round (a flaky suite re-run green) clears the red: only the last suite verdict counts
  red=$(grep -E '^## round .* · (FAIL \([^)]*suite[^)]*\)|PASS)$' "$WORK/check.md" | tail -1 | grep -E ' · FAIL ')
  rts=$(awk '{print $5}' <<<"$red"); rt=$(awk '{print $8}' <<<"$red")
  if [ -n "$red" ] && [ -n "$since" ] && [[ "$rts" > "$since" ]] && [ "$rt" != "$TREE" ]; then
    moved=$(git -C "$WT" diff-tree -r --name-only "$rt" "$TREE" 2>/dev/null | grep -vE '\.spec\.ts$|\.mock\.ts$|\.fixture\.ts$|/testing/' | paste -sd' ')
    [ -z "$moved" ] || { FAILED+=(after-red); CHECK_LOG+=("- after-red: $moved — changed after a red suite; a red spec is a stillRed finding")
                         echo "🔴 after-red — $moved changed after the suite went red (agents/implementer.md Role 2)"; }
  fi
fi
implied_of() { # <step> → the steps whose cached PASS answers it
  case "$1" in
    tsc)   echo tsc ;;
    lint|fix) echo lint fix ;;
    test)  echo test suite ;;
    suite) echo suite ;;
    build) echo build ;;
    ac)    echo "ac$AC_N" suite ;;
  esac
}
exec_step() { # <step> → the step's rc
  case "$1" in
    tsc)   step_tsc ;;
    lint)  step_lint check ;;
    fix)   step_lint fix ;;
    test)  step_test ;;
    suite) step_suite ;;
    ac)    step_ac ;;
    build) step_build ;;
    warm)  step_warm ;;
    cold)  step_cold ;;
  esac
}
# tsc ∥ lint ∥ suite (header: gate): with suite asked for, the cheap checks run beside it, not before it.
# Each runs in its own subshell (output → $LOGS/<step>.out, rc → .rc); the loop below reports them in order.
PAR=()
if [[ " ${STEPS[*]} " == *" suite "* ]]; then
  for s in tsc lint; do [[ " ${STEPS[*]} " != *" $s "* ]] || PAR+=("$s"); done
  [ ${#PAR[@]} -eq 0 ] || PAR+=(suite)
fi
PAR_DONE=0 PAR_RAN=" "
rm -f "$LOGS/.heavy-waited" "$LOGS/.lock-blocked"
par_launch() {
  local s pids=() w
  PAR_DONE=1
  [ -z "$TIMED_OUT" ] || return 0
  exec 7>&1   # WAITING lines reach the caller live, not the step's .out
  for s in "${PAR[@]}"; do
    if [ "$s" = suite ] && [ "$GATE" = 1 ] && [ ${#FAILED[@]} -gt 0 ]; then continue; fi
    # shellcheck disable=SC2046
    ! cache_hit $(implied_of "$s") || continue
    rm -f "$LOGS/$s.out" "$LOGS/$s.rc"
    ( HEAVY_MSG_FD=7; exec_step "$s" >"$LOGS/$s.out" 2>&1; echo $? >"$LOGS/$s.rc" ) &
    pids+=($!); PAR_RAN+="$s "
  done
  [ ${#pids[@]} -eq 0 ] || wait "${pids[@]}"
  exec 7>&-
  # the suite's lock wait happened in its subshell: move this shell's deadline too (build comes after)
  if [ -s "$LOGS/.heavy-waited" ]; then w=$(awk '{s+=$1} END{print s+0}' "$LOGS/.heavy-waited"); DEADLINE=$(( DEADLINE + w )); : >"$LOGS/.heavy-waited"; fi
}
for step in "${STEPS[@]}"; do
  rc=""
  if [[ " ${PAR[*]} " == *" $step "* ]]; then
    [ "$PAR_DONE" = 1 ] || par_launch
    if [[ "$PAR_RAN" == *" $step "* ]]; then   # it ran in the parallel group: report it, whatever came before
      cat "$LOGS/$step.out" 2>/dev/null; rc=$(cat "$LOGS/$step.rc" 2>/dev/null || echo 1)
      [ "$rc" != 124 ] || TIMED_OUT=${TIMED_OUT:-$step}
    fi
  fi
  if [ -z "$rc" ]; then
    [ -z "$TIMED_OUT" ] || { echo "🟤 $step — skipped after the $TIMED_OUT timeout"; CHECK_LOG+=("- $step: skipped after the $TIMED_OUT timeout"); continue; }
    # the gate does not pay a heavy step on a tree that already failed a cheap one
    if [ "$GATE" = 1 ] && [ ${#FAILED[@]} -gt 0 ] && { [ "$step" = suite ] || [ "$step" = build ]; }; then
      echo "🟤 $step — skipped: fix ${FAILED[*]} first (the gate re-runs it then)"; CHECK_LOG+=("- $step: skipped after ${FAILED[*]}"); continue
    fi
    read -ra implied <<<"$(implied_of "$step")"
    if cache_hit ${implied[@]+"${implied[@]}"}; then
      if [ "$step" = ac ]; then step_ac cached || FAILED+=(ac); else echo "🟢 $step — cached: passed on this tree (${TREE:0:9})"; fi   # the verdict is known; the ledger must still say so
      if [ "$step" = suite ] || { [ "$step" = test ] && cache_hit suite; }; then ac_stamp_all PASS "cached: full suite green on this tree"; fi
      CHECK_LOG+=("- $step: PASS (cached)")
      continue
    fi
    exec_step "$step"
    rc=$?
  fi
  # --fix may have rewritten files: what follows runs on (and is cached under) the new tree
  [ "$step" != fix ] || TREE="$(tree_id "$WT" 2>/dev/null)" || TREE=""
  if [ "$step" = fix ] && [ -n "$TREE0" ] && [ -n "$TREE" ] && [ "$TREE" != "$TREE0" ]; then
    FIX_FILES=$(git -C "$WT" diff-tree -r --name-only "$TREE0" "$TREE" 2>/dev/null | paste -sd' ')
  fi
  case $rc in 0) CHECK_LOG+=("- $step: PASS") ;; 124) CHECK_LOG+=("- $step: TIMEOUT") ;; *) CHECK_LOG+=("- $step: FAIL — $LOGS/$step.log") ;; esac
  if [ "$rc" -eq 0 ]; then
    case "$step" in
      lint|fix) cache_put lint fix ;;
      test) if [ "$TEST_RAN_AS_SUITE" = 1 ]; then cache_put suite; ac_stamp_all PASS "full suite green"; else cache_put test; fi ;;   # a suite answers every later `test`
      suite) cache_put suite; ac_stamp_all PASS "full suite green" ;;
      ac)    cache_put "ac$AC_N" ;;
      warm|cold) ;;
      *) cache_put "$step" ;;
    esac
  elif [ "$rc" -ne 124 ]; then FAILED+=("$step"); fi
done

if [ -s "$LOGS/.lock-blocked" ]; then
  echo "    the heavy lock stayed taken for ${ISTL_HEAVY_WAIT:-1200}s — what holds the machine (stop one, or wait):"
  bash "$HERE/../env/res-guard.sh" status 2>&1 | sed 's/^/    /'
  echo "NEEDS-DECISION (lock: $(head -1 "$LOGS/.lock-blocked")) — stop the holder or one of the above, then call it again (passed steps are cached)"; exit 3
fi
if [ -n "$TIMED_OUT" ]; then
  [ "$GATE" = 1 ] && echo "    gate: call it again in the foreground — every step that passed is cached, the next call starts at $TIMED_OUT"
  check_record "TIMEOUT ($TIMED_OUT)"
  echo "RESULT: TIMEOUT ($TIMED_OUT) after $SECONDS s — report it, do not poll or re-run it in the background"; exit 124
fi
# The tree at the end vs the tree the steps ran on: a file that moved under the run (ISTL-7787: a spec reverted
# to HEAD mid-gate, cause never found) makes the verdict stale and, named here, attributable next time.
TREE_END="$(tree_id "$WT" 2>/dev/null)" || TREE_END=""
if [ -n "$TREE" ] && [ -n "$TREE_END" ] && [ "$TREE_END" != "$TREE" ]; then
  MOVED=$(git -C "$WT" diff-tree -r --name-only "$TREE" "$TREE_END" 2>/dev/null | paste -sd' ')
  echo "🟠 the tree moved under the run (${TREE:0:8} → ${TREE_END:0:8}): ${MOVED:-?} — the verdict is the start tree's; call it again"
  CHECK_LOG+=("- tree moved under the run: ${MOVED:-?}")
fi
if [ ${#FAILED[@]} -gt 0 ]; then check_record "FAIL (${FAILED[*]})"; echo "RESULT: FAIL (${FAILED[*]}) in $SECONDS s"; exit 1; fi
check_record PASS
echo "RESULT: PASS in $SECONDS s"
