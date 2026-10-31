#!/usr/bin/env bash
# perf/baseline.sh — the bundle size of origin/main, kept between tickets, so a ticket that quietly grows the
# initial bundle is seen at Review even when its plan never said `measure: needed`.
#
# WHY: a series of tickets shrank the bundle (ISTL-7707 / 7708 / 7711); with nothing remembering the size,
# the next ticket can give it back without anyone noticing. Advice only: a 🟠 row, never a stop.
#
# The build is the Check stage's own: the configuration fe-check.sh builds (dev-CI's — `dev`, else
# `development`, read from angular.json), so `check` reuses the build fe-check.sh already made for the
# round and costs no build of its own. Sizes come from perf/bundle.mjs (the same parser perf.sh uses).
#
# Usage:
#   baseline.sh update [--force]   build origin/main in a temporary detached worktree (.worktrees/.perf-baseline,
#                                  node_modules cloned from the deps store, the build under the heavy lock),
#                                  write .claude/perf-baseline.json; the same origin/main + config already
#                                  measured → SKIP (no build). /dev-close runs it after the merge.
#   baseline.sh check <KEY>        the ticket's last fe-check build (check.md's last round PASS on the tree as
#                                  it is now, its build.log + dist) vs the baseline
#   baseline.sh check --dist <dir> --log <build.log>   any build vs the baseline (the selftest, a hand check)
# Tolerance: growth > min(1 % of the baseline, 2 KB) on initial raw or initial gzip → 🟠; anything less, a
# shrink or no change → 🟢 one line. BASELINE_TOLERANCE_PCT / BASELINE_TOLERANCE_KB override.
# Last line: READY: … · SKIP: <why> · ERROR: <why>. Exit 0 / 0 / 1.
set -uo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/../lib/ws.sh"
ROOT="$(ws_root)" || { echo "ERROR: no workspace root"; exit 1; }
BASE_JSON="${PERF_BASELINE:-$ROOT/.claude/perf-baseline.json}"
TOL_PCT="${BASELINE_TOLERANCE_PCT:-1}"; TOL_KB="${BASELINE_TOLERANCE_KB:-2}"

build_config() {   # <tree> → "<project> <configuration> <outputPath>" — fe-check.sh's pick, plus where it lands
  python3 -I - "$1/angular.json" <<'PY' 2>/dev/null
import json, sys
a = json.load(open(sys.argv[1]))
for name, proj in a.get('projects', {}).items():
    b = proj.get('architect', {}).get('build')
    if not b: continue
    confs = b.get('configurations', {})
    pick = next((c for c in ('dev', 'development') if c in confs), b.get('defaultConfiguration', ''))
    out = (confs.get(pick, {}).get('outputPath') or b.get('options', {}).get('outputPath') or f'dist/{name}')
    out = out.get('base', f'dist/{name}') if isinstance(out, dict) else out
    print(name, pick, out); break
PY
}

measure() {        # <dist> <build.log> → the bundle.json text on stdout
  node "$SDIR/bundle.mjs" "$1" "$2"
}

cmd="${1:-}"; shift || true
case "$cmd" in
  update)
    FORCE=0; [ "${1:-}" = "--force" ] && FORCE=1
    REPO="$(fe_repo 2>&1)" || { echo "ERROR: $REPO"; exit 1; }
    SHA="$(git -C "$REPO" rev-parse --verify -q origin/main)" || { echo "ERROR: no origin/main in $REPO"; exit 1; }
    TMP="$ROOT/.worktrees/.perf-baseline"
    if [ "$FORCE" = 0 ] && [ -f "$BASE_JSON" ] && [ "$(python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1])).get("sha",""))' "$BASE_JSON" 2>/dev/null)" = "$SHA" ]; then
      echo "SKIP: baseline already measured on origin/main ${SHA:0:9} ($BASE_JSON)"; exit 0
    fi
    exec 8>"$(lock_path perf-baseline)"   # two /dev-close runs at once would share the temp worktree
    flock -w 900 8 || { echo "ERROR: another baseline update holds the lock"; exit 1; }
    [ -e "$TMP" ] && { git -C "$REPO" worktree remove --force "$TMP" >/dev/null 2>&1 || rm -rf "$TMP"; git -C "$REPO" worktree prune; }
    git -C "$REPO" worktree add --detach "$TMP" "$SHA" >/dev/null 2>&1 || { echo "ERROR: cannot add a worktree at $TMP"; exit 1; }
    LOG="$(mktemp -d)"
    cleanup() { git -C "$REPO" worktree remove --force "$TMP" >/dev/null 2>&1 || rm -rf "$TMP"; git -C "$REPO" worktree prune >/dev/null 2>&1; rm -rf "$LOG"; }
    trap cleanup EXIT
    . "$SDIR/../lib/deps-store.sh"
    deps_link "$TMP" "$LOG/deps.log" || { echo "ERROR: node_modules for origin/main (log $LOG/deps.log)"; exit 1; }
    read -r PROJ CONF OUTP < <(build_config "$TMP") || true
    [ -n "${PROJ:-}" ] || { echo "ERROR: no build target in angular.json"; exit 1; }
    echo "→ ng build $PROJ --configuration=$CONF on origin/main ${SHA:0:9} (2–4 min, heavy lock)…"
    if ! bash "$SDIR/../env/res-guard.sh" heavy "perf-baseline build" -- bash -c 'cd "$1" && NODE_OPTIONS=--max-old-space-size=6144 npx ng build "$2" --configuration="$3" --progress=false >"$4" 2>&1' \
         _ "$TMP" "$PROJ" "$CONF" "$LOG/build.log"; then
      echo "ERROR: the build failed — tail:"; tail -n 12 "$LOG/build.log" | sed 's/^/    /'; exit 1
    fi
    b="$(measure "$TMP/$OUTP" "$LOG/build.log")" || { echo "ERROR: bundle.mjs failed"; exit 1; }
    tmpj="$(mktemp "$BASE_JSON.XXXXXX")"
    BUNDLE_JSON="$b" python3 -I - "$tmpj" "$SHA" "$CONF" <<'PY' || { rm -f "$tmpj"; echo "ERROR: cannot write $BASE_JSON"; exit 1; }
import json, os, sys, time
b = json.loads(os.environ['BUNDLE_JSON'])
main = next((f for f in b.get('topInitial', []) if f['file'].startswith('main')), {})
json.dump({'sha': sys.argv[2], 'config': sys.argv[3], 'at': time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()),
           'initialRawKB': b['initialRawKB'], 'initialGzipKB': b['initialGzipKB'],
           'mainRawKB': main.get('rawKB'), 'mainGzipKB': main.get('gzipKB'),
           'lazyRawKB': b['lazyRawKB'], 'cssRawKB': b['cssRawKB']}, open(sys.argv[1], 'w'), indent=1)
PY
    mv -f "$tmpj" "$BASE_JSON"
    cat "$BASE_JSON"; echo
    echo "READY: baseline — origin/main ${SHA:0:9} · $CONF · initial $(python3 -I -c 'import json,sys;j=json.load(open(sys.argv[1]));print(str(j["initialRawKB"]) + " KB (gzip " + str(j["initialGzipKB"]) + ")")' "$BASE_JSON")"
    ;;
  check)
    [ -f "$BASE_JSON" ] || { echo "SKIP: no baseline yet — bash .claude/scripts/perf/baseline.sh update"; exit 0; }
    if [ "${1:-}" = "--dist" ]; then
      DIST="${2:-}"; [ "${3:-}" = "--log" ] && LOGF="${4:-}" || { echo "ERROR: usage: baseline.sh check --dist <dir> --log <build.log>"; exit 1; }
      WHAT="$DIST"
    else
      KEY="${1:-}"; [ -n "$KEY" ] || { echo "ERROR: usage: baseline.sh check <KEY>"; exit 1; }
      WT="$ROOT/.worktrees/$KEY"; CHECK="$ROOT/.claude/work/$KEY/check.md"
      git -C "$WT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "SKIP: no worktree at $WT"; exit 0; }
      last="$(grep -E '^## round [0-9]+ ' "$CHECK" 2>/dev/null | tail -1)"
      tree="$(tree_id "$WT")"
      [[ "$last" == *" · tree $tree · PASS"* ]] || { echo "SKIP: check.md's last round is not a PASS on this tree — the bundle would be of other code (fe-check.sh $KEY gate first)"; exit 0; }
      read -r PROJ CONF OUTP < <(build_config "$WT") || true
      DIST="$WT/${OUTP:-dist}"; LOGF="${XDG_RUNTIME_DIR:-/tmp}/istl-check/$KEY/build.log"
      WHAT="$KEY · tree ${tree:0:9}"
      # a ticket cut from an older main carries main's own drift in the delta
      BASE_SHA="$(python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1]))["sha"])' "$BASE_JSON" 2>/dev/null)"
      TMB="$(git -C "$WT" merge-base HEAD origin/main 2>/dev/null)"
      [ -n "$TMB" ] && [ "$TMB" != "$BASE_SHA" ] && WHAT="$WHAT · база тікета ${TMB:0:9} ≠ baseline ${BASE_SHA:0:9}: частина різниці — рух main"
    fi
    [ -d "$DIST" ] && [ -s "$LOGF" ] || { echo "SKIP: no build output ($DIST) or log ($LOGF) — fe-check.sh ${KEY:-<KEY>} build"; exit 0; }
    b="$(measure "$DIST" "$LOGF")" || { echo "ERROR: bundle.mjs failed on $DIST"; exit 1; }
    BUNDLE_JSON="$b" python3 -I - "$BASE_JSON" "$TOL_PCT" "$TOL_KB" "$WHAT" <<'PY'
import json, os, sys
base = json.load(open(sys.argv[1])); now = json.loads(os.environ['BUNDLE_JSON'])
pct, kb, what = float(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
rows, grew = [], False
for label, k in (('initial', 'initialRawKB'), ('initial gzip', 'initialGzipKB')):
    a, b = base.get(k), now.get(k)
    if a is None or b is None: continue
    d = round(b - a, 1); tol = min(a * pct / 100, kb)   # the smaller: 2 KB on a 1.4 MB bundle, 1 % on a tiny one
    over = d > tol; grew |= over
    rows.append(f"{label} {a} → {b} KB ({'+' if d > 0 else ''}{d}, допуск +{round(tol, 1)})")
dot = '🟠' if grew else '🟢'
print(f"{dot} бандл vs origin/main {base['sha'][:9]} ({base['config']}): " + ' · '.join(rows))
print()
print(f"READY: bundle baseline — {'grew past the tolerance' if grew else 'within the tolerance'} · {what}")
PY
    ;;
  *) echo "ERROR: usage: baseline.sh update [--force] | check <KEY> | check --dist <dir> --log <build.log>"; exit 1 ;;
esac
