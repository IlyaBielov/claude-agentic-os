import { describe, expect, mock, test } from 'claude-code/testing'

import { historySummary, openReturns, parseHistory, returnDot, returnNote, roundLine } from '../hooks/history'

// What `history.sh show <KEY> --json` prints (scripts/history.py show_json).
const ledger = (returns: { id: string; status: string; text: string }[]) =>
  JSON.stringify({
    key: 'ISTL-5',
    capabilities: ['automatch-setup-wizard'],
    rounds: [
      { name: 'r1', origin: '2026-10-08T13:47:51+03:00', pr: '906', merged: '2026-10-09T10:00:00+03:00', capabilities: ['automatch-setup-wizard'], implementRounds: 3, verifyRuns: 3, verifyFails: 1, reviewRounds: 2, gateNotes: 14 },
    ],
    returns: returns.map(r => ({ date: '2026-10-12', source: 'dm', by: 'Danylo', link: '', ...r })),
    retros: [{ name: 'retro-1', verdict: 'ours', escapes: [{ step: 'plan', text: 'сценарію для порожнього geo не було' }] }],
    lessons: [{ id: 'L-001', step: 'plan', scope: 'automatch-*', lesson: 'Редагування активної програми: сценарій на очищення кожного поля' }],
  })

describe('the ledger', () => {
  test('history.sh JSON → the pane shape; foreign output and an empty ticket are nothing', async () => {
    const h = parseHistory(ledger([{ id: 'R1', status: 'open', text: 'county зникає' }]))
    expect(h?.rounds.map(r => [r.name, r.pr, r.verifyFails])).toEqual([['r1', '906', 1]])
    expect(h?.returns.map(r => [r.id, r.status, r.by])).toEqual([['R1', 'open', 'Danylo']])
    expect(h?.retros[0]?.escapes).toEqual([{ step: 'plan', text: 'сценарію для порожнього geo не було' }])
    expect(h?.lessons.map(l => l.id)).toEqual(['L-001'])
    expect(parseHistory('history: none')).toBe(null)
    expect(parseHistory(JSON.stringify({ key: 'ISTL-9', capabilities: [], rounds: [], returns: [], retros: [], lessons: [] }))).toBe(null)
    // a field of the wrong type is read as empty, never thrown on
    expect(parseHistory(JSON.stringify({ key: 'ISTL-9', returns: [{ id: 1, status: null }] }))?.returns).toEqual([
      { id: '', date: '', source: '', by: '', status: '', text: '' },
    ])
  })

  test('the folded line counts what there is, open returns in brackets', async () => {
    const h = parseHistory(ledger([{ id: 'R1', status: 'open', text: 'a' }, { id: 'R2', status: 'retro-1', text: 'b' }]))!
    expect(historySummary(h)).toBe('1 раунд · повернень 2 (відкритих 1) · ретро 1 · уроків 1')
    expect(roundLine(h.rounds[0]!)).toBe('r1 · 2026-10-08 · PR #906 · злито 2026-10-09 · implement×3 · verify ✗1/3 · review×2')
    expect(['open', 'retro-2', 'not-ours', 'dup'].map(returnDot)).toEqual(['🟠', '🟢', '🟤', '🟤'])
    expect(openReturns(h).map(r => r.id)).toEqual(['R1'])
    expect(openReturns(null)).toEqual([])
  })

  test('a return is told only when the open count grows past what was seen; the first look is silent', async () => {
    const one = parseHistory(ledger([{ id: 'R1', status: 'open', text: 'county зникає' }]))
    const two = parseHistory(ledger([{ id: 'R1', status: 'open', text: 'county зникає' }, { id: 'R2', status: 'open', text: 'фільтр не скидається' }]))
    expect(returnNote(undefined, one, 'ISTL-5')).toBe(null)
    expect(returnNote(1, one, 'ISTL-5')).toBe(null)
    expect(returnNote(0, one, 'ISTL-5')).toEqual({ title: 'Тікет повернули', lines: ['Danylo · особисто — county зникає', 'Розібрати: /dev-retro ISTL-5'] })
    expect(returnNote(1, two, 'ISTL-5')?.lines[0]).toBe('Danylo · особисто — фільтр не скидається')
    expect(returnNote(0, two, 'ISTL-5')?.title).toBe('Тікет повернули 2 рази')
  })
})

test('«Історія» folds to one line, opens on h, and a new return is a notification', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-5'
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-5/ticket.md': '# ISTL-5 — Fix the thing\n',
    '/w/.claude/work/ISTL-5/state.md': 'research done: a\n',
  }
  let returns = [{ id: 'R1', status: 'retro-1', text: 'county зникає' }]
  let mtime = 1
  let historyCalls = 0
  const toasts: string[] = []
  on('env.get', async () => ({ value: '/home/me' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('fs.list', async (_$, e) => {
    if (e.path !== '/w/.claude/history/ISTL-5') throw new Error('ENOENT')
    return { value: [{ name: 'returns.md', kind: 'file', size: 1, mtimeMs: mtime, isLink: false }] } as never
  })
  on('fs.stat', async () => {
    throw new Error('ENOENT')
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('ui.toast', async (_$, e) => {
    toasts.push(e.text)
    return { value: undefined } as never
  })
  on('process.run', async (_$, e) => {
    if (e.argv[0] === 'bash' && e.argv[1] === '/w/.claude/scripts/history.sh') {
      historyCalls++
      expect(e.argv.slice(2)).toEqual(['show', 'ISTL-5', '--json'])
      return { value: { exitCode: 0, stdout: ledger(returns), stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
    }
    const args = e.argv.slice(3).join(' ')
    const out = args === 'rev-parse --show-toplevel' ? `${repo}\n` : args === 'rev-parse --abbrev-ref HEAD' ? 'feature/ISTL-5\n' : ''
    return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /1 раунд · повернень 1 · ретро 1 · уроків 1/ })).toBeTruthy()
  // folded: the body is not drawn
  expect(await ui.find({ type: 'Text', text: /county зникає/ })).toBeFalsy()
  await ui.press({ key: 'history-fold' })
  expect(await ui.find({ type: 'Text', text: /county зникає/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /PR #906/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /Редагування активної програми/ })).toBeTruthy()
  // the first look tells nothing
  expect(toasts.filter(t => /повернули/.test(t))).toEqual([])

  // An unchanged ledger is not asked again.
  const calls = historyCalls
  await ui.press({ key: 'refresh' })
  await time.advance(400)
  expect(historyCalls).toBe(calls)

  // QA writes back: returns.md moves, a new open return lands → one notification, the hint to /dev-retro.
  returns = [...returns, { id: 'R2', status: 'open', text: 'фільтр не скидається' }]
  mtime = 2
  await ui.press({ key: 'refresh' })
  await time.advance(400)
  expect(historyCalls).toBe(calls + 1)
  expect(toasts.filter(t => /Тікет повернули/.test(t)).length).toBe(1)
  expect(toasts.find(t => /Тікет повернули/.test(t))).toMatch(/фільтр не скидається/)
  expect(await ui.find({ type: 'Text', text: /\/dev-retro ISTL-5/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /відкритих 1/ })).toBeTruthy()

  // the same count again tells nothing more
  await ui.press({ key: 'refresh' })
  await time.advance(400)
  expect(toasts.filter(t => /Тікет повернули/.test(t)).length).toBe(1)
})
