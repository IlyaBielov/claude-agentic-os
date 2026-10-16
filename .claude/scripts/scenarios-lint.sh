#!/usr/bin/env bash
# scenarios-lint.sh — mechanically validate a ticket's scenario DELTA before it costs anything.
#
# Every property below is decidable by string matching, so it costs no LLM turn. The ones that matter
# most: a delta heading `/dev-spec-sync` cannot parse (`## ADDED`, `## ADDED Requirements (continued)`)
# drops its requirements SILENTLY at merge-back, and a phantom MODIFIED/REMOVED makes spec-sync STOP.
#
# Run it at the Plan gate (step 3), not at Review. Costs 0 tokens.
#
# Usage: scenarios-lint.sh <KEY | path/to/scenarios.md> [--spec <living spec path>]
# Exit: 0 = clean, 1 = findings. Every finding names the exact line.
set -uo pipefail

WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ARG=${1:?usage: scenarios-lint.sh <KEY|path> [--spec <path>]}
SPEC_OVERRIDE=""
[ "${2:-}" = "--spec" ] && SPEC_OVERRIDE=${3:-}

if [ -f "$ARG" ]; then F="$ARG"; else F="$WS/.claude/work/$ARG/scenarios.md"; fi
[ -f "$F" ] || { echo "REFUSED: no scenarios.md at $F"; exit 2; }

N=0
fail() { N=$((N+1)); printf '%s:%s  %s\n' "$F" "$1" "$2"; }

# ── 1. capability declaration ───────────────────────────────────────────────
CAP=$(grep -m1 -oP 'Capability:\s*\**\s*\K[a-z0-9-]+' "$F" || true)
if [ -z "$CAP" ]; then
  fail 1 "no 'Capability: <kebab-name>' declaration — /dev-spec-sync cannot tell which living spec this delta targets"
fi

CAPS=(); while IFS= read -r c; do CAPS+=("$c"); done < <(grep -oP '^\*\*Capability:\s*\K[a-z0-9-]+' "$F")

SPEC=""
if [ -n "$SPEC_OVERRIDE" ]; then SPEC="$SPEC_OVERRIDE"
elif [ -n "$CAP" ]; then SPEC="$WS/.claude/specs/$CAP/spec.md"; fi

# ── 2. delta headings must be EXACTLY what spec-sync parses ─────────────────
# `## ADDED Requirements` / `## MODIFIED Requirements` / `## REMOVED Requirements`, nothing appended.
while IFS=: read -r ln text; do
  [ -n "$ln" ] || continue
  case "$text" in
    "## ADDED Requirements"|"## MODIFIED Requirements"|"## REMOVED Requirements") ;;
    "## Spec map"|"## Spec Map") ;;
    "## "*ADDED*|"## "*MODIFIED*|"## "*REMOVED*)
      fail "$ln" "delta heading '$text' is NOT one of the three spec-sync parses — every '### Requirement:' under it is silently DROPPED at merge-back. Use exactly '## ADDED Requirements' / '## MODIFIED Requirements' / '## REMOVED Requirements' (split a continued section into a second file section, never '(continued)')" ;;
  esac
done < <(grep -n "^## " "$F")

grep -qE "^## (ADDED|MODIFIED|REMOVED) Requirements$" "$F" || \
  fail 1 "no valid '## ADDED|MODIFIED|REMOVED Requirements' section at all — this is not a delta and /dev-spec-sync has nothing to fold in (tdd-bdd.md requires the delta shape)"

# ── 3. requirement blocks + their scenarios ────────────────────────────────
SECTION=""
declare -A SEEN_REQ
CUR_REQ=""; CUR_LN=""; CUR_SCEN=0
flush_req() {
  [ -n "$CUR_REQ" ] || return 0
  [ "$CUR_SCEN" -gt 0 ] || [ "$SECTION" = "REMOVED" ] || \
    fail "$CUR_LN" "requirement '$CUR_REQ' has no '#### Scenario:' block — a requirement with no Given/When/Then example certifies nothing (tdd-bdd.md)"
}
while IFS= read -r line; do
  ln=${line%%:*}; text=${line#*:}
  case "$text" in
    "**Capability: "*)   # a multi-capability delta: each block is checked against ITS living spec
      flush_req; CUR_REQ=""; SECTION=""
      c=$(grep -oP '^\*\*Capability:\s*\K[a-z0-9-]+' <<<"$text")
      [ -n "$SPEC_OVERRIDE" ] || SPEC="$WS/.claude/specs/$c/spec.md" ;;
    "## ADDED Requirements")    flush_req; CUR_REQ=""; SECTION=ADDED ;;
    "## MODIFIED Requirements") flush_req; CUR_REQ=""; SECTION=MODIFIED ;;
    "## REMOVED Requirements")  flush_req; CUR_REQ=""; SECTION=REMOVED ;;
    "### Requirement: "*)
      flush_req
      CUR_REQ=${text#'### Requirement: '}; CUR_LN=$ln; CUR_SCEN=0
      [ -n "$SECTION" ] || fail "$ln" "'### Requirement: $CUR_REQ' sits OUTSIDE any ADDED/MODIFIED/REMOVED section — spec-sync will not see it"
      if [ -n "${SEEN_REQ[$CUR_REQ]:-}" ]; then
        fail "$ln" "duplicate requirement name '$CUR_REQ' (also at line ${SEEN_REQ[$CUR_REQ]}) — spec-sync matches by NAME, so one silently overwrites the other"
      fi
      SEEN_REQ[$CUR_REQ]=$ln
      # phantom check — the expensive half, done for free
      if [ "$SECTION" = "MODIFIED" ] || [ "$SECTION" = "REMOVED" ]; then
        if [ -n "$SPEC" ] && [ -f "$SPEC" ]; then
          # whole-line match: `Foo` must not pass because the spec has `Foo bar`
          WANT="### Requirement: $CUR_REQ" awk 'BEGIN{w=ENVIRON["WANT"]; sub(/[[:space:]]+$/,"",w)}
            {sub(/[[:space:]]+$/,"")} $0==w{f=1; exit} END{exit !f}' "$SPEC" || \
            fail "$ln" "PHANTOM $SECTION: '$CUR_REQ' does not exist in the living spec ($SPEC) — /dev-spec-sync will STOP on this. Either fix the name to match exactly, or move it to '## ADDED Requirements'"
        elif [ -n "$SPEC" ]; then
          fail "$ln" "$SECTION '$CUR_REQ' but the living spec $SPEC does not exist — a fresh capability has nothing to modify or remove; everything must be ADDED"
        fi
      fi ;;
    "#### Scenario: "*) CUR_SCEN=$((CUR_SCEN+1)) ;;
    "## "*) flush_req; CUR_REQ=""; SECTION="" ;;   # any other `## ` (e.g. `## Spec map`) ends the delta section
    "### "*) [ -n "$SECTION" ] && fail "$ln" "'$text' is a '###' heading that is not '### Requirement: <Name>' — spec-sync only recognises requirement blocks at this level" ;;
  esac
done < <(grep -nE '^#{2,4} |^\*\*Capability: ' "$F")
flush_req

# ── 4. scenarios must actually be Given/When/Then ──────────────────────────
GWT=$(awk -v f="$F" '
  /^#### Scenario: /{ name=substr($0,16); ln=NR; g=0; w=0; t=0; open=1; next }
  open && /^#### |^### |^## /{ if(!(g&&w&&t)) printf "%s:%d  scenario \"%s\" is missing %s%s%s — tdd-bdd.md requires a Given/When/Then example\n", f, ln, name, (g?"":"Given "), (w?"":"When "), (t?"":"Then"); open=0 }
  open && /[Gg]iven/{g=1} open && /[Ww]hen/{w=1} open && /[Tt]hen/{t=1}
  END{ if(open && !(g&&w&&t)) printf "%s:%d  scenario \"%s\" is missing %s%s%s — tdd-bdd.md requires a Given/When/Then example\n", f, ln, name, (g?"":"Given "), (w?"":"When "), (t?"":"Then") }
' "$F" 2>/dev/null)
if [ -n "$GWT" ]; then printf '%s\n' "$GWT"; N=$((N+$(printf '%s\n' "$GWT" | wc -l))); fi

# ── 4b. a scenario name holds no " — ": verify.md rows are `<name> — <verdict>` and ac-status / dev-hud
# (criteria.ts) split at the FIRST " — " → the row names nothing, the scenario reads unjudged (ISTL-7793)
DASH=$(awk -v f="$F" '/^#### Scenario: .* — /{ printf "%s:%d  scenario \"%s\" holds \" — \" — verify rows split at the first \" — \"; write \"Browser: …\" instead\n", f, NR, substr($0,16) }' "$F" 2>/dev/null)
if [ -n "$DASH" ]; then printf '%s\n' "$DASH"; N=$((N+$(printf '%s\n' "$DASH" | wc -l))); fi

# ── 5. every spec-map row names the files it depends on ────────────────────
# `ac-ledger.sh` re-opens a verify row only when a file in its `Files` cell changed; an empty cell (or
# no column) makes every later round re-drive it. Counted from the end of the row: a `|` inside a
# backticked command shifts the cells before it.
FILES=$(awk -v f="$F" '
  /^## Spec [Mm]ap/ { inmap=1; next }
  inmap && /^##? / { inmap=0 }
  !inmap || !/^\|/ { next }
  /^\|[[:space:]]*Requirement/ { n=split($0, h, "|"); col=0; for (i=1;i<=n;i++) { hc=h[i]; gsub(/^[ \t]+|[ \t]+$/, "", hc); if (tolower(hc) ~ /^files?$/) col=i }
                                 if (col==0) printf "%s:%d  spec map has no Files column — ac-ledger.sh re-drives every verify row on any change (agents/planner.md)\n", f, NR
                                 fromEnd=n-col; next }
  /^\|[-:| ]+$/ || col==0 { next }
  { m=split($0, c, "|"); cell=c[m-fromEnd]; name=c[2]; route=c[4]; gsub(/^[ \t]+|[ \t]+$/, "", cell); gsub(/^[ \t]+|[ \t]+$/, "", name)
    if (route ~ /^[ \t]*[—–-]*[ \t]*$/) next
    if (cell == "" || cell ~ /^[—–-]+$/) printf "%s:%d  spec-map row \"%s\" has an empty Files cell — name the globs its behavior depends on\n", f, NR, name }
' "$F" 2>/dev/null)
if [ -n "$FILES" ]; then printf '%s\n' "$FILES"; N=$((N+$(printf '%s\n' "$FILES" | wc -l))); fi

# ── 6. a spec another capability's living spec cites, with no block for that capability ──
# A shared guard / util is owned by the capability whose spec proves it; the planner maps ONE capability
# by feature folder and a gate answer can widen the change without the planner (ISTL-7691: credentialGuard).
declare -A DECL; for c in "${CAPS[@]}"; do DECL[$c]=1; done
while IFS= read -r b; do
  for s in $(grep -l "_Provenance:_.*\`$b\`" "$WS"/.claude/specs/*/spec.md 2>/dev/null); do
    c=$(basename "$(dirname "$s")")
    [ -n "${DECL[$c]:-}" ] || grep -qE "^Also touches: .*\b$c\b" "$F" || {
      fail 1 "UNDECLARED? \`$b\` is cited by the living spec of '$c' — add a '**Capability: $c**' block with the MODIFIED requirement, or a line 'Also touches: $c — <why no requirement of it changes>'"; DECL[$c]=1; }
  done
done < <(awk '/^## Spec [Mm]ap/{m=1;next} m&&/^##? /{m=0} m&&/^\|/' "$F" | grep -oE '[A-Za-z0-9._-]+\.spec\.ts' | sort -u)

# ── report ────────────────────────────────────────────────────────────────
REQ=$(grep -c "^### Requirement: " "$F" || true)
SCN=$(grep -c "^#### Scenario: " "$F" || true)
echo "---"
# one line per capability: SPEC is re-pointed per block above, so a single `capability= spec=` line paired
# the first capability with the LAST block's spec (ISTL-7711: dependency-hygiene → coupon-club-landing)
if [ -n "$SPEC_OVERRIDE" ] || [ "${#CAPS[@]}" -le 1 ]; then
  echo "capability=${CAP:-<none>} spec=${SPEC:-<none>}$([ -n "$SPEC" ] && [ ! -f "$SPEC" ] && echo ' (absent — fresh seed)')"
else
  for c in "${CAPS[@]}"; do
    s="$WS/.claude/specs/$c/spec.md"
    echo "capability=$c spec=$s$([ ! -f "$s" ] && echo ' (absent — fresh seed)')"
  done
fi
echo "requirements=$REQ scenarios=$SCN findings=$N"
[ "$N" -eq 0 ] && { echo "CLEAN"; exit 0; }
echo "FINDINGS=$N — fix these at the Plan gate; every one of them is either dropped silently at"
echo "/dev-spec-sync or becomes a BLOCKING review finding at step 6 (Review)."
exit 1
