#!/usr/bin/env bash
# ship-preflight.sh <KEY> [--pr-only] [--scan-only] [--pre-push [--reviews-read]] [--no-gh] — what /dev-push needs to know before the commit gate, in ONE call.
#
# WHY: /dev-push assembled this by hand on every run — ~33 commands per run over 36 runs (2026-10-06 …
# 10-15): `git status` / `git diff` / `diff --staged` / `log` / `rev-parse` on the FE tree, the same on the
# e2e worktree, a grep of the diff for secrets and debug leftovers, `gh pr list` before and after the push.
# All of it is deterministic, so it is answered here for 0 tokens and the skill only judges the result.
#
# READ-ONLY: no fetch (the skill fetches at step 0(b)), no write, no ref moved. The age of the last fetch
# is printed so a stale view is visible. gh failures degrade to one line, never abort.
#
# Sections (each a `## ` header, lines ragged and compact):
#   branch   name, merge-base vs origin/main, commits ahead / behind origin/main, how many of the branch's own
#            commits origin/dev already has, and FOREIGN commits — branch commits not naming the KEY that
#            origin/dev carries (dev flowed into the feature; git-flow rule 3)
#   tree     staged / modified / untracked counts and every file changed vs the merge-base (committed +
#            working tree + untracked), grouped by area (src/app/<1>/<2>, else the top two path segments)
#   scan     ADDED lines only (diff vs the merge-base + whole untracked files), text sources only:
#            secret · debug (console.log|debug|trace, debugger — under src/, tests/, pages/ only: a CLI script under
#            scripts/ logs on purpose) · focus (fdescribe / fit / .only, spec files) ·
#            stub (`throw new Error('not implemented')` under src/ — the spec-author's compile-only stub left behind) ·
#            fa-icon (a Font Awesome icon in src/ — FA leaves the app, its subset font draws a missing glyph as nothing;
#            the hit names the <app-icon> to use) · lib-css · key-comment (the ticket key in a comment — the user's code-style rule) · localhost (outside
#            environments/ and specs)
#   e2e      e2e-tests/.worktrees/<KEY>: branch, uncommitted / untracked, unpushed, its own focus/debug scan
#   check    work/<KEY>/check.md's last round (written by `fe-check.sh gate` at the end of /dev-implement): PASS on the very tree
#            being shipped, or a reason — never ran · last round not PASS · the tree moved since (files named). /dev-push
#            runs no tsc / lint / suite / build / e2e of its own (user, 2026-10-16: «запускатися повинно один раз»);
#            a moved tree is checked again by /dev-push (fe-check gate). Skipped like `ac` when nothing is uncommitted or unpushed.
#   ac       ac-status.sh --ship: each criterion's ★ ran and passed on the tree being shipped (ticket files
#            unchanged since); skipped without work/<KEY>/plan.md + scenarios.md, and when nothing is
#            uncommitted or unpushed; judged by its LAST line (UNPROVEN=n · SHIP-READY · SKIP:) — anything else
#            (a crash) is the reason «ac-status --ship gave no verdict»
#   pr       `gh pr list --head <branch> --state all` on the FE repo: number, state, base, draft, mergeable,
#            assignees, url (--pr-only prints just this section — the step-7 re-check after the push) · a 🔴 line
#            and a reason for every human review / comment (not ours, not a bot) newer than state.md's last
#            `ship done:` — ISTL-7706 (L-034): a COMMENTED review «поки не мержити» moves no reviewDecision, so
#            nothing showed it, and round 4 was force-pushed and its FE-Impact re-uploaded over it. No `ship done`
#            yet → no review lines (nothing of ours was there to answer)
# --pre-push: step 6's last check before `git push` — the worktree clean, the last review round not FAIL, HEAD's tree
#   = check.md's last PASS round's tree. `READY:` / `REFUSED: <why>` (exit 1). A file left out of the commit was part
#   of the tree the check and the review judged. A review newer than our last push → NEEDS-DECISION, never READY, until
#   the person read it and still pushes (`--reviews-read`). READY names the push itself (L-035: after an approved
#   rebase the skill knew only the plain push and handed the force-push to the person): origin/<br> absent or an
#   ancestor of HEAD → `push -u origin <br>`; rebased and no branch commit in origin/dev → `push
#   --force-with-lease=<br>:<sha> -u origin <br>` (the blocker allows the lease form); rebased after a commit
#   reached dev → `REFUSED: rebased after dev` (git-flow rule 3).
# --scan-only prints just `## scan` and the verdict, no gh — /dev-implement's check runs it before its gate, so a debug /
# focus / key-comment hit is removed BEFORE the one gate run, not after it (ISTL-7787: a key comment found at
# /dev-push re-ran the gate and the e2e set).
#
# Last line:
#   READY: <files> file(s) · <commits> commit(s) · <pr>          nothing blocks the commit gate
#   READY: nothing to ship — …                                     FE and e2e clean, nothing unpushed, an open PR
#   READY: committed and pushed — only the PR is left …            the same, but no open PR (step 7 opens it)
#   NEEDS-DECISION (<reason>[; <reason>…])                        scan hits · foreign dev commits · an open
#                                                                  PR whose base is not dev · >1 open PR ·
#                                                                  a human review since our last push ·
#                                                                  a branch name without the KEY · a ★ not
#                                                                  proven on the shipped tree (`ac: n headline(s)…`)
#   ERROR: <why>                                                   no worktree, no merge-base, bad usage
# Exit: 0 for READY / NEEDS-DECISION · 1 ERROR · 2 usage.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../lib/git-branch.sh"

KEY=""; PR_ONLY=0; USE_GH=1; SCAN_ONLY=0; PRE_PUSH=0; REVIEWS_READ=0
USAGE="ERROR: usage: ship-preflight.sh <KEY> [--pr-only] [--scan-only] [--pre-push [--reviews-read]] [--no-gh]"
while [ $# -gt 0 ]; do
  case "$1" in
    --pr-only) PR_ONLY=1; shift ;;
    --pre-push) PRE_PUSH=1; shift ;;
    --reviews-read) REVIEWS_READ=1; shift ;;
    --scan-only) SCAN_ONLY=1; USE_GH=0; shift ;;
    --no-gh) USE_GH=0; shift ;;
    -*) echo "$USAGE"; exit 2 ;;
    *) [ -n "$KEY" ] && { echo "ERROR: unexpected argument '$1'"; exit 2; }; KEY="$1"; shift ;;
  esac
done
[[ "$KEY" =~ ^[A-Z][A-Z0-9]*-[0-9]+$ ]] || { echo "$USAGE"; exit 2; }
WS=$(ws_root); WT="${SHIP_PREFLIGHT_WT:-$WS/.worktrees/$KEY}"; EWT="${SHIP_PREFLIGHT_E2E_WT:-$WS/e2e-tests/.worktrees/$KEY}"
[ -e "$WT/.git" ] || { echo "ERROR: no ticket worktree $WT"; exit 1; }
g() { git -C "$WT" "$@"; }
BR=$(g symbolic-ref --quiet --short HEAD 2>/dev/null || echo "")
REASONS=()

# the last `review done (…)` line of state.md says FAIL → that round never ships, whatever was approved
review_failed() { grep -E '^review done \(' "$1/state.md" 2>/dev/null | tail -n 1 | grep -q '^review done (FAIL'; }

# ── pr: started first, read last (gh pr list can take seconds) ─────────────────────────────────────
PRTMP=""; PR_BG=""; SLUG=""
if [ "$USE_GH" = "1" ] && [ -n "$BR" ] && command -v gh >/dev/null 2>&1; then
  URL="$(sed -E 's#//[^@/]*@#//#; s#/+$##; s#\.git$##' "${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo" 2>/dev/null | head -1 || true)"
  [ -n "$URL" ] || URL="$(g remote get-url origin 2>/dev/null | sed -E 's#^git@([^:]+):#https://\1/#; s#//[^@/]*@#//#; s#\.git$##; s#/+$##')"
  SLUG="$(sed -E 's#^https?://[^/]+/##' <<<"$URL")"
  if [[ "$SLUG" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
    PRTMP="$(mktemp)"
    # an early ERROR exit must not leave the gh job behind to re-create $PRTMP after it was removed
    trap 'kill "$PR_BG" 2>/dev/null; wait "$PR_BG" 2>/dev/null; rm -f "$PRTMP" "$PRTMP.err"' EXIT
    ( timeout 15 gh pr list -R "$SLUG" --head "$BR" --state all --limit 10 \
        --json number,state,baseRefName,isDraft,mergeable,url,assignees,title,reviews,comments >"$PRTMP" 2>"$PRTMP.err"
      rc=$?
      if [ "$rc" = 124 ]; then echo "gh-failed: timed out after 15 s" >"$PRTMP"
      elif [ "$rc" != 0 ]; then echo "gh-failed: $(head -c 160 "$PRTMP.err" | tr '\n' ' ')" >"$PRTMP"; fi
      rm -f "$PRTMP.err" ) &
    PR_BG=$!
  fi
fi

# the review check's two inputs: SINCE = our last push (state.md's last `ship done:`), ME = our gh login, cached
# per boot like gh-repo (one `gh api user` per machine start, not per run)
SINCE="$(grep -oE '^ship done: [0-9T:+.Z-]+' "${SHIP_PREFLIGHT_WORK:-$WS/.claude/work/$KEY}/state.md" 2>/dev/null | tail -n 1 | cut -c12-)"
ME=""
if [ -n "$PR_BG" ] && [ -n "$SINCE" ]; then
  MEF="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-login"
  ME="$(head -1 "$MEF" 2>/dev/null)"
  if [ -z "$ME" ]; then
    ME="$(timeout 10 gh api user -q .login 2>/dev/null || true)"
    [ -n "$ME" ] && mkdir -p "${MEF%/*}" 2>/dev/null && printf '%s\n' "$ME" >"$MEF" 2>/dev/null
  fi
fi

PR_SUMMARY="no PR"
pr_section() {   # pr_section [reviews] — `reviews`: only the review lines + reasons (--pre-push)
  echo "## pr"
  if [ "$USE_GH" = "0" ]; then echo "  skipped (--no-gh)"; return; fi
  if [ -z "$BR" ]; then echo "  detached HEAD — no branch to look up"; return; fi
  if [ -z "$PR_BG" ]; then echo "  gh unavailable or repo unknown (${SLUG:-no slug}) — PR state not checked"; PR_SUMMARY="PR unknown"; return; fi
  wait "$PR_BG" 2>/dev/null
  local out
  out="$(python3 -I - "$PRTMP" "$KEY" "$SINCE" "$ME" "${1:-all}" <<'PY'
import json, re, sys
from datetime import datetime
raw = open(sys.argv[1]).read().strip()
SINCE, ME, ONLY_REVIEWS = sys.argv[3], sys.argv[4], sys.argv[5] == "reviews"
BOT = re.compile(r"(\[bot\]|-bot|^coderabbit|^github-actions|^dependabot|^copilot|^sonarcloud|^codecov)", re.I)

def ts(v):
    try:
        return datetime.fromisoformat(v.replace("Z", "+00:00"))
    except ValueError:
        return None

def reviews(p):   # every human review / comment on an open PR newer than our last push
    since = ts(SINCE) if SINCE else None
    if not since:
        return
    for r in (p.get("reviews") or []) + (p.get("comments") or []):
        a = r.get("author") or {}
        who, at = a.get("login"), r.get("submittedAt") or r.get("createdAt") or ""
        if not who or who == ME or (not ME and r.get("viewerDidAuthor")) or a.get("is_bot") or BOT.search(who):
            continue
        when = ts(at)
        if not when or when <= since:
            continue
        body = " ".join((r.get("body") or "").split())[:140]
        st = r.get("state")
        print("LINE  🔴 %s · %s · %s — «%s»" % (who, st or "COMMENT", at, body))
        print("REASON PR #%s: %s %s since our last push — read it before pushing over it"
              % (p.get("number"), who, st.lower() if st else "commented"))

if raw.startswith("gh-failed") or not raw:
    print("LINE  🟠 gh pr list failed — " + (raw[10:].strip() or "no output") + " (PR state unknown)")
    print("SUMMARY PR unknown"); sys.exit()
try:
    prs = json.loads(raw)
except Exception:
    print("LINE  🟠 gh pr list returned no JSON (PR state unknown)"); print("SUMMARY PR unknown"); sys.exit()
if not prs:
    print("LINE  none for this branch — step 7 opens one after the push"); print("SUMMARY no PR yet"); sys.exit()
opn = [p for p in prs if p.get("state") == "OPEN"]
if ONLY_REVIEWS:
    for p in opn:
        reviews(p)
    sys.exit()
for p in prs:
    who = ",".join(a.get("login", "?") for a in p.get("assignees") or []) or "NO ASSIGNEE"
    flags = []
    if p.get("isDraft"): flags.append("draft")
    if p.get("state") == "OPEN" and p.get("mergeable") == "CONFLICTING": flags.append("CONFLICTING with base — CI does not run")
    print("LINE  #%s %s → %s · %s · %s%s · %s" % (p.get("number"), p.get("state"), p.get("baseRefName"),
          p.get("mergeable", "?").lower(), who, (" · " + ", ".join(flags)) if flags else "", p.get("url")))
    if p.get("state") == "OPEN" and p.get("baseRefName") != "dev":
        print("REASON open PR #%s targets %s, not dev" % (p.get("number"), p.get("baseRefName")))
    if p.get("state") == "OPEN" and who == "NO ASSIGNEE":
        print("NOTE  🟠 PR #%s has no assignee — set it (gh api fallback in the skill)" % p.get("number"))
    if p.get("state") == "OPEN":
        reviews(p)
if len(opn) > 1:
    print("REASON %d open PRs for one branch" % len(opn))
if opn:
    print("SUMMARY PR #%s open → %s" % (opn[0].get("number"), opn[0].get("baseRefName")))
else:
    last = prs[0]
    print("SUMMARY PR #%s %s — a push needs a NEW follow-up PR" % (last.get("number"), last.get("state", "").lower()))
PY
)"
  local l
  while IFS= read -r l; do
    case "$l" in
      "LINE  "*) echo "  ${l#LINE  }" ;;
      "NOTE  "*) echo "  ${l#NOTE  }" ;;
      "REASON "*) REASONS+=("${l#REASON }") ;;
      "SUMMARY "*) PR_SUMMARY="${l#SUMMARY }" ;;
    esac
  done <<<"$out"
}

verdict() {   # verdict <ready-text>
  if [ "${#REASONS[@]}" -gt 0 ]; then
    local out="" r
    for r in "${REASONS[@]}"; do out="${out:+$out; }$r"; done
    echo "NEEDS-DECISION ($out)"
  else
    echo "READY: $1"
  fi
}

# ── --pre-push: the one check between the commit and `git push` — HEAD is exactly the tree that was checked ──
if [ "$PRE_PUSH" = "1" ]; then
  PWD_="${SHIP_PREFLIGHT_WORK:-$WS/.claude/work/$KEY}"
  DIRTY="$(g status --porcelain 2>/dev/null)"
  if [ -n "$DIRTY" ]; then
    head -8 <<<"$DIRTY" | sed 's/^/  /'
    echo "REFUSED: $(grep -c . <<<"$DIRTY") uncommitted / untracked file(s) — the commit is not the tree the check and the review judged"; exit 1
  fi
  if [ -f "$PWD_/state.md" ]; then
    review_failed "$PWD_" && { echo "REFUSED: the last review round is FAIL — it never ships (/dev-implement, then /dev-review)"; exit 1; }
    CH="$(grep '^## round ' "$PWD_/check.md" 2>/dev/null | tail -n 1)"
    CT="$(grep -oE 'tree [0-9a-f]{40}' <<<"$CH" | tail -n 1 | cut -c6-)"
    HT="$(g rev-parse 'HEAD^{tree}' 2>/dev/null)"
    [ -n "$CH" ] || { echo "REFUSED: no check round in check.md — run fe-check.sh $KEY gate"; exit 1; }
    [ "${CH##* · }" = PASS ] || { echo "REFUSED: check.md's last round is not PASS — ${CH#\#\# }"; exit 1; }
    [ "$CT" = "$HT" ] || { echo "REFUSED: HEAD's tree ${HT:0:12} is not the checked tree ${CT:0:12} — run fe-check.sh $KEY gate on what is committed"; exit 1; }
  fi
  [ -n "$BR" ] || { echo "REFUSED: detached HEAD — no branch to push"; exit 1; }
  # the push command: a plain push unless the branch was rebased; a lease only while dev has none of it
  PUSH="git -C $WT push -u origin $BR"
  if ORB="$(g rev-parse -q --verify "refs/remotes/origin/$BR" 2>/dev/null)" && ! g merge-base --is-ancestor "$ORB" HEAD 2>/dev/null; then
    if g rev-parse -q --verify origin/dev >/dev/null 2>&1 \
       && [ "$(g rev-list --count "$ORB" ^origin/main 2>/dev/null)" != "$(g rev-list --count "$ORB" ^origin/main ^origin/dev 2>/dev/null)" ]; then
      echo "REFUSED: rebased after dev — never force over a dev-merged branch"; exit 1
    fi
    PUSH="git -C $WT push --force-with-lease=$BR:$ORB -u origin $BR"
  fi
  # a human review since our last push: read before pushing over it (L-034)
  if [ "$REVIEWS_READ" = 1 ]; then
    echo "  🔵 --reviews-read: reviews since the last push were read at the gate"
  elif [ "$USE_GH" = 1 ]; then
    pr_section reviews
    [ "${#REASONS[@]}" -gt 0 ] && echo "  🔵 read it, then --pre-push --reviews-read once the person still pushes"
  fi
  verdict "HEAD is the checked tree ($BR) · push: $PUSH"; exit 0
fi

if [ "$PR_ONLY" = "1" ]; then
  pr_section
  verdict "$PR_SUMMARY"
  exit 0
fi

# ── branch ─────────────────────────────────────────────────────────────────────────────────────────
MB=$(g merge-base origin/main HEAD 2>/dev/null) || { echo "ERROR: no merge-base with origin/main in $WT"; exit 1; }
FH="$(g rev-parse --path-format=absolute --git-common-dir 2>/dev/null)/FETCH_HEAD"
AGE="never"; [ -f "$FH" ] && AGE="$(( ($(date +%s) - $(stat -c %Y "$FH")) / 60 )) min ago"
AHEAD=$(g rev-list --count origin/main..HEAD 2>/dev/null || echo 0)
BEHIND=$(g rev-list --count HEAD..origin/main 2>/dev/null || echo 0)
HAS_DEV=0; g rev-parse -q --verify origin/dev >/dev/null 2>&1 && HAS_DEV=1
KRE="$(key_msg_re "$KEY")"
OWN_IN_DEV=0; FOREIGN=()
if [ "$AHEAD" -gt 0 ] && [ "$HAS_DEV" = "1" ]; then
  while IFS=$'\t' read -r sha subj; do
    [ -n "$sha" ] || continue
    indev=0; g merge-base --is-ancestor "$sha" origin/dev 2>/dev/null && indev=1
    if grep -qE "$KRE" <<<"$subj"; then
      [ "$indev" = "1" ] && OWN_IN_DEV=$((OWN_IN_DEV + 1))
    elif [ "$indev" = "1" ]; then
      FOREIGN+=("${sha:0:9} $subj")
    fi
  done < <(g log --format='%H%x09%s' --no-merges origin/main..HEAD 2>/dev/null)
fi
MERGES=$(g rev-list --count --merges origin/main..HEAD 2>/dev/null || echo 0)
# what the push would send: commits not on the branch's upstream (no upstream yet → every commit ahead)
if UPSTREAM=$(g rev-parse --abbrev-ref '@{u}' 2>/dev/null); then
  UNPUSHED=$(g rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0); UPS_TXT="unpushed vs $UPSTREAM $UNPUSHED"
else
  UNPUSHED=$AHEAD; UPS_TXT="no upstream yet ($AHEAD commit(s) to push)"
fi

[ "$SCAN_ONLY" = 1 ] && exec 3>&1 1>/dev/null      # --scan-only: branch + tree are computed, not printed
echo "## branch"
echo "  ${BR:-DETACHED HEAD} · merge-base ${MB:0:9} · origin refs fetched $AGE"
echo "  ahead of origin/main $AHEAD · behind $BEHIND$([ "$HAS_DEV" = "1" ] && [ "$AHEAD" -gt 0 ] && echo " · own commits already in origin/dev $OWN_IN_DEV") · $UPS_TXT"
[ -n "$BR" ] && ! grep -qE "$(key_branch_re "$KEY")" <<<"$BR" && REASONS+=("branch $BR does not carry $KEY")
[ -z "$BR" ] && REASONS+=("detached HEAD — commit on the ticket branch")
if [ "${#FOREIGN[@]}" -gt 0 ]; then
  echo "  🔴 ${#FOREIGN[@]} commit(s) from origin/dev that do not name $KEY — dev flowed into the feature:"
  printf '     %s\n' "${FOREIGN[@]:0:8}"
  REASONS+=("${#FOREIGN[@]} foreign dev commit(s) in the branch")
fi
[ "$MERGES" -gt 0 ] && echo "  🟠 $MERGES merge commit(s) on the branch since origin/main"
if [ "$BEHIND" -gt 0 ]; then
  if [ "$OWN_IN_DEV" -gt 0 ]; then echo "  🔵 behind origin/main by $BEHIND — a commit is in dev, so no rebase (fix commits on the same branch)"
  else echo "  🔵 behind origin/main by $BEHIND — worktree-setup.sh (step 0a) decides ff / rebase"; fi
fi

# ── tree ───────────────────────────────────────────────────────────────────────────────────────────
PORC="$(g status --porcelain 2>/dev/null)"
STAGED=$(grep -c '^[MADRC]' <<<"$PORC" || true)
MODIFIED=$(grep -c '^.[MD]' <<<"$PORC" || true)
UNTR=$(grep -c '^??' <<<"$PORC" || true)
CHANGED="$( { g diff --name-only "$MB" 2>/dev/null; g ls-files --others --exclude-standard 2>/dev/null; } | sort -u)"
NFILES=$(grep -c . <<<"$CHANGED" || true)
echo "## tree"
echo "  staged $STAGED · modified $MODIFIED · untracked $UNTR · files changed vs merge-base $NFILES"
if [ "$NFILES" -gt 0 ]; then
  AREAS="$(awk -F/ '{ if ($1=="src" && $2=="app" && NF>4) a=$1"/"$2"/"$3"/"$4; else if (NF>2) a=$1"/"$2; else a=$0; n[a]++; f[a]=f[a] (f[a]?", ":"") $NF }
           END { for (a in n) printf "  %3d  %s  — %s\n", n[a], a, (length(f[a])>100 ? substr(f[a],1,97)"…" : f[a]) }' <<<"$CHANGED" | sort -k1,1nr -k2,2)"
  NAREAS=$(grep -c . <<<"$AREAS" || true)
  head -15 <<<"$AREAS"
  [ "$NAREAS" -gt 15 ] && echo "  … $((NAREAS - 15)) more area(s), $(tail -n +16 <<<"$AREAS" | awk '{s+=$1} END{print s}') file(s)"
fi

# ── scan: added lines only ─────────────────────────────────────────────────────────────────────────
# scan_added <tree> <base> — prints "<kind>\t<file>:<line>\t<text>" for each hit
scan_added() {
  local tree=$1 base=$2
  {
    git -C "$tree" diff -U0 --no-color --no-ext-diff "$base" -- . ':(exclude)package-lock.json' ':(exclude)*.svg' 2>/dev/null \
      | awk '/^diff --git /{h=1; next}
             h && /^\+\+\+ /{f=substr($0,7); sub(/\t$/, "", f); h=0; next}
             /^@@/{h=0; split($3,a,","); n=substr(a[1],2)+0; next}
             !h && /^\+/{print f "\t" n "\t" substr($0,2); n++}'
    git -C "$tree" ls-files --others --exclude-standard -z 2>/dev/null | while IFS= read -r -d '' u; do
      case "$u" in *.ts|*.js|*.mjs|*.html|*.scss|*.json) ;; *) continue ;; esac
      [ -f "$tree/$u" ] && awk -v f="$u" '{print f "\t" NR "\t" $0}' "$tree/$u"
    done
  } | python3 -I -c '
import re, sys
key = sys.argv[1]
TEXT = re.compile(r"\.(ts|js|mjs|cjs|html|scss|css|json)$")
SECRET = re.compile(r"""(-----BEGIN [A-Z ]*PRIVATE KEY|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{36}|xox[baprs]-[A-Za-z0-9-]{10,}|sk_live_[A-Za-z0-9]{16,}|eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.|(api[_-]?key|secret|passw(or)?d|token|auth)["\x27]?\s*[:=]\s*["\x27][^"\x27\s]{12,}["\x27])""", re.I)
DEBUG = re.compile(r"(\bconsole\.(log|debug|trace|dir)\s*\(|^\s*debugger\s*;?\s*$|\bdebugger;)")
FOCUS = re.compile(r"(\b(fdescribe|fit|fcontext)\s*\(|\b(describe|it|test|context)\.only\s*\()")   # test.fail is the e2e repo\x27s @known-bug convention: e2e-results.py records it red instead
FA = re.compile(r"\bfa[srlbd]?\s+fa-([a-z0-9-]+)|\bfa-(?:solid|regular|light|brands)\s+fa-([a-z0-9-]+)")
LOCAL = re.compile(r"https?://(localhost|127\.0\.0\.1|0\.0\.0\.0)(:\d+)?")
KEYC = re.compile(r"((?<!:)//|/\*|^\s*\*|<!--).*\b" + re.escape(key) + r"\b") if key else None  # `https://…` is not a comment
FAKE = re.compile(r"fake|mock|dummy|stub|test|example|placeholder|x{6,}", re.I)
for ln in sys.stdin:
    try:
        f, n, t = ln.rstrip("\n").split("\t", 2)
    except ValueError:
        continue
    if not TEXT.search(f) or f.endswith(("package-lock.json", ".min.js")):
        continue
    spec = re.search(r"\.(spec|test|e2e)\.[jt]s$", f) is not None
    s = t.strip()
    kind = None
    generic = SECRET.search(t)
    if generic and spec and FAKE.search(generic.group(0)):
        generic = None  # a spec fixture value (`token: \x27fake-token-for-tests\x27`) is not a secret
    if (generic and "environment" not in f.lower()) or re.search(r"-----BEGIN [A-Z ]*PRIVATE KEY|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{36}", t):
        kind = "secret"
    elif FOCUS.search(t) and spec:
        kind = "focus"
    elif DEBUG.search(t) and not s.startswith(("//", "*", "/*")) and f.startswith(("src/", "tests/", "pages/")):
        kind = "debug"
    elif not spec and f.startswith("src/") and re.search(r"throw new Error\(\s*[\x27\x22`]not implemented", t, re.I):
        kind = "stub"   # the spec-author\x27s compile-only stub, never replaced
    elif not spec and f.startswith("src/") and f.endswith((".html", ".ts")) and FA.search(t):
        kind = "fa-icon"   # Font Awesome leaves the app; its subset font draws a missing glyph as nothing (L-055)
        m = FA.search(t); s = "%s → <app-icon name=\"%s\">" % (s[:80], m.group(1) or m.group(2))
    elif KEYC and KEYC.search(t):
        kind = "key-comment"
    elif LOCAL.search(t) and not spec and "environment" not in f.lower() and not f.endswith(".json"):
        kind = "localhost"
    if kind:
        print("%s\t%s:%s\t%s" % (kind, f, n, s[:110]))
' "$KEY"
}

[ "$SCAN_ONLY" = 1 ] && { exec 1>&3 3>&-; REASONS=(); }
# lib-css judges only what this round can still change: lines a merged round shipped to dev were judged in
# that round, so its base is the branch's last commit in dev when that descends from the main one (L-084, as L-074 for lint)
LMB=$(g merge-base origin/dev HEAD 2>/dev/null) && g merge-base --is-ancestor "$MB" "$LMB" 2>/dev/null || LMB=$MB
# a key-comment on a line already in origin/dev is shipped code: editing it only risks a dev conflict
HITS="$(scan_added "$WT" "$MB" | while IFS=$'\t' read -r k loc txt; do
  [ "$k" = key-comment ] && git -C "$WT" show "origin/dev:${loc%:*}" 2>/dev/null | grep -qF -- "$txt" && continue
  printf '%s\t%s\t%s\n' "$k" "$loc" "$txt"
done
node "$(dirname "${BASH_SOURCE[0]}")/../lib/lib-css-lost.mjs" "$WT" "$LMB" 2>/dev/null || true)"   # lib-css: Material CSS an <app-icon> lost (L-060)
NHITS=$(grep -c . <<<"$HITS" || true)
echo "## scan (added lines vs merge-base)"
if [ "$NHITS" -eq 0 ]; then
  echo "  clean — no secret · debug · focus · stub · fa-icon · lib-css · key-comment · localhost"
else
  awk -F'\t' '{ printf "  %-11s %s  %s\n", $1, $2, $3 }' <<<"$HITS" | head -25
  [ "$NHITS" -gt 25 ] && echo "  … $((NHITS - 25)) more"
  REASONS+=("scan: $(cut -f1 <<<"$HITS" | sort | uniq -c | awk '{printf "%s%s %s", (NR>1?", ":""), $1, $2}')")
fi
[ "$SCAN_ONLY" = 1 ] && { verdict "scan clean · $NFILES file(s)"; exit 0; }

# ── e2e worktree ───────────────────────────────────────────────────────────────────────────────────
E2E_DIRTY=0; E2E_AHEAD=0
echo "## e2e"
if [ -e "$EWT/.git" ]; then
  eg() { git -C "$EWT" "$@"; }
  EBR=$(eg symbolic-ref --quiet --short HEAD 2>/dev/null || echo "DETACHED")
  EPORC="$(eg status --porcelain 2>/dev/null)"
  E2E_DIRTY=$(grep -c . <<<"$EPORC" || true)
  EUNTR=$(grep -c '^??' <<<"$EPORC" || true)
  if eg rev-parse -q --verify '@{u}' >/dev/null 2>&1; then
    E2E_AHEAD=$(eg rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0); UPS="unpushed vs $(eg rev-parse --abbrev-ref '@{u}')"
  else
    E2E_AHEAD=$(eg rev-list --count origin/main..HEAD 2>/dev/null || echo 0); UPS="commits vs origin/main, no upstream yet"
  fi
  echo "  $EBR · changed $E2E_DIRTY (untracked $EUNTR) · $E2E_AHEAD $UPS"
  [ "$E2E_DIRTY" -gt 0 ] && grep -v '^??' <<<"$EPORC" | head -6 | sed 's/^/     /'
  [ "$EUNTR" -gt 0 ] && grep '^??' <<<"$EPORC" | head -6 | sed 's/^/     /'
  EMB=$(eg merge-base origin/main HEAD 2>/dev/null || echo "")
  if [ -n "$EMB" ]; then
    EHITS="$(scan_added "$EWT" "$EMB" | grep -E '^(secret|focus|debug)' || true)"
    if [ -n "$EHITS" ]; then
      awk -F'\t' '{ printf "  %-11s %s  %s\n", $1, $2, $3 }' <<<"$EHITS" | head -10
      REASONS+=("e2e scan: $(cut -f1 <<<"$EHITS" | sort | uniq -c | awk '{printf "%s%s %s", (NR>1?", ":""), $1, $2}')")
    fi
  fi
else
  echo "  no e2e worktree for $KEY"
fi

# ── ac: every criterion's ★ ran and passed on the code being shipped (ac-status.sh --ship) ──────────
# The ticks the gates show may rest on a word match, a round verdict, a run on an older tree or a hand
# check; this is the one place that ties each headline test to the tree in the commit. No work dir or
# no plan (an ad-hoc /dev-push) → nothing to tie, said once.
echo "## ac"
WD="${SHIP_PREFLIGHT_WORK:-$WS/.claude/work/$KEY}"
AC_NOTHING=0
[ "$(grep -c . <<<"$PORC" || true)" -eq 0 ] && [ "$UNPUSHED" -eq 0 ] && [ "$E2E_DIRTY" -eq 0 ] && [ "$E2E_AHEAD" -eq 0 ] && AC_NOTHING=1
if [ "$AC_NOTHING" -eq 1 ]; then
  echo "  🔵 nothing uncommitted or unpushed — no new code to tie a ★ to"
elif [ -f "$WD/plan.md" ] && [ -f "$WD/scenarios.md" ]; then
  ACOUT="$(bash "$WS/.claude/scripts/check/ac-status.sh" "$WD" --ship 2>&1)"; ACRC=$?
  sed 's/^/  /' <<<"$ACOUT"
  # the verdict is the LAST line — a crash (node stack, exit 1) must not read as «0 unproven»
  AC_LAST="$(tail -n 1 <<<"$ACOUT")"
  case "$AC_LAST" in
    UNPROVEN=*) REASONS+=("ac: ${AC_LAST#UNPROVEN=} headline(s) unproven on the shipped tree") ;;
    SHIP-READY|SKIP:*) ;;
    *) echo "  🟠 ac-status --ship gave no verdict (exit $ACRC) — judge the ★ by hand"
       REASONS+=("ac: ac-status --ship gave no verdict — the ★ are unjudged") ;;
  esac
else
  echo "  🔵 no work/$KEY plan + scenarios — no ★ to tie (ad-hoc push)"
fi
# ── check: the ONE gate run (/dev-implement's check) judged exactly this tree ──────────────────────────────────
echo "## check"
if [ "$AC_NOTHING" -eq 1 ]; then
  echo "  🔵 nothing uncommitted or unpushed — no new code to check"
elif [ ! -f "$WD/state.md" ]; then
  echo "  🔵 no work/$KEY state — ad-hoc push, no check round to tie to"
elif ! grep -q '^## round ' "$WD/check.md" 2>/dev/null; then
  echo "  🟠 no check round in check.md — tsc · lint · suite · build never ran for this ticket"
  REASONS+=("check: never ran — fe-check gate")
else
  CH="$(grep '^## round ' "$WD/check.md" | tail -n 1)"
  CT="$(grep -oE 'tree [0-9a-f]{40}' <<<"$CH" | tail -n 1 | cut -c6-)"
  CV="${CH##* · }"
  NOWT="$(tree_id "$WT" 2>/dev/null || true)"
  if [ "$CV" != PASS ]; then
    echo "  🔴 ${CH#\#\# } — the last gate run is not green"
    REASONS+=("check: last round $CV — fe-check gate")
  elif [ -z "$CT" ] || [ -z "$NOWT" ]; then
    echo "  🟠 ${CH#\#\# } — no tree to compare (tree id missing)"
    REASONS+=("check: tree unknown — fe-check gate")
  elif [ "$CT" = "$NOWT" ]; then
    echo "  🟢 ${CH#\#\# } — the tree being shipped"
  else
    MOVED="$(g diff-tree -r --name-only "$CT" "$NOWT" 2>/dev/null)"
    echo "  🟠 the tree moved since ${CH#\#\# }: $(grep -c . <<<"$MOVED" || true) file(s)"
    head -8 <<<"$MOVED" | sed 's/^/     /'
    REASONS+=("check: tree moved since the check ($(grep -c . <<<"$MOVED" || true) file(s))")
  fi
fi
# the review round (code review ∥ browser verify, /dev-review) must stand for this code: an implement
# round after it closes it — the fix was never reviewed. pending = /dev-push's first action approves it.
if [ "$AC_NOTHING" -eq 0 ] && [ -f "$WD/state.md" ]; then
  VST="$(bash "$WS/.claude/scripts/ticket/state-log.sh" "$KEY" status review 2>/dev/null | tail -n 1)"
  case "$VST" in
    approved|pending) echo "  review round: ${VST}" ;;
    *) echo "  🟠 review round: ${VST:-none} — no review stands for this code"
       REASONS+=("review ${VST:-none} — no review round for this code") ;;
  esac
  # the browser verdict itself: a FAILED or PARTIAL round never ships, whatever was approved
  VV="$(grep -E '^### Verdict( \(round [0-9]+\))?:' "$WD/verify.md" 2>/dev/null | tail -n 1 | sed -E 's/^### Verdict( \(round [0-9]+\))?:\s*//')"
  case "$VV" in
    PASS*|"") ;;
    *) echo "  🔴 verify verdict: $VV"; REASONS+=("verify verdict ${VV%% *} — the last browser round did not pass") ;;
  esac
  if review_failed "$WD"; then
    echo "  🔴 the last review round is FAIL"; REASONS+=("review FAIL — the last review round never ships")
  fi
  # the code review judged one tree (review.md's last `## round … · tree <sha>`): a runtime file that moved since
  # was never reviewed — an edit asked for at the gate, a scan fix here. Specs and notes do not count.
  RH="$(grep '^## round ' "$WD/review.md" 2>/dev/null | tail -n 1)"
  RT="$(grep -oE 'tree [0-9a-f]{40}' <<<"$RH" | tail -n 1 | cut -c6-)"
  NOWR="$(tree_id "$WT" 2>/dev/null || true)"
  if [ -n "$RT" ] && [ -n "$NOWR" ] && [ "$RT" != "$NOWR" ]; then
    UNREV="$(g diff-tree -r --name-only "$RT" "$NOWR" 2>/dev/null | grep -vE '\.spec\.ts$|\.md$' || true)"
    # not the review's concern: main's own hunks (a fast-forward at step 0(a) — lib/ticket-files.ts). A file the
    # check's `fix` step reformatted stays in: a whole-file exemption would also hide an edit made before it
    if [ -n "$UNREV" ]; then
      UNREV="$(NODE_NO_WARNINGS=1 node "$WS/.claude/scripts/lib/ticket-files.ts" "$WT" "$RT" "$NOWR" $UNREV 2>/dev/null || printf '%s\n' "$UNREV")"
    fi
    if [ -n "$UNREV" ]; then
      echo "  🟠 $(grep -c . <<<"$UNREV") runtime file(s) moved since the review round (${RH#\#\# }):"
      head -6 <<<"$UNREV" | sed 's/^/     /'
      REASONS+=("review: $(grep -c . <<<"$UNREV") runtime file(s) changed after the code review — /dev-review again or accept at the gate")
    fi
  fi
fi

# ── pr + verdict ───────────────────────────────────────────────────────────────────────────────────
pr_section
# nothing to ship = nothing uncommitted and nothing unpushed, on both repos (a committed, pushed ticket
# still differs from origin/main — that is the PR, not work for this step)
TREE_DIRTY=$(grep -c . <<<"$PORC" || true)
if [ "$TREE_DIRTY" -eq 0 ] && [ "$UNPUSHED" -eq 0 ] && [ "$E2E_DIRTY" -eq 0 ] && [ "$E2E_AHEAD" -eq 0 ]; then
  case "$PR_SUMMARY" in
    *" open → "*) verdict "nothing to ship — FE and e2e committed and pushed · $NFILES file(s) in $PR_SUMMARY" ;;
    *) verdict "committed and pushed — only the PR is left ($PR_SUMMARY) · $NFILES file(s)" ;;
  esac
else
  verdict "$NFILES file(s) · $TREE_DIRTY uncommitted · $UNPUSHED unpushed · e2e $E2E_DIRTY changed / $E2E_AHEAD unpushed · $PR_SUMMARY"
fi
exit 0
