#!/usr/bin/env bash
# phase-times.sh <KEY> — per-phase wall-clock breakdown from work/<KEY>/state.md.
#
# state.md is an append-only log of ISO-timestamped lines (grammar: .claude/rules/flow-state-machine.md § Lines).
# The gap between consecutive timestamps IS the phase duration; a "<phase> gate: approved" line's gap is
# USER WAIT (the 🔒 gate), not work. A "<token> started:" line (and an older ticket's "run start:") resets the
# anchor, so idle time between phases and sessions is never counted; any gap above IDLE_CAP is flagged "idle?" and not summed. `note:` lines are skipped.
# Every gated phase writes its done BEFORE the selector (rules/flow-state-machine.md § The state machine), so
# done→gate is the human's wait for every token; ship/merge record the gate first, so their gate line's gap
# also holds the pre-flight work — the ▲ caveat is printed only when such a pre-gate actually occurs.
#
# Ends with the ticket's loop-metrics table (`history.sh stats --key <KEY> --work`).
# Output is plain text. Used by /dev-push (its closing question) and standalone: bash .claude/scripts/ticket/phase-times.sh ISTL-1234
set -euo pipefail

KEY="${1:-}"
[[ -z "$KEY" ]] && { echo "usage: phase-times.sh <TICKET-KEY>"; exit 1; }

_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
WS="$(cd "$_here/../../.." && pwd)"
STATE="$WS/.claude/work/$KEY/state.md"
[[ -f "$STATE" ]] || { echo "no state.md for $KEY"; exit 1; }

fmt() { # seconds → 42s / 7m / 1h23m / 2d4h
  local s=$1
  if   (( s < 60 ));    then echo "${s}s"
  elif (( s < 3600 ));  then echo "$(( s/60 ))m"
  elif (( s < 86400 )); then echo "$(( s/3600 ))h$(( (s%3600)/60 ))m"
  else                       echo "$(( s/86400 ))d$(( (s%86400)/3600 ))h"; fi
}

IDLE_CAP=$(( 8*3600 ))   # a gap above this is idle (session break), not work or wait
ISO_RE='([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(Z|[+-][0-9]{2}:?[0-9]{2})?)'

# Collect timestamped lines, then convert every ISO in ONE date call (no fork per line).
LINES=() ISOS=()
while IFS= read -r line; do
  [[ "$line" =~ ^[[:space:]]*$ || "$line" =~ ^# || "$line" == note:* ]] && continue   # notes are not events
  [[ "$line" =~ $ISO_RE ]] || continue
  LINES+=("$line"); ISOS+=("${BASH_REMATCH[1]}")
done < "$STATE"
TS=()
if (( ${#ISOS[@]} > 0 )); then
  mapfile -t TS < <(printf '%s\n' "${ISOS[@]}" | date -f - +%s 2>/dev/null || true)
  if (( ${#TS[@]} != ${#ISOS[@]} )); then   # an unparseable ISO shifted the batch → per line, skipping bad ones
    TS=(); for iso in "${ISOS[@]}"; do TS+=("$(date -d "$iso" +%s 2>/dev/null || echo -)"); done
  fi
fi

prev=0 work=0 wait=0 run=0 pregate=0
declare -A OPEN=() HELD=()   # ship/merge: a done whose gate is still to come · a gate recorded before its done
echo "── phase times · $KEY"
for i in "${!LINES[@]}"; do
  line=${LINES[$i]} iso=${ISOS[$i]} ts=${TS[$i]}
  [[ "$ts" == - ]] && continue

  if [[ "$line" == "run start:"* ]]; then
    run=$((run+1)); prev=$ts
    echo "   ▸ run $run — $iso"
    continue
  fi
  if [[ "$line" =~ ^[a-z-]+\ started: ]]; then
    prev=$ts
    echo "   ▸ ${line%% *} — $iso"
    continue
  fi

  label="${line%%:*}"                       # "plan done" / "plan gate" / "certify skipped (…)"
  d=""
  if (( prev > 0 )); then
    gap=$(( ts - prev ))
    (( gap < 0 )) && gap=0
    if (( gap > IDLE_CAP )); then
      d="(idle?)"                           # session break — don't count
    else
      d=$(fmt "$gap")
      # an auto gate (`· auto`) waited on nobody — it is work time
      if [[ "$line" == *"gate: approved"* && "$line" != *"· auto"* ]]; then wait=$((wait+gap)); else work=$((work+gap)); fi
    fi
  fi

  tok=${line%% *}
  if [[ "$tok" == ship || "$tok" == merge ]]; then   # same pairing as lib/state-machine.awk, for the ▲ caveat
    if [[ "$line" == "$tok gate: approved"* ]]; then
      if (( ${OPEN[$tok]:-0} )); then OPEN[$tok]=0; else HELD[$tok]=1; fi
    elif [[ "$line" == "$tok done"* ]]; then
      if (( ${HELD[$tok]:-0} )); then pregate=1; HELD[$tok]=0; OPEN[$tok]=0; else OPEN[$tok]=1; fi
    fi
  fi
  if [[ "$line" == *"gate: approved"* && "$line" != *"· auto"* ]]; then
    echo "   🔒 ${label} wait — ${d:-–}"
  else
    echo "   ·  ${label} — ${d:-–}"
  fi
  prev=$ts
done

echo "   ──"
echo "   work $(fmt "$work") · gate-wait $(fmt "$wait") · total $(fmt $(( work + wait )))"
(( pregate )) && echo "   ▲ ship/merge: the gate line precedes its done (answered before the push/merge), so its 🔒 wait includes the pre-flight work before the selector (suite, lint, dry-run); the push/merge after it counts as work"
# the loop metrics of this ticket (review rounds and FAIL share, QA cases per AC, real gate runs, …): history.py
echo
bash "$_here/../close/history.sh" stats --key "$KEY" --work 2>/dev/null | sed 's/^/   /' || :
exit 0
