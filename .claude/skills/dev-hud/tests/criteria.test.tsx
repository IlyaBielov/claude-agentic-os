import { describe, expect, mock, test } from 'claude-code/testing'

import { acCell, criteria, fateOf, lastVerdict, matchRow, planCriteria, planFates, specMap, ticketCriteria, verifyRows } from '../hooks/criteria'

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
    expect(criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify: reopened('- ⏳ Folder size after cleanup (re-drive)') }).items[0]?.scenarios.map(s => s.state)).toEqual(['open', 'pass'])
    expect(criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify: reopened('- [x] Folder size after cleanup — PASS (e2e)') }).items[0]?.scenarios.map(s => s.state)).toEqual(['pass', 'pass'])
    const verify = (word: string) => `## round 1 · x\n### Acceptance criteria\n- [x] Assets · Folder size after cleanup — PASS\n### Verdict (round 1): ${word}`
    expect(criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify: verify('PASS') }).items[0]?.scenarios.map(s => s.state)).toEqual(['pass', 'pass'])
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

  test('a PASS round settles the rows verify did not name one by one', () => {
    const verify = VERIFY.replace('— FAILED: zero', '— PASS: some').replace('### Verdict: FAIL (1 failed)', '### Verdict: PASS')
    const { items } = criteria({ ticket: TICKET, plan: '', scenarios: SCENARIOS, verify })
    expect(items.map(a => a.state)).toEqual(['pass', 'pass', 'uncovered'])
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
  expect(await ui.find({ type: 'Text', text: /↳ Image capture sees successful asset responses: zero/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /жоден сценарій його не покриває/ })).toBeTruthy()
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
    expect(acCell('AC1')).toEqual({ acs: [1], origin: 'ticket', readings: [], why: '' })
    expect(acCell('AC1, AC3* — 6 pages, our pick')).toEqual({ acs: [1, 3], origin: 'ticket', readings: [3], why: '6 pages, our pick' })
    expect(acCell('own — risk: logo.png is the push icon')).toEqual({ acs: [], origin: 'own', readings: [], why: 'risk: logo.png is the push icon' })
    expect(acCell('user — plan gate: ≤ 150 KB')).toEqual({ acs: [], origin: 'user', readings: [], why: 'plan gate: ≤ 150 KB' })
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
