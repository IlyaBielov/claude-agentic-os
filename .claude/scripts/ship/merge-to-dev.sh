#!/usr/bin/env bash
# merge-to-dev.sh <KEY | feature-branch> [--push | --verify] [--continue | --abandon] [--skip-tests] [--dev <branch>]
#                 [--take-feature <path|@list>]... [--take-dev <path|@list>]... [--resolve <path>=<file>]...
#                 [--rm <path|@list>]... [--apply <path>=<file>]...
# merge-to-dev.sh <KEY | feature-branch> --format-dev <path|@list>... [--push]
# merge-to-dev.sh <KEY | feature-branch> --pr-state
# merge-to-dev.sh <KEY> --smoke | --smoke-record (stdin) | --smoke-close      the dev smoke after the merge (lib/dev-smoke.sh)
#
# Professional, SAFE feature→dev merge for the Agentic OS. Merges are the project's chronic pain
# point (dev-side *-old renames, dependency/lock-file migrations, AB-duplicated cards), so this tool
# is deliberately SMART about conflicts — but only auto-resolves the provably-mechanical ones.
#
#   ── STRONG RULE: ONLY feature INTO dev. NEVER dev into a feature; NEVER rebase feature onto dev.
#      No code path mutates the feature branch — direction is structurally guaranteed.
#   ── Merges with AGGRESSIVE RENAME DETECTION so dev-side renames (lead-details → lead-details-old,
#      lead-comps → lead-comps-old, …) are followed AUTOMATICALLY by git. Git still verifies content;
#      we never guess a rename target by hand.
#   ── AUTO-RESOLVES ONLY: the ROOT package-lock.json (nested/yarn/pnpm locks stop as human conflicts) — regenerated from the (cleanly-merged) package.json via
#      `npm install --package-lock-only`, never hand-merged. That's the one recurring mechanical case.
#   ── EVERYTHING ELSE conflicting (content, package.json manifest, rename/modify-delete git couldn't
#      follow) → CATEGORIZE + PINPOINT + show the hunks + STOP (exit 3). Never auto-resolves a semantic
#      conflict, never picks a side, never touches the feature branch. The human decides.
#   ── ISOLATED: computed in a throwaway DETACHED worktree at origin/dev; the user's main checkout and
#      the feature branch are never checked out, moved, or dirtied.
#   ── Real git decides mergeability, NOT GitHub (its "CONFLICTING" is frequently a stale cache).
#   ── dev only ever receives a feature→dev MERGE COMMIT. A feature already contained in dev has nothing
#      to merge: the script says so and stops — it never lands a standalone commit on dev (a change that
#      must reach dev goes on the feature branch and is re-merged). Everything a human decides goes INTO
#      the merge commit: --take-feature / --take-dev / --resolve / --rm settle conflicted paths, --apply
#      corrects a cleanly-merged path, --push --continue folds hand fixes in after a red verify.
#      ONE exception (2026-10-07, user-approved): --format-dev repairs formatting the KEY's own pushed
#      merge left behind — prettier only, only paths that merge commit touched, one `style` commit.
#   ── THE MERGE IS THE INTEGRATION POINT, SO IT IS VERIFIED BEFORE IT IS PUSHED (2026-09-10, user
#      rule). A main-based feature never ran dev's test suite: pr-ci does not dispatch while GitHub
#      thinks the PR is CONFLICTING, and the ticket worktree's suite is main's (308 specs), not
#      dev's (780+). So `--push` builds the merge commit, then runs `tsc` + eslint on the files the
#      merge changed + `npm run test:ci` + `ng build` (dev config; the only step that type-checks templates,
#      L-117) ON THE MERGED TREE (what dev-ci runs after the push) and
#      pushes only when green. The lint step joined 2026-10-07: the ISTL-7700 merge edited dev-side
#      specs while resolving and left prettier errors that turned dev-ci's lint job red.
#      Red → the merge worktree is KEPT at .worktrees/.merge/<KEY>/ (exit 4) so the failures are
#      fixed IN THE MERGE COMMIT — `--push --continue` folds the working-tree fixes into that same
#      merge commit (amend keeps both parents, so GitHub still marks the PR merged), re-verifies and
#      pushes. Never a fix commit on the feature branch, never a second branch: the feature branch
#      stays untouched (STRONG RULE above) and dev receives ONE merge commit that is green.
#      `--abandon` drops the kept worktree; `--skip-tests` is the documented escape hatch (say why).
#      Deps for the merged tree: a hardlink clone from the shared deps store .worktrees/.deps/
#      (lib/deps-store.sh); a lock no worktree holds yet is `npm ci --force`'d once and stored.
#   ── WHAT THE GATE NEEDS, PRINTED (2026-10-15 — every /dev-merge run dug these out by hand):
#      after a push, the PR's state from GitHub as one `PR #<n> MERGED <at> <url>` line plus the
#      `RECORD: merge done: …` text for state.md (gh polled ≤ MERGE_PR_WAIT s, default 30 — GitHub marks a PR
#      merged a few seconds after the push; gh missing or offline → a line, never a failure). `--pr-state`
#      prints the same line on its own. `--smoke` (os-rebuild step 6) is the phase after `PR #<n> MERGED`: it waits for
#      dev to deploy a build newer than the merge commit (≤ 15 min, then `SKIPPED (deploy pending)`), checks the
#      bundle / the merge's new assets / the FE-IMPACT hosts and opens `## dev-smoke` for ONE verify agent
#      (mode dev-smoke) to drive the ★ rows on dev; `--smoke-close` counts it (FAILED → fix-list round
#      `from dev-smoke`). It builds and pushes nothing — callable on any already-merged ticket. On a conflict stop (exit 3) every file that needs a human is
#      exported to .worktrees/.merge/<KEY>.conflicts/<path>.{base,dev,feature,merged,hunks} with a one-line
#      summary per file (hunks, conflicted lines, a rename / delete on either side), so the conflict
#      selector is built from files instead of `git show :1:/:2:/:3:` by hand. A clean run, a push and
#      --abandon drop that dir.
#   ── PARALLEL-SAFE: a per-KEY flock serializes runs on one ticket (all modes build its merge
#      worktree); the deps store takes its own per-lock flock. Different tickets merge concurrently.
#
# Default = DRY-RUN (analyze + report). `--verify` = dry-run + build the merge + run the merged-tree
# checks, no push (the worktree is kept, green or red, so `--push --continue` can ship it without a
# rebuild). `--push` performs the merge (with the safe auto-resolves), verifies, pushes dev.
# Exit: 0 clean/auto-resolvable(dry) · green(--verify) · pushed(--push) · 2 usage · 3 NEEDS-DECISION
#       · 4 RED MERGED TREE (merge worktree kept — fix in place, `--verify --continue`, the Merge gate again, then `--push --continue`)
#       · 5 DEPS FAILED — node_modules for the merged tree could not be installed (npm ci / no lock);
#         nothing was verified or pushed, the merge worktree is kept — fix npm, then `--push --continue`.
set -uo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/../lib/ws.sh"
. "$SDIR/../lib/git-branch.sh"
. "$SDIR/../lib/deps-store.sh"
. "$SDIR/../lib/lint-tools.sh"
. "$SDIR/../lib/heavy.sh"
ROOT="$(ws_root)"
LOCK_NAMES='package-lock.json npm-shrinkwrap.json yarn.lock pnpm-lock.yaml'
CONFLICT_RE='^(<{7} |={7}$|>{7} )'   # real conflict markers only — the repo legitimately has ======= lines

die()  { echo "ERROR: $*" >&2; exit 2; }
stop() { echo; echo "🟠 NEEDS-DECISION: $*" >&2; exit 3; }

# ── Args ──────────────────────────────────────────────────────────────────────────────────────
# --take-feature <path>  (repeatable): HUMAN-APPROVED per-file resolution — take the FEATURE side
#   wholesale for that exact conflicting path. This is the sanctioned channel for a content
#   conflict the user has already decided on; the script still stops on anything not listed.
# --take-dev <path>  (repeatable): the MIRROR of --take-feature — take the DEV side wholesale for
#   that exact conflicting path. The case it exists for: a main-based sweep (formatting/lint) meeting
#   a dev that has moved on in the same files. Taking the feature side there would REVERT dev's newer
#   logic, so dev wins the file and the sweep simply does not reach it. Same contract: human-approved,
#   per-path, and the script still stops on anything not listed.
# --resolve <path>=<file>  (repeatable): HUMAN-APPROVED per-file resolution — replace that exact
#   conflicting path with the fully-resolved content in <file> (for unions neither side has
#   wholesale, e.g. both-sides-added guards on one route). Same contract as --take-feature: the
#   resolution was decided WITH the user; the script still stops on anything not listed.
#
# --rm <path>  (repeatable): HUMAN-APPROVED per-file resolution — DELETE that exact conflicting path in
#   the merge (the modify/delete case where the agreed outcome is "the file goes": dev deleted/moved it
#   and the feature's edit is ported elsewhere or dropped). Same contract: listed paths only.
#   Both are kept in work/<KEY>/merge/ with the dev / feature blobs they were decided against, and a later
#   build re-applies them without the flag while both blobs are unchanged (L-038); a moved side → stops again.
# --apply <path>=<file>  (repeatable): HUMAN-APPROVED content for a path that merged WITHOUT a conflict
#   but whose auto-union is semantically wrong (e.g. both sides registered the same route). The file's
#   content replaces that path INSIDE the merge commit (clean merge → amended in; conflicted merge →
#   staged before the commit). Never a separate commit; refused when the feature is already in dev.
# --format-dev <path>  (repeatable): the feature is ALREADY merged and its merge commit left these
#   paths failing prettier (dev-ci lint red). Runs prettier --write on them in a detached worktree at
#   origin/dev; every path must be one that merge commit changed, and the result must touch nothing
#   else and pass eslint. Dry-run shows the diff; --push lands ONE `[KEY] style(merge)` commit on dev.
#
# LIST FORM: --take-dev, --take-feature, --rm and --format-dev also accept `@<file>` — a newline-separated list of
#   repo-relative paths (blank lines and `#` comments ignored). A sweep-scale merge decides hundreds
#   of paths by one rule, and 300 repeated flags on a command line is how a typo silently drops one.
ARG=""; DO_SMOKE=""; DO_PRSTATE=0; DO_PUSH=0; DO_VERIFY=0; DO_CONTINUE=0; DO_ABANDON=0; SKIP_TESTS=0; DEV="dev"; TAKE_FEATURE=(); TAKE_DEV=(); RESOLVE_PATHS=(); RESOLVE_FILES=(); RM_PATHS=(); APPLY_PATHS=(); APPLY_FILES=(); FORMAT_PATHS=()

# read_list <@file|path> — echo one path per line (expands the @file form)
read_list() {
  case "$1" in
    @*) local lf="${1#@}"; [ -f "$lf" ] || die "no such list file: $lf"
        grep -vE '^\s*(#|$)' "$lf" | sed -E 's/^\s+|\s+$//g' ;;
    *)  printf '%s\n' "$1" ;;
  esac
}

# Copy human-approved contents over paths in the merge worktree and stage them — called on BOTH merge
# paths (clean → amended into the merge commit; conflicted → staged before it is committed), so an
# --apply is never silently ignored. There is no other path: an already-contained feature refuses --apply.
apply_provided() {
  [ "${#APPLY_PATHS[@]}" -gt 0 ] || return 0
  echo "→ applying human-approved contents (--apply): ${APPLY_PATHS[*]}"
  local i f af
  for i in "${!APPLY_PATHS[@]}"; do
    f="${APPLY_PATHS[$i]}"; af="${APPLY_FILES[$i]}"
    [ -s "$af" ] || stop "provided content for $f is EMPTY ($af) — a truncated extraction, not a decision. Re-extract and re-run."
    ! grep -qE "$CONFLICT_RE" "$af" 2>/dev/null || stop "conflict markers present in the provided content for $f ($af) — resolve with the user."
    # a path the merge DELETED (one side removed it, the other still uses it) is restored from the approved content (L-100)
    [ -e "$SCRATCH/$f" ] || git -C "$REPO" cat-file -e "origin/$DEV:$f" 2>/dev/null || git -C "$REPO" cat-file -e "origin/$FEATURE:$f" 2>/dev/null \
      || stop "--apply target is in neither $DEV nor $FEATURE: $f — check the path."
    mkdir -p "$SCRATCH/$(dirname "$f")"
    cp "$af" "$SCRATCH/$f" 2>/dev/null && git -C "$SCRATCH" add -- "$f" 2>/dev/null \
      || stop "could not apply the provided content to $f — resolve with the user."
  done
}

while [ $# -gt 0 ]; do
  case "$1" in
    --push) DO_PUSH=1 ;;
    --pr-state) DO_PRSTATE=1 ;;
    --smoke) DO_SMOKE=open ;;
    --smoke-record) DO_SMOKE=record ;;
    --smoke-close) DO_SMOKE=close ;;
    --verify) DO_VERIFY=1 ;;
    --continue) DO_CONTINUE=1 ;;
    --abandon) DO_ABANDON=1 ;;
    --skip-tests) SKIP_TESTS=1 ;;
    --dev)  shift; DEV="${1:-}"; [ -n "$DEV" ] || die "--dev needs a branch name" ;;
    --rm) shift; [ -n "${1:-}" ] || die "--rm needs a repo-relative path or @list-file"
          while IFS= read -r p; do [ -n "$p" ] && RM_PATHS+=("$p"); done < <(read_list "$1") ;;
    --format-dev) shift; [ -n "${1:-}" ] || die "--format-dev needs a repo-relative path or @list-file"
                  while IFS= read -r p; do [ -n "$p" ] && FORMAT_PATHS+=("$p"); done < <(read_list "$1") ;;
    --apply) shift; [[ "${1:-}" == *=* ]] || die "--apply needs <repo-relative-path>=<content-file>"
             AP="${1%%=*}"; AF="${1#*=}"
             [ -n "$AP" ] && [ -n "$AF" ] || die "--apply needs <repo-relative-path>=<content-file>"
             [ -f "$AF" ] || die "--apply: no such file: $AF"
             APPLY_PATHS+=("$AP"); APPLY_FILES+=("$AF") ;;
    --take-feature) shift; [ -n "${1:-}" ] || die "--take-feature needs a repo-relative path or @list-file"
                    while IFS= read -r p; do [ -n "$p" ] && TAKE_FEATURE+=("$p"); done < <(read_list "$1") ;;
    --take-dev) shift; [ -n "${1:-}" ] || die "--take-dev needs a repo-relative path or @list-file"
                while IFS= read -r p; do [ -n "$p" ] && TAKE_DEV+=("$p"); done < <(read_list "$1") ;;
    --resolve) shift; [[ "${1:-}" == *=* ]] || die "--resolve needs <repo-relative-path>=<resolved-file>"
               RP="${1%%=*}"; RF="${1#*=}"
               [ -n "$RP" ] && [ -n "$RF" ] || die "--resolve needs <repo-relative-path>=<resolved-file>"
               [ -f "$RF" ] || die "--resolve: no such file: $RF"
               RESOLVE_PATHS+=("$RP"); RESOLVE_FILES+=("$RF") ;;
    -*)     die "unknown flag: $1  (usage: merge-to-dev.sh <KEY|feature-branch> [--push|--verify] [--continue|--abandon] [--skip-tests] [--dev <branch>] [--take-feature <path|@list>]... [--take-dev <path|@list>]... [--resolve <path>=<file>]... [--rm <path|@list>]... [--apply <path>=<file>]... | <KEY> --format-dev <path|@list>... [--push])" ;;
    *)      [ -z "$ARG" ] && ARG="$1" || die "unexpected extra arg: $1" ;;
  esac; shift
done
[ -n "$ARG" ] || die "usage: merge-to-dev.sh <KEY|feature-branch> [--push|--verify] [--continue|--abandon] [--skip-tests] [--dev <branch>] [--take-feature <path|@list>]... [--take-dev <path|@list>]... [--resolve <path>=<file>]... [--rm <path|@list>]... [--apply <path>=<file>]... | <KEY> --format-dev <path|@list>... [--push]"
[ "$DO_PUSH" -eq 1 ] && [ "$DO_VERIFY" -eq 1 ] && die "--push and --verify are exclusive (--push already verifies)"
[ "$DO_PRSTATE" -eq 1 ] && [ $(( DO_PUSH + DO_VERIFY + DO_CONTINUE + DO_ABANDON + SKIP_TESTS + ${#TAKE_FEATURE[@]} + ${#TAKE_DEV[@]} + ${#RESOLVE_PATHS[@]} + ${#RM_PATHS[@]} + ${#APPLY_PATHS[@]} + ${#FORMAT_PATHS[@]} )) -gt 0 ] && die "--pr-state only reads the PR's state — it takes no other mode or resolution flag"
[ -n "$DO_SMOKE" ] && [ $(( DO_PRSTATE + DO_PUSH + DO_VERIFY + DO_CONTINUE + DO_ABANDON + SKIP_TESTS + ${#TAKE_FEATURE[@]} + ${#TAKE_DEV[@]} + ${#RESOLVE_PATHS[@]} + ${#RM_PATHS[@]} + ${#APPLY_PATHS[@]} + ${#FORMAT_PATHS[@]} )) -gt 0 ] && die "--smoke* reads dev after a merge — it takes no other mode or resolution flag (only --dev)"
[ "$DO_CONTINUE" -eq 1 ] && [ "$DO_ABANDON" -eq 1 ] && die "--continue and --abandon are exclusive"
[ "$DO_CONTINUE" -eq 1 ] && [ "$DO_PUSH" -eq 0 ] && [ "$DO_VERIFY" -eq 0 ] && die "--continue needs --push (ship the fixed merge) or --verify (re-check it)"
# the resolution flags BUILD a merge; --continue reuses a built one — they would be silently ignored there
[ "$DO_CONTINUE" -eq 1 ] && [ $(( ${#TAKE_FEATURE[@]} + ${#TAKE_DEV[@]} + ${#RESOLVE_PATHS[@]} + ${#RM_PATHS[@]} + ${#APPLY_PATHS[@]} )) -gt 0 ] \
  && die "--continue folds the kept worktree's edits into its merge commit; --take-*/--resolve/--rm/--apply apply only when a merge is built — edit the files in the kept worktree instead, or --abandon and rebuild with the flags"
# --format-dev repairs an ALREADY pushed merge — it builds no merge, so every merge-building flag is a contradiction
[ "${#FORMAT_PATHS[@]}" -gt 0 ] && [ $(( DO_VERIFY + DO_CONTINUE + DO_ABANDON + SKIP_TESTS + ${#TAKE_FEATURE[@]} + ${#TAKE_DEV[@]} + ${#RESOLVE_PATHS[@]} + ${#RM_PATHS[@]} + ${#APPLY_PATHS[@]} )) -gt 0 ] \
  && die "--format-dev takes only --push (and --dev): it formats an already-merged feature's paths on $DEV, it builds no merge"

# ── Discover the Angular repo at runtime (no hardcoded path; ambiguity is an error) ─────────────
REPO="$(fe_repo)" || exit 2
git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$REPO is not a git repo"

# ── Guard: dev must NOT be the source (feature→dev only, never the reverse) ─────────────────────
# --dev must name an integration branch (a feature/main target would turn this into a feature merge or
# a main merge), and the source may never be one — whatever --dev says.
# (release_<v> is a main-derived integration branch too — a target, never a source.)
INTEG_RE='^((dev|develop|development|master|staging|stage|release)|release[_/-].+)$'
DEV="${DEV#origin/}"
[[ "$DEV" =~ $INTEG_RE ]] || die "--dev '$DEV' is not an integration branch (dev|develop|development|master|staging|stage|release|release_<v>) — this tool only merges a feature INTO an integration branch"
[[ "${ARG#origin/}" =~ $INTEG_RE ]] && stop "'$ARG' is an integration branch — this tool only merges a FEATURE into '$DEV', never the reverse."

# ── Merge worktree location: derived from the KEY (or branch) ALONE, before any remote lookup, so
# --abandon still drops a kept merge worktree after origin deleted the feature branch (or offline) ─
if [[ "$ARG" =~ ([A-Z]+-[0-9]+) ]]; then SLUG="${BASH_REMATCH[1]}"; else SLUG="${ARG//\//-}"; fi
MERGE_ROOT="$ROOT/.worktrees/.merge"
MERGE_DIR="$MERGE_ROOT/$SLUG"
LOG="$MERGE_ROOT/$SLUG.log"
GREEN_MARK="$MERGE_ROOT/$SLUG.green"
# the retry this run should print: before the Merge gate (a dry-run / --verify) nothing pushes — --verify --continue
if [ "$DO_PUSH" -eq 1 ]; then NEXTC="--push --continue"; else NEXTC="--verify --continue"; fi
CONFLICTS="$MERGE_ROOT/$SLUG.conflicts"   # exit-3 export (export_conflicts); survives the worktree's removal

# ── --smoke*: the dev smoke after the merge — builds no merge worktree, takes no merge lock ─────────────────
if [ -n "$DO_SMOKE" ]; then
  . "$SDIR/../lib/dev-smoke.sh"
  case "$DO_SMOKE" in open) smoke_open ;; record) smoke_record ;; close) smoke_close ;; esac
  exit 0
fi

# ── Locks: parallel sessions may run this for several tickets at once ──────────────────────────
# fd 8 = per-KEY, held for the whole run: every mode (dry-run included) builds and drops
# .worktrees/.merge/<KEY>/, so two runs on one KEY would clobber each other's merge worktree, green
# mark and push. Different KEYs never wait on each other here. The deps store locks per lock key
# (lib/deps-store.sh). A push that loses the race to another KEY's push is rejected by origin
# and stops (exit 3) — that is the contract, so pushes need no lock of their own.
# --pr-state builds nothing, so it never waits behind another session's merge of the same KEY.
if [ "$DO_PRSTATE" -eq 0 ]; then
  exec 8>"$(lock_path "merge-$SLUG")"
  if ! flock -n 8; then
    echo "   another merge-to-dev run holds $SLUG — waiting for it (≤ 15 min) …" >&2
    flock -w 900 8 || die "timed out waiting for the $SLUG merge lock — another session is still merging it"
  fi
fi

discard_merge_worktree() {
  git -C "$REPO" worktree remove --force "$MERGE_DIR" >/dev/null 2>&1 || true
  rm -rf "$MERGE_DIR" 2>/dev/null; rm -f "$GREEN_MARK" "$MERGE_ROOT/$SLUG.red" "$LOG" "$LOG".* 2>/dev/null
  git -C "$REPO" worktree prune >/dev/null 2>&1 || true
}
if [ "$DO_ABANDON" -eq 1 ]; then
  [ -e "$MERGE_DIR" ] || { rm -rf "$CONFLICTS"; echo "nothing to abandon — no merge worktree at $MERGE_DIR"; exit 0; }
  discard_merge_worktree; rm -rf "$CONFLICTS"; echo "🟤 abandoned the kept merge worktree $MERGE_DIR (origin/$DEV and the feature branch untouched)."; exit 0
fi

# ── Resolve the feature branch (KEY → its origin branch under any prefix, else ARG is a branch name) ─
if [[ "$ARG" =~ ^[A-Z]+-[0-9]+$ ]]; then
  KEY="$ARG"
  MAIN="$(git -C "$REPO" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"; MAIN="${MAIN:-main}"
  # an unreachable origin is NOT "no branch carrying KEY" — say so instead of a misleading stop
  HEADS_RAW="$(key_heads "$REPO" "$KEY")" || die "cannot reach origin — cannot resolve $KEY's feature branch without remote truth (check network / VPN / access, then re-run)"
  HEADS=(); [ -z "$HEADS_RAW" ] || mapfile -t HEADS <<<"$HEADS_RAW"
  REFSPECS=(); for b in ${HEADS[@]+"${HEADS[@]}"}; do REFSPECS+=("+refs/heads/$b:refs/remotes/origin/$b"); done
  git_fetch "$REPO" origin "$DEV" "$MAIN" ${REFSPECS[@]+"${REFSPECS[@]}"} --quiet 2>/dev/null \
    || git_fetch "$REPO" origin "$DEV" --quiet || die "cannot fetch origin/$DEV"
  ff_local_refs "$REPO" "$MAIN" "$DEV" >/dev/null
  # a branch whose work is already in main is finished (same rule as worktree-setup.sh) — not a candidate
  CANDS=(); RELEASED=()
  for b in ${HEADS[@]+"${HEADS[@]}"}; do
    [ -n "$b" ] || continue
    if released_ref "$REPO" "origin/$MAIN" "$KEY" "origin/$b"; then RELEASED+=("$b"); else CANDS+=("$b"); fi
  done
  if [ "${#CANDS[@]}" -eq 0 ]; then
    [ "${#RELEASED[@]}" -eq 0 ] || stop "every origin branch of $KEY is already in $MAIN (released): ${RELEASED[*]} — pass the branch name explicitly to merge one anyway."
    stop "no origin branch carrying $KEY — push the feature first, or pass the branch name explicitly."
  fi
  [ "${#CANDS[@]}" -eq 1 ] || { printf '🟠 NEEDS-DECISION: multiple feature branches for %s — pick one and pass it explicitly:\n' "$KEY" >&2; printf '     %s\n' "${CANDS[@]}" >&2; exit 3; }
  FEATURE="${CANDS[0]}"
else
  git_fetch "$REPO" origin "$DEV" --quiet || die "cannot fetch origin/$DEV"
  ff_local_refs "$REPO" "$DEV" >/dev/null
  FEATURE="$ARG"
  git_fetch "$REPO" origin "$FEATURE" --quiet 2>/dev/null || true
  git -C "$REPO" show-ref --verify --quiet "refs/remotes/origin/$FEATURE" || stop "no origin/$FEATURE — push the feature branch first, or check the name."
fi
[ "$FEATURE" != "$DEV" ] || stop "source and target are both '$DEV' — nothing to do."
[[ "$FEATURE" =~ $INTEG_RE ]] && stop "'$FEATURE' is an integration branch — this tool only merges a FEATURE into '$DEV', never the reverse."

# ── the Merge gate is the person's (rules/flow-phase-report.md § 2): a ticket's merge push needs it recorded ───────
# A dry-run / --verify prints the --push line to run next; an over-eager agent following it would merge with no
# pick. So --push refuses unless `merge` is held (the «Merge → dev» pick, `approve merge --next-round`), and the
# feature branch on origin must be the tree check.md last judged PASS. A branch with no work/<KEY>/state.md
# (ad hoc, outside the ticket flow) is the caller's call.
if [ "$DO_PUSH" -eq 1 ]; then   # --format-dev --push too: it pushes to dev as well
  GKEY="${KEY:-$(grep -oE '[A-Z][A-Z0-9]*-[0-9]+' <<<"$FEATURE" | head -n 1)}"
  GWORK="${MERGE_WORK_DIR:-$ROOT/.claude/work/$GKEY}"   # the canonical path: state-log.sh refuses any other spelling
  if [ -n "$GKEY" ] && [ -f "$GWORK/state.md" ]; then
    GST="$(bash "$SDIR/../ticket/state-log.sh" "$GWORK/state.md" status merge 2>/dev/null | tail -n 1)"
    [ "$GST" = held ] || stop "the Merge gate of $GKEY is not recorded (merge: ${GST:-unknown}) — --push runs only after the person's «Merge → dev» pick (/dev-merge step 2)."
    # a held gate the person withdrew (`note: merge gate: Стоп …`, fixes folded in after it) is no licence
    GLAST="$(grep -E '^(merge gate: approved|note: merge gate: (Стоп|abandoned|fixes folded))' "$GWORK/state.md" | tail -n 1)"
    [[ "$GLAST" == "merge gate: approved"* ]] || stop "the Merge gate of $GKEY was withdrawn after it was given (${GLAST:0:80}) — present the gate again (/dev-merge step 2)."
    # a RED merged tree (exit 4) took fixes: they ship only on an approval given AFTER the last fold (the person saw them)
    if [ -e "$MERGE_ROOT/$SLUG.red" ]; then
      GAT="$(date -d "$(awk '{print $4}' <<<"$GLAST")" +%s 2>/dev/null || echo 0)"
      [ "$GAT" -gt "$(stat -c %Y "$MERGE_ROOT/$SLUG.red")" ] \
        || stop "the merged tree went RED and fixes were folded in after the Merge gate was given — show the fix diff at the gate again (dev-merge step 3, 4c), then --push --continue."
    fi
    GCH="$(grep '^## round ' "$GWORK/check.md" 2>/dev/null | tail -n 1)"
    if [ -n "$GCH" ] && [ "${#FORMAT_PATHS[@]}" -eq 0 ]; then
      GCT="$(grep -oE 'tree [0-9a-f]{40}' <<<"$GCH" | tail -n 1 | cut -c6-)"
      GFT="$(git -C "$REPO" rev-parse "origin/$FEATURE^{tree}" 2>/dev/null)"
      [ "${GCH##* · }" = PASS ] && [ "$GCT" = "$GFT" ] \
        || stop "origin/$FEATURE (tree ${GFT:0:12}) is not the tree check.md last judged PASS (${GCH#\#\# }) — /dev-push re-checks what is pushed."
    fi
  fi
fi

DEV_SHA="$(git -C "$REPO" rev-parse "origin/$DEV" | cut -c1-12)"
FEA_SHA="$(git -C "$REPO" rev-parse "origin/$FEATURE" | cut -c1-12)"
echo "repo:     $REPO"
echo "merge:    origin/$FEATURE ($FEA_SHA)  →  origin/$DEV ($DEV_SHA)"

# pr_state <wait-s> — one line: `PR #<n> <STATE> <mergedAt|-> <url>` for the feature branch, polling gh until
# the PR reads MERGED or <wait-s> pass (a bounded loop over gh's own output — nothing else to wait on).
# gh missing / offline / no PR → a line that says so; it never fails the run.
PR_NUM=""
pr_state() {
  # The budget is wall-clock (SECONDS), gh calls included: each call gets at most what is left (≥ 5 s,
  # ≤ 20 s), so an offline / hanging gh costs ≈ the budget, not budget + 20 s per poll (review 2026-10-15).
  local wait="${1:-0}" js line="" err left rc deadline=$((SECONDS + ${1:-0}))
  command -v gh >/dev/null 2>&1 || { echo "PR: unknown — gh is not installed (check by hand: gh pr view $FEATURE --json state,mergedAt)"; return 0; }
  err="$(mktemp)"
  while :; do
    left=$((deadline - SECONDS)); [ "$left" -gt 20 ] && left=20; [ "$left" -lt 5 ] && left=5
    js="$(cd "$REPO" && timeout "$left" gh pr view "$FEATURE" --json number,state,mergedAt,url 2>"$err")"; rc=$?
    [ "$rc" -eq 0 ] || js=""
    [ "$rc" -eq 124 ] && echo "gh timed out after ${left} s" > "$err"
    if [ -n "$js" ]; then
      line="$(python3 -c 'import json,sys; d=json.load(sys.stdin); print("PR #%s %s %s %s" % (d.get("number"), d.get("state"), d.get("mergedAt") or "-", d.get("url") or ""))' <<<"$js" 2>/dev/null)"
    fi
    case "$line" in "PR #"*" MERGED "*) break ;; esac
    [ $((deadline - SECONDS)) -gt 5 ] || break
    sleep 5
  done
  if [ -z "$line" ]; then
    echo "PR: unknown — gh: $(head -1 "$err" | cut -c1-140 | grep . || echo 'no output')"
  else
    case "$line" in
      *" MERGED "*) echo "$line" ;;
      *) if [ "$wait" -gt 0 ]; then echo "$line   ▲ GitHub has not marked it merged after ${wait} s — it usually does within a minute: merge-to-dev.sh $ARG --pr-state"
         else echo "$line"; fi ;;
    esac
  fi
  rm -f "$err"
}
if [ "$DO_PRSTATE" -eq 1 ]; then pr_state "${MERGE_PR_WAIT:-0}"; exit 0; fi   # MERGE_PR_WAIT=<s> → poll like the push does

# ── Merge worktree (kept while red), deps cache, merged-tree verification ───────────────────────
# (MERGE_DIR is derived from ARG above; a branch-name ARG and its resolved FEATURE are the same name.)
if [ -e "$MERGE_DIR" ] && [ "$DO_CONTINUE" -eq 0 ]; then
  stop "a kept merge worktree exists at $MERGE_DIR (red or --verify'd earlier). Re-run with --continue (--verify before the Merge gate, --push after it) to fold its fixes in, or --abandon to drop it. Not discarding it silently."
fi

strip_ansi() { sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g'; }

# node_modules for the merged tree: a hardlink clone from the shared deps store (lib/deps-store.sh) —
# the lock dev + feature produce is usually one some worktree already holds; else `npm ci --force` once
# in the merge worktree, published into the store for every later merge and worktree. A merge worktree
# kept from before the store may still carry a node_modules symlink — a dangling one is dropped.
ensure_deps() {
  [ -L "$SCRATCH/node_modules" ] && [ ! -e "$SCRATCH/node_modules" ] && rm -f "$SCRATCH/node_modules"
  if [ -L "$SCRATCH/node_modules" ] || deps_current "$SCRATCH"; then return 0; fi
  local rc=0
  deps_link "$SCRATCH" "$LOG.npm" | sed 's/^/   deps: /' ; rc=${PIPESTATUS[0]}
  case "$rc" in
    0) return 0 ;;
    2) echo "   🔴 no package-lock.json in the merged tree — cannot install deps"; return 1 ;;
    *) echo "   🔴 deps failed (npm ci or the store clone) — see $LOG.npm and the lines above"; return 1 ;;
  esac
}

run_lint() {   # eslint (errors only) on the .ts/.html HEAD changed vs its first parent = origin/$DEV — dev-ci runs
  # `npm run lint` over the whole tree; the delta is what this merge can break, and dev may be red on its own.
  # A merge that changes the lint toolchain (versions in the lock, eslint/prettier config) re-judges every
  # file, so then the whole tree is the delta (L-064: ISTL-7711's eslint 10 left dev with 52 errors).
  local files=() n rc scope="file(s) the merge changed"
  mapfile -t files < <(git -C "$SCRATCH" diff --name-only --diff-filter=ACMR HEAD^1 HEAD -- '*.ts' '*.html')
  if lint_tool_moved "$SCRATCH" HEAD^1 HEAD; then
    mapfile -t files < <(git -C "$SCRATCH" ls-files -- 'src/*.ts' 'src/*.html')
    scope="file(s), whole tree: toolchain changed"
  fi
  n="${#files[@]}"
  [ "$n" -gt 0 ] || { echo "   lint: no .ts/.html changed vs $DEV"; return 0; }
  # the binary, not npx: npx re-joins a whole-tree list into one shell string and dies silently (exit 249, ISTL-7708)
  ( cd "$SCRATCH" && ./node_modules/.bin/eslint --quiet -- "${files[@]}" ) >"$LOG.lint" 2>&1; rc=$?
  cat "$LOG.lint" >>"$LOG"
  if [ "$rc" -ne 0 ]; then
    echo "🔴 eslint FAILED on $n $scope — dev-ci's lint job would go red:"
    strip_ansi <"$LOG.lint" | grep -E '^/|error' | sed "s#$SCRATCH/##" | head -30 | sed 's/^/   /'
    [ "${#FORMAT_PATHS[@]}" -gt 0 ] || echo "   prettier-only errors: (cd $SCRATCH && npx eslint --fix <file>), then --verify --continue (a red tree's fixes are re-gated before any push)"
    rm -f "$LOG.lint"; return 1
  fi
  rm -f "$LOG.lint"
  echo "   lint ($n $scope): clean"
}

red_on_base() {   # whose failure is it: each red spec (≤ 5) re-run on HEAD^1 = origin/$DEV with the same deps (L-065:
  # ISTL-7706's preloading spec was red on dev itself, and the hunt started in the feature)
  local red=() s base="$SCRATCH.base"
  mapfile -t red < <(strip_ansi <"$LOG" | grep -oE 'FAIL +([^ ]+ +)?src/[^ >]+\.spec\.ts' | awk '{print $NF}' | sort -u)
  [ "${#red[@]}" -gt 0 ] && [ "${#red[@]}" -le 5 ] || return 0
  rm -rf "$base"; git -C "$SCRATCH" worktree prune 2>/dev/null
  git -C "$SCRATCH" worktree add -q --detach "$base" HEAD^1 2>/dev/null || return 0
  ln -s "$SCRATCH/node_modules" "$base/node_modules"
  for s in "${red[@]}"; do
    if ( cd "$base" && npx ng test --no-watch --include "$s" ) >>"$LOG.base" 2>&1
    then echo "   🔵 $s — green on origin/$DEV: this merge breaks it"
    else echo "   🟠 $s — red on origin/$DEV too (same deps): dev's own failure — fix the spec, not the feature"; fi
  done
  git -C "$SCRATCH" worktree remove --force "$base" 2>/dev/null || rm -rf "$base"; rm -f "$LOG.base"
}

run_checks() {   # tsc (app + spec) + eslint on the changed files + the CI test script + ng build, on the MERGED tree; full log → $LOG; 0 green · 1 red · 2 deps failed
  echo "→ verifying the MERGED tree (what dev-ci runs after the push): tsc + eslint (changed files) + npm run test:ci + ng build + the feature's scripts/check-* …"
  ensure_deps || return 2
  : >"$LOG"
  local cfg rc i red=0 cfgs=() pids=()
  for cfg in tsconfig.app.json tsconfig.spec.json; do   # independent projects → in parallel, one log each
    [ -f "$SCRATCH/$cfg" ] || continue
    ( cd "$SCRATCH" && npx tsc -p "$cfg" --noEmit ) >"$LOG.$cfg" 2>&1 &
    cfgs+=("$cfg"); pids+=($!)
  done
  for i in "${!pids[@]}"; do
    cfg="${cfgs[$i]}"
    if ! wait "${pids[$i]}"; then
      red=1; echo "🔴 tsc -p $cfg FAILED on the merged tree:"
      grep -E "error TS" "$LOG.$cfg" | strip_ansi | head -20 | sed 's/^/   /'
    fi
    cat "$LOG.$cfg" >>"$LOG"; rm -f "$LOG.$cfg"
  done
  [ "$red" -eq 0 ] || return 1
  echo "   tsc app+spec: clean"
  run_lint || return 1
  heavy_enter "merge-to-dev ${KEY:-$FEATURE} suite" 1200 || { echo "🔴 heavy lock busy ($(cat "$(lock_path heavy).holder" 2>/dev/null)) — re-run --verify --continue"; return 1; }
  if grep -q '"test:ci"' "$SCRATCH/package.json" 2>/dev/null; then
    ( cd "$SCRATCH" && npm run test:ci ) >>"$LOG" 2>&1 6>&-; rc=$?
  else
    ( cd "$SCRATCH" && npx ng test --no-watch ) >>"$LOG" 2>&1 6>&-; rc=$?
  fi
  # red with timeouts in the log: the red files once more, alone; all green → flaky under load, shown at the gate (L-106)
  if [ "$rc" -ne 0 ] && strip_ansi <"$LOG" | grep -q 'timed out in'; then
    local reds=(); mapfile -t reds < <(strip_ansi <"$LOG" | grep -oE 'FAIL +([^ ]+ +)?src/[^ >]+\.spec\.ts' | awk '{print $NF}' | sort -u)
    if [ "${#reds[@]}" -gt 0 ] && ( cd "$SCRATCH" && npx ng test --no-watch $(printf -- '--include %s ' "${reds[@]}") ) >"$LOG.rerun" 2>&1 6>&-; then
      echo "   🟠 flaky under load ($(cut -d' ' -f1 /proc/loadavg)): ${#reds[@]} spec file(s) red in the full run, green alone — $LOG"; rc=0
    fi
  fi
  # ng build in the configuration dev-ci builds: tsc never type-checks templates, so a .ts taken from one side
  # and its .html merged clean from the other only fails here (ISTL-7895: legalUrls, dev-ci #1880 red) (L-117)
  local brc=0 proj conf
  if [ "$rc" -eq 0 ]; then
    read -r proj conf < <(python3 -I - "$SCRATCH/angular.json" <<'PYB' 2>/dev/null
import json, sys
a = json.load(open(sys.argv[1]))
for name, proj in a.get('projects', {}).items():
    b = proj.get('architect', {}).get('build')
    if not b: continue
    confs = b.get('configurations', {})
    print(name, next((c for c in ('dev', 'development') if c in confs), b.get('defaultConfiguration', ''))); break
PYB
) || true
    if [ -n "${proj:-}" ]; then
      ( cd "$SCRATCH" && npx ng build "$proj" ${conf:+--configuration="$conf"} --progress=false ) >"$LOG.build" 2>&1 6>&-; brc=$?
      cat "$LOG.build" >>"$LOG"
    fi
  fi
  heavy_leave
  if [ "$brc" -ne 0 ]; then
    echo "🔴 ng build $proj${conf:+ --configuration=$conf} FAILED on the merged tree (dev-ci's build-deploy would go red):"
    strip_ansi <"$LOG.build" | grep -E -A2 '✘ \[ERROR\]|error TS|NG[0-9]{4}' | grep -v '^--$' | head -20 | sed 's/^/   /'
    rm -f "$LOG.build"; return 1
  fi
  [ -n "${proj:-}" ] && [ "$rc" -eq 0 ] && echo "   ng build $proj${conf:+ --configuration=$conf}: green"
  rm -f "$LOG.build"
  strip_ansi <"$LOG" | grep -E "Test Files|^\s*Tests " | tail -2 | sed 's/^/   /'
  if [ "$rc" -ne 0 ]; then
    echo "🔴 unit suite RED on the merged tree (full log: $LOG). Failing specs:"
    strip_ansi <"$LOG" | grep -E "FAIL |^\s+(×|✗) " | sed -E 's/^\s+//' | sort -u | head -30 | sed 's/^/   /'
    strip_ansi <"$LOG" | grep -E "^\s*(Error|RuntimeError|TypeError|AssertionError)\b" | sed -E 's/^\s+//' | sort | uniq -c | sort -rn | head -5 | sed 's/^/   /'
    red_on_base
    return 1
  fi
  echo "   unit suite: green"
  # the feature's own guards outside build and tests (scripts/check-* it added or changed): a leftover the
  # build tolerates (a removed input still written as a static attribute, an orphaned symbol) shows only here
  local mb g grc
  mb="$(git -C "$REPO" merge-base "origin/$DEV" "origin/$FEATURE" 2>/dev/null)"
  while read -r g; do
    [ -n "$g" ] && [ -f "$SCRATCH/$g" ] || continue
    case "$g" in *.sh) ( cd "$SCRATCH" && bash "$g" ) ;; *) ( cd "$SCRATCH" && node "$g" ) ;; esac >"$LOG.guard" 2>&1; grc=$?
    cat "$LOG.guard" >>"$LOG"
    if [ "$grc" -ne 0 ]; then
      echo "🔴 $g FAILED on the merged tree (exit $grc) — the feature's own guard:"
      strip_ansi <"$LOG.guard" | tail -15 | sed 's/^/   /'; rm -f "$LOG.guard"; return 1
    fi
    echo "   $g: clean"; rm -f "$LOG.guard"
  done < <([ -n "$mb" ] && git -C "$REPO" diff --name-only --diff-filter=AM "$mb" "origin/$FEATURE" -- 'scripts/check-*.mjs' 'scripts/check-*.js' 'scripts/check-*.sh')
}

keep_deps_failed() {   # exit 5 — no node_modules for the merged tree; nothing verified, nothing pushed
  trap - EXIT; rm -f "$GREEN_MARK" 2>/dev/null
  echo
  echo "🔴 DEPS FAILED — node_modules for the merged tree could not be installed (log: $LOG.npm). Nothing verified, nothing pushed."
  echo "   merge worktree kept: $SCRATCH. Fix npm (network/registry/lock), then:"
  echo "     bash .claude/scripts/ship/merge-to-dev.sh $ARG $NEXTC   · or --abandon to drop it"
  exit 5
}

keep_red() {   # exit 4 — the merge worktree stays for the fix-IN-THE-MERGE loop
  trap - EXIT; rm -f "$GREEN_MARK" 2>/dev/null; : > "$MERGE_ROOT/$SLUG.red"
  echo
  echo "🔴 MERGED TREE IS RED — nothing pushed. origin/$DEV untouched, origin/$FEATURE untouched."
  echo "   merge worktree kept: $SCRATCH   (HEAD = the merge commit; parents origin/$DEV + origin/$FEATURE)"
  echo "   Fix the failures IN THAT WORKTREE (spec fixtures/stubs, drift between the two sides) — no commit needed, then:"
  echo "     bash .claude/scripts/ship/merge-to-dev.sh $ARG --verify --continue → folds the fixes into the merge commit, re-verifies, pushes NOTHING"
  echo "     then the Merge gate again with the fix diff (the person approved fixing, not pushing new code) → --push --continue"
  echo "     bash .claude/scripts/ship/merge-to-dev.sh $ARG --abandon           → drop the worktree, nothing merged"
  exit 4
}

do_push() {   # $1 = "lock" when package-lock.json was regenerated
  NEW_SHA="$(git -C "$SCRATCH" rev-parse HEAD | cut -c1-12)"
  echo "→ pushing merge to origin/$DEV …"
  git -C "$SCRATCH" push origin "HEAD:$DEV" 2>&1 | sed 's/^/   /' \
    || stop "push to origin/$DEV rejected (dev advanced mid-merge). Re-run — it re-checks against the new tip."
  rm -rf "$CONFLICTS"
  # the dev bundle before this merge deploys: --smoke counts the deploy done when dev serves another one
  local dweb dmain; dweb="$(. "$SDIR/../lib/dev-smoke.sh" && smoke_web)"
  if [ -n "$dweb" ]; then
    dmain="$(curl -s -m 8 "$dweb/" 2>/dev/null | grep -oE 'main-[A-Za-z0-9_-]+\.js' | head -n 1)"
    [ -z "$dmain" ] || printf '%s %s\n' "$dmain" "$(git -C "$SCRATCH" rev-parse HEAD)" >"$MERGE_ROOT/$SLUG.devmain"
  fi
  echo "→ confirming the PR on GitHub (≤ ${MERGE_PR_WAIT:-30} s) …"
  local prl; prl="$(pr_state "${MERGE_PR_WAIT:-30}")"   # captured, not piped: a pipe would run it in a subshell
  sed 's/^/   /' <<<"$prl"
  PR_NUM="$(sed -nE 's/^PR #([0-9]+) .*/\1/p' <<<"$prl")"
  echo "   RECORD: merge done: $(date -u +%Y-%m-%dT%H:%M:%SZ) · agents:0 · PR #${PR_NUM:-?} → dev $NEW_SHA"
  [[ "$ARG" =~ ^[A-Z][A-Z0-9]*-[0-9]+$ ]] && echo "   next: bash .claude/scripts/ship/merge-to-dev.sh $ARG --smoke   (the ★ rows on the deployed dev)"
  if [ "${1:-}" = "lock" ]; then
    echo "🟢 merged: origin/$DEV  $DEV_SHA → $NEW_SHA   (feature $FEA_SHA folded in; package-lock.json regenerated; merged tree verified)."
    echo "   ▲ lock was auto-regenerated — worth a CI/dep sanity check. GitHub will mark the PR merged shortly."
  else
    echo "🟢 merged: origin/$DEV  $DEV_SHA → $NEW_SHA   (feature $FEA_SHA folded in; merged tree verified). GitHub will mark the PR merged."
  fi
}

verify_then_ship() {   # $1 = "lock" | "" — the ONE exit for every successfully built merge commit
  local head; head="$(git -C "$SCRATCH" rev-parse HEAD)"
  if [ "$SKIP_TESTS" -eq 1 ]; then
    echo "   ▲ --skip-tests: merged-tree checks SKIPPED by request — dev-ci after the push is the only proof."
  elif [ -f "$GREEN_MARK" ] && [ "$(cat "$GREEN_MARK")" = "$head" ] && [ -z "$(git -C "$SCRATCH" status --porcelain)" ]; then
    echo "   merged tree already verified green at this exact commit ($(cut -c1-12 <<<"$head")) — not re-running."
  else
    local rc=0; run_checks || rc=$?
    [ "$rc" -eq 2 ] && keep_deps_failed
    [ "$rc" -eq 0 ] || keep_red
    printf '%s' "$head" >"$GREEN_MARK"
    deps_prune >/dev/null 2>&1 || true
  fi
  if [ "$DO_PUSH" -eq 1 ]; then do_push "${1:-}"; trap - EXIT; discard_merge_worktree; exit 0; fi
  trap - EXIT
  echo "🟢 merged tree GREEN — not pushed (--verify). Worktree kept at $SCRATCH; ship it with:  bash .claude/scripts/ship/merge-to-dev.sh $ARG --push --continue"
  exit 0
}

# ── --continue: reuse the kept merge worktree — fold working-tree fixes into the merge commit ────
if [ "$DO_CONTINUE" -eq 1 ]; then
  [ -e "$MERGE_DIR/.git" ] || die "--continue: no kept merge worktree at $MERGE_DIR — run without --continue"
  SCRATCH="$MERGE_DIR"
  # every exit short of a successful push keeps the worktree — it may hold the user's hand fixes
  kept_note() { echo "   ▲ merge worktree kept at $MERGE_DIR (your fixes are intact) — retry: merge-to-dev.sh $ARG $NEXTC · drop: --abandon" >&2; }
  trap kept_note EXIT
  P1="$(git -C "$SCRATCH" rev-parse -q --verify HEAD^1 2>/dev/null)"; P2="$(git -C "$SCRATCH" rev-parse -q --verify HEAD^2 2>/dev/null)"
  [ -n "$P2" ] || die "--continue: HEAD in $MERGE_DIR is not a merge commit — --abandon and re-run"
  [ "$P1" = "$(git -C "$REPO" rev-parse "origin/$DEV")" ] || stop "origin/$DEV advanced since this merge was built ($(cut -c1-12 <<<"$P1") → $DEV_SHA). Copy your fix out of $MERGE_DIR if you need it, then --abandon and re-run --push."
  [ "$P2" = "$(git -C "$REPO" rev-parse "origin/$FEATURE")" ] || stop "origin/$FEATURE advanced since this merge was built — --abandon and re-run --push."
  # fixes for a RED merged tree are folded and verified first (--verify --continue), and the person sees them at
  # the Merge gate again — a --push here would ship code nobody approved (dev-merge step 3, exit 4)
  if [ "$DO_PUSH" -eq 1 ] && [ -e "$MERGE_ROOT/$SLUG.red" ] && [ -n "$(git -C "$SCRATCH" status --porcelain)" ]; then
    trap - EXIT
    stop "the merged tree was RED and holds unfolded fixes — fold them with --verify --continue, show the diff at the Merge gate, then --push --continue."
  fi
  if [ -n "$(git -C "$SCRATCH" status --porcelain)" ]; then
    # only the files being folded in are checked — the repo legitimately contains ======= lines elsewhere
    while IFS= read -r cf; do
      [ -f "$SCRATCH/$cf" ] && grep -qE "$CONFLICT_RE" "$SCRATCH/$cf" 2>/dev/null \
        && stop "conflict markers still present in $cf — finish the fix first."
    done < <(git -C "$SCRATCH" status --porcelain | sed -E 's/^.{3}//; s/^.* -> //')
    echo "→ folding working-tree fixes into the merge commit (amend keeps both parents — GitHub still sees the PR as merged):"
    git -C "$SCRATCH" status --porcelain | sed 's/^/   /'
    # An exclude pathspec naming the gitignored node_modules symlink makes `git add` exit 1
    # («paths are ignored»), so add plainly and unstage the symlink in case an ignore rule missed it.
    git -C "$SCRATCH" add -A -- . && git -C "$SCRATCH" rm -rq --cached --ignore-unmatch -- node_modules \
      && git -C "$SCRATCH" -c core.hooksPath=/dev/null commit -q --amend --no-edit || die "could not amend the merge commit"
    rm -f "$GREEN_MARK" 2>/dev/null
    [ ! -e "$MERGE_ROOT/$SLUG.red" ] || touch "$MERGE_ROOT/$SLUG.red"   # the fold time: an older approval never covers it
  else
    echo "   no working-tree changes in $MERGE_DIR since the last run."
  fi
  echo "          continuing kept merge commit $(git -C "$SCRATCH" rev-parse HEAD | cut -c1-12)"
  verify_then_ship ""
fi

# ── --format-dev: prettier on paths the feature's own PUSHED merge left unformatted (the one dev-only commit) ─
if [ "${#FORMAT_PATHS[@]}" -gt 0 ]; then
  [[ "$FEATURE" =~ ([A-Z]+-[0-9]+) ]] || die "--format-dev needs a feature branch carrying a Jira KEY (the commit is [KEY] style(merge))"
  FK="${BASH_REMATCH[1]}"
  git -C "$REPO" merge-base --is-ancestor "origin/$FEATURE" "origin/$DEV" \
    || stop "origin/$FEATURE is not in origin/$DEV yet — format it INSIDE the merge: --verify, fix in the kept worktree, --push --continue."
  # the merge that brought the feature tip in = the oldest first-parent merge of dev descending from that tip
  FMERGE="$(git -C "$REPO" rev-list --first-parent --merges --ancestry-path "origin/$FEATURE..origin/$DEV" | tail -1)"
  [ -n "$FMERGE" ] && git -C "$REPO" merge-base --is-ancestor "origin/$FEATURE" "$FMERGE^2" 2>/dev/null \
    || stop "cannot find the merge commit that brought origin/$FEATURE into origin/$DEV — fix it by hand with the user."
  FM_SHORT="$(cut -c1-9 <<<"$FMERGE")"
  for f in "${FORMAT_PATHS[@]}"; do
    git -C "$REPO" diff --name-only "$FMERGE^1" "$FMERGE" | grep -qxF -- "$f" \
      || stop "$f was not changed by the $FK merge $FM_SHORT — --format-dev only repairs what that merge left behind."
    git -C "$REPO" cat-file -e "origin/$DEV:$f" 2>/dev/null || stop "$f does not exist in origin/$DEV."
  done
  SCRATCH="$MERGE_DIR"; mkdir -p "$MERGE_ROOT"
  cleanup() { discard_merge_worktree; }
  trap cleanup EXIT
  git -C "$REPO" worktree add --detach "$SCRATCH" "origin/$DEV" >/dev/null 2>&1 || die "could not create a worktree at $SCRATCH (origin/$DEV)"
  ensure_deps || die "no node_modules for origin/$DEV (log: $LOG.npm) — nothing formatted"
  echo "→ prettier --write on ${#FORMAT_PATHS[@]} path(s) the $FK merge $FM_SHORT touched …"
  ( cd "$SCRATCH" && npx prettier --write -- "${FORMAT_PATHS[@]}" ) >"$LOG" 2>&1 || die "prettier failed (log: $LOG)"
  CHANGED="$(git -C "$SCRATCH" status --porcelain | sed -E 's/^.{3}//' | grep -vxF node_modules)"
  [ -n "$CHANGED" ] || { echo "🟢 already prettier-clean on origin/$DEV ($DEV_SHA) — nothing to commit."; exit 0; }
  while IFS= read -r f; do
    printf '%s\n' "${FORMAT_PATHS[@]}" | grep -qxF -- "$f" || stop "prettier changed $f, which was not listed — refusing a wider commit."
  done <<<"$CHANGED"
  git -C "$SCRATCH" --no-pager diff --stat | sed 's/^/   /'
  git -C "$SCRATCH" --no-pager diff --no-color | head -120
  if [ "$DO_PUSH" -eq 0 ]; then echo "   dry-run — re-run with --push to commit this on $DEV (eslint-checked first)."; exit 0; fi
  FILES_TXT="$(printf '%s\n' "${FORMAT_PATHS[@]}" | sed 's#.*/##' | paste -sd, - | sed 's/,/, /g')"
  git -C "$SCRATCH" add -- "${FORMAT_PATHS[@]}" \
    && git -C "$SCRATCH" -c core.hooksPath=/dev/null commit -q -F - <<EOF || die "could not commit the formatting fix"
[$FK] style(merge): prettier on files the $DEV merge left unformatted

The merge of $FEATURE into $DEV ($FM_SHORT) edited these files while resolving it and left them failing prettier, which turned the $DEV lint job red. Formatting only, no behavior change: $FILES_TXT.

Jira: https://ispeedtolead.atlassian.net/browse/$FK
EOF
  : >>"$LOG"
  run_lint || stop "eslint is still red on the formatted paths — not prettier-only; fix it with the user."
  NEW_SHA="$(git -C "$SCRATCH" rev-parse HEAD | cut -c1-12)"
  echo "→ pushing the formatting commit to origin/$DEV …"
  git -C "$SCRATCH" push origin "HEAD:$DEV" 2>&1 | sed 's/^/   /'
  [ "${PIPESTATUS[0]}" -eq 0 ] || stop "push to origin/$DEV rejected (dev advanced). Re-run — it re-formats against the new tip."
  echo "🟢 formatted: origin/$DEV  $DEV_SHA → $NEW_SHA   ([$FK] style(merge), ${#FORMAT_PATHS[@]} file(s), eslint clean)."
  # the held gate this push spent pairs with a done, or it would license the next push unasked
  echo "   RECORD: merge done: $(date -u +%Y-%m-%dT%H:%M:%SZ) · agents:0 · format-dev → dev $NEW_SHA"
  exit 0
fi

if git -C "$REPO" merge-base --is-ancestor "origin/$FEATURE" "origin/$DEV"; then
  # Nothing to merge. dev only receives feature→dev merge commits, so --apply has no vehicle here:
  # a change dev still needs goes on the feature branch (commit · push) and is re-merged.
  if [ "${#APPLY_PATHS[@]}" -gt 0 ]; then
    stop "origin/$FEATURE is already contained in origin/$DEV — nothing to merge, so --apply (${APPLY_PATHS[*]}) has no merge commit to go into. dev never takes a standalone commit: put the change on $FEATURE, push it, then re-run."
  fi
  echo "🟢 origin/$FEATURE is already contained in origin/$DEV — nothing to merge."; exit 0
fi

# ── Trial merge in a THROWAWAY detached worktree at origin/dev (isolated; nothing else touched) ─
# We do a REAL merge (not just merge-tree) so we can categorize conflicts precisely and, for lock
# files, regenerate. Aggressive rename detection makes dev-side renames auto-resolve.
SCRATCH="$MERGE_DIR"; mkdir -p "$MERGE_ROOT"
rm -rf "$CONFLICTS"   # a fresh analysis — an export from an earlier run describes a dev that has moved
cleanup() { discard_merge_worktree; }   # dry-run / conflict paths drop it; keep_red / --verify disarm this trap
trap cleanup EXIT
git -C "$REPO" worktree add --detach "$SCRATCH" "origin/$DEV" >/dev/null 2>&1 || die "could not create the merge worktree at $SCRATCH (origin/$DEV)"

MSG="Merge branch '$FEATURE' into $DEV"
[[ "$FEATURE" =~ ([A-Z]+-[0-9]+) ]] && MSG="$MSG  [${BASH_REMATCH[1]}]"
echo "→ analyzing merge (aggressive rename detection; real git, not GitHub)…"
git -C "$SCRATCH" -c merge.renameLimit=999999 merge --no-ff -X find-renames=25% -m "$MSG" "origin/$FEATURE" >/dev/null 2>&1
MERGE_RC=$?

if [ "$MERGE_RC" -eq 0 ]; then
  NEW_SHA="$(git -C "$SCRATCH" rev-parse HEAD | cut -c1-12)"
  echo "🟢 clean merge — dev-side renames (if any) auto-followed by git."
  if [ "$DO_PUSH" -eq 0 ] && [ "$DO_VERIFY" -eq 0 ]; then echo "   dry-run — re-run with --push to merge, verify the merged tree and push (--verify = checks only, no push)."; exit 0; fi
  apply_provided
  if ! git -C "$SCRATCH" diff --cached --quiet; then
    git -C "$SCRATCH" -c core.hooksPath=/dev/null commit -q --amend --no-edit || die "could not fold --apply into the merge commit"
  fi
  verify_then_ship ""
fi

# ── Conflicts → categorize ──────────────────────────────────────────────────────────────────────
mapfile -t UNMERGED < <(git -C "$SCRATCH" diff --name-only --diff-filter=U)
# modify/delete + rename-type conflicts don't always show in diff-filter=U — pull them from status.
mapfile -t MODDEL < <(git -C "$SCRATCH" status --porcelain 2>/dev/null | grep -E '^(DU|UD|AU|UA|DD) ' | sed -E 's/^[A-Z]{2} //')

# take_out <array-name> <path> — remove <path> from the named array; 0 when it was there
take_out() {
  local -n _arr="$1"; local _f _hit=1 _rest=()
  for _f in "${_arr[@]}"; do if [ "$_f" = "$2" ]; then _hit=0; else _rest+=("$_f"); fi; done
  _arr=("${_rest[@]}"); return "$_hit"
}
# a modify/delete path shows in BOTH lists — count it once, as RENAME
for f in "${MODDEL[@]}"; do take_out UNMERGED "$f" || true; done

LOCKS=(); MANIFEST=(); CONTENT=(); OTHER_LOCKS=(); RENAME=("${MODDEL[@]}")
for f in "${UNMERGED[@]}"; do
  base="$(basename "$f")"
  # only the ROOT package-lock.json is regenerated (npm install --package-lock-only runs at the root);
  # a nested / yarn / pnpm / shrinkwrap lock is a HUMAN conflict (CONTENT — the --take-* flags apply)
  if [ "$f" = "package-lock.json" ]; then LOCKS+=("$f")
  elif [[ " $LOCK_NAMES " == *" $base "* ]]; then CONTENT+=("$f"); OTHER_LOCKS+=("$f")
  elif [ "$base" = "package.json" ]; then MANIFEST+=("$f")
  else CONTENT+=("$f")
  fi
done

# Human-approved per-file resolutions (--take-feature / --take-dev): a side taken wholesale settles a
# CONTENT conflict or a modify/delete one (the deleting side's choice becomes a git rm).
RESOLVED_TF=(); RESOLVED_TD=()
for f in "${TAKE_FEATURE[@]}"; do { take_out CONTENT "$f" || take_out RENAME "$f"; } && RESOLVED_TF+=("$f"); done
for f in "${TAKE_DEV[@]}";     do { take_out CONTENT "$f" || take_out RENAME "$f"; } && RESOLVED_TD+=("$f"); done
[ "${#RESOLVED_TF[@]}" -lt "${#TAKE_FEATURE[@]}" ] \
  && echo "  ▲ note: some --take-feature path(s) are not among the conflicts (already clean, or a typo) — ignored." >&2
[ "${#RESOLVED_TD[@]}" -lt "${#TAKE_DEV[@]}" ] \
  && echo "  ▲ note: some --take-dev path(s) are not among the conflicts (already clean, or a typo) — ignored." >&2
# A path can't be claimed by both sides — that's a contradictory instruction, not a resolution.
if [ "${#TAKE_DEV[@]}" -gt 0 ] && [ "${#TAKE_FEATURE[@]}" -gt 0 ]; then
  BOTH="$(comm -12 <(printf '%s\n' "${TAKE_DEV[@]}" | sort -u) <(printf '%s\n' "${TAKE_FEATURE[@]}" | sort -u))"
  [ -z "$BOTH" ] || die "path(s) listed for BOTH --take-dev and --take-feature: $(echo $BOTH)"
fi

# Human-approved per-file resolutions (--resolve): pull matching paths out of CONTENT/MANIFEST.
RESOLVED_RS=(); RESOLVED_RS_FILES=()
# (a provided resolution also settles a modify/delete conflict: cp + git add re-adds the path)
for i in "${!RESOLVE_PATHS[@]}"; do
  rp="${RESOLVE_PATHS[$i]}"; matched=1
  take_out CONTENT "$rp" && matched=0
  take_out MANIFEST "$rp" && matched=0
  take_out RENAME "$rp" && matched=0
  if [ "$matched" -eq 0 ]; then RESOLVED_RS+=("$rp"); RESOLVED_RS_FILES+=("${RESOLVE_FILES[$i]}")
  else echo "  ▲ note: --resolve path '$rp' is not among the conflicts (already clean, or a typo) — ignored." >&2
  fi
done

# Human-approved deletions (--rm): keep the dev-side deletion in a modify/delete conflict.
RESOLVED_RM=()
for rp in "${RM_PATHS[@]}"; do
  matched=1
  take_out RENAME "$rp" && matched=0
  take_out CONTENT "$rp" && matched=0
  if [ "$matched" -eq 0 ]; then RESOLVED_RM+=("$rp")
  else echo "  ▲ note: --rm path '$rp' is not among the conflicts (already clean, or a typo) — ignored." >&2
  fi
done

# Approved --resolve / --rm outlive the run (L-038): a merge held at the gate overnight is rebuilt by another
# session whose scratchpad never had the resolved file. work/<KEY>/merge/<path>.{approved|rm} + <path>.sides
# (the dev and feature blobs it was decided against); re-applied only while both blobs are unchanged.
AKEY="${KEY:-$(grep -oE '[A-Z][A-Z0-9]*-[0-9]+' <<<"$FEATURE" | head -n 1)}"
AWORK="${MERGE_WORK_DIR:-$ROOT/.claude/work/$AKEY}"
APPROVED_DIR=""; [ -n "$AKEY" ] && [ -f "$AWORK/state.md" ] && APPROVED_DIR="$AWORK/merge"
side_blobs() {   # <path> → "<dev blob|-> <feature blob|->"
  printf '%s %s' "$(git -C "$REPO" rev-parse -q --verify "origin/$DEV:$1" 2>/dev/null || echo -)" \
                 "$(git -C "$REPO" rev-parse -q --verify "origin/$FEATURE:$1" 2>/dev/null || echo -)"
}
if [ -n "$APPROVED_DIR" ]; then
  for i in "${!RESOLVED_RS[@]}"; do
    f="${RESOLVED_RS[$i]}"; mkdir -p "$(dirname "$APPROVED_DIR/$f")"
    cp "${RESOLVED_RS_FILES[$i]}" "$APPROVED_DIR/$f.approved" && rm -f "$APPROVED_DIR/$f.rm"
    printf '%s %s\n' "$(side_blobs "$f")" "$(date -Iseconds)" >"$APPROVED_DIR/$f.sides"
  done
  for f in "${RESOLVED_RM[@]}"; do
    mkdir -p "$(dirname "$APPROVED_DIR/$f")"; : >"$APPROVED_DIR/$f.rm"; rm -f "$APPROVED_DIR/$f.approved"
    printf '%s %s\n' "$(side_blobs "$f")" "$(date -Iseconds)" >"$APPROVED_DIR/$f.sides"
  done
  if [ -d "$APPROVED_DIR" ]; then
    while IFS= read -r sf; do
      f="${sf#"$APPROVED_DIR"/}"; f="${f%.sides}"
      read -r sdev sfeat sat <"$sf" || continue
      [ "$sdev $sfeat" = "$(side_blobs "$f")" ] || { echo "  ▲ note: approved resolution of $f ($sat) is stale — a side changed since; decide it again." >&2; continue; }
      if [ -e "$APPROVED_DIR/$f.rm" ]; then
        { take_out RENAME "$f" || take_out CONTENT "$f"; } || continue
        RESOLVED_RM+=("$f"); echo "  🟢 RM (approved $sat, sides unchanged): $f" >&2
      elif [ -s "$APPROVED_DIR/$f.approved" ]; then
        { take_out CONTENT "$f" || take_out MANIFEST "$f" || take_out RENAME "$f"; } || continue
        RESOLVED_RS+=("$f"); RESOLVED_RS_FILES+=("$APPROVED_DIR/$f.approved"); echo "  🟢 RESOLVE (approved $sat, sides unchanged): $f" >&2
      fi
    done < <(find "$APPROVED_DIR" -type f -name '*.sides' | sort)
  fi
fi

# package-lock is auto-resolvable ONLY if package.json itself merged cleanly (not in MANIFEST).
LOCK_RESOLVABLE=0
{ [ "${#LOCKS[@]}" -eq 1 ] && [ "${LOCKS[0]}" = "package-lock.json" ] && [ "${#MANIFEST[@]}" -eq 0 ]; } && LOCK_RESOLVABLE=1
# Anything that needs a human = content + manifest + rename git couldn't follow.
HUMAN=$(( ${#CONTENT[@]} + ${#MANIFEST[@]} + ${#RENAME[@]} ))

report_categories() {
  echo >&2
  echo "🔴 Merge conflicts (feature→dev). Categorized:" >&2
  [ "${#RESOLVED_TF[@]}" -gt 0 ] && { echo "  🟢 TAKE-FEATURE (human-approved via --take-feature — feature side taken wholesale):" >&2; printf '       • %s\n' "${RESOLVED_TF[@]}" >&2; }
  [ "${#RESOLVED_TD[@]}" -gt 0 ] && { echo "  🟢 TAKE-DEV (human-approved via --take-dev — dev side taken wholesale): ${#RESOLVED_TD[@]} file(s)" >&2; }
  [ "${#RESOLVED_RM[@]}" -gt 0 ] && { echo "  🟢 RM (human-approved via --rm — deletion kept):" >&2; printf '       • %s\n' "${RESOLVED_RM[@]}" >&2; }
  [ "${#RESOLVED_RS[@]}" -gt 0 ] && { echo "  🟢 RESOLVE (human-approved via --resolve — provided resolved content applied):" >&2; printf '       • %s\n' "${RESOLVED_RS[@]}" >&2; }
  if [ "${#LOCKS[@]}" -gt 0 ]; then
    if [ "$LOCK_RESOLVABLE" -eq 1 ]; then echo "  🟢 LOCK (auto-resolvable — regenerate from package.json):" >&2
    else echo "  🟠 LOCK (NOT auto-resolvable here — package.json also conflicts; resolve that first):" >&2; fi
    printf '       • %s\n' "${LOCKS[@]}" >&2
  fi
  [ "${#MANIFEST[@]}" -gt 0 ] && { echo "  🔴 MANIFEST (package.json — union the deps WITH the user, then lock regenerates):" >&2; printf '       • %s\n' "${MANIFEST[@]}" >&2; }
  [ "${#RENAME[@]}"   -gt 0 ] && { echo "  🔴 RENAME / modify-delete (git couldn't follow a dev-side rename — needs you to point at the moved file):" >&2; printf '       • %s\n' "${RENAME[@]}" >&2; }
  if [ "${#CONTENT[@]}" -gt 0 ]; then
    echo "  🔴 CONTENT (same lines changed both sides — your decision):" >&2
    for f in "${CONTENT[@]}"; do
      # the branch's OWN commits dev lacks (first-parent, merges excluded): none → its side came in via a merge (main)
      own=$(git -C "$REPO" log --first-parent --no-merges --format=%h "origin/$DEV..origin/$FEATURE" -- "$f" | wc -l)
      if [ "$own" -eq 0 ]; then printf '       • %s  ↳ no own commit of the branch touches it — --take-dev candidate\n' "$f" >&2
      else printf '       • %s  ↳ %s own commit(s) touch it\n' "$f" "$own" >&2; fi
      # a template conflict: a method the feature side calls that dev's own .ts no longer has → --take-feature won't build
      if [[ "$f" == *.component.html ]] && git -C "$REPO" cat-file -e "origin/$DEV:${f%.html}.ts" 2>/dev/null; then
        miss=$(git -C "$REPO" diff "$(git -C "$REPO" merge-base "origin/$DEV" "origin/$FEATURE")" "origin/$FEATURE" -- "$f" \
          | grep '^+' | grep -oP '(?<![\w$.])[a-zA-Z_]\w*(?=\()' | sort -u \
          | while read -r m; do git -C "$REPO" show "origin/$DEV:${f%.html}.ts" | grep -qw "$m" || echo "$m()"; done | paste -sd' ' -)
        [ -z "$miss" ] || printf '         ↳ 🔴 --take-feature breaks the build: %s not in dev'"'"'s %s\n' "$miss" "${f##*/}" | sed 's/\.html$/.ts/' >&2
      fi
    done
  fi
  [ "${#OTHER_LOCKS[@]}" -gt 0 ] && { echo "  🔴   of which LOCK files NOT auto-resolvable (only the root package-lock.json is regenerated):" >&2; printf '       • %s\n' "${OTHER_LOCKS[@]}" >&2; }
  return 0
}

# export_conflicts — every path that still needs a human → $CONFLICTS/<path>.{base,dev,feature,merged,hunks}
# (index stages 1/2/3 of the merge worktree = merge-base / dev / feature; a stage that is missing = that
# side deleted the path) and one summary line per path on stderr. Called right before the exit-3 stop,
# while the merge worktree still exists; the export outlives it (the cleanup trap removes only the tree).
export_conflicts() {
  local files=("${CONTENT[@]}" "${MANIFEST[@]}" "${RENAME[@]}") f st have hunks clines side dren fren mb
  [ "$LOCK_RESOLVABLE" -eq 1 ] || files+=("${LOCKS[@]}")
  [ "${#files[@]}" -gt 0 ] || return 0
  rm -rf "$CONFLICTS"; mkdir -p "$CONFLICTS" || return 0
  mb="$(git -C "$REPO" merge-base "origin/$DEV" "origin/$FEATURE" 2>/dev/null)"
  # renames / deletes since the merge-base, per side: "<status>\t<old>[\t<new>]"
  dren="$(git -C "$REPO" diff --name-status -M25% --diff-filter=RD "$mb" "origin/$DEV" 2>/dev/null)"
  fren="$(git -C "$REPO" diff --name-status -M25% --diff-filter=RD "$mb" "origin/$FEATURE" 2>/dev/null)"
  echo >&2
  echo "    Conflict export → $CONFLICTS/   (per file: <path>.base · .dev · .feature · .merged · .hunks)" >&2
  for f in "${files[@]}"; do
    mkdir -p "$(dirname "$CONFLICTS/$f")"
    have="$(git -C "$SCRATCH" ls-files -u -- "$f" | awk '{print $3}' | sort -u | tr -d '\n')"
    for st in 1:base 2:dev 3:feature; do
      [[ "$have" == *"${st%%:*}"* ]] && git -C "$SCRATCH" show ":${st%%:*}:$f" >"$CONFLICTS/$f.${st#*:}" 2>/dev/null
    done
    [ -f "$SCRATCH/$f" ] && cp "$SCRATCH/$f" "$CONFLICTS/$f.merged"
    git -C "$SCRATCH" --no-pager diff --no-color -- "$f" >"$CONFLICTS/$f.hunks" 2>/dev/null
    hunks=0; clines=0
    if [ -f "$SCRATCH/$f" ]; then
      hunks="$(grep -cE '^<{7}( |$)' "$SCRATCH/$f" 2>/dev/null)"; hunks="${hunks:-0}"
      clines="$(awk '/^<<<<<<<( |$)/{c=1;next} /^>>>>>>>( |$)/{c=0;next} c && !/^=======$/ && !/^[|][|][|][|][|][|][|]/{n++} END{print n+0}' "$SCRATCH/$f")"
    fi
    side=""
    [[ "$have" == *2* ]] || side="dev deleted it"
    [[ "$have" == *3* ]] || side="${side:+$side · }the feature deleted it"
    st="$(awk -F'\t' -v p="$f" '$1 ~ /^R/ && $3 == p {print "dev renamed it from " $2; exit} $1 ~ /^R/ && $2 == p {print "dev renamed it to " $3; exit}' <<<"$dren")"
    [ -n "$st" ] && side="${side:+$side · }$st"
    st="$(awk -F'\t' -v p="$f" '$1 ~ /^R/ && ($2 == p || $3 == p) {print "the feature renamed it (" $2 " → " $3 ")"; exit}' <<<"$fren")"
    [ -n "$st" ] && side="${side:+$side · }$st"
    if [ "$hunks" -gt 0 ]; then
      printf '       • %s — %s hunk(s), %s conflicted line(s)%s\n' "$f" "$hunks" "$clines" "${side:+ · $side}" >&2
    else
      printf '       • %s — no markers (modify/delete or rename)%s\n' "$f" "${side:+ · $side}" >&2
    fi
  done
}

# ── DRY-RUN: report + abort ─────────────────────────────────────────────────────────────────────
if [ "$DO_PUSH" -eq 0 ] && [ "$DO_VERIFY" -eq 0 ]; then
  report_categories
  if [ "${#CONTENT[@]}" -gt 0 ]; then
    echo >&2; echo "    Conflict hunks (CONTENT):" >&2
    for f in "${CONTENT[@]}"; do
      echo "    ── $f ──" >&2
      git -C "$SCRATCH" diff -- "$f" 2>/dev/null | sed -n '/^@@/,$p' | sed 's/^/      /' | head -40 >&2
    done
  fi
  if [ "$HUMAN" -eq 0 ] && { [ "${#LOCKS[@]}" -eq 0 ] || [ "$LOCK_RESOLVABLE" -eq 1 ]; }; then
    echo >&2; echo "🟢 Every conflict is covered (human-approved resolutions and/or lock regeneration). Re-run with --push to merge." >&2
    exit 0
  fi
  export_conflicts
  echo >&2; echo "    → $HUMAN file(s) need a human decision. Resolve WITH the user (author rebases the feature onto latest" >&2
  echo "      origin/main + re-push, then re-run; or resolve together). NEVER dev-into-feature." >&2
  exit 3
fi

# ── --push: apply human-approved --take-feature / --take-dev resolutions first ──────────────────────
# SCRATCH is detached at origin/dev and merges the feature in: ours = dev (stage 2), theirs = feature (stage 3).
apply_side() {   # <ours|theirs> <flag-name> <path>... — a side missing the path (deleted there) → git rm
  local side="$1" flag="$2" stage f; shift 2
  [ "$side" = ours ] && stage=2 || stage=3
  for f in "$@"; do
    if git -C "$SCRATCH" ls-files -u -- "$f" | awk '{print $3}' | grep -qx "$stage"; then
      git -C "$SCRATCH" checkout "--$side" -- "$f" 2>/dev/null && git -C "$SCRATCH" add -- "$f" 2>/dev/null \
        || stop "could not apply $flag to $f — resolve with the user."
      ! grep -qE "$CONFLICT_RE" "$SCRATCH/$f" 2>/dev/null || stop "conflict markers still present in $f after $flag — resolve with the user."
    else
      git -C "$SCRATCH" rm -q -f -- "$f" >/dev/null 2>&1 || stop "could not apply $flag (delete) to $f — resolve with the user."
    fi
  done
}
if [ "${#RESOLVED_TF[@]}" -gt 0 ]; then
  echo "→ applying human-approved resolutions (feature side): ${RESOLVED_TF[*]}"
  apply_side theirs --take-feature "${RESOLVED_TF[@]}"
fi
if [ "${#RESOLVED_TD[@]}" -gt 0 ]; then
  echo "→ applying human-approved resolutions (dev side): ${#RESOLVED_TD[@]} file(s)"
  apply_side ours --take-dev "${RESOLVED_TD[@]}"
fi

# ── --push: apply human-approved --apply contents (post-merge fix for a NON-conflicted path the
# auto-merge unioned into something semantically wrong — the human provides the final content) ────
apply_provided

# ── --push: apply human-approved --rm deletions (keep the dev-side delete) ───────────────────────
if [ "${#RESOLVED_RM[@]}" -gt 0 ]; then
  echo "→ applying human-approved deletions (--rm): ${RESOLVED_RM[*]}"
  for f in "${RESOLVED_RM[@]}"; do
    git -C "$SCRATCH" rm -q -f -- "$f" 2>/dev/null || stop "could not apply --rm to $f — resolve with the user."
  done
fi

# ── --push: apply human-approved --resolve resolutions (provided resolved content) ───────────────
if [ "${#RESOLVED_RS[@]}" -gt 0 ]; then
  echo "→ applying human-approved resolutions (provided content): ${RESOLVED_RS[*]}"
  for i in "${!RESOLVED_RS[@]}"; do
    f="${RESOLVED_RS[$i]}"; rf="${RESOLVED_RS_FILES[$i]}"
    [ -s "$rf" ] || stop "provided resolution for $f is EMPTY ($rf) — a truncated extraction, not a decision. Re-extract and re-run."
    ! grep -qE "$CONFLICT_RE" "$rf" 2>/dev/null || stop "conflict markers present in the provided resolution for $f ($rf) — resolve with the user."
    cp "$rf" "$SCRATCH/$f" 2>/dev/null && git -C "$SCRATCH" add "$f" 2>/dev/null \
      || stop "could not apply the provided resolution to $f — resolve with the user."
  done
fi

# ── --push: auto-resolve lock only; STOP if anything else conflicts ──────────────────────────────
if [ "$HUMAN" -gt 0 ]; then
  report_categories
  export_conflicts
  stop "$HUMAN non-mechanical conflict(s) — not auto-resolving. Bring these to the user (see categories above)."
fi
# Only lock conflicts remain, and package.json is clean → regenerate the lock from the merged package.json.
if [ "$LOCK_RESOLVABLE" -eq 1 ]; then
  command -v npm >/dev/null 2>&1 || stop "package-lock.json conflicts but npm is not available to regenerate it."
  echo "→ auto-resolving package-lock.json (regenerating from merged package.json via npm install --package-lock-only)…"
  # Take our (dev) lock as a base so npm has a valid file to update, then regenerate against package.json.
  for lf in "${LOCKS[@]}"; do git -C "$SCRATCH" checkout --ours -- "$lf" 2>/dev/null || true; git -C "$SCRATCH" add "$lf" 2>/dev/null || true; done
  # --ignore-scripts: no node_modules here, so the `prepare` lifecycle (husky) would fail the regeneration.
  if ! ( cd "$SCRATCH" && npm install --package-lock-only --ignore-scripts --no-audit --no-fund >/dev/null 2>&1 || npm install --package-lock-only --ignore-scripts --force --no-audit --no-fund >/dev/null 2>&1 ); then
    stop "npm could not regenerate package-lock.json — resolve the lock with the user."
  fi
  git -C "$SCRATCH" add package-lock.json 2>/dev/null || true
  echo "🟢 package-lock.json regenerated + staged."
fi

# All conflicts resolved (lock only) → complete the merge commit and push.
if [ -n "$(git -C "$SCRATCH" diff --name-only --diff-filter=U)" ]; then
  stop "unexpected unresolved paths remain after auto-resolve — stopping. Resolve with the user."
fi
git -C "$SCRATCH" -c core.hooksPath=/dev/null commit --no-edit >/dev/null 2>&1 || die "could not finalize the merge commit"
if [ "$LOCK_RESOLVABLE" -eq 1 ]; then verify_then_ship "lock"; else verify_then_ship ""; fi
