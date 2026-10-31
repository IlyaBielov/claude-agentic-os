#!/usr/bin/env bash
# scenarios-lint.sh — mechanically validate a ticket's scenario DELTA before it costs anything.
#
# Every property below is decidable by string matching, so it costs no LLM turn. The ones that matter
# most: a delta heading `/dev-close` cannot parse (`## ADDED`, `## ADDED Requirements (continued)`)
# drops its requirements SILENTLY at merge-back, and a phantom MODIFIED/REMOVED makes spec-sync STOP.
#
# Run it at the Plan gate (step 2), not at Review. Costs 0 tokens.
#
# Usage: scenarios-lint.sh <KEY | path/to/scenarios.md> [--spec <living spec path>]
# Exit: 0 = clean, 1 = findings, 2 = REFUSED (no scenarios.md). Every finding names the exact line.
# PLAN_BUDGET (os-rebuild step 2, rules/flow-verify-design.md § Budget; unset = none of this runs):
#   warn  § 8 prints the budget's violations (`budget: …`) — they are no findings, the exit stays the same
#   block the same lines, then the last line `NEEDS-DECISION (plan-budget): …` and exit 1
set -uo pipefail

WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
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
  fail 1 "no 'Capability: <kebab-name>' declaration — /dev-close cannot tell which living spec this delta targets"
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
  fail 1 "no valid '## ADDED|MODIFIED|REMOVED Requirements' section at all — this is not a delta and /dev-close has nothing to fold in (flow-tdd-bdd.md requires the delta shape)"

# ── 3. requirement blocks + their scenarios ────────────────────────────────
SECTION=""
declare -A SEEN_REQ
CUR_REQ=""; CUR_LN=""; CUR_SCEN=0
flush_req() {
  [ -n "$CUR_REQ" ] || return 0
  [ "$CUR_SCEN" -gt 0 ] || [ "$SECTION" = "REMOVED" ] || \
    fail "$CUR_LN" "requirement '$CUR_REQ' has no '#### Scenario:' block — a requirement with no Given/When/Then example certifies nothing (flow-tdd-bdd.md)"
  # MODIFIED replaces the living block by name: every living scenario is restated verbatim or named in _Was:_
  if [ "$SECTION" = "MODIFIED" ] && [ -n "$SPEC" ] && [ -f "$SPEC" ]; then
    local d t
    d=$(awk -v s="$CUR_LN" 'NR>s && /^###? /{exit} NR>=s' "$F")
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      grep -qxF "#### Scenario: $t" <<<"$d" || grep '^_Was:' <<<"$d" | grep -qF "$t" || \
        fail "$CUR_LN" "MODIFIED '$CUR_REQ' drops the living scenario '$t' — spec-sync replaces the whole block: restate it verbatim, or name it in _Was:_ when that behavior is gone"
    done < <(W="### Requirement: $CUR_REQ" awk '$0==ENVIRON["W"]{f=1;next} f&&/^###? /{exit} f&&sub(/^#### Scenario: /,""){sub(/[[:space:]]+$/,""); print}' "$SPEC")
  fi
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
            fail "$ln" "PHANTOM $SECTION: '$CUR_REQ' does not exist in the living spec ($SPEC) — /dev-close will STOP on this. Either fix the name to match exactly, or move it to '## ADDED Requirements'"
        elif [ -n "$SPEC" ]; then
          fail "$ln" "$SECTION '$CUR_REQ' but the living spec $SPEC does not exist — a fresh capability has nothing to modify or remove; everything must be ADDED"
        fi
      elif [ "$SECTION" = "ADDED" ] && [ -n "$SPEC" ] && [ -f "$SPEC" ]; then
        WANT="### Requirement: $CUR_REQ" awk 'BEGIN{w=ENVIRON["WANT"]; sub(/[[:space:]]+$/,"",w)}
          {sub(/[[:space:]]+$/,"")} $0==w{f=1; exit} END{exit !f}' "$SPEC" && \
          fail "$ln" "ADDED '$CUR_REQ' already exists in the living spec ($SPEC) — /dev-close REFUSES it. Move it to '## MODIFIED Requirements' (restating the scenarios that still hold)"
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
  open && /^#### |^### |^## /{ if(!(g&&w&&t)) printf "%s:%d  scenario \"%s\" is missing %s%s%s — flow-tdd-bdd.md requires a Given/When/Then example\n", f, ln, name, (g?"":"Given "), (w?"":"When "), (t?"":"Then"); open=0 }
  open && /[Gg]iven/{g=1} open && /[Ww]hen/{w=1} open && /[Tt]hen/{t=1}
  END{ if(open && !(g&&w&&t)) printf "%s:%d  scenario \"%s\" is missing %s%s%s — flow-tdd-bdd.md requires a Given/When/Then example\n", f, ln, name, (g?"":"Given "), (w?"":"When "), (t?"":"Then") }
' "$F" 2>/dev/null)
if [ -n "$GWT" ]; then printf '%s\n' "$GWT"; N=$((N+$(printf '%s\n' "$GWT" | wc -l))); fi

# ── 4b. a scenario name holds no " — ": verify.md rows are `<name> — <verdict>` and ac-status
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

# ── 5b. a unit row names its spec file: lib/ac-specs.ts finds a criterion's specs by the Target cell, and a unit
# row with no `*.spec.ts` there (and no `same spec`) leaves the criterion with nothing to run — `fe-check ac <n>`
# then holds it red as «spec missing» forever (round-4 audit, 2026-10-17)
UNITP=$(awk -v f="$F" '
  /^## Spec [Mm]ap/ { inmap=1; next }
  inmap && /^##? / { inmap=0 }
  !inmap || !/^\|/ || /^\|[[:space:]]*Requirement/ || /^\|[-:| ]+$/ { next }
  { m=split($0, c, "|"); route=c[4]; target=c[5]; name=c[2]; gsub(/^[ \t]+|[ \t]+$/, "", name)
    if (route !~ /unit/ || route ~ /verify/) next
    if (target !~ /\.spec\.ts/ && target !~ /^[ \t`]*same([^[:alnum:]_]|$)/) printf "%s:%d  unit row \"%s\" names no *.spec.ts in its Target cell — fe-check ac <n> cannot find its test\n", f, NR, name
    else if (tolower(target) ~ /existing/ && tolower(target) !~ /\(existing/ && tolower(target) !~ /new (block|`?it`?|test)/) printf "%s:%d  unit row \"%s\" reuses a test but lacks the marker — write `(existing, green)` after the path (lib/ac-specs.ts reads only that)\n", f, NR, name }
' "$F" 2>/dev/null)
if [ -n "$UNITP" ]; then printf '%s\n' "$UNITP"; N=$((N+$(printf '%s\n' "$UNITP" | wc -l))); fi

# ── 5b'. a unit Target resolves the way lib/ac-specs.ts resolves it: an abbreviated cell («…x.spec.ts», the bare tail of a
# longer basename) finds no file, every Red-stage `ac <n>` reads «spec missing», and red-proof proves nothing (L-059)
WT="$WS/.worktrees/$(basename "$(dirname "$F")")"
if [ -d "$WT" ]; then
  while IFS=$'\t' read -r ln tok; do
    [ -n "$tok" ] || continue
    base=${tok##*/}; base=${base#…}
    [[ "$tok" == */* && "$tok" != *…* && -f "$WT/${tok#./}" ]] && continue
    [ -n "$(git -C "$WT" ls-files --cached --others --exclude-standard -- "$base" "*/$base")" ] && continue
    long=$(git -C "$WT" ls-files --cached --others --exclude-standard -- "*-$base" "*.$base" | sort -u)
    [ "$(grep -c . <<<"$long")" -eq 1 ] && fail "$ln" "Target name shortened: «$tok» resolves to no spec file — name it in full: $long"
  done < <(awk '/^## Spec [Mm]ap/{m=1;next} m&&/^##? /{m=0} m&&/^\|/{split($0,c,"|"); if (c[4]~/unit/ && c[4]!~/verify/ && match(c[5], /[^ `(]*\.spec\.ts/)) print NR "\t" substr(c[5], RSTART, RLENGTH)}' "$F")
fi

# ── 5c. a new e2e test's DOMAIN / GROUP is in the e2e repo's test-id registry — else verify must stop and the ★
# never gets its test (agents/verify.md). A new vocabulary entry is the person's call at the Plan gate: the
# row then says `new vocabulary — user` and verify adds it to the registry on the ticket's e2e branch.
# The ticket's own e2e branch may already carry the approved entry: its registry counts too.
REGF=test-id-registry.json   # the e2e repo's vocabulary file, under its scripts dir
REG="$WS/e2e-tests/scripts/$REGF"
TKEY="$(basename "$(dirname "$F")")"
if [ -f "$REG" ]; then
  VOC=$(python3 -I - "$F" "$REG" "$WS/e2e-tests/.worktrees/$TKEY/scripts/$REGF" <<'PYEOF'
import json, os, re, sys
dom, grp = set(), set()
for r in sys.argv[2:]:
    if os.path.isfile(r):
        reg = json.load(open(r, encoding="utf-8"))
        dom |= set(reg.get("domains") or []); grp |= set(reg.get("groups") or [])
for n, l in enumerate(open(sys.argv[1], encoding="utf-8"), 1):
    if not l.startswith("|"):
        continue
    for m in re.finditer(r"\b(?:[Nn]ew|NEW)\s+(?:e2e\s+test\s+)?`?(UI|API|INT)-([A-Z0-9_]+)-([A-Z0-9_]+)\b", l):
        if re.match(r"[^|;]{0,40}?new vocabulary", l[m.end():]):   # the gate's marker right after THIS id
            continue
        miss = [x for x, ok in ((m.group(2), m.group(2) in dom), (m.group(3), m.group(3) in grp)) if not ok]
        if miss:
            print(f"{sys.argv[1]}:{n}  new e2e test {m.group(1)}-{m.group(2)}-{m.group(3)}: {', '.join(miss)} not in the e2e test-id registry — pick an existing DOMAIN/GROUP, or ask at the Plan gate and mark the row `new vocabulary — user`")
PYEOF
)
  if [ -n "$VOC" ]; then printf '%s\n' "$VOC"; N=$((N+$(printf '%s\n' "$VOC" | wc -l))); fi
fi

# ── 5d. a ★ is proven on the tree before the push: a headline whose When is FE-IMPACT (written by /dev-push after
# Review) stays 🟤 at verify, and ship-preflight refuses the push it waits for (L-069)
HPUSH=$(awk -v f="$F" '
  /^#### Scenario: / { s=substr($0, 16); next }
  s != "" && /^- Given/ { if ($0 ~ /· When[^·]*(FE-IMPACT|\/dev-push)/) late[s]=1; s=""; next }
  /^## Spec [Mm]ap/ { m=1; next }
  m && /^##? / { m=0 }
  m && /^\|/ { split($0, c, "|"); n=c[2]; sub(/^.* · /, "", n); gsub(/^[ \t]+|[ \t]+$/, "", n)
    if (c[4] ~ /^[ \t]*★/ && (n in late)) printf "%s:%d  ★ \"%s\" — its When is FE-IMPACT, which /dev-push writes after Review: make the ★ the artifact on the tree, the FE-IMPACT record a sub-row\n", f, NR, n }' "$F")
if [ -n "$HPUSH" ]; then printf '%s\n' "$HPUSH"; N=$((N+$(printf '%s\n' "$HPUSH" | wc -l))); fi

# ── 5e. a runtime row's title verify.md can carry: a verify row is `- <title> — <verdict>`, read up to the first
# ` — `, and a leading `<digits> ` reads as an old row number — such a title is never matched verbatim, so its
# row is re-driven every round and its ★ never counts at /dev-push
TTL=$(awk -v f="$F" '
  /^## Spec [Mm]ap/ { m=1; next }
  m && /^##? / { m=0 }
  m && /^\|/ { split($0, c, "|"); n=c[2]; gsub(/^[ \t]+|[ \t]+$/, "", n); r=c[4]
    if (n ~ /^Requirement/ || n ~ /^-+$/ || r ~ /^[ \t]*★?[ \t]*unit/) next
    if (index(n, " — ") > 0) printf "%s:%d  \"%s\" — a runtime title with \" — \" cannot be a verify row name (the row is read up to the first \" — \"): use \" - \" or a comma\n", f, NR, n
    else if (n ~ /^[0-9]+ /) printf "%s:%d  \"%s\" — a runtime title starting with a number reads as an old verify row number: reword it\n", f, NR, n }' "$F")
if [ -n "$TTL" ]; then printf '%s\n' "$TTL"; N=$((N+$(printf '%s\n' "$TTL" | wc -l))); fi

# ── 5f. one title per runtime route: two non-unit map rows of one name on one route are one row to ac-ledger
# --drive and ac-status --ship, which then read the 🟤 sibling over the ★ PASS — fold the `own` check into the
# ★ row's Assert or give it its own Scenario (L-087)
DUPT=$(awk -v f="$F" '
  /^## Spec [Mm]ap/ { inmap=1; next }
  inmap && /^##? / { inmap=0 }
  !inmap || !/^\|/ || /^\|[[:space:]]*Requirement/ || /^\|[-:| ]+$/ { next }
  { split($0, c, "|"); name=c[2]; route=c[4]; gsub(/^[ \t]+|[ \t]+$/, "", name)
    if (route ~ /unit/ && route !~ /verify/) next
    r = route ~ /e2e/ ? "e2e" : route ~ /check/ ? "check" : route ~ /manual/ ? "manual" : route
    k = name SUBSEP r
    if (k in seen) printf "%s:%d  spec-map rows %d and %d share the title \"%s\" on one route — fold the own check into the ★ row or give it its own Scenario\n", f, NR, seen[k], NR, name
    else seen[k] = NR }' "$F" 2>/dev/null)
if [ -n "$DUPT" ]; then printf '%s\n' "$DUPT"; N=$((N+$(printf '%s\n' "$DUPT" | wc -l))); fi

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

# ── 7. plan.md Decisions: one that departs from or weighs the ticket's criteria is the reporter's call
# (planner.md Hard rule 4) unless it cites a gate answer — a Decision is never asked at the gate (L-102)
P="$(dirname "$F")/plan.md"
decisions() { awk '/^### Decisions/{d=1;next} d&&/^###? /{d=0} d{print NR":"$0}' "$P"; }
if [ -f "$P" ]; then
  while IFS=: read -r ln _; do
    N=$((N+1)); printf '%s:%s  %s\n' "$P" "$ln" "a Decision departs from a criterion — move it to ### Open questions, the ticket's rule recommended (planner.md Hard rule 4), or cite the gate answer"
  done < <(decisions | grep -E 'AC ?[0-9]+' | grep -iE 'суперечить|всупереч|відступ|свідом[аий] змін|contradict|depart' | grep -viE '\buser\b|gate|гейт')
  # 7b. a Decision resting on a premise it calls unproven: prove it (BE code, one stl-dev document) or ask it (L-104)
  while IFS=: read -r ln _; do
    N=$((N+1)); printf '%s:%s  %s\n' "$P" "$ln" "a Decision rests on a premise it calls unproven — prove it (BE code, one stl-dev document) or make it an Open question"
  done < <(decisions | grep -iE 'не доведено|не перевірено|не встановлено|unproven' | grep -viE 'інакше|leave')
  # ── 7c. an Amendments line names its scenario sweep: a line without `· scenarios:` was written past the planner
  # (phase-report § 4) and the scenarios / e2e rows it moves still say the old behavior (ISTL-7895: 19 → 22 chips; L-115)
  while IFS=: read -r ln line; do
    N=$((N+1)); printf '%s:%s  %s\n' "$P" "$ln" "7c amendment without a scenarios sweep: $(LC_ALL=C.UTF-8 bash -c 'printf %s "${1:0:90}"' _ "$line")"
  done < <(awk '/^### Amendments/{a=1;next} /^#/{a=0} a && /^- / && !/· scenarios: /{print NR":"$0}' "$P")
fi

# ── 8. the plan budget (PLAN_BUDGET=warn|block): the set's ceiling by surfaces, ★+2 per criterion, one `own` per
# criterion and only unit, one spec file per criterion — lib/criteria.ts planBudgetReport counts it, the map's own parser
BUDGET_MODE=$(printf '%s' "${PLAN_BUDGET:-}" | tr '[:upper:]' '[:lower:]')
BUDGET_V=""
if [ "$BUDGET_MODE" = warn ] || [ "$BUDGET_MODE" = block ]; then
  BUDGET_OUT=$(NODE_NO_WARNINGS=1 node --input-type=module -e '
    import { readFileSync, existsSync } from "node:fs"
    const { planBudgetReport } = await import(process.argv[1])
    const [f, p] = process.argv.slice(2)
    const r = planBudgetReport(readFileSync(f, "utf8"), existsSync(p) ? readFileSync(p, "utf8") : "")
    console.log(`budget: ${r.scenarios} сценаріїв · ${r.rows} рядків мапи · ${r.surfaces} поверхн. (${r.surfacesFrom === "scope" ? "Scope" : "за Files to modify"}) → стеля ${r.ceiling}${r.override ? ` · BUDGET-OVERRIDE: ${r.override}` : ""}${r.untiered ? ` · без тиру P1|P2|P3: ${r.untiered}` : ""}`)
    for (const v of r.violations) console.log(`budget-violation: ${v}`)
  ' "$WS/.claude/scripts/lib/criteria.ts" "$F" "$(dirname "$F")/plan.md" 2>&1)
  printf '%s\n' "$BUDGET_OUT"
  BUDGET_V=$(grep -c '^budget-violation: ' <<<"$BUDGET_OUT" || true)
fi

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
budget_verdict() {   # block + a violation → the last line asks; warn → the lines above were the whole of it
  [ "$BUDGET_MODE" = block ] && [ "${BUDGET_V:-0}" -gt 0 ] || return 0
  echo "NEEDS-DECISION (plan-budget): $BUDGET_V порушень бюджету — зрізати (robustness → зайві межі → INHERITED → ADJACENT, у ### Ризики, не перевіряємо) або BUDGET-OVERRIDE: <ризик> у ### Decisions"
  exit 1
}
[ "$N" -eq 0 ] && { echo "CLEAN"; budget_verdict; exit 0; }
echo "FINDINGS=$N — fix these at the Plan gate; every one of them is either dropped silently at"
echo "/dev-close or becomes a BLOCKING finding at Review."
budget_verdict
exit 1
