import { expect, test } from 'claude-code/testing'
import type { EngineInterface, On } from 'claude-code'

import { prNews, reviewNews } from '../hooks/notify'
import { BOARD } from './board.fixture'

const NOTIFY = '/ws/.claude/scripts/env/notify.sh'

// The engine beneath the mod: the workspace, board.sh's board, and notify.sh answering like the script.
const engine = (on: On, beneath: { bash?: { stdout: string } | { deny: string } | { failed: string } } = {}, boardOf: () => string = () => BOARD) => {
  const rang: string[][] = []
  on('store.get', () => ({ value: undefined }))
  on('store.set', () => ({ value: undefined }))
  on('command.register', (_, e) => ({ value: { command: e.name } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('fs.stat', () => ({ value: { isFile: true } }))
  on('env.get', () => ({ value: '/run/user/1000' }))
  on('session.id', () => ({ value: 'this-session' }))
  on('session.cwd', () => ({ value: '/ws/.worktrees/ISTL-1' }))
  on('session.root', () => ({ value: '/ws' }))
  on('session.messages', () => ({ value: [] }))
  on('fs.write', () => ({ value: undefined }))
  on('fs.list', () => ({ value: [] }))
  on('clock.every', () => ({ value: { cancel: () => undefined } }))
  on('clock.after', () => ({ value: { cancel: () => undefined } }))
  on('model.complete', () => ({ value: { isAnswered: false, reason: 'off' } }))
  on('process.run', (_, e) => {
    if (e.argv[1] === NOTIFY) {
      rang.push(e.argv.slice(2))
      const verb = e.argv[2]
      const stdout = verb === 'mute' ? (e.argv[3] ? 'NOTIFY: muted until 17:05' : 'NOTIFY: muted') : 'NOTIFY: on'
      return { value: { exitCode: 0, stdout, stderr: '' } }
    }
    if (e.argv[0] === 'gh') return { value: { exitCode: 0, stdout: '{}', stderr: '' } }
    if (String(e.argv[1]).endsWith('board.sh')) return { value: { exitCode: 0, stdout: boardOf(), stderr: '' } }
    return { value: { exitCode: 0, stdout: '', stderr: '' } }
  })
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('prompt.submit', (_, e) => ({ text: e.text }))
  on('turn.complete', (_, e) => ({ text: e.answer }))
  on('classic.Notification', () => ({}))
  on('tool.call', (_, e) => {
    if (e.tool === 'Bash') {
      const said = beneath.bash ?? { stdout: 'ok' }
      if ('deny' in said) return { result: undefined, isError: true, text: said.deny }
      if ('failed' in said) return { result: undefined, isError: true, text: said.failed }
      return { result: { stdout: said.stdout, stderr: '', interrupted: false } }
    }
    return { result: { answers: {} } }
  })
  return { rang }
}

const settle = () => new Promise(resolve => setTimeout(resolve, 20))
const start = ($: EngineInterface) => $.session.start({ cwd: '/ws', surface: 'terminal', isInteractive: true })
const ask = (agentId?: string) => ({
  tool: 'AskUserQuestion',
  ...(agentId ? { agentId } : {}),
  questions: [
    { question: 'Q1', header: 'Finding', multiSelect: false, options: [{ label: 'a', description: 'd' }, { label: 'b', description: 'd' }] },
    { question: 'ISTL-7709 · План готовий\nГотово…', header: 'План', multiSelect: false, options: [{ label: 'a', description: 'd' }, { label: 'b', description: 'd' }] },
  ],
})

test('a gate rings with the last question, the ticket the session holds in its title', async ($, on) => {
  const { rang } = engine(on)
  await start($)
  await ($ as any).prompt.submit({ text: '/dev-plan ISTL-7709', command: { name: 'dev-plan', args: 'ISTL-7709' } })
  await ($ as any).tool.call(ask())
  await settle()
  expect(rang).toEqual([['gate', 'ISTL-7709', 'План', 'ISTL-7709 · План готовий']])
})

test('a subagent’s question rings nothing', async ($, on) => {
  const { rang } = engine(on)
  await start($)
  await ($ as any).tool.call(ask('a1'))
  await settle()
  expect(rang).toEqual([])
})

test('an OS script that stops on its verdict rings; another command that prints ERROR does not', async ($, on) => {
  const { rang } = engine(on, { bash: { stdout: 'step 1 ok\nNEEDS-DECISION (res-cap) serve cap 3/3\n' } })
  await start($)
  await ($ as any).tool.call({ tool: 'Bash', command: 'bash .claude/scripts/ticket/worktree-serve.sh ISTL-1' })
  await ($ as any).tool.call({ tool: 'Bash', command: 'grep -r ERROR logs/' })
  await settle()
  expect(rang).toEqual([['warn', '-', 'NEEDS-DECISION', 'NEEDS-DECISION (res-cap) serve cap 3/3']])
})

test('a script ERROR rings as a failure', async ($, on) => {
  const { rang } = engine(on, { bash: { stdout: 'ERROR: no worktree for ISTL-1\n' } })
  await start($)
  await ($ as any).tool.call({ tool: 'Bash', command: 'bash /ws/.claude/scripts/check/fe-check.sh ISTL-1 tsc' })
  await settle()
  expect(rang).toEqual([['fail', '-', 'ERROR', 'ERROR: no worktree for ISTL-1']])
})

test('a script that exits non-zero on its verdict still rings, stderr after it or not', async ($, on) => {
  const { rang } = engine(on, { bash: { failed: 'Exit code 1\nchecking base…\nREFUSED: origin/dev is not a base\nwarning: something on stderr' } })
  await start($)
  await ($ as any).tool.call({ tool: 'Bash', command: 'bash .claude/scripts/ticket/worktree-setup.sh ISTL-1' })
  await ($ as any).tool.call({ tool: 'Bash', command: 'npm test' })
  await settle()
  expect(rang).toEqual([['warn', '-', 'REFUSED', 'REFUSED: origin/dev is not a base']])
})

test('a command a hook refused rings a warning with the reason', async ($, on) => {
  const deny = 'PreToolUse:Bash hook error: [dangerous-actions-blocker.sh]: dangerous-actions-blocker: refused to run this command.\nReason: force-push'
  const { rang } = engine(on, { bash: { deny } })
  await start($)
  await ($ as any).tool.call({ tool: 'Bash', command: 'git push -f' })
  await settle()
  expect(rang).toEqual([['warn', '-', 'Хук зупинив команду', 'Reason: force-push']])
})

test('a permission prompt and the idle reminder ring; other notifications do not', async ($, on) => {
  const { rang } = engine(on)
  await start($)
  await ($ as any).classic.Notification({ message: 'Claude needs your permission to use Bash', notification_type: 'permission_prompt' })
  await ($ as any).classic.Notification({ message: 'Claude is waiting for your input', notification_type: 'idle_prompt' })
  await ($ as any).classic.Notification({ message: 'Signed in', notification_type: 'auth_success' })
  await settle()
  expect(rang).toEqual([
    ['ask', '-', 'Потрібен дозвіл', 'Claude needs your permission to use Bash'],
    ['idle', '-', 'Сесія чекає на тебе', 'Claude is waiting for your input'],
  ])
})

test('a long turn rings when it ends, a short or aborted one does not, an error does', async ($, on) => {
  const { rang } = engine(on)
  await start($)
  const turn = (fields: object) =>
    ($ as any).turn.complete({ answer: 'Готово: обидві кнопки прибрав.\nДеталі…', durationMs: 1000, isAborted: false, reason: 'answer', turnId: 't', ...fields })
  await turn({ durationMs: 30_000 })
  await turn({ durationMs: 300_000 })
  await turn({ durationMs: 300_000, isAborted: true, reason: 'aborted' })
  await turn({ durationMs: 300_000, agentId: 'a1' })
  await turn({ reason: 'error', answer: 'API Error: overloaded' })
  await settle()
  expect(rang).toEqual([
    ['done', '-', 'Готово · хід тривав 5 хв', 'Готово: обидві кнопки прибрав.'],
    ['fail', '-', 'Хід обірвався на помилці', 'API Error: overloaded'],
  ])
})

test('/dev-notify turns the sound off for a while, back on, and plays a test', async ($, on) => {
  const { rang } = engine(on)
  await start($)
  const run = (args: string) => ($ as any).command.run({ command: 'dev-notify', args })
  expect((await run('off 30')).text).toBe('Вимкнено до 17:05.')
  expect((await run('off')).text).toBe('Вимкнено, доки не скажеш /dev-notify on.')
  expect((await run('on')).text).toBe('Звук і банери увімкнено.')
  expect((await run('test')).text).toMatch(/Мав пролунати звук/)
  expect(rang.map(a => a[0])).toEqual(['mute', 'mute', 'unmute', 'test'])
  expect(rang[0]).toEqual(['mute', '30'])
})

const ticket = (key: string, pr: Record<string, unknown> | null) => ({
  key, title: 't', rank: 5, step: 'Push', gate: '', pr, git: { dirty: 0, ahead: 0, behind: 0 }, port: null, serving: false,
  backend: 'remote', next: '', cmd: '', touched: 0, jira: '', acs: null,
})
const pr = (fields: Record<string, unknown>) => ({ num: 941, state: 'OPEN', ci: 'pending', review: 'none', merge: 'mergeable', base: 'dev', url: 'https://github.com/o/r/pull/941', ...fields })

test('PR news between two boards rings once per change; the first board is only the baseline', async ($, on) => {
  const boards = [
    { tickets: [ticket('ISTL-7708', pr({})), ticket('ISTL-7711', pr({ num: 943 }))], remote: '', at: 0 },
    { tickets: [ticket('ISTL-7708', pr({ ci: 'pass', merge: 'conflict' })), ticket('ISTL-7711', pr({ num: 943, state: 'MERGED' }))], remote: '', at: 0 },
    { tickets: [ticket('ISTL-7708', pr({ ci: 'fail', merge: 'conflict' })), ticket('ISTL-7711', pr({ num: 943, state: 'MERGED' }))], remote: '', at: 0 },
  ]
  let n = 0
  const { rang } = engine(on, {}, () => JSON.stringify(boards[Math.min(n++, boards.length - 1)]))
  await start($)
  await settle()
  expect(rang).toEqual([])
  await ($ as any).command.run({ command: 'dev-cockpit', args: '' })
  await ($ as any).command.run({ command: 'dev-cockpit', args: '' })
  await ($ as any).command.run({ command: 'dev-cockpit', args: '' })
  await settle()
  expect(rang).toEqual([
    ['--once', 'pr941-ci-pass', 'pr', 'ISTL-7708', 'PR #941: CI зелений', 'https://github.com/o/r/pull/941'],
    ['--once', 'pr941-conflict', 'warn', 'ISTL-7708', 'PR #941: конфлікт з dev', 'https://github.com/o/r/pull/941'],
    ['--once', 'pr943-merged', 'pr', 'ISTL-7711', 'PR #943 змерджено', 'https://github.com/o/r/pull/941'],
    ['--once', 'pr941-ci-fail', 'fail', 'ISTL-7708', 'PR #941: CI впав', 'https://github.com/o/r/pull/941'],
  ])
})

test('a reviewer’s new verdict is news with their name; one already seen, or the first read, is not', () => {
  const url = 'https://github.com/o/r/pull/941'
  const before = { requested: ['dima'], latest: [{ login: 'dima', state: 'COMMENTED' }], at: 1 }
  const after = { requested: [], latest: [{ login: 'dima', state: 'APPROVED' }, { login: 'olha', state: 'CHANGES_REQUESTED' }], at: 2 }
  expect(reviewNews('ISTL-7708', 941, url, undefined, before, { dima: 'Dmytro' })).toEqual([])
  expect(reviewNews('ISTL-7708', 941, url, before, before, { dima: 'Dmytro' })).toEqual([])
  expect(reviewNews('ISTL-7708', 941, url, before, after, { dima: 'Dmytro' })).toEqual([
    { kind: 'pr', key: 'ISTL-7708', title: 'Dmytro апрувнув PR #941', body: url, once: 'pr941-dima-APPROVED' },
    { kind: 'warn', key: 'ISTL-7708', title: 'olha просить зміни в PR #941', body: url, once: 'pr941-olha-CHANGES_REQUESTED' },
  ])
})

test('an OS script’s verdict is its last line: an ERROR above a READY is no news', async ($, on) => {
  const { rang } = engine(on, { bash: { stdout: 'ERROR: retrying fetch\nfetched\nREADY: worktree up\n' } })
  await start($)
  await ($ as any).tool.call({ tool: 'Bash', command: 'bash .claude/scripts/ticket/worktree-setup.sh ISTL-1' })
  await settle()
  expect(rang).toEqual([])
})

test('a failing command whose output quotes a hook refusal is not a hook refusal', async ($, on) => {
  const { rang } = engine(on, { bash: { failed: 'Exit code 1\n  🔴 GOT 0 WANT 2 :: force-push\n       dangerous-actions-blocker: refused to run this command.\nhooks contract: 537 passed · 1 failed' } })
  await start($)
  await ($ as any).tool.call({ tool: 'Bash', command: 'bash .claude/scripts/health/hooks-contract-test.sh' })
  await settle()
  expect(rang).toEqual([])
})

test('a conflict or a CI verdict after GitHub’s in-between states is still news', () => {
  const board = (fields: Record<string, unknown>) => ({ tickets: [ticket('ISTL-7708', pr(fields))], remote: '', at: 0 })
  expect(prNews(board({ merge: 'unknown', ci: 'none' }), board({ merge: 'conflict', ci: 'fail' })).map(n => n.once)).toEqual(['pr941-ci-fail', 'pr941-conflict'])
  expect(prNews(board({ ci: 'none' }), board({ ci: 'pass' })).map(n => n.once)).toEqual(['pr941-ci-pass'])
  expect(prNews(board({ merge: 'conflict', ci: 'fail' }), board({ merge: 'conflict', ci: 'fail' }))).toEqual([])
  expect(prNews(null, board({ ci: 'fail' }))).toEqual([])
})
