# lib/git-branch.sh — ticket-branch helpers shared by worktree-setup.sh, git-context.sh and merge-to-dev.sh.
# Source it; it defines functions only. Inputs are passed explicitly; classify_branches reports through
# CB_* variables (documented below). Safe under `set -Eeuo pipefail` + an ERR trap: no unguarded failure.
#
#   base_refs <repo>           → BR_DEF (origin/HEAD, else main) · BR_DEV (WORKTREE_DEV_BRANCH, else dev), bare names
#   shipped_counts <dir> <def> <dev> [rev] → SC_AHEAD · SC_NOT_IN_DEV · SC_SHIPPED (some commits already in dev)
#   key_branch_re <KEY>        → ERE: KEY as a whole segment of a branch name   ((^|/)KEY(-|$))
#   key_msg_re <KEY>           → ERE: KEY as a whole token in commit text / PR titles
#                                (ISTL-123 never matches ISTL-1234, PRDT-36 never PRDT-360)
#   key_heads <repo> <KEY>     → origin branch names carrying KEY under any prefix (ls-remote = remote truth);
#                                returns 1 when origin cannot be reached (an empty answer is NOT "no branch")
#   main_has_key <repo> <main-ref> <KEY> → 0 when main already carries a non-merge commit naming KEY
#   branch_state <repo> <main-ref> <KEY> <ref> → "<live|partial|released>\t<why>" (rules below)
#   released_ref <repo> <main-ref> <KEY> <ref> → 0 when branch_state says released
#   branch_taken <repo> <name> → 0 when a local or origin branch of that name exists
#   free_branch_name <repo> <KEY> <slug> → first unused feature/<KEY>-<slug>[-N]
#   slug_norm <text>           → lowercase, [a-z0-9-] only, ≤45 chars (both scripts name branches with it)
#   merge_subject_branch <subject> → branch name recovered from a merge subject (local or GitHub form)
#   classify_branches <repo> <KEY> <main> <dev> <slug> <worktree> <pick> <new>
#                              → THE branch decision. git-context.sh writes it into git.md, worktree-setup.sh
#                                executes it, so the report and the worktree agree by construction.
#
# ── branch_state: where a ref's work stands relative to MAIN (dev never decides released-ness) ──
#   released  every patch of the ref is already in main: no commits of its own while main carries the KEY
#             (empty-released) · cherry shows no '+' (patch-equivalent: rebase/cherry-pick release) ·
#             its whole diff equals one KEY commit main gained since the fork (squash release).
#   partial   the ref has patches main lacks AND evidence that some of its work already reached main:
#             cherry shows both '-' and '+' (cherry-partial) · or main gained a KEY commit the ref does
#             not contain (main-moved: a squash/hotfix landed after the fork, then the branch went on) ·
#             or main true-merged the branch and it then got more commits (released-extended: the fork
#             point sits off main's first-parent line).
#             A follow-up branch cut from main AFTER a release is NOT partial — the released commits are
#             its ancestors. "Partial" is relative to MAIN only: some commits in DEV and some not is the
#             normal mid-life ticket (merged, then a fix on top) and stays live → CONTINUE.
#   live      everything else, incl. a fresh branch with no commits while main has no KEY commit.
#
# ── classify_branches: decision order (first match wins) ──
#   0. fetch: ONE ls-remote of main + dev + the KEY's heads (remote truth — a stale refs/remotes/origin/x never
#      counts); ONE fetch of them, skipped when every tip already equals its refs/remotes/origin/* ref.
#      Candidates = origin heads (newest first) + local-only branches.
#      ls-remote or the main fetch failing → ERROR (offline): no branch decision without remote truth
#      (never a NEW from a stale view). <main> = <dev> → ERROR (base-is-dev): dev is never a base.
#   1. <worktree> exists → CONTINUE its branch (the earlier decision stands); a <pick>/<new> that
#      contradicts it → ERROR (worktree-conflict) instead of being silently ignored.
#   2. <pick> and <new> both set → ERROR (pick-and-new).
#   3. <pick> (WORKTREE_BRANCH) = an existing candidate, any state → CONTINUE it; = the resurrectable
#      deleted branch → RESURRECT; anything else → ERROR (bad-pick). A pick that CARRIES DEV HISTORY
#      (see dev-history below) → ERROR (dev-history): continuing it would put dev into a feature.
#   4. <new> (WORKTREE_NEW_BRANCH=1) → NEW feature/<KEY>-<slug>[-N] from origin/<main> — the explicit
#      opt-out, honoured the same way whatever exists (the base is STILL origin/main, never dev).
#   4b. an open candidate carries dev history → NEEDS-DECISION (dev-history). The only way on is
#      WORKTREE_NEW_BRANCH=1 (fresh from origin/main, port the diff by hand) or a WORKTREE_BRANCH pick of
#      ANOTHER, clean candidate; the tainted branch is never continued.
#   5. >1 open (live+partial) candidate → NEEDS-DECISION (multiple-branches). Never auto-picked.
#   6. exactly 1 partial, 0 live → NEEDS-DECISION (partial-release): continue it (WORKTREE_BRANCH) or
#      cut fresh (WORKTREE_NEW_BRANCH=1) — the user picks.
#   7. exactly 1 live → CONTINUE it.
#   8. no open candidate: the KEY's latest merge ON dev (first-parent, subject names a KEY branch, tip not
#      on dev's own line — so a resurrected branch can never sit on a dev commit) → its 2nd parent is
#      the shipped tip. Tip state
#      live → RESURRECT the branch there (cutting from main would lose the shipped work); partial →
#      NEEDS-DECISION (partial-release); released → fall through. Same rule whether or not released
#      branches still exist on origin. A live/partial tip that carries dev history → NEEDS-DECISION
#      (dev-history) instead: resurrecting it would recreate a feature with dev inside.
#      dev's first-parent line unreadable → no resurrect at all (unknown is never "safe").
#   9. NEW feature/<KEY>-<slug>[-N] from origin/<main> (why: released · main-commits · fresh).
#
# ── dev-history: a ref "carries dev" when any commit of origin/<main>..<ref> sits on dev's FIRST-PARENT
#   line — a commit made on dev itself, or a feature→dev merge commit. A feature's own commits never sit
#   there (dev takes features as --no-ff 2nd parents), so a hit means dev was merged INTO the branch
#   (forbidden: "dev never flows into a feature"). Unknown (rev-list failed) counts as carrying.
#
#   CB_DECISION  CONTINUE | RESURRECT | NEW | NEEDS-DECISION | ERROR
#   CB_REASON    worktree | pick | live | resurrect | opt-out | released | main-commits | fresh |
#                multiple-branches | partial-release | dev-history | worktree-conflict | pick-and-new |
#                bad-pick | offline | base-is-dev
#   CB_BRANCH    the branch acted on (NEEDS-DECISION: the newest open candidate)
#   CB_REF       what to attach/cut from: candidate ref · resurrect tip sha · origin/<main>
#   CB_CANDS     array "name\tref\tstate\twhy", newest first (ref = origin/<name> when on origin)
#   CB_REMOTES   array of the KEY's origin heads · CB_MAIN_REF · CB_DEV_REF ("" when dev is absent)
#   CB_MAIN_HAS_KEY 0|1 · CB_RES_NAME · CB_RES_TIP · CB_RES_STATE · CB_FETCH_OK 0|1 (origin reached + main fetched)
#   CB_DEVHIST   array of candidate names that carry dev history · CB_RES_DEVHIST 0|1 (the resurrect tip)
#   CB_MSG       one human line for ERROR

. "$(dirname "${BASH_SOURCE[0]}")/ff-refs.sh"   # git_fetch (locked) · ff_local_refs — after every fetch below

# base_refs <repo> → BR_DEF (the default branch, origin/HEAD, else main) · BR_DEV (the integration branch,
# WORKTREE_DEV_BRANCH, else dev) — both bare names. One definition for git-context, worktree-setup, freshness.
base_refs() {
  BR_DEF="$(git -C "$1" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
  BR_DEF="${BR_DEF:-main}"
  BR_DEV="${WORKTREE_DEV_BRANCH:-dev}"; BR_DEV="${BR_DEV#origin/}"
}

# shipped_counts <dir> <def> <dev> [<rev>] → SC_AHEAD (commits of origin/<def>..<rev>) · SC_NOT_IN_DEV (of those, not in
# origin/<dev>) · SC_SHIPPED 1 when some are already in dev. THE rule: a shipped branch is mid-life — behind main is
# expected, it is never rebased (worktree-setup.sh, freshness.sh). Always returns 0.
shipped_counts() {
  local rev="${4:-HEAD}"
  SC_AHEAD="$(git -C "$1" rev-list --count "origin/$2..$rev" 2>/dev/null || echo 0)"; SC_NOT_IN_DEV="$SC_AHEAD"; SC_SHIPPED=0
  if [ "$SC_AHEAD" != "0" ] && git -C "$1" rev-parse --verify --quiet "origin/$3" >/dev/null 2>&1; then
    SC_NOT_IN_DEV="$(git -C "$1" rev-list --count "origin/$2..$rev" --not "origin/$3" 2>/dev/null || echo "$SC_AHEAD")"
    [ "$SC_NOT_IN_DEV" -lt "$SC_AHEAD" ] && SC_SHIPPED=1
  fi
  return 0
}

key_branch_re() { printf '(^|/)%s(-|$)' "$1"; }
key_msg_re()    { printf '(^|[^A-Za-z0-9])%s([^0-9]|$)' "$1"; }

key_heads() {
  local out
  out="$(git -C "$1" ls-remote --heads origin "*$2*" 2>/dev/null)" || return 1
  [ -n "$out" ] || return 0
  sed 's#^[0-9a-f]*[[:space:]]*refs/heads/##' <<<"$out" | grep -E "$(key_branch_re "$2")" | sort -u || true
}

# _carries_dev <repo> <main-ref> <ref> <dev-first-parent-list> <list-ok 0|1> → 0 carries (or unknown), 1 clean
_carries_dev() {
  local own n
  [ "$5" = "1" ] || return 0
  own="$(git -C "$1" rev-list "$2..$3" 2>/dev/null)" || return 0
  [ -n "$own" ] || return 1
  n="$(grep -cxF -f <(printf '%s\n' "$4") <<<"$own" || true)"
  [ "$n" = "0" ] && return 1
  return 0
}

main_has_key() {
  [ -n "$(git -C "$1" log "$2" -E --grep="$(key_msg_re "$3")" --regexp-ignore-case --no-merges --format=%h -1 2>/dev/null || true)" ]
}

_patch_id() { git patch-id --stable 2>/dev/null | cut -d' ' -f1 || true; }

branch_state() {
  local repo="$1" main="$2" key="$3" ref="$4" kre ahead cherry plus minus late mb pid c fp n
  kre="$(key_msg_re "$key")"
  ahead="$(git -C "$repo" rev-list --count "$main..$ref" 2>/dev/null || echo 0)"
  if [ "$ahead" = "0" ]; then
    if main_has_key "$repo" "$main" "$key"; then printf 'released\tempty-released\n'; else printf 'live\tempty-fresh\n'; fi
    return 0
  fi
  cherry="$(git -C "$repo" cherry "$main" "$ref" 2>/dev/null || true)"
  plus="$(grep -c '^+' <<<"$cherry" || true)"; minus="$(grep -c '^-' <<<"$cherry" || true)"
  if [ "${plus:-0}" = "0" ]; then printf 'released\tpatch-equivalent\n'; return 0; fi
  late="$(git -C "$repo" log "$ref..$main" -E --grep="$kre" --regexp-ignore-case --no-merges --format=%H -20 2>/dev/null || true)"
  if [ -n "$late" ]; then
    mb="$(git -C "$repo" merge-base "$main" "$ref" 2>/dev/null || true)"
    if [ -n "$mb" ]; then
      pid="$(git -C "$repo" diff "$mb" "$ref" 2>/dev/null | _patch_id)" || pid=""
      for c in $late; do
        [ -n "$pid" ] && [ "$(git -C "$repo" show --format= "$c" 2>/dev/null | _patch_id)" = "$pid" ] \
          && { printf 'released\tsquash\n'; return 0; }
      done
    fi
    printf 'partial\tmain-moved\n'; return 0
  fi
  if [ "${minus:-0}" != "0" ]; then printf 'partial\tcherry-partial\n'; return 0; fi
  # released-extended: main merged this branch (the fork point is NOT on main's own first-parent line,
  # so main reached it through a merge) and the branch then got more commits. A follow-up cut from main
  # forks ON that line and stays live. When in doubt the user picks — never a silent continue.
  mb="$(git -C "$repo" merge-base "$main" "$ref" 2>/dev/null || true)"
  # rev-list into a variable first: a FAILED rev-list is "unknown", never "not on the line" (count 0) —
  # unknown concludes nothing. grep -c on a here-string: no pipe, so no SIGPIPE under pipefail.
  if [ -n "$mb" ] && main_has_key "$repo" "$main" "$key"; then
    fp="$(git -C "$repo" rev-list --first-parent "$main" 2>/dev/null)" || fp=""
    if [ -n "$fp" ]; then
      n="$(grep -cxF -- "$mb" <<<"$fp" || true)"
      [ "$n" = "0" ] && { printf 'partial\treleased-extended\n'; return 0; }
    fi
  fi
  printf 'live\tunreleased\n'
}

released_ref() { [ "$(branch_state "$@" | cut -f1)" = "released" ]; }

branch_taken() {
  git -C "$1" show-ref --verify --quiet "refs/heads/$2" \
    || git -C "$1" show-ref --verify --quiet "refs/remotes/origin/$2"
}

free_branch_name() {
  local repo="$1" base="feature/$2-$3" n=2
  branch_taken "$repo" "$base" || { printf '%s' "$base"; return 0; }
  while branch_taken "$repo" "$base-$n"; do n=$((n + 1)); done
  printf '%s' "$base-$n"
}

slug_norm() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g' | cut -c1-45 | sed -E 's/-+$//' || true
}

# ticket_slug <ticket.md> <KEY> — the branch topic: up to 5 words of the ticket's title, stop words
# dropped; '' while ticket.md does not exist yet. git-context.sh and worktree-setup.sh both name
# branches with it, so a slug left out of the setup command comes out the same.
ticket_slug() {
  local title
  title="$(sed -n "s/^# $2 — //p" "$1" 2>/dev/null | head -1 || true)"
  slug_norm "$(printf '%s' "$title" | tr '[:upper:]' '[:lower:]' \
    | sed -E 's/\[[^]]*\]//g; s/[^a-z0-9]+/-/g; s/^-+|-+$//g' \
    | tr '-' '\n' | grep -vxE 'the|a|an|and|or|for|to|in|on|of|with|fe|ui' | head -5 | paste -sd- - || true)"
}

merge_subject_branch() {
  local s="$1" b=""
  case "$s" in
    "Merge branch '"*)               b="${s#Merge branch \'}"; b="${b%%\'*}" ;;
    "Merge pull request "*from\ */*) b="${s#*from }"; b="${b#*/}"; b="${b%% *}" ;;
    "Merge remote-tracking branch '"*) b="${s#Merge remote-tracking branch \'}"; b="${b%%\'*}"; b="${b#origin/}" ;;
  esac
  printf '%s' "$b"
}

classify_branches() {
  local repo="$1" key="$2" main="$3" dev="$4" slug="$5" wt="$6" pick="$7" new="$8"
  local kbre kmre b n r st line cur merge_sha heads devfp="" devfp_ok=0 tainted_open=() clean_open=()
  local open=() live=() partial=() refspecs=() names=()
  kbre="$(key_branch_re "$key")"; kmre="$(key_msg_re "$key")"
  CB_DECISION=""; CB_REASON=""; CB_BRANCH=""; CB_REF=""; CB_MSG=""; CB_CANDS=(); CB_REMOTES=(); CB_DEVHIST=()
  CB_RES_NAME=""; CB_RES_TIP=""; CB_RES_STATE=""; CB_RES_DEVHIST=0; CB_FETCH_OK=1; CB_MAIN_HAS_KEY=0
  CB_MAIN_REF="origin/$main"; CB_DEV_REF="origin/$dev"
  _cb_set() { CB_DECISION="$1"; CB_REASON="$2"; CB_BRANCH="$3"; CB_REF="$4"; }

  if [ "$main" = "$dev" ]; then
    _cb_set ERROR base-is-dev "" ""; CB_MSG="the integration branch (WORKTREE_DEV_BRANCH='$dev') is the base '$main' — an integration branch is never a base; fix WORKTREE_DEV_BRANCH"
    return 0
  fi
  # 0 — remote truth + at most ONE fetch (dev or a KEY head missing on origin must not cost main). An unreachable
  # origin is an ERROR, never "no branch" → NEW: the decision needs remote truth. ONE ls-remote answers both the
  # KEY's heads and main / dev's tips; the fetch runs only when one of them differs from refs/remotes/origin/*
  # (2026-11-05: git-context and worktree-setup each fetched the same refs a minute apart, ~1–3 s apiece).
  local lsr need=0 sha ref
  if ! lsr="$(git -C "$repo" ls-remote --heads origin "$main" "$dev" "*$key*" 2>/dev/null)"; then
    CB_FETCH_OK=0; _cb_set ERROR offline "" ""
    CB_MSG="cannot reach origin — no branch decision without remote truth (check network / VPN / access, then re-run)"
    return 0
  fi
  heads="$(sed 's#^[0-9a-f]*[[:space:]]*refs/heads/##' <<<"$lsr" | grep -E "$kbre" | sort -u || true)"
  if [ -n "$heads" ]; then mapfile -t CB_REMOTES <<<"$heads"; fi
  while read -r sha ref; do
    b="${ref#refs/heads/}"
    { [ "$b" = "$main" ] || [ "$b" = "$dev" ] || grep -qE "$kbre" <<<"$b"; } || continue
    [ "$(git -C "$repo" rev-parse -q --verify "refs/remotes/origin/$b" 2>/dev/null)" = "$sha" ] || need=1
  done <<<"$lsr"
  grep -qE "[[:space:]]refs/heads/$main\$" <<<"$lsr" || need=1   # origin/main absent from the answer: let fetch say why
  for b in ${CB_REMOTES[@]+"${CB_REMOTES[@]}"}; do [ -n "$b" ] && refspecs+=("+refs/heads/$b:refs/remotes/origin/$b"); done
  if [ "$need" = "1" ] && ! git_fetch "$repo" origin "$main" "$dev" ${refspecs[@]+"${refspecs[@]}"} --quiet 2>/dev/null; then
    git_fetch "$repo" origin "$main" --quiet 2>/dev/null || CB_FETCH_OK=0
    git_fetch "$repo" origin "$dev" ${refspecs[@]+"${refspecs[@]}"} --quiet 2>/dev/null || true
  fi
  ff_local_refs "$repo" "$main" "$dev" >/dev/null   # the local base branches follow the fetch (lib/ff-refs.sh)
  if [ "$CB_FETCH_OK" != "1" ]; then
    _cb_set ERROR offline "" ""
    CB_MSG="cannot fetch origin/$main — no branch decision against a stale main (check network / VPN / access, then re-run)"
    return 0
  fi
  git -C "$repo" rev-parse --verify --quiet "$CB_DEV_REF" >/dev/null 2>&1 || CB_DEV_REF=""
  main_has_key "$repo" "$CB_MAIN_REF" "$key" && CB_MAIN_HAS_KEY=1
  # dev's first-parent line, read ONCE (into a variable: a failed rev-list is "unknown", not "empty").
  # No dev on origin → nothing can carry dev history.
  if [ -n "$CB_DEV_REF" ]; then
    devfp="$(git -C "$repo" rev-list --first-parent "$CB_DEV_REF" 2>/dev/null)" && [ -n "$devfp" ] && devfp_ok=1 || devfp_ok=0
  fi

  # candidates: origin heads newest-first, then local-only branches (newest-first); one row per NAME
  while IFS= read -r n; do [ -n "$n" ] && names+=("$n"$'\t'"origin/$n"); done < <(
    for b in ${CB_REMOTES[@]+"${CB_REMOTES[@]}"}; do
      [ -n "$b" ] && git -C "$repo" for-each-ref --format='%(committerdate:unix) %(refname:short)' "refs/remotes/origin/$b" 2>/dev/null
    done | sort -rn | sed 's#^[0-9]* origin/##' || true)
  while IFS= read -r n; do
    [ -n "$n" ] || continue
    [ "${#CB_REMOTES[@]}" -gt 0 ] && [ "$(grep -cFx -- "$n" <<<"$(printf '%s\n' "${CB_REMOTES[@]}")" || true)" != "0" ] && continue
    names+=("$n"$'\t'"$n")
  done < <(git -C "$repo" for-each-ref --sort=-committerdate --format='%(refname:short)' refs/heads 2>/dev/null | grep -E "$kbre" || true)
  for line in "${names[@]}"; do
    n="${line%%$'\t'*}"; r="${line##*$'\t'}"
    st="$(branch_state "$repo" "$CB_MAIN_REF" "$key" "$r")"
    CB_CANDS+=("$n"$'\t'"$r"$'\t'"$st")
    if [ -n "$CB_DEV_REF" ] && _carries_dev "$repo" "$CB_MAIN_REF" "$r" "$devfp" "$devfp_ok"; then CB_DEVHIST+=("$n"); fi
    case "${st%%$'\t'*}" in live) live+=("$n"$'\t'"$r"); open+=("$n"$'\t'"$r") ;; partial) partial+=("$n"$'\t'"$r"); open+=("$n"$'\t'"$r") ;; esac
  done

  # resurrect candidate: the KEY's latest merge made ON dev (first-parent chain only), whose subject names
  # a branch of this KEY — its 2nd parent is the feature tip that shipped. Both guards exist so a
  # "Merge branch 'dev' into feature/<KEY>…" commit (dev-into-feature, forbidden but in old history)
  # can never yield a tip that is a dev commit: no branch is ever created on dev's line.
  if [ -n "$CB_DEV_REF" ] && [ "$devfp_ok" = "1" ]; then
    merge_sha="$(git -C "$repo" log --first-parent --merges --format='%H' -E --grep="$kmre" -1 "$CB_DEV_REF" 2>/dev/null || true)"
    if [ -n "$merge_sha" ]; then
      CB_RES_NAME="$(merge_subject_branch "$(git -C "$repo" log -1 --format=%s "$merge_sha" 2>/dev/null || true)")"
      CB_RES_TIP="$(git -C "$repo" rev-parse --verify --quiet "$merge_sha^2" 2>/dev/null || true)"
      if [ -n "$CB_RES_TIP" ] && [[ "$CB_RES_NAME" =~ $kbre ]] \
         && [ "$(grep -cxF -- "$CB_RES_TIP" <<<"$devfp" || true)" = "0" ]; then
        CB_RES_STATE="$(branch_state "$repo" "$CB_MAIN_REF" "$key" "$CB_RES_TIP" | cut -f1)"
        _carries_dev "$repo" "$CB_MAIN_REF" "$CB_RES_TIP" "$devfp" "$devfp_ok" && CB_RES_DEVHIST=1
        # keep the shipped name unless a local branch already holds it; the TIP is what matters
        git -C "$repo" show-ref --verify --quiet "refs/heads/$CB_RES_NAME" \
          && CB_RES_NAME="$(free_branch_name "$repo" "$key" "$slug")"
      else
        CB_RES_TIP=""; CB_RES_NAME=""
      fi
    fi
  fi

  _cb_is_devhist() { local d; for d in ${CB_DEVHIST[@]+"${CB_DEVHIST[@]}"}; do [ "$d" = "$1" ] && return 0; done; return 1; }
  _cb_ref_of() { local l; for l in "${CB_CANDS[@]}"; do [ "${l%%$'\t'*}" = "$1" ] && { l="${l#*$'\t'}"; printf '%s' "${l%%$'\t'*}"; return 0; }; done; return 1; }

  # 1 — an existing worktree is the decision already taken
  if [ -n "$wt" ] && [ -e "$wt" ]; then
    cur="$(git -C "$wt" branch --show-current 2>/dev/null || true)"; cur="${cur:-?}"
    if [ -n "$new" ] || { [ -n "$pick" ] && [ "$pick" != "$cur" ]; }; then
      _cb_set ERROR worktree-conflict "$cur" ""
      CB_MSG="the worktree $wt already exists on '$cur' — WORKTREE_BRANCH / WORKTREE_NEW_BRANCH cannot apply to it"
    else
      _cb_set CONTINUE worktree "$cur" "$cur"
    fi
    return 0
  fi
  # 2/3/4 — the human's explicit answers
  if [ -n "$pick" ] && [ -n "$new" ]; then
    _cb_set ERROR pick-and-new "" ""; CB_MSG="WORKTREE_BRANCH and WORKTREE_NEW_BRANCH are exclusive — set one"; return 0
  fi
  if [ -n "$pick" ]; then
    if r="$(_cb_ref_of "$pick")"; then
      if _cb_is_devhist "$pick"; then
        _cb_set ERROR dev-history "$pick" ""
        CB_MSG="WORKTREE_BRANCH='$pick' carries dev history (dev was merged into it) — continuing it would put dev into a feature; cut fresh with WORKTREE_NEW_BRANCH=1 and port the diff by hand"
      else _cb_set CONTINUE pick "$pick" "$r"; fi
    elif [ -n "$CB_RES_TIP" ] && [ "$pick" = "$CB_RES_NAME" ] && [ "$CB_RES_STATE" != "released" ]; then
      if [ "$CB_RES_DEVHIST" = "1" ]; then
        _cb_set ERROR dev-history "$pick" ""
        CB_MSG="WORKTREE_BRANCH='$pick' would be resurrected at a tip that carries dev history (dev was merged into it) — that puts dev into a feature; cut fresh with WORKTREE_NEW_BRANCH=1 and port the diff by hand"
      else _cb_set RESURRECT pick "$pick" "$CB_RES_TIP"; fi
    else
      _cb_set ERROR bad-pick "$pick" ""; CB_MSG="WORKTREE_BRANCH='$pick' is not one of $key's existing branches"
    fi
    return 0
  fi
  if [ -n "$new" ]; then _cb_set NEW opt-out "$(free_branch_name "$repo" "$key" "$slug")" "$CB_MAIN_REF"; return 0; fi
  # 4b — an open branch that already carries dev is never continued automatically
  for line in ${open[@]+"${open[@]}"}; do
    if _cb_is_devhist "${line%%$'\t'*}"; then tainted_open+=("$line"); else clean_open+=("$line"); fi
  done
  if [ "${#tainted_open[@]}" -gt 0 ]; then
    _cb_set NEEDS-DECISION dev-history "${tainted_open[0]%%$'\t'*}" "${tainted_open[0]##*$'\t'}"; return 0
  fi
  # 5/6/7 — what exists decides
  if [ "${#open[@]}" -gt 1 ]; then _cb_set NEEDS-DECISION multiple-branches "${open[0]%%$'\t'*}" "${open[0]##*$'\t'}"; return 0; fi
  if [ "${#partial[@]}" -eq 1 ] && [ "${#live[@]}" -eq 0 ]; then
    _cb_set NEEDS-DECISION partial-release "${partial[0]%%$'\t'*}" "${partial[0]##*$'\t'}"; return 0
  fi
  if [ "${#live[@]}" -eq 1 ]; then _cb_set CONTINUE live "${live[0]%%$'\t'*}" "${live[0]##*$'\t'}"; return 0; fi
  # 8 — shipped to dev on a branch origin no longer has
  if [ "$CB_RES_DEVHIST" = "1" ] && { [ "$CB_RES_STATE" = "live" ] || [ "$CB_RES_STATE" = "partial" ]; }; then
    _cb_set NEEDS-DECISION dev-history "$CB_RES_NAME" "$CB_RES_TIP"; return 0
  fi
  case "$CB_RES_STATE" in
    live)    _cb_set RESURRECT resurrect "$CB_RES_NAME" "$CB_RES_TIP"; return 0 ;;
    partial) _cb_set NEEDS-DECISION partial-release "$CB_RES_NAME" "$CB_RES_TIP"; return 0 ;;
  esac
  # 9 — a new branch, always from origin/<main>
  if [ "${#CB_CANDS[@]}" -gt 0 ] || [ "$CB_RES_STATE" = "released" ]; then st=released
  elif [ "$CB_MAIN_HAS_KEY" = "1" ]; then st=main-commits
  else st=fresh; fi
  _cb_set NEW "$st" "$(free_branch_name "$repo" "$key" "$slug")" "$CB_MAIN_REF"
  return 0
}
