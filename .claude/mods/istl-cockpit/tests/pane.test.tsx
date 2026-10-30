import { expect, test } from 'claude-code/testing'
import type { EngineInterface, On } from 'claude-code'

import { BOARD } from './board.fixture'

const PANE = {
  plugin: 'istl-cockpit',
  component: 'Pane',
  requestId: 'istl-cockpit',
  props: {
    title: 'Тікети',
    isFocused: false,
    bodyColumns: 63,
    placement: 'dock',
    scroll: { offset: 0, bodyRows: 40 },
    view: {},
  },
} as const

// what board.sh answers; a test that needs another board swaps it and puts it back
let boardJson = BOARD

const NOW = () => Math.round(Date.now() / 1000)

// The engine beneath the mod: a workspace with board.sh, a claims dir holding `claims`, a prompt box.
// What the small model answers for ISTL-7709's criteria (only AC1 and AC2 retold).
const RETOLD = JSON.stringify([
  { n: 1, what: 'Брейкпоінти описані в одному місці, і перший компонент уже бере їх звідти.', check: 'Збірка дає той самий CSS, що й до зміни.', tests: ['CSS пілота не змінився'] },
  { n: 2, what: 'Стор знає, чи це мобільна ширина, і перемикається рівно на межі 767/768.', check: 'Юніт-тести на межах.', tests: ['isMobile на межі 767/768'] },
])

const TEAM = { people: [{ name: 'Dmytro Ovcharenko', github: 'Dmitrovich2022' }] }
// gh pr view <n> --json reviewRequests,latestReviews, per PR number
const PR_REVIEWS: Record<string, unknown> = {
  '941': { reviewRequests: [{ login: 'Dmitrovich2022' }], latestReviews: [{ author: { login: 'Dmitrovich2022' }, state: 'COMMENTED' }] },
}

const engine = (
  on: On,
  claims: Record<string, { key: string; at: number }> = {},
  messages: unknown[] = [],
  model: { isAnswered: true; text: string } | { isAnswered: false; reason: string } | 'hang' = { isAnswered: true, text: RETOLD },
  boardFails: () => boolean = () => false,
  fate: string[] = [],
) => {
  const filled: string[] = []
  const stored: Record<string, unknown> = {}
  const asked: string[] = []
  const fated: string[] = []
  on('store.get', (_, e) => ({ value: stored[e.key] }))
  on('store.set', (_, e) => { stored[e.key] = e.value; return { value: undefined } })
  on('model.complete', (_, e) => {
    // a deferred criterion's reason has a prompt of its own, answered by `fate`
    if (String(e.system).includes('перенесено')) {
      fated.push(String(e.prompt))
      return { value: { isAnswered: true, text: JSON.stringify(fate), usage: { input_tokens: 1, output_tokens: 1, cache_creation_input_tokens: 0, cache_read_input_tokens: 0 } } }
    }
    asked.push(String(e.prompt))
    if (model === 'hang') return new Promise<never>(() => undefined)
    return { value: model.isAnswered ? { ...model, usage: { input_tokens: 1, output_tokens: 1, cache_creation_input_tokens: 0, cache_read_input_tokens: 0 } } : model }
  })
  const copied: string[] = []
  on('command.register', () => ({ value: { command: 'dev-cockpit' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('fs.stat', () => ({ value: { isFile: true } }))
  on('env.get', () => ({ value: '/run/user/1000' }))
  on('session.id', () => ({ value: 'this-session' }))
  on('session.messages', () => ({ value: messages }))
  on('fs.write', () => ({ value: undefined }))
  on('fs.list', () => ({ value: Object.keys(claims).map(s => ({ name: `${s}.json`, kind: 'file' })) }))
  on('fs.read', (_, e) => {
    if (String(e.path).endsWith('team/team.json')) return { value: JSON.stringify(TEAM) }
    const session = String(e.path).split('/').pop()!.replace('.json', '')
    return { value: JSON.stringify({ ...claims[session], session }) }
  })
  on('process.run', (_, e) => e.argv[0] === 'gh' ? { value: { exitCode: 0, stdout: JSON.stringify(PR_REVIEWS[e.argv[3]] ?? {}), stderr: '' } } : ({ value: boardFails() ? { exitCode: 1, stdout: '', stderr: 'boom' } : { exitCode: 0, stdout: boardJson, stderr: '' } }))
  on('prompt.fill', (_, e) => { filled.push(e.text); return { isFilled: true } })
  on('ui.copy', (_, e) => { copied.push(e.text); return { isCopied: true } })
  on('clock.every', () => ({ value: { cancel: () => undefined } }))
  on('clock.after', () => ({ value: { cancel: () => undefined } }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('prompt.submit', (_, e) => ({ text: e.text }))
  return { filled, copied, stored, asked, fated }
}

const submit = ($: EngineInterface, name: string, args: string) =>
  ($ as any).prompt.submit({ text: `/${name} ${args}`, command: { name, args } })

test('a free session shows the inbox; its first /dev- command claims the session', async ($, on) => {
  const { filled, copied } = engine(on)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })

  let ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Ця сесія ще не взяла тікет/ })).toBeDefined()
  expect(await ui.find({ key: 'run-ISTL-7708' })).toBeUndefined()
  // a waiting card says in words whom it waits for and what follows
  // whom GitHub itself asks (login → name from team.json): re-requested after his review → «ще раз»
  await new Promise(resolve => setTimeout(resolve, 20))
  await ui.unmount()
  ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /⏳ чекає, поки Dmytro ще раз перегляне PR #941/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /після апруву — \/dev-merge/ })).toBeDefined()
  await ui.press({ key: 'run-ISTL-7711' })
  expect(filled).toEqual(['/dev-push ISTL-7711 --push'])
  await ui.unmount()

  const sent = await submit($, 'dev-push', 'ISTL-7711 --push')
  expect('drop' in sent).toBe(false)

  ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /сесія веде ISTL-7711/ })).toBeDefined()
  expect(await ui.find({ key: 'run-ISTL-7711' })).toBeDefined()
  await ui.unmount()

  // another ticket is now refused here, and the cockpit's switch is the deliberate way across
  const other = await submit($, 'dev-merge', 'ISTL-7708')
  expect((other as { drop?: string }).drop).toMatch(/Ця сесія веде ISTL-7711/)
  const switched = await $.command.run({ command: 'dev-cockpit', args: 'switch ISTL-7708' } as any)
  expect(switched.text).toMatch(/веде ISTL-7708/)
  expect('drop' in (await submit($, 'dev-merge', 'ISTL-7708'))).toBe(false)
  expect(copied).toEqual([])
})

test("a ticket another live session holds is refused, and its card offers nothing", async ($, on) => {
  engine(on, { 'peer-session': { key: 'ISTL-7711', at: NOW() - 5 }, 'gone-session': { key: 'ISTL-7710', at: NOW() - 600 } })
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })

  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ key: 'run-ISTL-7711' })).toBeUndefined()
  expect(await ui.find({ type: 'Text', text: /веде інша сесія/ })).toBeDefined()
  await ui.unmount()

  const sent = await submit($, 'dev-push', 'ISTL-7711')
  expect((sent as { drop?: string }).drop).toMatch(/уже веде інша сесія/)
  // a stale claim (10 min old) is a session that is gone: its ticket is free
  expect('drop' in (await submit($, 'dev-close', 'ISTL-7710'))).toBe(false)
})

test('the model cannot launch another ticket through the Skill tool', async ($, on) => {
  engine(on)
  on('tool.call', () => ({ result: {} }))
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  await submit($, 'dev-review', 'ISTL-7711')

  const call = await $.tool.call({ tool: 'Skill', skill: 'dev-merge', args: 'ISTL-7708' } as any)
  expect((call as { deny?: string }).deny).toMatch(/Ця сесія веде ISTL-7711/)
})

test('an owned session narrows to its ticket; the others get no button', async ($, on) => {
  const { filled, copied } = engine(on)
  await $.session.start({ cwd: '/ws', surface: 'desktop', isInteractive: true })
  await submit($, 'dev-push', 'ISTL-7711')
  const ui = await $.ui.mount({ ...PANE, surface: 'desktop' })
  expect(await ui.find({ type: 'Text', text: /ЦЯ СЕСІЯ/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /ІНШІ ТІКЕТИ/ })).toBeDefined()
  await ui.unmount()
  expect(filled).toEqual([])
  expect(copied).toEqual([])
})

test('the AC reader shows a ticket\'s criteria in full, later ones in view too', async ($, on) => {
  engine(on)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })

  const cockpit = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await cockpit.find({ key: 'ac-ISTL-7709' })).toBeDefined()
  await cockpit.press({ key: 'ac-ISTL-7709' })
  await cockpit.unmount()

  const READER = { ...PANE, requestId: 'istl-ac', props: { ...PANE.props, title: 'AC ISTL-7709' } }
  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ ...READER, surface })
    expect(await ui.find({ type: 'Text', text: /AC 1\/3/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /breakpoints\.ts \+ токени SCSS/ })).toBeDefined()
    // criteria moved out of this round stay in view, never folded
    expect(await ui.find({ type: 'Text', text: /DevTools device toolbar/ })).toBeDefined()
    // every criterion folds its tests to one line; a click on it opens that criterion's alone
    expect(await ui.find({ type: 'Text', text: /isMobile\(\) у сторі перемикається/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /Пілот на 767 і 768 px рендериться як раніше/ })).toBeUndefined()
    await ui.press({ key: 'tests1' })
    expect(await ui.find({ type: 'Text', text: /Пілот на 767 і 768 px рендериться як раніше/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /Сигнали меж рахуються від стартової ширини/ })).toBeUndefined()
    await ui.press({ key: 'tests1' })
    expect(await ui.find({ type: 'Text', text: /Сигнали меж рахуються від стартової ширини/ })).toBeUndefined()
    await ui.unmount()
  }
})

test('a resumed session takes back the ticket it last ran a /dev- command for', async ($, on) => {
  engine(on, {}, [
    { role: 'user', text: '<command-name>/dev-review</command-name>\n<command-args>ISTL-7708</command-args>', toolUses: [] },
    { role: 'assistant', text: 'ok', toolUses: [{ tool_use_id: 'x', tool: 'Skill', input: { skill: 'dev-push', args: 'ISTL-7711 --push' } }] },
    { role: 'user', text: 'see /dev-merge ISTL-7709 in prose — not a command', toolUses: [] },
  ])
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /сесія веде ISTL-7711/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /AC10 / })).toBeDefined()
  await ui.unmount()
})

const settle = () => new Promise(resolve => setTimeout(resolve, 20))
const READER_OF = (key: string) => ({ ...PANE, requestId: 'istl-ac', props: { ...PANE.props, title: `AC ${key}` } })

test('the reader shows the ticket text first, then retells the criteria in plain words', async ($, on) => {
  const { stored, asked } = engine(on)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const cockpit = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await cockpit.press({ key: 'ac-ISTL-7709' })
  await cockpit.unmount()
  await settle()

  const ui = await $.ui.mount({ ...READER_OF('ISTL-7709'), surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Брейкпоінти описані в одному місці/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /Як перевіряємо: Юніт-тести на межах/ })).toBeDefined()
  // the ticket's own words stand above the retelling, no key needed
  expect(await ui.find({ type: 'Text', text: /З тікета: .*exports BREAKPOINTS/ })).toBeDefined()
  // an AC the model did not retell keeps the ticket's own words
  expect(await ui.find({ type: 'Text', text: /npm run lint, npm test/ })).toBeDefined()
  await ui.unmount()

  expect(asked).toHaveLength(1)
  expect(Object.keys(stored)).toEqual(['plain:ISTL-7709'])
  const again = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await again.press({ key: 'ac-ISTL-7709' })
  await again.unmount()
  await settle()
  expect(asked).toHaveLength(1)
})

test('the reader retells why a criterion left the round, and hides the raw plan note', async ($, on) => {
  const told = Array.from({ length: 8 }, (_, i) => `Причину ${i + 1} пояснено простими словами.`)
  const { stored, fated } = engine(on, {}, [], { isAnswered: true, text: RETOLD }, () => false, told)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const cockpit = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await cockpit.press({ key: 'ac-ISTL-7709' })
  await cockpit.unmount()
  await settle()

  expect(fated).toHaveLength(1)
  expect(JSON.parse(fated[0])).toContain('крок 2 (`ticket.md:74-82`)')
  expect(Object.keys(stored).filter(k => k.startsWith('note:'))).toHaveLength(8)
  const ui = await $.ui.mount({ ...READER_OF('ISTL-7709'), surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Чому перенесено: Причину 1 пояснено простими словами/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /ticket\.md:74-82/ })).toBeUndefined()
  await ui.unmount()
})

test('a reply with a stray quote and a cut-off tail still retells the criteria that parse', async ($, on) => {
  const broken = `[{"n":1,"what":"Брейкпоінти описані в одному місці.","check":"Збірка дає той самий CSS.","tests":[]},` +
    `{"n":2,"what":"Див. "A/B test data".","check":"x","tests":[]},` +
    `{"n":3,"what":"Обірвано на півсло`
  engine(on, {}, [], { isAnswered: true, text: broken })
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const cockpit = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await cockpit.press({ key: 'ac-ISTL-7709' })
  await cockpit.unmount()
  await settle()
  const ui = await $.ui.mount({ ...READER_OF('ISTL-7709'), surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Брейкпоінти описані в одному місці/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /Не вдалося пояснити простими словами/ })).toBeUndefined()
  await ui.unmount()
})

test('a failed retelling says so and shows the ticket text', async ($, on) => {
  engine(on, {}, [], { isAnswered: false, reason: 'api-error' })
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const cockpit = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await cockpit.press({ key: 'ac-ISTL-7709' })
  await cockpit.unmount()
  await settle()
  const ui = await $.ui.mount({ ...READER_OF('ISTL-7709'), surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Не вдалося пояснити простими словами/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /exports BREAKPOINTS with the values above/ })).toBeDefined()
  await ui.unmount()
})

// ── the review's cases (2026-10-20)

test('a key typed in lower case is still the ticket, and free text after it never is', async ($, on) => {
  engine(on)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  await submit($, 'dev-review', 'ISTL-7711')
  expect((await submit($, 'dev-research', 'istl-7708')) as { drop?: string }).toHaveProperty('drop')
  expect((await submit($, 'dev-research', 'https://ispeedtolead.atlassian.net/browse/ISTL-7708')) as { drop?: string }).toHaveProperty('drop')
  // a key further in is free text: /dev-retro --scan mentions AC-3 and ISTL-7708, claims and refuses nothing
  expect('drop' in (await submit($, 'dev-retro', '--scan like ISTL-7708 and AC-3'))).toBe(false)
  // teardown and a Figma pull never claim
  expect('drop' in (await submit($, 'dev-figma', 'https://figma.com/design/x/UI-2024?node-id=1-2'))).toBe(false)
})

test('a call a hook beneath denies claims nothing', async ($, on) => {
  engine(on)
  on('tool.call', () => ({ deny: 'phase-launch-guard: no pick' }))
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const call = await $.tool.call({ tool: 'Skill', skill: 'dev-plan', args: 'ISTL-7708' } as any)
  expect((call as { deny?: string }).deny).toMatch(/phase-launch-guard/)
  // the session is still free: the person's own ticket goes through
  expect('drop' in (await submit($, 'dev-review', 'ISTL-7709'))).toBe(false)
})

test('an edit into a ticket another session holds does not take it', async ($, on) => {
  engine(on, { peer: { key: 'ISTL-7709', at: NOW() - 3 } })
  on('tool.call', () => ({ result: {} }))
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  await $.tool.call({ tool: 'Edit', file_path: '/ws/.worktrees/ISTL-7709/src/a.ts', old_string: 'a', new_string: 'b' } as any)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Ця сесія ще не взяла тікет/ })).toBeDefined()
  await ui.unmount()
})

test('a resume skips refused calls and honours release', async ($, on) => {
  engine(on, {}, [
    { role: 'user', text: '<command-name>/dev-review</command-name>\n<command-args>ISTL-7709</command-args>', toolUses: [] },
    { role: 'assistant', text: '', toolUses: [{ tool_use_id: 'a', tool: 'Skill', input: { skill: 'dev-merge', args: 'ISTL-7708' }, isError: true }] },
    { role: 'user', text: '<command-name>/dev-cockpit</command-name>\n<command-args>release</command-args>', toolUses: [] },
  ])
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Ця сесія ще не взяла тікет/ })).toBeDefined()
  await ui.unmount()
})

test('a failed board run keeps the last good board on screen', async ($, on) => {
  let fail = false
  engine(on, {}, [], undefined, () => fail)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  fail = true
  await $.command.run({ command: 'dev-cockpit', args: '' } as any)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /boom/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /ISTL-7708/ })).toBeDefined()
  await ui.unmount()
})

test('while the model is still answering, the reader shows the ticket text, not placeholders', async ($, on) => {
  engine(on, {}, [], 'hang')
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const cockpit = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await cockpit.press({ key: 'ac-ISTL-7709' })
  await cockpit.unmount()
  await settle()
  const ui = await $.ui.mount({ ...READER_OF('ISTL-7709'), surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /пояснюю простими словами, а поки показую текст тікета/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /exports BREAKPOINTS with the values above/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /^пояснюю простими словами…$/ })).toBeUndefined()
  await ui.unmount()
})

test('after a /reload-plugins (no session.start) the first render boots the refresh loop', async ($, on) => {
  engine(on)
  // the shell went into a worktree before the reload: the cockpit boots from the root all the same
  on('session.cwd', () => ({ value: '/ws/.worktrees/ISTL-7709' }))
  on('session.root', () => ({ value: '/ws' }))
  let ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.unmount()
  await new Promise(resolve => setTimeout(resolve, 30))
  ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /ще раз перегляне PR #941/ })).toBeDefined()
  await ui.unmount()
  // let the boot's own refresh settle before the environment goes
  await new Promise(resolve => setTimeout(resolve, 30))
})

test('a finished ticket stands under «Можна закрити» with the command that clears it', async ($, on) => {
  const { filled } = engine(on)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /МОЖНА ЗАКРИТИ/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /специфікацію синхронізовано/ })).toBeDefined()
  await ui.press({ key: 'close-ISTL-7710' })
  expect(filled).toEqual(['/dev-close ISTL-7710'])
  await ui.unmount()
})

test('an approved PR leaves «Чекає інших» for the person\'s own lane, whatever the resume note says', async ($, on) => {
  const approved = JSON.parse(BOARD)
  const t = approved.tickets.find((x: { key: string }) => x.key === 'ISTL-7708')
  t.pr = { ...t.pr, review: 'approved' }
  boardJson = JSON.stringify(approved)
  try {
    const { filled } = engine(on)
    await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
    const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
    expect(await ui.find({ type: 'Text', text: /⏳ .*PR #941/ })).toBeUndefined()
    await ui.press({ key: 'run-ISTL-7708' })
    expect(filled).toEqual(['/dev-merge ISTL-7708'])
    await ui.unmount()
  } finally {
    boardJson = BOARD
  }
})

test('the reader folds verify\'s screenshots and video under a criterion, one captioned link a line', async ($, on) => {
  const W = '/ws/.claude/work/ISTL-7709/screens/r1'
  const withMedia = JSON.parse(BOARD)
  const t = withMedia.tickets.find((x: { key: string }) => x.key === 'ISTL-7709')
  t.acs.items[0].tests[0] = {
    ...t.acs.items[0].tests[0],
    shots: [{ path: `${W}/row1-1.png`, caption: 'панель після «austin»' }, { path: `${W}/row1-2.png`, caption: '' }],
    clips: [{ path: `${W}/row1.webm`, caption: 'набір «aus»→«austin»' }],
  }
  // a take two tests share is listed once
  t.acs.items[0].tests[1] = { ...t.acs.items[0].tests[1], clips: [{ path: `${W}/row1.webm`, caption: 'набір «aus»→«austin»' }] }
  boardJson = JSON.stringify(withMedia)
  try {
    engine(on)
    await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
    const cockpit = await $.ui.mount({ ...PANE, surface: 'terminal' })
    await cockpit.press({ key: 'ac-ISTL-7709' })
    await cockpit.unmount()
    await settle()

    const ui = await $.ui.mount({ ...READER_OF('ISTL-7709'), surface: 'terminal' })
    const hrefs = async () => (await ui.findAll({ type: 'Link' })).map(l => String(l.props.href)).filter(h => h.startsWith('file://'))
    // folded: the count only, no link yet
    expect((await ui.find({ key: 'media1' }))?.props.label).toBe('знімки 2 · відео 1 ▸')
    expect(await hrefs()).toEqual([])
    await ui.press({ key: 'media1' })
    expect((await ui.find({ key: 'media1' }))?.props.label).toBe('знімки 2 · відео 1 ▾')
    // each test's shots, then its video; the take two tests share once
    expect(await hrefs()).toEqual([`file://${W}/row1-1.png`, `file://${W}/row1-2.png`, `file://${W}/row1.webm`])
    expect(await ui.find({ type: 'Text', text: /^панель після «austin»/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^набір «aus»→«austin»/ })).toBeDefined()
    // no caption → the test's (retold) name
    expect(await ui.find({ type: 'Text', text: /^CSS пілота не змінився/ })).toBeDefined()
    // a criterion with no media has no fold
    expect(await ui.find({ key: 'media2' })).toBeUndefined()
    await ui.unmount()
  } finally {
    boardJson = BOARD
  }
})
