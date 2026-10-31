#!/usr/bin/env bash
# perf.sh — before/after measurements for ONE ticket, same method every time, so two tickets' numbers compare.
#
# One method for every ticket, so no ticket hand-builds its own incomparable harness under work/<KEY>/.
# Used only when the plan says `measure: needed` (rules/flow-measurement.md decides that; the human approves it
# at the Plan gate). `before` runs at the start of /dev-implement on the untouched tree, `after` + `compare`
# at /dev-review. Read-only against the app and the DB: it navigates and reads, it never clicks or writes.
#
# Usage:
#   perf.sh <KEY> before|after [--only bundle,vitals,net] [--runs N]
#   perf.sh <KEY> compare                       # before vs after → work/<KEY>/perf/compare.md (stdout too), KEEP/NEUTRAL/WORSE per number
#   perf.sh <KEY> status                        # what exists, and whether the tree still matches `before`
#   PERF_WT=<dir> perf.sh <KEY> before --only bundle   # measure another checkout (a `before` re-taken on an
#                                               # earlier commit once the ticket tree has moved)
#   PERF_TRACK=<re> …                           # bundle: per lazy chunk, the bytes of stats.json inputs matching <re>
#
# What it measures (each module is optional via --only):
#   bundle  production build → initial / lazy JS+CSS, raw and gzip, + the 10 largest initial files
#   vitals  each route, mobile (Pixel 7, CPU ×4), N runs → median LCP · TBT · long tasks · 3rd-party JS KB
#   net     each route, desktop, 12 s → every 3rd-party request (host · KB · start s) + console errors
# Routes: work/<KEY>/perf/routes.json — [{"role":"guest","path":"/"},{"role":"wholesaler","path":"/leads"}]
#   (the default when absent). A role other than guest needs .claude/browser/.state/localhost-<port>/<role>.json;
#   a state saved on another port is ported here (the JWT is not origin-bound), never re-logged in.
# Output: work/<KEY>/perf/<label>/{bundle,vitals,net}.json + <label>.md — small summaries only, no raw
#   stats.json (regenerable), no build log. ▲ vitals/net run against the DEV serve (`ng serve`): absolute
#   numbers are not production's, the before→after DELTA on the same setup is what the comparison proves.
#
# Last line: `READY: <path>` · `FAILED: <why>`. Exit 0 / 1 / 2 usage / 3 environment not ready.
set -uo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="${SDIR%%/.claude/*}"
E2E="$ROOT/.claude/browser"
. "$SDIR/../lib/ws.sh"

usage() { sed -n '9,12p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
(($# >= 2)) || usage
KEY="$1"; LABEL="$2"; shift 2
ONLY="bundle,vitals,net"; RUNS=3
while (($#)); do case "$1" in
  --only) ONLY="${2:-}"; shift 2 || usage;; --runs) RUNS="${2:-}"; shift 2 || usage;;
  *) echo "FAILED: unknown arg $1"; exit 2;; esac; done
[[ -n "$KEY" && "$LABEL" =~ ^(before|after|compare|status)$ ]] || usage
[[ "$RUNS" =~ ^[1-9][0-9]*$ ]] || { echo "FAILED: --runs wants a whole number ≥1, got '$RUNS'"; exit 2; }
KEY="${KEY^^}"
WORK="$ROOT/.claude/work/$KEY"; WT="${PERF_WT:-$ROOT/.worktrees/$KEY}"; OUT="$WORK/perf"
[[ -d "$WORK" ]] || { echo "FAILED: no $WORK — /dev-research $KEY first"; exit 3; }
mkdir -p "$OUT"

if [[ "$LABEL" == compare ]]; then
  [[ -d "$OUT/before" && -d "$OUT/after" ]] || { echo "FAILED: need both $OUT/before and $OUT/after"; exit 3; }
  new=$(node "$SDIR/compare.mjs" "$OUT") || { echo "FAILED: compare.mjs"; exit 1; }
  # compare owns only the `## ` sections it prints; any other one (a criterion's hand summary) is carried over (L-086)
  kept=""; [[ -f "$OUT/compare.md" ]] && kept=$(awk -v own="$(grep '^## ' <<<"$new" | sed 's/ · .*//')" '
    BEGIN { n = split(own, o, "\n"); for (i = 1; i <= n; i++) mine[o[i]] = 1 }
    /^# / { keep = 0; next } /^## / { h = $0; sub(/ · .*/, "", h); keep = !(h in mine) } keep' "$OUT/compare.md")
  { printf '%s\n' "$new"; [[ -n "$kept" ]] && printf '\n%s\n' "$kept"; } > "$OUT/compare.md"
  cat "$OUT/compare.md"; echo "READY: $OUT/compare.md"; exit 0
fi
if [[ "$LABEL" == status ]]; then
  for l in before after; do
    [[ -f "$OUT/$l/meta.json" ]] && echo "$l: $(python3 -c 'import json,sys;m=json.load(open(sys.argv[1]));print(m["at"],"·",m["head"][:9],"·",m["modules"])' "$OUT/$l/meta.json")" || echo "$l: —"
  done
  [[ -f "$OUT/compare.md" ]] && echo "compare: $OUT/compare.md" || echo "compare: —"
  exit 0
fi

[[ -d "$WT/node_modules" ]] || { echo "FAILED: no worktree with node_modules at $WT — /dev-research $KEY (its worktree step)"; exit 3; }
PORT="$(port_of "$KEY")"
BASE="http://localhost:${PORT:-0}"
BROWSER=0; [[ "$ONLY" == *vitals* || "$ONLY" == *net* ]] && BROWSER=1
if ((BROWSER)); then
  [[ -n "$PORT" ]] && port_listening "$PORT" || { echo "FAILED: serve for $KEY is not listening (:${PORT:-?}) — /dev-serve $KEY"; exit 3; }
fi

ROUTES="$OUT/routes.json"
[[ -f "$ROUTES" ]] || printf '[{"role":"guest","path":"/"},{"role":"wholesaler","path":"/leads"}]\n' > "$ROUTES"

# login states for the roles the routes need — port one from another origin, never log in here
((BROWSER)) && for role in $(python3 -c 'import json,sys;print(" ".join(sorted({r["role"] for r in json.load(open(sys.argv[1])) if r["role"]!="guest"})))' "$ROUTES"); do
  dst="$E2E/.state/localhost-$PORT/$role.json"
  [[ -f "$dst" ]] && continue
  src="$(ls -t "$E2E"/.state/localhost-*/"$role".json 2>/dev/null | head -1)"
  [[ -n "$src" ]] || { echo "FAILED: no saved '$role' login on any port — log in once as '$role' on :$PORT and save it: playwright-cli -s=<KEY> state-save $dst"; exit 3; }
  mkdir -p "${dst%/*}"
  python3 - "$src" "$dst" "$BASE" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))
for o in s.get("origins", []): o["origin"] = sys.argv[3]
json.dump(s, open(sys.argv[2], "w"))
PY
  echo "→ ported '$role' login $(basename "$(dirname "$src")") → localhost-$PORT"
done

# one measurement at a time machine-wide: two concurrent builds/browsers skew each other's numbers.
# The wait is bounded and names the holder (2026-10-08): an unbounded `flock` looked like a hang.
PERF_LOCK="$(lock_path perf)"; PERF_LOCK_WAIT="${PERF_LOCK_WAIT:-900}"
exec 9>"$PERF_LOCK"
if ! flock -n 9; then
  echo "WAITING: $(cat "$PERF_LOCK.holder" 2>/dev/null || echo 'another perf run') holds the perf lock - waiting up to ${PERF_LOCK_WAIT}s"
  flock -w "$PERF_LOCK_WAIT" 9 || { echo "FAILED: perf lock still busy after ${PERF_LOCK_WAIT}s ($(cat "$PERF_LOCK.holder" 2>/dev/null || echo '?')) - re-run later (PERF_LOCK_WAIT= raises the wait)"; exit 3; }
fi
printf '%s %s · pid %s · since %s\n' "$KEY" "$LABEL" "$$" "$(date +%H:%M:%S)" >"$PERF_LOCK.holder"

D="$OUT/$LABEL"; mkdir -p "$D"
for m in ${ONLY//,/ }; do rm -f "$D/$m.json"; done   # a re-run replaces only the modules it measures
HEAD="$(git -C "$WT" rev-parse HEAD)"
DIRTY="$(git -C "$WT" status --porcelain -- src | grep -v '\.spec\.ts$' | wc -l)"
echo "→ $KEY $LABEL · $(git -C "$WT" rev-parse --short HEAD) · $DIRTY uncommitted src file(s) · $BASE"
rc=0

if [[ "$ONLY" == *bundle* ]]; then
  echo "→ bundle: production build (2–4 min)…"
  B="$(mktemp -d)"   # the build cleans its output path, so the log lives beside it, not in it
  if (cd "$WT" && NODE_OPTIONS=--max-old-space-size=6144 npx ng build --configuration=production --stats-json --output-path="$B/dist" >"$B/build.log" 2>&1); then
    PERF_TRACK="${PERF_TRACK:-}" node "$SDIR/bundle.mjs" "$B/dist" "$B/build.log" > "$B/bundle.json" && mv "$B/bundle.json" "$D/" && echo "  ✓ bundle" || rc=1
  else
    echo "  ✗ build failed — tail:"; tail -n 15 "$B/build.log" | sed 's/^/    /'; rc=1
  fi
  rm -rf "$B"
fi
if [[ "$ONLY" == *vitals* ]]; then
  echo "→ vitals: mobile ×$RUNS per route…"
  node "$SDIR/vitals.mjs" "$BASE" "$ROUTES" "$E2E/.state/localhost-$PORT" "$RUNS" > "$D/.vitals.tmp" && mv "$D/.vitals.tmp" "$D/vitals.json" && echo "  ✓ vitals" || { rm -f "$D/.vitals.tmp"; rc=1; }
fi
if [[ "$ONLY" == *net* ]]; then
  echo "→ net: 3rd-party requests per route…"
  node "$SDIR/net.mjs" "$BASE" "$ROUTES" "$E2E/.state/localhost-$PORT" > "$D/.net.tmp" && mv "$D/.net.tmp" "$D/net.json" && echo "  ✓ net" || { rm -f "$D/.net.tmp"; rc=1; }
fi
# a role route that landed on /auth/* measured the login page — the numbers are real but of the wrong page
for m in vitals net; do
  [[ -f "$D/$m.json" ]] || continue
  lost="$(jq -r '[.[] | select(.loginLost) | "\(.role) \(.path) → \(.finalPath)"] | join("; ")' "$D/$m.json")"
  [[ -z "$lost" ]] || { echo "  ✗ $m: login rejected — $lost (the saved state is dead: log in with playwright-cli, state-save, re-run)"; rc=1; }
done
printf '{"key":"%s","label":"%s","at":"%s","head":"%s","dirty_src":%s,"base":"%s","modules":"%s","runs":%s}\n' \
  "$KEY" "$LABEL" "$(date -Is)" "$HEAD" "$DIRTY" "$BASE" "$(cd "$D" && ls bundle.json vitals.json net.json 2>/dev/null | sed "s/.json//" | paste -sd, -)" "$RUNS" > "$D/meta.json"
node "$SDIR/compare.mjs" "$OUT" --summary "$LABEL" > "$OUT/$LABEL.md"
(( rc == 0 )) && echo "READY: $OUT/$LABEL.md" || echo "FAILED: a module failed — partial results in $D"
exit $rc
