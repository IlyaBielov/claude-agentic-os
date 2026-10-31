#!/usr/bin/env bash
# lib/epoch.sh — the epochs of ONE implement round (os-rebuild step 4, EPOCHS=1). The why, the mapping onto
# «Local Work, Global Progress» and what is not carried over: rationale/epochs.md — this file builds exactly that.
#
# A frozen BASE (a `wip(epoch n)` commit on the ticket's branch, never pushed, squashed back into the working tree
# before Check), one TREE per criterion (`git worktree add` of the base under .worktrees/<KEY>/.epoch/AC<n>, node_modules
# a deps-store clone) where ONE implementer searches, every PATCH checked ALONE on a clean verification tree of the base,
# and a MERGE that lets into the base only patches with a gain and no regression, never two that touch one file.
# The deterministic half of the loop lives here; workflows/implement-flow.js (args.epochs) only spawns and reads.
#
# Usage: epoch.sh <KEY> <cmd> …   (AC as `AC3` or `3`)
#   begin --acs "1 2 3"
#                  open the round's epochs before Red (`started:` + head0 + the criteria; nothing committed): from here
#                  fe-check `ac <n>` judges the ★ unit rows only (AC_SPECS_HEADLINE_ONLY) → READY: {"resumed","head0","base"}
#   base [--acs "1 2 3"] [--epoch <n>]
#                  commit the worktree as it stands as `wip(epoch <n>)` — n = 0: Red's specs + Foundation (begins the round
#                  first when none is live); on a live round with a base: resume, or commit new work on it as the next
#                  base. /.epoch/ is excluded from git → READY: {"base","epoch","resumed","head0"}
#   tree <AC>      the criterion's tree at the base, under res-guard's tree cap → READY: {"tree","reused"} ·
#                  NEEDS-DECISION (res-cap): … (the criterion waits for the next epoch)
#   patch <AC>     the tree's diff vs its base, untracked files included → work/<KEY>/.epoch/AC<n>.patch
#                  → READY: {"ac","files","lines"}
#   verify <AC>    the patch ALONE on the verification tree (.epoch/verify, reset to the base): `fe-check --tree verify
#                  ac <n>` + `ac` of every criterion green on the base + `test` of the patch's specs no criterion owns +
#                  `tsc` (errors in the patch's files only). gain = the criterion's red unit rows (scenarios) that turned
#                  PASS; any PASS → FAIL, a red unowned spec or a tsc error in the patch = gain 0 and the reason
#                  → READY: {"ac","gain","pass","already","before","after","regress","reasons"} · AGAIN: <left>
#                  (out of EPOCH_BUDGET s, default 420 — call again: every finished step is kept)
#   apply <AC>     the patch onto the worktree (the base), no commit
#   merge [<AC>…]  graph (edge = two patches share a file, `git diff --name-only`) of the given verified criteria with
#                  gain > 0 and no regression → greedy colouring by gain → the colour with the largest gain sum, plus
#                  every other criterion whose files touch none of it → applied, committed `wip(epoch n)`
#                  → READY: {"epoch","base","merged","deferred":{"AC4":"conflict: <file> with AC2"},"skipped":{…}}
#   confirm        `fe-check ac <n>` ON THE WORKTREE for every criterion merged so far (its ac-runs.md — the round's
#                  ledger; the base must never go red: `regressed after` = 0). A red → the epoch's commit is undone,
#                  and when it merged several only the single best is merged again and confirmed
#                  → READY: {"epoch","base","merged","undone":{…}} · AGAIN: <left>
#   rebase <AC>    the criterion's tree onto the current base: its patch re-applied 3-way; conflict markers are left
#                  in the tree for its next implementer → READY: {"clean","conflicts"}
#   drop <AC>|all  remove the tree (its warm runner first); `all` also the verification tree
#   squash         the round's `wip(epoch …)` commits back into the working tree (`git reset head0`: the files stay
#                  as they are, nothing is lost) and every tree dropped → READY: {"squashed","head0"}
#   status         → READY: {"started","epoch","base","head0","acs","merged","zero":{"AC3":k},"squashed"} · READY: {} (none)
#
# State: work/<KEY>/epochs.md (this script is its only writer) — `started:` · `base <n>:` · `verify AC<n> epoch <e>:` ·
# `merge epoch <e>:` · `undo epoch <e>:` · `squash:` lines, so a restarted workflow goes on from the last finished epoch
# (`status`). Per-criterion files in work/<KEY>/.epoch/ (patch, verify.json, the trees' own ac-runs ledgers).
# The last line is the verdict: READY: <json> · AGAIN: … · NEEDS-DECISION (…) · ERROR: … (rules: CLAUDE.md § What binds).
# Env (selftests): EPOCH_FE_CHECK (the fe-check command) · EPOCH_AC_SPECS (the ac-specs command) · EPOCH_BUDGET.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$HERE/ws.sh"
. "$HERE/heavy.sh"
. "$HERE/deps-store.sh"

KEY=${1:-}; CMD=${2:-}
[[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ && -n "$CMD" ]] || { sed -n '13,48p' "$0" >&2; echo "ERROR: usage: epoch.sh <KEY> <cmd> …"; exit 2; }
shift 2
WS="$(ws_root)"; WT="$WS/.worktrees/$KEY"; WORK="$WS/.claude/work/$KEY"; ED="$WORK/.epoch"; ST="$WORK/epochs.md"
TREES="$WT/.epoch"; VT="$TREES/verify"
FE=${EPOCH_FE_CHECK:-"bash $WS/.claude/scripts/check/fe-check.sh"}
ACSPECS=${EPOCH_AC_SPECS:-"node $WS/.claude/scripts/lib/ac-specs.ts"}
BUDGET=${EPOCH_BUDGET:-420}
[ -e "$WT/.git" ] || { echo "ERROR: no worktree $WT"; exit 2; }
mkdir -p "$ED"
g() { git -C "$WT" "$@"; }
now() { date -Iseconds; }
acn() { local a=${1#AC}; [[ "$a" =~ ^[1-9][0-9]*$ ]] || { echo "ERROR: not a criterion: $1"; exit 2; }; printf '%s' "$a"; }
json() { python3 -I -c 'import json,sys; print(json.dumps(json.loads(sys.argv[1]), ensure_ascii=False, separators=(",", ":")))' "$1"; }
ready() { echo "READY: $(json "$1")"; exit 0; }

# ── state ────────────────────────────────────────────────────────────────────────────────────────────
# the current round's lines: everything after the last `started:` (an earlier round's epochs are history)
round_lines() { [ -f "$ST" ] || return 0; awk '/^started: /{buf=""} {buf=buf $0 "\n"} END{printf "%s", buf}' "$ST"; }
head0()  { round_lines | grep -oP '^started: .* · head0 \K[0-9a-f]+' | tail -1; }
cur_base() { round_lines | grep -oP '^(base \d+|merge epoch \d+|undo epoch \d+): .*· base \K[0-9a-f]+|^base \d+: \K[0-9a-f]+' | tail -1; }
cur_epoch() { round_lines | grep -oP '^(base|merge epoch) \K\d+' | tail -1; }
round_acs() { round_lines | grep -oP '^started: .* · acs \K[0-9 ]+' | tail -1; }
squashed() { round_lines | grep -q '^squash: '; }
merged_acs() { # every criterion merged in this round and not undone since
  round_lines | python3 -I -c '
import re,sys
m=[]
for l in sys.stdin:
    x=re.match(r"^merge epoch \d+: merged ([^·]*)", l)
    if x: m += [a for a in x.group(1).split() if a.startswith("AC")]
    x=re.match(r"^undo epoch \d+: undone ([^·]*)", l)
    if x:
        for a in x.group(1).split(): m = [y for y in m if y != a]
    x=re.match(r"^already: ([^·]*)", l)
    if x: m += [a for a in x.group(1).split() if a.startswith("AC")]
print(" ".join(dict.fromkeys(m)))'
}
# an epochs.md started in THIS implement round (state.md's last `implement started:`), not squashed yet
live_round() {
  local es is; es=$(round_lines | grep -oP '^started: \K\S+' | tail -1); [ -n "$es" ] || return 1
  is=$(grep '^implement started:' "$WORK/state.md" 2>/dev/null | tail -1 | awk '{print $3}')
  { [ -z "$is" ] || [[ ! "$es" < "$is" ]]; } && ! squashed
}
need_base() { BASE="$(cur_base)"; [ -n "$BASE" ] && live_round || { echo "ERROR: no live epochs round — epoch.sh $KEY base first"; exit 2; }; }
clean_wt() { [ -z "$(g status --porcelain --untracked-files=all 2>/dev/null)" ]; }
exclude_epoch() { # the trees live inside the worktree: git must never see them (status, tree_id, git add -A)
  local ex; ex="$(cd "$WT" && git rev-parse --path-format=absolute --git-common-dir)/info/exclude"
  mkdir -p "$(dirname "$ex")"; grep -qxF '/.epoch/' "$ex" 2>/dev/null || echo '/.epoch/' >>"$ex"
}
wip_commit() { # <n> — the worktree as it stands → `wip(epoch n)`. Never pushed: squash returns it to the working tree
  # before Check, so the ticket's real commit at /dev-push runs every hook; --no-verify here keeps lint-staged from
  # rewriting a half-built tree mid-round (and a red stub from failing a commit nobody ships).
  g add -A && g -c user.useConfigOnly=false commit -q --no-verify --allow-empty -m "wip(epoch $1)" >/dev/null || return 1
  g rev-parse HEAD
}

# ── fe-check through the trees' own ledgers ──────────────────────────────────────────────────────────
# fe_ac <tree|-> <n> → prints `PASS|FAIL|NONE|ERR <red rows> <note>` read from the ledger line fe-check wrote for that
# tree id (`-` = the worktree and its ac-runs.md); NONE = the criterion has no unit rows (🟤)
fe_ac() {
  local t=$1 n=$2 out rc runs dir tid line verdict note k
  if [ "$t" = - ]; then dir="$WT"; runs="$WORK/ac-runs.md"; out="$($FE "$KEY" ac "$n" 2>&1)"; rc=$?
  else dir="$TREES/$t"; runs="$ED/$t.ac-runs.md"; out="$($FE "$KEY" --tree "$t" ac "$n" 2>&1)"; rc=$?; fi
  printf '%s\n' "$out" >>"$ED/fe.log"
  if printf '%s\n' "$out" | grep -q "^🟤 ac $n "; then echo "NONE 0 no unit rows"; return 0; fi
  tid="$(tree_id "$dir" 2>/dev/null)"
  line="$(grep "^AC$n unit: " "$runs" 2>/dev/null | tail -1)"
  if [ -z "$line" ] || [ -z "$tid" ] || [[ "$line" != *"· tree $tid ·"* ]]; then
    echo "ERR 0 $(printf '%s\n' "$out" | grep -E 'RESULT|ERROR|🔴' | tail -1 | cut -c1-160) (rc $rc)"; return 0; fi
  verdict=$(awk '{print $3}' <<<"$line"); note="${line#* spec file(s) · }"; note="${note#*· }"
  [ "$verdict" = PASS ] && { echo "PASS 0 -"; return 0; }
  k=$(python3 -I -c '
import re,sys
n=sys.argv[1]
m=re.search(r"scenarios: (.*?)(?: · tests: |$)", n)
if m: print(len([x for x in m.group(1).split("|") if x.strip()])); sys.exit()
m=re.search(r"(\d+) red:", n)
print(m.group(1) if m else 1)' "$line")
  echo "FAIL $k $(cut -c1-200 <<<"${line#*· tree * · }")"
}

# ── trees ────────────────────────────────────────────────────────────────────────────────────────────
mk_tree() { # <name> <base> — a detached worktree of the base with a deps-store clone of node_modules
  local name=$1 base=$2 T="$TREES/$1" rc
  exclude_epoch; mkdir -p "$TREES"
  g worktree add -q --detach "$T" "$base" >/dev/null 2>&1 || { echo "ERROR: git worktree add $T at $base failed"; exit 1; }
  deps_link "$T" "$ED/deps-$name.log" >/dev/null 2>&1; rc=$?
  [ $rc -ne 1 ] || { echo "ERROR: node_modules clone for $T failed — log $ED/deps-$name.log"; exit 1; }
}
rm_tree() { # <name>
  local T="$TREES/$1"
  [ -d "$T" ] || return 0
  $FE "$KEY" --tree "$1" cold >/dev/null 2>&1 || true
  g worktree remove --force "$T" >/dev/null 2>&1 || rm -rf "$T"
  g worktree prune >/dev/null 2>&1
}
vt_reset() { # the verification tree at the base, clean
  [ -d "$VT" ] || mk_tree verify "$BASE"
  git -C "$VT" checkout -q --detach --force "$BASE" 2>/dev/null && git -C "$VT" clean -qfd 2>/dev/null \
    || { echo "ERROR: could not reset the verification tree to $BASE"; exit 1; }
  rm -f "$ED/verify.holds"
}
do_patch() { # <n> → writes the patch, prints the file list
  local n=$1 T="$TREES/AC$1" idx tb
  [ -d "$T" ] || { echo "ERROR: no tree for AC$n"; exit 2; }
  tb="$(git -C "$T" rev-parse HEAD)"; idx="$(mktemp)"
  GIT_INDEX_FILE="$idx" git -C "$T" read-tree "$tb" && GIT_INDEX_FILE="$idx" git -C "$T" add -A \
    && GIT_INDEX_FILE="$idx" git -C "$T" diff --cached --binary --full-index "$tb" >"$ED/AC$n.patch" \
    && GIT_INDEX_FILE="$idx" git -C "$T" diff --cached --name-only "$tb" >"$ED/AC$n.files"
  local rc=$?; rm -f "$idx"; [ $rc -eq 0 ] || { echo "ERROR: could not diff the tree of AC$n"; exit 1; }
}
files_json() { python3 -I -c 'import json,sys; print(json.dumps([l.strip() for l in open(sys.argv[1]) if l.strip()]))' "$1"; }

# ── baseline: every criterion's verdict on the base, once per base (kept across calls) ───────────────
baseline() { # fills BL[n]="PASS|FAIL|NONE|ERR <rows> <note>"; AGAIN when out of budget
  local f="$ED/base-${BASE:0:12}.tsv" n
  declare -gA BL=()
  [ -f "$f" ] && while IFS=$'\t' read -r n v; do BL[$n]=$v; done <"$f"
  for n in $(round_acs); do
    [ -n "${BL[$n]:-}" ] && continue
    [ "$SECONDS" -lt "$BUDGET" ] || { echo "AGAIN: baseline of the base ${BASE:0:9} — ${#BL[@]} of $(wc -w <<<"$(round_acs)") criteria done"; exit 0; }
    { [ -d "$VT" ] && [ -z "$(cat "$ED/verify.holds" 2>/dev/null)" ] && [ "$(git -C "$VT" rev-parse HEAD 2>/dev/null)" = "$BASE" ] \
      && [ -z "$(git -C "$VT" status --porcelain 2>/dev/null)" ]; } || vt_reset
    BL[$n]="$(fe_ac verify "$n")"; printf '%s\t%s\n' "$n" "${BL[$n]}" >>"$f"
  done
}

case "$CMD" in
# ── base ─────────────────────────────────────────────────────────────────────────────────────────────
begin|base)
  ACS=""; EP=""
  while [ $# -gt 0 ]; do case "$1" in --acs) ACS=${2:-}; shift 2 ;; --epoch) EP=${2:-}; shift 2 ;; *) echo "ERROR: $CMD: unknown $1"; exit 2 ;; esac; done
  exclude_epoch
  started=0
  if ! live_round; then
    [ -n "$ACS" ] || { echo "ERROR: $CMD: --acs \"<n …>\" — the round's criteria — on a first call"; exit 2; }
    h0="$(g rev-parse HEAD)" || { echo "ERROR: no HEAD in $WT"; exit 1; }
    [ -f "$ST" ] || printf '# %s · epochs (lib/epoch.sh is the only writer · rationale/epochs.md)\n' "$KEY" >"$ST"
    rm -f "$ED"/base-*.tsv "$ED"/confirm-*.tsv "$ED"/AC*.verify.* "$ED/verify.holds"
    echo "started: $(now) · head0 $h0 · acs $(tr -s ' ,' ' ' <<<"${ACS//AC/}" | sed 's/^ //; s/ $//')" >>"$ST"
    started=1
  fi
  [ "$CMD" = base ] || ready "{\"resumed\":$([ $started = 1 ] && echo false || echo true),\"head0\":\"$(head0)\",\"base\":\"$(cur_base)\"}"
  if [ -z "$(cur_base)" ]; then   # epoch 0: Red's specs + Foundation, as the worktree holds them
    n=${EP:-0}; b="$(wip_commit "$n")" || { echo "ERROR: wip commit failed (git identity? hooks are skipped)"; exit 1; }
    echo "base $n: $b · $(now)" >>"$ST"
    ready "{\"base\":\"$b\",\"epoch\":$n,\"resumed\":$([ $started = 1 ] && echo false || echo true),\"head0\":\"$(head0)\"}"
  fi
  [[ "$(g log -1 --format=%s)" == "wip(epoch "* ]] || { echo "ERROR: the live round's base $(cur_base | cut -c1-9) is not HEAD's wip(epoch …) commit — git -C $WT log"; exit 1; }
  clean_wt && ready "{\"base\":\"$(cur_base)\",\"epoch\":$(cur_epoch),\"resumed\":true,\"head0\":\"$(head0)\"}"
  # work on the base since (a Foundation implementer after a restart): it becomes the next base
  n=$(( $(cur_epoch) + 1 )); [ -z "$EP" ] || n=$EP
  b="$(wip_commit "$n")" || { echo "ERROR: wip commit failed"; exit 1; }
  echo "base $n: $b · $(now)" >>"$ST"; rm -f "$ED"/base-*.tsv
  ready "{\"base\":\"$b\",\"epoch\":$n,\"resumed\":true,\"head0\":\"$(head0)\"}" ;;

# ── tree / patch / apply / drop ──────────────────────────────────────────────────────────────────────
tree)
  n="$(acn "${1:-}")" || exit 2; need_base; T="$TREES/AC$n"
  [ ! -d "$T" ] || ready "{\"tree\":\"$T\",\"reused\":true}"
  out="$(res_check tree "$KEY/AC$n" 2>&1)" || { printf '%s\n' "$out" | tail -1; exit 0; }
  mk_tree "AC$n" "$BASE"
  ready "{\"tree\":\"$T\",\"reused\":false}" ;;
patch)
  n="$(acn "${1:-}")" || exit 2; need_base; do_patch "$n"
  ready "{\"ac\":$n,\"files\":$(files_json "$ED/AC$n.files"),\"lines\":$(grep -c '^[+-][^+-]' "$ED/AC$n.patch")}" ;;
apply)
  n="$(acn "${1:-}")" || exit 2; need_base
  [ -s "$ED/AC$n.patch" ] || { echo "ERROR: no patch for AC$n — epoch.sh $KEY patch AC$n first"; exit 2; }
  g apply --whitespace=nowarn "$ED/AC$n.patch" || { echo "ERROR: the patch of AC$n does not apply on the worktree"; exit 1; }
  ready "{\"ac\":$n,\"applied\":true}" ;;
drop)
  [ -n "${1:-}" ] || { echo "ERROR: drop <AC>|all"; exit 2; }
  if [ "$1" = all ]; then for d in "$TREES"/AC* "$VT"; do [ -d "$d" ] && rm_tree "${d##*/}"; done; rm -f "$ED/verify.holds"; rmdir "$TREES" 2>/dev/null
  else n="$(acn "$1")" || exit 2; rm_tree "AC$n"; fi
  ready "{\"dropped\":\"$1\"}" ;;

# ── verify: the patch alone on the base ──────────────────────────────────────────────────────────────
verify)
  n="$(acn "${1:-}")" || exit 2; need_base
  [ -f "$ED/AC$n.patch" ] || { echo "ERROR: no patch for AC$n — epoch.sh $KEY patch AC$n first"; exit 2; }
  baseline
  PS="$(sha1sum <"$ED/AC$n.patch" | cut -c1-12)"; R="$ED/AC$n.verify.tsv"
  # a partial run of the same patch on the same base goes on; anything else starts over
  [ "$(head -1 "$R" 2>/dev/null)" = "# $BASE $PS" ] || printf '# %s %s\n' "$BASE" "$PS" >"$R"
  got() { grep -P "^$1\t" "$R" | tail -1 | cut -f2-; }
  put() { printf '%s\t%s\n' "$1" "$2" >>"$R"; }
  budget() { [ "$SECONDS" -lt "$BUDGET" ] || { echo "AGAIN: verify AC$n — $(($(grep -c . "$R") - 1)) step(s) done, call again"; exit 0; }; }
  if [ "$(cat "$ED/verify.holds" 2>/dev/null)" != "AC$n $BASE $PS" ]; then
    vt_reset
    if [ -s "$ED/AC$n.patch" ] && ! git -C "$VT" apply --whitespace=nowarn "$ED/AC$n.patch" 2>"$ED/apply.err"; then
      vt_reset; put result "apply"; reasons="[\"the patch does not apply on the base ${BASE:0:9} ($(head -1 "$ED/apply.err" | tr -d '"\\' | cut -c1-120)) — rebase the tree\"]"
      res="{\"ac\":$n,\"gain\":0,\"pass\":false,\"already\":false,\"before\":0,\"after\":0,\"regress\":[],\"reasons\":$reasons}"
      echo "$res" >"$ED/AC$n.verify.json"; echo "verify AC$n epoch $(cur_epoch): gain 0 · no-apply · $(now)" >>"$ST"; ready "$res"
    fi
    echo "AC$n $BASE $PS" >"$ED/verify.holds"
  fi
  read -r b0 r0 _ <<<"${BL[$n]}"
  # the criterion itself
  [ -n "$(got "AC$n")" ] || { budget; put "AC$n" "$(fe_ac verify "$n")"; }
  read -r a1 r1 note1 <<<"$(got "AC$n")"
  # every criterion green on the base must stay green
  for k in $(round_acs); do
    [ "$k" != "$n" ] && [[ "${BL[$k]}" == PASS* ]] || continue
    [ -n "$(got "AC$k")" ] || { budget; put "AC$k" "$(fe_ac verify "$k")"; }
  done
  # the patch's specs no criterion owns, and tsc on the patch's files
  mapfile -t own < <($ACSPECS "$WORK" "$VT" 2>/dev/null | awk -F'\t' '$2 !~ /^[!?]/ {print $2}' | sort -u)
  mapfile -t lone < <(grep '\.spec\.ts$' "$ED/AC$n.files" | grep -vxF -f <(printf '%s\n' "${own[@]}" "") || true)
  if [ ${#lone[@]} -gt 0 ] && [ -z "$(got specs)" ]; then
    budget; out="$($FE "$KEY" --tree verify test "${lone[@]}" 2>&1)"; printf '%s\n' "$out" >>"$ED/fe.log"
    put specs "$(printf '%s\n' "$out" | tail -1 | grep -q 'RESULT: PASS' && echo PASS || echo "FAIL $(printf '%s\n' "$out" | grep -E '🔴' | head -2 | tr '\n' ' ' | cut -c1-200)")"
  fi
  if grep -qE '\.ts$' "$ED/AC$n.files" && [ -z "$(got tsc)" ]; then
    budget; out="$($FE "$KEY" --tree verify tsc 2>&1)"; printf '%s\n' "$out" >>"$ED/fe.log"
    if printf '%s\n' "$out" | tail -1 | grep -q 'RESULT: PASS'; then put tsc PASS
    else
      tl="${EPOCH_CHECK_LOGS:-${XDG_RUNTIME_DIR:-/tmp}/istl-check/$KEY/epoch-verify}/tsc.log"
      hit="$(grep 'error TS' "$tl" 2>/dev/null | grep -vE 'error TS61(33|38)' | grep -F -f <(grep '\.ts$' "$ED/AC$n.files") | head -3 | tr '\n' ' ' | cut -c1-240)"
      put tsc "$([ -n "$hit" ] && echo "FAIL $hit" || echo "PASS (errors outside the patch only)")"
    fi
  fi
  res="$(python3 -I - "$R" "$n" "${BL[$n]}" "$ED/AC$n.files" <<'PY'
import json, sys
rows = {}
for l in open(sys.argv[1]).read().splitlines()[1:]:
    k, _, v = l.partition("\t"); rows[k] = v
n = sys.argv[2]; b = sys.argv[3].split(" ", 2)
b0, r0 = b[0], int(b[1]) if len(b) > 1 and b[1].isdigit() else 1
a = rows.get(f"AC{n}", "ERR 0 no run").split(" ", 2)
a1, r1 = a[0], int(a[1]) if len(a) > 1 and a[1].isdigit() else 1
files = [l.strip() for l in open(sys.argv[4]) if l.strip()]
regress, reasons = [], []
for k, v in rows.items():
    if k.startswith("AC") and k != f"AC{n}" and not v.startswith("PASS"):
        regress.append(k); reasons.append(f"{k} was green on the base and is {v.split(' ')[0]} with this patch: {v.split(' ', 2)[-1][:160]}")
for k in ("specs", "tsc"):
    if rows.get(k, "PASS").startswith("FAIL"):
        regress.append(k); reasons.append(f"{k}: {rows[k][5:][:200]}")
already = b0 == "PASS"
if a1 == "ERR":
    reasons.append(f"AC{n}: no verdict on the verification tree — {a[-1][:160]}")
if already:
    gain = 0
elif b0 == "NONE":                       # no unit rows: a built patch is the gain (the critic judges it)
    gain = 1 if files else 0
    if not files: reasons.append(f"AC{n} has no unit rows and the patch changes nothing")
elif a1 == "PASS":
    gain = max(1, r0)
elif a1 == "FAIL":
    gain = max(0, r0 - r1)
    reasons.append(f"AC{n} still red on the base + patch: {a[-1][:200]}")
else:
    gain = 0
if regress:
    gain = 0
print(json.dumps({"ac": int(n), "gain": gain, "pass": a1 in ("PASS", "NONE") and not regress, "already": already,
                  "before": 0 if b0 in ("PASS", "NONE") else r0, "after": 0 if a1 in ("PASS", "NONE") else r1,
                  "regress": regress, "reasons": reasons}, ensure_ascii=False))
PY
)"
  echo "$res" >"$ED/AC$n.verify.json"
  echo "verify AC$n epoch $(cur_epoch): $(jq -r '"gain \(.gain) · \(if .pass then "pass" else "red" end)\(if (.regress|length)>0 then " · regress " + (.regress|join(",")) else "" end)\(if .already then " · already green" else "" end)"' <<<"$res") · $(now)" >>"$ST"
  vt_reset
  ready "$res" ;;

# ── merge: graph, colouring, the best colour into the base ───────────────────────────────────────────
merge)
  need_base; clean_wt || { echo "ERROR: the worktree is not clean — the base takes only verified patches (git -C $WT status)"; exit 1; }
  ep=$(( $(cur_epoch) + 1 )); list=()
  for a in "$@"; do list+=("$(acn "$a")") || exit 2; done
  [ ${#list[@]} -gt 0 ] || { echo "ERROR: merge <AC>… — the epoch's verified criteria"; exit 2; }
  plan="$(python3 -I - "$ED" "$BASE" "${list[@]}" <<'PY'
import json, os, sys
ed, base, acs = sys.argv[1], sys.argv[2], sys.argv[3:]
cand, skipped, files = [], {}, {}
for n in acs:
    try: v = json.load(open(f"{ed}/AC{n}.verify.json"))
    except OSError: skipped[f"AC{n}"] = "not verified"; continue
    if v.get("already"): skipped[f"AC{n}"] = "already green on the base"; continue
    if v["gain"] <= 0 or v["regress"]: skipped[f"AC{n}"] = "; ".join(v["reasons"])[:240] or "no gain"; continue
    files[n] = {l.strip() for l in open(f"{ed}/AC{n}.files") if l.strip()}
    cand.append((v["gain"], n))
cand.sort(key=lambda x: (-x[0], int(x[1])))
gain = {n: g for g, n in cand}
adj = {n: {m for m in files if m != n and files[n] & files[m]} for n in files}
color = {}
for _, n in cand:                                      # greedy colouring, the largest gain first
    used = {color[m] for m in adj[n] if m in color}
    color[n] = next(c for c in range(len(cand) + 1) if c not in used)
sums = {}
for n, c in color.items(): sums[c] = sums.get(c, 0) + gain[n]
best = max(sums, key=lambda c: (sums[c], -c)) if sums else None
chosen = [n for _, n in cand if color.get(n) == best]
for _, n in cand:                                      # greedy add: any other patch touching none of the chosen
    if n not in chosen and not any(files[n] & files[m] for m in chosen):
        chosen.append(n)
deferred = {}
for _, n in cand:
    if n in chosen: continue
    m = next(m for m in chosen if files[n] & files[m])
    deferred[f"AC{n}"] = f"conflict: {sorted(files[n] & files[m])[0]} with AC{m}"
print(json.dumps({"chosen": chosen, "deferred": deferred, "skipped": skipped,
                  "edges": sorted({tuple(sorted((f"AC{a}", f"AC{b}"))) for a in adj for b in adj[a]}), "colors": {f"AC{n}": c for n, c in color.items()}}))
PY
)" || { echo "ERROR: merge plan failed"; exit 1; }
  mapfile -t chosen < <(jq -r '.chosen[]' <<<"$plan")
  for a in $(jq -r '.skipped | to_entries[] | select(.value == "already green on the base") | .key' <<<"$plan"); do echo "already: $a · epoch $ep · $(now)" >>"$ST"; done
  if [ ${#chosen[@]} -eq 0 ]; then
    ready "{\"epoch\":$(cur_epoch),\"base\":\"$BASE\",\"merged\":[],\"deferred\":$(jq -c .deferred <<<"$plan"),\"skipped\":$(jq -c .skipped <<<"$plan")}"
  fi
  for n in "${chosen[@]}"; do
    [ -s "$ED/AC$n.patch" ] || continue
    g apply --whitespace=nowarn "$ED/AC$n.patch" 2>"$ED/apply.err" || { g reset -q --hard "$BASE"; g clean -qfd; echo "ERROR: AC$n's patch did not apply while merging ($(head -1 "$ED/apply.err")) — the base is back at ${BASE:0:9}"; exit 1; }
  done
  b="$(wip_commit "$ep")" || { g reset -q --hard "$BASE"; g clean -qfd; echo "ERROR: wip commit failed — the base is back at ${BASE:0:9}"; exit 1; }
  echo "merge epoch $ep: merged $(printf 'AC%s ' "${chosen[@]}")· colours $(jq -c '.colors' <<<"$plan") · edges $(jq -c '.edges' <<<"$plan") · deferred $(jq -c '.deferred' <<<"$plan") · base $b · $(now)" >>"$ST"
  rm -f "$ED"/base-*.tsv
  ready "{\"epoch\":$ep,\"base\":\"$b\",\"merged\":$(printf '%s\n' "${chosen[@]}" | jq -cs 'map(tonumber)'),\"deferred\":$(jq -c .deferred <<<"$plan"),\"skipped\":$(jq -c .skipped <<<"$plan")}" ;;

# ── confirm: the merged base, judged on the worktree itself ──────────────────────────────────────────
confirm)
  need_base; ep=$(cur_epoch); C="$ED/confirm-${BASE:0:12}.tsv"; touch "$C"
  for a in $(merged_acs); do
    n=${a#AC}; grep -qP "^$n\t" "$C" && continue
    [ "$SECONDS" -lt "$BUDGET" ] || { echo "AGAIN: confirm of the base ${BASE:0:9} — $(grep -c . "$C") criteria done, call again"; exit 0; }
    printf '%s\t%s\n' "$n" "$(fe_ac - "$n")" >>"$C"
  done
  red="$(awk -F'\t' '$2 !~ /^(PASS|NONE)/' "$C")"
  if [ -z "$red" ]; then ready "{\"epoch\":$ep,\"base\":\"$BASE\",\"merged\":\"$(merged_acs)\",\"undone\":{}}"; fi
  # the base went red: undo this epoch's commit (the worktree was clean at merge; fe-check changes no file)
  last="$(round_lines | grep -P "^merge epoch $ep: " | tail -1)"
  [ -n "$last" ] || { echo "ERROR: the base is red and no merge of epoch $ep to undo — $(tr '\t\n' ' ;' <<<"$red")"; exit 1; }
  prev="$(git -C "$WT" rev-parse "$BASE^")"; undone="$(grep -oP '^merge epoch \d+: merged \K[^·]*' <<<"$last" | xargs)"
  g reset -q --hard "$prev"
  echo "undo epoch $ep: undone $undone · red: $(tr '\t\n' ' ;' <<<"$red" | cut -c1-240) · base $prev · $(now)" >>"$ST"
  why="{$(for a in $undone; do printf '"%s":"red on the merged base: %s",' "$a" "$(tr '\t\n"\\' '  ' <<<"$red" | cut -c1-160)"; done | sed 's/,$//')}"
  # several merged together: the best one alone goes in again (its patch was green alone on this base)
  best="$(for a in $undone; do jq -r '"\(.gain) \(.ac)"' "$ED/$a.verify.json" 2>/dev/null; done | sort -k1,1nr -k2,2n | head -1 | awk '{print $2}')"
  if [ "$(wc -w <<<"$undone")" -gt 1 ] && [ -n "$best" ]; then
    BASE="$prev"; g apply --whitespace=nowarn "$ED/AC$best.patch" && b="$(wip_commit "$ep")" \
      && echo "merge epoch $ep: merged AC$best · retry alone after undo · base $b · $(now)" >>"$ST" \
      && echo "AGAIN: AC$best merged alone after the undo — call confirm again" && exit 0
    g reset -q --hard "$prev"; g clean -qfd
  fi
  ready "{\"epoch\":$ep,\"base\":\"$prev\",\"merged\":\"$(merged_acs)\",\"undone\":$why}" ;;

# ── rebase: a deferred / partial criterion's tree onto the new base ──────────────────────────────────
rebase)
  n="$(acn "${1:-}")" || exit 2; need_base; T="$TREES/AC$n"
  [ -d "$T" ] || { mk_tree "AC$n" "$BASE"; ready "{\"clean\":true,\"conflicts\":[],\"fresh\":true}"; }
  [ "$(git -C "$T" rev-parse HEAD)" != "$BASE" ] || ready "{\"clean\":true,\"conflicts\":[]}"
  do_patch "$n"; cp -f "$ED/AC$n.patch" "$ED/AC$n.pre-rebase.patch"
  git -C "$T" reset -q --hard && git -C "$T" clean -qfd && git -C "$T" checkout -q --detach "$BASE" \
    || { echo "ERROR: could not move the tree of AC$n to $BASE"; exit 1; }
  if [ ! -s "$ED/AC$n.pre-rebase.patch" ] || git -C "$T" apply --3way --whitespace=nowarn "$ED/AC$n.pre-rebase.patch" >/dev/null 2>&1; then
    git -C "$T" reset -q 2>/dev/null; ready "{\"clean\":true,\"conflicts\":[]}"
  fi
  conf="$(git -C "$T" diff --name-only --diff-filter=U | jq -Rcs 'split("\n") | map(select(length > 0))')"
  [ "$conf" != "[]" ] || conf="$(git -C "$T" apply --3way --check "$ED/AC$n.pre-rebase.patch" 2>&1 | grep -oP '(?<=patch failed: )[^:]+' | jq -Rcs 'split("\n") | map(select(length > 0))')"
  ready "{\"clean\":false,\"conflicts\":$conf}" ;;

# ── squash / status ──────────────────────────────────────────────────────────────────────────────────
squash)
  h0="$(head0)"; [ -n "$h0" ] || ready "{\"squashed\":false,\"why\":\"no epochs round\"}"
  squashed && ready "{\"squashed\":false,\"why\":\"already squashed\",\"head0\":\"$h0\"}"
  bad="$(g log --format='%h %s' "$h0..HEAD" | grep -v ' wip(epoch [0-9]*)$' || true)"
  [ -z "$bad" ] || { echo "REFUSED: commits that are not the round's wip(epoch …) sit after head0 ${h0:0:9}: $(head -3 <<<"$bad" | tr '\n' ';') — ask the person"; exit 0; }
  for d in "$TREES"/AC* "$VT"; do [ -d "$d" ] && rm_tree "${d##*/}"; done; rmdir "$TREES" 2>/dev/null
  g reset -q "$h0" || { echo "ERROR: git reset $h0 failed"; exit 1; }
  echo "squash: $(now) · back to head0 $h0, the files unchanged" >>"$ST"
  ready "{\"squashed\":true,\"head0\":\"$h0\"}" ;;
status)
  [ -n "$(head0)" ] || ready "{}"
  zero="$(round_lines | python3 -I -c '
import json,re,sys
z={}
for l in sys.stdin:
    m=re.match(r"^verify AC(\d+) epoch \d+: gain (\d+)", l)
    if m: z[f"AC{m.group(1)}"] = 0 if int(m.group(2)) > 0 else z.get(f"AC{m.group(1)}", 0) + 1
print(json.dumps(z))')"
  ready "{\"started\":\"$(round_lines | grep -oP '^started: \K\S+' | tail -1)\",\"epoch\":$(cur_epoch),\"base\":\"$(cur_base)\",\"head0\":\"$(head0)\",\"acs\":\"$(round_acs)\",\"merged\":\"$(merged_acs)\",\"zero\":$zero,\"squashed\":$(squashed && echo true || echo false),\"live\":$(live_round && echo true || echo false)}" ;;
*) echo "ERROR: epoch.sh <KEY> begin|base|tree|patch|verify|apply|merge|confirm|rebase|drop|squash|status"; exit 2 ;;
esac
