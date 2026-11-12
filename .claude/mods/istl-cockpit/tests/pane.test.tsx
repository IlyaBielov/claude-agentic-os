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
const TEAM = { people: [{ name: 'Dmytro Ovcharenko', github: 'Dmitrovich2022' }] }
// gh pr view <n> --json reviewRequests,latestReviews, per PR number
const PR_REVIEWS: Record<string, unknown> = {
  '941': { reviewRequests: [{ login: 'Dmitrovich2022' }], latestReviews: [{ author: { login: 'Dmitrovich2022' }, state: 'COMMENTED' }] },
}

const engine = (
  on: On,
  claims: Record<string, { key: string; at: number }> = {},
  messages: unknown[] = [],
  boardFails: () => boolean = () => false,
) => {
  const filled: string[] = []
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
  return { filled, copied }
}

const submit = ($: EngineInterface, name: string, args: string) =>
  ($ as any).prompt.submit({ text: `/${name} ${args}`, command: { name, args } })

test('a free session shows the inbox; its first /dev- command claims the session', async ($, on) => {
  const { filled, copied } = engine(on)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })

  let ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Без тікета/ })).toBeDefined()
  expect(await ui.find({ key: 'run-ISTL-7708' })).toBeUndefined()
  // a waiting card says in words whom it waits for and what follows
  // whom GitHub itself asks (login → name from team.json): re-requested after his review → «ще раз»
  await new Promise(resolve => setTimeout(resolve, 20))
  await ui.unmount()
  ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /⏳ Чекає, поки Dmytro ще раз перегляне PR #941/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /після апруву — \/dev-merge/ })).toBeDefined()
  await ui.press({ key: 'run-ISTL-7711' })
  expect(filled).toEqual(['/dev-push ISTL-7711 --push'])
  await ui.unmount()

  const sent = await submit($, 'dev-push', 'ISTL-7711 --push')
  expect('drop' in sent).toBe(false)

  ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Веде ISTL-7711/ })).toBeDefined()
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
  expect(await ui.find({ type: 'Text', text: /Веде інша сесія/ })).toBeDefined()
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

test('a resumed session takes back the ticket it last ran a /dev- command for', async ($, on) => {
  engine(on, {}, [
    { role: 'user', text: '<command-name>/dev-review</command-name>\n<command-args>ISTL-7708</command-args>', toolUses: [] },
    { role: 'assistant', text: 'ok', toolUses: [{ tool_use_id: 'x', tool: 'Skill', input: { skill: 'dev-push', args: 'ISTL-7711 --push' } }] },
    { role: 'user', text: 'see /dev-merge ISTL-7709 in prose — not a command', toolUses: [] },
  ])
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Веде ISTL-7711/ })).toBeDefined()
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
  expect('drop' in (await submit($, 'dev-design', 'https://figma.com/design/x/UI-2024?node-id=1-2'))).toBe(false)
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
  expect(await ui.find({ type: 'Text', text: /Без тікета/ })).toBeDefined()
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
  expect(await ui.find({ type: 'Text', text: /Без тікета/ })).toBeDefined()
  await ui.unmount()
})

test('a failed board run keeps the last good board on screen', async ($, on) => {
  let fail = false
  engine(on, {}, [], () => fail)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  fail = true
  await $.command.run({ command: 'dev-cockpit', args: '' } as any)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /boom/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /ISTL-7708/ })).toBeDefined()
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

test('a card carries what the status-line row did: the Jira column, the branch, both git counts, the PR badges, the serve link', async ($, on) => {
  const b = JSON.parse(BOARD)
  const t = b.tickets.find((x: { key: string }) => x.key === 'ISTL-7711')
  t.pr = { ...t.pr, num: 1004, state: 'OPEN', ci: 'pending', review: 'changes', merge: 'mergeable', base: 'main' }
  t.serving = true
  t.branch = 'feature/ISTL-7711-checkout-cart-remove-the-48-hour-hold-and-everything-else-2'
  boardJson = JSON.stringify(b)
  try {
    engine(on)
    await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
    const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
    // the Jira board column beside the key
    expect(await ui.find({ type: 'Text', text: /FE In progress/ })).toBeDefined()
    // a ticket Jira did not answer for has no column, and nothing breaks
    expect(await ui.find({ key: 'run-ISTL-7709' })).toBeDefined()
    // uncommitted and unpushed, each in its own words
    expect(await ui.find({ type: 'Text', text: /^5 файлів не закомічено$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^2 коміти не запушено$/ })).toBeDefined()
    // the PR as #num with its CI / review / base badges
    expect(await ui.find({ type: 'Text', text: /#1004 open/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /CI •/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /зміни/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /→ main/ })).toBeDefined()
    // the serve by its full host:port (the Link's href is http://localhost:<port>; `find` matches text only)
    expect(await ui.find({ type: 'Text', text: /^▶ localhost:4207$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^localhost:4203$/ })).toBeDefined() // not serving: the link stays, dim
    // the long branch is cut from the middle: the key and the tail stay
    expect(await ui.find({ type: 'Text', text: /^feature\/ISTL-7711-….*-2$/ })).toBeDefined()
    // a merged PR says nothing about a base that is dev
    expect(await ui.find({ type: 'Text', text: /→ dev/ })).toBeDefined() // ISTL-7708: open, base dev (dim)
    await ui.unmount()
  } finally {
    boardJson = BOARD
  }
})

test('a Codex run in flight is said on its ticket: in the card, and on the one-line row of a ticket that is not this session\'s', async ($, on) => {
  const b = JSON.parse(BOARD)
  b.tickets.find((x: { key: string }) => x.key === 'ISTL-7709').codex = { role: 'critic-plan', since: NOW() - 130 }
  boardJson = JSON.stringify(b)
  try {
    engine(on)
    await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
    let ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
    expect(await ui.find({ type: 'Text', text: /codex ▶ critic-plan 2 хв/ })).toBeDefined()
    await ui.unmount()
    // this session takes another ticket: ISTL-7709 shrinks to one line and still says it
    await submit($, 'dev-push', 'ISTL-7711')
    ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
    expect(await ui.find({ key: 'run-ISTL-7709' })).toBeUndefined()
    expect(await ui.find({ type: 'Text', text: /codex ▶ critic-plan 2 хв/ })).toBeDefined()
    await ui.unmount()
  } finally {
    boardJson = BOARD
  }
})

test('the header is the same in both modes: freshness, the BE row, the tickets in one line', async ($, on) => {
  const b = JSON.parse(BOARD)
  b.be = {
    remote: 'vpn', v1: 'down', v2: 'up', rabbit: 'starting', swagger: false, phase: '',
    svc: { ready: 3, total: 4, unhealthy: 0, uptime: '2h', down: ['auth'] },
    ports: { v1: 3000, v2: 3001, swagger: 8080 },
  }
  // a running serve on the local backend makes a down v1 its problem (red), and remote dev nobody's (grey)
  const t = b.tickets.find((x: { key: string }) => x.key === 'ISTL-7711')
  t.serving = true
  t.backend = 'local'
  boardJson = JSON.stringify(b)
  try {
    engine(on)
    await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
    let ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
    expect(await ui.find({ type: 'Text', text: /^Оновлено / })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^dev ✗ WARP off$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^v1 ✗$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^v2 ✓$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^rabbit …$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^3\/4 svc \(auth down\)$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^4:$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /1 не запушений/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /1 сайт запущено/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /● dev API/ })).toBeUndefined()
    await ui.unmount()
    // a session that holds a ticket keeps the same header
    await submit($, 'dev-push', 'ISTL-7711')
    ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
    expect(await ui.find({ type: 'Text', text: /^v2 ✓$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^4:$/ })).toBeDefined()
    await ui.unmount()
  } finally {
    boardJson = BOARD
  }
})

test('a board without `be` (an older board.sh) still draws the header', async ($, on) => {
  engine(on)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /^dev ✓$/ })).toBeDefined()
  await ui.unmount()
})

test('a card speaks in words: the gated step, what its button starts', async ($, on) => {
  engine(on)
  await $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /^Рев’ю чекає твого рішення$/ })).toBeDefined() // ISTL-7709 at the Review gate
  expect(await ui.find({ type: 'Text', text: /Рев’ю і перевірка в браузері/ })).toBeDefined() // beside ▶ /dev-review
  expect(await ui.find({ type: 'Text', text: /^Останній крок / })).toBeDefined()
  await ui.unmount()
})

