#!/usr/bin/env bash
# worktree-setup.sh <TICKET-KEY> [slug] — deterministic per-ticket worktree bootstrap.
# Contract (per /dev-workspace): main checkout stays on main, untouched; each ticket gets
#   <workspace>/.worktrees/<KEY>  on branch  feature/<KEY>-<slug>  cut from origin/<default>,
#   with node_modules installed so lint/tests/serve work out of the box.
# Idempotent: safe to re-run — reuses existing worktree/branch, installs deps only if missing
# (`npm ci --force`, blocking; a failed install ends in `ERROR: npm ci --force failed (log …)`).
# Deps fast path: before installing, a sibling worktree whose node_modules carries a matching
# `.istl-deps` marker (same lock + patches/ hash, same `node --version`) is COPIED instead (rsync -a,
# real copies — never hardlinks: patch-package / a later npm ci in one tree must not leak into the
# other). ~1 min instead of a 4–6 min install; any mismatch or copy failure falls back to npm ci.
# Branch decision = lib/git-branch.sh classify_branches (same call as git-context.sh → git.md). Env answers:
#   WORKTREE_BRANCH=<name>  continue that existing branch of the KEY (the multi-branch / partial answer)
#   WORKTREE_NEW_BRANCH=1   cut a fresh feature/<KEY>-<slug>[-N] from origin/main (explicit opt-out only)
#   WORKTREE_DRY_RUN=1      print the decision (DRY-RUN: CONTINUE|RESURRECT|NEW …) and change nothing
# Gate contract: the LAST stdout line is always the gate — READY: · NEEDS-DECISION (…) · REFUSED: · ERROR:
# (hard failure) · DRY-RUN: (WORKTREE_DRY_RUN=1). Details print above it.
set -Eeuo pipefail

# gate <exit-code> <line> — print the gate as the final stdout line and exit
gate() { echo; echo "$2"; exit "$1"; }
trap 'rc=$?; echo; echo "ERROR: worktree-setup failed (rc $rc) at line $LINENO: $BASH_COMMAND"; exit "$rc"' ERR

KEY="${1:?usage: worktree-setup.sh <TICKET-KEY> [slug]}"
SLUG="${2:-}"
PULL_STATUS="ok"   # ok | skipped-dirty | ff-failed | critical-diverged — reflected in the final line
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/lib/ws.sh"
. "$SDIR/lib/git-branch.sh"
ROOT="$(ws_root)"
# no slug passed → the ticket's title, the same ticket_slug git-context.sh names branches with
[ -n "$SLUG" ] || SLUG="$(ticket_slug "$ROOT/.claude/work/$KEY/ticket.md" "$KEY")"
# normalize slug: lowercase, alnum+dash only, ≤45 chars; '' stays '' — see name_guard
SLUG="$(slug_norm "$SLUG")"

# Discover the Angular repo at runtime (no hardcoded paths; ambiguity is an error, never a guess).
REPO="$(fe_repo 2>&1)" || gate 1 "$REPO"
git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1 || gate 1 "ERROR: $REPO is not a git repo"

WT="$ROOT/.worktrees/$KEY"
BRANCH="feature/$KEY-$SLUG"

echo "repo:     $REPO"
echo "worktree: $WT"

# Base branch = origin/HEAD default (main), fallback main. PROJECT GIT FLOW
# (user, 2026-07-07): feature branches are CUT FROM MAIN, PR'd into dev for
# testing, and the same feature is merged into main separately at release —
# that is exactly why dev must NEVER be merged into a feature branch.
# Override: WORKTREE_BASE_BRANCH env var.
if [ -n "${WORKTREE_BASE_BRANCH:-}" ]; then
  DEF="$WORKTREE_BASE_BRANCH"
else
  # `|| true`: with origin/HEAD unset the failed pipeline would trip set -e/ERR before the fallback
  DEF="$(git -C "$REPO" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
  DEF="${DEF:-main}"
fi
DEF_BARE="$(printf '%s' "$DEF" | sed 's|^origin/||')"
DEF="$DEF_BARE"   # an override spelled origin/main must not become origin/origin/main below

# Integration branch — used ONLY to detect "this branch was already merged into dev" (so we
# continue it instead of rebasing/recreating). NEVER a base for a worktree. Override for a repo
# that calls it something else; the git-flow guard above still refuses it as a BASE.
DEV_BRANCH="${WORKTREE_DEV_BRANCH:-dev}"
DEV_BRANCH="${DEV_BRANCH#origin/}"

# GUARD (base-checkout-on-main — user rule 2026-07-15): the main checkout MUST sit on the
# default branch ($DEF_BARE / main). Worktrees are cut from the REMOTE origin/$DEF ref, so a
# worktree is fine regardless — but the scout/planner/analysis read the base checkout for
# REFERENCE code, and when it's parked on another branch (e.g. dev) they read the WRONG tree.
# That drift produced a bad ISTL-7348 analysis. Refuse loudly and let the human fix it, unless
# they opt out on purpose. Runs on every invocation (incl. freshness re-runs) so drift can't hide.
REPO_BRANCH="$(git -C "$REPO" branch --show-current 2>/dev/null || echo '')"
if [ -n "$REPO_BRANCH" ] && [ "$REPO_BRANCH" != "$DEF_BARE" ]; then
  echo "  The Agentic OS contract keeps the main checkout on '$DEF_BARE' — agents read reference code from it, so a stray branch (dev/feature/…) yields wrong analysis."
  echo "  → Put it back:  git -C \"$REPO\" checkout $DEF_BARE   (stash or commit any WIP there first), then re-run."
  echo "  → Or override on purpose:  WORKTREE_ALLOW_NONMAIN_CHECKOUT=1 $(basename "$0") $KEY ${SLUG:-}"
  [ -n "${WORKTREE_ALLOW_NONMAIN_CHECKOUT:-}" ] \
    || gate 1 "NEEDS-DECISION (base-checkout-branch): the main checkout at $REPO is on '$REPO_BRANCH', not '$DEF_BARE'."
  echo "  (WORKTREE_ALLOW_NONMAIN_CHECKOUT set — continuing despite base checkout on '$REPO_BRANCH')"
fi

# GUARD (project git flow, ABSOLUTE — user rule 2026-07-07, no exceptions):
# feature branches are cut STRICTLY from main. Cutting from an integration branch
# (dev/master/staging) is FORBIDDEN — it drags other tickets' commits toward main at
# release AND can pull in dev-only tripwire code (learned the hard way on ISTL-7101 r2).
# This refuses the forbidden base no matter who set WORKTREE_BASE_BRANCH. If the code
# you need only lives on dev: cut from main, PORT the diff (usually applies clean), and
# verify the dev-combination on the dev ENV or a throwaway detached checkout — never a branch.
case "$(printf '%s' "$DEF" | tr '[:upper:]' '[:lower:]')" in
  dev|develop|development|master|staging|stage|release)
    echo "  Feature branches are cut STRICTLY from main (PRs still target dev)."
    echo "  Need dev-only code? Cut from main, port the diff, verify on the dev env — not a branch."
    gate 1 "REFUSED: base branch '$DEF' is forbidden by project git flow." ;;
esac
# a custom WORKTREE_DEV_BRANCH that names the base would make the integration branch the base — refuse
[ "$DEF" != "$DEV_BRANCH" ] || gate 1 "REFUSED: base branch '$DEF' is the integration branch (WORKTREE_DEV_BRANCH='$DEV_BRANCH') — forbidden by project git flow."

# ── THE branch decision — lib/git-branch.sh classify_branches, the SAME call git-context.sh makes for
# git.md, so what /dev-research reported and what this script does cannot disagree. The rules (one
# branch per ticket; released → new branch; partial release → the user picks; resurrect a deleted
# dev-merged branch; WORKTREE_BRANCH / WORKTREE_NEW_BRANCH answers) live in the lib header.
# Every path below either attaches an EXISTING branch of this KEY or cuts from origin/$DEF — never dev.
MAIN_REF="origin/$DEF_BARE"
[ -d "$WT" ] || [ -n "${WORKTREE_DRY_RUN:-}" ] || {
  mkdir -p "$ROOT/.worktrees"
  # stale metadata from an rm -rf'ed worktree makes `worktree add` fail "already registered"
  git -C "$REPO" worktree prune
}
echo "→ git fetch origin $DEF $DEV_BRANCH (+ $KEY's branches)"
classify_branches "$REPO" "$KEY" "$DEF" "$DEV_BRANCH" "$SLUG" "$WT" "${WORKTREE_BRANCH:-}" "${WORKTREE_NEW_BRANCH:-}"
[ "$CB_FETCH_OK" = "1" ] || gate 1 "ERROR: ${CB_MSG:-git fetch origin $DEF failed — cannot decide the branch against a stale main}"

# annotate a candidate with its dev-merge state + last commit date (decision support)
brinfo() {
  local ref="$1" m="not in $DEV_BRANCH"
  [ -n "$CB_DEV_REF" ] && git -C "$REPO" merge-base --is-ancestor "$ref" "$CB_DEV_REF" 2>/dev/null && m="merged into $DEV_BRANCH"
  printf '%s · last commit %s' "$m" "$(git -C "$REPO" log -1 --format=%cs "$ref" 2>/dev/null || echo '?')"
}
list_cands() {   # every candidate with its state; released ones are shown but never offered
  local c n r st
  for c in "${CB_CANDS[@]}"; do
    n="${c%%$'\t'*}"; r="${c#*$'\t'}"; r="${r%%$'\t'*}"; st="${c#*$'\t'*$'\t'}"; st="${st%%$'\t'*}"
    case "$st" in
      released) echo "    $n   (already in $DEF_BARE — released, not a candidate)" ;;
      partial)  echo "    $n   (PARTLY in $DEF_BARE already · $(brinfo "$r"))" ;;
      *)        echo "    $n   ($(brinfo "$r"))" ;;
    esac
  done
}
dry_exit() { if [ -n "${WORKTREE_DRY_RUN:-}" ]; then echo "DRY-RUN: $1"; exit 0; fi; }
# A branch name outlives everything once pushed, so its topic is never invented: no slug (no title in
# ticket.md, none passed) or the old placeholder `ticket` stops here instead of cutting
# feature/<KEY>- / feature/<KEY>-ticket (2026-10-06: two tickets got -ticket from a research race).
name_guard() {
  case "$PICK" in
    "feature/$KEY-"|"feature/$KEY--"[0-9]*|"feature/$KEY-ticket"|"feature/$KEY-ticket-"[0-9]*)
      gate 0 "NEEDS-DECISION (no-topic): no ticket title to name the branch ('$PICK') — run /dev-research $KEY first, or pass a topic: worktree-setup.sh $KEY <slug>" ;;
  esac
}
PICK="$CB_BRANCH"

case "$CB_DECISION" in
  ERROR)
    if [ "$CB_REASON" = "bad-pick" ]; then
      echo "  $KEY's existing branches:"
      [ "${#CB_CANDS[@]}" -gt 0 ] && list_cands || echo "    (none — omit WORKTREE_BRANCH to start this ticket's single branch)"
      gate 1 "ERROR: $CB_MSG (listed above)"
    fi
    gate 1 "ERROR: $CB_MSG" ;;
  NEEDS-DECISION)
    if [ "$CB_REASON" = "multiple-branches" ]; then
      # More than one UNRELEASED branch for this KEY (what the one-branch rule prevents, but history has
      # some). NEVER auto-pick — the user chooses which single branch to continue.
      echo "  $KEY's open branches (one branch per ticket — the user picks THE one to continue):"
      list_cands
      echo "  → Continue one:  WORKTREE_BRANCH=<exact-branch-name> worktree-setup.sh $KEY"
      gate 0 "NEEDS-DECISION (multiple-branches): $KEY has more than one open branch — pick one (listed above)."
    fi
    if [ "$CB_REASON" = "dev-history" ]; then
      # dev was merged INTO this branch (forbidden): continuing or resurrecting it puts dev into a feature.
      echo "  '$PICK' carries $DEV_BRANCH history — commits from $DEV_BRANCH's own line are in origin/$DEF..$PICK (dev was merged into it)."
      [ "$CB_REF" = "$CB_RES_TIP" ] && [ -n "$CB_RES_TIP" ] \
        && echo "  ('$PICK' is gone from origin; its tip merged into $DEV_BRANCH at $(git -C "$REPO" rev-parse --short "$CB_RES_TIP") — NOT resurrected)"
      [ "${#CB_CANDS[@]}" -gt 0 ] && list_cands
      echo "  It is NOT continued. → A fresh branch from origin/$DEF, then port the diff by hand:"
      echo "      WORKTREE_NEW_BRANCH=1 worktree-setup.sh $KEY $SLUG"
      echo "  (or WORKTREE_BRANCH=<another, clean branch of $KEY> if one is listed above)"
      gate 0 "NEEDS-DECISION (dev-history): '$PICK' carries $DEV_BRANCH history — cut fresh from origin/$DEF and port the diff (above)."
    fi
    # partial-release: part of the ticket is already in main, the branch carries more on top
    echo "  '$PICK' has commits main does not have, but part of $KEY's work is ALREADY in $DEF_BARE."
    [ "${#CB_CANDS[@]}" -gt 0 ] && list_cands
    [ "$CB_REF" = "$CB_RES_TIP" ] && [ -n "$CB_RES_TIP" ] \
      && echo "  ('$PICK' is gone from origin; it was merged into $DEV_BRANCH at $(git -C "$REPO" rev-parse --short "$CB_RES_TIP"))"
    echo "  → Continue it:            WORKTREE_BRANCH=$PICK worktree-setup.sh $KEY"
    echo "  → Or a fresh branch from origin/$DEF:  WORKTREE_NEW_BRANCH=1 worktree-setup.sh $KEY $SLUG"
    gate 0 "NEEDS-DECISION (partial-release): part of $KEY is already in $DEF_BARE and '$PICK' carries more — continue it or cut fresh (above)." ;;
esac

if [ "$CB_REASON" = "worktree" ]; then
  echo "✓ worktree already exists (branch: $PICK) — reusing"
  dry_exit "CONTINUE $PICK (worktree already checked out)"
elif [ "$CB_DECISION" = "CONTINUE" ]; then
  [ "$CB_REASON" = "pick" ] && case "$(branch_state "$REPO" "$MAIN_REF" "$KEY" "$CB_REF" | cut -f1)" in
    released) echo "▲ WORKTREE_BRANCH=$PICK: its work is already in $DEF_BARE — continuing it ON PURPOSE (new commits may re-ship released work)." ;;
    partial)  echo "▲ WORKTREE_BRANCH=$PICK: part of $KEY is already in $DEF_BARE — continuing it as chosen." ;;
  esac
  if git -C "$REPO" show-ref --verify --quiet "refs/heads/$PICK"; then
    [ "$PICK" = "$BRANCH" ] || echo "→ ONE-BRANCH rule: $KEY already lives on '$PICK' — continuing it (ignoring slug '$SLUG')"
    echo "→ local branch $PICK exists — attaching worktree to it   ($(brinfo "$PICK"))"
    dry_exit "CONTINUE $PICK (local branch)"
    git -C "$REPO" worktree add "$WT" "$PICK"
  else
    [ "$PICK" = "$BRANCH" ] || echo "→ ONE-BRANCH rule: $KEY already lives on 'origin/$PICK' — continuing it (ignoring slug '$SLUG')"
    echo "→ continuing origin/$PICK (local tracking branch + worktree)   ($(brinfo "origin/$PICK"))"
    dry_exit "CONTINUE $PICK (origin branch)"
    git -C "$REPO" worktree add "$WT" -b "$PICK" --track "origin/$PICK"
  fi
elif [ "$CB_DECISION" = "RESURRECT" ]; then
  # Merged into dev, branch since deleted from origin: resurrect it at exactly the merged tip (the
  # merge's 2nd parent — `--no-ff` keeps it reachable). Cutting from main would lose the shipped work.
  echo "→ ONE-BRANCH rule: $KEY was already merged into $DEV_BRANCH on '$PICK' but that branch is gone from origin."
  echo "  Resurrecting it at the tip that was merged ($(git -C "$REPO" rev-parse --short "$CB_REF")) — NOT cutting a new branch from $DEF (that would lose the shipped work)."
  name_guard
  dry_exit "RESURRECT $PICK at $(git -C "$REPO" rev-parse --short "$CB_REF")"
  git -C "$REPO" worktree add --no-track "$WT" -b "$PICK" "$CB_REF"
else   # NEW — always from origin/$DEF
  case "$CB_REASON" in
    released) echo "→ ONE-BRANCH rule (released): $KEY's work is already in $DEF_BARE — its old branch is finished."
              echo "  Cutting a NEW branch '$PICK' from origin/$DEF for the new changes (continuing a main-merged branch would re-ship what main already has)."
              for c in "${CB_CANDS[@]}"; do echo "  → Continue the old one anyway:  WORKTREE_BRANCH=${c%%$'\t'*} worktree-setup.sh $KEY"; break; done ;;
    opt-out)  echo "→ WORKTREE_NEW_BRANCH=1: cutting a fresh branch '$PICK' from origin/$DEF as asked." ;;
  esac
  name_guard
  echo "→ creating NEW branch $PICK from origin/$DEF + worktree"
  dry_exit "NEW $PICK from origin/$DEF"
  # --no-track: cut FROM origin/main, never tracking it — an @{u} of origin/main makes a bare
  # push/pull/status talk to main. The real upstream (origin/<branch>) is set by /dev-push's `push -u`.
  git -C "$REPO" worktree add --no-track "$WT" -b "$PICK" "origin/$DEF"
fi

# Keep the branch fresh (user rule: always pull) — runs for BOTH paths, so re-attaching
# to a KEPT branch (worktree was dropped, branch stayed) is checked too, not just a
# pre-existing worktree dir. SAFE cases auto-resolve; CRITICAL cases only report —
# the caller/user decides (never auto-merge/rebase). A just-created worktree is at
# origin/$DEF so BEHIND=0 and this is a no-op line.
# A DIRTY tree is still fast-forwarded: nothing is committed before step 8, so refusing on any
# uncommitted change stopped every /dev-push pre-flight. `merge --ff-only` is itself the safety check —
# git refuses, and changes nothing (HEAD, index, files), when an incoming commit touches a locally
# modified/staged file or would overwrite an untracked one; unrelated local changes are carried over.
# Only that refusal is skipped-dirty, naming the overlapping files.
CUR="$(git -C "$WT" branch --show-current 2>/dev/null || echo '?')"
BEHIND="$(git -C "$WT" rev-list --count "HEAD..origin/$DEF")"
AHEAD="$(git -C "$WT" rev-list --count "origin/$DEF..HEAD")"

# SHIPPED = some of this branch's commits are ALREADY merged into dev. Then "diverged from main" is
# NOT a problem to resolve: the branch is mid-life, dev holds its commits, and rebasing it onto main
# would rewrite SHAs dev already has (duplicate commits + a re-conflict on every later re-merge —
# the pain that used to push us into cutting a second branch). One branch per ticket: keep it as is,
# commit the fix on top, re-merge with /dev-merge.
SHIPPED=0; NOT_IN_DEV="$AHEAD"
if [ "$AHEAD" != "0" ] && git -C "$WT" rev-parse --verify --quiet "origin/$DEV_BRANCH" >/dev/null; then
  NOT_IN_DEV="$(git -C "$WT" rev-list --count "origin/$DEF..HEAD" --not "origin/$DEV_BRANCH")"
  [ "$NOT_IN_DEV" -lt "$AHEAD" ] && SHIPPED=1
fi

if [ "$SHIPPED" = "1" ]; then
  PENDING=""; [ "$NOT_IN_DEV" != "0" ] && PENDING=" ($NOT_IN_DEV not merged yet)"
  echo "✓ CONTINUING $CUR — $((AHEAD - NOT_IN_DEV))/$AHEAD commit(s) already merged into $DEV_BRANCH$PENDING"
  echo "  ONE-BRANCH rule: do NOT rebase and do NOT fast-forward this branch to origin/$DEF — its commits are in $DEV_BRANCH already."
  echo "  Behind origin/$DEF by $BEHIND — that is EXPECTED and fine. Commit the fix on top, then re-merge with /dev-merge $KEY."
elif [ "$BEHIND" = "0" ]; then
  echo "✓ already up to date with origin/$DEF (local commits: $AHEAD)"
elif FFOUT="$(LC_ALL=C git -C "$WT" merge --ff-only "origin/$DEF" 2>&1)"; then
  KEPT=""; [ -n "$(git -C "$WT" status --porcelain)" ] && KEPT=" — uncommitted changes kept (the incoming commits do not touch them)"
  echo "→ fast-forwarded $CUR by $BEHIND commit(s) to origin/$DEF ($(git -C "$WT" log --oneline -1))$KEPT"
elif [ "$AHEAD" = "0" ]; then
  # no local commits → a fast-forward was possible, so git refused over the working tree. It lists the
  # files TAB-indented (LC_ALL=C pins the wording); an empty list = some other failure (e.g. index.lock).
  OVERLAP="$(printf '%s\n' "$FFOUT" | sed -n 's/^\t//p' | sort -u | paste -sd' ' - || true)"
  if [ -n "$OVERLAP" ]; then
    PULL_STATUS="skipped-dirty"
    echo "⚠ PULL SKIPPED: origin/$DEF moved by $BEHIND and its commits touch file(s) with uncommitted/untracked changes here: $OVERLAP"
    echo "  git refused the fast-forward and changed nothing. Decide per file (commit, or set the local change aside), then re-run."
  else
    PULL_STATUS="ff-failed"
    echo "⚠ PULL FAILED: origin/$DEF moved by $BEHIND but the fast-forward failed: $(printf '%s\n' "$FFOUT" | grep -E '^(fatal|error):' | head -1 || true)"
  fi
else
  PULL_STATUS="critical-diverged"
  echo "⚠ CRITICAL — NEEDS USER DECISION: branch has $AHEAD local commit(s) (none in $DEV_BRANCH yet) and origin/$DEF moved by $BEHIND."
  echo "  Only option: rebase onto origin/$DEF (may conflict). Merging $DEF INTO a feature branch is FORBIDDEN by project rules. NOT rebasing automatically."
fi

# Stacked tickets — informational, never a gate: commits in origin/$DEF..HEAD whose subject leads with
# ANOTHER ticket's [KEY] ride along into this ticket's PR and its dev merge. Sometimes on purpose (a
# ticket stacked on its prerequisite branch), so it is only said out loud — never a surprise at ship.
OTHER="$(git -C "$WT" log --format=%s "origin/$DEF..HEAD" 2>/dev/null \
  | sed -nE 's/^\[([A-Z][A-Z0-9]*-[0-9]+)\].*/\1/p' | grep -vxF "$KEY" || true)"
if [ -n "$OTHER" ]; then
  echo "⚠ branch carries $(grep -c . <<<"$OTHER") commit(s) of $(sort -u <<<"$OTHER" | paste -sd, - | sed 's/,/, /g') — they ship with this ticket's PR/merge (informational, not a gate)"
fi

# Node version sanity (engines is advisory — warn, don't fail)
WANT="$(python3 -c "import json;print(json.load(open('$WT/package.json')).get('engines',{}).get('node',''))" 2>/dev/null || true)"
HAVE="$(node -v 2>/dev/null | sed 's/^v//' | cut -d. -f1 || true)"
if [ -n "$WANT" ] && [ -n "$HAVE" ]; then
  WANT_MAJOR="$(printf '%s' "$WANT" | grep -o '[0-9]\+' | head -1 || true)"
  [ "$HAVE" = "$WANT_MAJOR" ] || echo "⚠ node v$HAVE, package.json engines wants $WANT — usually fine, but if install/build acts up: nvm use $WANT_MAJOR"
fi

# Install deps only if missing/stale (marker: node_modules newer than lockfile). BLOCKING on purpose:
# the serve /dev-workspace starts right after this, and every later step, needs node_modules.
# `npm ci --force` is the project's install command (its CI uses it: @lithiumjs/angular's peer range
# conflicts with the pinned Angular major, so a plain `npm ci` always hits ERESOLVE). No fallback to
# `npm install --legacy-peer-deps`: that rewrites package-lock.json and drops peers — a failure here is
# reported, never papered over with a different lock.
#
# Copy-before-install: node_modules/.istl-deps (`key=<sha16> node=<vX.Y.Z>`) is written ONLY after a
# finished install/copy, so its presence means "complete". The key hashes package-lock.json AND the
# patches/ dir, because postinstall runs patch-package — same lock with different patches is a different
# tree. Husky (`prepare`) is not re-run by a copy; it only sets the shared repo's core.hooksPath, which
# every worktree already inherits. Path-bearing caches (.cache, .vite) are left out of the copy.
DEPS_MARK=".istl-deps"
NODE_V="$(node --version 2>/dev/null || echo none)"
deps_key() {   # <dir> → sha16 of package-lock.json + patches/** (sorted), empty if no lock
  [ -f "$1/package-lock.json" ] || return 0
  { cat "$1/package-lock.json"
    if [ -d "$1/patches" ]; then find "$1/patches" -type f -print0 | sort -z | xargs -0 -r cat; fi
  } | sha256sum | cut -c1-16
}
write_deps_mark() { printf 'key=%s node=%s\n' "$(deps_key "$WT")" "$NODE_V" > "$WT/node_modules/$DEPS_MARK"; }
copy_deps_from_sibling() {   # 0 = node_modules copied from a matching sibling, 1 = none usable
  local want src tmp
  want="key=$(deps_key "$WT") node=$NODE_V"
  for src in "$ROOT"/.worktrees/*; do
    [ "$src" = "$WT" ] && continue
    [ "$(cat "$src/node_modules/$DEPS_MARK" 2>/dev/null)" = "$want" ] || continue
    [ -f "$src/node_modules/.package-lock.json" ] || continue
    tmp="$ROOT/.worktrees/.deps-copy/${WT##*/}.$$"   # same fs (mv is a rename), outside the git tree
    rm -rf "$tmp"; mkdir -p "${tmp%/*}"
    echo "→ copying node_modules from ${src##*/} (same lock + patches, node $NODE_V)"
    if rsync -a --exclude=/.cache --exclude=/.vite --exclude=/.angular "$src/node_modules/" "$tmp/" \
       && [ "$(cat "$src/node_modules/$DEPS_MARK" 2>/dev/null)" = "$want" ] \
       && [ -f "$tmp/.package-lock.json" ]; then
      rm -rf "$WT/node_modules" && mv "$tmp" "$WT/node_modules" && return 0
    fi
    # source changed under us (a concurrent npm ci) or the copy failed — try the next one
    rm -rf "$tmp"
    echo "▲ copy from ${src##*/} failed or its deps changed mid-copy — trying the next source"
  done
  return 1
}

if [ -d "$WT/node_modules" ] && [ "$WT/node_modules" -nt "$WT/package-lock.json" ]; then
  echo "✓ node_modules present and newer than lockfile — skipping install"
  # backfill the marker for trees installed before it existed, so they can seed later copies
  [ -f "$WT/node_modules/$DEPS_MARK" ] || [ ! -f "$WT/node_modules/.package-lock.json" ] || write_deps_mark || true
elif copy_deps_from_sibling; then
  touch "$WT/node_modules"
  echo "✓ node_modules copied — npm ci skipped"
else
  NPMLOG="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/$KEY/npm-ci.log"
  mkdir -p "${NPMLOG%/*}"
  echo "→ npm ci --force — this can take a few minutes (log $NPMLOG)"
  if (cd "$WT" && npm ci --force --prefer-offline --no-audit --no-fund) >"$NPMLOG" 2>&1; then
    touch "$WT/node_modules"
    write_deps_mark || true
    echo "✓ npm ci --force done ($(grep -E '^added [0-9]+' "$NPMLOG" | tail -1 || true))"
  else
    # a half-written node_modules is newer than the lock — age it so the next run reinstalls
    [ -d "$WT/node_modules" ] && touch -d @0 "$WT/node_modules" 2>/dev/null || true
    echo "🔴 npm ci --force failed — last lines:"
    tail -n 20 "$NPMLOG" | sed 's/^/   /' || true
    gate 1 "ERROR: npm ci --force failed (log $NPMLOG) — worktree $WT is checked out but has no usable node_modules"
  fi
fi

# Register the worktree as a VCS root in WebStorm (.idea/vcs.xml) so its branch
# shows up in the IDE's git widget alongside the 3 main repos. Idempotent.
VCSXML="$ROOT/.idea/vcs.xml"
if [ -f "$VCSXML" ]; then
  # advisory: a broken/locked vcs.xml must not fail a READY worktree (the `if !` keeps it off the ERR trap)
  if ! python3 - "$VCSXML" ".worktrees/$KEY" <<'PY'
import sys, xml.etree.ElementTree as ET
path, rel = sys.argv[1], sys.argv[2]
want = '$PROJECT_DIR$/' + rel
tree = ET.parse(path)
comp = tree.getroot().find(".//component[@name='VcsDirectoryMappings']")
if comp is None:
    comp = ET.SubElement(tree.getroot(), 'component', {'name': 'VcsDirectoryMappings'})
if any(m.get('directory') == want for m in comp.findall('mapping')):
    print(f"✓ IDE vcs.xml already maps {rel}")
else:
    m = ET.SubElement(comp, 'mapping', {'directory': want, 'vcs': 'Git'})
    ET.indent(tree.getroot(), space='  ')
    tree.write(path, encoding='UTF-8', xml_declaration=True)
    print(f"→ registered {rel} in .idea/vcs.xml (WebStorm git widget will show its branch)")
PY
  then
    echo "▲ could not register .worktrees/$KEY in .idea/vcs.xml — the IDE git widget will not show it (worktree is fine)"
  fi
fi

# Cache the discovered GitHub repo URL for link building (status line + /dev-push PR links).
# Runtime discovery — never hardcoded, keeps the Agentic OS independent of the FE sub-project.
# Idempotent: rewrite only when missing or changed.
GHCACHE="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo"   # machine state, not a ticket artifact
# userinfo stripped (https://user:token@host/…): a credential in the remote URL never lands in a cache or a doc
GHURL="$(git -C "$WT" remote get-url origin 2>/dev/null | sed -E 's#^git@([^:]+):#https://\1/#; s#//[^@/]*@#//#; s#\.git$##; s#/+$##' || true)"
if [ -n "$GHURL" ] && [ "$GHURL" != "$(cat "$GHCACHE" 2>/dev/null)" ]; then
  mkdir -p "$(dirname "$GHCACHE")" && printf '%s\n' "$GHURL" > "$GHCACHE"
fi

# Machine-readable final line: orchestrator gates on it (exit code stays 0 by design).
if [ "$PULL_STATUS" = "ok" ]; then
  gate 0 "READY: $WT  (branch: $(git -C "$WT" branch --show-current))"
else
  gate 0 "NEEDS-DECISION ($PULL_STATUS): $WT  (branch: $(git -C "$WT" branch --show-current)) — resolve the ⚠ above before implementing"
fi
