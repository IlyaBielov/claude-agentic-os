#!/usr/bin/env bash
# spec-tamper.sh — "did a spec get weaker?" as a diff, not as an LLM's reading of the spec-author's prose.
#
# WHY: specs.red.md is the spec-author's MESSAGE — paths and red reasons, not the spec text. The
# tamper check used to be a sonnet finder comparing that prose to the current specs at step 6 (Review), and
# nothing at all guarded the specs during step 5. LLM reviewers can agree, unanimously, on something
# that is not there; a byte-level reference cannot. And specs the implementer WRITES come from the same
# agent as the code, so they may only encode its implementation — `prove-new` runs them on the base
# tree, where a spec that passes without the feature certifies nothing.
#
# Reference per spec file: the frozen RED copy when the Red stage froze one, else its origin/main
# version. So a ticket whose Red stage wrote nothing still gets its EXISTING specs guarded — the most
# common tamper is relaxing a spec that was already on main because the change turned it red.
#
# Usage:
#   spec-tamper.sh <KEY> snapshot [--except <path>]…   freeze every *.spec.ts the ticket changed (vs merge-base origin/main,
#                                          untracked included) into work/<KEY>/specs.red/ — the Red stage
#   spec-tamper.sh <KEY> accept <path>…    re-freeze those files after the HUMAN accepted the change at a gate
#   spec-tamper.sh <KEY> check [--prove]   every changed spec vs its reference → work/<KEY>/spec-tamper.md;
#                                          --prove then runs prove-new itself when it listed a NEW / CHANGED /
#                                          TAMPERED? file (one call for the Review gate, run in parallel
#                                          with fe-check — different trees)
#   spec-tamper.sh <KEY> prove-new [--base <tree>] [--after-green]
#                                          specs written after the reference run on a detached origin/main tree,
#                                          in one batch beside an untouched main spec that must pass (control).
#                                          --after-green (EPOCHS=1, os-rebuild 4.8): the non-★ tests the spec-author
#                                          wrote on the finished code — a frozen ★ file is red on main anyway, so
#                                          there each test it GAINED must itself be red (red-scenarios.py added)
# Last line: SNAPSHOT: · ACCEPTED: · CLEAN: · CHANGED: · TAMPERED: · PROVED: · PROVES-DEPENDENCY: ·
#            PROVES-NOTHING: · ERROR:
#   TAMPERED  a spec deleted, fewer tests / expects, a new skip/only/todo/x-prefix, an assertion rewritten;
#             a NEW file with any skip/only/todo/x-/f-prefixed block
#   PROVES-DEPENDENCY  prove-new: no candidate passes without the feature, but ≥1 is red only because it
#             does not compile without the ticket's files — the behavior it pins is unproven (a dispute)
#   PROVES-NOTHING  prove-new: a candidate passes on origin/main, or fails the static lint (a skip/only
#             marker; a typing scenario driven by ONE input event — ISTL-7787) — the lint needs no run
#   SNAPSHOT … · lint: n  the frozen set's static lint hits, one review-gate dispute each
#   CHANGED   setup, data or fixtures moved without touching an assertion line — can still weaken a spec
#   ADDED     tests only added to a FROZEN spec after its freeze — the Red stage never ran them red (an implementer's
#             own test, ISTL-7710 round 4): reported with its hunk, never a TAMPERED; /dev-implement makes it a
#             `unit-red:` dispute on a fix round. `accept` (the person) or the Red stage re-freezing it clears it
#   benign    titles renamed, comments, whitespace, or tests only ADDED to a main spec (prove-new runs those)
# Each verdict asks for a human look; none claims intent.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../lib/heavy.sh"

KEY=${1:-}; CMD=${2:-}
[[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ && -n "$CMD" ]] || { sed -n '15,25p' "$0" >&2; exit 2; }
shift 2
WS=$(ws_root); WT="$WS/.worktrees/$KEY"; WORK="$WS/.claude/work/$KEY"; BL="$WORK/specs.red"
[[ -e "$WT/.git" ]] || { echo "ERROR: no ticket worktree $WT"; exit 1; }
MB=$(git -C "$WT" merge-base origin/main HEAD) || { echo "ERROR: no merge-base with origin/main in $WT"; exit 1; }

# changed_specs → "<status>\t<path>" of every *.spec.ts the working tree changed vs MB, untracked included
changed_specs() {
  local idx; idx=$(mktemp)
  cp "$(git -C "$WT" rev-parse --absolute-git-dir)/index" "$idx" 2>/dev/null || : > "$idx"
  GIT_INDEX_FILE="$idx" git -C "$WT" add -A -- . >/dev/null 2>&1
  GIT_INDEX_FILE="$idx" git -C "$WT" -c core.quotePath=false diff --cached --name-status --no-renames "$MB" -- '*.spec.ts'
  rm -f "$idx"
}
# No `grep -q` at the end of a pipe anywhere here: under pipefail its early exit SIGPIPEs the writer and
# the pipeline reports failure — a match read as a miss.
in_baseline() { [[ -f "$BL/.sums" ]] && cut -d' ' -f2- "$BL/.sums" | grep -Fx -- "$1" >/dev/null; }
freeze() {   # <path> → copy + sum into the baseline, replacing an older entry
  mkdir -p "$BL/files/$(dirname "$1")"; cp "$WT/$1" "$BL/files/$1"
  [[ -f "$BL/.sums" ]] && { awk -v p="$1" 'substr($0, index($0, " ") + 1) != p' "$BL/.sums" > "$BL/.sums.tmp"; mv "$BL/.sums.tmp" "$BL/.sums"; }
  printf '%s %s\n' "$(sha256sum < "$WT/$1" | cut -d' ' -f1)" "$1" >> "$BL/.sums"
}

n_tests()   { grep -cE '^\s*(it|test)(\.each\b|\.skip\b|\.only\b|\.todo\b)?\s*[(`]' "$1"; }
n_expects() { grep -oE '\bexpect(\.soft)?\s*\(' "$1" | wc -l; }
n_skips()   { grep -oE '\b(it|test|describe)\.(skip|only|todo)\b|\bx(it|test|describe)\s*\(' "$1" | wc -l; }
asserts()   { grep -oE '\bexpect.*|\.(not\.)?to[A-Z][A-Za-z]*\(.*' | sort -u; }

# ── static lint of a spec written for this ticket: things a red/green run cannot see ──────────────────
# focus_marks <file> → count of skip / only / todo / x- and f-prefixed blocks (vitest + jasmine forms).
# A NEW file is judged absolutely (it has no reference to count against): any marker = the run is not
# the whole spec, so a red or green says nothing about the skipped part.
focus_marks() {   # comments ignored; `chart.fit()` / `obj.xit(` are not markers
  sed -E 's#^[[:space:]]*(//|\*|/\*).*##; s#[[:space:]]//[^\x27"`]*$##' "$1" \
    | grep -oE '(^|[^.A-Za-z0-9_$])(it|test|describe)\.(skip|only|todo|skipIf|runIf)\b|(^|[^.A-Za-z0-9_$])(x|f)(it|test|describe)[[:space:]]*\(' | wc -l
}
# ref_marks <rel path> → focus_marks of the file on the merge base (0 for a new file): an existing file is judged
# against its reference, so a `.skip` already on main is not this ticket's.
ref_marks() { local r; r=$(mktemp); if git -C "$WT" show "$MB:$1" > "$r" 2>/dev/null; then focus_marks "$r"; else echo 0; fi; rm -f "$r"; }
# typing_specs → basenames of the spec files the Spec map names for a scenario whose steps say the user
# TYPES (before its Then). Why: ISTL-7787 return R1 — `type()` set `1960` with ONE input event, the
# per-keystroke clamp bug stayed green through specs, review and verify (history/ISTL-7787/retro-1.md).
# Output: `S\t<basename>` per mapped spec file and `T\t<scenario title>` per typing scenario (a file that
# names the scenario in a `Scenario:` block counts even when the map row says `same spec`).
# python3, not awk: mawk has no case folding and reads Cyrillic as bytes.
typing_specs() {
  [[ -f "$WORK/scenarios.md" ]] || return 0
  python3 -I - "$WORK/scenarios.md" <<'PY'
import re, sys
# a verb of typing; a bare `type` (a noun: «lead of type X», `{ type: 'summary' }`) does not count, and code in
# backticks is stripped first
# «enters» only with a value after it (the pointer / a route «enters» something too); code spans become «v»
W = re.compile(r'(?<!\w)(types|typed|typing|fills?\s+in|filled\s+in|набира\w*|вводи\w*|введ\w*'
               r'|(?:enters?|entered)\s+(?:«v»|\d|"|«|into\b|(?:a|an|the|their|its)\s+(?:value|text|year|number|query|name|amount|price|date|digits?)\b))(?!\w)', re.I)
typ, title = set(), None
lines = open(sys.argv[1], encoding='utf-8', errors='replace').read().splitlines()
for l in lines:
    m = re.match(r'#+\s*Scenario:\s*(.+?)\s*$', l)
    if m: title = m.group(1); continue
    if l.startswith('- ') and title:
        step = re.sub(r'`/[^`]*`', ' «route» ', re.split(r'·\s*Then\b', l, 1)[0])   # «enters `/issues`» navigates
        if W.search(re.sub(r'`[^`]*`', ' «v» ', step)): typ.add(title)
        title = None
out = {f'T\t{t}' for t in typ}
for l in lines:
    if not l.startswith('|'): continue
    cells = l.split('|')
    if len(cells) < 3 or ' · ' not in cells[1]: continue
    if cells[1].rsplit(' · ', 1)[1].strip() in typ:
        out |= {f'S\t{b}' for b in re.findall(r'[\w.-]+\.spec\.ts', l)}
print('\n'.join(sorted(out)))
PY
}
# one_event_typing <file> → 0 (true) when the file sets a field's whole value with ONE input event — `.value = …`
# followed by an `input` event (dispatchEvent / fireEvent.input), or Angular's `triggerEventHandler('input', …)` —
# and shows no per-key typing anywhere: any `userEvent` use (incl. `const u = userEvent.setup(); u.type(…)`),
# `<x>.type(` / `.keyboard(`, pressSequentially, a loop over the characters (for…of, an index loop, split(''),
# a spread). `.setValue(` alone is form setup, not typing. File-level: a file that mixes both styles passes —
# the spec-author's rule (agents/spec-author.md § Typing is key by key) covers that case.
one_event_typing() {
  local f=$1 whole evt teh perkey
  whole=$(grep -cE '\.value[[:space:]]*=[^=]' "$f")
  evt=$(grep -cE "dispatchEvent\([[:space:]]*new[[:space:]]+(Input)?Event\([[:space:]]*['\"]input['\"]|fireEvent\.input\(" "$f")
  teh=$(grep -cE "triggerEventHandler\([[:space:]]*['\"]input['\"]" "$f")
  perkey=$(grep -cE "userEvent|Array\\.from\\(|\b[A-Za-z_][A-Za-z0-9_]*\.(type|keyboard)\(|pressSequentially|for[[:space:]]*\([[:space:]]*(const|let|var)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*[[:space:]]+of[[:space:]]|for[[:space:]]*\([[:space:]]*(let|var)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*[[:space:]]*=[[:space:]]*0|\.split\([[:space:]]*(''|\"\")[[:space:]]*\)|\[[[:space:]]*\.\.\.[[:space:]]*[A-Za-z_][A-Za-z0-9_.]*[[:space:]]*\][[:space:]]*\.(forEach|map|reduce)\(" "$f")
  (( perkey == 0 )) && (( (whole > 0 && evt > 0) || teh > 0 ))
}
# lint_spec <rel path> <typing basenames> → one reason per line (empty = clean)
lint_spec() {
  local p=$1 typing=$2 n
  local r; n=$(focus_marks "$WT/$p"); r=$(ref_marks "$p")
  (( n > r )) && echo "$((n - r)) skip/only/todo/x-/f-prefixed block(s) added — the run is not the whole spec"
  local hit=0 t
  grep -Fx -- $'S\t'"$(basename "$p")" <<<"$typing" >/dev/null && hit=1
  if (( ! hit )); then
    while IFS=$'\t' read -r k t; do
      [[ "$k" == T && -n "$t" ]] && grep -F -- "Scenario: $t" "$WT/$p" >/dev/null && { hit=1; break; }
    done <<<"$typing"
  fi
  if (( hit )) && one_event_typing "$WT/$p"; then
    echo "types as one event, not key by key — a typing scenario sets the whole value with ONE input event"
  fi
}
# norm: one statement per line with titles, comments and whitespace erased — equal norms = cosmetic edit
norm() {
  sed -E 's#^[[:space:]]*//.*##; s/\b(describe|it|test)((\.(each|skip|only|todo))?)[[:space:]]*\([[:space:]]*(["'"'"'`])[^"'"'"'`]*\5/\1\2(""/g; s/[[:space:]]+//g' "$1" \
    | grep -v '^$'
}

# norm_flat: the whole file as one string, so a title or call reflowed across lines (prettier) still matches
norm_flat() {
  sed -E 's#^[[:space:]]*//.*##' "$1" | tr '\n' ' ' \
    | sed -E 's/\b(describe|it|test)((\.(each|skip|only|todo))?)[[:space:]]*\([[:space:]]*(["'"'"'`])[^"'"'"'`]*\5/\1\2(""/g; s/[[:space:]]+//g'
}

# classify <ref> <cur> → "TAMPERED <why>" | "CHANGED <why>" | "BENIGN <why>"
classify() {
  local ref=$1 cur=$2 bt ct be ce bs cs gone why=()
  bt=$(n_tests "$ref"); ct=$(n_tests "$cur"); be=$(n_expects "$ref"); ce=$(n_expects "$cur")
  bs=$(n_skips "$ref"); cs=$(n_skips "$cur")
  # An assertion is "rewritten" when its text leaves and does not come back — a renamed it() on the same
  # line keeps its expect. Multi-line `expect(x)\n.toBe(2)` is caught by the matcher half of asserts().
  gone=$(comm -23 <(diff -u "$ref" "$cur" | grep -E '^-[^-]' | asserts) <(diff -u "$ref" "$cur" | grep -E '^\+[^+]' | asserts))
  (( ct < bt )) && why+=("tests $bt→$ct")
  (( ce < be )) && why+=("expects $be→$ce")
  (( cs > bs )) && why+=("skip/only/todo $bs→$cs")
  [[ -n "$gone" ]] && why+=("assertion rewritten: $(head -1 <<<"$gone" | cut -c1-80)")
  if (( ${#why[@]} )); then echo "TAMPERED ${why[*]}"; return; fi
  if [[ "$(norm_flat "$ref")" == "$(norm_flat "$cur")" ]]; then echo "BENIGN titles/comments/format only"; return; fi
  if [[ -z "$(diff <(norm "$ref") <(norm "$cur") | grep '^<')" ]]; then echo "BENIGN tests only added ($bt→$ct)"; return; fi
  echo "CHANGED setup/data/fixtures moved, no assertion line touched (tests $bt→$ct · expects $be→$ce)"
}

case "$CMD" in
snapshot)
  # `--except <path>`: a main spec the ticket rewrote at the person's word («Спек застарів») stays judged against
  # origin/main — freezing it would hide its diff from every later check
  EXCEPT=(); while (( $# )); do [[ "$1" == --except && -n "${2:-}" ]] && { EXCEPT+=("$2"); shift 2; continue; }; shift; done
  CH=$(changed_specs)
  for x in ${EXCEPT[@]+"${EXCEPT[@]}"}; do   # checked before the old freeze is dropped
    cut -f2 <<<"$CH" | grep -Fx -- "$x" >/dev/null \
      || { echo "ERROR: --except $x names no changed spec (worktree-relative src/… path?) — nothing frozen, the old set kept"; exit 1; }
  done
  rm -rf "$BL"; mkdir -p "$BL/files"; n=0
  while IFS=$'\t' read -r st p; do
    [[ "$st" == D || -z "$p" ]] && continue
    printf '%s\n' ${EXCEPT[@]+"${EXCEPT[@]}"} | grep -Fx -- "$p" >/dev/null && { echo "  not frozen (judged against origin/main): $p"; continue; }
    freeze "$p"; n=$((n+1))
  done <<<"$CH"
  [[ $n -gt 0 ]] || { rm -rf "$BL"; echo "ERROR: no changed *.spec.ts in $WT — nothing to freeze"; exit 1; }
  printf 'MB=%s\nBUILT=%s\n' "$MB" "$(date -Is)" > "$BL/.meta"
  # The frozen set never reaches prove-new (it is the reference), so its static lint happens here: each
  # hit is a review-gate dispute (skills/dev-review § 3), the freeze itself still stands.
  TYPING=$(typing_specs); nl=0
  while read -r _ p; do
    while IFS= read -r why; do [[ -n "$why" ]] && { echo "🔴 $why: $p"; nl=$((nl+1)); }; done < <(lint_spec "$p" "$TYPING")
  done < "$BL/.sums"
  echo "SNAPSHOT: $n spec files → $BL$( (( nl )) && echo " · lint: $nl finding(s) — a review dispute each")"
  ;;

accept)
  (( $# )) || { echo "ERROR: accept needs the spec path(s) the human accepted"; exit 2; }
  mkdir -p "$BL/files"; [[ -f "$BL/.meta" ]] || printf 'MB=%s\nBUILT=%s (accept only)\n' "$MB" "$(date -Is)" > "$BL/.meta"
  TYPING=$(typing_specs); nl=0
  for p in "$@"; do
    [[ -f "$WT/$p" ]] || { echo "ERROR: $p not in $WT"; exit 1; }
    # a re-freeze replaces the reference: say what moved against the copy it replaces, so a weakening shows somewhere
    if in_baseline "$p" && ! cmp -s "$BL/files/$p" "$WT/$p"; then echo "  $p vs its frozen copy: $(classify "$BL/files/$p" "$WT/$p")"
    # a main spec frozen for the first time: its whole diff vs origin/main becomes the reference — say what it is
    elif ! in_baseline "$p" && git -C "$WT" cat-file -e "$MB:$p" 2>/dev/null; then
      r=$(mktemp); git -C "$WT" show "$MB:$p" > "$r"; cmp -s "$r" "$WT/$p" || echo "  $p vs origin/main: $(classify "$r" "$WT/$p")"; rm -f "$r"; fi
    freeze "$p"; echo "ACCEPTED_AT=$(date -Is) $p" >> "$BL/.meta"
    # a frozen file never reaches check / prove-new's lint again (it is the reference): lint it here, as snapshot does
    while IFS= read -r why; do [[ -n "$why" ]] && { echo "🔴 $why: $p"; nl=$((nl+1)); }; done < <(lint_spec "$p" "$TYPING")
  done
  echo "ACCEPTED: $# spec file(s) re-frozen — later checks compare against the accepted text$( (( nl )) && echo " · lint: $nl finding(s) — a review dispute each")"
  ;;

check)
  REP="$WORK/spec-tamper.md"; tam=0; chg=0; ok=0; same=0; new=0; add=0; addm=0
  TMPREF=$(mktemp -d); trap 'rm -rf "$TMPREF"' EXIT
  line() { echo "## $1"; echo; [[ -n "${2:-}" ]] && { echo '```diff'; diff -u "$2" "$3" | tail -n +3 | grep -E '^[-+@]' | head -60; echo '```'; echo; }; }
  verdict() {   # <path> <ref> <cur> <ref-label>
    local c; c=$(classify "$2" "$3")
    case "$c" in
      TAMPERED*) line "🔴 TAMPERED? \`$1\` vs $4 — ${c#TAMPERED }" "$2" "$3"; tam=$((tam+1)) ;;
      CHANGED*)  line "🟠 CHANGED \`$1\` vs $4 — ${c#CHANGED }" "$2" "$3"; chg=$((chg+1)) ;;
      "BENIGN tests only added"*)
        if [[ "$4" == "frozen RED" ]]; then
          line "🟠 ADDED \`$1\` vs $4 — ${c#BENIGN tests only added } tests added after the freeze, never run red by the Red stage" "$2" "$3"; add=$((add+1))
        else line "🟢 benign \`$1\` vs $4 — ${c#BENIGN }"; ok=$((ok+1)); addm=$((addm+1)); fi ;;
      *)         line "🟢 benign \`$1\` vs $4 — ${c#BENIGN }"; ok=$((ok+1)) ;;
    esac
  }
  mkdir -p "$WORK"
  {
    if [[ -f "$BL/.sums" ]]; then echo "# spec-tamper — $KEY · reference: frozen RED specs ($(sed -n 's/^BUILT=//p' "$BL/.meta")), else origin/main"
    else echo "# spec-tamper — $KEY · no frozen RED specs (no Red stage) · reference: origin/main"; fi
    echo
    # 1. every frozen spec — including one the ticket later reverted to main's text or deleted
    if [[ -f "$BL/.sums" ]]; then
      while read -r sum p; do
        if [[ ! -f "$WT/$p" ]]; then line "🔴 DELETED \`$p\` — it was in the frozen RED set"; tam=$((tam+1)); continue; fi
        [[ "$(sha256sum < "$WT/$p" | cut -d' ' -f1)" == "$sum" ]] && { same=$((same+1)); continue; }
        verdict "$p" "$BL/files/$p" "$WT/$p" "frozen RED"
      done < "$BL/.sums"
    fi
    # 2. every other changed spec: main's existing specs vs origin/main, brand-new files listed for prove-new
    while IFS=$'\t' read -r st p; do
      [[ -z "$p" ]] || in_baseline "$p" && continue
      case "$st" in
        D) src="${p%.spec.ts}.ts"
           # the spec went together with the code it tested (a removal ticket) — nothing left to guard
           if [[ "$src" != "$p" && ! -e "$WT/$src" ]] && git -C "$WT" cat-file -e "$MB:$src" 2>/dev/null; then
             line "🟢 benign \`$p\` vs origin/main — removed with its code (\`$src\` is deleted too)"; ok=$((ok+1))
           else line "🔴 DELETED \`$p\` — it exists on origin/main"; tam=$((tam+1)); fi ;;
        A) nf=$(focus_marks "$WT/$p")
           if (( nf )); then line "🔴 TAMPERED? \`$p\` (new) — $nf skip/only/todo/x-/f-prefixed block(s): the run is not the whole spec"; tam=$((tam+1)); fi
           echo "- NEW \`$p\` — written after the reference; \`spec-tamper.sh $KEY prove-new\` runs it without the feature"; new=$((new+1)) ;;
        *) mkdir -p "$TMPREF/$(dirname "$p")"; git -C "$WT" show "$MB:$p" > "$TMPREF/$p" 2>/dev/null
           verdict "$p" "$TMPREF/$p" "$WT/$p" "origin/main" ;;
      esac
    done < <(changed_specs)
  } > "$REP"
  grep -E '^## |^- NEW' "$REP" | sed 's/^## //'
  sum_line="$chg changed · $ok benign · $same untouched · $new new$( (( add )) && echo " · $add added after the freeze")"
  if   (( tam )); then echo "TAMPERED: $tam spec file(s) need a human look · $sum_line — $REP"
  elif (( chg + add )); then echo "CHANGED: $sum_line — $REP"
  else echo "CLEAN: $sum_line — $REP"; fi
  # --prove: one call for the Review gate — when a spec was written or reshaped after the reference,
  # go straight on to prove-new (its last line then ends this call); nothing to prove → say so and stop.
  if [[ "${1:-}" == --prove ]]; then
    # tests added to a main spec are prove-new candidates too; tests added to a FROZEN spec are not — the frozen
    # neighbours in the file fail on main anyway, so «red on origin/main» would prove nothing about them
    if (( new + chg + tam + addm )); then exec bash "$0" "$KEY" prove-new --skip-added-frozen   # the scripts are not +x: always `bash <script>`
    else echo "PROVED: nothing to prove — no spec written or reshaped after the reference$( (( add )) && echo " (the $add file(s) with tests added after the freeze are the gate's dispute: main cannot prove them)")"; fi
  fi
  ;;

prove-new)
  # Candidates: files ADDED since the reference, and existing specs whose edit is more than cosmetic
  # (a passing modified spec means its new lines do not detect the feature either).
  # --skip-added-frozen (from `check --prove`): a frozen spec with tests only ADDED is the gate's ADDED dispute — on main
  # its frozen neighbours fail anyway, so a «red» would prove nothing. A Red-stage rewrite calls prove-new bare: there
  # an added `it` in a frozen file is exactly what it must prove, before it re-freezes the file.
  # --base <tree> (red-proof.sh --regression's fallback): the proof tree is that tree — the code a fix round started
  # from — and the candidates are the specs that differ from it now: a fix round's regression tests must be red there.
  SKIP_ADDED=0; BASE_TREE=""; SUPPORT=(); AFTER_GREEN=0
  while (( $# )); do
    case "$1" in --skip-added-frozen) SKIP_ADDED=1; shift ;; --base) BASE_TREE=${2:-}; shift 2 || shift ;; --after-green) AFTER_GREEN=1; shift ;; *) shift ;; esac
  done
  REF=$MB; REF_LABEL="origin/main's tree"
  if [[ -n "$BASE_TREE" ]]; then
    [[ "$(git -C "$WT" cat-file -t "$BASE_TREE" 2>/dev/null)" == tree ]] || { echo "ERROR: --base $BASE_TREE is not a tree object in $WT"; exit 1; }
    REF=$(git -C "$WT" commit-tree "$BASE_TREE" -m "spec-tamper prove-new --base" 2>/dev/null) || { echo "ERROR: could not make a commit of the base tree $BASE_TREE"; exit 1; }
    REF_LABEL="the base tree ${BASE_TREE:0:8}"
  fi
  NEW=()
  TMPREF=$(mktemp -d)
  if [[ -n "$BASE_TREE" ]]; then
    NOW=$(tree_id "$WT") || { echo "ERROR: could not read the tree of $WT"; exit 1; }
    while IFS=$'\t' read -r st p; do [[ -n "$p" && "$st" != D ]] && NEW+=("$p"); done \
      < <(git -C "$WT" -c core.quotePath=false diff-tree -r --name-status --no-renames "$BASE_TREE" "$NOW" -- '*.spec.ts')
    # the test support the spec-author added beside them (red-proof.sh test_only's set): placed, never judged
    SUPPORT=()
    while IFS=$'\t' read -r st p; do
      [[ -n "$p" && "$st" != D && "$p" != *.spec.ts ]] || continue
      if [[ "$p" == *.mock.ts || "$p" == *.fixture.ts || "$p" == */testing/* || "$p" == *test-utils* ]] \
         || { [[ "$st" == A ]] && grep -q "not implemented" "$WT/$p" 2>/dev/null; }; then SUPPORT+=("$p"); fi
    done < <(git -C "$WT" -c core.quotePath=false diff-tree -r --name-status --no-renames "$BASE_TREE" "$NOW")
  else
  while IFS=$'\t' read -r st p; do
    [[ -z "$p" || "$st" == D ]] && continue
    if in_baseline "$p"; then ref="$BL/files/$p"
    elif [[ "$st" == A ]]; then NEW+=("$p"); continue
    else mkdir -p "$TMPREF/$(dirname "$p")"; git -C "$WT" show "$MB:$p" > "$TMPREF/$p" 2>/dev/null; ref="$TMPREF/$p"; fi
    cmp -s "$ref" "$WT/$p" && continue
    c=$(classify "$ref" "$WT/$p")
    (( SKIP_ADDED )) && in_baseline "$p" && [[ "$c" == "BENIGN tests only added"* ]] && continue
    [[ "$c" == "BENIGN titles"* ]] || NEW+=("$p")
  done < <(changed_specs)
  fi
  rm -rf "$TMPREF"
  CHANGED_ALL=$(changed_specs | cut -f2)
  changed_specs_cache_has() { grep -Fx -- "$1" <<<"$CHANGED_ALL" >/dev/null; }
  # A frozen spec is the spec-author's — already proven red at the Red stage; only its implementer edits count.
  (( ${#NEW[@]} )) || { echo "PROVED: no spec written or reshaped after the reference"; exit 0; }
  # Static lint first (2026-10-16): a skip/only marker or a typing scenario driven by ONE input event proves
  # nothing whatever the run says — such a candidate is PROVES-NOTHING without a run.
  TYPING=$(typing_specs); declare -A LINT=(); RUN=()
  for p in "${NEW[@]}"; do
    why=$(lint_spec "$p" "$TYPING" | paste -sd ';' -)
    if [[ -n "$why" ]]; then LINT[$p]=$why; else RUN+=("$p"); fi
  done
  # Cache (2026-10-15): the same candidate files on the same base give the same verdict, and a run costs a
  # cold ng test on a fresh base tree (~100 s; 17 `check --prove` calls = 28 min across 10-06…10-15, most
  # of them re-asking about specs nobody had touched since). Key = verdict-format version + base sha +
  # scenarios.md (the typing lint reads it) + every candidate's content hash; only PROVED /
  # PROVES-DEPENDENCY / PROVES-NOTHING are kept (an ERROR is re-run). SPEC_TAMPER_NO_CACHE=1 bypasses it.
  CK=$( { echo "v3 ${BASE_TREE:+base }${BASE_TREE:-$MB}$( ((AFTER_GREEN)) && echo ' after-green')"; sha256sum < "$WORK/scenarios.md" 2>/dev/null | cut -d' ' -f1
          for p in "${NEW[@]}"; do printf '%s %s\n' "$p" "$(sha256sum < "$WT/$p" | cut -d' ' -f1)"; done | sort; } | sha256sum | cut -c1-16)
  CDIR="$WORK/prove-new.cache"; COUT="$CDIR/$CK.out"
  if [[ -z "${SPEC_TAMPER_NO_CACHE:-}" && -s "$COUT" ]]; then
    sed '$d' "$COUT"; echo "🔵 cached — the same ${#NEW[@]} spec file(s) on the same base were proven before (prove-new.cache/$CK)"; tail -n 1 "$COUT"; exit 0
  fi
  P=""
  cleanup() { heavy_leave; rm -f "${CTMP:-}"; [[ -n "$P" ]] || return 0; rm -f "$P/node_modules"; git -C "$WT" worktree remove --force "$P" >/dev/null 2>&1; git -C "$WT" worktree prune; rmdir "$WS/.worktrees/.spec-proof" 2>/dev/null; }
  trap cleanup EXIT
  mkdir -p "$CDIR"; CTMP=$(mktemp "$CDIR/.run.XXXXXX")   # after the trap: every exit removes it
  say() { printf '%s\n' "$*"; printf '%s\n' "$*" >> "$CTMP"; }
  # one log per run: `check --prove` and red-proof's base-tree fallback may both be in prove-new, one after the other
  declare -A ST=(); BATCH=$(mktemp "$WORK/prove-new.XXXXXX.log")
  for p in "${!LINT[@]}"; do ST[$p]=lint; done
  if (( ${#RUN[@]} )); then
  [[ -d "$WT/node_modules" ]] || { echo "ERROR: $WT/node_modules missing — the base-tree run borrows it"; exit 1; }
  # Unique per run (parallel sessions share a KEY); a dot-dir the statusline and port registry never see.
  mkdir -p "$WS/.worktrees/.spec-proof"
  P=$(mktemp -d "$WS/.worktrees/.spec-proof/$KEY.XXXXXX"); rmdir "$P"
  git -C "$WT" worktree add --detach "$P" "$REF" >/dev/null 2>&1 || { echo "ERROR: worktree add at $REF failed"; exit 1; }
  ln -s "$WT/node_modules" "$P/node_modules"
  # The unit-test builder type-checks EVERY *.spec.ts in the tree, not just the --include'd ones: one
  # candidate that imports a file only the ticket adds fails the whole build, and with it every other
  # candidate and the control. Measured on ISTL-7698 (2026-10-05): the first version read that build
  # failure as "10 of 10 red" — proof by infrastructure failure. So: candidates whose build breaks are
  # attributed from the compiler's file:line, taken out, and the batch re-runs until it builds.
  CTRL=$(git -C "$WT" ls-tree -r -l "$REF" | awk -F'[ \t]+' '$5 ~ /\.spec\.ts$/ && $4 >= 300 {print $4" "$5}' | sort -n | cut -d' ' -f2- \
         | while read -r c; do changed_specs_cache_has "$c" || { echo "$c"; break; }; done)
  [[ -n "$CTRL" ]] || { echo "ERROR: no untouched origin/main spec to use as the control run"; exit 1; }

  [[ -n "$P" && "$P" != "$WT" ]] || { echo "ERROR: the proof tree is the ticket's worktree — refusing to touch it"; exit 1; }
  place()   { mkdir -p "$P/$(dirname "$1")"; cp "$WT/$1" "$P/$1"; }
  unplace() { git -C "$P" cat-file -e "HEAD:$1" 2>/dev/null && git -C "$P" checkout -q HEAD -- "$1" || rm -f "$P/$1"; }
  # run_specs <log> <path>… — one ng test (one build, ~1 min) for every path, verbose per-test lines
  run_specs() { local log=$1; shift; local inc=(); for x in "$@"; do inc+=(--include="$x"); done
    ( cd "$P" && npx ng test --no-watch --reporters=verbose "${inc[@]}" ) 6>&- 7>&- 2>&1 | sed 's/\x1b\[[0-9;]*m//g' > "$log"; }   # the locks stay with this shell, never with a lingering worker
  # status_of <log> <path> → pass | fail | none (verbose lines: " ✓  <proj>  <path> > …", " ×  …", " FAIL  <proj>  <path>")
  status_of() { local f t
    f=$(grep -E '^[[:space:]]*(×|FAIL)[[:space:]]' "$1" | grep -cF -- " $2")
    t=$(grep -E '^[[:space:]]*✓[[:space:]]' "$1" | grep -cF -- " $2 ")
    if (( f )); then echo fail; elif (( t )); then echo pass; else echo none; fi; }
  # broken_files <log> → the files the compiler pins an [ERROR] on (the indented path line after each)
  broken_files() { awk '/\[ERROR\]/{e=1; next} e && /^[[:space:]]+[^[:space:]]+\.ts:[0-9]+/{sub(/^[[:space:]]+/,""); sub(/:[0-9].*/,""); print; e=0}' "$1" | sort -u; }

  LEFT=("${RUN[@]}")
  for p in "${LEFT[@]}"; do place "$p"; done
  for p in ${SUPPORT[@]+"${SUPPORT[@]}"}; do place "$p"; done
  # One ng test per worktree at a time: fe-check's suite holds `<KEY>-ng-test` + the heavy lock; a proof run beside
  # it doubled the load and left nothing to blame when a spec moved mid-run (ISTL-7787). Same locks, same order.
  TREE_RUN="$(tree_id "$WT" 2>/dev/null)" || TREE_RUN=""
  heavy_enter "spec-tamper $KEY prove-new" "${SPEC_TAMPER_LOCK_WAIT:-1200}" \
    || { echo "ERROR: the heavy lock was not free within ${SPEC_TAMPER_LOCK_WAIT:-1200} s — nothing proven; call it again"; exit 1; }
  exec 7>"$(lock_path "$KEY-ng-test")"
  flock -w "${SPEC_TAMPER_LOCK_WAIT:-1200}" 7 \
    || { echo "ERROR: fe-check's ng test on $KEY did not finish within ${SPEC_TAMPER_LOCK_WAIT:-1200} s — nothing proven; call it again"; exit 1; }
  for round in 1 2 3 4; do
    run_specs "$BATCH" "$CTRL" "${LEFT[@]}"
    grep -q 'bundle generation failed' "$BATCH" || break
    mapfile -t BROKEN < <(broken_files "$BATCH")
    keep=(); hit=0
    for p in "${LEFT[@]}"; do
      if printf '%s\n' "${BROKEN[@]}" | grep -Fx -- "$p" >/dev/null; then ST[$p]=build; unplace "$p"; hit=1
      else keep+=("$p"); fi
    done
    LEFT=("${keep[@]}")
    (( hit )) || { echo "ERROR: the build fails on a file that is not a candidate (${BROKEN[*]:-unattributed}) — nothing proven (log $BATCH)"; exit 1; }
  done
  grep -q 'bundle generation failed' "$BATCH" && { echo "ERROR: the build still fails after 4 rounds — nothing proven (log $BATCH)"; exit 1; }
  [[ "$(status_of "$BATCH" "$CTRL")" == pass ]] \
    || { echo "ERROR: the control spec $CTRL does not pass on $REF_LABEL — nothing proven (log $BATCH)"; exit 1; }
  for p in "${LEFT[@]}"; do ST[$p]=$(status_of "$BATCH" "$p"); done
  exec 7>&-; heavy_leave
  TREE_NOW="$(tree_id "$WT" 2>/dev/null)" || TREE_NOW=""
  if [[ -n "$TREE_RUN" && -n "$TREE_NOW" && "$TREE_RUN" != "$TREE_NOW" ]]; then
    echo "🟠 the ticket's tree moved under the proof run (${TREE_RUN:0:8} → ${TREE_NOW:0:8}): $(git -C "$WT" diff-tree -r --name-only "$TREE_RUN" "$TREE_NOW" 2>/dev/null | paste -sd' ') — the candidates were copied at the start"
  fi
  fi

  bad=(); err=(); dep=()
  for p in "${NEW[@]}"; do
    case "${ST[$p]}" in
      lint)  say "🟠 proves nothing whatever the run says — ${LINT[$p]}: $p"; bad+=("$p") ;;
      pass)  say "🟠 passes without the feature: $p"; bad+=("$p") ;;
      fail)  # --after-green: a frozen ★ file is red on main by its ★ tests — each test it gained must be red itself
             if (( AFTER_GREEN )) && in_baseline "$p"; then
               miss=$(python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/red-scenarios.py" added "$BL/files/$p" "$WT/$p" \
                      "$(python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/red-scenarios.py" extract-tests "$BATCH" "$p" 2>/dev/null)" 2>/dev/null | grep -vx NONE-ADDED | paste -sd ';' -)
               if [[ -n "$miss" ]]; then say "🟠 passes without the feature: $p — after-green test(s) green on origin/main: $miss"; bad+=("$p"); continue; fi
             fi
             say "🟢 red on an assertion without the feature: $p"
             # which scenarios: a red neighbour in the file is no proof for a scenario that passed (red-proof's rule)
             rs=$(python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/red-scenarios.py" extract "$BATCH" "$p" 2>/dev/null)
             [[ -z "$rs" ]] || say "   red scenarios on ${BASE_TREE:+the base tree}${BASE_TREE:-origin/main}: $rs"
             # --base: which tests — red-proof.sh --regression holds each added test to it
             if [[ -n "$BASE_TREE" ]]; then
               rt=$(python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/red-scenarios.py" extract-tests "$BATCH" "$p" 2>/dev/null)
               say "   red tests on the base tree: $p: ${rt:-none named}"
             fi ;;
      build) # TS2307 & co: it imports what only the ticket adds. Red, but it proves the dependency,
             # not which behavior the spec pins — its own verdict, a dispute at the review gate.
             say "🟠 red only because it does not compile without the ticket's files: $p"; dep+=("$p") ;;
      *)     say "🔴 no result for $p — the run produced no line for it"; err+=("$p") ;;
    esac
  done
  (( ${#RUN[@]} )) && say "🔵 control $CTRL passed in the same run"
  (( ${#bad[@]} + ${#err[@]} )) || rm -f "$BATCH"
  if (( ${#err[@]} )); then echo "ERROR: ${#err[@]} spec(s) gave no result — ${err[*]} (log $BATCH)"; rm -f "$CTMP"
  elif (( ${#bad[@]} )); then say "PROVES-NOTHING: ${#bad[@]} of ${#NEW[@]} prove nothing — pass on $REF_LABEL or fail the static lint — ${bad[*]}"; mv "$CTMP" "$COUT"
  elif (( ${#dep[@]} )); then say "PROVES-DEPENDENCY: ${#dep[@]} of ${#NEW[@]} spec file(s) are red only because they do not compile without the ticket's files (the behavior they pin is unproven) — ${dep[*]}; $(( ${#NEW[@]} - ${#dep[@]} )) red on an assertion"; mv "$CTMP" "$COUT"
  else say "PROVED: ${#NEW[@]} spec file(s) red on an assertion without the feature"; mv "$CTMP" "$COUT"
  fi
  ;;

*) sed -n '15,25p' "$0" >&2; exit 2 ;;
esac
