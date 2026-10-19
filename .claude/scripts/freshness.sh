#!/usr/bin/env bash
# freshness.sh <KEY> [--fetch] [hot] — is everything the ticket stands on fresh? A fast probe (<10 s).
#
# Rows (Ukrainian, one per input), then the gate as the LAST line:
#   гілка        the ticket branch vs origin/main. ONE-BRANCH rule (worktree-setup.sh): a branch whose commits
#                are already in dev is NOT stale by being behind main — it gets fix commits on top, never a rebase.
#   конфлікти    the tree as it stands (uncommitted work included) merged into origin/dev in a THROWAWAY index
#                (the dev-hud probe): the worktree's own index and files are never touched.
#   main checkout · BE (be-lib.sh repo_freshness) · e2e-tests · project.db — reference trees the agents read.
#   READY: … — nothing stale that blocks (🟠 rows on the reference trees are advice, never a stop)
#   NEEDS-DECISION (stale-branch|dev-conflicts, …) — the ticket branch is behind origin/main and not shipped,
#                and/or the tree conflicts with origin/dev: the caller stops and asks
#   ERROR: … — no FE repo
# Exit 0 on READY / NEEDS-DECISION (the last line is the verdict), 1 on ERROR.
#
# --fetch  one `git fetch` per repo first (FE: main + dev · BE: dev · e2e: main), in parallel, then the local
#          main / dev fast-forwarded to them (lib/ff-refs.sh, its 🟠 lines become rows); a ref-lock
#          collision with another session is retried once. Without it: the refs as last fetched.
# hot      print instead the dev-only drift — files origin/dev changed since its merge-base with origin/main
#          that still differ from origin/main — one per line (the planner's «гарячі файли»).
#
# Side effect: the HUD's cache `${XDG_RUNTIME_DIR:-/tmp}/istl-cache/freshness/<KEY>.json` (atomic tmp + mv):
#   {"at","head","dev","status","behindMain","shipped","conflicts","error"} — the HUD reads it instead of
#   running its own merge-tree probe.
set -uo pipefail

KEY="${1:?usage: freshness.sh <KEY> [--fetch] [hot]}"
shift
FETCH=0; MODE=probe
for a in "$@"; do
  case "$a" in
    --fetch) FETCH=1 ;;
    hot) MODE=hot ;;
    *) echo "ERROR: unknown argument '$a' (usage: freshness.sh <KEY> [--fetch] [hot])"; exit 1 ;;
  esac
done

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/be-lib.sh"   # ws.sh (ws_root, fe_repo) · ROOT · BE_DIR · MONO_DIR · repo_freshness — definitions only
. "$SDIR/lib/ff-refs.sh"
REPO="$(fe_repo 2>&1)" || { echo "ERROR: $REPO"; exit 1; }
WT="$ROOT/.worktrees/$KEY"
E2E_REPO="${ISTL_E2E_REPO:-$ROOT/e2e-tests}"
DB="${CLAUDE_DB:-$ROOT/.claude/project.db}"
DEF="$(git -C "$REPO" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
DEF="${DEF:-main}"
DEV="${WORKTREE_DEV_BRANCH:-dev}"; DEV="${DEV#origin/}"

fetch_repo() {   # <dir> <ref>… — two sessions fetching one repo collide on its ref locks: retry once
  local d="$1"; shift
  git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || return 0
  git -C "$d" fetch origin "$@" --quiet 2>/dev/null && return 0
  sleep 2; git -C "$d" fetch origin "$@" --quiet 2>/dev/null
}

FETCH_FAIL=""; FF_ROWS=""
if [ "$FETCH" = "1" ]; then
  fetch_repo "$REPO" "$DEF" "$DEV" & p_fe=$!
  fetch_repo "$BE_DIR" dev & p_be=$!
  fetch_repo "$MONO_DIR" dev & p_mono=$!
  fetch_repo "$E2E_REPO" main & p_e2e=$!
  wait "$p_fe" || FETCH_FAIL="FE"
  wait "$p_be" || FETCH_FAIL="${FETCH_FAIL:+$FETCH_FAIL, }ispeedtolead-be"
  wait "$p_mono" || FETCH_FAIL="${FETCH_FAIL:+$FETCH_FAIL, }istl-monorepo"
  wait "$p_e2e" || FETCH_FAIL="${FETCH_FAIL:+$FETCH_FAIL, }e2e-tests"
  # a fetch never moves a local branch — move the base ones (checked-out ones stay: their owners move them)
  FF_ROWS="$(ff_local_refs "$REPO" "$DEF" "$DEV"; ff_local_refs "$BE_DIR" main dev; ff_local_refs "$MONO_DIR" main dev; ff_local_refs "$E2E_REPO" main)"
fi

# ── hot: dev-only drift ────────────────────────────────────────────────────────────────────────────
if [ "$MODE" = "hot" ]; then
  mb="$(git -C "$REPO" merge-base "origin/$DEF" "origin/$DEV" 2>/dev/null)" \
    || { echo "ERROR: no merge-base of origin/$DEF and origin/$DEV"; exit 1; }
  hot="$(comm -12 <(git -C "$REPO" diff --name-only "$mb" "origin/$DEV" | sort -u) \
                  <(git -C "$REPO" diff --name-only "origin/$DEF" "origin/$DEV" | sort -u))"
  [ -n "$hot" ] && printf '%s\n' "$hot"
  echo
  echo "READY: hot — $(grep -c . <<<"$hot") file(s) changed on origin/$DEV and not in origin/$DEF"
  exit 0
fi

DECIDE=()
HEAD_SHA=""; DEV_SHA=""; STATUS_HASH=""; BEHIND=0; SHIPPED=false; CONFLICTS=(); ERR=""
DEV_SHA="$(git -C "$REPO" rev-parse --verify -q "origin/$DEV" 2>/dev/null || true)"
[ -n "$FETCH_FAIL" ] && echo "🟠 fetch — не вдався ($FETCH_FAIL): дані з останнього fetch"
# a checked-out branch behind has its own row below (main checkout · BE) — only the other 🟠 lines here
[ -n "$FF_ROWS" ] && grep -v ' checked out at ' <<<"$FF_ROWS"

# ── the ticket branch ──────────────────────────────────────────────────────────────────────────────
if git -C "$WT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  CUR="$(git -C "$WT" branch --show-current 2>/dev/null || echo '?')"
  HEAD_SHA="$(git -C "$WT" rev-parse HEAD)"
  BEHIND="$(git -C "$WT" rev-list --count "HEAD..origin/$DEF" 2>/dev/null || echo 0)"
  AHEAD="$(git -C "$WT" rev-list --count "origin/$DEF..HEAD" 2>/dev/null || echo 0)"
  NOT_IN_DEV="$AHEAD"   # the SHIPPED rule of worktree-setup.sh, verbatim
  if [ "$AHEAD" != "0" ] && [ -n "$DEV_SHA" ]; then
    NOT_IN_DEV="$(git -C "$WT" rev-list --count "origin/$DEF..HEAD" --not "origin/$DEV" 2>/dev/null || echo "$AHEAD")"
    [ "$NOT_IN_DEV" -lt "$AHEAD" ] && SHIPPED=true
  fi
  if [ "$SHIPPED" = true ]; then
    echo "🟢 гілка $CUR — $((AHEAD - NOT_IN_DEV)) з $AHEAD комітів уже в $DEV; $BEHIND позаду origin/$DEF — так і має бути"
  elif [ "$BEHIND" = "0" ]; then
    echo "🟢 гілка $CUR — 0 позаду origin/$DEF"
  else
    echo "🔴 гілка $CUR — $BEHIND позаду origin/$DEF (своїх комітів: $AHEAD) — worktree-setup.sh $KEY підтягне або скаже, що робити"
    DECIDE+=("stale-branch")
  fi
  STATUS_HASH="$(git -C "$WT" status --porcelain=v1 -z --untracked-files=all 2>/dev/null | sha1sum | cut -c1-40)"

  # ── conflict forecast vs origin/dev — the dev-hud probe: a throwaway index, nothing in the tree moves ──
  if [ -n "$DEV_SHA" ]; then
    out="$(sh -c 'set -e
idx=$(mktemp); trap "rm -f \"$idx\"" EXIT
export GIT_INDEX_FILE="$idx"
git -C "$1" rev-parse --verify -q "$2" >/dev/null
git -C "$1" read-tree HEAD
git -C "$1" add -A
c=$(git -C "$1" commit-tree "$(git -C "$1" write-tree)" -p HEAD -m freshness-probe)
set +e
git -C "$1" merge-tree --write-tree --name-only --no-messages "$2" "$c"
echo "exit:$?"' sh "$WT" "origin/$DEV" 2>/dev/null)"
    code="$(sed -n 's/^exit:\([0-9]*\)$/\1/p' <<<"$out" | tail -1)"
    if [ "$code" = "0" ]; then
      echo "🟢 конфлікти з origin/$DEV — немає"
    elif [ "$code" = "1" ]; then
      mapfile -t CONFLICTS < <(sed '/^exit:/,$d' <<<"$out" | sed '/^[[:space:]]*$/d' | tail -n +2)
      echo "🔴 конфлікти з origin/$DEV — ${#CONFLICTS[@]}: $(printf '%s\n' "${CONFLICTS[@]##*/}" | head -5 | paste -sd' ' -)$([ "${#CONFLICTS[@]}" -gt 5 ] && echo ' …')"
      DECIDE+=("dev-conflicts")
    else
      ERR="merge-tree probe failed"
      echo "🟠 конфлікти з origin/$DEV — пробний мерж не вдався"
    fi
  fi
else
  echo "🟤 гілка — worktree ще немає ($WT)"
fi

# ── reference trees the agents read ────────────────────────────────────────────────────────────────
mb_branch="$(git -C "$REPO" branch --show-current 2>/dev/null || echo '')"
mb_behind="$(git -C "$REPO" rev-list --count "HEAD..origin/$DEF" 2>/dev/null || echo '?')"
if [ "$mb_branch" != "$DEF" ]; then
  echo "🟠 main checkout — на '$mb_branch', не на $DEF: агенти читають еталонний код не з того дерева"
elif [ "$mb_behind" = "0" ]; then
  echo "🟢 main checkout — 0 позаду origin/$DEF"
else
  echo "🟠 main checkout — $mb_behind позаду origin/$DEF: агенти й WebStorm MCP бачать старий код (worktree-setup.sh підтягне, якщо він чистий)"
fi

repo_freshness "ispeedtolead-be" "$BE_DIR" || true
repo_freshness "istl-monorepo" "$MONO_DIR" || true

if git -C "$E2E_REPO" rev-parse --git-dir >/dev/null 2>&1; then
  e_br="$(git -C "$E2E_REPO" branch --show-current 2>/dev/null || echo '')"
  e_behind="$(git -C "$E2E_REPO" rev-list --count HEAD..origin/main 2>/dev/null || echo '?')"
  if [ "$e_br" != "main" ]; then echo "🟠 e2e-tests — на '$e_br', не на main"
  elif [ "$e_behind" = "0" ]; then echo "🟢 e2e-tests — 0 позаду origin/main"
  else echo "🟠 e2e-tests — $e_behind позаду origin/main (e2e.sh підтягне на наступному запуску)"; fi
fi

if [ -f "$DB" ] && command -v sqlite3 >/dev/null 2>&1; then
  idx="$(sqlite3 -readonly "$DB" "SELECT value FROM meta WHERE key='fe_head_sha'" 2>/dev/null || true)"
  tip="$(git -C "$REPO" rev-parse "origin/$DEF" 2>/dev/null || true)"
  if [ -z "$idx" ] || [ -z "$tip" ]; then echo "🟠 project.db — не вдалося прочитати, з якого коміту індекс"
  elif [ "$idx" = "$tip" ]; then echo "🟢 project.db — проіндексовано на origin/$DEF ${tip:0:9}"
  else echo "🟠 project.db — індекс ${idx:0:9} ≠ origin/$DEF ${tip:0:9}: claude-reseed.sh"; fi
fi

# ── the HUD's cache (atomic) ───────────────────────────────────────────────────────────────────────
CACHE="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/freshness"
mkdir -p "$CACHE" 2>/dev/null && {
  tmp="$(mktemp "$CACHE/.$KEY.XXXXXX")" && python3 -I - "$tmp" "$HEAD_SHA" "$DEV_SHA" "$STATUS_HASH" "$BEHIND" "$SHIPPED" "$ERR" "${CONFLICTS[@]}" <<'PY' && mv -f "$tmp" "$CACHE/$KEY.json" || rm -f "$tmp"
import json, sys, time
out, head, dev, status, behind, shipped, err, *conflicts = sys.argv[1:]
with open(out, "w") as f:
    json.dump({"at": int(time.time() * 1000), "head": head, "dev": dev, "status": status,
               "behindMain": int(behind) if behind.isdigit() else 0, "shipped": shipped == "true",
               "conflicts": conflicts, "error": err or None}, f)
PY
}

echo
if [ "${#DECIDE[@]}" -gt 0 ]; then
  echo "NEEDS-DECISION ($(IFS=,; echo "${DECIDE[*]}" | sed 's/,/, /g')): $KEY — resolve the 🔴 above before building on this tree"
else
  echo "READY: $KEY fresh"
fi
exit 0
