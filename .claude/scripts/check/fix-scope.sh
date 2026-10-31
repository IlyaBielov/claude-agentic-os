#!/usr/bin/env bash
# fix-scope.sh <KEY> [--from <tree-sha>] [--to <tree-sha>] [--work <dir>] — did a fix round stay inside its fix list,
# and does it still carry every confirmed failing input? Decided from files.
#
# WHY: the review gate asks about scope too. On a fix round the scope is the open round of
# work/<KEY>/fix-list.md, so the question has a mechanical answer: which files moved since the round
# the phase that wrote the round judged (review or verify), and are they the files the fix-list items cite? Answered here for 0
# tokens, the gate on a clean fix round is the launch question alone (rules/flow-phase-report.md § 4:
# a point the phase would not change is not a question) — ISTL-7707 paid 10 scope gates for 10
# one-file fixes.
#
# Inputs:  the LAST `## round N` of fix-list.md (its `- ` items; every `src/…` path in them, with or without
#          backticks and `:line`), the tree id of the code the round's source judged — `from review` / `from push` → the last
#          `## round N · … · tree <sha>` of review.md, `from check` → check.md, `from verify` → verify.md, any other source → the
#          newer of the two — and the worktree's tree id now (lib/ws.sh tree_id — tracked edits + untracked).
#          --from / --to override the two trees (a replay of an archived round, a test).
# In scope: a cited file, anything under a cited directory, the sibling spec of a cited file (`x.ts` → `x.spec.ts`)
#          and the source of a cited spec, and work-dir / .md files (never runtime).
# Failing inputs (a round `from review` only): review.md's last `## round` is compared with the open fix-list round.
#          A finding bullet is anchored by its first `file:line` (`- 🔴 `x.ts:5``, `- **`x.ts`**`, a bare path); a
#          Blocking bullet with no anchor is UNPARSED (a dispute, never silently dropped). Every 🔴 must be in the round
#          by its anchor (DROPPED), unless the bullet says RESOLVED or the round has `  - resolved at gate (user: <answer>)
#          `<file:line>``. Every finding the round fixes that names a `**failing input:**` (any case, colon in or out of
#          the bold; 🔴 or not) must be carried VERBATIM as `  - failing-input `<file:line>`: <input>` (the older
#          `  - repro `…`: …` is still read; whitespace, backticks, `*`, quotes ignored) — REPRO-DROPPED, or REPRO-REWRITTEN
#          when its file carries a retold input (a paste of --emit-repros, no dispute) — unless the person waived it:
#          `  - failing-input-waived `<file:line>` (user: <answer>)`; an `(agent:` waiver is WAIVER-NOT-USER. A `still failing` line
#          of `### Repro re-check` with no Blocking twin is DROPPED. A fix direction other than the reviewer's is
#          `  - departs (user: <gate answer>): <how>` or `(agent: <why>)` — a how-to-fix call is the agent's
#          (rules/flow-phase-report.md § 3), a refuted blocker `resolved at gate (agent: <who refuted it — why>)`; a `departs`
#          with neither was never decided. ISTL-7787 shipped
#          a bug review r1 had named («type 1920»): the fix-list narrowed the fix and dropped that input.
#          Nits only (a round `from review` only, 2026-10-16 user — ISTL-7707 rounds 15–17 were three rounds of 🟡 in
#          one script): when no top-level item is blocking (🔴, or the word «blocking») and none carries the user's
#          pick (`(user:` · `user pick`), the round opened a fix cycle nobody asked for — NITS-ONLY.
#          --emit-repros prints the exact `failing-input` lines of review.md's last round, for /dev-review to paste
#          (never retype). --work <dir> reads fix-list.md / review.md from <dir> (an archived round): without --to
#          the scope is not compared.
# Micro (MICRO_ROUNDS=1, os-rebuild 5.1): --micro --review <review result json> — may the review's findings go as a micro
#          fix instead of a round (lib/fix_list.py micro-check: 1–5 blocking items, each at file:line, no spec / new test /
#          FAILED row / requirements finding, < 3 micro fixes since the last round) → READY: micro <n> … · SKIP: round — <why>;
#          --micro --replay --work <archived round dir> judges every archived review round the same way (a dry check).
#          MICRO_ROUNDS unset → SKIP: MICRO_ROUNDS is off. A `## micro` section is never part of a round's scope below.
# Output:  IN-SCOPE / DRIFT lists, REPROS lines, then the verdict line:
#          READY: no drift · NEEDS-DECISION (<n> file(s) outside the fix list · <n> repro(s) dropped · …) ·
#          SKIP: <why> · ERROR: <why>. A repro problem turns READY / SKIP into NEEDS-DECISION (only REWRITTEN → paste).
# Exit: 0 (any verdict) · 2 usage.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"

KEY=${1:-}; shift || true
[[ "$KEY" =~ ^[A-Z][A-Z0-9]*-[0-9]+$ ]] || { echo "ERROR: usage: fix-scope.sh <KEY> [--from <tree>] [--to <tree>] [--work <dir>] [--emit-repros]"; exit 2; }
FROM=""; TO=""; WORKARG=""; EMIT=0; MICRO=0; MREVIEW=""; MREPLAY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --micro) MICRO=1; shift ;;
    --review) MREVIEW=${2:-}; shift 2 ;;
    --replay) MREPLAY=1; shift ;;
    --from) FROM=${2:-}; shift 2 ;;
    --to)   TO=${2:-}; shift 2 ;;
    --work) WORKARG=${2:-}; shift 2 ;;
    --emit-repros|--emit-failing-inputs) EMIT=1; shift ;;
    *) echo "ERROR: unknown argument: $1"; exit 2 ;;
  esac
done
WS=$(ws_root); WT="$WS/.worktrees/$KEY"; WORK=${WORKARG:-"$WS/.claude/work/$KEY"}
if [ "$MICRO" = 1 ]; then
  [ "$MREPLAY" = 1 ] || [ "${MICRO_ROUNDS:-}" = 1 ] || { echo "SKIP: MICRO_ROUNDS is off — a normal round"; exit 0; }
  [ -d "$WORK" ] || { echo "ERROR: no work dir $WORK"; exit 2; }
  if [ "$MREPLAY" = 1 ]; then exec python3 -I "$WS/.claude/scripts/lib/fix_list.py" micro-check "$WORK" --replay; fi
  [ -n "$MREVIEW" ] || { echo "ERROR: --micro needs --review <json> (or --replay --work <dir>)"; exit 2; }
  exec python3 -I "$WS/.claude/scripts/lib/fix_list.py" micro-check "$WORK" --review "$MREVIEW"
fi
[ -e "$WT/.git" ] || [ -n "$WORKARG" ] || [ "$EMIT" = 1 ] || { echo "ERROR: no ticket worktree $WT"; exit 2; }
review_py() {   # check | emit — review.md's last round vs the open fix-list round (FIXLIST_ROUND)
  KEY="$KEY" FIXLIST_ROUND="${RAW:-}" python3 -I - "$WORK/review.md" "$1" <<'PY'
import os,re,sys
rv=open(sys.argv[1],encoding='utf-8',errors='replace').read().replace('\r','').splitlines()
mode=sys.argv[2] if len(sys.argv)>2 else 'check'
fl=os.environ.get('FIXLIST_ROUND','').replace('\r','')
starts=[i for i,l in enumerate(rv) if l.startswith('## round ')]
sec=rv[starts[-1]:] if starts else rv
EXT=r'(?:spec\.ts|ts|html|scss|json|svg|mjs|cjs|js|md|sh|py|ya?ml)'
# a finding bullet's anchor: `- [🔴 ]`file:line``, `- **`file`**`, or a bare path / file name
ANCH=re.compile(r'^-\s*(?:\[[ x]\]\s*)?(?:[🔴🟠🟡🟣🟢🔵]\s*)?(?:AC\d+\s*·\s*)?(?:\*\*)?(?:`([^`]+)`|((?:src|\.claude|tests?)/[^\s`*—]+|[\w.-]+\.'+EXT+r'(?::[\d-]+)?))')
FI=re.compile(r'\*\*\s*failing[ -]input\s*:?\s*\*\*\s*:?\s*(.*?)(?:\s*→\s*\*\*\s*fix\s*:?\s*\*\*|\s+_\[|$)',re.I)
items=[]; recheck=[]; unparsed=[]
kind=None
for l in sec:
    if l.startswith('### '):
        h=l.lower()
        if 'repro re-check' in h or 'failing-input re-check' in h: kind='recheck'
        elif 'blocking' in h and 'non-blocking' not in h and 'non blocking' not in h: kind='block'
        else: kind='other'
        continue
    if l.startswith('## ') and not l.startswith('## round'): kind=None; continue
    # a `**failing input:**` written as an indented sub-bullet belongs to the finding above it
    if kind in ('block','other') and items and items[-1]['inp'] is None and re.match(r'\s+-\s*\*\*\s*failing[ -]input',l,re.I):
        fm=FI.search(l)
        if fm and fm.group(1).strip(): items[-1]['inp']=fm.group(1).strip()
        continue
    if not l.startswith('- ') or kind is None: continue
    m=ANCH.match(l); a=(m.group(1) or m.group(2)).strip() if m else None
    if kind=='recheck':
        if a and re.search(r'still\s+failing',l,re.I): recheck.append(a)
        continue
    if a is None:
        if kind=='block' and not re.match(r'-\s*(?:none|немає|нема|no blocking|—|-|n/a)\b',l.strip(),re.I) and not re.match(r'-\s*(?:none|немає|нема)',l.strip(),re.I): unparsed.append(l)
        continue
    fm=FI.search(l)
    items.append(dict(anchor=a,block=kind=='block',inp=fm.group(1).strip() if fm and fm.group(1).strip() else None,
                      resolved=bool(re.search(r'\bRESOLVED\b',l))))
if mode=='emit':
    # the exact lines /dev-review pastes under each fix-list item (never retyped)
    bl=[i for i in items if i['inp'] and i['block']]; nb=[i for i in items if i['inp'] and not i['block']]
    for i in bl: print(f"  - failing-input `{i['anchor']}`: {i['inp']}")
    if nb:
        print('# non-blocking — paste only under the items this round fixes')
        for i in nb: print(f"  - failing-input `{i['anchor']}`: {i['inp']}")
    if not bl and not nb: print('# no finding in the last review round names a failing input')
    sys.exit(0)
norm=lambda s: re.sub(r'\s+',' ',re.sub(r'[`*«»"\']','',s)).strip().lower()
reps={}; waived=set(); agentw=set(); resolved=set()
for l in fl.splitlines():
    m=re.match(r'\s*-\s*(?:failing-input|repro)\s+`([^`]+)`\s*:\s*(.*)$',l)
    if m: reps.setdefault(m.group(1).strip(),[]).append(norm(m.group(2))); continue
    a=re.search(r'`([^`]+)`',l)
    if re.match(r'\s*-\s*(?:failing-input|repro)-waived\b',l) and a: (waived if '(user:' in l else agentw).add(a.group(1).strip())
    # the anchor of a resolved line is its LAST backtick span: the reason before it may quote code (`reset()`)
    z=re.findall(r'`([^`]+)`',l)
    if re.match(r'\s*-\s*resolved at gate\b',l) and re.search(r'\((?:user|agent):',l) and z: resolved.add(z[-1].strip())
nfl=norm(fl)
# an anchor is present only as a whole token: `x.ts:12` must not match inside `x.ts:120`
has=lambda a: re.search(r'(?<![\w./-])'+re.escape(norm(a))+r'(?![\w-])',nfl) is not None
blockers={i['anchor'] for i in items if i['block']}
base=lambda a: a.split('/')[-1].split(':')[0]; key=os.environ.get('KEY','<KEY>')
for l in unparsed: print(f'UNPARSED\t-\t{l.strip()[:140]}')
for i in items:
    a=i['anchor']
    if i['block'] and (i['resolved'] or a in resolved): print(f'OK\t{a}\tresolved at the review gate'); continue
    present=has(a)
    if i['block'] and not present: print(f'DROPPED\t{a}\tthe 🔴 finding is not in the open fix-list round'); continue
    if not present: continue                       # a non-blocking finding this round does not fix
    if i['block']: print(f'OK-BLOCK\t{a}\ta Blocking finding of review.md, whatever its dot')
    if not i['inp']:
        if i['block']: print(f'OK\t{a}\tno failing input named')
        continue
    if a in waived: print(f'OK\t{a}\tfailing input waived at the review gate'); continue
    if a in agentw: print(f"WAIVER-NOT-USER\t{a}\ta waiver is the person's answer — keep the item"); continue
    want=norm(i['inp'])
    if any(want in r for r in reps.get(a,[])): print(f'OK\t{a}\tfailing input carried')
    # its file carries a failing input, but retold — a paste, not a dispute (L-062)
    elif reps.get(a) or any(base(k)==base(a) for k in reps): print(f'REPRO-REWRITTEN\t{a}\tpaste it: fix-scope.sh {key} --emit-repros')
    else: print(f'REPRO-DROPPED\t{a}\t{i["inp"][:140]}')
for a in recheck:
    if a not in blockers: print(f'DROPPED\t{a}\tstill failing in Repro re-check, but not a Blocking finding of the round')
for l in fl.splitlines():
    if re.match(r'\s*-\s*departs\b',l) and not re.search(r'\((?:user|agent):',l):
        print(f'DEPARTS-UNASKED\t-\t{l.strip()[:140]}')
PY
}
if [ "$EMIT" = 1 ]; then
  [ -f "$WORK/review.md" ] || { echo "ERROR: no $WORK/review.md"; exit 2; }
  review_py emit; exit 0
fi
[ -f "$WORK/fix-list.md" ] || { echo "SKIP: no fix-list.md — not a fix round, the plan is the scope"; exit 0; }

# ── the open (last) fix-list round and the paths its items cite ────────────────────────────────────
ROUND=$(awk '/^## round /{n=NR} END{print n+0}' "$WORK/fix-list.md")
[ "$ROUND" -gt 0 ] || { echo "SKIP: fix-list.md has no '## round' header"; exit 0; }
HEADER=$(sed -n "${ROUND}p" "$WORK/fix-list.md")
# the round runs to the next `## ` header that is not a round's: a `## micro` section after it is no part of its scope
RAW=$(tail -n +"$ROUND" "$WORK/fix-list.md" | awk 'NR>1 && /^## / && !/^## round /{exit} {print}')
# ── repros: the confirmed 🔴 findings of review.md's last round vs the open round (a round from review) ──
REPRO_PROBLEMS=(); REPRO_LINES=()
# The review-side failing input is written `  - failing-input `<file:line>`: <input>` (the older form
# `  - repro `…`: …` is still read — verify's playwright `repro:` lines are a different thing and never match).
if grep -q 'from review' <<<"$HEADER" && [ -f "$WORK/review.md" ]; then
  mapfile -t REPRO_LINES < <(review_py check)
  for r in "${REPRO_LINES[@]}"; do case "$r" in OK*) ;; *) REPRO_PROBLEMS+=("$r") ;; esac; done
  # a round of non-blocking items only, none of them picked by the user
  _items=$(grep -E '^- ' <<<"$RAW" || true)
  # a reviewer's 🟠 under «### Blocking» is blocking too: review.md's section decides, not the item's dot
  if [ -n "$_items" ] && ! grep -qiE '🔴|blocking|\(user:|user pick' <<<"$_items" \
     && ! printf '%s\n' "${REPRO_LINES[@]}" | grep -q '^OK-BLOCK'; then
    _n=$(grep -c '' <<<"$_items")
    REPRO_LINES+=("NITS-ONLY"$'\t'"round"$'\t'"$_n non-blocking item(s), none blocking and none marked (user: …)")
    REPRO_PROBLEMS+=("NITS-ONLY")
  fi
fi
# ── a fix direction a binding rule forbids (L-044): the implementer follows the item's `fix:` text, so a
#    rule-breaking one costs the next review round — add `  - departs (agent: <rule> — <how>)` and re-run
RULE_FIX=(
  $'\\beffect\\b.*\\bset\\(\trules/code-async-signals.md:13 — an effect never writes a signal (linkedSignal / computed)'
  $'\\bas (any|unknown as)\\b\trules/code-typescript.md — no unchecked cast'
  $'::ng-deep|\\bngModel\\b\trules/code-scss-bem.md · rules/code-forms-data.md'
  $'setTimeout|MessageChannel|queueMicrotask|afterNextRender|Date\\.now|macro ?task|micro ?task|_WINDOW_MS|(same|next|later) (tick|task)|таск\trationale/fix-scope.md L-046 — telling two writers apart by time or task order fails where the browser runs input before posted tasks (jsdom does not): the initiator signals explicitly (a method the parent calls)'
)
if ! grep -qE '^[[:space:]]+- departs \(' <<<"$RAW"; then
  for rf in "${RULE_FIX[@]}"; do
    hit=$(grep -E '^- .*— fix:' <<<"$RAW" | sed 's/.*— fix://' | grep -iE -- "${rf%%$'\t'*}" | head -1)
    [ -z "$hit" ] || { REPRO_LINES+=("RULE-FIX"$'\t'"fix"$'\t'"${rf#*$'\t'}: ${hit:0:100}"); REPRO_PROBLEMS+=("RULE-FIX"); }
  done
fi
# every exit after this point goes through finish: a repro problem outranks READY / SKIP
finish() {   # <scope verdict line>
  local v=$1 n_drop=0 n_rep=0 n_rw=0 n_dep=0 n_unp=0 n_nit=0 n_rule=0 r why="" rw=""
  if [ ${#REPRO_LINES[@]} -gt 0 ]; then
    echo "FAILING INPUTS — review.md's last round vs the open fix-list round · ${#REPRO_PROBLEMS[@]} problem(s)"
    for r in "${REPRO_LINES[@]}"; do IFS=$'\t' read -r k a d <<<"$r"; echo "- $k $a — $d"; done
  fi
  for r in "${REPRO_PROBLEMS[@]}"; do
    case "$r" in DROPPED*) n_drop=$((n_drop+1)) ;; REPRO-DROPPED*) n_rep=$((n_rep+1)) ;; REPRO-REWRITTEN*|WAIVER-NOT-USER*) n_rw=$((n_rw+1)) ;; DEPARTS-UNASKED*) n_dep=$((n_dep+1)) ;; UNPARSED*) n_unp=$((n_unp+1)) ;; NITS-ONLY*) n_nit=1 ;; RULE-FIX*) n_rule=$((n_rule+1)) ;; esac
  done
  [ $n_drop -gt 0 ] && why+=" · $n_drop confirmed finding(s) dropped"
  [ $n_rep -gt 0 ] && why+=" · $n_rep failing input(s) dropped"
  [ $n_dep -gt 0 ] && why+=" · $n_dep departure(s) never asked"
  [ $n_unp -gt 0 ] && why+=" · $n_unp blocking bullet(s) with no file anchor"
  [ $n_nit -gt 0 ] && why+=" · a round of non-blocking items nobody picked"
  [ $n_rule -gt 0 ] && why+=" · $n_rule fix direction(s) a rule forbids"
  # retold inputs / an agent's waiver alone: a paste fixes it, no dispute (L-062)
  [ $n_rw -gt 0 ] && rw="$n_rw failing input(s) rewritten — paste fix-scope.sh $KEY --emit-repros"
  if [ -z "$why" ] && [ -n "$rw" ] && [[ "$v" != NEEDS-DECISION* && "$v" != ERROR:* ]]; then echo "NEEDS-DECISION ($rw)"; exit 0; fi
  [ -n "$rw" ] && why+=" · $rw"; why=${why# · }
  if [ -z "$why" ] || [[ "$v" == ERROR:* ]]; then echo "$v"
  elif [[ "$v" == NEEDS-DECISION\ \(* ]]; then echo "${v% — each is a dispute at the review gate)} · $why — each is a dispute at the review gate)"
  else echo "NEEDS-DECISION ($why — each is a dispute at the review gate; scope: ${v})"; fi
  exit 0
}

EXT='(spec\.ts|ts|html|scss|json|svg|png|webp|jpg|jpeg|mjs|cjs|js|sh|py|ya?ml)'
# full paths (`src/app/x/y.component.ts:12`, `src/assets/img/**`) and bare file names (`y.component.scss:86-95`) —
# review findings and verify rows cite both forms
# a `resolved at gate` / `*-waived` line cites the file of a finding the person REJECTED — it widens no scope
SCOPED=$(grep -vE '^[[:space:]]*-[[:space:]]*(resolved at gate|failing-input-waived|repro-waived)\b' <<<"$RAW" || true)
mapfile -t CITED < <({ grep -oE "src/[A-Za-z0-9_./@+-]+\.$EXT" <<<"$SCOPED"
                       grep -oE 'src/[A-Za-z0-9_./@+-]+/\*{1,2}' <<<"$SCOPED" | sed -E 's#/\*{1,2}$##'; } | sort -u)
mapfile -t NAMES < <(grep -oE "[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)*\.$EXT" <<<"$SCOPED" | sed -E 's#^.*/##' | sort -u)
[ ${#CITED[@]} -gt 0 ] || [ ${#NAMES[@]} -gt 0 ] || finish "SKIP: the open round cites no file — nothing mechanical to compare ($HEADER)"
stem() { local n=${1##*/}; n=${n%.spec.ts}; n=${n%.ts}; n=${n%.html}; n=${n%.scss}; printf '%s' "$n"; }   # x.component.scss → x.component

# ── the two trees ──────────────────────────────────────────────────────────────────────────────────
# Review runs before Verify (2026-10-15): a fix round is compared with the tree its own source judged.
last_tree() {   # <file> → the tree id of its last `## round N … tree <sha>` header, else empty
  [ -f "$1" ] || return 0
  grep -oE '^## round [0-9]+ .*\btree [0-9a-f]{40}' "$1" | tail -1 | grep -oE '[0-9a-f]{40}$' || true
}
SRC=$(grep -oE 'from (review|check|verify|scope|push)' <<<"$HEADER" | head -1 | cut -d' ' -f2)
[ "$SRC" = push ] && SRC=review  # a push-side failure: every gate run since appended check.md, so the tree Review judged is the «before»
if [ -z "$FROM" ]; then
  case "$SRC" in
    review) FROM=$(last_tree "$WORK/review.md"); SRCF=review.md ;;
    check)  FROM=$(last_tree "$WORK/check.md"); SRCF=check.md ;;   # fe-check.sh gate's round (the Check stage of /dev-implement)
    verify) FROM=$(last_tree "$WORK/verify.md"); SRCF=verify.md ;;
    *)      # the later header of the two files wins
            if [ "$WORK/review.md" -nt "$WORK/verify.md" ]; then FROM=$(last_tree "$WORK/review.md"); SRCF=review.md
            else FROM=$(last_tree "$WORK/verify.md"); SRCF=verify.md; fi ;;
  esac
  # a header written before the tree id was recorded there (an older review.md) → the other file's tree
  if [ -z "$FROM" ] && [ "${SRCF:-}" = review.md ]; then FROM=$(last_tree "$WORK/verify.md"); [ -n "$FROM" ] && SRCF=verify.md; fi
fi
[ -n "$WORKARG" ] && [ -z "$TO" ] && finish "SKIP: --work replay — scope not compared (pass --to <tree> to compare)"
[ -n "$FROM" ] || finish "SKIP: no ${SRCF:-review/verify} round with a tree id to compare against — the gate judges by hand"
[ -e "$WT/.git" ] || finish "SKIP: no ticket worktree $WT — scope not compared (--work replay)"
[ -n "$TO" ] || TO=$(tree_id "$WT" 2>/dev/null) || TO=""
[ -n "$TO" ] || { echo "ERROR: cannot compute the worktree's tree id"; exit 2; }
git -C "$WT" cat-file -e "$FROM^{tree}" 2>/dev/null || finish "SKIP: tree $FROM is not in this repo (an older round, a rebuilt worktree)"
mapfile -t CHANGED < <(git -C "$WT" diff-tree -r --name-only "$FROM" "$TO" 2>/dev/null | sort -u)
# a file the ticket's own diff (merge-base with origin/main → worktree, untracked included) does not touch came in
# with origin/main — a fast-forward or rebase between rounds, not this round's drift (L-054)
if MB=$(git -C "$WT" merge-base origin/main HEAD 2>/dev/null) && [ -n "$MB" ]; then
  mapfile -t OWN < <({ git -C "$WT" diff --name-only "$MB" 2>/dev/null; git -C "$WT" ls-files --others --exclude-standard 2>/dev/null; } | sort -u)
  mapfile -t CHANGED < <(printf '%s\n' "${CHANGED[@]}" | grep -xF -f <(printf '%s\n' "${OWN[@]}") || true)
fi

# ── classify ───────────────────────────────────────────────────────────────────────────────────────
in_scope() {   # <changed path> → 0 when a cited path or name covers it
  local f=$1 c n fs
  case "$f" in *.md|.claude/*|work/*) return 0 ;; esac
  for c in "${CITED[@]}"; do
    [ "$f" = "$c" ] && return 0
    case "$f" in "$c"/*) return 0 ;; esac                    # a cited directory
    [ "$(stem "$f")" = "$(stem "$c")" ] && [ "${f%/*}" = "${c%/*}" ] && return 0   # the component's own files
  done
  fs=$(stem "$f")
  for n in "${NAMES[@]}"; do [ "$fs" = "$(stem "$n")" ] && return 0; done   # a bare name: same stem, any dir
  return 1
}
IN=(); DRIFT=()
for f in "${CHANGED[@]}"; do [ -n "$f" ] || continue; if in_scope "$f"; then IN+=("$f"); else DRIFT+=("$f"); fi; done

echo "fix-scope $KEY · fix-list line $ROUND: $HEADER"
echo "cited: ${#CITED[@]} path(s) ${CITED[*]} · ${#NAMES[@]} name(s) ${NAMES[*]}"
echo "trees: ${FROM:0:9} (last ${SRCF:-given} round) → ${TO:0:9} (now) · ${#CHANGED[@]} file(s) changed"
echo "IN-SCOPE ${#IN[@]}"; for f in "${IN[@]}"; do echo "- $f"; done
echo "DRIFT ${#DRIFT[@]}"; for f in "${DRIFT[@]}"; do echo "- $f"; done
if [ ${#CHANGED[@]} -eq 0 ]; then finish "READY: no file changed since the last ${SRCF:-given} round (${FROM:0:9})"
elif [ ${#DRIFT[@]} -eq 0 ]; then finish "READY: no drift — every changed file is cited by the open fix-list round"
else finish "NEEDS-DECISION (${#DRIFT[@]} file(s) outside the fix list — each is a dispute at the review gate)"; fi
