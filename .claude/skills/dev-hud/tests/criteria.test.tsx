import { describe, expect, mock, test } from 'claude-code/testing'

import { acCell, acLint, acRuns, criteria, fateOf, lastVerdict, matchRow, planCriteria, planFates, planTitles, specMap, targetOf, ticketCriteria, unitGreen, verifyRows } from '../hooks/criteria'

const TICKET = [
  '## Custom fields',
  '### Acceptance criteria',
  '1. du -sh {{src/assets/img}} before/after: 51 MB → ~10 MB.',
  '',
  '2. Smoke on key pages: no 404 on assets/img/*',
  '   in the console.',
  '',
  '3. Prod: one week after release, no 404s.',
  '',
  '## Зв\'язані тікети',
  '1. not a criterion',
].join('\n')

const SCENARIOS = [
  '## Spec map',
  '| Requirement · Scenario | AC | Route | Target | Assert via |',
  '|---|---|---|---|---|',
  '| Assets · Folder size after cleanup | AC1 | verify·manual | du | ≤ 12 MB |',
  '| Assets · Template references the WebP | AC1, AC2 | unit | spec | attrs |',
  '| Smoke · Smoke pages request no missing image asset | AC2 | verify·e2e · Smoke | app | 0 × 404 |',
  '| Smoke · Image capture sees successful asset responses | AC2 | verify·e2e · Capture | app | ≥ 1 |',
].join('\n')

const VERIFY = [
  '## round 1 · tree a',
  '### Acceptance criteria',
  '- [x] Assets · Folder size after cleanup — PASS: 10 MB',
  '- [x] Smoke pages request no missing image asset (e2e) — PASS (e2e: authored): 6 pages',
  '- [ ] Smoke · Image capture sees successful asset responses — FAILED: zero /assets/img/ responses on /pro-plan',
  '### Verdict: FAIL (1 failed)',
].join('\n')

describe('where the criteria come from', () => {
  test('the ticket field: numbered paragraphs, Jira markup gone, the section ends at the next heading', () => {
    expect(ticketCriteria(TICKET)).toEqual([
      { n: 1, text: 'du -sh src/assets/img before/after: 51 MB → ~10 MB.' },
      { n: 2, text: 'Smoke on key pages: no 404 on assets/img/* in the console.' },
      { n: 3, text: 'Prod: one week after release, no 404s.' },
    ])
  })

  test('the plan, for a ticket without the field', () => {
    expect(planCriteria('- Acceptance criteria → change:\n  - AC1 «no blank band under the bar» → delete\n  - AC2 «no jump» → nothing')).toEqual([
      { n: 1, text: 'no blank band under the bar' },
      { n: 2, text: 'no jump' },
    ])
  })

  test('the spec map: names, every AC a row proves, the route', () => {
    expect(specMap(SCENARIOS).map(r => [r.acs, r.route])).toEqual([[[1], 'manual'], [[1, 2], 'unit'], [[2], 'e2e'], [[2], 'e2e']])
  })

  test('verify rows: checkbox, emoji or verdict word; a later round replaces an earlier row', () => {
    const rows = verifyRows(`${VERIFY}\n## round 2 · tree b\n### Acceptance criteria\n- ⏳ 1 Assets · Folder size after cleanup — not yet tested\n- 🟤 Skipped one — SKIPPED: needs prod\n`)
    expect(rows.map(r => [r.name, r.state])).toEqual([
      ['Assets · Folder size after cleanup', 'open'],
      ['Smoke pages request no missing image asset (e2e)', 'pass'],
      ['Smoke · Image capture sees successful asset responses', 'fail'],
      ['Skipped one', 'skipped'],
    ])
    expect(rows[2]?.note).toBe('zero /assets/img/ responses on /pro-plan')
  })

  test('a row spelled differently still finds its scenario; an unrelated one does not', () => {
    const rows = verifyRows('### Acceptance criteria\n- [x] No blank band / card height holds — PASS: ok\n- [x] lead-hub smoke — PASS: ok')
    expect(matchRow('Req · The card height holds at the pin instant', rows)?.state).toBe('pass')
    expect(matchRow('Req · More Filters stays reachable while pinned', rows)).toBeUndefined()
  })
})

describe('the formats verify really writes', () => {
  test('verdicts appended after the e2e suite replace the ⏳ rows of the same number', () => {
    const rows = verifyRows([
      '## round 1 · tree a',
      '### Acceptance criteria',
      '- ⏳ 1 Tags list opens in the flow on My Tickets — not yet tested',
      '- ⏳ 2 Multi-select ticking keeps the list open — not yet tested',
      '### e2e suite',
      '- search-filters: 12 passed / 1 failed',
      '#### Verdicts (supersede the ⏳ list above)',
      '- [x] 1 Tags list opens in the flow — PASS (e2e)',
      '- [ ] 2 Multi-select ticking — FAILED: panel closes after the first tick',
      '### Verdict: FAIL (1/2)',
      '- not a row',
    ].join('\n'))
    expect(rows.map(r => [r.name, r.state])).toEqual([['Tags list opens in the flow', 'pass'], ['Multi-select ticking', 'fail']])
    expect(matchRow('Req · Tags list opens in the flow on My Tickets', rows)?.state).toBe('pass')
  })

  test('a round-tagged verdict counts; only a plain PASS settles the rows verify did not name', () => {
    expect(lastVerdict('## round 2 · x\n### Verdict (round 2): PASS for row 6')).toBe('PASS')
    expect(lastVerdict('## round 1 · x\n### Verdict: PARTIAL-PASS — 7/8')).toBe('PARTIAL-PASS')
    expect(lastVerdict('## round 3 · x\n### Verdict\nPASS (16/16 runtime rows PASS)')).toBe('PASS')
    expect(lastVerdict('## round 3 · x\n### Verdict\nNotes first\nPASS')).toBeNull()
    // a round still running keeps the last settled verdict; its own ⏳ rows re-open only themselves
    const running = '## round 3 · x\n### Verdict: PASS\n## round 4 · y\n### Acceptance criteria\n- ⏳ Folder size after cleanup (re-drive)'
    expect(lastVerdict(running)).toBe('PASS')
    expect(lastVerdict(`${running}\n### Verdict: FAIL (1 failed)`)).toBe('FAIL')
    const reopened = (row: string) => `## round 1 · x\n### Acceptance criteria\n- [x] Assets · Folder size after cleanup — PASS\n### Verdict: PASS\n## round 2 · y\n### Acceptance criteria\n${row}`
    expect(criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify: reopened('- ⏳ Folder size after cleanup (re-drive)') }).items[0]?.scenarios.map(s => s.state)).toEqual(['open', 'likely'])
    expect(criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify: reopened('- [x] Folder size after cleanup — PASS (e2e)') }).items[0]?.scenarios.map(s => s.state)).toEqual(['pass', 'likely'])
    const verify = (word: string) => `## round 1 · x\n### Acceptance criteria\n- [x] Assets · Folder size after cleanup — PASS\n### Verdict (round 1): ${word}`
    expect(criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify: verify('PASS') }).items[0]?.scenarios.map(s => s.state)).toEqual(['pass', 'likely'])
    expect(criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify: verify('PARTIAL-PASS — 7/8') }).items[0]?.scenarios.map(s => s.state)).toEqual(['pass', 'open'])
  })

  test("a near miss never takes the row another scenario names, nor one sharing under 3 words", () => {
    const rows = verifyRows('### Acceptance criteria\n- [x] Every host keeps the painted card — PASS\n- [ ] Focus ring missing — FAILED: none')
    const names = ['Pin · Pinned card keeps its content painted', 'Pin · Every host keeps the painted card']
    expect(matchRow(names[0] ?? '', rows, names)).toBeUndefined()
    expect(matchRow(names[1] ?? '', rows, names)?.state).toBe('pass')
    expect(matchRow('A11y · Focus ring visible', rows)).toBeUndefined()
  })
})

describe('how each criterion stands', () => {
  test('passed, failed with the reason, and one no scenario covers', () => {
    const { items, source } = criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify: VERIFY })
    expect(source).toBe('ticket')
    expect(items.map(a => [a.n, a.state])).toEqual([[1, 'open'], [2, 'fail'], [3, 'uncovered']])
    expect(items[1]?.note).toBe('Image capture sees successful asset responses: zero /assets/img/ responses on /pro-plan')
    // the unit row was never named by verify and the round failed: still open
    expect(items[0]?.scenarios.map(s => s.state)).toEqual(['pass', 'open'])
  })

  test('a PASS round does not tick what it did not name: ≈ until a row or the specs say so', () => {
    const verify = VERIFY.replace('— FAILED: zero', '— PASS: some').replace('### Verdict: FAIL (1 failed)', '### Verdict: PASS')
    const { items } = criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify })
    // AC1: its unit scenario was never named; AC2: «Smoke pages … (e2e)» names its scenario only by its words
    expect(items.map(a => a.state)).toEqual(['likely', 'likely', 'uncovered'])
    expect(criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify, state: 'certify started: a\nimplement done: b\n' }).items[0]?.state).toBe('pass')
  })

  test("before a plan there are no scenarios: open, never 'not covered'", () => {
    expect(criteria({ ticket: TICKET, plan: '', scenarios: '', verify: '' }).items.map(a => a.state)).toEqual(['open', 'open', 'open'])
  })

  test("no numbered criteria anywhere: verify's own checklist is the list", () => {
    const { items, source } = criteria({ ticket: '', plan: '', scenarios: '', verify: VERIFY })
    expect(source).toBe('verify')
    expect(items.map(a => a.state)).toEqual(['pass', 'pass', 'fail'])
  })
})

test('the pane shows the checklist, the reason under a failed criterion, and opens one to its scenarios', async ($, on) => {
  mock.clock(on)
  const repo = '/w/.worktrees/ISTL-30'
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-30/ticket.md': `# ISTL-30 — Images\n${TICKET}`,
    '/w/.claude/work/ISTL-30/state.md': 'verify done: a\n',
    '/w/.claude/work/ISTL-30/scenarios.md': SCENARIOS,
    '/w/.claude/work/ISTL-30/verify.md': VERIFY,
  }
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('process.run', async (_$, e) => {
    const args = e.argv.slice(3).join(' ')
    const out = args === 'rev-parse --show-toplevel' ? `${repo}\n` : args === 'rev-parse --abbrev-ref HEAD' ? 'feature/x\n' : ''
    return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-e2e ISTL-30' } as never)

  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Button', key: 'ac-fold' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /0 з 3/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '✗' })).toBeTruthy()
  // folded, a failed sub-criterion still shows, with verify's words under it
  expect(await ui.find({ type: 'Text', text: /Image capture sees successful asset responses/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /zero \/assets\/img\/ responses/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /1 критерій без жодного сценарію/ })).toBeTruthy()
  // open criterion 2: its scenarios with their routes and verify's words
  await ui.press({ key: 'acb:2' })
  expect(await ui.find({ type: 'Text', text: /Smoke pages request no missing image asset/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /zero \/assets\/img\/ responses on \/pro-plan/ })).toBeTruthy()
  // c folds the list to its header
  await ui.press({ key: 'ac-fold' })
  expect(await ui.find({ type: 'Button', key: 'acb:1' })).toBeFalsy()
})

// plan.md § Scope as ISTL-7707 wrote it, before the fate words existed: glosses with arrows of their own.
const PLAN_7707 = [
  '## Plan: ISTL-7707',
  '### Scope',
  '- Acceptance criteria → change:',
  '  - AC1 (51 MB → ~10–12 MB; prod/dev builds green) → commit 1 + the script.',
  '  - AC3 (CloudFront logs after a week) → post-release, not verifiable in the dev cycle; stays a Risk note.',
  '  - AC7 (AI-dialog asset ≤ 200 KB) → **step 4, out of scope** (it is `sphere.gif`).',
  '  - AC8–AC10 (ngSrc everywhere, Lighthouse, NG02952) → **step 5, out of scope**.',
  '  - AC11 (lint + tests green) → every commit (`fe-check.sh`).',
  '### Risks',
  '- AC1 (logo.png) → would be deleted; must not count as a fate line',
].join('\n')

describe('where each criterion and scenario comes from', () => {
  test('the AC cell: the ticket as written, our reading, ours, the person\'s decision', () => {
    expect(acCell('AC1')).toEqual({ acs: [1], parents: [1], origin: 'ticket', readings: [], why: '' })
    expect(acCell('AC1, AC3* — 6 pages, our pick')).toEqual({ acs: [1, 3], parents: [1, 3], origin: 'ticket', readings: [3], why: '6 pages, our pick' })
    expect(acCell('own — risk: logo.png is the push icon')).toEqual({ acs: [], parents: [], origin: 'own', readings: [], why: 'risk: logo.png is the push icon' })
    expect(acCell('user — plan gate: ≤ 150 KB')).toEqual({ acs: [], parents: [], origin: 'user', readings: [], why: 'plan gate: ≤ 150 KB' })
    // ours and the person's under a criterion: it ticks nothing, it stands under AC8
    expect(acCell('AC8 · own — risk: a module without the import')).toEqual({ acs: [], parents: [8], origin: 'own', readings: [], why: 'risk: a module without the import' })
    expect(acCell('AC5 · user — Dmytro 2026-10-09 (800×734)')).toMatchObject({ acs: [], parents: [5], origin: 'user' })
    // a map written before the tags: a row naming no criterion is ours
    expect(acCell('').origin).toBe('own')
    expect(acCell('AC1/AC3').acs).toEqual([1, 3])
  })

  test('a ticket without the AC field: the list under an Acceptance criteria line in the description; a plan glossing its own', () => {
    const md = '## Description\nFix it.\n\nAcceptance criteria\n\n1. Active program keeps its geo.\n\n2. Draft saves as today.\n\n## Custom fields\n### Status category\nIn Progress\n'
    expect(ticketCriteria(md)).toEqual([{ n: 1, text: 'Active program keeps its geo.' }, { n: 2, text: 'Draft saves as today.' }])
    expect(planCriteria('### Scope\n  - AC1 (active: no update) → guard\n  - AC2 (draft saves) → same method\n- AC1 (again) → risk')).toEqual([
      { n: 1, text: 'active: no update' }, { n: 2, text: 'draft saves' },
    ])
  })

  test('a fate: its leading word, else what an older plan\'s words say', () => {
    expect(fateOf('later: step 4 owns it')).toEqual({ fate: 'later', note: 'step 4 owns it' })
    expect(fateOf('not FE — the BE ticket')).toEqual({ fate: 'not-fe', note: 'the BE ticket' })
    expect(fateOf('this round: commit 1').fate).toBe('round')
    expect(fateOf('commit 2').fate).toBe('round')
    expect(fateOf('`/dev-push` lint-parity + full suite, not a scenario.').fate).toBe('every')
  })

  test('plan.md § Scope gives every criterion its fate, ranges included; other sections give none', () => {
    const f = planFates(PLAN_7707)
    expect([1, 3, 7, 8, 9, 10, 11].map(n => f.get(n)?.fate)).toEqual(['round', 'post-release', 'later', 'later', 'later', 'later', 'every'])
    expect(f.get(7)?.note).toMatch(/^step 4, out of scope/)
    expect(f.size).toBe(7)
  })

  test('a deferred criterion is neither ticked nor a gap; a guard of ours ticks no criterion', () => {
    const ticket = '### Acceptance criteria\n1. Folder shrinks.\n\n3. CloudFront has no 404.\n\n7. AI asset ≤ 200 KB.\n\n11. lint and tests green.\n'
    const scen = [
      '## Spec map',
      '| Requirement · Scenario | AC | Route | Target | Assert via |',
      '|---|---|---|---|---|',
      '| Assets · Folder size after cleanup | AC1* — ≤ 12 MB, our number | verify·manual | du | x |',
      '| Assets · Keep-list entries are never reported | own — risk: logo.png is the push icon | verify·manual | x | x |',
      '| Phone · Phone image ≤ 150 KB | user — answered at the plan gate | verify·manual | x | x |',
    ].join('\n')
    const verify = '## round 1 · t\n### Acceptance criteria\n- [x] Folder size after cleanup — PASS\n- [x] Keep-list entries are never reported — PASS\n- [ ] Phone image ≤ 150 KB — FAILED: 180 KB\n### Verdict: FAIL'
    const { items, extras } = criteria({ ticket, plan: PLAN_7707, scenarios: scen, verify })
    expect(items.map(a => [a.n, a.state, a.fate])).toEqual([[1, 'pass', 'round'], [3, 'deferred', 'post-release'], [7, 'deferred', 'later'], [11, 'open', 'every']])
    expect(items[0]?.scenarios[0]?.reading).toBe('≤ 12 MB, our number')
    expect(extras.map(x => [x.origin, x.name, x.state, x.why])).toEqual([
      ['own', 'Keep-list entries are never reported', 'pass', 'risk: logo.png is the push icon'],
      ['user', 'Phone image ≤ 150 KB', 'fail', 'answered at the plan gate'],
    ])
  })
})

// ISTL-7699 as verify wrote it: rows renamed each round, a round that carried six ids in one row,
// a row naming its criterion instead of its scenario, and a plan whose criteria were already true.
describe('the criteria stay in step with what verify and implement settled', () => {
  const ticket = '### Acceptance criteria\n1. Source has no Roboto.\n\n2. No Roboto request.\n\n4. Stripe loads Poppins locally.\n\n6. Prod build within budget.\n\n7. Landings do not jump.\n\n8. Bebas stays.\n'
  const scen = [
    '## Spec map',
    '| Requirement · Scenario | AC | Route | Target | Assert via |',
    '|---|---|---|---|---|',
    '| Fonts · Source tree references only Roboto Mono | AC1* — grep extended | verify·manual | grep | two lines |',
    '| Fonts · Cold load fetches fonts from the app origin only | — unchanged (living spec) | — | — | — |',
    '| Fonts · Production build emits hashed font files and two preloads | AC6 | verify·manual | build | exit 0 |',
    '| Fonts · Stripe font sources are the shell faces | AC4 | unit | spec | length 4 |',
    '| Fonts · An inline stylesheet resolves font URLs | own — Safari | unit | spec | absolute |',
    '| Fonts · Stripe Elements load Poppins from the app origin | AC4 | verify·e2e | app | 0 Google |',
  ].join('\n')
  const plan = '### Scope\n- Acceptance criteria (fate first):\n  - AC1 → this round: grep\n  - AC2 → already true (living spec, QA-confirmed)\n  - AC7, AC8 → already true (living spec)\n### Steps\n'
  const verify = [
    '## round 1 · tree a',
    '### Acceptance criteria',
    '- [x] R1 verify·e2e Stripe Elements load Poppins from app origin (coupon-club) — PASS (by hand)',
    '- [x] R5 verify·manual source references only Roboto Mono — PASS: 2 lines',
    '- [x] R7 verify·manual (AC6) prod build — PASS: exit 0',
    '### Verdict: PARTIAL (2/3)',
    '## round 2 · tree b',
    '### Acceptance criteria',
    '- [ ] R7 prod build — FAILED: budget',
    '### Verdict: FAIL',
    '## round 3 · tree b',
    '### Acceptance criteria',
    '- [x] R1, R5, R7 — PASS (carried from round 2 — no touched file); R4 — 🟤 SKIPPED',
    '### Verdict: PARTIAL (3/4)',
  ].join('\n')
  const state = 'certify started: a\ncertify done: b\nimplement started: c\nimplement done: d\nverify done: e\n'

  test('one row per R id across rounds: renamed, carried in a list, its criterion kept', () => {
    const rows = verifyRows(verify)
    expect(rows.map(r => [r.name, r.state, r.round])).toEqual([
      ['Stripe Elements load Poppins from app origin (coupon-club)', 'pass', 2],
      ['source references only Roboto Mono', 'pass', 2],
      ['prod build', 'pass', 2],
    ])
    expect(rows[2]?.aliases).toEqual(['prod build'])
    expect(rows[2]?.acs).toEqual([6])
  })

  test('a fate list and «already true»: the plan settles a criterion no scenario of this round proves', () => {
    const f = planFates(plan)
    expect([1, 2, 7, 8].map(n => f.get(n)?.fate)).toEqual(['round', 'already', 'already', 'already'])
    expect(fateOf('already true (QA-confirmed)').fate).toBe('already')
  })

  test('the specs are green once implement finished after them; a rewrite re-opens them', () => {
    expect(unitGreen(state)).toBe(true)
    expect(unitGreen(`${state}certify started: f\n`)).toBe(false)
    expect(unitGreen('certify started: a\ncertify done: b\nimplement started: c\n')).toBe(false)
    expect(unitGreen('')).toBe(false)
    // a fix round running: the code under the specs is changing until it ends
    expect(unitGreen(`${state}implement started: f\n`)).toBe(false)
    expect(unitGreen(`${state}implement started: f\nimplement done: g\n`)).toBe(true)
  })

  test('ac-runs.md: a criterion\'s unit rows tick on their own run, red on a red one, re-open when a file they depend on moved', () => {
    const map = [
      '## Spec map',
      '| Requirement · Scenario | AC | Route | Target | Assert via | Files |',
      '|---|---|---|---|---|---|',
      '| Guard · Blocked save | AC1 | unit | `src/app/x/x.store.spec.ts` (store) | no update | `src/app/x/x.store.ts` |',
      '| Field · Snaps back | AC2 | unit | `x.component.spec.ts` (component) | chips | `src/app/x/field/**` |',
      '| Field · Smoke | own — regression | unit | same spec | chips | `src/app/x/field/**` |',
    ].join('\n')
    const runs = [
      '# ac-runs — written by fe-check.sh',
      'AC1 unit: PASS 2026-10-14T10:00:00+03:00 · tree aaaa · 1 spec file(s) · src/app/x/x.store.spec.ts',
      'AC2 unit: FAIL 2026-10-14T10:01:00+03:00 · tree aaaa · 1 spec file(s) · src/app/x/field/x.component.spec.ts · 2 red',
      'AC2 unit: PASS 2026-10-14T10:05:00+03:00 · tree bbbb · 1 spec file(s) · src/app/x/field/x.component.spec.ts',
    ].join('\n')
    expect([...acRuns(runs).entries()].map(([k, r]) => [k, r.state, r.tree, r.files])).toEqual([
      ['AC1', 'pass', 'aaaa', ['src/app/x/x.store.spec.ts']], ['AC2', 'pass', 'bbbb', ['src/app/x/field/x.component.spec.ts']],
    ])
    expect(specMap(map).map(r => r.files)).toEqual([['src/app/x/x.store.ts'], ['src/app/x/field/**'], ['src/app/x/field/**']])
    const ticket = '### Acceptance criteria\n1. guard\n\n2. field\n'
    // no state line at all: the runs alone tick AC1 and AC2; the `own` row has no run and stays open
    const a = criteria({ ticket, plan: '', scenarios: map, verify: '', acRuns: runs })
    expect(a.items.map(i => [i.n, i.state])).toEqual([[1, 'pass'], [2, 'pass']])
    expect(a.items[0]?.scenarios[0]?.basis).toBe('specs')
    expect(a.items.map(i => i.unitRun?.state)).toEqual(['pass', 'pass'])
    expect(a.extras.map(e => e.state)).toEqual(['open'])
    // the last line per key wins: with the FAIL line last, AC2 is red with its note
    const b = criteria({ ticket, plan: '', scenarios: map, verify: '', acRuns: runs.split('\n').slice(0, 3).join('\n') })
    expect(b.items[1]?.state).toBe('fail')
    expect(b.items[1]?.scenarios[0]?.note).toBe('2 red')
    // a file under AC2's Files moved since its run's tree: owed a run again; AC1's did not
    const moved = (tree: string) => (tree === 'bbbb' ? ['src/app/x/field/x.component.ts'] : tree === 'aaaa' ? [] : null)
    const c = criteria({ ticket, plan: '', scenarios: map, verify: '', acRuns: runs, moved })
    expect(c.items.map(i => i.state)).toEqual(['pass', 'open'])
    expect(c.items.map(i => i.unitRun?.state)).toEqual(['pass', 'stale'])
    expect(b.items[1]?.unitRun?.state).toBe('fail')
    expect(c.items[1]?.scenarios[0]?.note).toContain('x.component.ts')
    // without the file, unit rows fall back to the implement round as before
    expect(criteria({ ticket, plan: '', scenarios: map, verify: '', state }).items.map(i => i.state)).toEqual(['pass', 'pass'])
    expect(criteria({ ticket, plan: '', scenarios: map, verify: '' }).items.map(i => i.state)).toEqual(['open', 'open'])
  })

  test('a renumbered checklist never hands one scenario\'s verdict to another; an [extra] check ticks nothing', () => {
    const renumbered = [
      '## round 1 · a', '### Acceptance criteria',
      '- [x] R1 source references only Roboto Mono — PASS',
      '- [ ] R2 prod build — FAILED: budget',
      '### Verdict: FAIL',
      '## round 2 · b', '### Acceptance criteria',
      '- [x] R2 Stripe Elements load Poppins from the app origin — PASS',
      '### Verdict: PARTIAL',
    ].join('\n')
    const rows = verifyRows(renumbered)
    expect(rows.map(r => [r.name, r.state])).toEqual([
      ['source references only Roboto Mono', 'pass'], ['prod build', 'fail'], ['Stripe Elements load Poppins from the app origin', 'pass'],
    ])
    // the same id, the same check spelled shorter: still one row
    expect(verifyRows('## round 1 · a\n### Acceptance criteria\n- [ ] R2 prod build stays in budget — FAILED: x\n## round 2 · b\n### Acceptance criteria\n- [x] R2 prod build — PASS').map(r => r.state)).toEqual(['pass'])
    const extra = '## round 1 · a\n### Acceptance criteria\n- [x] [extra] Production build hashed font files on the raw payload — PASS\n### Verdict: PARTIAL'
    expect(criteria({ ticket, plan, scenarios: scen, verify: extra, state }).items.find(a => a.n === 6)?.state).toBe('open')
  })

  test('a tick needs a row under the scenario\'s own title: a renamed row or one naming only its criterion is ≈', () => {
    const { items, extras } = criteria({ ticket, plan, scenarios: scen, verify, state })
    // R5 «source references…», R1 «…from app origin (coupon-club)», R7 «(AC6) prod build»: found, not named
    expect(items.map(a => [a.n, a.state])).toEqual([[1, 'likely'], [2, 'pass'], [4, 'likely'], [6, 'likely'], [7, 'pass'], [8, 'pass']])
    // the agent renames its rows (ac-status.sh told it which): every one ticks
    const renamed = `${verify}\n## round 4 · tree c\n### Acceptance criteria\n` + ['Source tree references only Roboto Mono', 'Production build emits hashed font files and two preloads', 'Stripe Elements load Poppins from the app origin'].map(t => `- [x] ${t} — PASS (carried from round 3 — no touched file)`).join('\n') + '\n### Verdict: PASS'
    expect(criteria({ ticket, plan, scenarios: scen, verify: renamed, state }).items.map(a => a.state)).toEqual(['pass', 'pass', 'pass', 'pass', 'pass', 'pass'])
    // the living-spec context row is neither ours nor the ticket's
    expect(extras.map(x => [x.name, x.state])).toEqual([['An inline stylesheet resolves font URLs', 'pass']])
    // before implement finished, the unit scenarios wait
    expect(criteria({ ticket, plan, scenarios: scen, verify, state: '' }).items.find(a => a.n === 4)?.scenarios.map(s => s.state)).toEqual(['open', 'likely'])
    // and each mark says what made it: specs, a row found by its words, a row naming only its criterion
    expect(items.find(a => a.n === 4)?.scenarios.map(s => s.basis)).toEqual(['specs', 'loose'])
    expect(items.find(a => a.n === 6)?.scenarios.map(s => s.basis)).toEqual(['criterion'])
  })

  test('a fix round opened after the last verify round makes its verify-side findings pending, the next verify round makes them real', () => {
    const scenX = `${scen}\n| Fonts · Bebas renders | AC12 | verify·manual | app | ok |`
    const reopened = `${state}note: ship gate: Повернути → /dev-implement\nimplement started: f\n`
    const out = acLint({ ticket, plan, scenarios: scenX, verify, state: reopened })
    // plan-side findings stay disagreements; the round 3 merged row is no scenario's, so it stays too
    expect(out.filter(f => !f.pending).map(f => f.kind)).toEqual(['no-fate', 'unknown-ac', 'orphan'])
    expect(out.filter(f => f.pending).map(f => f.kind)).toEqual(['unjudged', 'unjudged', 'unjudged', 'unjudged'])
    // a verify round begun since owes the rows: real again
    const reverified = `${reopened}implement done: g\nverify started: h\n`
    expect(acLint({ ticket, plan, scenarios: scenX, verify, state: reverified }).some(f => f.pending)).toBe(false)
    // no state (a work dir copied without it): nothing is pending
    expect(acLint({ ticket, plan, scenarios: scenX, verify }).some(f => f.pending)).toBe(false)
  })

  test('an answered FAIL verdict makes the verify-side findings pending at once; an unanswered one keeps them real', () => {
    const scenX = `${scen}\n| Fonts · Bebas renders | AC12 | verify·manual | app | ok |`
    const failed = `${state}verify started: v\nverify done (FAIL, 3/4 runtime): w\n`
    expect(acLint({ ticket, plan, scenarios: scenX, verify, state: failed }).some(f => f.pending)).toBe(false)
    const answered = `${failed}verify gate: approved x\n`
    const owed = acLint({ ticket, plan, scenarios: scenX, verify, state: answered }).filter(f => f.pending && f.kind === 'unjudged')
    expect(owed.length).toBeGreaterThan(0)
    // the pane names the owed row as the tree does, with its route — not the lint's sentence
    expect(owed.map(f => [f.scenario, f.route])).toContainEqual(['Bebas renders', 'manual'])
    // a PASS verdict answered is not a loop-back: its findings stay real
    const passed = `${state}verify started: v\nverify done (PASS, 4/4 runtime): w\nverify gate: approved x\n`
    expect(acLint({ ticket, plan, scenarios: scenX, verify, state: passed }).some(f => f.pending)).toBe(false)
  })

  test('every disagreement is named: a fate missing, a criterion the ticket lacks, loose and merged rows, a scenario with no row', () => {
    const scenX = `${scen}\n| Fonts · Bebas renders | AC12 | verify·manual | app | ok |`
    const kinds = acLint({ ticket, plan, scenarios: scenX, verify, state }).map(f => f.kind)
    // AC4 and AC6 have no fate line; AC12 is not the ticket's; round 3 merged three rows into one
    expect(kinds).toEqual(['no-fate', 'unknown-ac', 'orphan', 'unjudged', 'unjudged', 'unjudged', 'unjudged'])
    expect(acLint({ ticket, plan, scenarios: scen, verify, state })[0]?.text).toMatch(/AC4, AC6/)
    // a finished round naming every runtime scenario verbatim, plus an [extra] check: clean on the verify side
    const clean = [
      '## round 4 · tree c',
      '### Acceptance criteria',
      '- [x] Source tree references only Roboto Mono — PASS',
      '- [x] Production build emits hashed font files and two preloads — PASS',
      '- [x] Stripe Elements load Poppins from the app origin — PASS',
      '- [x] [extra] Prod dedup on the raw payload — PASS',
      '### Verdict: PASS',
    ].join('\n')
    expect(acLint({ ticket, plan, scenarios: scen, verify: `${verify}\n${clean}`, state }).map(f => f.kind)).toEqual(['no-fate'])
    // a shortened name is loose, with the scenario it should copy
    const loose = acLint({ ticket, plan, scenarios: scen, verify: '## round 1 · x\n### Acceptance criteria\n- [x] R5 source references only Roboto Mono — PASS\n### Verdict: PASS', state })
    expect(loose.find(f => f.kind === 'loose')?.text).toMatch(/«Source tree references only Roboto Mono»/)
    // a round still running is linted as soon as its checklist is written: the agent lints before its verdict
    const running = '## round 1 · x\n### Acceptance criteria\n' + ['Source tree references only Roboto Mono', 'Production build emits hashed font files and two preloads', 'Stripe Elements load Poppins from the app origin'].map(t => `- ⏳ ${t} — not yet tested`).join('\n')
    expect(acLint({ ticket, plan, scenarios: scen, verify: running, state }).map(f => f.kind)).toEqual(['no-fate'])
    expect(acLint({ ticket, plan, scenarios: scen, verify: `${running}\n- [x] R9 production build emits hashed font files — PASS`, state }).map(f => f.kind)).toEqual(['no-fate', 'loose'])
    // a round opened with no rows yet says nothing
    expect(acLint({ ticket, plan, scenarios: scen, verify: '## round 1 · x\n### Acceptance criteria\n', state }).map(f => f.kind)).toEqual(['no-fate'])
  })
})

test('the pane follows verify.md written behind its back, and names every disagreement', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-31'
  const scen = [
    '## Spec map',
    '| Requirement · Scenario | AC | Route | Target | Assert via |',
    '|---|---|---|---|---|',
    '| Assets · Folder size after cleanup | AC1 | verify·manual | du | ≤ 12 MB |',
  ].join('\n')
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-31/ticket.md': '# ISTL-31 — Images\n### Acceptance criteria\n1. Folder shrinks.\n',
    '/w/.claude/work/ISTL-31/state.md': 'verify started: a\n',
    '/w/.claude/work/ISTL-31/scenarios.md': scen,
  }
  let mtime = 1
  on('command.register', async () => ({ value: undefined }) as never)
  on('session.start', async () => ({ cwd: '/w' }) as never)
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('fs.stat', async (_$, e) => {
    if (e.path === '/w/.claude/work') return { value: { kind: 'dir', size: 0, mtimeMs: 1 } } as never
    if (files[e.path] === undefined) throw new Error('ENOENT')
    return { value: { kind: 'file', size: 1, mtimeMs: e.path.endsWith('verify.md') ? mtime : 1 } } as never
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('process.run', async (_$, e) => {
    const args = e.argv.slice(3).join(' ')
    const out = args === 'rev-parse --show-toplevel' ? `${repo}\n` : args === 'rev-parse --abbrev-ref HEAD' ? 'feature/x\n' : ''
    return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.session.start({ cwd: '/w' } as never)
  await $.prompt.submit({ text: '/dev-e2e ISTL-31' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 120, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /0 з 1/ })).toBeTruthy()
  await time.advance(5_000)
  // the verify agent appends its round from a heredoc: no tool call of this session
  files['/w/.claude/work/ISTL-31/verify.md'] = '## round 1 · x\n### Acceptance criteria\n- [x] R1 folder size — PASS: 10 MB\n### Verdict: PASS\n'
  mtime = 2
  await time.advance(5_000)
  await time.advance(1_600)
  // the row names the scenario loosely: ≈, not ✓, and said so above the list
  expect(await ui.find({ type: 'Text', text: '≈' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /0 з 1/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /розбіжностей 1/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /назвати дослівно як сценарій «Folder size after cleanup»/ })).toBeTruthy()
  // the agent renames the row: ✓ and no disagreement, on the next look
  files['/w/.claude/work/ISTL-31/verify.md'] = '## round 1 · x\n### Acceptance criteria\n- [x] Folder size after cleanup — PASS: 10 MB\n### Verdict: PASS\n'
  mtime = 3
  await time.advance(5_000)
  await time.advance(1_600)
  expect(await ui.find({ type: 'Text', text: /1 з 1/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /розбіжностей/ })).toBeFalsy()
})

// The tree: each criterion in the ticket's order, its one headline test (★), and under it the
// sub-criteria — ours and the person's included; a row naming no criterion stands apart.
describe('a criterion, its headline test and its sub-criteria', () => {
  const ticket = '### Acceptance criteria\n1. Folder shrinks.\n\n2. No 404 on key pages.\n\n3. CloudFront has no 404.\n\n5. Heavy images are WebP.\n'
  const plan = [
    '### Scope',
    '- AC1 «Папка img схудла до ~12 МБ» → this round: commit 1',
    '- AC2 «Ключові сторінки без 404 на картинки» → this round: smoke',
    '- AC3 «Прод без 404 тиждень» → post-release: logs only',
    '- AC5 «Важкі картинки у WebP» → this round: three files',
    '### Steps',
    '- AC9 «not a scope line» → nothing',
  ].join('\n')
  const scen = [
    '## Spec map',
    '| Requirement · Scenario | AC | Route | Target | Assert via |',
    '|---|---|---|---|---|',
    '| Assets · Folder lighter than main | AC1 | ★ check | `du -sb src/assets/img` vs origin/main | ≥ 40 MB |',
    '| Smoke · Key pages load every image | AC2 | ★ verify·e2e | new UI-ASSETS-SMOKE · `pages/smoke.page.ts` | 0 × 404 |',
    '| WebP · Paywall served as WebP | AC5 | ★ verify·e2e | UI-ASSETS-WEIGHT-01 | ≤ 200 KB |',
    '| WebP · Desktop width picks the desktop WebP | AC5 | unit | `src/app/x/deal-predictor-dialog.component.spec.ts` (component, NEW) | attrs |',
    '| WebP · Narrow width picks the mobile WebP | AC5 | unit | same spec | attrs |',
    '| WebP · Paywall photo is 800×734 | AC5 · user — Dmytro 2026-10-09 | unit | `quiz-paywall.component.spec.ts` | dims |',
    '| WebP · Keep-list stays | AC5 · own — risk: logo.png is the push icon | verify·manual | ls | present |',
    '| Pro plan · Renders unchanged | own — regression of the pro-plan page | verify·e2e | UI-PRO-01 | same |',
  ].join('\n')
  const verify = [
    '## round 1 · t',
    '### Acceptance criteria',
    '- [x] Folder lighter than main — PASS',
    '- [x] Key pages load every image — PASS',
    '- [x] Paywall served as WebP — PASS',
    '- [ ] Keep-list stays — FAILED: logo.png deleted',
    '- [x] Renders unchanged — PASS',
    '### Verdict: FAIL',
  ].join('\n')
  const state = 'certify started: a\nimplement started: b\nimplement done: c\n'

  test('the map: ★ marks the headline, the test is named short, a carried spec is the row above it', () => {
    const map = specMap(scen)
    expect(map.map(r => [r.route, r.headline, r.target])).toEqual([
      ['check', true, 'du -sb src/assets/img'],
      ['e2e', true, 'new UI-ASSETS-SMOKE'],
      ['e2e', true, 'UI-ASSETS-WEIGHT-01'],
      ['unit', false, 'deal-predictor-dialog.component.spec.ts'],
      ['unit', false, 'deal-predictor-dialog.component.spec.ts'],
      ['unit', false, 'quiz-paywall.component.spec.ts'],
      ['manual', false, ''],
      ['e2e', false, 'UI-PRO-01'],
    ])
    expect(targetOf('running app :4204, 6 routes, guest + wholesaler', 'e2e')).toBe('')
    expect(targetOf('npm run build:prod and then a long listing of every file in dist/stl/browser', 'check')).toMatch(/…$/)
  })

  test('the plan titles each criterion in § Scope only', () => {
    expect([...planTitles(plan)]).toEqual([[1, 'Папка img схудла до ~12 МБ'], [2, 'Ключові сторінки без 404 на картинки'], [3, 'Прод без 404 тиждень'], [5, 'Важкі картинки у WebP']])
  })

  test('ours and the person\'s rows stand under their criterion and can hold it back; a row naming none stands apart', () => {
    const { items, extras } = criteria({ ticket, plan, scenarios: scen, verify, state })
    expect(items.map(a => [a.n, a.title, a.state])).toEqual([
      [1, 'Папка img схудла до ~12 МБ', 'pass'],
      [2, 'Ключові сторінки без 404 на картинки', 'pass'],
      [3, 'Прод без 404 тиждень', 'deferred'],
      [5, 'Важкі картинки у WebP', 'fail'],
    ])
    const ac5 = items[3]
    expect(ac5?.scenarios.find(s => s.headline)?.target).toBe('UI-ASSETS-WEIGHT-01')
    expect(ac5?.children?.map(s => [s.origin, s.name, s.state, s.why])).toEqual([
      ['user', 'Paywall photo is 800×734', 'pass', 'Dmytro 2026-10-09'],
      ['own', 'Keep-list stays', 'fail', 'risk: logo.png is the push icon'],
    ])
    expect(ac5?.note).toBe('Keep-list stays: logo.png deleted')
    expect(extras.map(x => [x.origin, x.name])).toEqual([['own', 'Renders unchanged']])
  })

  test('a passing guard of ours never ticks a criterion no scenario of the ticket proves', () => {
    const only = '## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n| A · Guard | AC1 · own — risk | unit | `a.spec.ts` | x |\n'
    const { items } = criteria({ ticket: '### Acceptance criteria\n1. Folder shrinks.\n', plan: '', scenarios: only, verify: '', state })
    expect(items[0]?.state).toBe('uncovered')
    expect(items[0]?.children?.[0]?.state).toBe('pass')
  })

  test('the lint holds a ★ map to the tree: one headline per criterion of the round, a test under every sub-criterion', () => {
    const lint = (s: string) => acLint({ ticket, plan, scenarios: s, verify: '' }).map(f => f.kind)
    expect(lint(scen)).toEqual(['no-test'])
    // a ★ row naming two criteria heads only the first: AC5's headline is no second one for AC1
    expect(lint(scen.replace('| WebP · Paywall served as WebP | AC5 |', '| WebP · Paywall served as WebP | AC5/AC1 |'))).toEqual(['no-test'])
    const twoHeads = scen.replace('| AC5 | unit | `src/app/x/deal', '| AC5 | ★ check | `src/app/x/deal')
    expect(lint(twoHeads)).toContain('two-headlines')
    const noHead = scen.replace('| AC2 | ★ verify·e2e', '| AC2 | verify·e2e')
    expect(lint(noHead)).toContain('no-headline')
    const userAlone = `${scen}\n| X · Decided alone | user — plan gate | unit | \`x.spec.ts\` | x |`
    expect(lint(userAlone)).toContain('no-ac')
    // a map written before the stars is not held to them
    expect(lint(scen.replaceAll('★ ', ''))).toEqual([])
  })
})

// What the review of the tree found: ours never tick a criterion alone, and a failure of ours is never lost.
describe('ours can hold a criterion back, never tick it, never vanish', () => {
  const head = '## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n'
  const state = 'certify started: a\nimplement started: b\nimplement done: c\n'
  const ticket = '### Acceptance criteria\n1. One.\n\n2. Two.\n\n3. Three.\n\n4. Four.\n'
  const plan = '### Scope\n- AC1 «Один» → this round: x\n- AC2 «Два» → already true: round 1\n- AC3 «Три» → post-release: logs\n- AC4 «Чотири» → this round: y\n'
  const run = (rows: string[], verify: string) => criteria({ ticket, plan, scenarios: head + rows.join('\n'), verify, state })

  test('a guard under a deferred criterion stands apart, with its failure', () => {
    const { items, extras } = run(['| X · Keep-list stays | AC3 · own — risk | verify·manual | ls | x |'], '## round 1 · t\n### Acceptance criteria\n- [ ] Keep-list stays — FAILED: logo.png deleted\n')
    expect(items.find(a => a.n === 3)?.state).toBe('deferred')
    expect(extras.map(x => [x.name, x.state])).toEqual([['Keep-list stays', 'fail']])
  })

  test('an already-true criterion is held back by a failed decision of the person; a gap stays a gap until one of ours fails', () => {
    const verify = '## round 1 · t\n### Acceptance criteria\n- [ ] Decided thing — FAILED: wrong size\n- [x] Guard — PASS\n'
    const { items } = run(['| X · Decided thing | AC2 · user — plan gate | verify·e2e | UI-X-01 | x |', '| X · Guard | AC1 · own — risk | verify·e2e | UI-X-02 | x |'], verify)
    expect(items.find(a => a.n === 2)?.state).toBe('fail')
    expect(items.find(a => a.n === 1)?.state).toBe('uncovered')
  })

  test('a criterion whose ticket rows were all skipped stays skipped beside a passing guard of ours', () => {
    const verify = '## round 1 · t\n### Acceptance criteria\n- 🟤 Flagged path — SKIPPED: flag off\n'
    const { items } = run(['| X · Flagged path | AC4 | verify·e2e | UI-X-03 | x |', '| X · Guard spec | AC4 · own — risk | unit | `g.spec.ts` | x |'], verify)
    expect(items.find(a => a.n === 4)?.state).toBe('skipped')
  })

  test('the lint: a ★ counts only on the ticket\'s own e2e or check row; a sub-criterion naming a criterion the ticket lacks is named', () => {
    const lint = (rows: string[]) => acLint({ ticket, plan, scenarios: head + rows.join('\n'), verify: '' }).map(f => f.kind)
    const kinds = lint(['| X · Guard | AC1 · own — guard | ★ verify·e2e | UI-X-01 | x |', '| X · By hand | AC4 | ★ verify·manual | app | x |', '| X · Typo | AC9 · user — plan gate | unit | `t.spec.ts` | x |'])
    expect(kinds.filter(k => k === 'bad-headline')).toHaveLength(2)
    // the starred hand check is named once, as bad-headline, not again as a missing headline
    expect(kinds).not.toContain('no-headline')
    expect(kinds).toContain('unknown-ac')
  })

  test('a row drawn under two criteria keeps one identity; two rows sharing a short name keep two', () => {
    const { items } = run(['| Leads · Renders unchanged | AC1/AC4 | verify·e2e | UI-X-01 | x |', '| Pro plan · Renders unchanged | AC4 | verify·e2e | UI-X-02 | x |'], '')
    const keys = new Set(items.flatMap(a => a.scenarios).map(s => s.key))
    expect([...keys].sort()).toEqual(['Leads · Renders unchanged', 'Pro plan · Renders unchanged'])
  })
})

// The second review: how a map row is read, and where a row stands when the first criterion it names waits.
describe('reading the map as the tree orders it', () => {
  const head = '## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n'

  test('the route is the leading word, never a word in the note', () => {
    const map = specMap(head + [
      '| A · Size | AC1 | ★ check (not e2e: dist size) | `du -sb dist` | x |',
      '| A · Live | AC1 | ★ verify·manual (no e2e: live data) | app | x |',
      '| A · Old | AC1 | verify (e2e later) | app | x |',
    ].join('\n'))
    expect(map.map(r => r.route)).toEqual(['check', 'manual', 'e2e'])
  })

  test('`same spec` takes the last earlier row of its route, across the rows the tree puts between', () => {
    const map = specMap(head + [
      '| A · Head | AC5 | ★ verify·e2e | UI-X-01 | x |',
      '| A · First | AC5 | unit | `src/x/x.component.spec.ts` (component) | x |',
      '| A · Hand | AC5 | verify·manual | app | x |',
      '| A · Again | AC5 · user — gate | unit | same spec | x |',
    ].join('\n'))
    expect(map[3]?.target).toBe('x.component.spec.ts')
  })

  test('a pipe in a check command: escaped or inside backticks, the command stays whole', () => {
    const map = specMap(head + [
      '| A · Escaped | AC1 | check | `npm run build \\| du -sb dist` | x |',
      '| A · Raw | AC1 | check | `grep -c foo | wc -l` | 0 |',
    ].join('\n'))
    expect(map.map(r => r.target)).toEqual(['npm run build | du -sb dist', 'grep -c foo | wc -l'])
  })

  test('a row whose first criterion is deferred stands in full under the next live one; a ★ of ours is no headline', () => {
    const ticket = '### Acceptance criteria\n1. One.\n\n2. Two.\n\n3. Three.\n'
    const plan = '### Scope\n- AC1 «Один» → this round: x\n- AC2 «Два» → this round: y\n- AC3 «Три» → post-release: logs\n'
    const scen = head + [
      '| A · Guard | AC3, AC2 · own — risk | unit | `g.spec.ts` | x |',
      '| A · Ours starred | AC1 · own — guard | ★ verify·e2e | UI-X-01 | x |',
    ].join('\n')
    const { items, extras } = criteria({ ticket, plan, scenarios: scen, verify: '' })
    const guard = items.find(a => a.n === 2)?.children?.[0]
    expect(guard?.home).toBe(2)
    expect(items.find(a => a.n === 1)?.children?.[0]?.headline).toBe(false)
    expect(extras).toEqual([])
  })
})

// The third review: a stray backtick, skipped headlines, and one gap reported once.
describe('skipped stays skipped, a stray backtick keeps its row, a gap is named once', () => {
  const head = '## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n'
  const ticket = '### Acceptance criteria\n1. One.\n\n2. Two.\n\n4. Four.\n'
  const plan = '### Scope\n- AC1 «Один» → this round: x\n- AC2 «Два» → this round: y\n- AC4 «Чотири» → this round: z\n'

  test('a stray backtick in a name keeps the row and its route', () => {
    const map = specMap(head + '| R · Press ` key opens | AC1 | ★ verify·e2e | UI-A-B-01 | x |')
    expect(map.map(r => [r.name, r.route, r.headline, r.target])).toEqual([['R · Press ` key opens', 'e2e', true, 'UI-A-B-01']])
  })

  test('a skipped headline is not ticked by a row shared from another criterion', () => {
    const scen = head + ['| A · Main flow | AC1 | ★ verify·e2e | UI-A-01 | x |', '| A · Other | AC2, AC1 | verify·e2e | UI-A-02 | x |'].join('\n')
    const verify = '## round 1 · t\n### Acceptance criteria\n- 🟤 Main flow — SKIPPED: flag off\n- [x] Other — PASS\n'
    const { items } = criteria({ ticket, plan, scenarios: scen, verify })
    expect(items.find(a => a.n === 1)?.state).toBe('skipped')
    expect(items.find(a => a.n === 2)?.state).toBe('pass')
  })

  test('all ticket rows skipped: an unjudged guard of ours does not reopen it, a failed one holds it back', () => {
    const scen = head + ['| A · Flagged | AC4 | ★ verify·e2e | UI-A-03 | x |', '| A · Guard | AC4 · own — risk | verify·e2e | UI-A-04 | x |'].join('\n')
    const skipped = criteria({ ticket, plan, scenarios: scen, verify: '## round 1 · t\n### Acceptance criteria\n- 🟤 Flagged — SKIPPED: flag off\n### Verdict: PASS\n' })
    expect(skipped.items.find(a => a.n === 4)?.state).toBe('skipped')
    const failed = criteria({ ticket, plan, scenarios: scen, verify: '## round 1 · t\n### Acceptance criteria\n- 🟤 Flagged — SKIPPED: flag off\n- [ ] Guard — FAILED: broke\n' })
    expect(failed.items.find(a => a.n === 4)?.state).toBe('fail')
  })

  test('a ★ on a row of ours never heads anything, «Поза AC» included', () => {
    const { extras } = criteria({ ticket, plan, scenarios: head + '| R · Guard | own — risk | ★ unit | `g.spec.ts` | x |', verify: '' })
    expect(extras[0]?.headline).toBe(false)
  })

  test('a criterion with no ticket row is named once, as uncovered', () => {
    const kinds = acLint({ ticket, plan, scenarios: head + ['| A · Main | AC1 | ★ verify·e2e | UI-A-01 | x |', '| A · Two | AC2 | ★ check | `du -sb x` | x |'].join('\n'), verify: '' }).map(f => f.kind)
    expect(kinds).toEqual(['uncovered'])
  })
})

// The fourth review: a gap never hides behind ours, a ★ heads a criterion of this round, titles cover ranges.
describe('the gap, the home and the titles', () => {
  const head = '## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n'
  const ticket = '### Acceptance criteria\n2. Two.\n\n5. Five.\n\n7. Seven.\n'
  const plan = '### Scope\n- AC2 «Два» → already true: round 1\n- AC5 «П\'ять» → this round: x\n- AC7 «Сім» → later: step 4\n'

  test('a criterion only ours stand under stays uncovered when one of ours fails, and the lint still names it', () => {
    const p = '### Scope\n- AC5 «П\'ять» → this round: x\n'
    const scen = head + '| A · Guard | AC5 · own — risk | unit | `g.spec.ts` | x |'
    const verify = '## round 1 · t\n### Acceptance criteria\n- [ ] Guard — FAILED: broke\n'
    const docs = { ticket: '### Acceptance criteria\n5. Five.\n', plan: p, scenarios: scen, verify }
    expect(criteria(docs).items[0]?.state).toBe('uncovered')
    expect(acLint(docs).map(f => f.kind)).toContain('uncovered')
  })

  test('a ★ row naming an already-true criterion first heads the one this round proves', () => {
    const scen = head + '| A · Flow | AC2, AC5 | ★ verify·e2e | UI-A-01 | x |'
    const { items } = criteria({ ticket, plan, scenarios: scen, verify: '' })
    expect(items.find(a => a.n === 5)?.scenarios[0]?.headline).toBe(true)
    expect(items.find(a => a.n === 2)?.scenarios[0]?.headline).toBe(false)
    expect(acLint({ ticket, plan, scenarios: scen, verify: '' }).map(f => f.kind)).not.toContain('no-headline')
  })

  test('a free-form route mentioning «check» is no check; a hand check of ours under a deferred criterion is not linted', () => {
    expect(specMap(head + '| A · Spot | AC5 | verify (spot-check) | mockup | x |')[0]?.route).toBe('verify')
    const scen = head + ['| A · Flow | AC5 | ★ verify·e2e | UI-A-01 | x |', '| A · Sphere | AC7 · own — sphere | verify·manual | app | x |'].join('\n')
    expect(acLint({ ticket, plan, scenarios: scen, verify: '' }).map(f => f.kind)).not.toContain('no-test')
  })

  test('the reason a ★ does not count names what is wrong: the origin, or the route', () => {
    const scen = head + ['| A · Ours | AC5 · own — guard | ★ verify·e2e | UI-A-01 | x |', '| A · Hand | AC5 | ★ verify·manual | app | x |'].join('\n')
    const texts = acLint({ ticket, plan, scenarios: scen, verify: '' }).filter(f => f.kind === 'bad-headline').map(f => f.text)
    expect(texts[0]).toMatch(/наш \(own\)/)
    expect(texts[1]).toMatch(/маршрут verify·manual/)
  })

  test('a range or a list in § Scope shares its title', () => {
    expect([...planTitles('### Scope\n- AC8–AC10 «Логи в проді» → post-release: x\n- AC3, AC4 «Два разом» → this round: y\n')]).toEqual([
      [8, 'Логи в проді'], [9, 'Логи в проді'], [10, 'Логи в проді'], [3, 'Два разом'], [4, 'Два разом'],
    ])
  })
})

// ISTL-7691: the person said «no e2e this round», the planner starred hand checks — one finding per problem.
describe('an e2e test the person put off', () => {
  const head = '## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n'
  const plan = '### Scope\n- AC1 «Редірект» → this round: x\n'
  const ticket = '### Acceptance criteria\n1. One.\n'

  test('a starred hand check is named once, with the form to write instead', () => {
    const f = acLint({ ticket, plan, scenarios: head + '| A · Redirect | AC1 | ★ verify·manual | app | x |', verify: '' })
    expect(f.map(x => x.kind)).toEqual(['bad-headline'])
    expect(f[0]?.text).toMatch(/test deferred — user/)
  })

  test('`★ verify·e2e (test deferred — user, …)` heads the criterion, flagged as put off', () => {
    const scen = head + '| A · Redirect | AC1 | ★ verify·e2e (test deferred — user, research gate) | new UI-LEAD-ACTION | x |'
    expect(acLint({ ticket, plan, scenarios: scen, verify: '' })).toEqual([])
    const s = criteria({ ticket, plan, scenarios: scen, verify: '' }).items[0]?.scenarios[0]
    expect([s?.headline, s?.isTestDeferred, s?.route]).toEqual([true, true, 'e2e'])
  })
})

// The audit with our own mistakes in mind: who defers a test, a unit-only criterion, a tag inside a word.
describe('the forms a gate answer leaves behind', () => {
  const head = '## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n'
  const ticket = '### Acceptance criteria\n1. One.\n\n2. Two.\n'
  const plan = '### Scope\n- AC1 «Один» → this round: x\n- AC2 «Два» (gloss) → post-release: logs\n'

  test('only the person defers a test; any other «deferred» is named, not trusted', () => {
    const scen = head + ['| A · Ours | AC1 | ★ verify·e2e (test deferred — later) | UI-A-01 | x |'].join('\n')
    const map = specMap(scen)
    expect(map[0]?.isTestDeferred).toBe(false)
    expect(acLint({ ticket, plan, scenarios: scen, verify: '' }).map(f => f.kind)).toContain('bad-deferral')
  })

  test('`★ unit (no e2e: …)` heads a criterion no browser can reach; a bare `★ unit` does not', () => {
    const ok = head + '| A · Listener | AC1 | ★ unit (no e2e: the event needs a second account) | `x.spec.ts` | x |'
    expect(acLint({ ticket, plan, scenarios: ok, verify: '' })).toEqual([])
    const bare = acLint({ ticket, plan, scenarios: head + '| A · Listener | AC1 | ★ unit | `x.spec.ts` | x |', verify: '' })
    expect(bare.map(f => f.kind)).toEqual(['bad-headline'])
    expect(bare[0]?.text).toMatch(/no e2e/)
  })

  test('a decision of the person proven by hand is no lint finding; one of ours is', () => {
    const scen = head + ['| A · Main | AC1 | ★ verify·e2e | UI-A-01 | x |', '| A · Admin | AC1 · user — plan gate | verify·manual | app | x |', '| A · Guard | AC1 · own — risk | verify·manual | app | x |'].join('\n')
    expect(acLint({ ticket, plan, scenarios: scen, verify: '' }).map(f => f.text)).toEqual([expect.stringMatching(/Guard/)])
  })

  test('a word containing «user» is no tag; a title and a gloss before the arrow keep the fate', () => {
    expect(acCell('AC1 user-facing — copy').origin).toBe('ticket')
    expect(planFates(plan).get(2)?.fate).toBe('post-release')
    expect(planTitles('### Scope\n- AC3 (gloss) «Три» → this round: x\n').get(3)).toBe('Три')
  })
})

describe('a ★ belongs to a criterion this round proves', () => {
  test('a ★ under an already-true criterion is named and drawn as a plain row', () => {
    const head = '## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n'
    const docs = { ticket: '### Acceptance criteria\n2. Two.\n', plan: '### Scope\n- AC2 «Два» → already true: round 1\n', scenarios: head + '| X · Flow | AC2 | ★ verify·e2e | UI-X-01 | x |', verify: '' }
    expect(criteria(docs).items[0]?.scenarios[0]?.headline).toBe(false)
    expect(acLint(docs).map(f => f.text)).toEqual([expect.stringMatching(/цей раунд не доводить/)])
  })
})
