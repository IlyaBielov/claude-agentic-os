#!/usr/bin/env bash
# codex-run.sh — the ONLY way Codex runs in the flow.
#   codex-run.sh <KEY> <role> [--round N] [--input <file> --expect-bytes <n>]
#   codex-run.sh <KEY> check <role> <n>      did the answer reach the workflow whole? `OK` · `MISMATCH: file <m>`
#   codex-run.sh <KEY> wait <role> [--round N]   the stdout of a run that is still going or just ended: blocks ≤ 165 s
#                                            while the run's marker stands, then prints what the run printed (its
#                                            `.out` file) — or, still running, the last line `RUNNING: <s>s` (call
#                                            again); no run and no output → `ERROR: no run`.
#     WHY (2026-11-11, the first live run through the forwarding agent): the harness moves a subagent's Bash call to
#     the background after 180 s, a Codex run takes 200–350 s, and the agent then polled until its turns ran out.
#     `wait` is the one thing it calls instead — never the run a second time.
#
# Never `codex exec` by hand, never `-s`, `--write`, `--enable-review-gate`: our hooks do not bind Codex, so what it
# can read is decided here — the allowlist of lib/codex-profile.sh (no network, no MCP, no write), and only the roles
# of roles.tsv (role · model · effort · timeout). What leaves the machine: the role's input files and whatever FE /
# BE code Codex reads — to OpenAI under the logged-in ChatGPT workspace (the person's word, 2026-11-10).
#
# Roles and their input, copied into work/<KEY>/.round/codex-in/ (the one dir of work/<KEY>/ Codex can read):
#   critic-plan   plan.md — the draft the caller wrote there (`--input`), else work/<KEY>/plan.md; ticket.md when the
#                 ticket has one (2026-11-11: with the plan alone Codex could not see a criterion the plan leaves out —
#                 its answer adds `missed`, the ticket's criteria and comment decisions the plan omits or contradicts)
#   review-logic  plan.md, ticket.md (required), implement.md, qa-cases.md (when the ticket has them)
# research.md, attachments/, screens/, state.md, db-writes.md are never copied.
#
# Steps: off switch (CODEX_OFF=1 or the file work/<KEY>/.round/CODEX_OFF) → the limit (codex-limits.sh --check) →
# `--input` whole (its size within 1 % of --expect-bytes, else the workflow cut it) → the run (`timeout`, a marker
# ${XDG_RUNTIME_DIR:-/tmp}/istl-cache/codex/run-<KEY>-<role> = `model|effort|epoch` while it runs, `last` after it —
# the status line and the cockpit read both) → a row in work/<KEY>/.round/codex-usage.tsv
# (ISO role model effort secs in_tok out_tok items verdict p5_before p5_after) → codex-limits.sh --refresh.
# Output files: work/<KEY>/.round/codex-<role>-r<N>.json (the answer by schemas/<role>.json), .events.jsonl, .prompt.md,
# .out (everything this run printed to stdout — what `wait` returns).
#
# stdout: the answer as ONE line of JSON (≤ 12 KB), then `ITEMS: <n>`, then the verdict — the LAST line:
#   READY: <file> · SKIP: off · NEEDS-DECISION (limit: 5h <p>% ↻<time>) · ERROR: <reason>
#   (ERROR: input cut · timeout <t>s · codex exit <rc> · not json · too large · not logged in · …)
# Exit 0 for every verdict but a usage error — read the line. Codex is an extra reader at Plan (no answer is not a
# gap) and the logic lens at Review L (no answer → the Claude reviewer reads that lens): nobody is asked.
# The second ERROR of a ticket writes work/<KEY>/.round/CODEX_OFF itself («twice → stop»).
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=/dev/null
. "$HERE/lib/codex-profile.sh"

KEY="${1:-}"; ROLE="${2:-}"
key_ok "$KEY" || { echo "ERROR: usage: codex-run.sh <KEY> <role> [--round N] [--input <file> --expect-bytes <n>]"; exit 2; }
WS=$(codex_ws); WORK="$WS/.claude/work/$KEY"; RD="$WORK/.round"; IN="$RD/codex-in"

if [ "$ROLE" = check ]; then
  role="${3:-}"; n="${4:-}"
  [[ "$n" =~ ^[0-9]+$ ]] && codex_roles | grep -qx -- "$role" || { echo "ERROR: usage: codex-run.sh <KEY> check <role> <n>"; exit 2; }
  f=$(ls -t "$RD"/codex-"$role"-r*.json 2>/dev/null | head -1)
  [ -n "$f" ] || { echo "MISMATCH: file none"; exit 0; }
  m=$(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(len(d.get("refutedPlan", d.get("blocking", []))) + len(d.get("missed", [])))' "$f" 2>/dev/null) || m="unreadable"
  if [ "$m" = "$n" ]; then echo "OK"; else echo "MISMATCH: file $m"; fi
  exit 0
fi

if [ "$ROLE" = wait ]; then
  role="${3:-}"; rnd=1
  [ "${4:-}" = --round ] && rnd="${5:-}"
  [[ "$rnd" =~ ^[0-9]+$ ]] && codex_roles | grep -qx -- "$role" || { echo "ERROR: usage: codex-run.sh <KEY> wait <role> [--round N]"; exit 2; }
  mark="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/codex/run-$KEY-$role"; outf="$RD/codex-$role-r$rnd.out"; t0=$(date +%s)
  while [ -e "$mark" ] && (( $(date +%s) - t0 < ${CODEX_WAIT_S:-165} )); do sleep 2; done
  if [ -e "$mark" ]; then
    IFS='|' read -r _ _ st < "$mark" 2>/dev/null || st=$t0
    echo "RUNNING: $(( $(date +%s) - ${st:-$t0} ))s"; exit 0
  fi
  # the marker goes a moment before the verdict is written: give the run 10 s to finish its last lines
  for _ in 1 2 3 4 5; do grep -qE '^(READY|SKIP|NEEDS-DECISION|ERROR)' "$outf" 2>/dev/null && break; sleep 2; done
  if [ -s "$outf" ]; then cat "$outf"; else echo "ERROR: no run (no output of $role round $rnd)"; fi
  exit 0
fi

read -r MODEL EFFORT TMO < <(awk -F'\t' -v r="$ROLE" '!/^#/ && $1 == r { print $2, $3, $4 }' "$HERE/roles.tsv")
[ -n "${MODEL:-}" ] || { echo "ERROR: unknown role '$ROLE' (roles.tsv: $(codex_roles | tr '\n' ' '))"; exit 2; }
ROUND=1; INPUT=""; EXPECT=""
shift 2
while [ $# -gt 0 ]; do
  case "$1" in
    --round) ROUND="${2:-}"; shift; shift || true ;;
    --input) INPUT="${2:-}"; shift; shift || true ;;
    --expect-bytes) EXPECT="${2:-}"; shift; shift || true ;;
    *) echo "ERROR: unknown argument '$1'"; exit 2 ;;
  esac
done
[[ "$ROUND" =~ ^[0-9]+$ ]] || { echo "ERROR: --round wants a number"; exit 2; }
[ -d "$WORK" ] || { echo "ERROR: no work dir for $KEY"; exit 0; }
# everything below prints through this file too: `wait` returns it to a caller whose call was moved to the background
mkdir -p "$RD"; RESF="$RD/codex-$ROLE-r$ROUND.out"; : > "$RESF"
exec > >(tee -a "$RESF")

# 1 — the off switch
if [ "${CODEX_OFF:-0}" = 1 ] || [ -e "$RD/CODEX_OFF" ]; then echo "SKIP: off"; exit 0; fi

USAGE="$RD/codex-usage.tsv"; mkdir -p "$IN"
p5() { local f="${CODEX_LIMITS_FILE:-${XDG_RUNTIME_DIR:-/tmp}/istl-cache/codex/limits}" a=""; [ -s "$f" ] && IFS='|' read -r a _ < "$f"; printf '%s' "${a:-?}"; }
P5_BEFORE=""; T0=$(date +%s)
row() {  # <verdict word> <secs> <in_tok> <out_tok> <items>
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date -u +%FT%TZ)" "$ROLE" "$MODEL" "$EFFORT" "$2" "$3" "$4" "$5" "$1" \
    "${P5_BEFORE:-?}" "$(p5)" >> "$USAGE"
}
fail() {  # <reason> — an ERROR row, the off switch on the second one, the verdict
  row ERROR "$(( $(date +%s) - T0 ))" 0 0 0
  if (( $(awk -F'\t' '$9 == "ERROR"' "$USAGE" 2>/dev/null | wc -l) >= 2 )); then
    printf 'two Codex errors on this ticket — off until this file is removed (%s)\n' "$(date -u +%FT%TZ)" > "$RD/CODEX_OFF"
  fi
  echo "ERROR: $1"; exit 0
}

# 2 — the limit
lim=$(bash "$HERE/codex-limits.sh" --check 2>/dev/null | tail -1); P5_BEFORE=$(p5)
case "$lim" in
  LIMIT:*)  echo "NEEDS-DECISION (limit: ${lim#LIMIT: })"; exit 0 ;;
  NOAUTH:*) fail "not logged in (codex login)" ;;
esac

# 3 — the input dir: only this role's files
command -v codex >/dev/null || fail "codex is not installed"
case "$ROLE" in
  critic-plan)
    if [ -n "$INPUT" ]; then
      [ -f "$INPUT" ] || fail "input cut (no file $INPUT)"
      [ "$(readlink -f "$INPUT")" = "$(readlink -f "$IN/plan.md")" ] || cp -f "$INPUT" "$IN/plan.md" || fail "cannot copy the input"
    else
      [ -f "$WORK/plan.md" ] || fail "no plan.md and no --input"
      cp -f "$WORK/plan.md" "$IN/plan.md" || fail "cannot copy plan.md"
    fi
    find "$IN" -mindepth 1 ! -name plan.md -delete 2>/dev/null
    [ -f "$WORK/ticket.md" ] && cp -f "$WORK/ticket.md" "$IN/ticket.md" ;;
  review-logic)
    [ -f "$WORK/plan.md" ] && [ -f "$WORK/ticket.md" ] || fail "no plan.md / ticket.md"
    find "$IN" -mindepth 1 -delete 2>/dev/null
    for f in plan.md ticket.md implement.md qa-cases.md; do [ -f "$WORK/$f" ] && cp -f "$WORK/$f" "$IN/$f"; done ;;
esac
# 4 — the input arrived whole
if [ -n "$EXPECT" ]; then
  [[ "$EXPECT" =~ ^[0-9]+$ ]] || fail "input cut (--expect-bytes is not a number)"
  got=$(wc -c < "$IN/plan.md"); d=$(( got > EXPECT ? got - EXPECT : EXPECT - got ))
  (( d * 100 > EXPECT )) && fail "input cut (expected $EXPECT bytes, the file has $got)"
fi

codex_args "$KEY" "$ROLE" 2>/dev/null || fail "$(codex_dirs "$KEY" "$ROLE" 2>&1 >/dev/null | sed 's/^ERROR: //' | head -1)"
WT="$WS/.worktrees/$KEY"
RANGE=$(git -C "$WT" merge-base origin/main HEAD 2>/dev/null) || fail "no merge-base with origin/main in $WT"
BEGITS=$(codex_be_gits | tr '\n' ' ')
OUT="$RD/codex-$ROLE-r$ROUND.json"; EV="$RD/codex-$ROLE-r$ROUND.events.jsonl"; PR="$RD/codex-$ROLE-r$ROUND.prompt.md"
esc() { printf '%s' "$1" | sed 's/[&|\\]/\\&/g'; }
sed -e "s|{{KEY}}|$KEY|g" -e "s|{{WT}}|$(esc "$WT")|g" -e "s|{{IN}}|$(esc "$IN")|g" -e "s|{{RANGE}}|$RANGE|g" \
    -e "s|{{BEGITS}}|$(esc "${BEGITS% }")|g" -e "s|{{RULES}}|$(esc "$WS/.claude/rules")|g" "$HERE/prompts/$ROLE.md" > "$PR" || fail "cannot write the prompt"
rm -f "$OUT"

# 5 — the run
CX="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/codex"; mkdir -p "$CX"; MARK="$CX/run-$KEY-$ROLE"
printf '%s|%s|%s\n' "$MODEL" "$EFFORT" "$T0" > "$MARK"; trap 'rm -f "$MARK"' EXIT
GIT_OPTIONAL_LOCKS=0 timeout "$TMO" codex exec "${CODEX_ARGS[@]}" --ephemeral --skip-git-repo-check \
  -m "$MODEL" -c "model_reasoning_effort=$EFFORT" -C "$IN" --output-schema "$HERE/schemas/$ROLE.json" -o "$OUT" --json - \
  < "$PR" > "$EV" 2> "$RD/codex-$ROLE-r$ROUND.err.txt"
rc=$?; SECS=$(( $(date +%s) - T0 )); rm -f "$MARK"
printf '%s|%s|%s|%s|%s|%s|%s\n' "$KEY" "$ROLE" "$MODEL" "$EFFORT" "$SECS" "$rc" "$(date +%s)" > "$CX/last.tmp.$$" && mv -f "$CX/last.tmp.$$" "$CX/last"
bash "$HERE/codex-limits.sh" --refresh >/dev/null 2>&1
(( rc == 124 )) && fail "timeout ${TMO}s"
(( rc != 0 )) && fail "codex exit $rc ($(tail -1 "$RD/codex-$ROLE-r$ROUND.err.txt" 2>/dev/null | cut -c1-160))"

# 6 — the answer: JSON by the role's shape, one line, the count, the usage row
res=$(python3 -I - "$OUT" "$EV" "$ROLE" <<'PY' 2>/dev/null
import json, sys
out, ev, role = sys.argv[1:4]
try:
    d = json.load(open(out, encoding='utf-8'))
    key = 'refutedPlan' if role == 'critic-plan' else 'blocking'
    assert isinstance(d, dict) and isinstance(d[key], list)
except Exception:
    print('BAD'); sys.exit(0)
tin = tout = 0
try:
    for ln in open(ev, encoding='utf-8', errors='replace'):
        try: e = json.loads(ln)
        except ValueError: continue
        if e.get('type') == 'turn.completed':
            u = e.get('usage') or {}
            tin += int(u.get('input_tokens') or 0); tout += int(u.get('output_tokens') or 0)
except OSError:
    pass
print('%d %d %d' % (len(d[key]) + len(d.get('missed') or []), tin, tout))
print(json.dumps(d, ensure_ascii=False, separators=(',', ':')))
PY
)
head1=${res%%$'\n'*}; json=${res#*$'\n'}
[[ "$head1" =~ ^([0-9]+)\ ([0-9]+)\ ([0-9]+)$ ]] || fail "not json (the answer is not an object by schemas/$ROLE.json)"
items=${BASH_REMATCH[1]}; tin=${BASH_REMATCH[2]}; tout=${BASH_REMATCH[3]}
if (( $(printf '%s' "$json" | wc -c) > 12288 )); then
  row TOOLARGE "$SECS" "$tin" "$tout" "$items"
  echo "ITEMS: $items"; echo "ERROR: too large (the answer is in $OUT)"; exit 0
fi
row READY "$SECS" "$tin" "$tout" "$items"
printf '%s\n' "$json"
echo "ITEMS: $items"
echo "READY: $OUT"
