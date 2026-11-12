#!/usr/bin/env bash
# git-context.sh <TICKET-KEY> [--slug <slug>] [--no-gh] — the GIT half of a ticket's context.
#
# Deterministic and read-only for the TICKET: it never creates or deletes a branch. It does fetch, and
# classify_branches then fast-forwards the LOCAL main / dev to origin (lib/ff-refs.sh — update-ref, never a
# checkout moved, never a merge). Answers the
# four questions /dev-research needs before any work starts:
#   1. which branches already carry this KEY (remote + local, ANY prefix),
#   2. what was already committed for it (commit subjects, not code),
#   3. which PRs exist and what state they're in,
#   4. WHICH BRANCH this ticket should use — continue an existing one, resurrect a deleted one,
#      or cut a new one.
#
# Branch rule (user, 2026-08-07 — refines ONE-BRANCH-PER-TICKET):
#   a ticket keeps ONE branch for its whole life, even after it merges into dev and even when new
#   changes arrive. A NEW branch is cut ONLY when the ticket's work is already in `main` (released) —
#   then continuing the old branch would add commits to something main already has.
#
# Writes .claude/work/<KEY>/git.md (fixed format — research-report.sh reads the frontmatter) and echoes a summary.
# The DECISION is input for the human gate. It comes from lib/git-branch.sh classify_branches — the
# SAME function worktree-setup.sh executes — so git.md's `decision:` and what the worktree step does
# are identical by construction (rules + decision order: the lib header). Honours WORKTREE_BRANCH /
# WORKTREE_NEW_BRANCH like worktree-setup.sh; decisions: CONTINUE · RESURRECT · NEW · NEEDS-DECISION · ERROR.
# ERROR is a STOP like NEEDS-DECISION: an unreachable origin (reason offline) writes `decision: ERROR`,
# never a NEW guessed from a stale view.
set -euo pipefail

KEY=""; SLUG=""; USE_GH=1
while [ $# -gt 0 ]; do
  case "$1" in
    --slug) SLUG="${2:-}"; shift 2 ;;
    --no-gh) USE_GH=0; shift ;;
    -*) echo "usage: git-context.sh <TICKET-KEY> [--slug <slug>] [--no-gh]" >&2; exit 2 ;;
    *) [ -n "$KEY" ] && { echo "ERROR: unexpected argument '$1'" >&2; exit 2; }; KEY="$1"; shift ;;
  esac
done
[ -n "$KEY" ] || { echo "usage: git-context.sh <TICKET-KEY> [--slug <slug>] [--no-gh]" >&2; exit 2; }

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/../lib/ws.sh"
. "$SDIR/../lib/git-branch.sh"
key_ok "$KEY" || { echo "ERROR: not a ticket key: '$KEY' (e.g. ISTL-1234)" >&2; exit 2; }
ROOT="$(ws_root)"
WORK="$ROOT/.claude/work/$KEY"
OUT="$WORK/git.md"

# Discover the Angular repo at runtime (no hardcoded paths; ambiguity is a skip, never a guess).
REPO="$(fe_repo 2>&1)" || { echo "SKIP: $REPO — no git context written." >&2; exit 0; }
git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
  echo "SKIP: $REPO is not a git repo — no git context written." >&2; exit 0; }
KMRE="$(key_msg_re "$KEY")"; KBRE="$(key_branch_re "$KEY")"

# gh pr list can take up to 25 s — start it now, read it after the git work.
PRTMP=""; PR_BG=""
if [ "$USE_GH" = "1" ] && command -v gh >/dev/null 2>&1; then
  PRTMP="$(mktemp)"; trap 'rm -f "$PRTMP"' EXIT
  ( cd "$REPO" && timeout 25 gh pr list --search "$KEY" --state all --limit 20 \
      --json number,state,title,headRefName,baseRefName,url,updatedAt,reviews >"$PRTMP" 2>/dev/null || true ) &
  PR_BG=$!
fi

base_refs "$REPO"; DEF="$BR_DEF"; DEV_BRANCH="$BR_DEV"

# ── slug for a proposed new branch (before the decision: a NEW / resurrect name is built from it) ──
# /dev-research runs this IN PARALLEL with jira-fetch.sh, so on a first visit ticket.md may not exist
# yet. The setup command then carries no slug and worktree-setup.sh reads the title itself at Workspace
# (a passed fallback slug once named branches feature/<KEY>-ticket).
[ -n "$SLUG" ] || SLUG="$(ticket_slug "$WORK/ticket.md" "$KEY")"
SLUG="$(slug_norm "$SLUG")"
SLUG_ARG="${SLUG:+ $SLUG}"
if [ -z "$SLUG" ]; then
  # no ticket.md yet — reuse the topic slug of the newest branch this ticket already had (cosmetic)
  _old="$(git -C "$REPO" for-each-ref --sort=-committerdate --format='%(refname:short)' refs/heads refs/remotes/origin \
    | sed 's#^origin/##' | grep -E "$KBRE" | head -1 || true)"
  _old="${_old##*/}"; SLUG="$(slug_norm "${_old#"$KEY"-}")"
fi

# ── THE branch decision — lib/git-branch.sh classify_branches, the SAME call worktree-setup.sh
# executes (rules in the lib header). It also does the ONE fetch of main + dev + the KEY's heads.
# WORKTREE_BRANCH / WORKTREE_NEW_BRANCH are honoured here too, so `<env> git-context.sh` previews
# exactly what `<env> worktree-setup.sh` will do.
classify_branches "$REPO" "$KEY" "$DEF" "$DEV_BRANCH" "$SLUG" "$ROOT/.worktrees/$KEY" \
  "${WORKTREE_BRANCH:-}" "${WORKTREE_NEW_BRANCH:-}"
# The fetch above takes seconds, so jira-fetch.sh has usually written ticket.md by now: a NEW branch
# gets its real topic and the setup command carries it. Still no title → no invented name either;
# worktree-setup.sh reads the title at Workspace (and refuses a branch without one).
if [ -z "$SLUG_ARG" ] && [ "$CB_DECISION" = NEW ]; then
  SLUG="$(ticket_slug "$WORK/ticket.md" "$KEY")"
  if [ -n "$SLUG" ]; then SLUG_ARG=" $SLUG"; CB_BRANCH="$(free_branch_name "$REPO" "$KEY" "$SLUG")"
  else CB_BRANCH="feature/$KEY-<тема з назви тікета>"; fi
fi
MAIN_REF="$CB_MAIN_REF"; DEV_REF="$CB_DEV_REF"
CANDS=(${CB_CANDS[@]+"${CB_CANDS[@]}"})
devhist() { local d; for d in ${CB_DEVHIST[@]+"${CB_DEVHIST[@]}"}; do [ "$d" = "$1" ] && return 0; done; return 1; }

is_anc() { git -C "$REPO" merge-base --is-ancestor "$1" "$2" 2>/dev/null; }

# KEY-mentioning commits already on main — the "released" signal that survives a squash merge
mapfile -t MAIN_KEY_COMMITS < <(git -C "$REPO" log "$MAIN_REF" -E --grep="$KMRE" --regexp-ignore-case \
  --no-merges --format='%h|%cs|%an|%s' -20 2>/dev/null || true)
mapfile -t DEV_KEY_COMMITS < <([ -n "$DEV_REF" ] && git -C "$REPO" log "$DEV_REF" -E --grep="$KMRE" --regexp-ignore-case \
  --no-merges --not "$MAIN_REF" --format='%h|%cs|%an|%s' -20 2>/dev/null || true)

# ── per-candidate facts (the state comes from the lib; this only renders it) ─
BR_LINES=(); LIVE=(); RELEASED=(); PARTIAL=(); declare -A AHEAD_OF=()
for c in "${CANDS[@]:-}"; do
  [ -n "$c" ] || continue
  IFS=$'\t' read -r name ref state why <<<"$c"
  in_dev="ні"
  ahead_main="$(git -C "$REPO" rev-list --count "$MAIN_REF..$ref" 2>/dev/null || echo '?')"
  AHEAD_OF["$ref"]="$ahead_main"
  [ "$ahead_main" != "0" ] && [ -n "$DEV_REF" ] && is_anc "$ref" "$DEV_REF" && in_dev="так"
  case "$why" in
    empty-released)   in_main="так (робота вже в \`$DEF\`; гілка без власних комітів)" ;;
    empty-fresh)      in_main="н/д (порожня гілка)"; in_dev="н/д (порожня)" ;;
    patch-equivalent) in_main="так (patch-equivalent)" ;;
    squash)           in_main="так (squash — весь diff гілки вже одним комітом у \`$DEF\`)" ;;
    main-moved)       in_main="частково (у \`$DEF\` є коміт(и) з ключем, яких гілка не містить, а в гілки є свої поза ним)" ;;
    cherry-partial)   in_main="частково (частина патчів гілки вже в \`$DEF\`)" ;;
    released-extended) in_main="частково (гілку вже змерджено в \`$DEF\`, після цього в неї додали коміти)" ;;
    *)                in_main="ні" ;;
  esac
  last="$(git -C "$REPO" log -1 --format='%cs' "$ref" 2>/dev/null || echo '?')"
  dh=""; devhist "$name" && dh=" · 🔴 несе історію \`$DEV_BRANCH\` (\`$DEV_BRANCH\` вмерджено в гілку) — продовжувати не можна"
  BR_LINES+=("- \`$ref\` — у \`$DEV_BRANCH\`: $in_dev · у \`$DEF\`: $in_main · $ahead_main коміт(и) поверх \`$DEF\` · останній $last$dh")
  case "$state" in
    live) LIVE+=("$name"$'\t'"$ref") ;;
    released) RELEASED+=("$name"$'\t'"$ref") ;;
    partial) PARTIAL+=("$name"$'\t'"$ref") ;;
  esac
done

# ── commits carrying the KEY (subjects only — never code) ────────────────────
# KEY-grep + --no-merges on purpose: a branch cut long ago carries dozens of other tickets'
# dev merges in `main..branch`, and listing those would drown the ticket's own history.
COMMITS=()
for c in "${LIVE[@]:-}" "${PARTIAL[@]:-}"; do
  [ -n "$c" ] || continue
  ref="${c##*$'\t'}"
  while IFS= read -r l; do [ -n "$l" ] && COMMITS+=("$l|$ref"); done < <(
    git -C "$REPO" log "$MAIN_REF..$ref" -E --grep="$KMRE" --regexp-ignore-case --no-merges \
      --format='%h|%cs|%an|%s' -15 2>/dev/null || true)
done
for l in "${DEV_KEY_COMMITS[@]:-}"; do [ -n "$l" ] && COMMITS+=("$l|$DEV_REF"); done
for l in "${MAIN_KEY_COMMITS[@]:-}"; do [ -n "$l" ] && COMMITS+=("$l|$MAIN_REF"); done

# ── PRs (gh; strict-matched — a bare KEY search false-matches other tickets' bodies) ──
PR_LINES=(); PR_LOOSE=(); PR_NOTE=""; PR_COUNT=0
if [ -n "$PR_BG" ]; then
  wait "$PR_BG" 2>/dev/null || true
  PRJSON="$(cat "$PRTMP" 2>/dev/null || true)"
  if [ -n "$PRJSON" ] && [ "$PRJSON" != "[]" ]; then
    while IFS=$'\t' read -r num st title head base url upd revs; do
      [ -n "$num" ] || continue
      line="- **#$num** \`$st\` \`$head\` → \`$base\` · $title · оновлено ${upd:0:10} · $url"
      if printf '%s\n%s\n' "$head" "$title" | grep -qiE "$KMRE"; then
        # a human review under its PR (L-034: a COMMENTED «поки не мержити» moves no reviewDecision — research
        # read the PR by hand to find it); bots skipped. `reviews`, latest per author: `latestReviews` drops COMMENTED
        [ -n "$revs" ] && line="$line"$'\n'"${revs//$'\x1f'/$'\n'}"
        PR_LINES+=("$line"); PR_COUNT=$((PR_COUNT + 1))
      else
        PR_LOOSE+=("$line")
      fi
    done < <(printf '%s' "$PRJSON" | python3 -c '
import json,re,sys
BOT = re.compile(r"(\[bot\]|-bot|^coderabbit|^github-actions|^dependabot|^copilot|^sonarcloud|^codecov)", re.I)
for p in json.load(sys.stdin):
    last = {}
    for r in p.get("reviews") or []:
        a = r.get("author") or {}
        if a.get("login") and not a.get("is_bot") and not BOT.search(a["login"]) and r.get("state") != "PENDING":
            last[a["login"]] = r
    revs = []
    for r in last.values():
        a = r["author"]
        body = " ".join((r.get("body") or "").split())[:120]
        revs.append("  - 💬 %s %s %s — «%s»" % (a["login"], r.get("state", ""), (r.get("submittedAt") or "")[:10], body))
    print("\t".join([str(p.get(k,"")).replace("\t", " ") for k in ("number","state","title","headRefName","baseRefName","url","updatedAt")] + ["\x1f".join(revs)]))
' 2>/dev/null || true)
  fi
else
  PR_NOTE="▲ \`gh\` недоступний — PR-и не перевірено (дивись Development-панель у тікеті)."
fi

# ── the decision → git.md wording + the exact worktree-setup.sh command (the title's slug passed, so
# a NEW / resurrect name is the same one worktree-setup.sh will build; no title yet → no slug) ──
DECISION="$CB_DECISION"; BRANCH="$CB_BRANCH"; WHY=""
WS="bash .claude/scripts/ticket/worktree-setup.sh $KEY$SLUG_ARG"
SETUP="$WS"
case "$CB_REASON" in
  worktree)
    WHY="worktree \`.worktrees/$KEY\` уже існує на гілці \`$BRANCH\` — рішення вже прийняте, worktree-setup.sh продовжить її." ;;
  pick)
    SETUP="WORKTREE_BRANCH=$BRANCH $WS"
    if [ "$DECISION" = "RESURRECT" ]; then
      WHY="обрано явно (\`WORKTREE_BRANCH\`): воскресити \`$BRANCH\` на змердженому в \`$DEV_BRANCH\` tip \`$(git -C "$REPO" rev-parse --short "$CB_REF")\`."
    else
      WHY="обрано явно (\`WORKTREE_BRANCH\`) — продовжуємо \`$BRANCH\`."
    fi ;;
  live)
    WHY="гілка тікета існує і ще НЕ в \`$DEF\` — правило «одна гілка на тікет»: нові зміни лягають комітами поверх неї (навіть якщо вона вже змержена в \`$DEV_BRANCH\`)." ;;
  resurrect)
    WHY="гілки на origin немає, але робота по ключу вже змержена в \`$DEV_BRANCH\` і ще не в \`$DEF\` — гілку треба воскресити на змердженому tip \`$(git -C "$REPO" rev-parse --short "$CB_REF")\`, а не різати нову від \`$DEF\` (інакше шипнута робота загубиться)." ;;
  opt-out)
    SETUP="WORKTREE_NEW_BRANCH=1 $WS"
    WHY="явний opt-out \`WORKTREE_NEW_BRANCH=1\` — нова гілка від \`origin/$DEF\` (не від \`$DEV_BRANCH\`)." ;;
  released)
    # an explicit loop, not $(for …): with RELEASED empty the loop's last test is false and the failed
    # substitution killed the script under set -e (released ticket whose branch origin deleted → no git.md)
    _rel=""; for r in ${RELEASED[@]+"${RELEASED[@]}"}; do [ -n "$r" ] && _rel+="\`${r%%$'\t'*}\`, "; done; _rel="${_rel%, }"
    WHY="вся робота по ключу вже в \`$DEF\`${_rel:+ (гілк(и): $_rel)} — тому нові зміни йдуть НОВОЮ гілкою від \`origin/$DEF\`." ;;
  main-commits)
    WHY="гілки для ключа немає, а коміти з ключем уже в \`$DEF\` — нова гілка від \`origin/$DEF\`." ;;
  fresh)
    WHY="слідів тікета в git немає — перша гілка від \`origin/$DEF\`." ;;
  multiple-branches)
    SETUP="WORKTREE_BRANCH=<точна-назва> $WS"
    WHY="кілька незакритих гілок несуть цей ключ — одна гілка на тікет, тож обирає людина." ;;
  partial-release)
    SETUP="WORKTREE_BRANCH=$BRANCH $WS   # або WORKTREE_NEW_BRANCH=1 $WS — нова від origin/$DEF"
    if [ "$CB_REF" = "$CB_RES_TIP" ]; then
      WHY="гілки \`$BRANCH\` на origin немає (змержена в \`$DEV_BRANCH\`), частина роботи по ключу вже в \`$DEF\`, а на її tip є ще й інше — воскресити її чи різати нову, вирішує людина."
    else
      WHY="частина роботи по ключу вже в \`$DEF\`, а гілка \`$BRANCH\` має ще й свої коміти поза ним — продовжувати її чи різати нову, вирішує людина."
    fi ;;
  dev-history)
    if [ "$DECISION" = "ERROR" ]; then
      SETUP="WORKTREE_NEW_BRANCH=1 $WS"
      WHY="обрано \`$BRANCH\`, але гілка несе історію \`$DEV_BRANCH\` (\`$DEV_BRANCH\` вмерджено в неї) — продовжити її означає влити \`$DEV_BRANCH\` у фічу, це заборонено. Лише нова гілка від \`origin/$DEF\` (\`WORKTREE_NEW_BRANCH=1\`), diff перенести вручну."
    else
      SETUP="WORKTREE_NEW_BRANCH=1 $WS   # нова від origin/$DEF; diff перенести вручну"
      if [ "$CB_REF" = "$CB_RES_TIP" ] && [ -n "$CB_RES_TIP" ]; then
        WHY="гілки \`$BRANCH\` на origin немає (змержена в \`$DEV_BRANCH\`), але її змерджений tip \`$(git -C "$REPO" rev-parse --short "$CB_REF")\` несе історію \`$DEV_BRANCH\` (\`$DEV_BRANCH\` колись вмерджили в фічу) — воскрешати її не можна: нова гілка від \`origin/$DEF\` (\`WORKTREE_NEW_BRANCH=1\`), diff перенести вручну. Рішення за людиною."
      else
        WHY="гілка \`$BRANCH\` несе історію \`$DEV_BRANCH\` (\`$DEV_BRANCH\` вмерджено в фічу — це вже порушує git flow) — продовжувати її не можна: нова гілка від \`origin/$DEF\` (\`WORKTREE_NEW_BRANCH=1\`), diff перенести вручну, або \`WORKTREE_BRANCH=\` іншої, чистої гілки тікета. Рішення за людиною."
      fi
    fi ;;
  offline)
    SETUP=""
    WHY="не вдалося дістатися \`origin\` — без віддаленої правди рішення по гілці немає (ні NEW, ні CONTINUE). Перевір мережу / VPN / доступ і перезапусти; це STOP, а не нова гілка." ;;
  *)
    SETUP=""; WHY="$CB_MSG" ;;
esac

IN_MAIN_FM="no"; [ "${#RELEASED[@]}" -gt 0 ] && IN_MAIN_FM="yes"
[ "${#PARTIAL[@]}" -gt 0 ] && IN_MAIN_FM="partial"
[ "${#RELEASED[@]}" -eq 0 ] && [ "${#PARTIAL[@]}" -eq 0 ] && [ "${#MAIN_KEY_COMMITS[@]}" -gt 0 ] && IN_MAIN_FM="commits-only"
IN_DEV_FM="no"; [ "${#DEV_KEY_COMMITS[@]}" -gt 0 ] && IN_DEV_FM="yes"
for c in "${LIVE[@]:-}" "${PARTIAL[@]:-}"; do
  [ -n "$c" ] || continue
  ref="${c##*$'\t'}"
  # skip empty branches — "contained in dev" is vacuously true for a branch with no commits
  case "${AHEAD_OF[$ref]:-0}" in 0|'?') continue ;; esac
  [ -n "$DEV_REF" ] && is_anc "$ref" "$DEV_REF" && IN_DEV_FM="yes"
done

# ── write git.md ─────────────────────────────────────────────────────────────
mkdir -p "$WORK"
{
  echo "---"
  echo "ticket: $KEY"
  echo "generated: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "repo: $(basename "$REPO")"
  echo "decision: $DECISION"
  echo "branch: $BRANCH"
  echo "base: origin/$DEF"
  echo "in_main: $IN_MAIN_FM"
  echo "in_dev: $IN_DEV_FM"
  echo "branches: ${#CANDS[@]}"
  echo "commits: ${#COMMITS[@]}"
  echo "prs: $PR_COUNT"
  echo "setup: $SETUP"
  echo "---"
  echo
  echo "# $KEY — Git-контекст"
  echo
  echo "## Рішення по гілці"
  echo
  echo "- **$DECISION** — $WHY"
  echo "- Гілка: \`$BRANCH\`"
  echo "- Команда: \`$SETUP\`"
  echo
  echo "## Гілки тікета"
  echo
  if [ "${#BR_LINES[@]}" -gt 0 ]; then printf '%s\n' "${BR_LINES[@]}"; else echo "Гілок із цим ключем немає — ні на origin, ні локально."; fi
  echo
  echo "## Коміти тікета"
  echo
  if [ "${#COMMITS[@]}" -gt 0 ]; then
    # dedupe by SUBJECT (the same change appears under different SHAs on branch/dev/main after a
    # rebase or a squash merge), newest first, cap the list — `|| true` because head closes the pipe
    printf '%s\n' "${COMMITS[@]}" | sort -t'|' -k2,2r | awk -F'|' '!seen[$4]++' \
      | awk -F'|' 'NR<=12 {printf "- `%s` %s · %s · %s · `%s`\n", $1, $2, $3, $4, $5}
                   END {if (NR>12) printf "- _…ще %d коміт(и) з цим ключем._\n", NR-12}' || true
  else
    echo "Комітів із цим ключем немає."
  fi
  echo
  echo "## Пул реквести"
  echo
  if [ "${#PR_LINES[@]}" -gt 0 ]; then printf '%s\n' "${PR_LINES[@]}"
  elif [ -n "$PR_NOTE" ]; then echo "$PR_NOTE"
  else echo "PR-ів для цього ключа немає."; fi
  if [ "${#PR_LOOSE[@]}" -gt 0 ]; then
    echo
    echo "▲ Нечіткі збіги пошуку (ключа немає ні в назві, ні в гілці — швидше за все чужі PR-и):"
    printf '%s\n' "${PR_LOOSE[@]}"
  fi
} > "$OUT"

# ── stdout summary (what the caller prints/reads; the file has the detail) ───
echo "$DECISION $BRANCH   (base origin/$DEF · in_main:$IN_MAIN_FM · in_dev:$IN_DEV_FM · branches:${#CANDS[@]} · commits:${#COMMITS[@]} · prs:$PR_COUNT)"
echo "why: $WHY"
echo "setup: $SETUP"
echo "wrote: .claude/work/$KEY/git.md"
