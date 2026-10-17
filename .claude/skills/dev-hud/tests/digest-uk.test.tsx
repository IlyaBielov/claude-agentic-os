import { describe, expect, mock, test } from 'claude-code/testing'
import { digestUk } from '../hooks/ticket'

const DIGEST = `## section: digest
_updated: 2026-10-17T10:00:00+00:00_

parse: FULL (first parse)
title: Фільтр «Year built» у Lead Feed
body: Додати фільтр.
   - Статус: В роботі.
   - Критерії приймання: 1) Фільтр «Year built» стоїть під «Years of ownership» · 2) Стопи слайдера: <1900, 1900 · 2010+ · 3) Поля поводяться як «Years of ownership».
context: none

## section: analysis
title: not this one
`

describe('digestUk', () => {
  test('the title and each numbered criterion, a « · » inside an item kept', () => {
    const uk = digestUk(DIGEST)
    expect(uk.title).toBe('Фільтр «Year built» у Lead Feed')
    expect([...uk.acs.keys()]).toEqual([1, 2, 3])
    expect(uk.acs.get(2)).toBe('Стопи слайдера: <1900, 1900 · 2010+')
    expect(uk.ordered).toEqual([])
  })

  test('a digest before the numbers gives its items in order; an English title is no Ukrainian one', () => {
    const uk = digestUk('## section: digest\ntitle: Add Year built filter\nbody: x\n   - Критерії приймання: Фільтр стоїть під «Years of ownership» · Стопи слайдера.\n')
    expect(uk.title).toBe('')
    expect(uk.acs.size).toBe(0)
    expect(uk.ordered).toEqual(['Фільтр стоїть під «Years of ownership»', 'Стопи слайдера.'])
  })

  test('older numberings: after a full stop, in brackets; a stray number is no list', () => {
    const row = (r: string) => digestUk(`## section: digest\nbody: x\n   - Критерії приймання: ${r}\n`)
    expect([...row('1) Перший критерій. 2) Другий критерій.').acs.values()]).toEqual(['Перший критерій.', 'Другий критерій.'])
    expect([...row('(1) Перший · (2) Другий').acs.keys()]).toEqual([1, 2])
    expect(row('11 пунктів. 3) Лише третій.').acs.size).toBe(0)
  })

  test('no research.md, no digest: nothing', () => {
    expect(digestUk('')).toEqual({ title: '', acs: new Map(), ordered: [] })
  })
})

test('the pane shows the digest Ukrainian, the ticket under «У Jira», and asks no model', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-9'
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-9/ticket.md': '# ISTL-9 — Add Year built filter\n### Acceptance criteria\n1. Year built sits under Years of ownership.\n2. Slider stops.\n3. Inputs behave the same.\n',
    '/w/.claude/work/ISTL-9/research.md': DIGEST,
    '/w/.claude/work/ISTL-9/state.md': 'plan done: a\n',
  }
  on('env.get', async () => ({ value: '/run' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('process.run', async (_$, e) => {
    const args = e.argv.slice(3).join(' ')
    const out = args === 'rev-parse --show-toplevel' ? `${repo}\n` : args === 'rev-parse --abbrev-ref HEAD' ? 'feature/ISTL-9\n' : ''
    return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)
  let asked = 0
  on('model.complete', async () => {
    asked++
    return { value: { isAnswered: false, reason: 'api-error', status: 529, error: 'overloaded' } } as never
  })

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: 'Фільтр «Year built» у Lead Feed' })).toBeTruthy()
  expect(await ui.find({ type: 'Button', text: /^Фільтр «Year built» стоїть/ } as never)).toBeTruthy()
  expect(await ui.find({ type: 'Button', text: /^Year built sits/ } as never)).toBeFalsy()

  await ui.press({ key: 'acb:1' })
  expect(await ui.find({ type: 'Text', text: /Year built sits under Years of ownership/ } as never)).toBeTruthy()
  expect(asked).toBe(0)
})
