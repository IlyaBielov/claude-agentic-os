#!/usr/bin/env bash
# tests/wf-result-selftest.sh — ~3 s, temp dirs only: the short workflow returns of os-rebuild 3.3.
#   1. each workflow's shortReturn, run in node with a stub transport that does what the haiku agent is told
#      (write the JSON, call wf-result.sh save): SAVED → { verdict, file, lines ≤ 10 }; a slipped copy → `full` inline
#   2. wf-result.sh save plan → plan.md with the scenarios region cut into scenarios.md + plan-critic.md
#   3. wf-result.sh review-md → review.md's next `## round N · … · tree … · panel`
#   4. fix-list.sh round from a review result + the archived ISTL-7923 r1 verify round 1 (one FAILED row):
#      criteria from the spec map, failing input and repro under their items; add / sub; a closed round refuses
#   5. every workflow's top-level return goes through finish() (no bare `return {` left at column 0)
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"; C="$(cd "$S/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_RUNTIME_DIR="$T/run"; mkdir -p "$XDG_RUNTIME_DIR"
W="$T/ws"; mkdir -p "$W/.claude/work/ISTL-1"; cp -r "$S" "$W/.claude/scripts"; D="$W/.claude/work/ISTL-1"

# 1 ── shortReturn with a stub transport, per workflow
for wf in implement-flow plan-panel review-panel verify-flow review-flow; do
  out="$(node - "$C/workflows/$wf.js" "$W" "$wf" <<'JS'
const fs = require('fs'), cp = require('child_process')
const [file, ws, wf] = process.argv.slice(2)
const src = fs.readFileSync(file, 'utf8')
const a = src.indexOf('const SAVE_SCHEMA'), b = src.indexOf('\n}\n', src.indexOf('async function shortReturn')) + 3
if (a < 0 || b < 3) { console.log('NO-HELPER'); process.exit(0) }
const slip = wf === 'review-panel'   // one workflow gets a transport that drops a character
const agent = async (prompt) => {
  const body = prompt.slice(prompt.indexOf('----- BEGIN -----\n') + 18, prompt.lastIndexOf('\n----- END -----'))
  const dir = /`mkdir -p ([^`]+)`/.exec(prompt)[1]; fs.mkdirSync(dir, { recursive: true })
  const run = /Run `(bash [^`]+)`/.exec(prompt)[1]
  const kind = / save ([a-z-]+) /.exec(run)[1]
  fs.writeFileSync(`${dir}/${kind}.json`, (slip ? body.slice(1) : body) + '\n')
  let last = ''; try { last = cp.execSync(run, { encoding: 'utf8' }).trim().split('\n').pop() } catch (e) { last = String(e.stdout || '').trim().split('\n').pop() }
  return { line: last }
}
const fn = new Function('agent', src.slice(a, b) + '\nreturn shortReturn')(agent)
const full = { stage: 'done', plan: '## Plan: x\n<!-- scenarios.md -->\nS\n<!-- /scenarios.md -->\n', note: 'Ukrainian «текст» — and an emoji 🟢', n: [1, 2, 3] }
fn(ws, 'ISTL-1', wf.replace(/-.*/, ''), full, 'V', Array.from({ length: 14 }, (_, i) => `line ${i}`)).then(r =>
  console.log(JSON.stringify({ file: r.file, lines: r.lines.length, full: Boolean(r.full), verdict: r.verdict })))
JS
)"
  case "$wf" in
    review-panel) check "$wf: a slipped copy → not saved, the full result inline" "$(jq -r '"\(.file)|\(.full)|\(.lines)"' <<<"$out")" "null|true|10" ;;
    *) check "$wf: SAVED → file + 10 lines, nothing inline" "$(jq -r '"\(.file | test("result.json$"))|\(.full)|\(.lines)|\(.verdict)"' <<<"$out" 2>/dev/null || echo "$out")" "true|false|10|V" ;;
  esac
done
[ -f "$D/implement.result.json" ] && jq -e '.note | test("🟢")' "$D/implement.result.json" >/dev/null && ok "the saved JSON keeps unicode as written" || bad "implement.result.json missing or mangled"

# 2 ── plan render (the plan-panel run above saved kind `plan`)
check "plan.md keeps one pointer line where the region was" "$(grep -c '^Сценарії і spec map → work/ISTL-1/scenarios.md$' "$D/plan.md")" "1"
check "scenarios.md holds the region without the delimiters" "$(cat "$D/scenarios.md")" "S"

# 3 ── review-md
printf '{"markdown":"## Review (panel)\\n\\n### 🔴 Blocking\\n- x"}' >"$D/review.result.json"
bash "$W/.claude/scripts/check/wf-result.sh" ISTL-1 review-md --tree abc123 --label panel >/dev/null
bash "$W/.claude/scripts/check/wf-result.sh" ISTL-1 review-md --tree def456 --label reviewer >/dev/null
check "review.md gets numbered rounds with tree and label" "$(grep -oE '^## round [0-9]+ · [^ ]+ · tree [a-z0-9]+ · [a-z]+' "$D/review.md" | sed -E 's/ · [^ ]+ · tree/ · tree/' | paste -sd'|')" "## round 1 · tree abc123 · panel|## round 2 · tree def456 · reviewer"

# 4 ── fix-list from structured results (archived ISTL-7923 r1: its spec map + verify round 1)
A="$C/history/ISTL-7923/r1"
if [ -f "$A/scenarios.md" ] && [ -f "$A/verify.md" ]; then
  cp "$A/scenarios.md" "$D/scenarios.md"; awk '/^## round 2 /{exit} {print}' "$A/verify.md" >"$D/verify.md"
  cat >"$D/review.result.json" <<'JSON'
{"findings":[
 {"severity":"blocking","file":"src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts","line":12,"summary":"slice off by one","suggestedFix":"slice(0, 3)","failingInput":"topCartLeads(4 leads) → 4","verdict":{"isReal":true}},
 {"severity":"blocking","file":"src/app/elsewhere/x.ts","line":3,"summary":"no verdict yet","verdict":null},
 {"severity":"non-blocking","file":"src/app/elsewhere/y.ts","summary":"nit","verdict":null}]}
JSON
  bash "$W/.claude/scripts/check/fix-list.sh" ISTL-1 round --from review --review "$D/review.result.json" --verify >"$T/fl" 2>&1
  tail -1 "$T/fl" | grep -q '^WROTE: fix-list.md round 1 — from review · 3 item(s)' && ok "round 1 written with 3 items (nit left out)" || bad "fix-list round: $(cat "$T/fl")"
  check "items in the ticket's order with their criteria" "$(grep -oE '^- (AC[0-9]+|own) · (🔴 FAILED|🔴|⚠ unverified)' "$D/fix-list.md" | paste -sd'|')" "- AC1 · 🔴|- AC6 · 🔴 FAILED|- own · ⚠ unverified"
  grep -q '^  - failing-input `src/app/shared/components/shopping-cart/leads-cart/cart.helpers.ts:12`: topCartLeads' "$D/fix-list.md" && ok "the failing input sits under its item" || bad "no failing-input line"
  grep -q '^  - repro: UA iPhone' "$D/fix-list.md" && ok "the FAILED row's repro rides verbatim" || bad "no repro line"
  mkdir -p "$W/.worktrees/ISTL-1"
  check "ac-ledger.sh failed prints the same FAILED item" "$(bash "$W/.claude/scripts/check/ac-ledger.sh" ISTL-1 failed 2>/dev/null | head -1)" "$(grep -m1 '🔴 FAILED' "$D/fix-list.md")"
  bash "$W/.claude/scripts/check/fix-list.sh" ISTL-1 sub "resolved at gate (user: ні) \`x.ts:3\`" >/dev/null
  check "sub lands under the last item" "$(tail -1 "$D/fix-list.md")" '  - resolved at gate (user: ні) `x.ts:3`'
  echo "closed: implement done 2026-10-31T12:00:00+02:00" >>"$D/fix-list.md"
  bash "$W/.claude/scripts/check/fix-list.sh" ISTL-1 add "AC1 · 🔴 late" >"$T/fl2" 2>&1; rc=$?
  check "a closed round takes no more items" "$rc:$(tail -1 "$T/fl2" | cut -c1-8)" "2:REFUSED:"
else
  bad "history/ISTL-7923/r1 is missing — the dry check of fix-list.sh needs it"
fi

# 5 ── no bare top-level return left
for wf in implement-flow plan-panel review-panel verify-flow; do
  check "$wf: every top-level return goes through finish()" "$(grep -cE '^return \{' "$C/workflows/$wf.js")" "0"
done

echo "wf-result selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
