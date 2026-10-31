#!/usr/bin/env bash
# tests/implement-epochs-selftest.sh — ~1 s, no agents, no shell scripts: workflows/implement-flow.js run in a stand-in
# runtime whose `agent()` answers by label, to prove the control flow of os-rebuild step 4:
#   1. EPOCHS unset → the Green path exactly as before (no epoch.sh call, no After-green)
#   2. epochs: begin before Red · Red told «★ only» · Foundation as epoch 0 · a deferred criterion rebased and merged
#      in the next epoch · squash · After-green spec-author · critic per criterion · design-check + contact sheet
#      for a UI criterion · Check → IMPLEMENT: done
#   3. patience: a criterion without a gain two epochs in a row → STOPPED, no squash (the base stays for a retry)
#   4. an implementer that returns nothing is asked the same prompt once more (no search step lost)
# Run after touching workflows/implement-flow.js.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
WF="$HERE/../../workflows/implement-flow.js" node --input-type=module - <<'JS'
import { readFileSync } from 'node:fs'
const src = readFileSync(process.env.WF, 'utf8').replace(/^export const meta/m, 'const meta')
const AF = Object.getPrototypeOf(async function () {}).constructor
let pass = 0, fail = 0
const check = (name, got, want) => { if (JSON.stringify(got) === JSON.stringify(want)) { pass++; console.log(`  ok   ${name}`) } else { fail++; console.log(`  FAIL ${name} — got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`) } }
const R = (o) => ({ last: `READY: ${JSON.stringify(o)}`, out: [] })
const PASS_AC = { verdict: 'PASS', lastResult: 'RESULT: PASS', files: ['src/a.ts'], fixed: [], evidence: ['src/a.ts:1'], stopReason: '', notes: [] }
const RED_OK = { files: ['src/a.spec.ts'], red: 1, green: 0, setupErrors: [], unspecced: [], snapshot: 'SNAPSHOT: 1 file' }
async function run(args, answer) {
  const calls = [], prompts = {}
  const agent = async (prompt, o) => { calls.push(o.label); prompts[o.label] = prompt; return answer(o.label, prompt, calls) }
  const res = await new AF('args', 'agent', 'phase', 'log', 'parallel', src)(args, agent, () => {}, () => {}, async (fs) => Promise.all(fs.map(f => f())))
  return { res, calls, prompts }
}
const base = { key: 'ISTL-1', ws: '/ws', worktree: '/ws/.worktrees/ISTL-1', work: '/ws/.claude/work/ISTL-1' }
const common = (label) => {
  if (label === 'red:spec-author') return RED_OK
  if (label.startsWith('critic:')) return { verdict: 'OK', items: [], gaps: [], notes: [] }
  if (label === 'check:gate') return { result: 'PASS', steps: '## round 1 · PASS', scanRemoved: [], scanAsk: [], fixed: [], stillRed: [] }
  if (label === 'save:implement') return { line: 'SAVED: implement' }
  return undefined
}

// 1 ── the Green path
{
  const { res, calls } = await run({ ...base, acs: [{ n: 1, title: 'a', units: true, red: true }] }, (l) => common(l) ?? (l.startsWith('green:') ? PASS_AC : null))
  check('no epochs → IMPLEMENT: done', res.verdict, 'IMPLEMENT: done')
  check('no epochs → no epoch.sh / after-green call', calls.filter(c => /^epoch|after-green|design/.test(c)), [])
  check('no epochs → one Green implementer', calls.filter(c => c.startsWith('green:')), ['green:AC1'])
}

// 2 ── the epochs path
{
  let verifies = 0, nulls = 0
  const { res, calls, prompts } = await run({
    ...base, epochs: true, foundation: true, missing: ['AC1\t!b.spec.ts\tnot written yet'],
    acs: [{ n: 1, title: 'one', units: true, red: true, ui: true }, { n: 2, title: 'two', units: true, red: true }],
  }, (l) => {
    const c = common(l); if (c !== undefined) return c
    if (l === 'epoch:begin') return R({ resumed: false })
    if (l === 'epoch:status') return R({})
    if (l === 'epoch0:foundation') return PASS_AC
    if (l === 'epoch0:base') return R({ base: 'b0', epoch: 0 })
    if (/^epoch\d+:tree:/.test(l)) return R({ tree: '/t', reused: false })
    if (l === 'epoch1:AC1' && nulls++ === 0) return null
    if (/^epoch\d+:AC\d( #2)?$/.test(l)) return PASS_AC
    if (/:patch:/.test(l)) return R({ files: ['src/s.ts'] })
    if (/:verify:/.test(l)) { verifies++; return R({ ac: +l.slice(-1), gain: 2, pass: true, already: false, before: 2, after: 0, regress: [], reasons: [] }) }
    if (l === 'epoch1:merge') return R({ epoch: 1, merged: [1], deferred: { AC2: 'conflict: src/s.ts with AC1' } })
    if (l === 'epoch1:confirm') return R({ merged: 'AC1', undone: {} })
    if (l === 'epoch2:merge') return R({ epoch: 2, merged: [2], deferred: {} })
    if (l === 'epoch2:confirm') return R({ merged: 'AC1 AC2', undone: {} })
    if (/:drop:|:rebase:/.test(l)) return R({ clean: false, conflicts: ['src/s.ts'] })
    if (l === 'epochs:squash') return R({ squashed: true })
    if (l === 'after-green:spec-author') return { ...RED_OK, prove: 'PROVED: 1 spec file(s)' }
    if (l === 'design:AC1') return { last: 'RESULT: PASS', out: ['кнопка · 991 · default · height 40px · 40px · PASS'] }
    if (l === 'design:sheet') return { last: 'SHEET: /ws/.claude/work/ISTL-1/screens/sheet.png', out: [] }
    if (l.startsWith('design:sheet-wait')) return { last: 'ANSWER: Так, далі', out: [] }
    return null
  })
  check('epochs → IMPLEMENT: done', res.verdict, 'IMPLEMENT: done')
  check('begin runs before Red', calls.indexOf('epoch:begin') < calls.indexOf('red:spec-author'), true)
  check('Red is told to write ★ rows only', /ONLY for the ★ unit rows/.test(prompts['red:spec-author']), true)
  check('Foundation is epoch 0, before the base commit', calls.indexOf('epoch0:foundation') < calls.indexOf('epoch0:base'), true)
  check('no Green implementer under epochs', calls.filter(c => c.startsWith('green:')), [])
  check('epoch 1 searches AC1 and AC2 at once', calls.filter(c => /^epoch1:AC\d$/.test(c)).sort(), ['epoch1:AC1', 'epoch1:AC2'])
  check('an empty answer → the same prompt once more', calls.includes('epoch1:AC1 #2'), true)
  check('the deferred AC2 is rebased and searched again in epoch 2', [calls.includes('epoch1:rebase:AC2'), calls.includes('epoch2:AC2')], [true, true])
  check('epoch 2 carries the conflict as the correction', /conflict: src\/s\.ts with AC1/.test(prompts['epoch2:AC2']), true)
  check('squash before After-green, After-green before the critics', calls.indexOf('epochs:squash') < calls.indexOf('after-green:spec-author') && calls.indexOf('after-green:spec-author') < calls.indexOf('critic:AC1'), true)
  check('After-green proves on origin/main', /prove-new --after-green/.test(prompts['after-green:spec-author']), true)
  check('design-check feeds the UI critic', /design-check[\s\S]*height 40px/.test(prompts['critic:AC1']), true)
  check('the contact sheet after the first UI block', calls.includes('design:sheet'), true)
  check('one critic per criterion, then Check', [calls.filter(c => c.startsWith('critic:')).length, calls.at(-2)], [2, 'check:gate'])
  check('the short return names the sheet', res.lines.some(l => /^sheet: .*sheet\.png · answer: Так, далі/.test(l)), true)
}

// 3 ── patience
{
  const { res, calls } = await run({ ...base, epochs: true, acs: [{ n: 1, title: 'one', units: true, red: true }] }, (l) => {
    const c = common(l); if (c !== undefined) return c
    if (l === 'epoch:begin') return R({}); if (l === 'epoch:status') return R({}); if (l === 'epoch0:base') return R({ base: 'b0' })
    if (/:tree:/.test(l)) return R({ tree: '/t' })
    if (/^epoch\d+:AC1$/.test(l)) return { ...PASS_AC, verdict: 'FAIL' }
    if (/:patch:|:rebase:/.test(l)) return R({})
    if (/:verify:/.test(l)) return R({ ac: 1, gain: 0, pass: false, already: false, before: 2, after: 2, regress: [], reasons: ['AC1 still red: scenarios: A|B'] })
    return null
  })
  check('two epochs without a gain → STOPPED at Green', res.verdict, 'IMPLEMENT: green')
  check('…after exactly two epochs', calls.filter(c => /^epoch\d+:AC1$/.test(c)), ['epoch1:AC1', 'epoch2:AC1'])
  check('…and no squash (the base waits for a retry)', calls.includes('epochs:squash'), false)
  check('…the stop names the verified reason', res.lines.some(l => /AC1 STOPPED — epochs: no gain two epochs/.test(l)), true)
}
console.log(`implement-epochs-selftest: ${pass} passed · ${fail} failed`)
process.exit(fail ? 1 : 0)
JS
