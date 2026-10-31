#!/usr/bin/env bash
# freshness.sh <KEY> [--fetch] [hot] | --all peers — is everything the ticket stands on fresh? A fast probe (<10 s).
#
# Rows (Ukrainian, one per input), then the gate as the LAST line:
#   гілка        the ticket branch vs origin/main. ONE-BRANCH rule (worktree-setup.sh): a branch whose commits
#                are already in dev is NOT stale by being behind main — it gets fix commits on top, never a rebase.
#   конфлікти    the tree as it stands (uncommitted work included) merged into origin/dev in a THROWAWAY index
#                (a read-only probe): the worktree's own index and files are never touched.
#   сусіди       the same tree merged with every OTHER open ticket's tree (peer_list: a worktree of this repo whose
#                work is not in origin/dev yet — a branch merged to dev drops out; a dirty one counts with its
#                uncommitted work). WHY: the dev forecast cannot see two of OUR branches colliding — the conflict
#                only shows up for whichever reaches dev second. 🟠 per neighbour with a real conflict (first 3 files),
#                one 🔵 for files both changed without a conflict, 🟢 нема. Advice only: never NEEDS-DECISION — the
#                merge commit in merge-to-dev.sh resolves it. Conflicts are git's (merge-tree), not the index's,
#                and only on files BOTH changed (peer_probe: the rest is base drift, the dev row's business); a
#                ticket already in dev counts only what it adds on top (own_base). A conflict after a rename on one
#                side is reported under the new name the other side never touched, so it is not counted (known gap).
#   main checkout · BE (be-lib.sh repo_freshness) · e2e-tests · project.db — reference trees the agents read.
#   READY: … — nothing stale that blocks (🟠 rows on the reference trees are advice, never a stop)
#   NEEDS-DECISION (stale-branch|dev-conflicts|ticket-changed, …) — the ticket branch is behind origin/main and
#                not shipped, and/or the tree conflicts with origin/dev, and/or the Jira ticket got a comment,
#                attachment, description or field edit after research (тікет row): the caller stops and asks
#   ERROR: … — no FE repo
# Exit 0 on READY / NEEDS-DECISION (the last line is the verdict), 1 on ERROR.
#
# --fetch  one `git fetch` per repo first (FE: main + dev · BE: dev · e2e: main), in parallel, then the local
#          main / dev fast-forwarded to them (lib/ff-refs.sh, its 🟠 lines become rows); a ref-lock
#          collision with another session cannot happen: git_fetch queues them. Without it: the refs as last fetched.
# --all peers  instead: every pair of open tickets (the same probe), one 🟠 per conflicting pair with its files in
#          full, 🔵 per pair that only shares files; `READY: peers — <n> пар з конфліктом із <m> (<keys>)`. No cache.
# hot      print instead the dev-only drift — files origin/dev changed since its merge-base with origin/main
#          that still differ from origin/main — one per line (the planner's «гарячі файли»).
#
# Side effect: the HUD's cache `${XDG_RUNTIME_DIR:-/tmp}/istl-cache/freshness/<KEY>.json` (atomic tmp + mv):
#   {"at","head","dev","status","behindMain","shipped","conflicts","error","peers":[{"key","conflicts","overlap"}]}
#   — the HUD reads it instead of running its own merge-tree probe.
set -uo pipefail

USAGE="usage: freshness.sh <KEY> [--fetch] [hot] | freshness.sh --all peers"
KEY="${1:?$USAGE}"
shift
FETCH=0; MODE=probe
if [ "$KEY" = "--all" ]; then
  [ "$*" = "peers" ] || { echo "ERROR: --all takes only 'peers' ($USAGE)"; exit 1; }
  MODE=allpeers; KEY=""; set --
fi
for a in "$@"; do
  case "$a" in
    --fetch) FETCH=1 ;;
    hot) MODE=hot ;;
    *) echo "ERROR: unknown argument '$a' ($USAGE)"; exit 1 ;;
  esac
done

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/../env/be-lib.sh"   # ws.sh (ws_root, fe_repo) · ROOT · BE_DIR · MONO_DIR · repo_freshness — definitions only
. "$SDIR/../lib/ff-refs.sh"
REPO="$(fe_repo 2>&1)" || { echo "ERROR: $REPO"; exit 1; }
WT="$ROOT/.worktrees/$KEY"
E2E_REPO="${ISTL_E2E_REPO:-$ROOT/e2e-tests}"
DB="${CLAUDE_DB:-$ROOT/.claude/project.db}"
DEF="$(git -C "$REPO" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
DEF="${DEF:-main}"
DEV="${WORKTREE_DEV_BRANCH:-dev}"; DEV="${DEV#origin/}"
DEV_SHA="$(git -C "$REPO" rev-parse --verify -q "origin/$DEV" 2>/dev/null || true)"

probe_tree() {   # <worktree> → a commit of the tree as it stands (staged, unstaged, untracked), built in a THROWAWAY
                 # index seeded from a copy of the real one (stat cache → no rehash of every file); the worktree's own
                 # index and files are never touched — only a dangling commit lands in the object store
  sh -c 'set -e
idx=$(mktemp); trap "rm -f \"$idx\"" EXIT
real=$(git -C "$1" rev-parse --path-format=absolute --git-path index)
if [ -f "$real" ]; then cp -p "$real" "$idx"; else GIT_INDEX_FILE="$idx" git -C "$1" read-tree HEAD; fi
export GIT_INDEX_FILE="$idx"
git -C "$1" add -A
git -C "$1" commit-tree "$(git -C "$1" write-tree)" -p HEAD -m freshness-probe' sh "$1" 2>/dev/null
}

merge_probe() {  # <dir> <a> <b> → merge-tree's output (tree id, conflicted paths), then `exit:<its code>`
  git -C "$1" merge-tree --write-tree --name-only --no-messages "$2" "$3" 2>/dev/null
  echo "exit:$?"
}

conflicts_of() { # <merge_probe output> → the conflicted paths, one per line
  sed '/^exit:/,$d' <<<"$1" | sed '/^[[:space:]]*$/d' | tail -n +2
}

own_files() {    # <dir> <commit> [<base>] → the files the commit changed since <base>, else since its merge-base
                 # with origin/main
  local mb="${3:-}"
  [ -n "$mb" ] || mb="$(git -C "$1" merge-base "origin/$DEF" "$2" 2>/dev/null)" || return 0
  git -C "$1" diff --name-only "$mb" "$2" 2>/dev/null
}

own_base() {     # <dir> <HEAD> → where a tree's UNSHIPPED work starts: once HEAD or any commit of its own is in
                 # origin/dev, the last shipped commit (merge-base with dev) — what dev already has is no longer its
                 # diff; else nothing (own_files falls back to the merge-base with origin/main)
  [ -n "$DEV_SHA" ] || return 0
  local ahead
  if git -C "$1" merge-base --is-ancestor "$2" "origin/$DEV" 2>/dev/null; then echo "$2"; return 0; fi
  ahead="$(git -C "$1" rev-list --count "origin/$DEF..$2" 2>/dev/null || echo 0)"
  [ "$ahead" -gt 0 ] && [ "$(git -C "$1" rev-list --count "origin/$DEF..$2" --not "origin/$DEV" 2>/dev/null || echo "$ahead")" -lt "$ahead" ] \
    && git -C "$1" merge-base "$2" "origin/$DEV" 2>/dev/null
  return 0
}

peer_probe() {   # <dir> <tree a> <tree b> [<base a> <base b>] → P_CODE (merge-tree's exit), P_SHARED (files both changed since their
                 # merge-bases with origin/main), P_CONF (the conflicted paths among those shared files). A conflict on a
                 # file only ONE of them changed is base drift — the older branch vs main moved since — and belongs to
                 # that branch's dev forecast (`конфлікти`), not to the pair.
  local out shared
  out="$(merge_probe "$1" "$2" "$3")"
  P_CODE="$(sed -n 's/^exit:\([0-9]*\)$/\1/p' <<<"$out" | tail -1)"
  shared="$(comm -12 <(own_files "$1" "$2" "${4:-}" | sort -u | sed '/^$/d') <(own_files "$1" "$3" "${5:-}" | sort -u | sed '/^$/d'))"
  P_SHARED="$(grep -c . <<<"$shared")"
  P_CONF=()
  [ "$P_CODE" = "1" ] && mapfile -t P_CONF < <(grep -Fxf <(sed '/^$/d' <<<"$shared") <(conflicts_of "$out") 2>/dev/null)
  return 0
}

peer_list() {    # [<KEY> to leave out] → `<key> <tree commit> [<base>]` per open ticket (base: own_base): a worktree of this FE repo with work
                 # that is not in origin/dev yet — commits of its own (HEAD not an ancestor of origin/dev) or an
                 # uncommitted tree; a dirty worktree is probed (its uncommitted work counts), a clean one is its HEAD
  local d k h head common; common="$(git -C "$REPO" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"
  for d in "$ROOT/.worktrees"/*/; do
    k="$(basename "$d")"; [ "$k" = "${1:-}" ] && continue
    [ "$(git -C "$d" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" = "$common" ] || continue
    h="$(git -C "$d" rev-parse --verify -q HEAD 2>/dev/null)" || continue
    head="$h"
    if [ -n "$(git -C "$d" status --porcelain=v1 --untracked-files=all 2>/dev/null | head -1)" ]; then
      h="$(probe_tree "$d")" || continue
    elif [ -n "$DEV_SHA" ] && git -C "$d" merge-base --is-ancestor "$h" "origin/$DEV" 2>/dev/null; then
      continue   # shipped, nothing left to merge (a fix commit on top makes it a neighbour again)
    elif [ "$(git -C "$d" rev-list --count "origin/$DEF..$h" 2>/dev/null)" = "0" ]; then
      continue   # no work of its own
    fi
    [ -n "$h" ] && echo "$k $h $(own_base "$d" "$head")"
  done
}

# ── --all peers: every pair of open tickets, the same probe as the `сусіди` row ──────────────────────
if [ "$MODE" = "allpeers" ]; then
  mapfile -t ALL < <(peer_list)
  pairs=0; red=0
  for ((i = 0; i < ${#ALL[@]}; i++)); do
    read -r ka ta ba <<<"${ALL[i]}"
    for ((j = i + 1; j < ${#ALL[@]}; j++)); do
      read -r kb tb bb <<<"${ALL[j]}"
      pairs=$((pairs + 1))
      peer_probe "$REPO" "$ta" "$tb" "$ba" "$bb"
      if [ "$P_CODE" != "0" ] && [ "$P_CODE" != "1" ]; then
        red=$((red + 1)); echo "🟠 $ka × $kb — пробний мерж не вдався"
      elif [ "${#P_CONF[@]}" -gt 0 ]; then
        red=$((red + 1))
        echo "🟠 $ka × $kb — ${#P_CONF[@]} конфл. (спільних файлів $P_SHARED)"
        printf '     %s\n' "${P_CONF[@]}"
      elif [ "$P_SHARED" -gt 0 ]; then
        echo "🔵 $ka × $kb — $P_SHARED спільних, без конфлікту"
      fi
    done
  done
  [ "${#ALL[@]}" -lt 2 ] && echo "🟢 сусіди — відкритих гілок ${#ALL[@]}, пар нема"
  echo
  echo "READY: peers — $red пар з конфліктом із $pairs ($(printf '%s\n' "${ALL[@]%% *}" | paste -sd' ' -))"
  exit 0
fi

fetch_repo() {   # <dir> <ref>… — git_fetch queues it behind any other fetch of that repo (lib/ff-refs.sh)
  local d="$1"; shift
  git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || return 0
  git_fetch "$d" origin "$@" --quiet 2>/dev/null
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
HEAD_SHA=""; DEV_SHA=""; STATUS_HASH=""; BEHIND=0; SHIPPED=false; CONFLICTS=(); ERR=""; PEERS=""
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

  # ── conflict forecast vs origin/dev — a read-only probe: a throwaway index, nothing in the tree moves ──
  PROBE="$(probe_tree "$WT")"; MY_BASE="$(own_base "$WT" "$HEAD_SHA")"
  if [ -n "$DEV_SHA" ]; then
    out="$([ -n "$PROBE" ] && merge_probe "$WT" "origin/$DEV" "$PROBE")"
    code="$(sed -n 's/^exit:\([0-9]*\)$/\1/p' <<<"$out" | tail -1)"
    if [ "$code" = "0" ]; then
      echo "🟢 конфлікти з origin/$DEV — немає"
    elif [ "$code" = "1" ]; then
      mapfile -t CONFLICTS < <(conflicts_of "$out")
      echo "🔴 конфлікти з origin/$DEV — ${#CONFLICTS[@]}: $(printf '%s\n' "${CONFLICTS[@]##*/}" | head -5 | paste -sd' ' -)$([ "${#CONFLICTS[@]}" -gt 5 ] && echo ' …')"
      DECIDE+=("dev-conflicts")
    else
      ERR="merge-tree probe failed"
      echo "🟠 конфлікти з origin/$DEV — пробний мерж не вдався"
    fi
  fi

  # ── a shipped branch behind origin/main: what merging main in costs, a merge-tree number, never a guess (L-098) ──
  if [ "$SHIPPED" = true ] && [ "$BEHIND" != "0" ] && [ -n "$PROBE" ]; then
    out="$(merge_probe "$WT" "origin/$DEF" "$PROBE")"; mapfile -t MC < <(conflicts_of "$out")
    echo "🔵 влиття origin/$DEF у гілку — ${#MC[@]} конфлікт(ів)$([ "${#MC[@]}" -gt 0 ] && printf ': %s' "$(printf '%s\n' "${MC[@]##*/}" | head -5 | paste -sd' ' -)")"
    # the dev sample: paths our own merges into dev changed by hand (evil-merge content) — the same files want the same hand
    SAMPLE="$(git -C "$WT" log --merges --first-parent "origin/$DEV" --format=%H --grep="$KEY" \
      | while read -r m; do git -C "$WT" show --cc --format= --name-only "$m"; done | sed '/^$/d' | sort -u)"
    [ -z "$SAMPLE" ] || echo "   зразок $DEV — $(wc -l <<<"$SAMPLE") файл(ів) наші мержі правили руками: $(head -5 <<<"$SAMPLE" | xargs -n1 basename | paste -sd' ' -)"
  fi

  # ── сусіди: the same tree vs every other open ticket's tree — advice only, the merge commit resolves it ──
  if [ -n "$PROBE" ]; then
    mapfile -t NEIGHBOURS < <(peer_list "$KEY")
    OVERLAP_ONLY=(); PEER_RED=0
    for row in "${NEIGHBOURS[@]}"; do
      read -r pk ptree pbase <<<"$row"
      peer_probe "$WT" "$PROBE" "$ptree" "$MY_BASE" "$pbase"
      if [ "$P_CODE" != "0" ] && [ "$P_CODE" != "1" ]; then
        echo "🟠 сусід $pk — пробний мерж не вдався"; PEER_RED=1
      elif [ "${#P_CONF[@]}" -gt 0 ]; then
        PEER_RED=1
        echo "🟠 сусід $pk — ${#P_CONF[@]} конфл.: $(printf '%s\n' "${P_CONF[@]##*/}" | head -3 | paste -sd' ' -)$([ "${#P_CONF[@]}" -gt 3 ] && echo ' …') (merge-коміт у merge-to-dev.sh)"
      elif [ "$P_SHARED" -gt 0 ]; then
        OVERLAP_ONLY+=("$pk $P_SHARED")
      fi
      PEERS+="$pk"$'\t'"$(printf '%s\x1f' "${P_CONF[@]}")"$'\t'"$P_SHARED"$'\n'
    done
    if [ "${#NEIGHBOURS[@]}" -eq 0 ]; then
      echo "🟢 сусіди — нема"
    elif [ "${#OVERLAP_ONLY[@]}" -gt 0 ]; then
      echo "🔵 сусіди — спільні файли без конфлікту: $(printf '%s\n' "${OVERLAP_ONLY[@]}" | sed 's/ / · /' | paste -sd',' - | sed 's/,/, /g')"
    elif [ "$PEER_RED" = 0 ]; then
      echo "🟢 сусіди — ${#NEIGHBOURS[@]}: спільних файлів нема"
    fi
  fi
else
  echo "🟤 гілка — worktree ще немає ($WT)"
fi

# ── тікет: Jira змінився після research (L-105) — статус, виконавець, PR і наш FE-Impact не рахуються ─────
TS="$ROOT/.claude/work/$KEY/.ticket-state.json"
if [ -f "$TS" ]; then
  P="$(bash "$SDIR/../jira/jira-fetch.sh" "$KEY" --probe 2>/dev/null | tail -1)"
  case "$P" in
    FRESH*) echo "🟢 тікет — без змін від research" ;;
    STALE*)
      T="$(mktemp -d)"
      if JIRA_OUTDIR="$T" bash "$SDIR/../jira/jira-fetch.sh" "$KEY" >/dev/null 2>&1 && [ -f "$T/.ticket-state.json" ]; then
        D="$(python3 -I - "$TS" "$T/.ticket-state.json" "$KEY" <<'PY'
import json, sys
old, new, key = json.load(open(sys.argv[1])), json.load(open(sys.argv[2])), sys.argv[3]
oc = old.get("comment_fp", {})
for i, fp in new.get("comment_fp", {}).items():
    if oc.get(i) != fp:
        print(f"коментар {i} · {new.get('comments', {}).get(i, '?')} · {'новий' if i not in oc else 'змінено'}")
for i, n in new.get("attachments", {}).items():
    if i not in old.get("attachments", {}) and not n.startswith(f"{key}-FE-IMPACT"):
        print(f"вкладення {i} · {n}")
if old.get("description") != new.get("description"):
    print("опис змінено")
for f, h in new.get("custom", {}).items():
    if f != "Status category" and old.get("custom", {}).get(f) != h:
        print(f"поле {f} змінено")
PY
)"
        if [ -n "$D" ]; then
          echo "🔴 тікет — змінився після research (/dev-research $KEY прочитає дельту):"; sed 's/^/   /' <<<"$D"
          DECIDE+=("ticket-changed")
        else echo "🟢 тікет — змінились лише статус / виконавець / PR"; fi
      else echo "🟠 тікет — STALE, дельту не прочитано: /dev-research $KEY"; fi
      rm -rf "$T" ;;
    *) echo "🟠 тікет — ${P:-probe не відповів}" ;;
  esac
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
  tmp="$(mktemp "$CACHE/.$KEY.XXXXXX")" && FRESH_PEERS="$PEERS" python3 -I - "$tmp" "$HEAD_SHA" "$DEV_SHA" "$STATUS_HASH" "$BEHIND" "$SHIPPED" "$ERR" "${CONFLICTS[@]}" <<'PY' && mv -f "$tmp" "$CACHE/$KEY.json" || rm -f "$tmp"
import json, os, sys, time
out, head, dev, status, behind, shipped, err, *conflicts = sys.argv[1:]
with open(out, "w") as f:
    json.dump({"at": int(time.time() * 1000), "head": head, "dev": dev, "status": status,
               "behindMain": int(behind) if behind.isdigit() else 0, "shipped": shipped == "true",
               "conflicts": conflicts, "error": err or None,
               # one per open neighbour: key, the paths a merge of the two trees conflicts on, the files both changed
               "peers": [{"key": k, "conflicts": [c for c in cs.split("\x1f") if c], "overlap": int(n)}
                         for k, cs, n in (l.split("\t") for l in os.environ.get("FRESH_PEERS", "").splitlines() if l)]}, f)
PY
}

echo
if [ "${#DECIDE[@]}" -gt 0 ]; then
  echo "NEEDS-DECISION ($(IFS=,; echo "${DECIDE[*]}" | sed 's/,/, /g')): $KEY — resolve the 🔴 above before building on this tree"
else
  echo "READY: $KEY fresh"
fi
exit 0
