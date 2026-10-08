import { describe, expect, mock, test } from 'claude-code/testing'

import { aboutOf, batches, isStaleKey, needsTranslation, parseReply, requestOf, scenarioContext, storeKey, ticketItems } from '../hooks/translate'
import type { TicketInfo } from '../types'

describe('translating the criteria', () => {
  test('English prose is translated; Ukrainian, codes and blanks are not', () => {
    expect(needsTranslation('Editing a draft program saves as today.')).toBe(true)
    expect(needsTranslation('Редагування чернетки')).toBe(false)
    expect(needsTranslation('AC1')).toBe(false)
    expect(needsTranslation('')).toBe(false)
  })

  test('every drawn text once, with its kind: title, criteria, notes, fates, scenarios, readings, extras', () => {
    const ticket = {
      title: 'Drafts save as today',
      acs: [{ n: 1, text: 'Folder shrinks.', state: 'open', note: '', fate: 'later', fateNote: 'step 4 owns it', scenarios: [
        { name: 'Folder size after cleanup', route: 'manual', state: 'open', note: 'not yet', reading: 'our number' },
        { name: 'Folder size after cleanup', route: 'manual', state: 'open', note: '', reading: null },
      ] }],
      acExtras: [{ name: 'Keep-list holds', route: 'manual', state: 'pass', note: '', reading: null, origin: 'own', why: 'risk: logo.png' }],
    } as unknown as TicketInfo
    expect(ticketItems(ticket).map(i => [i.kind, i.text])).toEqual([
      ['title', 'Drafts save as today'], ['criterion', 'Folder shrinks.'], ['note', 'step 4 owns it'], ['scenario', 'Folder size after cleanup'],
      ['note', 'not yet'], ['reason', 'our number'], ['scenario', 'Keep-list holds'], ['reason', 'risk: logo.png'],
    ])
    expect(ticketItems(null)).toEqual([])
  })

  test('the model learns what a text means: the ticket, and a scenario with its requirement and steps', () => {
    const md = [
      '## ADDED Requirements',
      '### Requirement: Persistent on-screen positioning',
      'On desktop the popup SHALL stay on screen while the landing scrolls.',
      '#### Scenario: The invisible rail never blocks the page',
      '- Given the card pinned · When the user clicks the rail column · Then the click reaches the page',
      '',
      '## Spec map',
    ].join('\n')
    const ctx = scenarioContext(md)
    expect(ctx.get('the invisible rail never blocks the page')).toBe(
      'Requirement: Persistent on-screen positioning. On desktop the popup SHALL stay on screen while the landing scrolls. · Given the card pinned · When the user clicks the rail column · Then the click reaches the page',
    )
    expect(aboutOf('## Description\n\n_(empty)_\n\n## Custom fields\n')).toBe('')
    expect(aboutOf('## Description\nThe popup must follow\nthe scroll.\n## Custom fields\n')).toBe('The popup must follow the scroll.')
    const body = JSON.parse(requestOf('Feedback block', '', [{ kind: 'scenario', text: 'The invisible rail never blocks the page' }, { kind: 'reason', text: 'plan gate' }], ctx))
    expect(body.ticket).toBe('Feedback block')
    expect(body.about).toBe(undefined)
    expect(body.items[0].context).toMatch(/^Requirement: Persistent/)
    expect(body.items[1]).toEqual({ kind: 'reason', text: 'plan gate' })
  })

  test('answers of an older prompt are stale; this one\'s are kept', () => {
    expect(isStaleKey('uk:abc')).toBe(true)
    expect(isStaleKey(storeKey('a'))).toBe(false)
    expect(isStaleKey('durations')).toBe(false)
  })

  test('a reply counts only as one string per input, in a JSON array, prose around it allowed', () => {
    expect(parseReply('Here:\n["Один", "Два"]', 2)).toEqual(['Один', 'Два'])
    expect(parseReply('["Один"]', 2)).toBe(null)
    expect(parseReply('["Один", ""]', 2)).toBe(null)
    expect(parseReply('not json', 1)).toBe(null)
  })

  test('requests stay small: by count and by characters', () => {
    const t = (text: string) => ({ text })
    expect(batches([t('a'), t('b'), t('c')], 2).map(b => b.length)).toEqual([2, 1])
    expect(batches([t('x'.repeat(10)), t('y'.repeat(10))], 25, 15).map(b => b.length)).toEqual([1, 1])
    expect(storeKey('a')).toBe(storeKey('a'))
    expect(storeKey('a')).not.toBe(storeKey('b'))
  })
})

test('the pane shows the criteria in Ukrainian once translated, the original on e, English while the model fails', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-9'
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-9/ticket.md': '# ISTL-9 — Drafts\n### Acceptance criteria\n1. Editing a draft program saves as today.\n',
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
  const store = new Map<string, unknown>()
  on('store.get', async (_$, e) => ({ value: store.get((e as { key: string }).key) }) as never)
  on('store.set', async (_$, e) => {
    store.set((e as { key: string }).key, (e as { value: unknown }).value)
    return { value: undefined } as never
  })
  on('store.keys', async () => ({ value: [...store.keys()] }) as never)
  let asked: string[] = []
  let isDown = true
  on('model.complete', async (_$, e) => {
    asked = (JSON.parse((e as { prompt: string }).prompt) as { items: { text: string }[] }).items.map(i => i.text)
    return (isDown
      ? { value: { isAnswered: false, reason: 'api-error', status: 529, error: 'overloaded' } }
      : { value: { isAnswered: true, text: '["Чернетки", "Редагування чернетки зберігає, як і раніше."]', usage: { input_tokens: 1, output_tokens: 1 } } }) as never
  })

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  // the model is down: the English text stays, and no retry hammers it
  expect(asked).toEqual(['Drafts', 'Editing a draft program saves as today.'])
  expect(await ui.find({ type: 'Button', label: /^Editing a draft program/ } as never)).toBeTruthy()

  asked = []
  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  expect(asked).toEqual([])

  isDown = false
  await time.advance(11 * 60_000)
  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  expect(asked).toEqual(['Drafts', 'Editing a draft program saves as today.'])
  expect(await ui.find({ type: 'Button', label: /^Редагування чернетки/ } as never)).toBeTruthy()
  expect(store.size).toBe(2)
  expect(await ui.find({ type: 'Text', text: 'Чернетки' })).toBeTruthy()

  await ui.press({ key: 'ac-lang' })
  expect(await ui.find({ type: 'Button', label: /^Editing a draft program/ } as never)).toBeTruthy()
})
