#!/usr/bin/env bash
# tests/micro-rounds-selftest.sh — ~3 s, temp dirs only, no agents: os-rebuild step 5 (MICRO_ROUNDS=1, off by default).
#   1. fix-list.sh micro-check / micro / micro-close: 1–5 blocking items at file:line → READY; > 5, a red-spec, a spec
#      item, a requirements finding, a FAILED verify row → SKIP; the 4th micro since the last round → REFUSED (cap 3);
#      add / sub still see the closed round (a micro section is no round)
#   2. fix-scope.sh --micro: off without MICRO_ROUNDS; on → the same verdict; a `## micro` section is never in a round's scope
#   3. ac-ledger plan --touched: the criteria whose Files moved since a tree and their ★ rows; --acs; plan --adjacent:
#      blastRadius → deduped `[extra] ADJACENT (diff) · …` rows, ≤ 6
#   4. design row (5.4): `rows` gives a «design-check PASS» check row its command only under MICRO_ROUNDS=1, and `check`
#      with nothing on stdin runs design-check.sh
#   5. wf-result review-md: a `### Blast radius` block from blastRadius; none → review.md as before
#   6. review-flow.js / implement-flow.js in a stand-in runtime: micro off → no micro call; on → micro fix, delta review,
#      REVIEW-ROUND: MICRO; a micro that cannot start → the normal fix-list round; implement-flow micro → ★ unit rows only
# Run after touching lib/fix_list.py, check/fix-scope.sh, lib/ac-ledger.ts, lib/verify-round.ts, lib/wf_result.py or the
# review / implement workflows' micro paths.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
S="$HERE/.."
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
has()  { grep -qF -- "$2" <<<"$1" && ok "$3" || bad "$3 — «$2» not in: $(tail -3 <<<"$1")"; }
hasnt() { grep -qF -- "$2" <<<"$1" && bad "$3 — «$2» found" || ok "$3"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
FL() { python3 -I "$S/lib/fix_list.py" "$@"; }

# ── 1 fix_list micro ────────────────────────────────────────────────────────────────────────────────────────────
W="$T/work/TEST-1"; mkdir -p "$W"
cat > "$W/scenarios.md" <<'EOF'
## Spec map

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Cart · Total shows | AC1 | ★ unit | `src/a.spec.ts` | total | `src/a.ts` |
| Cart · Page opens | AC1 | verify·manual | `/cart` | opens | `src/a.ts` |
| Pay · Button works | AC2 | ★ verify·e2e | `UI-1` | paid | `src/b.ts` |
| Pay · Design | AC2 | check | `design-check.sh TEST-1` | RESULT: PASS | `src/b.scss` |
EOF
mk() {  # <file> <finding json objects…>
  local f=$1; shift; local IFS=,; printf '{"findings":[%s]}' "$*" > "$f"; }
F1='{"severity":"blocking","file":"src/a.ts","line":12,"summary":"off by one","rationale":"r","verdict":{"isReal":true},"suggestedFix":"use <=","failingInput":"total([1]) is 0"}'
F2='{"severity":"blocking","file":"src/b.ts","line":3,"summary":"null","rationale":"r","verdict":null}'
FN='{"severity":"non-blocking","file":"src/c.ts","line":1,"summary":"nit","rationale":"r"}'
mk "$T/ok.json" "$F1" "$F2" "$FN"
mk "$T/six.json" "$F1" "$F1" "$F1" "$F1" "$F1" "$F1"
mk "$T/spec.json" '{"severity":"blocking","file":"src/a.spec.ts","line":4,"summary":"weak","rationale":"r","verdict":{"isReal":true}}'
mk "$T/redspec.json" '{"severity":"blocking","file":"src/a.ts","line":4,"summary":"x","rationale":"r","verdict":{"isReal":true},"suggestedFix":"add a unit spec for it"}'
mk "$T/req.json" '{"severity":"blocking","file":"src/a.ts","line":4,"summary":"AC2 missing","rationale":"r","dimension":"requirements","verdict":{"isReal":true}}'
mk "$T/noline.json" '{"severity":"blocking","file":"src/a.ts","summary":"x","rationale":"r","verdict":{"isReal":true}}'
out="$(FL micro-check "$W" --review "$T/ok.json")"; has "$out" 'READY: micro 1 · 2 item(s) · 1 of 3' 'two blocking items at file:line → a micro fix'
hasnt "$out" 'src/c.ts' 'a non-blocking finding is no micro item'
for c in six:'6 items > 5' spec:'a spec item' redspec:'asks a new test' req:'a requirements finding' noline:'no file:line anchor'; do
  out="$(FL micro-check "$W" --review "$T/${c%%:*}.json")"; has "$out" "${c#*:}" "SKIP on ${c%%:*}"
done
out="$(FL micro "$W" --review "$T/ok.json")"; has "$out" 'WROTE: fix-list.md micro 1 — 2 item(s)' 'micro writes its section'
grep -q '^## micro 1 — from review · ' "$W/fix-list.md" && ok 'the section is `## micro 1`' || bad 'no ## micro 1 header'
grep -q '^## round' "$W/fix-list.md" && bad 'a micro fix wrote a round' || ok 'no `## round` for a micro fix'
grep -qF '  - failing-input `src/a.ts:12`: total([1]) is 0' "$W/fix-list.md" && ok 'its failing input under the item' || bad 'failing input missing'
out="$(FL micro-close "$W" 1 PASS)"; has "$out" 'micro 1 closed' 'micro-close'
out="$(FL micro-close "$W" 1 PASS)"; has "$out" 'REFUSED: micro 1 is already closed' 'micro-close twice refused'
FL micro "$W" --review "$T/ok.json" >/dev/null; FL micro-close "$W" 2 PASS >/dev/null
FL micro "$W" --review "$T/ok.json" >/dev/null; FL micro-close "$W" 3 PASS >/dev/null
out="$(FL micro "$W" --review "$T/ok.json")"; has "$out" 'REFUSED: not a micro fix — micro cap: 3' 'the 4th micro since the last round → refused (cap 3)'
printf '\n## round 1 — from review · x\n- AC1 · 🔴 `src/a.ts:1` — y\nclosed: implement done x\n' >> "$W/fix-list.md"
out="$(FL micro-check "$W" --review "$T/ok.json")"; has "$out" 'READY: micro 4 · 2 item(s) · 1 of 3' 'a round resets the cap'
FL micro "$W" --review "$T/ok.json" >/dev/null
out="$(FL add "$W" '- AC1 · 🔴 x')"; has "$out" 'REFUSED: no open fix-list round' 'add sees the closed round under a micro section'
W2="$T/work/TEST-2"; mkdir -p "$W2"; cp "$W/scenarios.md" "$W2/"
printf '## round 1 · x · tree 0000000000000000000000000000000000000000\n### Acceptance criteria\n- [x] Pay · Button works — FAILED: nothing happens\n### Verdict: FAIL\n' > "$W2/verify.md"
out="$(FL micro-check "$W2" --review "$T/ok.json")"; has "$out" 'SKIP: round — 1 FAILED verify row(s)' 'a FAILED verify row → a normal round'
printf '## round 1 — from review · x\n- AC1 · 🔴 `src/a.ts:3` — y — fix: z\n\n## round 2 — from review · x\n- AC1 · 🔴 `src/a.ts:3` — y\n  - red-spec: pins it\n' > "$W2/fix-list.md"
out="$(FL micro-check "$W2" --replay)"; has "$out" 'READY: replay — 1 of 2 review round(s)' 'replay judges archived rounds'

# ── 2 fix-scope --micro ───────────────────────────────────────────────────────────────────────────────────────────
FS="$S/check/fix-scope.sh"
W3="$T/work/TEST-3"; mkdir -p "$W3"; cp "$W/scenarios.md" "$W3/"
out="$(env -u MICRO_ROUNDS bash "$FS" TEST-3 --micro --review "$T/ok.json" --work "$W3")"; has "$out" 'SKIP: MICRO_ROUNDS is off' 'off by default'
out="$(MICRO_ROUNDS=1 bash "$FS" TEST-3 --micro --review "$T/ok.json" --work "$W3")"; has "$out" 'READY: micro 1' 'on → micro-check'
printf '## round 1 — from check · x\n- own · 🔴 lint failed — fix: run it\n\n## micro 1 — from review · x\n- AC1 · 🔴 `src/a.ts:12` — y\n' > "$W3/fix-list.md"
out="$(bash "$FS" TEST-3 --work "$W3")"; has "$out" 'SKIP: the open round cites no file' 'a micro section is not part of the round above it'

# ── 3 ac-ledger plan --touched / --adjacent ───────────────────────────────────────────────────────────────────────
WT="$T/wt"; mkdir -p "$WT/src"; G() { git -C "$WT" -c user.email=t@t -c user.name=t "$@"; }
G init -q; echo a > "$WT/src/a.ts"; echo b > "$WT/src/b.ts"; G add -A; G commit -qm base; G update-ref refs/remotes/origin/main HEAD
echo a2 > "$WT/src/a.ts"; G add -A; T0=$(G write-tree); G commit -qm one
echo b2 > "$WT/src/b.ts"; G add -A; T1=$(G write-tree)
L() { NODE_NO_WARNINGS=1 node "$S/lib/ac-ledger.ts" "$W" "$WT" "$T1" "$@"; }
out="$(L plan --touched --since "$T0")"; has "$out" '"acs":[2]' 'touched since T0: only AC2 (src/b.ts moved)'
has "$out" '★ AC2 · e2e · Pay · Button works' 'its ★ row named'; hasnt "$out" '★ AC1' 'AC1 untouched'
out="$(L plan --touched --acs "1")"; has "$out" '"star":[{"ac":1,"name":"Cart · Total shows","route":"unit"}]' '--acs names the criteria'
printf '{"full":{"blastRadius":[{"file":"src/b.ts","neighbour":"Checkout — page","why":"imports b"},{"file":"src/b.ts","neighbour":"Checkout — page","why":"dup"},{"file":"src/a.ts","neighbour":"Cart","why":"host"}]}}' > "$T/br.json"
out="$(L plan --adjacent "$T/br.json")"; has "$out" 'ADJACENT 2 (of 3' 'blast radius deduped'
has "$out" '"title":"[extra] ADJACENT (diff) · Checkout - page"' 'an [extra] title, no em dash in it'

# ── 4 design row through check ────────────────────────────────────────────────────────────────────────────────────
printf '## round 1 · x · tree %s\n### Acceptance criteria\n- ⏳ Cart · Page opens — not yet tested\n- ⏳ Pay · Design — not yet tested\n' "$T1" > "$W/verify.md"
out="$(env -u MICRO_ROUNDS NODE_NO_WARNINGS=1 node "$S/lib/ac-ledger.ts" "$W" "$WT" "$T1" rows)"; hasnt "$out" '"command"' 'off → no command on the design row'
out="$(MICRO_ROUNDS=1 NODE_NO_WARNINGS=1 node "$S/lib/ac-ledger.ts" "$W" "$WT" "$T1" rows)"; has "$out" 'design-check.sh TEST-1' 'on → the design row carries design-check.sh'
k=$(python3 -c 'import json,sys; print([r["k"] for r in json.loads(sys.argv[1])["rows"] if r.get("design")][0])' "$out")
out="$(MICRO_ROUNDS=1 NODE_NO_WARNINGS=1 node "$S/lib/ac-ledger.ts" "$W" "$WT" "$T1" check "$k" </dev/null)"; has "$out" "RAN: row $k" 'check with nothing on stdin runs it'
grep -q 'design-check.sh TEST-1' "$W/checks/r1-row$k.txt" && ok 'the evidence names design-check.sh' || bad 'design-check.sh not run'
out="$(env -u MICRO_ROUNDS NODE_NO_WARNINGS=1 node "$S/lib/ac-ledger.ts" "$W" "$WT" "$T1" check "$k" </dev/null)"; has "$out" 'no command on stdin' 'off → a command is still required'

# ── 5 review.md blast radius ──────────────────────────────────────────────────────────────────────────────────────
W5="$T/work/TEST-5"; mkdir -p "$W5"
printf '{"markdown":"## Review\\n- clean","blastRadius":[{"file":"src/b.ts","neighbour":"Checkout","why":"imports b"}]}' > "$W5/review.result.json"
python3 -I "$S/lib/wf_result.py" review-md "$W5" --tree abc --label reviewer >/dev/null
grep -qF -- '- `src/b.ts` → `Checkout` — imports b' "$W5/review.md" && grep -q '^### Blast radius' "$W5/review.md" && ok 'review.md gets its blast radius block' || bad 'no blast radius block'
printf '{"markdown":"## Review\\n- clean"}' > "$W5/review.result.json"; rm "$W5/review.md"
python3 -I "$S/lib/wf_result.py" review-md "$W5" --tree abc --label reviewer >/dev/null
grep -q 'Blast radius' "$W5/review.md" && bad 'a block without blastRadius' || ok 'no blastRadius → review.md as before'

# ── 6 workflows in a stand-in runtime ─────────────────────────────────────────────────────────────────────────────
out="$(RF="$S/../workflows/review-flow.js" IF="$S/../workflows/implement-flow.js" node --input-type=module - <<'JS' 2>&1
import { readFileSync } from 'node:fs'
const load = f => readFileSync(f, 'utf8').replace(/^export const meta/m, 'const meta')
const AF = Object.getPrototypeOf(async function () {}).constructor
const rf = load(process.env.RF), impl = load(process.env.IF)
let pass = 0, fail = 0
const check = (name, got, want) => { if (JSON.stringify(got) === JSON.stringify(want)) { pass++; console.log(`  ok   ${name}`) } else { fail++; console.log(`  FAIL ${name} — got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`) } }
const T40 = 'a'.repeat(40)
async function review(args, opts = {}) {
  const calls = [], wfs = []
  const agent = async (prompt, o) => {
    calls.push(o.label)
    if (o.label === 'review:reviewer') return { findings: [{ severity: 'blocking', file: 'src/a.ts', line: 3, summary: 's', rationale: 'r' }], markdown: 'm', blastRadius: [{ file: 'src/a.ts', neighbour: 'Cart', why: 'w' }] }
    if (/^review:micro/.test(o.label)) return { findings: [], markdown: 'm' }
    if (/^save:/.test(o.label)) return { line: 'SAVED: x' }
    if (o.label === 'verify:adjacent-rows') return { last: 'READY: {"rows":[{"title":"[extra] ADJACENT (diff) · Cart","file":"src/a.ts","neighbour":"Cart","why":"w"}]}' }
    if (o.label === 'round:close') return { close: 'CLOSED: round 1 — PASS', bundle: 'FRESH', reviewMd: 'WROTE' }
    if (o.label === 'micro:fix-list') return { lines: opts.noMicro ? ['REFUSED: not a micro fix — 6 items > 5'] : ['- AC1 · 🔴 `src/a.ts:3` — s', 'WROTE: fix-list.md micro 1 — 1 item(s)'] }
    if (/^micro:close/.test(o.label)) return { lines: ['WROTE: fix-list.md — micro 1 closed', T40] }
    if (o.label === 'round:fix-list') return { lines: ['WROTE: fix-list.md round 1 — from review · 1 item(s)'] }
    return { lines: [] }
  }
  const workflow = async (o, a) => {
    wfs.push(a.only || (a.micro && a.micro.n ? 'implement-micro' : 'verify'))
    if (a.only === 'adjacent') return { verdict: 'ADJACENT: 1 judged · 0 FAILED · 0 pending', lines: [] }
    if (a.micro && a.micro.n) return { verdict: 'IMPLEMENT: micro PASS', lines: [] }
    return { verdict: 'VERIFY: done', file: '/f', lines: [], editRows: [] }
  }
  const res = await new AF('args', 'agent', 'phase', 'log', 'parallel', 'workflow', rf)(args, agent, () => {}, () => {}, async fs => Promise.all(fs.map(f => f())), workflow)
  return { res, calls, wfs }
}
const base = { key: 'TEST-1', ws: '/ws', tree: T40.replace(/a/g, 'b'), bundle: '/b', review: 'reviewer', reviewer: { files: [] }, verify: { serve: '' } }
{
  const { res, calls, wfs } = await review(base)
  check('micro off → the old FAIL path', res.verdict, 'REVIEW-ROUND: FAIL')
  check('micro off → no micro / adjacent call', calls.filter(c => /micro|adjacent/.test(c)).concat(wfs.filter(w => w !== 'verify')), [])
}
{
  const { res, calls, wfs } = await review({ ...base, micro: true })
  check('micro on → REVIEW-ROUND: MICRO', res.verdict, 'REVIEW-ROUND: MICRO')
  check('micro on → adjacent smoke, then the micro implement', wfs, ['verify', 'adjacent', 'implement-micro'])
  check('micro on → one delta reviewer, no fix-list round', [calls.includes('review:micro1'), calls.includes('round:fix-list')], [true, false])
}
{
  const { res, calls } = await review({ ...base, micro: true }, { noMicro: true })
  check('micro cannot start → the normal fix-list round', [res.verdict, calls.includes('round:fix-list')], ['REVIEW-ROUND: FAIL', true])
}
{
  const calls = [], prompts = {}
  const agent = async (prompt, o) => {
    calls.push(o.label); prompts[o.label] = prompt
    if (/implementer$/.test(o.label)) return { verdict: 'PASS', lastResult: '', files: ['src/a.ts'], fixed: [], evidence: ['src/a.ts:3'], stopReason: '', notes: [] }
    if (/touched$/.test(o.label)) return { last: 'READY: {"acs":[1,2],"star":[{"ac":1,"name":"x","route":"unit"},{"ac":2,"name":"y","route":"e2e"}]}', out: [] }
    if (/:star:AC1$/.test(o.label)) return { last: 'RESULT: PASS', out: [] }
    if (/^save:/.test(o.label)) return { line: 'SAVED: x' }
    return null
  }
  const res = await new AF('args', 'agent', 'phase', 'log', 'parallel', impl)(
    { key: 'TEST-1', ws: '/ws', worktree: '/ws/.worktrees/TEST-1', work: '/ws/.claude/work/TEST-1', acs: [], micro: { n: 1, items: ['- AC1 · 🔴 `src/a.ts:3` — s'], since: T40 } },
    agent, () => {}, () => {}, async fs => Promise.all(fs.map(f => f())))
  check('implement micro → PASS', res.verdict, 'IMPLEMENT: micro PASS')
  check('implement micro → only the ★ unit row of a touched criterion, no Red / critic / gate', calls.filter(c => !/^save:/.test(c)), ['micro1:implementer', 'micro1:touched', 'micro1:star:AC1'])
  check('the ★ run is headline-only', /AC_SPECS_HEADLINE_ONLY=1 .*fe-check\.sh TEST-1 ac 1/.test(prompts['micro1:star:AC1']), true)
}
console.log(`JS ${pass} ok · ${fail} failed`)
JS
)"
printf '%s\n' "$out"
js_fail=$(grep -oE 'JS [0-9]+ ok · [0-9]+ failed' <<<"$out" | grep -oE '[0-9]+ failed' | grep -oE '^[0-9]+')
js_ok=$(grep -oE 'JS [0-9]+ ok' <<<"$out" | grep -oE '[0-9]+')
pass=$((pass + ${js_ok:-0})); fail=$((fail + ${js_fail:-1}))

echo "micro-rounds-selftest: $pass ok · $fail failed"
[ "$fail" -eq 0 ]
