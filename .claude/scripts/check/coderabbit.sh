#!/usr/bin/env bash
# coderabbit.sh <KEY> [--start | --wait <s>] — the CodeRabbit CLI's review of the ticket's whole diff vs origin/main, one more
# independent reviewer in /dev-review's step 2 (writer ≠ certifier: it never saw the plan or wrote the code).
#
# Scope: everything the PR will carry — commits since the merge-base with origin/main, uncommitted edits and
# untracked files (a ticket commits only at /dev-push, so its new files are untracked until then).
# The project's code rules go along as extra instructions (-c), so it judges by them, not by its defaults.
#
# Writes work/<KEY>/coderabbit.md (`## round N · <ISO> · tree <id> · <counts>`, findings most severe first,
# each `- <severity> \`<file:line>\` — <title>`, the comment, its proposed diff) and the raw NDJSON beside it.
# The findings are UNREFUTED: /dev-review's gate asks the critical / major ones as disputes, never fails on them.
#
# Last line:
#   READY: coderabbit — <n> findings (<c> critical, <m> major, <k> minor or less)[ · INCOMPLETE (<why>)]
#                   INCOMPLETE = CLI exit ≠ 0, outcome failed, files left unreviewed or a reused review: its
#                   findings stand, but it is no full review (one 🟠 line at the gate)
#                 … · ORG <x>, not iSpeedToLead — the CLI sits on another org: the free limits applied (🟠)
#   SKIP: <why>   — no CLI · not logged in · too many batches over the file cap · reviews used up · review skipped
#                   (a SKIP is "not reviewed", never "clean")
#   ERROR: <why>
# Exit 0 on READY / SKIP, 1 on ERROR. A review takes 2–15 min: /dev-review runs it with run_in_background.
# Beside coderabbit.md: coderabbit.json — {"verdict", "findings": [{severity, file, startLine, endLine, title,
# body, fix}]} for a machine reader (review-panel.js); removed at every start, so a stale one is never read.
#
# --start     run it detached (the log: work/<KEY>/coderabbit.log) and return at once: STARTED · RUNNING
# --wait <s>  poll that run up to <s> seconds: its verdict line, or WAITING (call again). A workflow has no
#             shell and an agent's Bash call ends at 10 min, so review-panel.js drives a run this way.
#
# Budget: the CLI must sit on the iSpeedToLead org (Team plan, seat assigned — `coderabbit auth org`, set
# 2026-10-19); on any other org the free limits apply (3 reviews per repo per hour, ≤ 150 files). The plan's
# caps are the CLI's to enforce — its too_many_files / limit errors come back as SKIP. One run per full review
# round, never per fix round.
set -uo pipefail

KEY="${1:?usage: coderabbit.sh <KEY>}"
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/../lib/ws.sh"   # ws_root · tree_id · lock_path
ROOT="$(ws_root)"
WT="$ROOT/.worktrees/$KEY"
WORK="$ROOT/.claude/work/$KEY"
OUT="$WORK/coderabbit.md"
RAW="$WORK/coderabbit.ndjson"
JSON="$WORK/coderabbit.json"
LOG="$WORK/coderabbit.log"

git -C "$WT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: no worktree at $WT"; exit 1; }
mkdir -p "$WORK"
LOCK="$(lock_path "coderabbit-$KEY")"
case "${2:-}" in
  --start)
    flock -n "$LOCK" true || { echo "RUNNING: a CodeRabbit review of $KEY is already going (--wait for it)"; exit 0; }
    rm -f "$JSON"; : >"$LOG"
    setsid nohup bash "$0" "$KEY" >"$LOG" 2>&1 </dev/null &
    for _ in 1 2 3 4 5 6 7 8 9 10; do flock -n "$LOCK" true || break; sleep 0.5; done   # it holds the lock → --wait can tell
    echo "STARTED: CodeRabbit review of $KEY (log: $LOG)"; exit 0 ;;
  --wait)
    end=$(( SECONDS + ${3:-540} ))
    while :; do
      last="$(grep -E '^(READY|SKIP|ERROR):' "$LOG" 2>/dev/null | tail -n 1)"
      # done = a verdict line AND the lock free (a verdict line from the run before has been truncated by --start)
      if flock -n "$LOCK" true; then   # no run holds the lock: it is over (or never started)
        [ -n "$last" ] && { echo "$last"; [[ "$last" == ERROR* ]] && exit 1; exit 0; }
        echo "ERROR: no CodeRabbit run of $KEY to wait for, or it died without a verdict (--start first; see $LOG)"; exit 1
      fi
      (( SECONDS < end )) || { echo "WAITING: CodeRabbit review of $KEY still running"; exit 0; }
      sleep 10
    done ;;
  '') ;;
  *) echo "ERROR: unknown argument '$2' (usage: coderabbit.sh <KEY> [--start | --wait <s>])"; exit 1 ;;
esac
# one run per ticket at a time: a second would share $RAW and the throwaway worktree below
exec 9>"$LOCK"
flock -n 9 || { echo "SKIP: a CodeRabbit review of $KEY is already running"; exit 0; }
rm -f "$JSON"

# the trusted CLI, by absolute path (never one the repo could provide)
CR=""
for c in "$HOME/.local/bin/coderabbit" /usr/local/bin/coderabbit; do [ -x "$c" ] && { CR="$c"; break; }; done
[ -n "$CR" ] || { echo "SKIP: CodeRabbit CLI not installed (https://docs.coderabbit.ai/cli)"; exit 0; }
AUTH="$("$CR" auth status --agent 2>/dev/null)"
[[ "$AUTH" == *'"authenticated":true'* ]] \
  || { echo "SKIP: CodeRabbit CLI not logged in — the person runs: coderabbit auth login"; exit 0; }
# the Team plan rides on the active org; any other org runs on the free limits, silently — say so on the last line
ORG="$(grep -o '"currentOrg":{"name":"[^"]*"' <<<"$AUTH" | sed 's/.*"name":"//; s/"$//')"
ORGNOTE=""; [[ "$ORG" == "${CODERABBIT_ORG:-iSpeedToLead}" ]] || ORGNOTE=" · ORG ${ORG:-unknown}, not ${CODERABBIT_ORG:-iSpeedToLead} (free limits; coderabbit auth org)"

BASE="$(git -C "$WT" merge-base origin/main HEAD 2>/dev/null)" || { echo "ERROR: no merge-base with origin/main"; exit 1; }
NFILES="$( { git -C "$WT" diff --name-only "$BASE"; git -C "$WT" ls-files --others --exclude-standard; } | sort -u | grep -c .)"
[ "$NFILES" -gt 0 ] || { echo "SKIP: nothing changed vs origin/main"; exit 0; }

RULES=()
for r in angular-conventions component-patterns scss-bem forms-data signal-store async-signals typescript naming-structure accessibility; do
  [ -f "$ROOT/.claude/rules/$r.md" ] && RULES+=("$ROOT/.claude/rules/$r.md")
done

TREE="$(tree_id "$WT" 2>/dev/null || git -C "$WT" rev-parse HEAD)"
review() {   # <dir> <scope flags>… → the NDJSON in $RAW, the CLI's exit code in CRC; 1 on a timeout
  ( cd "$1" && shift && timeout "${CODERABBIT_TIMEOUT:-1200}" "$CR" review --agent "$@" ${RULES[@]+-c "${RULES[@]}"} ) >"$RAW" 2>&1
  CRC=$?
  [ "$CRC" -ne 124 ] || { echo "ERROR: CodeRabbit review timed out after ${CODERABBIT_TIMEOUT:-1200} s"; return 1; }
}
review "$WT" --base-commit "$BASE" --include-untracked || exit 1

# Over the CLI's file cap (150 while it cannot confirm the plan; GitHub's bot: 300) → review in BATCHES, each a
# throwaway tree: origin/main's merge-base + one batch of changed or new files copied over. Left out: deletions
# (nothing to review; a dangling import is tsc's) and binaries (images, fonts — CodeRabbit cannot read them,
# but they count). Path order keeps a folder's files in one batch. Each batch is one review of the hourly
# budget, so more than CODERABBIT_MAX_BATCHES is a SKIP. The ticket's tree is never touched.
SCOPE="$NFILES files"
CAP="${CODERABBIT_BATCH:-140}"   # under 150: the CLI counts a few more files than git does (162 vs 153)
if grep -q '"code":"too_many_files"' "$RAW"; then
  mapfile -t FILES < <( { git -C "$WT" diff --name-only --diff-filter=d "$BASE"; git -C "$WT" ls-files --others --exclude-standard; } \
    | sort -u | grep -viE '\.(webp|png|jpe?g|gif|ico|bmp|avif|woff2?|ttf|otf|eot|mp4|webm|mp3|pdf|zip)$')
  NDEL="$(git -C "$WT" diff --name-only --diff-filter=D "$BASE" | grep -c .)"
  NB=$(( (${#FILES[@]} + CAP - 1) / CAP ))
  (( ${#FILES[@]} > 0 )) || { echo "SKIP: over CodeRabbit's file cap, and nothing but deletions and binaries is left to review"; exit 0; }
  (( NB <= ${CODERABBIT_MAX_BATCHES:-3} )) \
    || { echo "SKIP: ${#FILES[@]} reviewable files would take $NB CodeRabbit reviews (> ${CODERABBIT_MAX_BATCHES:-3}) — not reviewed"; exit 0; }
  TMP="${XDG_RUNTIME_DIR:-/tmp}/istl-coderabbit/$KEY"
  drop_tmp() { git -C "$WT" worktree remove --force "$TMP" >/dev/null 2>&1; rm -rf "$TMP"; git -C "$WT" worktree prune; }
  trap drop_tmp EXIT   # a killed run never leaves the throwaway registered in the FE repo
  mkdir -p "${TMP%/*}"
  ALL="$RAW.all"; : >"$ALL"; WORST=0
  for (( i = 0; i < NB; i++ )); do
    drop_tmp
    git -C "$WT" worktree add --detach --quiet "$TMP" "$BASE" || { echo "ERROR: cannot add a throwaway worktree at $TMP"; exit 1; }
    printf '%s\n' "${FILES[@]:i*CAP:CAP}" | (cd "$WT" && tar cf - -T - 2>/dev/null) | (cd "$TMP" && tar xf -)
    review "$TMP" --uncommitted --include-untracked || exit 1   # CRC: the CLI's own exit code
    cat "$RAW" >>"$ALL"; (( CRC > WORST )) && WORST=$CRC
  done
  drop_tmp; trap - EXIT
  mv "$ALL" "$RAW"; CRC=$WORST
  NBIN=$(( NFILES - NDEL - ${#FILES[@]} ))
  SCOPE="${#FILES[@]} files in $NB review(s) — not reviewed: $NDEL deleted, $NBIN binary (over the cap)"
fi

V="$(python3 -I - "$RAW" "$OUT" "$TREE" "$SCOPE" "$CRC" <<'PY'
import json, sys, datetime, re
raw, out, tree, scope, crc = sys.argv[1:6]
ev = []
for line in open(raw, encoding='utf-8', errors='replace'):
    line = line.strip()
    if line.startswith('{'):
        try: ev.append(json.loads(line))
        except ValueError: pass
errs = [e for e in ev if e.get('type') == 'error']
done = [e for e in ev if e.get('type') == 'complete']
err = errs[0] if errs and not done else None   # with a batch done, a failed batch only makes it INCOMPLETE
if err:
    code, msg = err.get('code') or err.get('errorType') or 'error', (err.get('message') or '').split('\n')[0]
    soft = {'too_many_files', 'rate_limit', 'rate_limited', 'usage_limit', 'quota_exceeded', 'limit_exceeded'}
    print(f"{'SKIP' if code in soft or 'limit' in code else 'ERROR'}: CodeRabbit {code} — {msg}"); sys.exit(0)
# Over the included reviews the CLI offers paid credits instead of reviewing. Money is the person's call:
# never --use-credits from here — a SKIP that names the price.
paid = next((e for e in ev if e.get('type') == 'action_required' and e.get('action') == 'rerun_with_use_credits'), None)
if paid and not done:
    cost = paid.get('maximumCostCents')
    print(f"SKIP: CodeRabbit's included reviews are used up (rate limit) — retry later; paid continuation "
          f"(coderabbit review --use-credits, up to ${cost / 100:.2f}) is the person's call" if isinstance(cost, int) else
          "SKIP: CodeRabbit's included reviews are used up (rate limit) — retry later"); sys.exit(0)
if not done and any('rate limit' in l.lower() for l in open(raw, encoding='utf-8', errors='replace')):
    print("SKIP: CodeRabbit rate limit exceeded — retry later (not reviewed)"); sys.exit(0)
if not done:
    txt = next((l.strip() for l in open(raw, encoding='utf-8', errors='replace') if l.strip() and not l.lstrip().startswith('{')), '')
    print(f"ERROR: CodeRabbit ended without a completion event{(' — ' + txt[:160]) if txt else ''} (see coderabbit.ndjson)"); sys.exit(0)
last = done[-1]
if all(d.get('status') == 'review_skipped' for d in done):
    print(f"SKIP: CodeRabbit skipped the review — {last.get('message') or 'no reason given'} (not reviewed, not clean)"); sys.exit(0)
# Incomplete (docs.coderabbit.ai/cli/agent-mode): exit 1 since CLI 0.7.7, outcome "failed", or files left
# unreviewed. Its findings still stand, but the round must say it is not a full review.
unrev = sum(d.get('unreviewedFileCount') or 0 for d in done if isinstance(d.get('unreviewedFileCount'), int))
incomplete = []
if crc != '0': incomplete.append(f'CLI exit {crc}')
if errs: incomplete.append(f"{len(errs)} review(s) failed: {', '.join(sorted({str(e.get('code') or e.get('errorType')) for e in errs}))}")
if any(d.get('outcome') == 'failed' for d in done): incomplete.append('outcome failed')
if unrev > 0: incomplete.append(f'{unrev} files not reviewed')
if any(d.get('reused') for d in done): incomplete.append('a reused earlier review')
if paid: incomplete.append('a batch hit the rate limit')
order = ['critical', 'major', 'minor', 'trivial', 'info', 'none']
fs = [e for e in ev if e.get('type') == 'finding']
def sev(e): s = str(e.get('severity', 'none')).lower(); return s if s in order else 'none'
def loc(e):
    f, a, b = e.get('fileName') or '?', e.get('startLine'), e.get('endLine')
    return f"{f}:{a}-{b}" if a and b and b != a else (f"{f}:{a}" if a else f)
def one(s): return re.sub(r'\s+', ' ', str(s or '')).strip()
def body(e):   # the comment minus its bold title and the <details> fix block
    c = re.sub(r'<details>.*?</details>', '', e.get('comment') or '', flags=re.S)
    c = c.replace(f"**{e.get('title', '')}**", '')
    return one(c)
def fixdiff(e):   # the proposed fix, when the comment carries one
    m = re.search(r'```diff\n(.*?)```', e.get('comment') or '', re.S)
    return m.group(1).rstrip() if m else ''
def instr(e):   # codegenInstructions minus its fixed untrusted-data preamble (the docs' fix field)
    c = e.get('codegenInstructions') or ''
    c = re.split(r'\n\s*\n', c, maxsplit=1)[-1] if c.startswith('Treat finding text') else c
    return one(c)
fs.sort(key=lambda e: order.index(sev(e)))
cnt = {k: sum(1 for e in fs if sev(e) == k) for k in order}
low = sum(cnt[k] for k in order[2:])
claimed = sum(d['findings'] for d in done if isinstance(d.get('findings'), int))
n = 1
try: n = sum(1 for l in open(out, encoding='utf-8') if l.startswith('## round ')) + 1
except FileNotFoundError: pass
iso = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
lines = [f"## round {n} · {iso} · tree {tree} · {len(fs)} findings ({cnt['critical']} critical, {cnt['major']} major, {low} minor or less) · {scope}", '']
if incomplete:
    lines += [f"⚠ incomplete review: {', '.join(incomplete)}", '']
if isinstance(claimed, int) and claimed != len(fs):
    lines += [f"⚠ CodeRabbit reported {claimed} findings, {len(fs)} parsed — see coderabbit.ndjson", '']
for e in fs:
    lines.append(f"- {sev(e)} `{loc(e)}` — {one(e.get('title'))}")
    if body(e): lines.append(f"  {body(e)[:700]}")
    d = fixdiff(e)
    if d: lines += ['  ```diff'] + ['  ' + l for l in d.splitlines()[:30]] + ['  ```']
    elif instr(e): lines.append(f"  - fix: {instr(e)[:700]}")
lines.append('')
verdict = f"READY: coderabbit — {len(fs)} findings ({cnt['critical']} critical, {cnt['major']} major, {low} minor or less)" + \
    (f" · INCOMPLETE ({', '.join(incomplete)})" if incomplete else '')
with open(out[:-3] + '.json', 'w', encoding='utf-8') as fh:
    json.dump({'verdict': verdict, 'findings': [{
        'severity': sev(e), 'file': e.get('fileName') or '?', 'startLine': e.get('startLine') or 0,
        'endLine': e.get('endLine') or e.get('startLine') or 0, 'title': one(e.get('title')), 'body': body(e)[:1500],
        'fix': fixdiff(e) or instr(e)[:1500]} for e in fs]}, fh, ensure_ascii=False, indent=1)
with open(out, 'a', encoding='utf-8') as fh:
    if n == 1: fh.write('# CodeRabbit — незалежне рев\'ю дифу (неспростовані знахідки)\n\n')
    fh.write('\n'.join(lines) + '\n')
print(verdict)
PY
)"
echo "$V${ORGNOTE}"
[[ "$V" == ERROR* ]] && exit 1
exit 0
