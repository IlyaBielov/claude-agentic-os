#!/usr/bin/env bash
# coderabbit.sh <KEY> — the CodeRabbit CLI's review of the ticket's whole diff vs origin/main, one more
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
#   SKIP: <why>   — no CLI · not logged in · over the plan's file cap · reviews used up · review skipped
#                   (a SKIP is "not reviewed", never "clean")
#   ERROR: <why>
# Exit 0 on READY / SKIP, 1 on ERROR. A review takes 2–15 min: /dev-review runs it with run_in_background.
#
# Budget: the CLI must sit on the iSpeedToLead org (Team plan, seat assigned — `coderabbit auth org`, set
# 2026-10-19); on any other org the free limits apply (3 reviews per repo per hour, ≤ 150 files). The plan's
# caps are the CLI's to enforce — its too_many_files / limit errors come back as SKIP. One run per full review
# round, never per fix round.
set -uo pipefail

KEY="${1:?usage: coderabbit.sh <KEY>}"
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/lib/ws.sh"   # ws_root · tree_id · lock_path
ROOT="$(ws_root)"
WT="$ROOT/.worktrees/$KEY"
WORK="$ROOT/.claude/work/$KEY"
OUT="$WORK/coderabbit.md"
RAW="$WORK/coderabbit.ndjson"

git -C "$WT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: no worktree at $WT"; exit 1; }
mkdir -p "$WORK"
# one run per ticket at a time: a second would share $RAW and the throwaway worktree below
exec 9>"$(lock_path "coderabbit-$KEY")"
flock -n 9 || { echo "SKIP: a CodeRabbit review of $KEY is already running"; exit 0; }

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

# Over the file cap because of DELETIONS (a dead-code ticket: 146 of 153 files deleted) → review what is left
# in a throwaway tree: origin/main's merge-base + every changed or new file copied over, deletions left out
# (a deleted file has nothing to review; a dangling import is tsc's to catch). The ticket's tree is never touched.
SCOPE="$NFILES files"
NDEL="$(git -C "$WT" diff --name-only --diff-filter=D "$BASE" | grep -c .)"
if grep -q '"code":"too_many_files"' "$RAW" && [ "$NDEL" -gt 0 ]; then
  TMP="${XDG_RUNTIME_DIR:-/tmp}/istl-coderabbit/$KEY"
  drop_tmp() { git -C "$WT" worktree remove --force "$TMP" >/dev/null 2>&1; rm -rf "$TMP"; git -C "$WT" worktree prune; }
  drop_tmp; trap drop_tmp EXIT   # a killed run never leaves the throwaway registered in the FE repo
  mkdir -p "${TMP%/*}"
  git -C "$WT" worktree add --detach --quiet "$TMP" "$BASE" || { echo "ERROR: cannot add a throwaway worktree at $TMP"; exit 1; }
  { git -C "$WT" diff --name-only --diff-filter=d "$BASE"; git -C "$WT" ls-files --others --exclude-standard; } \
    | sort -u | (cd "$WT" && tar cf - -T - 2>/dev/null) | (cd "$TMP" && tar xf -)
  review "$TMP" --uncommitted --include-untracked || exit 1   # CRC: the CLI's own exit code
  drop_tmp; trap - EXIT
  SCOPE="$((NFILES - NDEL)) files — $NDEL deleted files not reviewed (over the cap)"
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
err = next((e for e in ev if e.get('type') == 'error'), None)
if err:
    code, msg = err.get('code') or err.get('errorType') or 'error', (err.get('message') or '').split('\n')[0]
    soft = {'too_many_files', 'rate_limit', 'rate_limited', 'usage_limit', 'quota_exceeded', 'limit_exceeded'}
    print(f"{'SKIP' if code in soft or 'limit' in code else 'ERROR'}: CodeRabbit {code} — {msg}"); sys.exit(0)
done = [e for e in ev if e.get('type') == 'complete']
if not done:
    txt = next((l.strip() for l in open(raw, encoding='utf-8', errors='replace') if l.strip() and not l.lstrip().startswith('{')), '')
    print(f"ERROR: CodeRabbit ended without a completion event{(' — ' + txt[:160]) if txt else ''} (see coderabbit.ndjson)"); sys.exit(0)
last = done[-1]
if last.get('status') == 'review_skipped':
    print(f"SKIP: CodeRabbit skipped the review — {last.get('message') or 'no reason given'} (not reviewed, not clean)"); sys.exit(0)
# Incomplete (docs.coderabbit.ai/cli/agent-mode): exit 1 since CLI 0.7.7, outcome "failed", or files left
# unreviewed. Its findings still stand, but the round must say it is not a full review.
unrev = last.get('unreviewedFileCount') or 0
incomplete = []
if crc != '0': incomplete.append(f'CLI exit {crc}')
if last.get('outcome') == 'failed': incomplete.append('outcome failed')
if isinstance(unrev, int) and unrev > 0: incomplete.append(f'{unrev} files not reviewed')
if last.get('reused'): incomplete.append('a reused earlier review')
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
claimed = last.get('findings')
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
with open(out, 'a', encoding='utf-8') as fh:
    if n == 1: fh.write('# CodeRabbit — незалежне рев\'ю дифу (неспростовані знахідки)\n\n')
    fh.write('\n'.join(lines) + '\n')
inc = f" · INCOMPLETE ({', '.join(incomplete)})" if incomplete else ''
print(f"READY: coderabbit — {len(fs)} findings ({cnt['critical']} critical, {cnt['major']} major, {low} minor or less){inc}")
PY
)"
echo "$V${ORGNOTE}"
[[ "$V" == ERROR* ]] && exit 1
exit 0
