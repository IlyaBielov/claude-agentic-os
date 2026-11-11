#!/usr/bin/env bash
# tests/codex-run-selftest.sh — ~2 s, a temp workspace and a FAKE `codex` on PATH (no model, no limit, no network):
# codex/codex-run.sh and codex/codex-limits.sh. Run it after touching either, roles.tsv or the profile.
#   1. a run: READY + the JSON line + ITEMS, the usage row, the input dir holds only the role's files, the prompt
#      has no placeholder left, the marker is gone, `check` OK / MISMATCH
#   2. the switches: CODEX_OFF=1 and the CODEX_OFF file → SKIP; a limit over the threshold → NEEDS-DECISION, not
#      logged in → ERROR; a rolled-over window is not a limit
#   3. the input: a wrong --expect-bytes → ERROR: input cut; within 1 % → runs
#   4. failures: a timeout, a non-zero exit, a non-JSON answer, an answer over 12 KB; the second ERROR switches
#      Codex off for the ticket
#   5. refusals: a bad key, an unknown role, research.md never copied
#   6. `wait`: the output of a finished run, RUNNING while the marker stands, blocking until it goes, no run
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
has() { if grep -qF -- "$2" <<<"$3"; then ok "$1"; else bad "$1 — missing «$2» in: $(printf '%s' "$3" | tail -3 | tr '\n' '|')"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
W="$T/ws"; K=TEST-1; WT="$W/.worktrees/$K"; WORK="$W/.claude/work/$K"; RD="$WORK/.round"
g() { git -c user.email=t@t -c user.name=t "$@"; }
mkdir -p "$W/fe/src" "$W/.claude/rules" "$WORK" "$T/bin" "$T/run"
g -C "$W/fe" init -q -b main; echo a > "$W/fe/src/a.ts"; g -C "$W/fe" add -A; g -C "$W/fe" commit -q -m base
g -C "$W/fe" update-ref refs/remotes/origin/main HEAD; g -C "$W/fe" worktree add -q -b feature/TEST-1 "$WT" main
printf 'the plan\n' > "$WORK/plan.md"; printf 'the ticket\n' > "$WORK/ticket.md"; printf 'slack\n' > "$WORK/research.md"
printf 'report\n' > "$WORK/implement.md"
cat > "$T/bin/codex" <<'SH'
#!/usr/bin/env bash
# the fake: `codex exec … -o <file> …` writes $FAKE_OUT there, prints one usage event, exits $FAKE_RC
[ "$1" = exec ] || exit 0
printf '%s\n' "$*" > "$FAKE_ARGS"; cat > "$FAKE_STDIN"
o=""; while [ $# -gt 0 ]; do [ "$1" = -o ] && o=$2; shift; done
ls "$(dirname "$o")/codex-in" > "$FAKE_SEEN" 2>/dev/null
ls "${XDG_RUNTIME_DIR}/istl-cache/codex" >> "$FAKE_SEEN" 2>/dev/null
[ -n "${FAKE_OUT:-}" ] && printf '%s' "$FAKE_OUT" > "$o"
echo '{"type":"turn.completed","usage":{"input_tokens":1200,"output_tokens":34}}'
exit "${FAKE_RC:-0}"
SH
chmod +x "$T/bin/codex"
export PATH="$T/bin:$PATH" CODEX_WS="$W" ISTL_BE_DIR="$W/none" ISTL_MONO_DIR="$W/none" XDG_RUNTIME_DIR="$T/run"
export CODEX_LIMITS_FILE="$T/limits" CODEX_LIMITS_NOFETCH=1 FAKE_ARGS="$T/args" FAKE_STDIN="$T/stdin" FAKE_SEEN="$T/seen"
now=$(date +%s); lim() { printf '%s|%s|%s|%s|%s|%s|%s\n' "$1" "${5:-$((now + 3600))}" "$2" "$((now + 90000))" "${3:-}" "${4:-ok}" "$now" > "$T/limits"; }
R() { bash "$S/codex/codex-run.sh" "$@" 2>&1; }
CRIT='{"refutedPlan":[{"where":"Контракт","claim":"«поле є»","evidence":"src/a.ts:1 — нема"},{"where":"Кроки","claim":"x","evidence":"y"}],"premortem":"повернеться"}'
REV='{"blocking":[{"file":"src/a.ts","line":1,"what":"w","repro":"r","fix":"f"}],"notes":["n"]}'

echo "1. a run"
lim 10 5
o=$(FAKE_OUT="$CRIT" R $K critic-plan)
has "READY is the last line" "READY: $RD/codex-critic-plan-r1.json" "$(tail -1 <<<"$o")"
has "ITEMS" "ITEMS: 2" "$o"
has "the JSON line" '"premortem":"повернеться"' "$(head -1 <<<"$o")"
[ "$(cat "$T/seen" | head -1)" = plan.md ] && ok "critic-plan sees only plan.md" || bad "critic-plan input: $(tr '\n' ' ' < "$T/seen")"
grep -q "run-$K-critic-plan" "$T/seen" && ok "the marker stands while it runs" || bad "no marker during the run"
[ ! -e "$T/run/istl-cache/codex/run-$K-critic-plan" ] && [ -s "$T/run/istl-cache/codex/last" ] && ok "the marker is gone, «last» written" || bad "marker / last after the run"
grep -q '{{' "$T/stdin" && bad "a placeholder left in the prompt: $(grep -o '{{[A-Z]*}}' "$T/stdin" | sort -u | tr '\n' ' ')" || ok "no placeholder left in the prompt"
has "the prompt names the worktree" "$WT" "$(cat "$T/stdin")"
a=$(cat "$T/args")
[[ "$a" != *' -s '* && "$a" != *'--write'* && "$a" == *'default_permissions="istl"'* && "$a" == *'mcp_servers={}'* && "$a" == *'--ephemeral'* ]] && ok "the command: the allowlist, no -s, no --write" || bad "the command: $a"
row=$(tail -1 "$RD/codex-usage.tsv")
[ "$(awk -F'\t' '{ print $2, $3, $4, $6, $7, $8, $9, $10 }' <<<"$row")" = "critic-plan gpt-6.1-sol high 1200 34 2 READY 10" ] && ok "the usage row" || bad "the usage row: $row"
has "check: the count matches" "OK" "$(R $K check critic-plan 2)"
has "check: a cut answer" "MISMATCH: file 2" "$(R $K check critic-plan 1)"
o=$(FAKE_OUT="$REV" R $K review-logic --round 3)
has "review-logic READY, its round" "READY: $RD/codex-review-logic-r3.json" "$(tail -1 <<<"$o")"
[ "$(head -3 "$T/seen" | tr '\n' ' ')" = "implement.md plan.md ticket.md " ] && ok "review-logic input: plan, ticket, report — no research.md" || bad "review-logic input: $(tr '\n' ' ' < "$T/seen")"
has "review-logic may read the rules" "$W/.claude/rules" "$(cat "$T/args")"

echo "2. the switches"
has "CODEX_OFF=1" "SKIP: off" "$(CODEX_OFF=1 R $K critic-plan)"
lim 93 5; has "5h over 90 %" "NEEDS-DECISION (limit: 5h 93% ↻" "$(R $K critic-plan | tail -1)"
lim 10 97; has "7d over 95 %" "NEEDS-DECISION (limit: 7d 97% ↻" "$(R $K critic-plan | tail -1)"
lim 93 5 "" ok $((now - 60)); has "a rolled-over window is not a limit" "READY:" "$(FAKE_OUT="$CRIT" R $K critic-plan | tail -1)"
has "limits --check OK" "OK: 5h 0% · 7d 5%" "$(bash "$S/codex/codex-limits.sh" --check)"
rm -f "$T/limits"; has "no answer about the limits → the run is tried" "READY:" "$(FAKE_OUT="$CRIT" R $K critic-plan | tail -1)"
has "limits --check UNKNOWN" "UNKNOWN:" "$(bash "$S/codex/codex-limits.sh" --check)"
n0=$(wc -l < "$RD/codex-usage.tsv")
lim 10 5; CODEX_OFF=1 R $K critic-plan >/dev/null; lim 93 5; R $K critic-plan >/dev/null
[ "$(wc -l < "$RD/codex-usage.tsv")" = "$n0" ] && ok "SKIP and the limit write no usage row and count no error" || bad "a usage row for SKIP / limit"

echo "3. the input"
lim 10 5; printf '%01000d' 0 > "$T/draft.md"
has "a cut input" "ERROR: input cut (expected 2000 bytes, the file has 1000)" "$(FAKE_OUT="$CRIT" R $K critic-plan --input "$T/draft.md" --expect-bytes 2000 | tail -1)"
[ ! -e "$RD/CODEX_OFF" ] && ok "one error does not switch Codex off" || bad "CODEX_OFF after one error"
rm -f "$RD/codex-usage.tsv"
has "within 1 % runs" "READY:" "$(FAKE_OUT="$CRIT" R $K critic-plan --input "$T/draft.md" --expect-bytes 1008 | tail -1)"
cmp -s "$T/draft.md" "$RD/codex-in/plan.md" && ok "the draft is what Codex reads" || bad "the draft was not copied"
mkdir -p "$RD/codex-in"; cp "$T/draft.md" "$RD/codex-in/plan.md"
has "an input already in place" "READY:" "$(FAKE_OUT="$CRIT" R $K critic-plan --input "$RD/codex-in/plan.md" --expect-bytes 1000 | tail -1)"

echo "4. failures"
rm -f "$RD/codex-usage.tsv" "$RD/CODEX_OFF"
has "a timeout" "ERROR: timeout 420s" "$(FAKE_RC=124 R $K critic-plan | tail -1)"
rm -f "$RD/codex-usage.tsv"
has "a non-zero exit" "ERROR: codex exit 3" "$(FAKE_RC=3 R $K critic-plan | tail -1)"
rm -f "$RD/codex-usage.tsv"
has "not JSON" "ERROR: not json" "$(FAKE_OUT='sorry' R $K critic-plan | tail -1)"
rm -f "$RD/codex-usage.tsv"
has "the wrong shape" "ERROR: not json" "$(FAKE_OUT="$REV" R $K critic-plan | tail -1)"
rm -f "$RD/codex-usage.tsv"
big=$(python3 -I -c 'import json; print(json.dumps({"refutedPlan":[{"where":"w","claim":"c","evidence":"e"*13000}],"premortem":""}))')
o=$(FAKE_OUT="$big" R $K critic-plan)
has "over 12 KB" "ERROR: too large" "$(tail -1 <<<"$o")"
[ "$(wc -l <<<"$o")" = 2 ] && ok "…and the JSON is not printed" || bad "too large printed $(wc -l <<<"$o") lines"
rm -f "$RD/codex-usage.tsv"; lim 10 5 "" no
has "not logged in" "ERROR: not logged in" "$(R $K critic-plan | tail -1)"
lim 10 5
[ ! -e "$RD/CODEX_OFF" ] || bad "CODEX_OFF after the first error"
FAKE_RC=3 R $K critic-plan >/dev/null
[ -e "$RD/CODEX_OFF" ] && ok "the second ERROR switches Codex off" || bad "no CODEX_OFF after two errors"
has "…and the next run is skipped" "SKIP: off" "$(FAKE_OUT="$CRIT" R $K critic-plan)"
rm -f "$RD/CODEX_OFF" "$RD/codex-usage.tsv"

echo "6. wait — a run moved to the background"
rm -f "$RD/CODEX_OFF" "$RD/codex-usage.tsv"; lim 10 5
o=$(FAKE_OUT="$CRIT" R $K critic-plan --round 4)
has "a finished run: wait prints what the run printed" "$o" "$(R $K wait critic-plan --round 4)"
has "…its verdict last" "READY: $RD/codex-critic-plan-r4.json" "$(R $K wait critic-plan --round 4 | tail -1)"
has "an ERROR run is returned too" "ERROR: codex exit 3" "$(FAKE_RC=3 R $K critic-plan --round 5 >/dev/null; R $K wait critic-plan --round 5 | tail -1)"
rm -f "$RD/codex-usage.tsv"
mkdir -p "$T/run/istl-cache/codex"; printf 'm|high|%s\n' "$(( $(date +%s) - 40 ))" > "$T/run/istl-cache/codex/run-$K-review-logic"
o=$(CODEX_WAIT_S=1 R $K wait review-logic --round 7); [[ "$o" =~ ^RUNNING:\ 4[0-9]s$ ]] && ok "still running → RUNNING with the run's age" || bad "running: $o"
( sleep 1; printf '{"blocking":[],"notes":[]}\nITEMS: 0\nREADY: f\n' > "$RD/codex-review-logic-r7.out"; rm -f "$T/run/istl-cache/codex/run-$K-review-logic" ) &
has "it blocks until the marker goes, then returns the output" "READY: f" "$(CODEX_WAIT_S=20 R $K wait review-logic --round 7 | tail -1)"; wait
has "no run at all" "ERROR: no run" "$(R $K wait review-logic --round 9)"
has "a bad role" "ERROR: usage" "$(R $K wait skeleton)"

echo "5. refusals"
has "a bad key" "ERROR: usage" "$(R 'x;y' critic-plan)"
has "an unknown role" "ERROR: unknown role 'skeleton'" "$(R $K skeleton)"
has "an unknown argument" "ERROR: unknown argument '-s'" "$(R $K critic-plan -s read-only)"
has "no work dir" "ERROR: no work dir" "$(R TEST-9 critic-plan)"
mv "$WORK/ticket.md" "$T/"; has "review-logic without the ticket" "ERROR: no plan.md / ticket.md" "$(R $K review-logic | tail -1)"

echo "codex-run: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
