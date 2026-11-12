#!/usr/bin/env bash
# dev-deployed.sh <KEY> <merged-head-sha> — is the ticket's merged code already IN the build deployed on dev?
# Read-only. `/dev-close` § 1.5 asks it before verify runs the P1 cases on deployed dev.
#
# WHY (2026-11-12, rationale/os-2026-11.md § 8, step 22): we verify `main + ticket` against the remote API, QA tests
# the deployed dev with every other ticket in it — 3 returns came from that difference. A check on deployed dev is
# only meaningful once dev's last successful deploy contains the ticket; before that it would judge the old build.
#
# How: the newest successful runs of the FE repo's «Dev Build & Deploy» workflow on `dev` (gh), and git ancestry —
# the merged head is an ancestor of the run's head sha (origin/dev fetched first). The dev FE URL is the remote API
# host without its `api.` label (`ISTL_DEV_FE` overrides) — read at runtime, never hardcoded (CLAUDE.md § Constraint).
# Git is read in the ticket's worktree, else in the FE checkout found at runtime.
#
# stdout, last line: `READY: deployed <sha9> · <ISO> · <dev FE url>` · `SKIP: <why>` (not there yet, a deploy
# running, gh unavailable) · `ERROR: <why>`. Exit 0 · 0 · 2.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$HERE/../lib/ws.sh"
. "$HERE/../env/be-lib.sh"
KEY=${1:-}; HEAD_SHA=${2:-}
key_ok "$KEY" && [[ "$HEAD_SHA" =~ ^[0-9a-f]{7,40}$ ]] || { echo "ERROR: usage: dev-deployed.sh <KEY> <merged-head-sha>"; exit 2; }
TREE="$(ws_root)/.worktrees/$KEY"
[ -d "$TREE" ] || TREE="$(fe_repo 2>/dev/null)" || TREE=""
[ -n "$TREE" ] && git -C "$TREE" rev-parse --git-dir >/dev/null 2>&1 || { echo "ERROR: no FE git checkout (worktree of $KEY or the main one)"; exit 2; }
command -v gh >/dev/null 2>&1 || { echo "SKIP: gh unavailable — cannot tell what dev runs"; exit 0; }
REPO="$(git -C "$TREE" remote get-url origin 2>/dev/null | sed -E 's#^git@([^:]+):#https://\1/#; s#//[^@/]*@#//#; s#\.git$##; s#/+$##')"
[ -n "$REPO" ] || { echo "ERROR: the FE checkout has no origin"; exit 2; }
git -C "$TREE" fetch -q origin dev 2>/dev/null || true
git -C "$TREE" cat-file -e "$HEAD_SHA^{commit}" 2>/dev/null || { echo "ERROR: $HEAD_SHA is not in $TREE"; exit 2; }

API="$(remote_api 2>/dev/null)"
FE_URL="${ISTL_DEV_FE:-$(sed -E 's#^(https?://)api\.#\1#' <<<"$API")}"
[ -n "$FE_URL" ] || { echo "ERROR: no dev FE url (remote API unknown; set ISTL_DEV_FE)"; exit 2; }

RUNS="$(gh run list -R "$REPO" --branch dev -L 15 --json workflowName,headSha,status,conclusion,createdAt 2>/dev/null)" \
  || { echo "SKIP: gh run list failed — cannot tell what dev runs"; exit 0; }
running=0
while IFS=$'\t' read -r sha st concl at; do
  [ -n "$sha" ] || continue
  git -C "$TREE" cat-file -e "$sha^{commit}" 2>/dev/null || continue
  git -C "$TREE" merge-base --is-ancestor "$HEAD_SHA" "$sha" 2>/dev/null || continue
  if [ "$st" != completed ]; then running=1; continue; fi
  if [ "$concl" = success ]; then echo "READY: deployed ${sha:0:9} · $at · $FE_URL"; exit 0; fi
done < <(jq -r '[.[] | select(.workflowName | test("Dev Build"; "i"))] | sort_by(.createdAt) | reverse | .[]
                | [.headSha, .status, (.conclusion // ""), .createdAt] | @tsv' <<<"$RUNS" 2>/dev/null)
[ "$running" = 1 ] && { echo "SKIP: a dev deploy with the ticket is still running — check again later"; exit 0; }
echo "SKIP: dev's last successful deploy does not contain ${HEAD_SHA:0:9} yet"
