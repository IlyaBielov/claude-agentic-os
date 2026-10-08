import { describe, expect, mock, test } from 'claude-code/testing'

import { criteria, matchRow, planCriteria, specMap, ticketCriteria, verifyRows } from '../hooks/criteria'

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

  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Button', key: 'ac-fold' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '0/3' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '✗' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /↳ Image capture sees successful asset responses: zero/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /no scenario in scenarios.md covers it/ })).toBeTruthy()
  // open criterion 2: its scenarios with their routes and verify's words
  await ui.press({ key: 'acb:2' })
  expect(await ui.find({ type: 'Text', text: /Smoke pages request no missing image asset/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /zero \/assets\/img\/ responses on \/pro-plan/ })).toBeTruthy()
  // c folds the list to its header
  await ui.press({ key: 'ac-fold' })
  expect(await ui.find({ type: 'Button', key: 'acb:1' })).toBeFalsy()
})
