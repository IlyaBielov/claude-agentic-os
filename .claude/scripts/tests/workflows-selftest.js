#!/usr/bin/env node
// tests/workflows-selftest.js — ~0.2 s, no agents: workflows/plan-panel.js and workflows/review-flow.js run with
// stubbed `agent` / `parallel` / `phase`, one scenario per branch of their logic. Run it after touching either file
// (`node .claude/scripts/tests/workflows-selftest.js`; run-all.sh runs it too). Last line: `workflows: n passed · m failed`.
//
// plan-panel — the readers, the single revise by each author, the single recheck (rationale/os-2026-11.md § 4, steps
//   12–13), what a revise may not lose, Codex as the third reader (READY with items, off, input cut, a limit, a dead
//   forwarder — never a gap), precedents reaching the planner and return lines reaching the blind cases' author.
// review-flow — the verdict from code defects only, the logic lens on L read by Codex with the Claude reviewer as
//   its fallback (ONE entry per lens in `live`), no Codex on S / M / a fix round.
const fs = require('fs')
const path = require('path')
const WF = path.join(__dirname, '..', '..', 'workflows')
const AF = Object.getPrototypeOf(async function () {}).constructor
const load = f => fs.readFileSync(path.join(WF, f), 'utf8').replace('export const meta', 'const meta')
let pass = 0, fail = 0
const report = (name, got, extra) => {
  if (got === true) { pass++; console.log('  ok   ' + name) } else { fail++; console.log('  FAIL ' + name + ' — ' + got + (extra ? ' :: ' + extra : '')) }
}
// run a workflow with stubs: `stub[label]` is the agent's answer, or a function of its prompt
async function wf(file, args, stub) {
  const calls = [], prompts = {}
  const agent = async (prompt, o) => { calls.push(o.label); prompts[o.label] = prompt; const r = stub[o.label]; return typeof r === 'function' ? r(prompt, o) : r }
  const parallel = fns => Promise.all(fns.map(f => f()))
  const out = await new AF('args', 'agent', 'parallel', 'phase', load(file))(args, agent, parallel, () => {})
  return { out, calls, prompts }
}

const plan = (q = 1) => ({ lane: 'M', markdown: '# План\n## Кроки\n### AC1 — a\n- x\n### AC2 — b\n- y\n\n## Open questions\n- q1\n', openQuestions: Array(q).fill('q'), contradictions: [] })
const cases = { lines: ['TC1 · P1 · AC1 — a', 'TC2 · P1 · AC2 — b'], written: true }
const PARGS = { key: 'ISTL-1', ws: '/w', work: '/w/work', worktree: '/w/wt', lane: 'M', serve: 'http://localhost:4205', logins: 'wholesaler' }
const noCodex = { 'critic:plan (codex)': { refutedPlan: [], status: 'SKIP: off' } }
async function panel(name, stub, expect, args) {
  const { out, calls, prompts } = await wf('plan-panel.js', { ...PARGS, ...(args || {}) }, { ...noCodex, ...stub })
  report('plan-panel · ' + name, expect(out, calls, prompts), out.verdict + ' :: ' + calls.join(','))
}
const clean = { planner: plan(), 'qa-cases': cases, 'critic:plan': { refutedPlan: [] }, 'critic:cases': { refutedCases: [], mismatch: [] } }

const RARGS = { key: 'ISTL-1', ws: '/w', serve: 'http://localhost:4205', tree: 't1', round: 1, lane: 'M', logins: 'x' }
const okVerify = { cases: [{ id: 'TC1', verdict: 'PASS', note: '' }], fixItems: [] }
const rev = (blocking = [], md = 'claude review') => ({ blocking, markdown: md })
async function review(name, args, stub, expect) {
  const { out, calls, prompts } = await wf('review-flow.js', { ...RARGS, ...args }, { verify: okVerify, ...stub })
  report('review-flow · ' + name, expect(out, calls, prompts), out.verdict + ' :: ' + calls.join(','))
}

;(async () => {
  // ── plan-panel: the readers, the revises, the recheck ──
  await panel('clean: no revise, no recheck', clean,
    (o, c) => c.join() === 'planner,qa-cases,critic:plan,critic:cases,critic:plan (codex)' && o.refuted.length === 0 && o.refutedCases.length === 0 && o.mismatches.length === 0 || 'unexpected')
  await panel('plan refuted → revise → recheck clean', { ...clean, 'critic:plan': { refutedPlan: [{ claim: 'c', evidence: 'e', where: 'Кроки' }], premortem: 'pm' }, 'planner:revise': { ...plan(), markdown: plan().markdown + 'REV' }, 'critic:recheck': { refutedPlan: [], refutedCases: [] } },
    (o, c) => c.includes('planner:revise') && !c.includes('qa-cases:revise') && c.includes('critic:recheck') && o.markdown.endsWith('REV') && o.refuted.length === 1 && o.premortem === 'pm' && o.openQuestions.length === 1 || 'unexpected')
  await panel('plan still refuted after revise → a question', { ...clean, 'critic:plan': { refutedPlan: [{ claim: 'c', evidence: 'e' }] }, 'planner:revise': plan(), 'critic:recheck': { refutedPlan: [{ claim: 'c2', evidence: 'e2' }], refutedCases: [] } },
    o => o.openQuestions.length === 2 && /після правки — c2/.test(o.markdown) || 'unexpected')
  await panel('revise loses an AC → old plan + questions, no recheck', { ...clean, 'critic:plan': { refutedPlan: [{ claim: 'c', evidence: 'e' }] }, 'planner:revise': { ...plan(), markdown: '## Кроки\n### AC1 — a\n' } },
    (o, c) => !c.includes('critic:recheck') && /відхилено/.test(o.reviseNote) && o.openQuestions.length === 2 || 'unexpected')
  await panel('a refuted claim that quotes `flow$` (the `$`-backtick replacement pattern) → the plan text is not repeated', { ...clean, 'critic:plan': { refutedPlan: [{ claim: 'тоді `newAccountFlow$` → `activateProgram$`', evidence: "e $' $& $1" }] }, 'planner:revise': null },
    o => o.markdown.split('## Кроки').length === 2 && o.markdown.includes('`newAccountFlow$` → `activateProgram$`') && o.markdown.includes("$' $& $1") || 'the plan text repeats')
  await panel('cases refuted + mismatch(cases) → qa revise → recheck leaves one', {
    ...clean, 'critic:cases': { refutedCases: [{ claim: 'x', evidence: 'e', where: 'TC1' }], mismatch: [{ ac: 'AC2', plan: 'p', case: 'TC2 «k»', side: 'cases', evidence: 'f:1' }, { ac: 'AC1', plan: 'p', case: 'TC1 «z»', side: 'unknown', evidence: 'ticket' }] },
    'qa-cases:revise': p => (/----- PLAN/.test(p) ? null : { lines: ['TC1 · P1 · AC1 — a2', 'TC2 · P1 · AC2 — b2'], written: true }), 'critic:recheck': { refutedPlan: [], refutedCases: [{ claim: 'x', evidence: 'e', where: 'TC1' }] } },
    (o, c) => !c.includes('planner:revise') && c.includes('qa-cases:revise') && o.cases[0].endsWith('a2') && o.refutedCases.length === 1 && o.fixedCases === 1 && o.mismatches.length === 1 || 'unexpected')
  await panel('qa revise died → refuted cases go to the gate', { ...clean, 'critic:cases': { refutedCases: [{ claim: 'x', evidence: 'e', where: 'TC1' }], mismatch: [] }, 'qa-cases:revise': null },
    (o, c) => o.refutedCases.length === 1 && !c.includes('critic:recheck') || 'unexpected')
  await panel('mismatch(plan) → planner revise sees it', { ...clean, 'critic:cases': { refutedCases: [], mismatch: [{ ac: 'AC1', plan: 'текст А', case: 'TC1 «текст Б»', side: 'plan', evidence: 'ticket.md:10' }] }, 'planner:revise': p => (/текст А/.test(p) && /ticket.md:10/.test(p) ? plan() : null), 'critic:recheck': { refutedPlan: [], refutedCases: [] } },
    (o, c) => c.includes('planner:revise') && !o.reviseNote || 'unexpected')
  await panel('both revised → the recheck compares plan ↔ cases, a new mismatch reaches the gate (step 17)', {
    ...clean, 'critic:plan': { refutedPlan: [{ claim: 'c', evidence: 'e', where: 'Кроки' }] }, 'critic:cases': { refutedCases: [{ claim: 'x', evidence: 'e', where: 'TC1' }], mismatch: [] },
    'planner:revise': plan(), 'qa-cases:revise': { lines: ['TC1 · P1 · AC1 — a2'], written: true },
    'critic:recheck': p => (/Both authors changed/.test(p) ? { refutedPlan: [], refutedCases: [], mismatch: [{ ac: 'AC1', plan: 'А', case: 'TC1 «Б»', side: 'unknown', evidence: 'ticket.md:3' }] } : null) },
    (o, c) => c.includes('critic:recheck') && o.mismatches.length === 1 && /TC1 «Б»/.test(o.mismatches[0]) && !o.reviseNote || 'unexpected')
  await panel('only the plan revised → the recheck is not asked to compare, a stray mismatch is ignored', {
    ...clean, 'critic:plan': { refutedPlan: [{ claim: 'c', evidence: 'e' }] }, 'planner:revise': plan(),
    'critic:recheck': p => (/Both authors changed/.test(p) ? null : { refutedPlan: [], refutedCases: [], mismatch: [{ ac: 'AC1', plan: 'А', case: 'TC1', side: 'unknown', evidence: 'x' }] }) },
    o => o.mismatches.length === 0 && !o.reviseNote || 'unexpected')
  await panel('no cases file → only the plan readers', { planner: plan(), 'qa-cases': null, 'critic:plan': { refutedPlan: [] } },
    (o, c) => !c.includes('critic:cases') && o.casesWritten === false && /🟠/.test(o.cases[0]) || 'unexpected')
  await panel('lane S → no critic, no Codex', { planner: { ...plan(), lane: 'S' }, 'qa-cases': cases },
    (o, c) => c.length === 2 && o.criticRan === false && o.codex === 'off' && /no critic \(lane S\)/.test(o.verdict) || 'unexpected')
  await panel('recheck died → note', { ...clean, 'critic:plan': { refutedPlan: [{ claim: 'c', evidence: 'e' }] }, 'planner:revise': plan(), 'critic:recheck': null },
    o => /не підтверджено/.test(o.reviseNote) || 'unexpected')

  // ── plan-panel: Codex, the third reader ──
  const cxItems = { refutedPlan: [{ where: 'Контракт', claim: '«поле є»', evidence: 'controllers/x.js:170 — гілка раніше' }, { where: 'Кроки', claim: 'без рядка', evidence: 'десь у коді' }], premortem: 'повернеться, бо …', status: 'READY: /w/work/.round/codex-critic-plan-r1.json' }
  await panel('Codex READY with items → they join the revise marked [codex]; one without file:line is dropped', {
    ...clean, 'critic:plan': { refutedPlan: [{ claim: 'c', evidence: 'e', where: 'Кроки' }], premortem: 'pm' }, 'critic:plan (codex)': cxItems,
    'planner:revise': p => (/\[codex\] Контракт: «поле є» — controllers\/x\.js:170/.test(p) && !/без рядка/.test(p) ? plan() : null), 'critic:recheck': p => (/controllers\/x\.js:170/.test(p) ? { refutedPlan: [], refutedCases: [] } : null) },
    (o, c, p) => o.codex === '1 refuted · 0 missed' && o.codexItems === 2 && o.refuted.length === 2 && o.refuted[1].where === '[codex] Контракт' && o.premortem === 'pm\n[codex] повернеться, бо …' && / · codex: 1 refuted · 0 missed$/.test(o.verdict) && !o.reviseNote
      && /codex-run\.sh ISTL-1 critic-plan --input \/w\/work\/\.round\/codex-in\/plan\.md --expect-bytes \d+\n----- INPUT -----\n# План/.test(p['critic:plan (codex)']) || 'unexpected')
  await panel('Codex missed (a ticket criterion the plan leaves out) → [codex] пропуск in the revise and the recheck; one without a quote is dropped', {
    ...clean, 'critic:plan (codex)': { refutedPlan: [], missed: [{ criterion: 'Кнопка «Скасувати» закриває модалку', plan: 'нічого', evidence: 'AC3' }, { criterion: '', plan: 'x', evidence: 'AC4' }], premortem: '', status: 'READY: /w/work/.round/codex-critic-plan-r1.json' },
    'planner:revise': p => (/\[codex\] пропуск: тікет: «Кнопка «Скасувати» закриває модалку»; план: нічого — AC3/.test(p) ? plan() : null),
    'critic:recheck': p => (/ticket\.md/.test(p) && /пропуск/.test(p) ? { refutedPlan: [], refutedCases: [] } : null) },
    (o, c) => o.codex === '0 refuted · 1 missed' && o.codexItems === 2 && o.refuted.length === 1 && o.refuted[0].where === '[codex] пропуск' && c.includes('critic:recheck') && !o.reviseNote || 'unexpected')
  await panel('--expect-bytes is the UTF-8 size of the plan', clean,
    (o, c, p) => (/--expect-bytes (\d+)/.exec(p['critic:plan (codex)']) || [])[1] === String(Buffer.byteLength(plan().markdown, 'utf8')) || 'wrong size')
  await panel('Codex alone refutes (the Claude critic found nothing) → revise and recheck still run', { ...clean, 'critic:plan (codex)': { ...cxItems, premortem: '' }, 'planner:revise': plan(), 'critic:recheck': { refutedPlan: [], refutedCases: [] } },
    (o, c) => c.includes('planner:revise') && c.includes('critic:recheck') && o.refuted.length === 1 && o.premortem === '' || 'unexpected')
  await panel('codex: false (the off switch of the caller) → as without Codex', clean,
    (o, c) => !c.includes('critic:plan (codex)') && o.codex === 'off' && o.criticRan === true && !o.reviseNote && o.refuted.length === 0 || 'unexpected', { codex: false })
  await panel('CODEX_OFF → SKIP: the result is the one without Codex', { ...clean, 'critic:plan (codex)': { refutedPlan: [], status: 'SKIP: off' } },
    o => o.codex === 'SKIP: off' && o.codexItems === null && o.refuted.length === 0 && !o.reviseNote && o.criticRan === true || 'unexpected')
  await panel('input cut → the Plan does not fall, not a gap', { ...clean, 'critic:plan (codex)': { refutedPlan: [{ where: 'x', claim: 'y', evidence: 'a.ts:1' }], status: 'ITEMS: 0\nERROR: input cut (expected 2000 bytes, the file has 1000)' } },
    (o, c) => /^ERROR: input cut/.test(o.codex) && o.refuted.length === 0 && !c.includes('planner:revise') && !o.reviseNote && /codex: ERROR: input cut/.test(o.verdict) || 'unexpected')
  await panel('over the limit → NEEDS-DECISION is a note, nobody is asked', { ...clean, 'critic:plan (codex)': { refutedPlan: [], status: 'NEEDS-DECISION (limit: 5h 93% ↻0h48)' } },
    o => /^NEEDS-DECISION \(limit/.test(o.codex) && o.openQuestions.length === 1 && !o.reviseNote || 'unexpected')
  await panel('the forwarder died → «no answer», not a gap', { ...clean, 'critic:plan (codex)': null },
    o => o.codex === 'no answer' && o.criticRan === true && !o.reviseNote || 'unexpected')
  await panel('the Claude plan critic died, Codex answered → the gap is still named, Codex items still fixed', { ...clean, 'critic:plan': null, 'critic:plan (codex)': cxItems, 'planner:revise': plan(), 'critic:recheck': { refutedPlan: [], refutedCases: [] } },
    (o, c) => /критик плану не відпрацював/.test(o.reviseNote) && c.includes('planner:revise') && o.refuted.length === 1 || 'unexpected')

  // ── plan-panel: precedents (step 21) ──
  await panel('precedents reach the planner, return lines reach the cases\' author — and never the plan', clean,
    (o, c, p) => /already broke[\s\S]*ISTL-7793 r3/.test(p.planner) && !/ISTL-7787 R1/.test(p.planner) && /QA already returned[\s\S]*повернення ISTL-7787 R1/.test(p['qa-cases']) && !/ISTL-7793 r3/.test(p['qa-cases']) && !/----- PLAN/.test(p['qa-cases']) || 'unexpected',
    { precedents: '- ISTL-7793 r3 · fix-list — sources.component.ts:30 …', returnCases: '- повернення ISTL-7787 R1 — Year built …' })
  await panel('no precedents → the prompts say nothing about them', clean,
    (o, c, p) => !/already broke/.test(p.planner) && !/QA already returned/.test(p['qa-cases']) || 'unexpected')
  await panel('a revise keeps the precedents in the planner\'s prompt', { ...clean, 'critic:plan': { refutedPlan: [{ claim: 'c', evidence: 'e' }] }, 'planner:revise': p => (/ISTL-7793 r3/.test(p) ? plan() : null), 'critic:recheck': { refutedPlan: [], refutedCases: [] } },
    o => !o.reviseNote || 'unexpected', { precedents: '- ISTL-7793 r3 · fix-list — …' })

  // ── review-flow: the verdict ──
  await review('M, clean → PASS, one reviewer, no Codex', {}, { 'review:reviewer': rev() },
    (o, c) => o.verdict === 'REVIEW-ROUND: PASS' && c.join() === 'review:reviewer,verify' && / · reviewer\n/.test(o.reviewMd) || 'unexpected')
  await review('a blocking finding → FAIL with an R item', {}, { 'review:reviewer': rev([{ file: 'a.ts', line: 3, what: 'w', repro: 'r', fix: 'f' }]) },
    o => o.verdict === 'REVIEW-ROUND: FAIL' && o.items[0] === '- R1 · код — `a.ts:3` — w — відтворення: r — fix: f' || 'unexpected')
  await review('a dead reviewer → PARTIAL', {}, { 'review:reviewer': null }, o => o.verdict === 'REVIEW-ROUND: PARTIAL' && /UNREVIEWED/.test(o.reviewMd) || 'unexpected')
  await review('a case FAILED by data is a note, by the code an item', {}, { 'review:reviewer': rev(), verify: { cases: [{ id: 'TC1', verdict: 'FAILED', cause: 'дані', note: 'n' }, { id: 'TC2', verdict: 'FAILED', cause: 'код', note: 'зробили → побачили' }], fixItems: [] } },
    o => o.verdict === 'REVIEW-ROUND: FAIL' && o.items.length === 1 && o.items[0].startsWith('- TC2 · код — ') || 'unexpected')
  await review('no case ran (environment) → PARTIAL, never PASS', {}, { 'review:reviewer': rev(), verify: { cases: [{ id: 'TC1', verdict: 'BLOCKED', cause: 'середовище', note: 'dev закритий' }], fixItems: [], blocked: 'dev API за входом' } },
    o => o.verdict === 'REVIEW-ROUND: PARTIAL' || 'unexpected')

  await review('every case BLOCKED and verify did not call itself blocked → still PARTIAL (nothing was checked)', {}, { 'review:reviewer': rev(), verify: { cases: [{ id: 'TC1', verdict: 'BLOCKED', cause: 'середовище', note: 'x' }, { id: 'TC2', verdict: 'BLOCKED', cause: 'дані', note: 'y' }], fixItems: [] } },
    o => o.verdict === 'REVIEW-ROUND: PARTIAL' || 'unexpected')
  await review('a case that passed on the old code too is counted apart', {}, { 'review:reviewer': rev(), verify: { cases: [{ id: 'TC1', verdict: 'PASS', cause: 'було й до змін', note: '' }, { id: 'TC2', verdict: 'PASS', note: '' }], fixItems: [] } },
    o => o.verdict === 'REVIEW-ROUND: PASS' && /verify: 2 PASS \(1 — було й до змін\)/.test(o.lines[1]) || 'unexpected')

  await review('browser: false (dev closed, the person chose «без браузера») → no verify, PARTIAL', { browser: false, design: true }, { 'review:reviewer': rev() },
    (o, c) => c.join() === 'review:reviewer' && o.verdict === 'REVIEW-ROUND: PARTIAL' && /не запускався — dev закритий/.test(o.lines[1]) || 'unexpected')
  await review('browser: false and a blocking finding → still FAIL', { browser: false }, { 'review:reviewer': rev([{ file: 'a.ts', line: 1, what: 'w', repro: 'r', fix: 'f' }]) },
    o => o.verdict === 'REVIEW-ROUND: FAIL' && o.items.length === 1 || 'unexpected')

  await review('verify came back with no case at all → PARTIAL, never PASS', {}, { 'review:reviewer': rev(), verify: { cases: [], fixItems: [] } },
    o => o.verdict === 'REVIEW-ROUND: PARTIAL' || 'unexpected')

  // ── review-flow: the logic lens on L ──
  const cxRev = { blocking: [{ file: 'src/a.ts', line: 7, what: 'подвійний submit', repro: 'Enter двічі → два POST', fix: 'exhaustMap' }, { file: '', line: 0, what: 'без файла', repro: '', fix: '' }], notes: ['нотатка'], status: 'READY: /w/.claude/work/ISTL-1/.round/codex-review-logic-r1.json' }
  await review('L: Codex reads logic, Claude reads ui — the Claude logic reviewer is not called', { lane: 'L' }, { 'review:logic (codex)': cxRev, 'review:ui': rev([], 'ui review') },
    (o, c, p) => c.join() === 'review:logic (codex),review:ui,verify' && o.verdict === 'REVIEW-ROUND: FAIL' && o.items.length === 1 && /^- R1 · код — `src\/a\.ts:7` — подвійний submit/.test(o.items[0])
      && /logic — codex · ui — claude/.test(o.reviewMd.split('\n')[0]) && /### logic — codex/.test(o.reviewMd) && /без файла/.test(o.reviewMd) && /нотатка/.test(o.reviewMd) && o.codex === '1 blocking' && o.codexItems === 2
      && /codex-run\.sh ISTL-1 review-logic --round 1/.test(p['review:logic (codex)']) || 'unexpected')
  await review('L: Codex clean and ui clean → PASS', { lane: 'L' }, { 'review:logic (codex)': { blocking: [], notes: [], status: 'READY: f' }, 'review:ui': rev() },
    o => o.verdict === 'REVIEW-ROUND: PASS' && o.codex === '0 blocking' || 'unexpected')
  for (const [name, st] of [['CODEX_OFF', 'SKIP: off'], ['over the limit', 'NEEDS-DECISION (limit: 5h 93% ↻0h48)'], ['an error', 'ERROR: timeout 420s']]) {
    await review(`L: ${name} → the Claude reviewer reads the logic lens, ONE entry per lens`, { lane: 'L' }, { 'review:logic (codex)': { blocking: [{ file: 'x.ts', line: 1, what: 'w', repro: 'r', fix: 'f' }], notes: [], status: st }, 'review:logic': rev([], 'claude logic'), 'review:ui': rev([], 'ui review') },
      (o, c) => c.join() === 'review:logic (codex),review:ui,verify,review:logic' && o.verdict === 'REVIEW-ROUND: PASS' && o.items.length === 0 && o.reviewMd.split('\n')[0].includes(`logic — claude (codex: ${st})`) && /claude logic/.test(o.reviewMd) && /review: 0 blocking · 2\/2/.test(o.lines[0]) || 'unexpected')
  }
  await review('L: the forwarder died → the Claude fallback', { lane: 'L' }, { 'review:logic (codex)': null, 'review:logic': rev(), 'review:ui': rev() },
    (o, c) => c.includes('review:logic') && o.verdict === 'REVIEW-ROUND: PASS' && /logic — claude \(codex: no answer\)/.test(o.reviewMd) || 'unexpected')
  await review('L: Codex dead AND the Claude fallback dead → PARTIAL', { lane: 'L' }, { 'review:logic (codex)': null, 'review:logic': null, 'review:ui': rev() },
    o => o.verdict === 'REVIEW-ROUND: PARTIAL' && /1\/2 reviewer/.test(o.lines[0]) || 'unexpected')
  await review('L: codex: false → both lenses are Claude, as before', { lane: 'L', codex: false }, { 'review:logic': rev(), 'review:ui': rev() },
    (o, c) => c.join() === 'review:logic,review:ui,verify' && o.verdict === 'REVIEW-ROUND: PASS' && o.codex === 'off' || 'unexpected')
  await review('L fix round → one Claude reviewer, no Codex', { lane: 'L', fix: true, prevTree: 't0' }, { 'review:reviewer': rev() },
    (o, c) => c.join() === 'review:reviewer,verify' && / · fix delta\n/.test(o.reviewMd) || 'unexpected')
  await review('precedents reach the reviewer', { precedents: '- ISTL-7793 r3 · fix-list — …' }, { 'review:reviewer': rev() },
    (o, c, p) => /already broke[\s\S]*ISTL-7793 r3/.test(p['review:reviewer']) && !/ISTL-7793/.test(p.verify) || 'unexpected')

  console.log(`workflows: ${pass} passed · ${fail} failed`)
  process.exit(fail ? 1 : 0)
})().catch(e => { console.log('  FAIL the harness threw: ' + (e && e.stack || e)); console.log(`workflows: ${pass} passed · ${fail + 1} failed`); process.exit(1) })
