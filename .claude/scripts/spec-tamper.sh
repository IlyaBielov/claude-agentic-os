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
# Reference per spec file: the frozen RED copy when the certify step froze one, else its origin/main
# version. So a ticket whose Specs step was skipped still gets its EXISTING specs guarded — the most
# common tamper is relaxing a spec that was already on main because the change turned it red.
#
# Usage:
#   spec-tamper.sh <KEY> snapshot          freeze every *.spec.ts the ticket changed (vs merge-base origin/main,
#                                          untracked included) into work/<KEY>/specs.red/ — certify gate
#   spec-tamper.sh <KEY> accept <path>…    re-freeze those files after the HUMAN accepted the change at a gate
#   spec-tamper.sh <KEY> check [--prove]   every changed spec vs its reference → work/<KEY>/spec-tamper.md;
#                                          --prove then runs prove-new itself when it listed a NEW / CHANGED /
#                                          TAMPERED? file (one call for the Implement gate, run in parallel
#                                          with fe-check — different trees)
#   spec-tamper.sh <KEY> prove-new         specs written after the reference run on a detached origin/main tree,
#                                          in one batch beside an untouched main spec that must pass (control)
# Last line: SNAPSHOT: · ACCEPTED: · CLEAN: · CHANGED: · TAMPERED: · PROVED: · PROVES-NOTHING: · ERROR:
#   TAMPERED  a spec deleted, fewer tests / expects, a new skip/only/todo/x-prefix, an assertion rewritten
#   CHANGED   setup, data or fixtures moved without touching an assertion line — can still weaken a spec
#   benign    titles renamed, comments, whitespace, or tests only ADDED — reported, never asked about
# Each verdict asks for a human look; none claims intent.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/ws.sh"

KEY=${1:-}; CMD=${2:-}
[[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ && -n "$CMD" ]] || { sed -n '15,21p' "$0" >&2; exit 2; }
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
  rm -rf "$BL"; mkdir -p "$BL/files"; n=0
  while IFS=$'\t' read -r st p; do
    [[ "$st" == D || -z "$p" ]] && continue
    freeze "$p"; n=$((n+1))
  done < <(changed_specs)
  [[ $n -gt 0 ]] || { rm -rf "$BL"; echo "ERROR: no changed *.spec.ts in $WT — nothing to freeze"; exit 1; }
  printf 'MB=%s\nBUILT=%s\n' "$MB" "$(date -Is)" > "$BL/.meta"
  echo "SNAPSHOT: $n spec files → $BL"
  ;;

accept)
  (( $# )) || { echo "ERROR: accept needs the spec path(s) the human accepted"; exit 2; }
  mkdir -p "$BL/files"; [[ -f "$BL/.meta" ]] || printf 'MB=%s\nBUILT=%s (accept only)\n' "$MB" "$(date -Is)" > "$BL/.meta"
  for p in "$@"; do
    [[ -f "$WT/$p" ]] || { echo "ERROR: $p not in $WT"; exit 1; }
    freeze "$p"; echo "ACCEPTED_AT=$(date -Is) $p" >> "$BL/.meta"
  done
  echo "ACCEPTED: $# spec file(s) re-frozen — later checks compare against the accepted text"
  ;;

check)
  REP="$WORK/spec-tamper.md"; tam=0; chg=0; ok=0; same=0; new=0
  TMPREF=$(mktemp -d); trap 'rm -rf "$TMPREF"' EXIT
  line() { echo "## $1"; echo; [[ -n "${2:-}" ]] && { echo '```diff'; diff -u "$2" "$3" | tail -n +3 | grep -E '^[-+@]' | head -60; echo '```'; echo; }; }
  verdict() {   # <path> <ref> <cur> <ref-label>
    local c; c=$(classify "$2" "$3")
    case "$c" in
      TAMPERED*) line "🔴 TAMPERED? \`$1\` vs $4 — ${c#TAMPERED }" "$2" "$3"; tam=$((tam+1)) ;;
      CHANGED*)  line "🟠 CHANGED \`$1\` vs $4 — ${c#CHANGED }" "$2" "$3"; chg=$((chg+1)) ;;
      *)         line "🟢 benign \`$1\` vs $4 — ${c#BENIGN }"; ok=$((ok+1)) ;;
    esac
  }
  mkdir -p "$WORK"
  {
    if [[ -f "$BL/.sums" ]]; then echo "# spec-tamper — $KEY · reference: frozen RED specs ($(sed -n 's/^BUILT=//p' "$BL/.meta")), else origin/main"
    else echo "# spec-tamper — $KEY · no frozen RED specs (Specs step skipped) · reference: origin/main"; fi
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
        D) line "🔴 DELETED \`$p\` — it exists on origin/main"; tam=$((tam+1)) ;;
        A) echo "- NEW \`$p\` — written after the reference; \`spec-tamper.sh $KEY prove-new\` runs it without the feature"; new=$((new+1)) ;;
        *) mkdir -p "$TMPREF/$(dirname "$p")"; git -C "$WT" show "$MB:$p" > "$TMPREF/$p" 2>/dev/null
           verdict "$p" "$TMPREF/$p" "$WT/$p" "origin/main" ;;
      esac
    done < <(changed_specs)
  } > "$REP"
  grep -E '^## |^- NEW' "$REP" | sed 's/^## //'
  sum_line="$chg changed · $ok benign · $same untouched · $new new"
  if   (( tam )); then echo "TAMPERED: $tam spec file(s) need a human look · $sum_line — $REP"
  elif (( chg )); then echo "CHANGED: $sum_line — $REP"
  else echo "CLEAN: $sum_line — $REP"; fi
  # --prove: one call for the Implement gate — when a spec was written or reshaped after the reference,
  # go straight on to prove-new (its last line then ends this call); nothing to prove → say so and stop.
  if [[ "${1:-}" == --prove ]]; then
    if (( new + chg + tam )); then exec bash "$0" "$KEY" prove-new   # the scripts are not +x: always `bash <script>`
    else echo "PROVED: nothing to prove — no spec written or reshaped after the reference"; fi
  fi
  ;;

prove-new)
  # Candidates: files ADDED since the reference, and existing specs whose edit is more than cosmetic
  # (a passing modified spec means its new lines do not detect the feature either).
  NEW=()
  TMPREF=$(mktemp -d)
  while IFS=$'\t' read -r st p; do
    [[ -z "$p" || "$st" == D ]] && continue
    if in_baseline "$p"; then ref="$BL/files/$p"
    elif [[ "$st" == A ]]; then NEW+=("$p"); continue
    else mkdir -p "$TMPREF/$(dirname "$p")"; git -C "$WT" show "$MB:$p" > "$TMPREF/$p" 2>/dev/null; ref="$TMPREF/$p"; fi
    cmp -s "$ref" "$WT/$p" && continue
    [[ "$(classify "$ref" "$WT/$p")" == "BENIGN titles"* ]] || NEW+=("$p")
  done < <(changed_specs)
  rm -rf "$TMPREF"
  CHANGED_ALL=$(changed_specs | cut -f2)
  changed_specs_cache_has() { grep -Fx -- "$1" <<<"$CHANGED_ALL" >/dev/null; }
  # A frozen spec is the spec-author's — already proven red at certify; only its implementer edits count.
  (( ${#NEW[@]} )) || { echo "PROVED: no spec written or reshaped after the reference"; exit 0; }
  # Cache (2026-10-15): the same candidate files on the same base give the same verdict, and a run costs a
  # cold ng test on a fresh base tree (~100 s; 17 `check --prove` calls = 28 min across 10-06…10-15, most
  # of them re-asking about specs nobody had touched since). Key = base sha + every candidate's content
  # hash; only PROVED / PROVES-NOTHING are kept (an ERROR is re-run). SPEC_TAMPER_NO_CACHE=1 bypasses it.
  CK=$( { echo "$MB"; for p in "${NEW[@]}"; do printf '%s %s\n' "$p" "$(sha256sum < "$WT/$p" | cut -d' ' -f1)"; done | sort; } | sha256sum | cut -c1-16)
  CDIR="$WORK/prove-new.cache"; COUT="$CDIR/$CK.out"
  if [[ -z "${SPEC_TAMPER_NO_CACHE:-}" && -s "$COUT" ]]; then
    sed '$d' "$COUT"; echo "🔵 cached — the same ${#NEW[@]} spec file(s) on the same base were proven before (prove-new.cache/$CK)"; tail -n 1 "$COUT"; exit 0
  fi
  [[ -d "$WT/node_modules" ]] || { echo "ERROR: $WT/node_modules missing — the base-tree run borrows it"; exit 1; }
  # Unique per run (parallel sessions share a KEY); a dot-dir the statusline and port registry never see.
  mkdir -p "$WS/.worktrees/.spec-proof"
  P=$(mktemp -d "$WS/.worktrees/.spec-proof/$KEY.XXXXXX"); rmdir "$P"
  cleanup() { rm -f "${CTMP:-}" "$P/node_modules"; git -C "$WT" worktree remove --force "$P" >/dev/null 2>&1; git -C "$WT" worktree prune; rmdir "$WS/.worktrees/.spec-proof" 2>/dev/null; }
  trap cleanup EXIT
  mkdir -p "$CDIR"; CTMP=$(mktemp "$CDIR/.run.XXXXXX")   # after the trap: every exit removes it
  say() { printf '%s\n' "$*"; printf '%s\n' "$*" >> "$CTMP"; }
  git -C "$WT" worktree add --detach "$P" "$MB" >/dev/null 2>&1 || { echo "ERROR: worktree add at $MB failed"; exit 1; }
  ln -s "$WT/node_modules" "$P/node_modules"
  # The unit-test builder type-checks EVERY *.spec.ts in the tree, not just the --include'd ones: one
  # candidate that imports a file only the ticket adds fails the whole build, and with it every other
  # candidate and the control. Measured on ISTL-7698 (2026-10-05): the first version read that build
  # failure as "10 of 10 red" — proof by infrastructure failure. So: candidates whose build breaks are
  # attributed from the compiler's file:line, taken out, and the batch re-runs until it builds.
  CTRL=$(git -C "$WT" ls-tree -r -l "$MB" | awk -F'[ \t]+' '$5 ~ /\.spec\.ts$/ && $4 >= 300 {print $4" "$5}' | sort -n | cut -d' ' -f2- \
         | while read -r c; do changed_specs_cache_has "$c" || { echo "$c"; break; }; done)
  [[ -n "$CTRL" ]] || { echo "ERROR: no untouched origin/main spec to use as the control run"; exit 1; }

  place()   { mkdir -p "$P/$(dirname "$1")"; cp "$WT/$1" "$P/$1"; }
  unplace() { git -C "$P" cat-file -e "HEAD:$1" 2>/dev/null && git -C "$P" checkout -q HEAD -- "$1" || rm -f "$P/$1"; }
  # run_specs <log> <path>… — one ng test (one build, ~1 min) for every path, verbose per-test lines
  run_specs() { local log=$1; shift; local inc=(); for x in "$@"; do inc+=(--include="$x"); done
    ( cd "$P" && npx ng test --no-watch --reporters=verbose "${inc[@]}" ) 2>&1 | sed 's/\x1b\[[0-9;]*m//g' > "$log"; }
  # status_of <log> <path> → pass | fail | none (verbose lines: " ✓  <proj>  <path> > …", " ×  …", " FAIL  <proj>  <path>")
  status_of() { local f t
    f=$(grep -E '^[[:space:]]*(×|FAIL)[[:space:]]' "$1" | grep -cF -- " $2")
    t=$(grep -E '^[[:space:]]*✓[[:space:]]' "$1" | grep -cF -- " $2 ")
    if (( f )); then echo fail; elif (( t )); then echo pass; else echo none; fi; }
  # broken_files <log> → the files the compiler pins an [ERROR] on (the indented path line after each)
  broken_files() { awk '/\[ERROR\]/{e=1; next} e && /^[[:space:]]+[^[:space:]]+\.ts:[0-9]+/{sub(/^[[:space:]]+/,""); sub(/:[0-9].*/,""); print; e=0}' "$1" | sort -u; }

  declare -A ST=(); LEFT=("${NEW[@]}"); BATCH="$WORK/prove-new.log"
  for p in "${LEFT[@]}"; do place "$p"; done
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
    || { echo "ERROR: the control spec $CTRL does not pass on origin/main's tree — nothing proven (log $BATCH)"; exit 1; }
  for p in "${LEFT[@]}"; do ST[$p]=$(status_of "$BATCH" "$p"); done

  bad=(); err=()
  for p in "${NEW[@]}"; do
    case "${ST[$p]}" in
      pass)  say "🟠 passes without the feature: $p"; bad+=("$p") ;;
      fail)  say "🟢 red on an assertion without the feature: $p" ;;
      build) # TS2307 & co: it imports what only the ticket adds. Red, but it proves the dependency,
             # not which behavior the spec pins — the frozen RED run or the reviewer judges that.
             say "🟢 red — does not compile without the ticket's files: $p" ;;
      *)     say "🔴 no result for $p — the run produced no line for it"; err+=("$p") ;;
    esac
  done
  say "🔵 control $CTRL passed in the same run"
  (( ${#bad[@]} + ${#err[@]} )) || rm -f "$BATCH"
  if (( ${#err[@]} )); then echo "ERROR: ${#err[@]} spec(s) gave no result — ${err[*]} (log $BATCH)"; rm -f "$CTMP"
  elif (( ${#bad[@]} )); then say "PROVES-NOTHING: ${#bad[@]} of ${#NEW[@]} pass on origin/main's tree — ${bad[*]}"; mv "$CTMP" "$COUT"
  else
    nb=0; for p in "${NEW[@]}"; do [[ "${ST[$p]}" == build ]] && nb=$((nb+1)); done
    say "PROVED: ${#NEW[@]} spec file(s) red without the feature — $(( ${#NEW[@]} - nb )) on an assertion, $nb only because they do not compile without the ticket's files"; mv "$CTMP" "$COUT"
  fi
  ;;

*) sed -n '15,21p' "$0" >&2; exit 2 ;;
esac
