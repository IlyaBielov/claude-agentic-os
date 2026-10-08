import { describe, expect, mock, test } from 'claude-code/testing'

import { parsePlaywright, parseVitest, vitestFailures } from '../hooks/activity'
import { channels, gateNote, hungAgentNote, hungRunNote, parseMode, questionLine, runNote, toastText, waitLine } from '../hooks/notify'
import type { Run } from '../types'

const run = (over: Partial<Run>): Run => ({
  id: 'r', kind: 'e2e', key: 'ISTL-7', label: 'e2e · coupon-club-landing', sig: 's', steps: [], log: '', task: '', taskOutput: '',
  agent: '', agentId: '', lastMs: null, startedAt: 0, endedAt: 1, state: 'fail',
  progress: { stage: '', done: 11, total: 11, passed: 9, failed: 2, skipped: 0, last: '', isLastFailed: false, summary: '2 впало · 9 пройшло', liveAt: null, holder: '' },
  ...over,
})

describe('what to tell, and where', () => {
  test('red and a waiting question reach the desktop and the speaker only while the person is away', () => {
    expect(channels('gate', 'important', 5_000)).toEqual({ toast: true, desktop: false, sound: false })
    expect(channels('gate', 'important', 90_000)).toEqual({ toast: true, desktop: true, sound: true })
    expect(channels('red', 'important', 90_000).desktop).toBe(true)
    expect(channels('amber', 'important', 90_000)).toEqual({ toast: true, desktop: false, sound: false })
    // a long green run goes to the desktop in `all` only, and never rings
    expect(channels('green', 'important', 90_000, 300_000).desktop).toBe(false)
    expect(channels('green', 'all', 90_000, 300_000)).toEqual({ toast: true, desktop: true, sound: false })
    expect(channels('green', 'all', 90_000, 30_000).desktop).toBe(false)
    expect(channels('gate', 'off', 90_000)).toEqual({ toast: false, desktop: false, sound: false })
  })

  test('a run reads as a message: what happened, then the numbers, the failing tests, where', () => {
    const failures = ['Mobile bottom bar', 'Desktop pinning', 'Third', 'Fourth']
    expect(runNote(run({ progress: { ...run({}).progress, failures } }), 79_000)).toEqual({
      level: 'red',
      title: 'Тести e2e впали',
      lines: ['2 впало, 9 пройшло', 'Впали: Mobile bottom bar, Desktop pinning, Third і ще 1', 'coupon-club-landing · 1:19'],
    })
    // fe-check: which step failed, in words
    const check = run({ kind: 'check', label: 'fe-check · tsc lint test', steps: ['tsc', 'lint', 'test'], progress: { ...run({}).progress, summary: 'не пройшло: test · 5 впало у 1 файлі · 6 пройшло', failures: ['keeps geo'] } })
    expect(runNote(check, 66_000)).toEqual({
      level: 'red', title: 'Перевірка коду: не пройшли юніт-тести', lines: ['5 впало у 1 файлі, 6 пройшло', 'Впали: keeps geo', 'типи, лінт, юніт-тести · 1:06'],
    })
    expect(runNote(run({ kind: 'unit', label: 'unit · full suite', state: 'pass', progress: { ...run({}).progress, summary: '1076 пройшло' } }), 61_000)).toEqual({
      level: 'green', title: 'Юніт-тести пройшли', lines: ['1076 пройшло', 'full suite · 1:01'],
    })
    expect(runNote(run({ state: 'timeout' }), 540_000)?.title).toBe('Тести e2e: не встигли за відведений час')
    expect(runNote(run({ state: 'stopped' }), 1000)).toBe(null)
    expect(toastText('red', 'ISTL-7', { title: 'Тести e2e впали', lines: ['2 впало'] })).toBe('🔴 ISTL-7 · Тести e2e впали\n2 впало')
  })

  test('a hang says who is silent, how long, and what to do', () => {
    expect(hungRunNote(run({ kind: 'check', label: 'fe-check · test', steps: ['test'] }), 400_000)).toEqual({
      title: 'Перевірка коду не подає ознак життя 6 хв', lines: ['Схоже, процес завис. Подивись у панелі або перерви його (Esc).', 'юніт-тести'],
    })
    const agent = { id: 'a', type: 'implementer', description: 'Implement step 3', startedAt: 0, endedAt: null, status: 'running', tools: 3, tool: 'Bash', isInTool: false, toolAt: 0 }
    expect(hungAgentNote(agent, 420_000)).toEqual({ title: 'Агент implementer мовчить 7 хв', lines: ['Завдання: Implement step 3', 'Останнє, що робив: Bash'] })
  })

  test('a gate is told by its question line, not its report', () => {
    const q = { questions: [{ header: 'Скоуп', question: 'Рішення 1 з 2. Лишити?' }, { header: 'План', question: 'ISTL-7 · План готовий\n\nГотово\n🟢 план — 6 кроків\n\nЗатверджуємо план і 9 сценаріїв?\nПісля цього сценарії стають контрактом.' }] }
    expect(questionLine(q)).toEqual({ header: 'План', text: 'Затверджуємо план і 9 сценаріїв?' })
    expect(questionLine(null)).toEqual({ header: '', text: '' })
    expect(gateNote('План', 'Затверджуємо план?')).toEqual({ title: 'Чекаю на твоє рішення', lines: ['Затверджуємо план?', 'Крок: План'] })
    expect(gateNote('План', 'Затверджуємо план?', 16 * 60_000).title).toBe('Досі чекаю на твоє рішення · 16 хвилин')
    expect(waitLine('ISTL-7', 'План', 30_000)).toBe('🔒 ISTL-7 · чекаю на твоє рішення (План)')
    expect(waitLine('ISTL-7', 'План', 12 * 60_000)).toBe('🔒 ISTL-7 · чекаю на твоє рішення (План) · 12 хвилин')
  })

  test('the mode command', () => {
    expect(parseMode('notify all')).toBe('all')
    expect(parseMode(' notify off ')).toBe('off')
    expect(parseMode('notify')).toBe(null)
    expect(parseMode('notify loud')).toBe(null)
  })

  test('the logs name the failing tests: Playwright by its last attempt, Vitest by the test, not the file', () => {
    const pw = ['# e2e coupon key=ISTL-7 started=1', 'Running 3 tests using 1 worker', '  ✘  1 cap › Mobile bottom bar (3.1s)', '  ✓  2 cap › Desktop pinning (2s)', '  ✘  3 cap › Scenario: Rail (1s)', '  ✓  1 cap › Mobile bottom bar (retry #1) (2s)', '# exit 1'].join('\n')
    expect(parsePlaywright(pw).progress.failures).toEqual(['Rail'])
    const vt = [' RUN  v3', ' × AutoMatch > keeps geo 12ms', ' FAIL  src/a.spec.ts > AutoMatch > keeps geo', ' FAIL  src/b.spec.ts', ' Test Files  1 failed (2)', '      Tests  1 failed | 5 passed (6)'].join('\n')
    expect(vitestFailures(vt)).toEqual(['keeps geo'])
    expect(parseVitest(vt).failures).toEqual(['keeps geo'])
  })
})

const ok = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })

test('a question waits on the person: a toast, the desktop and a sound when away, the line under the prompt until the answer, the feed', async ($, on) => {
  const time = mock.clock(on, { now: 1_700_000_000_000 })
  mock.store(on)
  const repo = '/w/.worktrees/ISTL-7'
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('env.get', async () => ({ value: '/run' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('fs.read', async () => { throw new Error('ENOENT') })
  const desktop: string[][] = []
  on('process.run', async (_$, e) => {
    if (e.argv[0] === 'notify-send' || e.argv[0] === 'paplay') desktop.push([...e.argv])
    const args = e.argv.slice(3).join(' ')
    return args === 'rev-parse --show-toplevel' ? ok(`${repo}\n`) : ok('')
  })
  const toasts: string[] = []
  on('ui.toast', async (_$, e) => { toasts.push(e.text); return { value: undefined } as never })
  const status: (string | undefined)[] = []
  on('ui.status', async (_$, e) => { status.push(e.text); return { value: undefined } as never })
  let answer: (v: unknown) => void = () => undefined
  on('tool.call', async (_$, e) => (e.tool === 'AskUserQuestion' ? new Promise(r => { answer = r }) : { result: { text: 'ok' } }) as never)
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)

  await $.prompt.submit({ text: '/dev-plan ISTL-7' } as never)
  await time.advance(5 * 60_000)
  const asked = $.tool.call({ tool: 'AskUserQuestion', questions: [{ header: 'План', question: 'ISTL-7 · План готовий\n\nЗатверджуємо план?', options: [] }] } as never)
  await time.advance(100)
  expect(toasts).toEqual(['🔒 ISTL-7 · Чекаю на твоє рішення\nЗатверджуємо план?\nКрок: План'])
  // away five minutes: the desktop and the speaker too
  expect(desktop.map(a => a[0])).toEqual(['notify-send', 'paplay'])
  expect(desktop[0]?.slice(-2)).toEqual(['🔒 ISTL-7 · Чекаю на твоє рішення', 'Затверджуємо план?\nКрок: План'])
  expect(status.at(-1)).toBe('🔒 ISTL-7 · чекаю на твоє рішення (План)')
  await time.advance(3 * 60_000)
  expect(status.at(-1)).toBe('🔒 ISTL-7 · чекаю на твоє рішення (План) · 3 хвилини')
  // a reminder after 15 minutes
  await time.advance(13 * 60_000)
  expect(toasts.at(-1)).toBe('🔒 ISTL-7 · Досі чекаю на твоє рішення · 15 хвилин\nЗатверджуємо план?\nКрок: План')

  answer({ result: { text: 'Затвердити' } })
  await asked
  expect(status.at(-1)).toBe(undefined)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  // the feed starts folded to its latest event
  expect(await ui.find({ type: 'Button', key: 'feed-fold' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: 'Досі чекаю на твоє рішення · 15 хвилин' })).toBeTruthy()
  // the folded line marks it answered too
  expect(await ui.find({ type: 'Text', text: '  ✓ відповів' })).toBeTruthy()
  // opened, the question stays in the feed, marked answered
  await ui.press({ key: 'feed-fold' })
  expect(await ui.find({ type: 'Text', text: 'Досі чекаю на твоє рішення · 15 хвилин' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '✓ відповів' })).toBeTruthy()
})

test('at the terminal a failed run is a toast with its tests; in off mode the feed alone', async ($, on) => {
  const time = mock.clock(on, { now: 1_700_000_000_000 })
  mock.store(on)
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('env.get', async () => ({ value: '/run' }) as never)
  on('fs.read', async () => { throw new Error('ENOENT') })
  on('fs.stat', async () => { throw new Error('ENOENT') })
  const desktop: string[] = []
  on('process.run', async (_$, e) => { desktop.push(e.argv[0] ?? ''); return ok('') as never })
  const toasts: string[] = []
  on('ui.toast', async (_$, e) => { toasts.push(e.text); return { value: undefined } as never })
  on('tool.call', async () => ({ result: { stdout: 'tsc ok\nRESULT: FAIL' } }) as never)
  on('command.run', async () => ({ text: '' }) as never)

  // the person just typed: no desktop
  expect(((await $.command.run({ command: 'dev-hud', args: 'notify' } as never)) as { text: string }).text).toMatch(/^Сповіщення — важливі/)
  await $.tool.call({ tool: 'Bash', command: 'bash /w/.claude/scripts/fe-check.sh ISTL-7 tsc' } as never)
  await time.advance(100)
  expect(toasts).toEqual(['🔴 ISTL-7 · Перевірка коду не пройшла\nтипи'])
  expect(desktop.filter(d => d === 'notify-send')).toEqual([])

  await $.command.run({ command: 'dev-hud', args: 'notify off' } as never)
  await time.advance(60_000)
  await $.tool.call({ tool: 'Bash', command: 'bash /w/.claude/scripts/fe-check.sh ISTL-7 lint' } as never)
  await time.advance(100)
  expect(toasts.length).toBe(1)
})
