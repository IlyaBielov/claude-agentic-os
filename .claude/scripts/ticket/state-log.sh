#!/usr/bin/env bash
# state-log.sh — the ONE writer of work/<KEY>/state.md (grammar + the per-phase rule table:
# .claude/rules/flow-state-machine.md § The state machine).
#
# Why a script: auto mode's permission classifier reads a raw `echo "… gate: approved" >> state.md` as the
# agent approving its own gate and denies it; this allow-listed script records a HUMAN's answer
# deterministically (frozen token, a round to approve, no duplicate in the same round).
#
# Usage:
#   state-log.sh <KEY|…/.claude/work/<KEY>/state.md> approve <token> [--at <ISO>] [--if-pending] [--next-round]
#                                                                       → "<token> gate: approved <ISO>"
#   state-log.sh <KEY|path> auto review|review-fix "<why>"               → an AUTO gate (below; `auto plan` is refused)
#   state-log.sh <KEY|path> start                                       → "run start: <ISO>"
#   state-log.sh <KEY|path> begin <token>                               → "<token> started: <ISO>"
#   state-log.sh <KEY|path> line "<one line of state grammar>"          → verbatim, grammar-checked
#   state-log.sh <KEY|path> status [token]                              → "<token> <status>" per token
#   state-log.sh <KEY|path> show [n]                                    → tail -n (default 5)
#
# Round semantics live in lib/state-machine.awk — the SAME program statusline.sh runs for its 🔒, so the
# board and a resume cannot disagree. status ∈ none · pending · approved · held · skipped · ungated · closed.
#
# approve:
#   - token ∈ research plan review ship report-back merge retro (GATED); the ungated ones (certify implement check
#     verify analyze workspace) → REFUSED, or SKIP with --if-pending.
#   - pending (the open round's done has no gate) → appended.
#   - approved / held → ALREADY (nothing appended). ship/merge `approved` + `--next-round` → appended as a
#     held gate: the human's OK for the NEXT push/merge, recorded BEFORE that round's done. Only
#     /dev-push and /dev-merge pass it, right after their selector answer — so an accidental duplicate
#     approve can never silently pre-approve a future push/merge.
#   - ungated (research reported `done (no gate)`: no signal, no gate shown) → NO-GATE, exit 0, nothing
#     appended — so /dev-plan's `approve research --if-pending` never records a gate nobody saw.
#   - skipped → SKIPPED, exit 0, nothing appended (a skipped phase has no gate — e.g. dev-merge after a
#     declined or skipped FE-Impact).
#   - none / closed → ship/merge: appended (held for the coming done); others → REFUSED (no done yet,
#     or a loop-back voided the round — the phase must report again).
#   - `--if-pending` → append ONLY when pending, else `SKIP: <token> <status>` and exit 0. The "first
#     action — clear the previous gate" of every phase uses it, so it never invents a gate.
#   - `--at <ISO>` records when the human actually answered (phase-times.sh counts that gap as USER WAIT);
#     HH:MM without seconds is normalized to HH:MM:00.
# auto (2026-10-20, user: «гейти тільки коли справді незрозуміло» — rules/flow-phase-report.md § 2): a gate whose phase
#   found nothing to ask (no dispute after the § 3 lookup) is recorded here, never through `approve`, and the
#   phase launches the next step itself (hooks/phase-launch-guard.sh's auto links read these lines):
#   - `auto plan` — REFUSED since 2026-11-01: the plan gate is always the person's
#   - `auto review "<why>"` → "review gate: approved <ISO> · auto — <why>" (review pending, its last done PASS)
#   - `auto review-fix "<why>"` → "review gate: auto-fix <ISO> — <why>" (review pending, its last done FAIL) — a
#     loop-back, it approves nothing; REFUSED after 2 in a row with no answer of the person's in between
#     (a `… gate: approved` line without `· auto`, or a `note: … gate:` line): the third goes to the selector.
# begin — the phase command's first action: the board (the status line) shows <token> as the
#   step in flight until its done/skipped. No round effect (lib/state-machine.awk ignores it). A repeat
#   while the last phase line is already "<token> started" appends nothing.
# line — accepts ONLY these forms (anything else → REFUSED, listing them):
#   note: <free text> · run start: <ISO> · spec-sync done: <ISO> · <token> done[ (<verdict>)]: <ISO>[ · …]
#   (the verdict `no gate` is research's alone)
#   · <token> skipped (<reason>): <ISO>. A gate approval never goes through `line`; a non-note line may
#   not carry `NEXT` (exit notes are `note: <status> · NEXT: …`).
# Every read+append runs under a per-KEY flock (lib/ws.sh lock_path), so two sessions cannot interleave.
#
# Exit: 0 = written / already present / skipped · 2 = REFUSED (message says why) · 1 = usage.
# The last line of stdout is the state.md line that now stands for the request (written or existing).
set -uo pipefail

_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
WS="$(cd "$_here/../../.." && pwd)"
. "$_here/../lib/ws.sh"
SM_LIB="$_here/../lib/state-machine.awk"
ARG=${1:-}; CMD=${2:-}
[ -n "$ARG" ] && [ -n "$CMD" ] || { sed -n '9,17p' "${BASH_SOURCE[0]}"; exit 1; }
shift 2

KEY_RE='^[A-Z][A-Z0-9]+-[0-9]+$'
if [[ "$ARG" == */* ]]; then
  [[ "$ARG" == */.claude/work/*/state.md ]] || { echo "REFUSED: a path argument must be …/.claude/work/<KEY>/state.md"; exit 2; }
  KEY=${ARG%/state.md}; KEY=${KEY##*/}
  [[ "$KEY" =~ $KEY_RE ]] || { echo "REFUSED: '$KEY' is not a ticket key (e.g. ISTL-1234)"; exit 2; }
  STATE="$ARG"
else
  [[ "$ARG" =~ $KEY_RE ]] || { echo "REFUSED: '$ARG' is not a ticket key (e.g. ISTL-1234)"; exit 2; }
  KEY=$ARG; STATE="$WS/.claude/work/$ARG/state.md"
fi
DIR="${STATE%/*}"

TOKENS="research analyze workspace plan certify implement review check verify ship report-back merge retro"
GATED="research plan review ship report-back merge retro"   # the six-step flow (2026-10-17); certify / implement / check / verify are ungated
TOK_RE="(${TOKENS// /|})"
now() { date +%Y-%m-%dT%H:%M:%S%:z; }
ISO_P='[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}([+-][0-9]{2}:[0-9]{2}|Z)'
ISO_RE="^${ISO_P}\$"

# Per-KEY lock around every read+append (a no-op wait when uncontended).
lock() { exec 8>"$(lock_path "state-$KEY")" && flock -w 10 8 || { echo "REFUSED: state.md of $KEY is locked by another writer (10 s)"; exit 2; }; }

# Append exactly one line; guarantee the file ends with a newline first (a hand-edit may have lost it).
append() {
  [ -d "$DIR" ] || { echo "REFUSED: no work dir at $DIR — /dev-research creates it"; exit 2; }
  if [ -s "$STATE" ] && [ -n "$(tail -c1 "$STATE")" ]; then printf '\n' >> "$STATE"; fi
  printf '%s\n' "$1" >> "$STATE"
  echo "$1"
}

# sm <program-tail> — run lib/state-machine.awk over state.md, then the caller's END logic.
sm() { local prog; prog="$(cat "$SM_LIB")"$'\n'"{ sm_feed(\"\", \$0) }"$'\n'"$1"; awk -v t="${TOKEN:-}" "$prog" "$STATE"; }

case "$CMD" in
  approve)
    TOKEN=${1:-}; [ -n "$TOKEN" ] || { echo "usage: state-log.sh <KEY> approve <token> [--at <ISO>] [--if-pending] [--next-round]"; exit 1; }
    shift
    AT="" IFP=0 NXT=0
    while [ $# -gt 0 ]; do
      case "$1" in
        --at) [ $# -ge 2 ] && [ -n "$2" ] || { echo "REFUSED: --at needs an ISO-8601 value like $(now)"; exit 2; }
              AT=$2; shift 2;;
        --if-pending) IFP=1; shift;;
        --next-round) NXT=1; shift;;
        *) echo "REFUSED: unknown option '$1'"; exit 2;;
      esac
    done
    case " $GATED " in
      *" $TOKEN "*) ;;
      *) case "$TOKEN" in
           # an ungated token (Implement, and the legacy ones) has nothing to approve: --if-pending is a no-op
           analyze|workspace|certify|implement|check|verify) (( IFP )) && { echo "SKIP: '$TOKEN' has no gate — nothing to approve"; exit 0; }
                              echo "REFUSED: '$TOKEN' has no gate (rules/flow-phase-report.md § 2)";;
           *) echo "REFUSED: unknown token '$TOKEN' — tokens are frozen: $GATED";;
         esac; exit 2;;
    esac
    if [ -n "$AT" ]; then
      [[ "$AT" =~ ^([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2})([+-][0-9]{2}:[0-9]{2}|Z)$ ]] \
        && AT="${BASH_REMATCH[1]}:00${BASH_REMATCH[2]}"
      [[ "$AT" =~ $ISO_RE ]] || { echo "REFUSED: --at must be ISO-8601 like $(now)"; exit 2; }
    fi
    [ -f "$STATE" ] || { echo "REFUSED: no state.md at $STATE — nothing has been done, so nothing can be approved"; exit 2; }
    lock
    read -r st ln < <(sm 'END { print sm_status("", t), sm_line("", t) }')
    if (( IFP )) && [ "$st" != pending ]; then echo "SKIP: $TOKEN $st — nothing appended (--if-pending)"; exit 0; fi
    # a FAIL review round is never approved: it goes back to /dev-implement (rules/flow-phase-report.md § 4)
    if [ "$TOKEN" = review ] && [ "$st" = pending ] \
       && grep -E '^review done \(' "$STATE" | tail -n 1 | grep -q '^review done (FAIL'; then
      (( IFP )) && { echo "SKIP: review FAIL — a FAIL round is never approved, nothing appended"; exit 0; }
      echo "REFUSED: the last review round is FAIL — it is never approved (Виправити → /dev-implement)"; exit 2
    fi
    SUF=""
    pre=0; [[ "$TOKEN" == ship || "$TOKEN" == merge ]] && pre=1
    case "$st" in
      pending) ;;
      held)
        # withdrawn: the newest `<t> gate` mention is a `note: <t> gate: …` (Стоп, an abandoned run, fixes folded in)
        # — the person's NEW pick appends a fresh held gate; otherwise the held one stands
        lastg=$(grep -E "^(${TOKEN} gate: approved|note: ${TOKEN} gate: (Стоп|abandoned|fixes folded))" "$STATE" | tail -n 1)
        if ! (( pre && NXT )) || [[ "$lastg" != note:* ]]; then
          echo "ALREADY: ${TOKEN} gate is held for the coming ${TOKEN} done — nothing appended"; sed -n "${ln}p" "$STATE"; exit 0
        fi;;
      approved)
        if (( ! pre || ! NXT )); then echo "ALREADY: ${TOKEN} gate is approved for this round — nothing appended$( (( pre )) && echo " (a NEW ${TOKEN} round: --next-round)")"; sed -n "${ln}p" "$STATE"; exit 0; fi;;
      skipped) echo "SKIPPED: ${TOKEN} was skipped this round — no gate to clear, nothing appended"; sed -n "${ln}p" "$STATE"; exit 0;;
      ungated) echo "NO-GATE: ${TOKEN} reported without a gate (no signal) — nothing to approve, nothing appended"; exit 0;;
      none) (( pre )) || { echo "REFUSED: no '${TOKEN} done:' line in $STATE — the phase has not reported, so there is no gate to clear"; exit 2; };;
      closed) (( pre )) || { echo "REFUSED: the last '${TOKEN} done' was closed by a loop-back (an earlier phase reported again, or a review auto-fix) — run that phase again, then approve"; exit 2; };;
    esac
    append "${TOKEN} gate: approved ${AT:-$(now)}${SUF}"
    ;;
  auto)
    TOKEN=${1:-}; WHY=${2:-}
    # the Plan gate is always shown since 2026-11-01 (it is the understanding check, ISTL-7895): no auto plan
    case "$TOKEN" in review|review-fix) ;; plan) echo "REFUSED: the plan gate is always the person's — present the selector"; exit 2;; *) echo "REFUSED: auto takes review | review-fix"; exit 2;; esac
    [ -n "$WHY" ] || { echo "REFUSED: an auto gate says why nothing was asked (e.g. \"0 disputes · lint clean\")"; exit 2; }
    case "$WHY" in *$'\n'*) echo "REFUSED: one line"; exit 2;; esac
    [ -f "$STATE" ] || { echo "REFUSED: no state.md at $STATE"; exit 2; }
    # an auto line the installed guard cannot read would launch nothing and leave an approval nobody gave
    grep -q 'THE auto links' "$WS/.claude/hooks/phase-launch-guard.sh" 2>/dev/null \
      || { echo "REFUSED: the installed phase-launch-guard.sh has no auto links yet — present the selector"; exit 2; }
    lock
    T=${TOKEN%-fix}
    TOKEN=$T; read -r st ln < <(sm 'END { print sm_status("", t), sm_line("", t) }')
    [ "$st" = pending ] || { echo "REFUSED: $T is $st — an auto gate needs a reported round nobody answered"; exit 2; }
    if [ "$T" = review ]; then
      lastd=$(grep -E '^review done \(' "$STATE" | tail -n 1)
      if [ "${1}" = review ]; then
        [[ "$lastd" == "review done (PASS"* ]] || { echo "REFUSED: the last review round is not PASS — auto review needs a PASS"; exit 2; }
      else
        [[ "$lastd" == "review done (FAIL"* ]] || { echo "REFUSED: auto review-fix needs a FAIL round"; exit 2; }
        n=$(awk '/^[a-z-]+ gate: approved/ && !/· auto/ {n=0; next} /^note: [^ ]+ gate:/ {n=0; next} /^review gate: auto-fix / {n++} END {print n+0}' "$STATE")
        (( n < 2 )) || { echo "REFUSED: $n automatic fix rounds in a row — the person decides (present the review selector)"; exit 2; }
        # the time ceiling (2026-11-01): lane S 1 h · M 4 h · L 8 h since the plan was approved — past it, another
        # automatic round is refused and the person hears what is eating the time (rules/flow-phase-report.md § 2)
        lane=$(grep -oP '^plan done: .*· lane \K[SML]' "$STATE" | tail -n 1)
        pa=$(grep -oP '^plan gate: approved \K\S+' "$STATE" | tail -n 1)
        if [ -n "$lane" ] && [ -n "$pa" ]; then
          cap=$(case "$lane" in S) echo 3600;; M) echo 14400;; *) echo 28800;; esac)
          el=$(( $(date +%s) - $(date -d "$pa" +%s 2>/dev/null || date +%s) ))
          (( el <= cap )) || { echo "REFUSED: time ceiling — lane $lane, $((el / 60)) min since the plan was approved (ceiling $((cap / 60)) min): the person decides (present the review selector)"; exit 2; }
        fi
        append "review gate: auto-fix $(now) — $WHY"; exit 0
      fi
    fi
    append "$T gate: approved $(now) · auto — $WHY"
    ;;
  status)
    [ -f "$STATE" ] || { echo "no state.md at $STATE"; exit 2; }
    if [ -n "${1:-}" ]; then
      case " $GATED " in *" $1 "*) ;; *) echo "REFUSED: '$1' is not a gated token: $GATED"; exit 2;; esac
      TOKEN=$1; sm 'END { print sm_status("", t) }'
    else
      TOKEN=""; sm "END { n = split(\"$GATED\", g, \" \"); for (i = 1; i <= n; i++) print g[i], sm_status(\"\", g[i]) }"
    fi
    ;;
  start)
    lock; append "run start: $(now)"
    ;;
  begin)
    TOKEN=${1:-}
    case " $TOKENS " in
      *" $TOKEN "*) [ "$TOKEN" != analyze ] || { echo "REFUSED: analyze is a sub-step of plan — begin plan"; exit 2; };;
      *) echo "REFUSED: unknown token '$TOKEN' — tokens are frozen: ${TOKENS/analyze /}"; exit 2;;
    esac
    lock
    last=$(grep -vE '^([[:space:]]*$|#|note:|run start:)' "$STATE" 2>/dev/null | tail -n 1)
    if [[ "$last" == "$TOKEN started: "* ]]; then echo "ALREADY: $TOKEN is the step in flight — nothing appended"; echo "$last"; exit 0; fi
    append "$TOKEN started: $(now)"
    ;;
  line)
    TEXT=${1:-}
    [ -n "$TEXT" ] || { echo "usage: state-log.sh <KEY> line \"<text>\""; exit 1; }
    case "$TEXT" in
      *$'\n'*) echo "REFUSED: one line per event — no newlines"; exit 2;;
    esac
    _norm=${TEXT,,}; _norm=${_norm//[[:space:]]/}
    case "$_norm" in
      *"gate:approved"*) echo "REFUSED: a gate approval goes through 'approve <token>' (validated + idempotent)"; exit 2;;
    esac
    if [[ "$TEXT" != "note: "?* ]]; then
      ok=0
      [[ "$TEXT" =~ ^run\ start:\ ${ISO_P}$ ]] && ok=1
      [[ "$TEXT" =~ ^spec-sync\ done:\ ${ISO_P}$ ]] && ok=1
      [[ "$TEXT" =~ ^${TOK_RE}\ done(\ \([^\)]+\))?:\ ${ISO_P}(\ ·\ .+)?$ ]] && ok=1
      [[ "$TEXT" =~ ^${TOK_RE}\ skipped\ \([^\)]+\):\ ${ISO_P}$ ]] && ok=1
      [[ "$TEXT" == *"(no gate)"* && "$TEXT" != "research done (no gate): "* ]] && ok=0
      [[ "$TEXT" == *NEXT* ]] && ok=0
      if (( ! ok )); then
        echo "REFUSED: not a state.md line. Allowed (ISO = $(now), seconds required):"
        echo "  note: <free text — exit lines: note: <status> · NEXT: <command>>"
        echo "  run start: <ISO>  ·  spec-sync done: <ISO>"
        echo "  <token> done: <ISO> · agents:<n>[ · …]   (review: review done (PASS|FAIL|PARTIAL|CAP, n/m cases): <ISO> · agents:<n> · implement: implement done (clean): …)"
        echo "  research done (no gate): <ISO> · agents:<n>   (research with no signal — no gate shown)"
        echo "  <token> skipped (<reason>): <ISO>"
        echo "  tokens: $TOKENS"
        exit 2
      fi
    fi
    lock; append "$TEXT"
    ;;
  show)
    [ -f "$STATE" ] || { echo "no state.md at $STATE"; exit 2; }
    tail -n "${1:-5}" "$STATE"
    ;;
  *)
    echo "usage: state-log.sh <KEY|path> approve <token> [--at <ISO>] [--if-pending] [--next-round] | auto review|review-fix \"<why>\" | start | begin <token> | line \"<text>\" | status [token] | show [n]"; exit 1;;
esac
